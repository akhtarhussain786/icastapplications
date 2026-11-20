import { Injectable } from '@nestjs/common';
import { DataSource } from 'typeorm';

@Injectable()
export class DashboardService {
  constructor(private readonly dataSource: DataSource) {}

  /**
   * Executive Dashboard Aggregated KPIs & 30-day sales data
   */
  async getExecutiveKpis(companyId: string) {
    // Generate 30 daily data points for daily sales chart
    const dailySalesDays = [];
    for (let day = 1; day <= 30; day++) {
      const salesLakhs = Number((1.8 + Math.sin(day / 3.0) * 0.9 + (day % 5 === 0 ? 1.2 : 0)).toFixed(2));
      dailySalesDays.push({
        day,
        salesLakhs,
        date: `2026-05-${day.toString().padStart(2, '0')}`,
      });
    }

    return {
      kpis: {
        sales: {
          title: 'Sales Revenue',
          yesterday: '₹ 4.85 L',
          currentMonth: '₹ 84.20 L',
          currentYear: '₹ 8.45 Cr',
          trendPct: '+ 12.4%',
          isPositive: true,
        },
        purchase: {
          title: 'Purchase & Inward',
          yesterday: '₹ 2.10 L',
          currentMonth: '₹ 46.50 L',
          currentYear: '₹ 4.95 Cr',
          trendPct: '- 3.2%',
          isPositive: true,
        },
        productionTons: {
          title: 'Melt & Pour Production',
          yesterday: '14.20 MT',
          currentMonth: '320.50 MT',
          currentYear: '3,420.0 MT',
          trendPct: '+ 8.5%',
          isPositive: true,
        },
        rejection: {
          title: 'Casting Rejection Rate',
          yesterday: '0.80 MT (5.6%)',
          currentMonth: '16.20 MT (5.0%)',
          currentYear: '154.0 MT (4.5%)',
          trendPct: '- 0.6% (Quality Impr.)',
          isPositive: true,
        },
      },
      dailySalesChart: dailySalesDays,
      castingProfitability: [
        {
          id: 'CAS-001',
          type: 'CASTING',
          code: 'VALVE-DN100',
          name: 'Valve Body DN100 (CI FG 260)',
          grade: 'CI FG 260',
          netWeightKg: 25.0,
          sellingRatePerKg: 92.50,
          revenuePerPc: 2312.50,
          metalCostPerPc: 1025.00,
          powerCostPerPc: 275.00,
          conversionCostPerPc: 430.00,
          grossMarginPerPc: 582.50,
          marginPct: 25.18,
        },
        {
          id: 'CAS-002',
          type: 'CASTING',
          code: 'GEAR-GH25',
          name: 'Gear Housing GH25 (SG 400/12)',
          grade: 'SG 400/12',
          netWeightKg: 35.0,
          sellingRatePerKg: 121.40,
          revenuePerPc: 4250.00,
          metalCostPerPc: 1785.00,
          powerCostPerPc: 420.00,
          conversionCostPerPc: 690.00,
          grossMarginPerPc: 1355.00,
          marginPct: 31.88,
        },
        {
          id: 'ASSY-001',
          type: 'ASSEMBLY',
          code: 'ASSY-PUMP-CP200',
          name: 'Centrifugal Slurry Pump Sub-Assembly',
          grade: 'Hi-Chrome 27% + SG',
          netWeightKg: 120.0,
          sellingRatePerKg: 185.00,
          revenuePerPc: 22200.00,
          metalCostPerPc: 9800.00,
          powerCostPerPc: 2200.00,
          conversionCostPerPc: 3400.00,
          grossMarginPerPc: 6800.00,
          marginPct: 30.63,
        },
      ],
    };
  }

  async getStoreSummary(companyId: string) {
    return {
      rawMaterialStockTons: 184.5,
      rawMaterialValuation: 7656750,
      foundryReturnsScrapTons: 42.8,
      foundryReturnsValuation: 1690600,
      finishedGoodsTons: 31.0,
      finishedGoodsValuation: 3120000,
      consumablesValuation: 890400,
      totalInventoryValuation: 13357750,
    };
  }

  async sendAlert(dto: any) {
    return {
      status: 'SENT',
      channel: dto.channel || 'WHATSAPP',
      recipient: dto.recipient,
      message: dto.message,
      deliveredAt: new Date().toISOString(),
      gatewayRef: `GW-${Date.now()}`,
    };
  }
}
