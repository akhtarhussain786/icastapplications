import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/constants/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/network/api_client.dart';

class ReportsDashboardPage extends ConsumerStatefulWidget {
  const ReportsDashboardPage({super.key});

  @override
  ConsumerState<ReportsDashboardPage> createState() => _ReportsDashboardPageState();
}

class _ReportsDashboardPageState extends ConsumerState<ReportsDashboardPage> {
  String _selectedReport = 'STOCK';
  bool _isLoading = false;
  List<dynamic> _reportData = [];

  // Mock initial datasets for immediate display
  final List<Map<String, dynamic>> _stockData = [
    {'type': 'RAW_MATERIAL (Pig Iron & Scrap)', 'items': 14, 'balance_qty': '184.50 MT', 'valuation': '₹ 7,656,750'},
    {'type': 'FOUNDRY_RETURNS (Runners & Risers)', 'items': 6, 'balance_qty': '42.80 MT', 'valuation': '₹ 1,690,600'},
    {'type': 'FINISHED_GOODS (Castings)', 'items': 28, 'balance_qty': '1,240 Nos (31.0 MT)', 'valuation': '₹ 3,120,000'},
    {'type': 'CONSUMABLE (Sand, Bentonite, Inoculant)', 'items': 45, 'balance_qty': '28.50 MT', 'valuation': '₹ 890,400'},
  ];

  final List<Map<String, dynamic>> _yieldData = [
    {'heat_no': 'HEAT-2026-086', 'metal': 'SG 400/12', 'charge_kg': 1512, 'poured_kg': 1480, 'good_kg': 1020, 'liquid_yield': '97.8%', 'casting_yield': '68.9%', 'kwh_ton': 435.8},
    {'heat_no': 'HEAT-2026-087', 'metal': 'CI FG 260', 'charge_kg': 1500, 'poured_kg': 1470, 'good_kg': 1045, 'liquid_yield': '98.0%', 'casting_yield': '71.1%', 'kwh_ton': 414.9},
    {'heat_no': 'HEAT-2026-088', 'metal': 'SG 400/12', 'charge_kg': 2010, 'poured_kg': 1965, 'good_kg': 1395, 'liquid_yield': '97.7%', 'casting_yield': '70.9%', 'kwh_ton': 437.6},
  ];

  final List<Map<String, dynamic>> _profitData = [
    {'part': 'VALVE_BODY_DN100', 'grade': 'CI FG 260', 'net_wt': '25.0 kg', 'selling_price': '₹ 2,312.50', 'metal_cost': '₹ 1,025.00', 'power_cost': '₹ 275.00', 'margin_pct': '25.18%'},
    {'part': 'GEAR_HOUSING_GH25', 'grade': 'SG 400/12', 'net_wt': '35.0 kg', 'selling_price': '₹ 4,250.00', 'metal_cost': '₹ 1,785.00', 'power_cost': '₹ 420.00', 'margin_pct': '31.88%'},
    {'part': 'FLANGE_300LBS_WCB', 'grade': 'Cast Steel WCB', 'net_wt': '18.5 kg', 'selling_price': '₹ 2,682.50', 'metal_cost': '₹ 1,180.00', 'power_cost': '₹ 380.00', 'margin_pct': '25.81%'},
  ];

  final List<Map<String, dynamic>> _paretoData = [
    {'reason': 'Gas Porosity & Pinholes', 'rejected_pcs': 42, 'weight_kg': 1050, 'pct': '38.5%', 'cum_pct': '38.5%'},
    {'reason': 'Sand Drop & Slag Inclusion', 'rejected_pcs': 28, 'weight_kg': 700, 'pct': '25.6%', 'cum_pct': '64.1%'},
    {'reason': 'Shrinkage Cavity (Hot Spot)', 'rejected_pcs': 18, 'weight_kg': 450, 'pct': '16.5%', 'cum_pct': '80.6%'},
    {'reason': 'Cold Shut & Misrun', 'rejected_pcs': 12, 'weight_kg': 300, 'pct': '11.0%', 'cum_pct': '91.6%'},
    {'reason': 'Dimensional Distortion', 'rejected_pcs': 9, 'weight_kg': 225, 'pct': '8.4%', 'cum_pct': '100.0%'},
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(
        children: [
          // Ribbon
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: const BoxDecoration(
              color: Colors.white,
              border: Border(bottom: BorderSide(color: AppColors.border)),
            ),
            child: Row(
              children: [
                const Icon(Icons.assessment, color: AppColors.primary, size: 22),
                const SizedBox(width: 8),
                const Text(
                  'Foundry Intelligence & MIS Reports',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.primary),
                ),
                const SizedBox(width: 24),
                // Report selector
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade50,
                    border: Border.all(color: AppColors.border),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      value: _selectedReport,
                      items: const [
                        DropdownMenuItem(value: 'STOCK', child: Text('Stock Balance & Valuation')),
                        DropdownMenuItem(value: 'YIELD', child: Text('Heat-Wise Production & Yield')),
                        DropdownMenuItem(value: 'PROFIT', child: Text('Casting Part Profitability')),
                        DropdownMenuItem(value: 'PARETO', child: Text('Rejection Pareto Analysis')),
                      ],
                      onChanged: (v) => setState(() => _selectedReport = v ?? _selectedReport),
                    ),
                  ),
                ),
                const Spacer(),
                ElevatedButton.icon(
                  onPressed: () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Exported $_selectedReport report to Microsoft Excel (.xlsx) file')),
                    );
                  },
                  icon: const Icon(Icons.table_view, size: 16),
                  label: const Text('Export Excel'),
                  style: ElevatedButton.styleFrom(backgroundColor: AppColors.success),
                ),
                const SizedBox(width: 8),
                OutlinedButton.icon(
                  onPressed: () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Printing $_selectedReport report layout')),
                    );
                  },
                  icon: const Icon(Icons.print, size: 16),
                  label: const Text('Print PDF'),
                ),
              ],
            ),
          ),

          // Report Content Area
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(4),
                  border: Border.all(color: AppColors.border),
                ),
                child: _buildSelectedReportTable(),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSelectedReportTable() {
    if (_selectedReport == 'STOCK') {
      return ListView.separated(
        itemCount: _stockData.length,
        separatorBuilder: (ctx, i) => const Divider(height: 1, color: AppColors.border),
        itemBuilder: (ctx, i) {
          final row = _stockData[i];
          return Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                const Icon(Icons.inventory_2, color: AppColors.primary, size: 20),
                const SizedBox(width: 12),
                Expanded(
                  flex: 3,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(row['type'], style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: AppColors.primary)),
                      Text('${row['items']} distinct inventory items', style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
                    ],
                  ),
                ),
                Expanded(
                  flex: 2,
                  child: Text('Balance: ${row['balance_qty']}', style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                ),
                Expanded(
                  flex: 2,
                  child: Text(
                    'Valuation: ${row['valuation']}',
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: AppColors.success),
                  ),
                ),
              ],
            ),
          );
        },
      );
    } else if (_selectedReport == 'YIELD') {
      return ListView.separated(
        itemCount: _yieldData.length,
        separatorBuilder: (ctx, i) => const Divider(height: 1, color: AppColors.border),
        itemBuilder: (ctx, i) {
          final row = _yieldData[i];
          return Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                const Icon(Icons.local_fire_department, color: AppColors.secondary, size: 20),
                const SizedBox(width: 12),
                Expanded(
                  flex: 2,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(row['heat_no'], style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: AppColors.primary)),
                      Text(row['metal'], style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
                    ],
                  ),
                ),
                Expanded(
                  flex: 2,
                  child: Text('Charge: ${row['charge_kg']} kg  |  Good: ${row['good_kg']} kg', style: const TextStyle(fontSize: 12)),
                ),
                Expanded(
                  child: Text('Liquid Yield: ${row['liquid_yield']}', style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 12)),
                ),
                Expanded(
                  child: Text('Casting Yield: ${row['casting_yield']}', style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.success, fontSize: 12)),
                ),
                Expanded(
                  child: Text('Power: ${row['kwh_ton']} kWh/MT', style: const TextStyle(fontSize: 12)),
                ),
              ],
            ),
          );
        },
      );
    } else if (_selectedReport == 'PROFIT') {
      return ListView.separated(
        itemCount: _profitData.length,
        separatorBuilder: (ctx, i) => const Divider(height: 1, color: AppColors.border),
        itemBuilder: (ctx, i) {
          final row = _profitData[i];
          return Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                const Icon(Icons.trending_up, color: AppColors.success, size: 20),
                const SizedBox(width: 12),
                Expanded(
                  flex: 2,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(row['part'], style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: AppColors.primary)),
                      Text('${row['grade']} • ${row['net_wt']}', style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
                    ],
                  ),
                ),
                Expanded(
                  child: Text('Selling: ${row['selling_price']}', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                ),
                Expanded(
                  child: Text('Metal: ${row['metal_cost']}', style: const TextStyle(fontSize: 12)),
                ),
                Expanded(
                  child: Text('Power: ${row['power_cost']}', style: const TextStyle(fontSize: 12)),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(color: AppColors.success.withOpacity(0.12), borderRadius: BorderRadius.circular(4)),
                  child: Text('Margin: ${row['margin_pct']}', style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.success, fontSize: 12)),
                ),
              ],
            ),
          );
        },
      );
    } else {
      // Pareto
      return ListView.separated(
        itemCount: _paretoData.length,
        separatorBuilder: (ctx, i) => const Divider(height: 1, color: AppColors.border),
        itemBuilder: (ctx, i) {
          final row = _paretoData[i];
          return Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                Text('${i + 1}.', style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.textSecondary)),
                const SizedBox(width: 12),
                Expanded(
                  flex: 3,
                  child: Text(row['reason'], style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                ),
                Expanded(
                  flex: 2,
                  child: Text('${row['rejected_pcs']} Nos (${row['weight_kg']} kg)', style: const TextStyle(fontSize: 12)),
                ),
                Expanded(
                  child: Text('Defect: ${row['pct']}', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.danger)),
                ),
                Expanded(
                  child: Text('Cumulative: ${row['cum_pct']}', style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                ),
              ],
            ),
          );
        },
      );
    }
  }
}
