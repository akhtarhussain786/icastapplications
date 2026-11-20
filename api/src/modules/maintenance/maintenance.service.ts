import { Injectable, BadRequestException } from '@nestjs/common';
import { DataSource } from 'typeorm';
import { UserContext } from '../../common/decorators/current-user.decorator';
import { NumberingService } from '../numbering/numbering.service';
import { StockLedgerService } from '../stock-ledger/stock-ledger.service';

@Injectable()
export class MaintenanceService {
  constructor(
    private readonly dataSource: DataSource,
    private readonly numberingService: NumberingService,
    private readonly stockLedgerService: StockLedgerService,
  ) {}

  async logBreakdown(dto: any, user: UserContext) {
    const entryNo = await this.numberingService.getNextDocNo('BREAKDOWN', user.companyId, user.fyId);

    const res = await this.dataSource.query(
      `INSERT INTO equipment_breakdowns
       (company_id, entry_no, equipment_id, breakdown_date, failure_description, action_taken, downtime_hours, status)
       VALUES ($1, $2, $3, $4, $5, $6, $7, 'RESOLVED')
       RETURNING *`,
      [
        user.companyId,
        entryNo,
        dto.equipmentId || '80000000-0000-0000-0000-000000000001',
        dto.breakdownDate || new Date().toISOString().split('T')[0],
        dto.failureDescription,
        dto.actionTaken || 'Replaced hydraulic valve seal and refilled oil',
        dto.downtimeHours || 2.5,
      ],
    );

    return res[0];
  }

  async createPmSchedule(dto: any, user: UserContext) {
    const res = await this.dataSource.query(
      `INSERT INTO pm_schedules
       (company_id, equipment_id, task_description, frequency_days, last_performed_date, next_due_date, status)
       VALUES ($1, $2, $3, $4, $5, $6, 'SCHEDULED')
       RETURNING *`,
      [
        user.companyId,
        dto.equipmentId || '80000000-0000-0000-0000-000000000001',
        dto.taskDescription || 'Induction Furnace Coil Water Flow & Insulation Resistance Check',
        dto.frequencyDays || 30,
        dto.lastPerformedDate || new Date().toISOString().split('T')[0],
        dto.nextDueDate || new Date(Date.now() + 30 * 86400000).toISOString().split('T')[0],
      ],
    );

    return res[0];
  }

  async issueMaintenanceSpare(dto: any, user: UserContext) {
    return this.dataSource.transaction(async (manager) => {
      const issueNo = await this.numberingService.getNextDocNo('SPARE_ISSUE', user.companyId, user.fyId);

      // Post consumable stock movement OUT
      await this.stockLedgerService.postStockMovement({
        companyId: user.companyId,
        unitId: user.unitId,
        fyId: user.fyId,
        postingDate: new Date().toISOString().split('T')[0],
        itemType: 'CONSUMABLE',
        itemId: dto.itemId,
        batchHeatNo: 'MAINT-SPARE',
        location: 'MAINTENANCE_STORES',
        qtyIn: 0,
        qtyOut: dto.qty || 1,
        unitRate: dto.rate || 0,
        sourceDocType: 'SPARE_ISSUE',
        sourceDocId: user.userId,
        remarks: `Spare issued for Equipment ${dto.equipmentName}: ${dto.remarks || ''}`,
      });

      return {
        issueNo,
        equipmentName: dto.equipmentName,
        qty: dto.qty,
        message: 'Spare issued and deducted from consumable stock ledger',
      };
    });
  }
}
