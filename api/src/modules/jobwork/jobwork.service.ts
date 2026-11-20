import { Injectable, BadRequestException, NotFoundException } from '@nestjs/common';
import { DataSource } from 'typeorm';
import { UserContext } from '../../common/decorators/current-user.decorator';
import { NumberingService } from '../numbering/numbering.service';
import { StockLedgerService } from '../stock-ledger/stock-ledger.service';

@Injectable()
export class JobworkService {
  constructor(
    private readonly dataSource: DataSource,
    private readonly numberingService: NumberingService,
    private readonly stockLedgerService: StockLedgerService,
  ) {}

  /**
   * Create Job Out Delivery Challan (JW_OUT)
   */
  async createJobOut(dto: any, user: UserContext) {
    return this.dataSource.transaction(async (manager) => {
      const dcNo = await this.numberingService.getNextDocNo('JW_OUT', user.companyId, user.fyId);

      const res = await manager.query(
        `INSERT INTO job_outs_casting 
         (company_id, unit_id, fy_id, dc_no, dc_date, supplier_id, casting_id, heat_no, sent_qty, sent_weight_kg, process_required, expected_return_date, status)
         VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9, $10, $11, $12, 'SENT')
         RETURNING *`,
        [
          user.companyId,
          user.unitId,
          user.fyId,
          dcNo,
          dto.dcDate || new Date().toISOString().split('T')[0],
          dto.supplierId,
          dto.castingId,
          dto.heatNo || 'HEAT-BATCH',
          dto.sentQty,
          dto.sentWeightKg,
          dto.processRequired,
          dto.expectedReturnDate,
        ],
      );

      const jobOut = res[0];

      // Post stock ledger OUT for the casting
      await this.stockLedgerService.postStockMovement({
        companyId: user.companyId,
        unitId: user.unitId,
        fyId: user.fyId,
        postingDate: dto.dcDate || new Date().toISOString().split('T')[0],
        itemType: 'FG',
        itemId: dto.castingId,
        batchHeatNo: dto.heatNo || 'HEAT-BATCH',
        location: 'JOBWORK_TRANSIT',
        qtyIn: 0,
        qtyOut: dto.sentQty,
        unitRate: 0,
        sourceDocType: 'JW_OUT',
        sourceDocId: jobOut.id,
        remarks: `Job Out to jobworker DC ${dcNo} for ${dto.processRequired}`,
      });

      return jobOut;
    });
  }

  /**
   * Record Job Return for Casting with finished receipt and scrap reconciliation
   */
  async recordJobReturn(dto: any, user: UserContext) {
    return this.dataSource.transaction(async (manager) => {
      const returnDcNo = await this.numberingService.getNextDocNo('JW_RET', user.companyId, user.fyId);

      // Verify Job Out
      const jobOutRes = await manager.query(
        `SELECT * FROM job_outs_casting WHERE id = $1 AND company_id = $2`,
        [dto.jobOutId, user.companyId],
      );
      if (!jobOutRes || jobOutRes.length === 0) {
        throw new NotFoundException('Job Out delivery challan not found');
      }
      const jobOut = jobOutRes[0];

      // Insert Return record
      const returnRes = await manager.query(
        `INSERT INTO job_returns_casting
         (company_id, job_out_id, return_dc_no, return_date, received_qty, received_weight_kg, scrap_returned_kg, status)
         VALUES ($1, $2, $3, $4, $5, $6, $7, 'RECEIVED')
         RETURNING *`,
        [
          user.companyId,
          dto.jobOutId,
          returnDcNo,
          dto.returnDate || new Date().toISOString().split('T')[0],
          dto.receivedQty,
          dto.receivedWeightKg,
          dto.scrapReturnedKg || 0,
        ],
      );

      const jobReturn = returnRes[0];

      // Update Job Out status
      const totalRecvRes = await manager.query(
        `SELECT SUM(received_qty) as total_recv FROM job_returns_casting WHERE job_out_id = $1`,
        [dto.jobOutId],
      );
      const totalRecv = parseInt(totalRecvRes[0].total_recv, 10) || 0;
      const newStatus = totalRecv >= jobOut.sent_qty ? 'COMPLETED' : 'PARTIALLY_RECEIVED';

      await manager.query(
        `UPDATE job_outs_casting SET status = $1 WHERE id = $2`,
        [newStatus, dto.jobOutId],
      );

      // Post stock ledger IN for the machined casting (FG)
      await this.stockLedgerService.postStockMovement({
        companyId: user.companyId,
        unitId: user.unitId,
        fyId: user.fyId,
        postingDate: dto.returnDate || new Date().toISOString().split('T')[0],
        itemType: 'FG',
        itemId: jobOut.casting_id,
        batchHeatNo: jobOut.heat_no,
        location: 'MACHINE_SHOP_FG',
        qtyIn: dto.receivedQty,
        qtyOut: 0,
        unitRate: 0,
        sourceDocType: 'JW_RET',
        sourceDocId: jobReturn.id,
        remarks: `Job Return against DC ${jobOut.dc_no}`,
      });

      // If scrap returned, credit to Foundry Returns stock
      if (dto.scrapReturnedKg && dto.scrapReturnedKg > 0) {
        await this.stockLedgerService.postStockMovement({
          companyId: user.companyId,
          unitId: user.unitId,
          fyId: user.fyId,
          postingDate: dto.returnDate || new Date().toISOString().split('T')[0],
          itemType: 'SCRAP',
          itemId: jobOut.casting_id,
          batchHeatNo: jobOut.heat_no,
          location: 'FOUNDRY_RETURNS_SCRAP',
          qtyIn: dto.scrapReturnedKg,
          qtyOut: 0,
          unitRate: 0,
          sourceDocType: 'JW_RET',
          sourceDocId: jobReturn.id,
          remarks: `Machining Scrap Returned against DC ${jobOut.dc_no}`,
        });
      }

      // Automatically create ITC 5C mapping entry for GST compliance
      await manager.query(
        `INSERT INTO invoice_mappings_itc_5c
         (company_id, itc_ref_no, job_out_id, job_return_id, itc_status)
         VALUES ($1, $2, $3, $4, 'RECONCILED')`,
        [
          user.companyId,
          `ITC5C-${jobOut.dc_no}-${returnDcNo}`,
          dto.jobOutId,
          jobReturn.id,
        ],
      );

      return jobReturn;
    });
  }

  /**
   * Get Pending Job Outs for return selection
   */
  async getPendingJobOuts(companyId: string) {
    return this.dataSource.query(
      `SELECT jo.*, s.supplier_name, c.casting_code, c.casting_name,
              COALESCE((SELECT SUM(received_qty) FROM job_returns_casting WHERE job_out_id = jo.id), 0) as total_received_qty,
              CURRENT_DATE - jo.dc_date as days_pending
       FROM job_outs_casting jo
       JOIN suppliers s ON jo.supplier_id = s.id
       JOIN castings c ON jo.casting_id = c.id
       WHERE jo.company_id = $1 AND jo.status IN ('SENT', 'PARTIALLY_RECEIVED')
       ORDER BY jo.created_at DESC`,
      [companyId],
    );
  }

  /**
   * ITC-5C / Section 143 Reconciliation Register
   */
  async getItc5cRegister(companyId: string) {
    return this.dataSource.query(
      `SELECT jo.dc_no, jo.dc_date, s.supplier_name, s.gstin, c.casting_code, c.casting_name,
              jo.sent_qty, jo.sent_weight_kg,
              COALESCE(jr.received_qty, 0) as received_qty,
              COALESCE(jr.scrap_returned_kg, 0) as scrap_returned_kg,
              jr.return_dc_no, jr.return_date,
              CURRENT_DATE - jo.dc_date as ageing_days,
              CASE 
                WHEN CURRENT_DATE - jo.dc_date > 365 THEN 'EXCEEDED_365_DAYS_GST_PAYABLE'
                WHEN CURRENT_DATE - jo.dc_date > 300 THEN 'ALERT_EXPIRING_SOON'
                ELSE 'WITHIN_TIMELIMIT'
              END as gst_statutory_status
       FROM job_outs_casting jo
       JOIN suppliers s ON jo.supplier_id = s.id
       JOIN castings c ON jo.casting_id = c.id
       LEFT JOIN job_returns_casting jr ON jr.job_out_id = jo.id
       WHERE jo.company_id = $1
       ORDER BY jo.dc_date DESC`,
      [companyId],
    );
  }

  /**
   * Machine Shop Rejection Entry
   */
  async recordMachineShopRejection(dto: any, user: UserContext) {
    return this.dataSource.transaction(async (manager) => {
      const rejNo = await this.numberingService.getNextDocNo('MC_REJ', user.companyId, user.fyId);

      const res = await manager.query(
        `INSERT INTO machine_shop_rejections
         (company_id, rejection_no, casting_id, rejected_qty, reason_id)
         VALUES ($1, $2, $3, $4, $5)
         RETURNING *`,
        [user.companyId, rejNo, dto.castingId, dto.rejectedQty || 1, dto.reasonId],
      );

      // Post stock movement OUT from Machine Shop FG to Rejection
      await this.stockLedgerService.postStockMovement({
        companyId: user.companyId,
        unitId: user.unitId,
        fyId: user.fyId,
        postingDate: new Date().toISOString().split('T')[0],
        itemType: 'FG',
        itemId: dto.castingId,
        batchHeatNo: dto.heatNo || 'HEAT-BATCH',
        location: 'MACHINE_SHOP',
        qtyIn: 0,
        qtyOut: dto.rejectedQty || 1,
        unitRate: 0,
        sourceDocType: 'MC_REJ',
        sourceDocId: res[0].id,
        remarks: `Machine shop rejection ${rejNo}`,
      });

      return res[0];
    });
  }

  /**
   * Machine Shop Scrap Generation
   */
  async recordMachineShopScrap(dto: any, user: UserContext) {
    return this.dataSource.transaction(async (manager) => {
      const entryNo = await this.numberingService.getNextDocNo('MC_SCRAP', user.companyId, user.fyId);

      const res = await manager.query(
        `INSERT INTO machine_shop_scraps
         (company_id, entry_no, metal_id, scrap_weight_kg)
         VALUES ($1, $2, $3, $4)
         RETURNING *`,
        [user.companyId, entryNo, dto.metalId, dto.scrapWeightKg],
      );

      // Credit to Foundry Returns Scrap
      await this.stockLedgerService.postStockMovement({
        companyId: user.companyId,
        unitId: user.unitId,
        fyId: user.fyId,
        postingDate: new Date().toISOString().split('T')[0],
        itemType: 'SCRAP',
        itemId: dto.metalId,
        batchHeatNo: 'MS-TURNINGS',
        location: 'FOUNDRY_RETURNS_SCRAP',
        qtyIn: dto.scrapWeightKg,
        qtyOut: 0,
        unitRate: 0,
        sourceDocType: 'MC_SCRAP',
        sourceDocId: res[0].id,
        remarks: `Machine shop chips and turnings scrap ${entryNo}`,
      });

      return res[0];
    });
  }
}
