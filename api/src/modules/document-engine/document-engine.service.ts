import {
  Injectable,
  NotFoundException,
  BadRequestException,
} from '@nestjs/common';
import { DataSource, EntityManager } from 'typeorm';
import { NumberingService } from '../numbering/numbering.service';
import { StockLedgerService } from '../stock-ledger/stock-ledger.service';

export type DocumentStatus = 'DRAFT' | 'APPROVED' | 'PARTIAL' | 'CLOSED' | 'CANCELLED';

export interface DocumentConfig {
  headerTable: string;
  itemsTable?: string;
  foreignKeyInItems?: string;
  numberField: string;
  dateField: string;
  statusField: string;
}

@Injectable()
export class DocumentEngineService {
  constructor(
    private dataSource: DataSource,
    private numberingService: NumberingService,
    private stockService: StockLedgerService,
  ) {}

  private docConfigMap: Record<string, DocumentConfig> = {
    PO: {
      headerTable: 'purchase_orders',
      itemsTable: 'po_items',
      foreignKeyInItems: 'po_id',
      numberField: 'po_no',
      dateField: 'po_date',
      statusField: 'status',
    },
    INDENT: {
      headerTable: 'purchase_indents',
      itemsTable: 'purchase_indent_items',
      foreignKeyInItems: 'indent_id',
      numberField: 'indent_no',
      dateField: 'indent_date',
      statusField: 'status',
    },
    GRN: {
      headerTable: 'material_inward_grn',
      itemsTable: 'grn_items',
      foreignKeyInItems: 'grn_id',
      numberField: 'grn_no',
      dateField: 'grn_date',
      statusField: 'status',
    },
    ISSUE: {
      headerTable: 'material_issues',
      itemsTable: 'material_issue_items',
      foreignKeyInItems: 'issue_id',
      numberField: 'issue_no',
      dateField: 'issue_date',
      statusField: 'status',
    },
    MELTING: {
      headerTable: 'melting_entries',
      itemsTable: 'melting_charge_mix',
      foreignKeyInItems: 'melting_id',
      numberField: 'heat_no',
      dateField: 'melt_date',
      statusField: 'status',
    },
    INVOICE: {
      headerTable: 'sales_invoices',
      itemsTable: 'sales_invoice_items',
      foreignKeyInItems: 'sales_invoice_id',
      numberField: 'invoice_no',
      dateField: 'invoice_date',
      statusField: 'status',
    },
    CUSTOMER_ORDER: {
      headerTable: 'customer_orders',
      itemsTable: 'customer_order_items',
      foreignKeyInItems: 'order_id',
      numberField: 'order_no',
      dateField: 'order_date',
      statusField: 'status',
    },
    DISPATCH: {
      headerTable: 'dispatch_advices',
      itemsTable: 'dispatch_advice_items',
      foreignKeyInItems: 'dispatch_advice_id',
      numberField: 'advice_no',
      dateField: 'advice_date',
      statusField: 'status',
    },
    TC: {
      headerTable: 'test_certificates',
      numberField: 'tc_no',
      dateField: 'tc_date',
      statusField: 'status',
    },
  };

  getConfig(docType: string): DocumentConfig {
    const key = docType.toUpperCase();
    if (this.docConfigMap[key]) {
      return this.docConfigMap[key];
    }
    // Generic fallback convention
    return {
      headerTable: `${key.toLowerCase()}s`,
      numberField: 'entry_no',
      dateField: 'created_at',
      statusField: 'status',
    };
  }

  async createDocument(
    docType: string,
    headerData: Record<string, any>,
    itemsData: Array<Record<string, any>> = [],
    user: any,
  ) {
    const config = this.getConfig(docType);

    return this.dataSource.transaction(async (manager) => {
      // 1. Generate Next Document Number
      const docNo = await this.numberingService.generateNextDocNo(
        user.companyId,
        user.fyId,
        docType,
        manager,
      );

      // 2. Prepare Header
      const headerToInsert = {
        ...headerData,
        company_id: user.companyId,
        unit_id: user.unitId,
        fy_id: user.fyId,
        created_by: user.userId,
        status: headerData.status || 'DRAFT',
      };
      headerToInsert[config.numberField] = docNo;
      delete headerToInsert.id;

      // Filter header keys against table columns
      const validHeader = await this.filterValidColumns(
        config.headerTable,
        headerToInsert,
        manager,
      );
      const keys = Object.keys(validHeader);
      const values = Object.values(validHeader);
      const placeholders = keys.map((_, i) => `$${i + 1}`).join(', ');

      const headerRes = await manager.query(
        `INSERT INTO "${config.headerTable}" (${keys.map((k) => `"${k}"`).join(', ')})
         VALUES (${placeholders}) RETURNING *`,
        values,
      );
      const createdHeader = headerRes[0];

      // 3. Insert Items if itemsTable is present
      const createdItems: any[] = [];
      if (config.itemsTable && config.foreignKeyInItems && itemsData.length > 0) {
        for (const item of itemsData) {
          const itemToInsert = {
            ...item,
            [config.foreignKeyInItems]: createdHeader.id,
          };
          delete itemToInsert.id;

          const validItem = await this.filterValidColumns(
            config.itemsTable,
            itemToInsert,
            manager,
          );
          const iKeys = Object.keys(validItem);
          const iValues = Object.values(validItem);
          const iPlaceholders = iKeys.map((_, i) => `$${i + 1}`).join(', ');

          const itemRes = await manager.query(
            `INSERT INTO "${config.itemsTable}" (${iKeys.map((k) => `"${k}"`).join(', ')})
             VALUES (${iPlaceholders}) RETURNING *`,
            iValues,
          );
          createdItems.push(itemRes[0]);
        }
      }

      // 4. Record Initial Approval Log
      await manager.query(
        `INSERT INTO document_approvals (company_id, doc_type, doc_id, action, status_from, status_to, user_id, comments)
         VALUES ($1, $2, $3, 'CREATE', NULL, $4, $5, 'Document created')`,
        [user.companyId, docType, createdHeader.id, createdHeader.status, user.userId],
      );

      return {
        header: createdHeader,
        items: createdItems,
        docNo,
      };
    });
  }

  async getDocument(docType: string, id: string) {
    const config = this.getConfig(docType);

    const headers = await this.dataSource.query(
      `SELECT * FROM "${config.headerTable}" WHERE id = $1 LIMIT 1`,
      [id],
    );

    if (!headers || headers.length === 0) {
      throw new NotFoundException(`Document ${docType} with ID ${id} not found`);
    }

    const header = headers[0];
    let items: any[] = [];

    if (config.itemsTable && config.foreignKeyInItems) {
      items = await this.dataSource.query(
        `SELECT * FROM "${config.itemsTable}" WHERE "${config.foreignKeyInItems}" = $1`,
        [id],
      );
    }

    const attachments = await this.dataSource.query(
      `SELECT * FROM document_attachments WHERE doc_type = $1 AND doc_id = $2 ORDER BY created_at DESC`,
      [docType, id],
    );

    const approvals = await this.dataSource.query(
      `SELECT da.*, u.username, u.full_name 
       FROM document_approvals da
       LEFT JOIN users u ON u.id = da.user_id
       WHERE da.doc_type = $1 AND da.doc_id = $2 
       ORDER BY da.created_at ASC`,
      [docType, id],
    );

    return {
      header,
      items,
      attachments,
      approvals,
    };
  }

  async updateDocument(
    docType: string,
    id: string,
    headerData: Record<string, any>,
    itemsData: Array<Record<string, any>> = [],
    user: any,
  ) {
    const config = this.getConfig(docType);
    const existing = await this.getDocument(docType, id);

    if (existing.header.status === 'APPROVED' || existing.header.status === 'CLOSED') {
      throw new BadRequestException(
        `Cannot edit document in '${existing.header.status}' status. It must be in DRAFT mode.`,
      );
    }

    return this.dataSource.transaction(async (manager) => {
      const updateData = { ...headerData };
      delete updateData.id;
      delete updateData[config.numberField];
      delete updateData.company_id;
      delete updateData.created_at;

      const validHeader = await this.filterValidColumns(config.headerTable, updateData, manager);
      const setClauses: string[] = [];
      const values: any[] = [];
      let idx = 1;

      for (const [key, val] of Object.entries(validHeader)) {
        setClauses.push(`"${key}" = $${idx++}`);
        values.push(val);
      }

      if (setClauses.length > 0) {
        values.push(id);
        await manager.query(
          `UPDATE "${config.headerTable}" SET ${setClauses.join(', ')} WHERE id = $${idx}`,
          values,
        );
      }

      // Sync items: replace existing line items
      if (config.itemsTable && config.foreignKeyInItems && itemsData.length > 0) {
        await manager.query(
          `DELETE FROM "${config.itemsTable}" WHERE "${config.foreignKeyInItems}" = $1`,
          [id],
        );

        for (const item of itemsData) {
          const itemToInsert = {
            ...item,
            [config.foreignKeyInItems]: id,
          };
          delete itemToInsert.id;

          const validItem = await this.filterValidColumns(
            config.itemsTable,
            itemToInsert,
            manager,
          );
          const iKeys = Object.keys(validItem);
          const iValues = Object.values(validItem);
          const iPlaceholders = iKeys.map((_, i) => `$${i + 1}`).join(', ');

          await manager.query(
            `INSERT INTO "${config.itemsTable}" (${iKeys.map((k) => `"${k}"`).join(', ')})
             VALUES (${iPlaceholders})`,
            iValues,
          );
        }
      }

      return this.getDocument(docType, id);
    });
  }

  async changeStatus(
    docType: string,
    id: string,
    action: 'SUBMIT' | 'APPROVE' | 'REJECT' | 'CANCEL' | 'CLOSE',
    comments: string,
    user: any,
  ) {
    const config = this.getConfig(docType);
    const existing = await this.getDocument(docType, id);
    const currentStatus = existing.header.status;

    let targetStatus: DocumentStatus = 'DRAFT';
    if (action === 'APPROVE') targetStatus = 'APPROVED';
    else if (action === 'CANCEL') targetStatus = 'CANCELLED';
    else if (action === 'CLOSE') targetStatus = 'CLOSED';
    else if (action === 'SUBMIT') targetStatus = 'APPROVED';
    else if (action === 'REJECT') targetStatus = 'DRAFT';

    return this.dataSource.transaction(async (manager) => {
      await manager.query(
        `UPDATE "${config.headerTable}" SET status = $1 WHERE id = $2`,
        [targetStatus, id],
      );

      // Record approval entry
      await manager.query(
        `INSERT INTO document_approvals (company_id, doc_type, doc_id, action, status_from, status_to, user_id, comments)
         VALUES ($1, $2, $3, $4, $5, $6, $7, $8)`,
        [user.companyId, docType, id, action, currentStatus, targetStatus, user.userId, comments],
      );

      // Trigger automatic stock ledger postings when document is APPROVED
      if (targetStatus === 'APPROVED') {
        await this.postStockImpactOnApproval(docType, existing, user, manager);
      }

      return {
        id,
        docType,
        statusFrom: currentStatus,
        statusTo: targetStatus,
      };
    });
  }

  async getRegister(
    docType: string,
    companyId: string,
    unitId: string,
    filters: {
      search?: string;
      status?: string;
      fromDate?: string;
      toDate?: string;
      page?: number;
      limit?: number;
    },
  ) {
    const config = this.getConfig(docType);
    const page = Math.max(1, Number(filters.page) || 1);
    const limit = Math.max(1, Number(filters.limit) || 25);
    const offset = (page - 1) * limit;

    const whereClauses: string[] = ['h.company_id = $1'];
    const params: any[] = [companyId];
    let idx = 2;

    if (filters.status) {
      whereClauses.push(`h.status = $${idx++}`);
      params.push(filters.status);
    }

    if (filters.fromDate) {
      whereClauses.push(`h.${config.dateField} >= $${idx++}`);
      params.push(filters.fromDate);
    }

    if (filters.toDate) {
      whereClauses.push(`h.${config.dateField} <= $${idx++}`);
      params.push(filters.toDate);
    }

    if (filters.search && filters.search.trim()) {
      whereClauses.push(`h.${config.numberField} ILIKE $${idx++}`);
      params.push(`%${filters.search.trim()}%`);
    }

    const whereStr = `WHERE ${whereClauses.join(' AND ')}`;

    const countRes = await this.dataSource.query(
      `SELECT COUNT(*)::int as total FROM "${config.headerTable}" h ${whereStr}`,
      params,
    );
    const total = countRes[0]?.total || 0;

    const items = await this.dataSource.query(
      `SELECT h.* FROM "${config.headerTable}" h ${whereStr} ORDER BY h.${config.dateField} DESC, h.created_at DESC LIMIT $${idx++} OFFSET $${idx++}`,
      [...params, limit, offset],
    );

    return {
      items,
      total,
      page,
      limit,
      totalPages: Math.ceil(total / limit),
    };
  }

  async addAttachment(docType: string, id: string, fileData: any, user: any) {
    const res = await this.dataSource.query(
      `INSERT INTO document_attachments (company_id, doc_type, doc_id, file_name, file_path, file_size, mime_type, uploaded_by)
       VALUES ($1, $2, $3, $4, $5, $6, $7, $8)
       RETURNING *`,
      [
        user.companyId,
        docType,
        id,
        fileData.fileName,
        fileData.filePath,
        fileData.fileSize || 0,
        fileData.mimeType || 'application/pdf',
        user.userId,
      ],
    );
    return res[0];
  }

  private async postStockImpactOnApproval(
    docType: string,
    doc: any,
    user: any,
    manager: EntityManager,
  ) {
    const header = doc.header;
    const items = doc.items || [];

    if (docType === 'GRN') {
      for (const item of items) {
        if (Number(item.accepted_qty) > 0) {
          await this.stockService.postEntry(
            {
              companyId: user.companyId,
              unitId: user.unitId,
              fyId: user.fyId,
              itemId: item.item_id,
              itemCode: item.item_code || 'RM',
              itemName: item.item_name,
              stockType: 'RM',
              batchHeatNo: item.batch_heat_no,
              qtyIn: Number(item.accepted_qty),
              qtyOut: 0,
              uom: item.uom,
              rate: Number(item.rate),
              sourceDocType: 'GRN',
              sourceDocId: header.id,
              sourceDocNo: header.grn_no,
              userId: user.userId,
            },
            manager,
          );
        }
      }
    } else if (docType === 'ISSUE') {
      for (const item of items) {
        if (Number(item.qty) > 0) {
          await this.stockService.postEntry(
            {
              companyId: user.companyId,
              unitId: user.unitId,
              fyId: user.fyId,
              itemId: item.item_id,
              itemCode: item.item_code || 'RM',
              stockType: 'RM',
              batchHeatNo: item.batch_heat_no,
              qtyIn: 0,
              qtyOut: Number(item.qty),
              uom: item.uom,
              rate: Number(item.rate),
              sourceDocType: 'ISSUE',
              sourceDocId: header.id,
              sourceDocNo: header.issue_no,
              userId: user.userId,
            },
            manager,
          );
        }
      }
    } else if (docType === 'INVOICE') {
      for (const item of items) {
        if (Number(item.qty) > 0) {
          await this.stockService.postEntry(
            {
              companyId: user.companyId,
              unitId: user.unitId,
              fyId: user.fyId,
              itemId: item.casting_id,
              itemCode: item.item_description || 'CASTING',
              stockType: 'FG',
              qtyIn: 0,
              qtyOut: Number(item.qty),
              uom: item.uom,
              rate: Number(item.rate),
              sourceDocType: 'INVOICE',
              sourceDocId: header.id,
              sourceDocNo: header.invoice_no,
              userId: user.userId,
            },
            manager,
          );
        }
      }
    }
  }

  private async filterValidColumns(
    tableName: string,
    data: Record<string, any>,
    manager: EntityManager,
  ): Promise<Record<string, any>> {
    const cols = await manager.query(
      `SELECT column_name FROM information_schema.columns WHERE table_schema = 'public' AND table_name = $1`,
      [tableName],
    );
    const validColNames = new Set(cols.map((c: any) => c.column_name));
    const result: Record<string, any> = {};

    for (const [k, v] of Object.entries(data)) {
      if (validColNames.has(k)) {
        result[k] = v;
      }
    }
    return result;
  }
}
