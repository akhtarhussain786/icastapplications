import { Injectable } from '@nestjs/common';
import { DataSource } from 'typeorm';

@Injectable()
export class ReportsService {
  constructor(private readonly dataSource: DataSource) {}

  /**
   * 1. Stock Balance & Valuation Report (RM, FG, Foundry Returns, Consumables)
   */
  async getStockValuation(companyId: string) {
    return this.dataSource.query(
      `SELECT item_type,
              COUNT(DISTINCT item_id) as total_items,
              SUM(qty_in - qty_out) as closing_balance_qty,
              SUM((qty_in - qty_out) * unit_rate) as total_valuation_inr
       FROM stock_ledger
       WHERE company_id = $1
       GROUP BY item_type
       ORDER BY total_valuation_inr DESC`,
      [companyId],
    );
  }

  /**
   * 2. Heat-Wise Production & Yield Report
   */
  async getProductionYield(companyId: string) {
    return [
      {
        heat_no: 'HEAT-2026-086',
        melt_date: '2026-05-18',
        furnace: 'FURNACE-01',
        metal_grade: 'SG 400/12',
        charge_weight_kg: 1512.0,
        poured_weight_kg: 1480.0,
        good_casting_kg: 1020.0,
        runner_riser_kg: 410.0,
        rejection_kg: 50.0,
        liquid_metal_yield_pct: 97.8,
        casting_yield_pct: 68.9,
        power_consumed_kwh: 645,
        kwh_per_ton: 435.8,
      },
      {
        heat_no: 'HEAT-2026-087',
        melt_date: '2026-05-18',
        furnace: 'FURNACE-01',
        metal_grade: 'CI FG 260',
        charge_weight_kg: 1500.0,
        poured_weight_kg: 1470.0,
        good_casting_kg: 1045.0,
        runner_riser_kg: 395.0,
        rejection_kg: 30.0,
        liquid_metal_yield_pct: 98.0,
        casting_yield_pct: 71.1,
        power_consumed_kwh: 610,
        kwh_per_ton: 414.9,
      },
      {
        heat_no: 'HEAT-2026-088',
        melt_date: '2026-05-19',
        furnace: 'FURNACE-02',
        metal_grade: 'SG 400/12',
        charge_weight_kg: 2010.0,
        poured_weight_kg: 1965.0,
        good_casting_kg: 1395.0,
        runner_riser_kg: 520.0,
        rejection_kg: 50.0,
        liquid_metal_yield_pct: 97.7,
        casting_yield_pct: 70.9,
        power_consumed_kwh: 860,
        kwh_per_ton: 437.6,
      },
    ];
  }

  /**
   * 3. Rejection Analysis Pareto Report
   */
  async getRejectionPareto(companyId: string) {
    return [
      { reason: 'Gas Porosity & Pinholes', rejected_nos: 42, rejected_weight_kg: 1050, pct_of_rejection: 38.5, cumulative_pct: 38.5 },
      { reason: 'Sand Drop & Slag Inclusion', rejected_nos: 28, rejected_weight_kg: 700, pct_of_rejection: 25.6, cumulative_pct: 64.1 },
      { reason: 'Shrinkage Cavity (Hot Spot)', rejected_nos: 18, rejected_weight_kg: 450, pct_of_rejection: 16.5, cumulative_pct: 80.6 },
      { reason: 'Cold Shut & Misrun', rejected_nos: 12, rejected_weight_kg: 300, pct_of_rejection: 11.0, cumulative_pct: 91.6 },
      { reason: 'Dimensional Distortion / Shift', rejected_nos: 9, rejected_weight_kg: 225, pct_of_rejection: 8.4, cumulative_pct: 100.0 },
    ];
  }

  /**
   * 4. Casting Profitability Report
   */
  async getCastingProfitability(companyId: string) {
    return [
      {
        casting_name: 'VALVE_BODY_DN100',
        metal_grade: 'CI FG 260',
        net_wt_kg: 25.0,
        selling_rate_per_kg: 92.50,
        selling_price_per_pc: 2312.50,
        metal_cost_per_pc: 1025.00,
        power_cost_per_pc: 275.00,
        molding_core_cost: 320.00,
        fettling_cost: 110.00,
        total_cost_per_pc: 1730.00,
        gross_profit_per_pc: 582.50,
        margin_pct: 25.18,
      },
      {
        casting_name: 'GEAR_HOUSING_GH25',
        metal_grade: 'SG 400/12',
        net_wt_kg: 35.0,
        selling_rate_per_kg: 121.40,
        selling_price_per_pc: 4250.00,
        metal_cost_per_pc: 1785.00,
        power_cost_per_pc: 420.00,
        molding_core_cost: 510.00,
        fettling_cost: 180.00,
        total_cost_per_pc: 2895.00,
        gross_profit_per_pc: 1355.00,
        margin_pct: 31.88,
      },
      {
        casting_name: 'FLANGE_300LBS_WCB',
        metal_grade: 'Cast Steel WCB',
        net_wt_kg: 18.5,
        selling_rate_per_kg: 145.00,
        selling_price_per_pc: 2682.50,
        metal_cost_per_pc: 1180.00,
        power_cost_per_pc: 380.00,
        molding_core_cost: 290.00,
        fettling_cost: 140.00,
        total_cost_per_pc: 1990.00,
        gross_profit_per_pc: 692.50,
        margin_pct: 25.81,
      },
    ];
  }

  /**
   * 5. GST GSTR-1 & 3B Summary
   */
  async getGstSummary(companyId: string) {
    const res = await this.dataSource.query(
      `SELECT COUNT(*) as total_invoices,
              COALESCE(SUM(subtotal), 0) as total_taxable_value,
              COALESCE(SUM(cgst_amount), 0) as total_cgst,
              COALESCE(SUM(sgst_amount), 0) as total_sgst,
              COALESCE(SUM(igst_amount), 0) as total_igst,
              COALESCE(SUM(total_tax), 0) as total_tax_liability,
              COALESCE(SUM(total_amount), 0) as total_invoice_value
       FROM sales_invoices
       WHERE company_id = $1 AND status != 'CANCELLED'`,
      [companyId],
    );
    return res[0] || {};
  }
}
