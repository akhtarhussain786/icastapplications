import { Injectable, BadRequestException } from '@nestjs/common';
import { DataSource, EntityManager } from 'typeorm';

export type StockType = 'RM' | 'FG' | 'Pattern' | 'Core' | 'Consumable' | 'Scrap';

export interface StockPostingEntry {
  companyId: string;
  unitId: string;
  fyId?: string;
  itemId: string;
  itemCode: string;
  itemName?: string;
  stockType: StockType;
  locationId?: string;
  locationName?: string;
  batchHeatNo?: string;
  qtyIn?: number;
  qtyOut?: number;
  uom?: string;
  rate?: number;
  amount?: number;
  sourceDocType: string;
  sourceDocId: string;
  sourceDocNo: string;
  userId?: string;
}

@Injectable()
export class StockLedgerService {
  constructor(private dataSource: DataSource) {}

  /**
   * Posts an entry to stock ledger inside an active or new database transaction.
   */
  async postEntry(entry: StockPostingEntry, manager?: EntityManager): Promise<any> {
    const em = manager || this.dataSource.manager;

    const qtyIn = Number(entry.qtyIn) || 0;
    const qtyOut = Number(entry.qtyOut) || 0;
    const rate = Number(entry.rate) || 0;
    const amount = Number(entry.amount) || (qtyIn > 0 ? qtyIn * rate : qtyOut * rate);

    if (qtyIn <= 0 && qtyOut <= 0) {
      throw new BadRequestException('Stock entry must have either qty_in or qty_out greater than zero');
    }

    const res = await em.query(
      `INSERT INTO stock_ledger (
        company_id, unit_id, fy_id, item_id, item_code, item_name,
        stock_type, location_id, location_name, batch_heat_no,
        qty_in, qty_out, uom, rate, amount,
        source_doc_type, source_doc_id, source_doc_no, created_by
      ) VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9, $10, $11, $12, $13, $14, $15, $16, $17, $18, $19)
      RETURNING *`,
      [
        entry.companyId,
        entry.unitId,
        entry.fyId || null,
        entry.itemId,
        entry.itemCode,
        entry.itemName || '',
        entry.stockType,
        entry.locationId || null,
        entry.locationName || null,
        entry.batchHeatNo || null,
        qtyIn,
        qtyOut,
        entry.uom || 'NOS',
        rate,
        amount,
        entry.sourceDocType,
        entry.sourceDocId,
        entry.sourceDocNo,
        entry.userId || null,
      ],
    );

    return res[0];
  }

  async getBalance(companyId: string, unitId: string, itemId: string, batchHeatNo?: string) {
    let query = `
      SELECT 
        item_id, item_code, item_name, stock_type, uom,
        COALESCE(SUM(qty_in), 0) - COALESCE(SUM(qty_out), 0) as current_balance,
        CASE WHEN SUM(qty_in) > 0 THEN ROUND(SUM(amount) / SUM(qty_in), 4) ELSE 0 END as avg_rate
      FROM stock_ledger
      WHERE company_id = $1 AND unit_id = $2 AND item_id = $3
    `;
    const params: any[] = [companyId, unitId, itemId];

    if (batchHeatNo) {
      query += ` AND batch_heat_no = $4`;
      params.push(batchHeatNo);
    }

    query += ` GROUP BY item_id, item_code, item_name, stock_type, uom`;

    const res = await this.dataSource.query(query, params);
    if (!res || res.length === 0) {
      return {
        itemId,
        currentBalance: 0,
        avgRate: 0,
      };
    }

    return {
      itemId: res[0].item_id,
      itemCode: res[0].item_code,
      itemName: res[0].item_name,
      stockType: res[0].stock_type,
      uom: res[0].uom,
      currentBalance: Number(res[0].current_balance),
      avgRate: Number(res[0].avg_rate),
    };
  }

  async getLedgerRegister(
    companyId: string,
    unitId: string,
    filters: {
      itemId?: string;
      stockType?: StockType;
      batchHeatNo?: string;
      fromDate?: string;
      toDate?: string;
      page?: number;
      limit?: number;
    },
  ) {
    const page = Math.max(1, Number(filters.page) || 1);
    const limit = Math.max(1, Number(filters.limit) || 25);
    const offset = (page - 1) * limit;

    const whereClauses: string[] = ['company_id = $1', 'unit_id = $2'];
    const params: any[] = [companyId, unitId];
    let idx = 3;

    if (filters.itemId) {
      whereClauses.push(`item_id = $${idx++}`);
      params.push(filters.itemId);
    }

    if (filters.stockType) {
      whereClauses.push(`stock_type = $${idx++}`);
      params.push(filters.stockType);
    }

    if (filters.batchHeatNo) {
      whereClauses.push(`batch_heat_no ILIKE $${idx++}`);
      params.push(`%${filters.batchHeatNo}%`);
    }

    if (filters.fromDate) {
      whereClauses.push(`posting_date >= $${idx++}`);
      params.push(filters.fromDate);
    }

    if (filters.toDate) {
      whereClauses.push(`posting_date <= $${idx++}`);
      params.push(filters.toDate);
    }

    const whereStr = `WHERE ${whereClauses.join(' AND ')}`;

    const countRes = await this.dataSource.query(
      `SELECT COUNT(*)::int as total FROM stock_ledger ${whereStr}`,
      params,
    );
    const total = countRes[0]?.total || 0;

    const items = await this.dataSource.query(
      `SELECT * FROM stock_ledger ${whereStr} ORDER BY posting_date DESC, created_at DESC LIMIT $${idx++} OFFSET $${idx++}`,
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

  async getStockSummary(companyId: string, unitId: string, stockType?: StockType) {
    let query = `
      SELECT 
        stock_type,
        COUNT(DISTINCT item_id)::int as total_items,
        SUM(qty_in - qty_out) as total_qty,
        SUM(amount) as total_valuation
      FROM stock_ledger
      WHERE company_id = $1 AND unit_id = $2
    `;
    const params: any[] = [companyId, unitId];

    if (stockType) {
      query += ` AND stock_type = $3`;
      params.push(stockType);
    }

    query += ` GROUP BY stock_type ORDER BY stock_type ASC`;

    return this.dataSource.query(query, params);
  }
}
