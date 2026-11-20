import { Injectable, NotFoundException } from '@nestjs/common';
import { DataSource } from 'typeorm';

@Injectable()
export class PatternShopService {
  constructor(private dataSource: DataSource) {}

  async getPatternShopDashboard(companyId: string) {
    return this.dataSource.query(
      `SELECT p.id, p.code, p.name, p.material, p.cavity_count, p.status, p.location,
              p.total_life_cycles, p.current_life_cycles,
              CASE WHEN p.total_life_cycles > 0 
                   THEN ROUND((p.current_life_cycles::numeric / p.total_life_cycles::numeric) * 100, 1) 
                   ELSE 0 
              END as life_used_pct,
              c.name as customer_name
       FROM patterns p
       LEFT JOIN customers c ON c.id = p.customer_id
       WHERE p.company_id = $1 AND p.is_active = true
       ORDER BY p.code ASC`,
      [companyId],
    );
  }

  async releasePattern(patternId: string, moldlineId: string, user: any) {
    return this.dataSource.transaction(async (manager) => {
      const releaseNo = `REL-${Date.now().toString().slice(-6)}`;

      await manager.query(
        `INSERT INTO pattern_releases (company_id, release_no, pattern_id, molding_line_id, released_by)
         VALUES ($1, $2, $3, $4, $5)`,
        [user.companyId, releaseNo, patternId, moldlineId, user.userId],
      );

      await manager.query(
        `UPDATE patterns SET status = 'ON_MOLDLINE' WHERE id = $1`,
        [patternId],
      );

      return { success: true, releaseNo };
    });
  }

  async returnPattern(patternId: string, moldsProduced: number, condition: string, user: any) {
    return this.dataSource.transaction(async (manager) => {
      const returnNo = `RET-${Date.now().toString().slice(-6)}`;

      await manager.query(
        `INSERT INTO pattern_returns (company_id, return_no, pattern_id, return_date, molds_produced, condition_on_return)
         VALUES ($1, $2, $3, CURRENT_DATE, $4, $5)`,
        [user.companyId, returnNo, patternId, moldsProduced, condition],
      );

      await manager.query(
        `UPDATE patterns 
         SET status = 'ACTIVE', current_life_cycles = current_life_cycles + $1 
         WHERE id = $2`,
        [moldsProduced, patternId],
      );

      return { success: true, returnNo, moldsProduced };
    });
  }

  async resetToolLife(patternId: string, newLifeCycles: number, reason: string, user: any) {
    return this.dataSource.transaction(async (manager) => {
      await manager.query(
        `INSERT INTO tool_life_resets (company_id, pattern_id, reset_reason, reset_date, new_life_cycles, created_by)
         VALUES ($1, $2, $3, CURRENT_DATE, $4, $5)`,
        [user.companyId, patternId, reason, newLifeCycles, user.userId],
      );

      await manager.query(
        `UPDATE patterns SET current_life_cycles = 0, total_life_cycles = $1 WHERE id = $2`,
        [newLifeCycles, patternId],
      );

      return { success: true, newLifeCycles };
    });
  }
}
