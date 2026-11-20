import { Injectable, BadRequestException, NotFoundException } from '@nestjs/common';
import { DataSource } from 'typeorm';
import { UserContext } from '../../common/decorators/current-user.decorator';
import { NumberingService } from '../numbering/numbering.service';
import { StockLedgerService } from '../stock-ledger/stock-ledger.service';

@Injectable()
export class QcService {
  constructor(
    private readonly dataSource: DataSource,
    private readonly numberingService: NumberingService,
    private readonly stockLedgerService: StockLedgerService,
  ) {}

  /**
   * Generate Mill Test Certificate (TC) pulling chemical + mechanical + micro analyses
   */
  async generateTestCertificate(dto: any, user: UserContext) {
    return this.dataSource.transaction(async (manager) => {
      const tcNo = await this.numberingService.getNextDocNo('TC', user.companyId, user.fyId);

      // Verify or query chemical analysis
      const chemRes = await manager.query(
        `SELECT * FROM chemical_analyses WHERE heat_no = $1 AND company_id = $2 ORDER BY created_at DESC LIMIT 1`,
        [dto.heatNo, user.companyId],
      );
      const chemId = chemRes && chemRes.length > 0 ? chemRes[0].id : null;

      // Verify or query mechanical analysis
      const mechRes = await manager.query(
        `SELECT * FROM mechanical_analyses WHERE heat_no = $1 AND company_id = $2 ORDER BY created_at DESC LIMIT 1`,
        [dto.heatNo, user.companyId],
      );
      const mechId = mechRes && mechRes.length > 0 ? mechRes[0].id : null;

      const tcRes = await manager.query(
        `INSERT INTO test_certificates
         (company_id, unit_id, tc_no, tc_date, sales_invoice_id, casting_id, customer_id, heat_no,
          chem_analysis_id, mech_analysis_id, heat_treatment_details, remarks, certified_by, status)
         VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9, $10, $11, $12, $13, 'ISSUED')
         RETURNING *`,
        [
          user.companyId,
          user.unitId,
          tcNo,
          dto.tcDate || new Date().toISOString().split('T')[0],
          dto.salesInvoiceId || null,
          dto.castingId,
          dto.customerId,
          dto.heatNo,
          chemId,
          mechId,
          dto.heatTreatmentDetails || 'Normalized at 900°C for 2 hrs, Air Cooled',
          dto.remarks || 'Material complies with specification EN-GJS-400-12 / IS 1865:1991 SG 400/12',
          user.userId,
        ],
      );

      return tcRes[0];
    });
  }

  /**
   * Convert Rejection to RM (posts rejected casting scrap directly to Foundry Returns stock)
   */
  async convertRejectionToRm(dto: any, user: UserContext) {
    return this.dataSource.transaction(async (manager) => {
      const convNo = await this.numberingService.getNextDocNo('REJ_TO_RM', user.companyId, user.fyId);

      const res = await manager.query(
        `INSERT INTO convert_rejections_to_rm
         (company_id, conversion_no, conversion_date, casting_rejection_id, casting_id, qty, weight_kg, target_returns_item_id, status, created_by)
         VALUES ($1, $2, $3, $4, $5, $6, $7, $8, 'COMPLETED', $9)
         RETURNING *`,
        [
          user.companyId,
          convNo,
          dto.conversionDate || new Date().toISOString().split('T')[0],
          dto.castingRejectionId || null,
          dto.castingId,
          dto.qty,
          dto.weightKg,
          dto.targetReturnsItemId,
          user.userId,
        ],
      );

      const convRecord = res[0];

      // Credit stock ledger for Foundry Returns Scrap
      await this.stockLedgerService.postStockMovement({
        companyId: user.companyId,
        unitId: user.unitId,
        fyId: user.fyId,
        postingDate: dto.conversionDate || new Date().toISOString().split('T')[0],
        itemType: 'FOUNDRY_RETURNS',
        itemId: dto.targetReturnsItemId,
        batchHeatNo: dto.heatNo || 'REJ-RECYCLE',
        location: 'FOUNDRY_RETURNS_SCRAP_YARD',
        qtyIn: dto.weightKg,
        qtyOut: 0,
        unitRate: dto.ratePerKg || 38.0,
        sourceDocType: 'REJ_TO_RM',
        sourceDocId: convRecord.id,
        remarks: `Converted ${dto.qty} rejected castings (${dto.weightKg} kg) to Foundry Returns`,
      });

      return convRecord;
    });
  }

  /**
   * Record Sand Testing
   */
  async recordSandTesting(dto: any, user: UserContext) {
    const testNo = await this.numberingService.getNextDocNo('SAND_TEST', user.companyId, user.fyId);

    const res = await this.dataSource.query(
      `INSERT INTO sand_testings
       (company_id, test_no, test_date, sand_type_id, green_compressive_strength, moisture_pct, permeability_no, compactability_pct, status)
       VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9)
       RETURNING *`,
      [
        user.companyId,
        testNo,
        dto.testDate || new Date().toISOString().split('T')[0],
        dto.sandTypeId,
        dto.greenCompressiveStrength,
        dto.moisturePct,
        dto.permeabilityNo,
        dto.compactabilityPct,
        dto.status || 'PASSED',
      ],
    );

    return res[0];
  }

  /**
   * Record RAC (Rejection Analysis Committee) Entry
   */
  async recordRacEntry(dto: any, user: UserContext) {
    const racNo = await this.numberingService.getNextDocNo('RAC', user.companyId, user.fyId);

    const res = await this.dataSource.query(
      `INSERT INTO rac_entries
       (company_id, rac_no, heat_no, root_cause, corrective_action, preventive_action, status)
       VALUES ($1, $2, $3, $4, $5, $6, 'OPEN')
       RETURNING *`,
      [
        user.companyId,
        racNo,
        dto.heatNo,
        dto.rootCause,
        dto.correctiveAction,
        dto.preventiveAction,
      ],
    );

    return res[0];
  }

  /**
   * Get Full Test Certificate details with spectro and mechanical properties
   */
  async getTcDetails(tcId: string, companyId: string) {
    const res = await this.dataSource.query(
      `SELECT tc.*, c.customer_name, cas.casting_code, cas.casting_name, cas.drawing_no,
              ca.carbon, ca.silicon, ca.manganese, ca.phosphorus, ca.sulphur, ca.magnesium, ca.chromium, ca.carbon_equivalent,
              ma.tensile_strength_mpa, ma.yield_strength_mpa, ma.elongation_pct, ma.hardness_bhn, ma.impact_joules
       FROM test_certificates tc
       JOIN customers c ON tc.customer_id = c.id
       JOIN castings cas ON tc.casting_id = cas.id
       LEFT JOIN chemical_analyses ca ON tc.chem_analysis_id = ca.id
       LEFT JOIN mechanical_analyses ma ON tc.mech_analysis_id = ma.id
       WHERE tc.id = $1 AND tc.company_id = $2`,
      [tcId, companyId],
    );

    if (!res || res.length === 0) {
      throw new NotFoundException('Test Certificate not found');
    }
    return res[0];
  }
}
