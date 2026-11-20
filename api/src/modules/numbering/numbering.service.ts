import { Injectable, BadRequestException } from '@nestjs/common';
import { DataSource, EntityManager } from 'typeorm';

@Injectable()
export class NumberingService {
  constructor(private dataSource: DataSource) {}

  /**
   * Generates next sequential document number atomically inside a transaction.
   * Format: PREFIX/00159/26-27
   */
  async generateNextDocNo(
    companyId: string,
    fyId: string,
    docType: string,
    manager?: EntityManager,
  ): Promise<string> {
    const em = manager || this.dataSource.manager;

    // Check if stored function next_doc_no exists and execute, or fallback to query
    try {
      const res = await em.query(`SELECT next_doc_no($1, $2, $3) as doc_no`, [
        companyId,
        fyId,
        docType,
      ]);
      if (res && res.length > 0 && res[0].doc_no) {
        return res[0].doc_no;
      }
    } catch {
      // Fallback row-lock logic
    }

    // Get FY code
    let fyCode = '';
    if (fyId) {
      const fyRes = await em.query(`SELECT code FROM financial_years WHERE id = $1`, [fyId]);
      if (fyRes && fyRes.length > 0) {
        fyCode = fyRes[0].code;
      }
    }

    // Lock and get series record
    const seriesList = await em.query(
      `SELECT * FROM number_series 
       WHERE company_id = $1 AND doc_type = $2 AND is_active = true 
       FOR UPDATE`,
      [companyId, docType],
    );

    let nextVal = 1;
    let prefix = docType.toUpperCase();
    let padding = 5;

    if (seriesList && seriesList.length > 0) {
      const series = seriesList[0];
      nextVal = Number(series.current_no) + 1;
      prefix = series.prefix || prefix;
      padding = Number(series.padding_length) || 5;

      await em.query(
        `UPDATE number_series SET current_no = $1, updated_at = CURRENT_TIMESTAMP WHERE id = $2`,
        [nextVal, series.id],
      );
    } else {
      await em.query(
        `INSERT INTO number_series (company_id, fy_id, doc_type, prefix, current_no, padding_length)
         VALUES ($1, $2, $3, $4, 1, 5)`,
        [companyId, fyId, docType, prefix],
      );
    }

    const formattedSeq = String(nextVal).padStart(padding, '0');
    return fyCode ? `${prefix}/${formattedSeq}/${fyCode}` : `${prefix}/${formattedSeq}`;
  }

  async previewNextDocNo(companyId: string, fyId: string, docType: string): Promise<string> {
    let fyCode = '';
    if (fyId) {
      const fyRes = await this.dataSource.query(
        `SELECT code FROM financial_years WHERE id = $1`,
        [fyId],
      );
      if (fyRes && fyRes.length > 0) {
        fyCode = fyRes[0].code;
      }
    }

    const series = await this.dataSource.query(
      `SELECT * FROM number_series WHERE company_id = $1 AND doc_type = $2 AND is_active = true LIMIT 1`,
      [companyId, docType],
    );

    const nextVal = series && series.length > 0 ? Number(series[0].current_no) + 1 : 1;
    const prefix = series && series.length > 0 ? series[0].prefix : docType.toUpperCase();
    const padding = series && series.length > 0 ? Number(series[0].padding_length) : 5;

    const formattedSeq = String(nextVal).padStart(padding, '0');
    return fyCode ? `${prefix}/${formattedSeq}/${fyCode}` : `${prefix}/${formattedSeq}`;
  }

  async listNumberSeries(companyId: string) {
    return this.dataSource.query(
      `SELECT ns.*, fy.code as fy_code, u.name as unit_name
       FROM number_series ns
       LEFT JOIN financial_years fy ON fy.id = ns.fy_id
       LEFT JOIN units u ON u.id = ns.unit_id
       WHERE ns.company_id = $1
       ORDER BY ns.doc_type ASC`,
      [companyId],
    );
  }
}
