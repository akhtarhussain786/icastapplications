import { Injectable, NotFoundException } from '@nestjs/common';
import { DataSource } from 'typeorm';
import { NumberingService } from '../numbering/numbering.service';

@Injectable()
export class MarketingService {
  constructor(
    private dataSource: DataSource,
    private numberingService: NumberingService,
  ) {}

  // =========================================================================
  // COST ESTIMATION ENGINE (Casting costing using Costing masters)
  // =========================================================================

  async calculateCastingCost(params: {
    castingId?: string;
    grossWeightKg: number;
    netWeightKg: number;
    metalRatePerKg: number;
    meltingCostPerKg: number;
    moldingCostPerMold: number;
    coreCostPerPiece: number;
    fettlingCostPerKg: number;
    machiningCostPerPiece: number;
    overheadPct: number;
    profitPct: number;
  }) {
    const yieldPct = (params.netWeightKg / params.grossWeightKg) * 100;

    // 1. Raw Metal & Melting Cost (accounting for yield / scrap recovery)
    const rawMetalCost = params.grossWeightKg * params.metalRatePerKg;
    const runnerRiserScrapCredit = (params.grossWeightKg - params.netWeightKg) * (params.metalRatePerKg * 0.75);
    const netMetalCost = rawMetalCost - runnerRiserScrapCredit;
    const meltingCost = params.grossWeightKg * params.meltingCostPerKg;

    // 2. Production Process Costs
    const moldingCost = params.moldingCostPerMold;
    const coreCost = params.coreCostPerPiece;
    const fettlingCost = params.netWeightKg * params.fettlingCostPerKg;
    const machiningCost = params.machiningCostPerPiece;

    // 3. Factory Direct Cost
    const directManufacturingCost =
      netMetalCost + meltingCost + moldingCost + coreCost + fettlingCost + machiningCost;

    // 4. Overheads & Margin
    const overheadAmount = (directManufacturingCost * (params.overheadPct || 10)) / 100;
    const factoryCost = directManufacturingCost + overheadAmount;
    const profitAmount = (factoryCost * (params.profitPct || 15)) / 100;

    const finalQuotedPricePerPiece = Math.round((factoryCost + profitAmount) * 100) / 100;
    const finalQuotedPricePerKg =
      Math.round((finalQuotedPricePerPiece / params.netWeightKg) * 100) / 100;

    return {
      grossWeightKg: params.grossWeightKg,
      netWeightKg: params.netWeightKg,
      yieldPct: Math.round(yieldPct * 100) / 100,
      breakdown: {
        rawMetalCost: Math.round(rawMetalCost * 100) / 100,
        runnerRiserScrapCredit: Math.round(runnerRiserScrapCredit * 100) / 100,
        netMetalCost: Math.round(netMetalCost * 100) / 100,
        meltingCost: Math.round(meltingCost * 100) / 100,
        moldingCost: Math.round(moldingCost * 100) / 100,
        coreCost: Math.round(coreCost * 100) / 100,
        fettlingCost: Math.round(fettlingCost * 100) / 100,
        machiningCost: Math.round(machiningCost * 100) / 100,
        directManufacturingCost: Math.round(directManufacturingCost * 100) / 100,
        overheadAmount: Math.round(overheadAmount * 100) / 100,
        profitAmount: Math.round(profitAmount * 100) / 100,
      },
      finalQuotedPricePerPiece,
      finalQuotedPricePerKg,
    };
  }

  async saveCostEstimation(body: any, user: any) {
    const estNo = await this.numberingService.generateNextDocNo(
      user.companyId,
      user.fyId,
      'COST_EST',
    );

    const calc = await this.calculateCastingCost(body);

    const res = await this.dataSource.query(
      `INSERT INTO cost_estimations (
        company_id, inquiry_id, casting_id, estimation_no, estimation_date,
        metal_cost_per_kg, melting_cost_per_kg, molding_cost_per_kg, core_cost_per_kg,
        fettling_cost_per_kg, machining_cost_per_piece, overhead_pct, profit_pct,
        net_cost_per_piece, final_quoted_rate, status
      ) VALUES ($1, $2, $3, $4, CURRENT_DATE, $5, $6, $7, $8, $9, $10, $11, $12, $13, $14, 'APPROVED')
      RETURNING *`,
      [
        user.companyId,
        body.inquiryId || null,
        body.castingId || null,
        estNo,
        body.metalRatePerKg,
        body.meltingCostPerKg,
        body.moldingCostPerMold,
        body.coreCostPerPiece,
        body.fettlingCostPerKg,
        body.machiningCostPerPiece,
        body.overheadPct,
        body.profitPct,
        calc.breakdown.directManufacturingCost,
        calc.finalQuotedPricePerPiece,
      ],
    );

    return { estimation: res[0], calculation: calc };
  }

  // =========================================================================
  // CUSTOMER ORDER BOOKING
  // =========================================================================

  async createCustomerOrder(body: any, user: any) {
    return this.dataSource.transaction(async (manager) => {
      const orderNo = await this.numberingService.generateNextDocNo(
        user.companyId,
        user.fyId,
        'CUST_ORDER',
        manager,
      );

      const header = body.header || {};
      const items = body.items || [];

      let totalQty = 0;
      let totalAmount = 0;

      for (const item of items) {
        totalQty += Number(item.qty) || 0;
        totalAmount += (Number(item.qty) || 0) * (Number(item.rate) || 0);
      }

      const orderRes = await manager.query(
        `INSERT INTO customer_orders (
          company_id, unit_id, fy_id, order_no, order_date, customer_id,
          customer_po_no, customer_po_date, delivery_date, total_qty, total_amount, status, created_by
        ) VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9, $10, $11, 'APPROVED', $12)
        RETURNING *`,
        [
          user.companyId,
          user.unitId,
          user.fyId,
          orderNo,
          header.order_date || new Date(),
          header.customer_id,
          header.customer_po_no || 'PO-CLIENT',
          header.customer_po_date || new Date(),
          header.delivery_date || null,
          totalQty,
          totalAmount,
          user.userId,
        ],
      );

      const createdOrder = orderRes[0];

      for (const item of items) {
        await manager.query(
          `INSERT INTO customer_order_items (order_id, casting_id, ordered_qty, rate, amount, delivery_date)
           VALUES ($1, $2, $3, $4, $5, $6)`,
          [
            createdOrder.id,
            item.casting_id,
            item.qty,
            item.rate,
            Number(item.qty) * Number(item.rate),
            item.delivery_date || null,
          ],
        );
      }

      return { order: createdOrder, orderNo };
    });
  }

  async getCustomerOrders(companyId: string) {
    return this.dataSource.query(
      `SELECT co.*, c.name as customer_name, c.state as customer_state
       FROM customer_orders co
       LEFT JOIN customers c ON c.id = co.customer_id
       WHERE co.company_id = $1
       ORDER BY co.order_date DESC`,
      [companyId],
    );
  }
}
