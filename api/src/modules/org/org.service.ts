import { Injectable } from '@nestjs/common';
import { DataSource } from 'typeorm';

@Injectable()
export class OrgService {
  constructor(private dataSource: DataSource) {}

  async getCompanies() {
    return this.dataSource.query(
      `SELECT * FROM companies WHERE is_active = true ORDER BY name ASC`,
    );
  }

  async getUnits(companyId: string) {
    return this.dataSource.query(
      `SELECT * FROM units WHERE company_id = $1 AND is_active = true ORDER BY name ASC`,
      [companyId],
    );
  }

  async getFinancialYears(companyId: string) {
    return this.dataSource.query(
      `SELECT * FROM financial_years WHERE company_id = $1 ORDER BY start_date DESC`,
      [companyId],
    );
  }

  async getDepartments(companyId: string) {
    return this.dataSource.query(
      `SELECT * FROM departments WHERE company_id = $1 AND is_active = true ORDER BY name ASC`,
      [companyId],
    );
  }

  async getShifts(companyId: string) {
    return this.dataSource.query(
      `SELECT * FROM shifts WHERE company_id = $1 AND is_active = true ORDER BY start_time ASC`,
      [companyId],
    );
  }

  async getRoles(companyId?: string) {
    return this.dataSource.query(
      `SELECT * FROM roles WHERE is_active = true ORDER BY name ASC`,
    );
  }
}
