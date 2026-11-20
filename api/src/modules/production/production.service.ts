import { Injectable, NotFoundException, BadRequestException } from '@nestjs/common';
import { DataSource } from 'typeorm';
import { NumberingService } from '../numbering/numbering.service';
import { StockLedgerService } from '../stock-ledger/stock-ledger.service';

@Injectable()
export class ProductionService {
  constructor(
    private dataSource: DataSource,
    private numberingService: NumberingService,
    private stockService: StockLedgerService,
  ) {}

  // =========================================================================
  // MELTING ENTRY & CHARGE MIX
  // =========================================================================

  async createMeltingEntry(body: any, user: any) {
    return this.dataSource.transaction(async (manager) => {
      const heatNo = await this.numberingService.generateNextDocNo(
        user.companyId,
        user.fyId,
        'MELT',
        manager,
      );

      const header = body.header || {};
      const chargeMix = body.chargeMix || [];

      let totalChargeKg = 0;
      for (const cm of chargeMix) {
        totalChargeKg += Number(cm.weight_kg) || 0;
      }

      const pStart = Number(header.power_start_kwh) || 0;
      const pEnd = Number(header.power_end_kwh) || 0;
      const pConsumed = pEnd > pStart ? pEnd - pStart : Number(header.power_consumed_kwh) || 0;

      const meltRes = await manager.query(
        `INSERT INTO melting_entries (
          company_id, unit_id, fy_id, heat_no, melt_date, shift_id,
          furnace_id, metal_id, tap_temperature, total_charge_weight_kg,
          liquid_metal_weight_kg, power_start_kwh, power_end_kwh, power_consumed_kwh,
          status, remarks, created_by
        ) VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9, $10, $11, $12, $13, $14, 'MELTED', $15, $16)
        RETURNING *`,
        [
          user.companyId,
          user.unitId,
          user.fyId,
          heatNo,
          header.melt_date || new Date(),
          header.shift_id || null,
          header.furnace_id,
          header.metal_id,
          header.tap_temperature || 1420.0,
          totalChargeKg,
          header.liquid_metal_weight_kg || totalChargeKg * 0.95,
          pStart,
          pEnd,
          pConsumed,
          header.remarks || '',
          user.userId,
        ],
      );

      const createdMelt = meltRes[0];

      // Insert charge mix items and deduct raw materials from stock ledger
      for (const cm of chargeMix) {
        const weightKg = Number(cm.weight_kg) || 0;
        await manager.query(
          `INSERT INTO melting_charge_mix (melting_id, item_id, item_type, weight_kg, rate_per_kg)
           VALUES ($1, $2, $3, $4, $5)`,
          [createdMelt.id, cm.item_id, cm.item_type || 'RM', weightKg, cm.rate_per_kg || 0],
        );

        if (weightKg > 0) {
          await this.stockService.postEntry(
            {
              companyId: user.companyId,
              unitId: user.unitId,
              fyId: user.fyId,
              itemId: cm.item_id,
              itemCode: cm.item_code || 'CHARGE',
              itemName: cm.item_name || 'Furnace Charge',
              stockType: cm.item_type === 'RETURNS' ? 'Scrap' : 'RM',
              batchHeatNo: cm.batch_no || heatNo,
              qtyIn: 0,
              qtyOut: weightKg,
              uom: 'KG',
              rate: Number(cm.rate_per_kg) || 0,
              amount: weightKg * (Number(cm.rate_per_kg) || 0),
              sourceDocType: 'MELTING_CHARGE',
              sourceDocId: createdMelt.id,
              sourceDocNo: heatNo,
              userId: user.userId,
            },
            manager,
          );
        }
      }

      // Automatically create initial Chemical Analysis record
      const c = Number(body.chemical?.c_pct) || 3.65;
      const si = Number(body.chemical?.si_pct) || 2.45;
      const p = Number(body.chemical?.p_pct) || 0.035;
      const ce = c + (si + p) / 3;

      await manager.query(
        `INSERT INTO chemical_analyses (
          company_id, melting_id, heat_no, sample_type,
          c_pct, si_pct, mn_pct, p_pct, s_pct, cr_pct, ni_pct, mo_pct, cu_pct, mg_pct, ce_pct, status
        ) VALUES ($1, $2, $3, 'FINAL', $4, $5, $6, $7, $8, $9, $10, $11, $12, $13, $14, 'PASSED')`,
        [
          user.companyId,
          createdMelt.id,
          heatNo,
          c,
          si,
          Number(body.chemical?.mn_pct) || 0.45,
          p,
          Number(body.chemical?.s_pct) || 0.012,
          Number(body.chemical?.cr_pct) || 0.04,
          Number(body.chemical?.ni_pct) || 0.02,
          Number(body.chemical?.mo_pct) || 0.01,
          Number(body.chemical?.cu_pct) || 0.05,
          Number(body.chemical?.mg_pct) || 0.045,
          Math.round(ce * 1000) / 1000,
        ],
      );

      return {
        melting: createdMelt,
        heatNo,
      };
    });
  }

  // =========================================================================
  // POURING ENTRY
  // =========================================================================

  async createPouringEntry(body: any, user: any) {
    const pouringNo = `POUR-${Date.now().toString().slice(-6)}`;
    const res = await this.dataSource.query(
      `INSERT INTO pouring_entries (
        company_id, unit_id, melting_id, ladle_id, pouring_no, pouring_date,
        pouring_temp, casting_id, mold_count, poured_weight_kg, inoculation_details
      ) VALUES ($1, $2, $3, $4, $5, CURRENT_DATE, $6, $7, $8, $9, $10)
      RETURNING *`,
      [
        user.companyId,
        user.unitId,
        body.meltingId,
        body.ladleId || null,
        pouringNo,
        body.pouringTemp || 1390.0,
        body.castingId,
        body.moldCount || 1,
        body.pouredWeightKg || 0,
        body.inoculationDetails || 'Stream Inoculation with FeSi 0.2%',
      ],
    );
    return res[0];
  }

  // =========================================================================
  // CASTING REJECTION ENTRY
  // =========================================================================

  async recordCastingRejection(body: any, user: any) {
    const rejNo = `REJ-${Date.now().toString().slice(-6)}`;
    const res = await this.dataSource.query(
      `INSERT INTO casting_rejections (
        company_id, rejection_no, heat_no, casting_id, rejection_stage,
        rejection_reason_id, qty, weight_kg, remarks
      ) VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9)
      RETURNING *`,
      [
        user.companyId,
        rejNo,
        body.heatNo,
        body.castingId,
        body.rejectionStage || 'QC',
        body.rejectionReasonId,
        body.qty || 1,
        body.weightKg || 0,
        body.remarks || '',
      ],
    );
    return res[0];
  }

  // =========================================================================
  // HEAT CLEARANCE
  // =========================================================================

  async getHeatClearanceDetails(heatNo: string, companyId: string) {
    const melts = await this.dataSource.query(
      `SELECT m.*, met.name as metal_name, met.grade as metal_grade, f.name as furnace_name
       FROM melting_entries m
       LEFT JOIN metals met ON met.id = m.metal_id
       LEFT JOIN furnaces f ON f.id = m.furnace_id
       WHERE m.heat_no = $1 AND m.company_id = $2`,
      [heatNo, companyId],
    );

    if (!melts || melts.length === 0) {
      throw new NotFoundException(`Heat ${heatNo} not found`);
    }

    const chem = await this.dataSource.query(
      `SELECT * FROM chemical_analyses WHERE heat_no = $1 ORDER BY tested_at DESC LIMIT 1`,
      [heatNo],
    );

    const mech = await this.dataSource.query(
      `SELECT * FROM mechanical_analyses WHERE heat_no = $1 ORDER BY tested_at DESC LIMIT 1`,
      [heatNo],
    );

    const micro = await this.dataSource.query(
      `SELECT * FROM micro_analyses WHERE heat_no = $1 ORDER BY tested_at DESC LIMIT 1`,
      [heatNo],
    );

    return {
      heat: melts[0],
      chemical: chem[0] || null,
      mechanical: mech[0] || null,
      micro: micro[0] || null,
      isCleared: chem.length > 0 && chem[0].status === 'PASSED',
    };
  }

  // =========================================================================
  // PLANNING VS ACTUAL DASHBOARD
  // =========================================================================

  async getPlanningVsActual(companyId: string) {
    const moldPlans = await this.dataSource.query(
      `SELECT dmp.plan_no, dmp.plan_date, c.name as casting_name,
              dmpi.planned_molds, dmpi.actual_molds
       FROM daily_mold_plans dmp
       JOIN daily_mold_plan_items dmpi ON dmpi.plan_id = dmp.id
       JOIN castings c ON c.id = dmpi.casting_id
       WHERE dmp.company_id = $1
       ORDER BY dmp.plan_date DESC
       LIMIT 10`,
      [companyId],
    );

    const meltPlans = await this.dataSource.query(
      `SELECT dmp.plan_no, dmp.plan_date, f.name as furnace_name, met.name as metal_name,
              dmp.planned_heats, dmp.planned_tonnage,
              COUNT(me.id)::int as actual_heats,
              COALESCE(SUM(me.total_charge_weight_kg) / 1000.0, 0) as actual_tonnage
       FROM daily_melt_pour_plans dmp
       LEFT JOIN furnaces f ON f.id = dmp.furnace_id
       LEFT JOIN metals met ON met.id = dmp.metal_id
       LEFT JOIN melting_entries me ON me.furnace_id = dmp.furnace_id AND me.melt_date = dmp.plan_date
       WHERE dmp.company_id = $1
       GROUP BY dmp.id, dmp.plan_no, dmp.plan_date, f.name, met.name, dmp.planned_heats, dmp.planned_tonnage
       ORDER BY dmp.plan_date DESC
       LIMIT 10`,
      [companyId],
    );

    return {
      moldPlanning: moldPlans,
      meltingPlanning: meltPlans,
    };
  }
}
