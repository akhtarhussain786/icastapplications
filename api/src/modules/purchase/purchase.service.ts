import { Injectable, NotFoundException, BadRequestException } from '@nestjs/common';
import { DataSource, EntityManager } from 'typeorm';
import { NumberingService } from '../numbering/numbering.service';
import { TaxEngineService } from '../tax-engine/tax-engine.service';

@Injectable()
export class PurchaseService {
  constructor(
    private dataSource: DataSource,
    private numberingService: NumberingService,
    private taxService: TaxEngineService,
  ) {}

  // =========================================================================
  // PURCHASE ORDER (All 5 Types: Standard, Service, Casting, Job, Pattern)
  // =========================================================================

  async createPO(body: any, user: any) {
    return this.dataSource.transaction(async (manager) => {
      const poNo = await this.numberingService.generateNextDocNo(
        user.companyId,
        user.fyId,
        'PO',
        manager,
      );

      const header = body.header || {};
      const items = body.items || [];
      const serviceItems = body.serviceItems || [];

      // Calculate taxes & totals
      let subtotal = 0;
      let totalQty = 0;
      let cgstTotal = 0;
      let sgstTotal = 0;
      let igstTotal = 0;

      for (const item of items) {
        const itemQty = Number(item.qty) || 0;
        const itemRate = Number(item.rate) || 0;
        const discountPct = Number(item.discount_pct) || 0;
        const lineAmount = itemQty * itemRate * (1 - discountPct / 100);

        item.amount = Math.round(lineAmount * 100) / 100;
        totalQty += itemQty;
        subtotal += item.amount;

        // Calculate item tax
        const taxRes = await this.taxService.calculateTax({
          companyId: user.companyId,
          unitStateCode: header.unit_state_code || '27',
          partyStateCode: header.supplier_state_code || '27',
          taxableAmount: item.amount,
          hsnCode: item.hsn_code,
          templateId: item.gst_template_id,
        });

        item.cgst_rate = taxRes.cgstRate;
        item.sgst_rate = taxRes.sgstRate;
        item.igst_rate = taxRes.igstRate;
        item.cgst_amount = taxRes.cgstAmount;
        item.sgst_amount = taxRes.sgstAmount;
        item.igst_amount = taxRes.igstAmount;

        cgstTotal += taxRes.cgstAmount;
        sgstTotal += taxRes.sgstAmount;
        igstTotal += taxRes.igstAmount;
      }

      for (const svc of serviceItems) {
        const svcAmount = (Number(svc.qty) || 1) * (Number(svc.rate) || 0);
        svc.amount = Math.round(svcAmount * 100) / 100;
        subtotal += svc.amount;
      }

      const totalTax = cgstTotal + sgstTotal + igstTotal;
      const totalAmount = Math.round((subtotal + totalTax) * 100) / 100;

      // Insert Purchase Order Header
      const poRes = await manager.query(
        `INSERT INTO purchase_orders (
          company_id, unit_id, fy_id, po_no, po_date, po_type, entry_no,
          supplier_id, supplier_address, delivery_unit_id, ref_doc_no,
          payment_terms, delivery_terms, status, total_qty, subtotal_amount,
          tax_amount, total_amount, remarks, created_by
        ) VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9, $10, $11, $12, $13, 'DRAFT', $14, $15, $16, $17, $18, $19)
        RETURNING *`,
        [
          user.companyId,
          header.delivery_unit_id || user.unitId,
          user.fyId,
          poNo,
          header.po_date || new Date(),
          header.po_type || 'Purchase Order-N',
          header.entry_no || poNo,
          header.supplier_id,
          header.supplier_address || '',
          header.delivery_unit_id || user.unitId,
          header.ref_doc_no || '',
          header.payment_terms || '30 Days',
          header.delivery_terms || 'Ex-Works',
          totalQty,
          subtotal,
          totalTax,
          totalAmount,
          header.remarks || '',
          user.userId,
        ],
      );

      const createdPO = poRes[0];

      // Insert PO Items
      for (const item of items) {
        await manager.query(
          `INSERT INTO po_items (
            po_id, indent_item_id, item_id, item_code, item_name, uom,
            qty, rate, discount_pct, delivery_date, tolerance_pct, tc_required,
            hsn_code, gst_template_id, cgst_rate, sgst_rate, igst_rate,
            cgst_amount, sgst_amount, igst_amount, amount, description
          ) VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9, $10, $11, $12, $13, $14, $15, $16, $17, $18, $19, $20, $21, $22)`,
          [
            createdPO.id,
            item.indent_item_id || null,
            item.item_id,
            item.item_code || '',
            item.item_name || '',
            item.uom || 'KG',
            item.qty,
            item.rate,
            item.discount_pct || 0,
            item.delivery_date || null,
            item.tolerance_pct || 0,
            item.tc_required || false,
            item.hsn_code || '',
            item.gst_template_id || null,
            item.cgst_rate || 0,
            item.sgst_rate || 0,
            item.igst_rate || 0,
            item.cgst_amount || 0,
            item.sgst_amount || 0,
            item.igst_amount || 0,
            item.amount,
            item.description || '',
          ],
        );
      }

      // Insert Service Items if any
      for (const svc of serviceItems) {
        await manager.query(
          `INSERT INTO po_service_items (po_id, service_item_id, qty, rate, amount, remarks)
           VALUES ($1, $2, $3, $4, $5, $6)`,
          [createdPO.id, svc.service_item_id, svc.qty || 1, svc.rate, svc.amount, svc.remarks || ''],
        );
      }

      return this.getPOById(createdPO.id, manager);
    });
  }

  async getPOById(id: string, manager?: EntityManager) {
    const em = manager || this.dataSource.manager;
    const po = await em.query(
      `SELECT po.*, s.name as supplier_name, s.gstin as supplier_gstin, s.state_code as supplier_state_code,
              u.name as delivery_unit_name
       FROM purchase_orders po
       LEFT JOIN suppliers s ON s.id = po.supplier_id
       LEFT JOIN units u ON u.id = po.delivery_unit_id
       WHERE po.id = $1`,
      [id],
    );

    if (!po || po.length === 0) {
      throw new NotFoundException(`Purchase Order ${id} not found`);
    }

    const items = await em.query(`SELECT * FROM po_items WHERE po_id = $1 ORDER BY id ASC`, [id]);
    const serviceItems = await em.query(`SELECT * FROM po_service_items WHERE po_id = $1`, [id]);
    const attachments = await em.query(`SELECT * FROM document_attachments WHERE doc_type = 'PO' AND doc_id = $1`, [id]);

    return {
      header: po[0],
      items,
      serviceItems,
      attachments,
    };
  }

  async getPORegister(companyId: string, filters: any) {
    const page = Math.max(1, Number(filters.page) || 1);
    const limit = Math.max(1, Number(filters.limit) || 25);
    const offset = (page - 1) * limit;

    const whereClauses: string[] = ['po.company_id = $1'];
    const params: any[] = [companyId];
    let idx = 2;

    if (filters.status && filters.status !== 'ALL') {
      whereClauses.push(`po.status = $${idx++}`);
      params.push(filters.status);
    }
    if (filters.search) {
      whereClauses.push(`(po.po_no ILIKE $${idx} OR s.name ILIKE $${idx})`);
      params.push(`%${filters.search}%`);
      idx++;
    }

    const whereStr = `WHERE ${whereClauses.join(' AND ')}`;

    const countRes = await this.dataSource.query(
      `SELECT COUNT(*)::int as total FROM purchase_orders po LEFT JOIN suppliers s ON s.id = po.supplier_id ${whereStr}`,
      params,
    );
    const total = countRes[0]?.total || 0;

    const items = await this.dataSource.query(
      `SELECT po.*, s.name as supplier_name 
       FROM purchase_orders po 
       LEFT JOIN suppliers s ON s.id = po.supplier_id 
       ${whereStr} 
       ORDER BY po.po_date DESC, po.created_at DESC 
       LIMIT $${idx++} OFFSET $${idx++}`,
      [...params, limit, offset],
    );

    return { items, total, page, limit, totalPages: Math.ceil(total / limit) };
  }

  // =========================================================================
  // RATE HISTORY POPUP
  // =========================================================================

  async getItemRateHistory(companyId: string, itemId: string) {
    return this.dataSource.query(
      `SELECT poi.rate, poi.qty, poi.uom, po.po_no, po.po_date, s.name as supplier_name
       FROM po_items poi
       JOIN purchase_orders po ON po.id = poi.po_id
       LEFT JOIN suppliers s ON s.id = po.supplier_id
       WHERE po.company_id = $1 AND poi.item_id = $2 AND po.status = 'APPROVED'
       ORDER BY po.po_date DESC
       LIMIT 10`,
      [companyId, itemId],
    );
  }

  // =========================================================================
  // LOAD FROM PURCHASE INDENT & LOAD FROM QUOTATION
  // =========================================================================

  async getPendingIndents(companyId: string) {
    return this.dataSource.query(
      `SELECT pi.id, pi.indent_no, pi.indent_date, pi.department_id, d.name as dept_name,
              pii.id as indent_item_id, pii.item_id, pii.required_qty, pii.uom,
              p.code as item_code, p.name as item_name, p.standard_rate
       FROM purchase_indents pi
       JOIN purchase_indent_items pii ON pii.indent_id = pi.id
       JOIN purchase_items p ON p.id = pii.item_id
       LEFT JOIN departments d ON d.id = pi.department_id
       WHERE pi.company_id = $1 AND pi.status = 'APPROVED' AND (pii.po_qty < pii.required_qty)
       ORDER BY pi.indent_date DESC`,
      [companyId],
    );
  }

  async getApprovedQuotations(companyId: string, supplierId?: string) {
    let query = `
      SELECT qe.id as quotation_id, qe.quotation_no, qe.quotation_date, qe.supplier_id, s.name as supplier_name,
             qi.item_id, qi.qty, qi.rate, qi.discount_pct, qi.amount,
             p.code as item_code, p.name as item_name, p.uom
      FROM quotation_entries qe
      JOIN quotation_items qi ON qi.quotation_id = qe.id
      JOIN purchase_items p ON p.id = qi.item_id
      LEFT JOIN suppliers s ON s.id = qe.supplier_id
      WHERE qe.company_id = $1 AND qe.status = 'APPROVED'
    `;
    const params: any[] = [companyId];
    if (supplierId) {
      query += ` AND qe.supplier_id = $2`;
      params.push(supplierId);
    }
    return this.dataSource.query(query, params);
  }

  // =========================================================================
  // QUOTATION COMPARE MATRIX
  // =========================================================================

  async getQuotationCompareMatrix(rfqId: string) {
    return this.dataSource.query(
      `SELECT qe.id as quote_id, qe.quotation_no, s.name as supplier_name,
              qi.item_id, p.name as item_name, qi.qty, qi.rate, qi.discount_pct, qi.amount, qi.lead_time_days
       FROM quotation_entries qe
       JOIN quotation_items qi ON qi.quotation_id = qe.id
       JOIN purchase_items p ON p.id = qi.item_id
       LEFT JOIN suppliers s ON s.id = qe.supplier_id
       WHERE qe.rfq_id = $1
       ORDER BY qi.item_id, qi.rate ASC`,
      [rfqId],
    );
  }
}
