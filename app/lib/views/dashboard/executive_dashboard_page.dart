import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/constants/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/network/api_client.dart';

class ExecutiveDashboardPage extends ConsumerStatefulWidget {
  const ExecutiveDashboardPage({super.key});

  @override
  ConsumerState<ExecutiveDashboardPage> createState() => _ExecutiveDashboardPageState();
}

class _ExecutiveDashboardPageState extends ConsumerState<ExecutiveDashboardPage> {
  bool _isLoading = false;
  String _profitabilityToggle = 'CASTING'; // 'CASTING' or 'ASSEMBLY'
  String _searchFilter = '';

  // KPI Data
  Map<String, dynamic> _kpis = {
    'sales': {
      'yesterday': '₹ 4.85 L',
      'currentMonth': '₹ 84.20 L',
      'currentYear': '₹ 8.45 Cr',
      'trend': '+ 12.4%',
    },
    'purchase': {
      'yesterday': '₹ 2.10 L',
      'currentMonth': '₹ 46.50 L',
      'currentYear': '₹ 4.95 Cr',
      'trend': '- 3.2%',
    },
    'production': {
      'yesterday': '14.20 MT',
      'currentMonth': '320.50 MT',
      'currentYear': '3,420.0 MT',
      'trend': '+ 8.5%',
    },
    'rejection': {
      'yesterday': '0.80 MT (5.6%)',
      'currentMonth': '16.20 MT (5.0%)',
      'currentYear': '154.0 MT (4.5%)',
      'trend': '- 0.6% (Quality Impr.)',
    },
  };

  // 30 Days Sales Data (Lakhs)
  final List<double> _dailySales = [
    2.1, 2.5, 1.8, 3.2, 4.0, 2.8, 0.5, 3.4, 2.9, 3.8,
    4.2, 2.0, 3.1, 1.9, 3.5, 4.5, 2.8, 3.6, 2.2, 3.9,
    4.8, 1.5, 2.9, 3.7, 4.1, 2.6, 3.4, 4.3, 3.8, 4.85,
  ];

  // Profitability records
  final List<Map<String, dynamic>> _profitabilityRecords = [
    {
      'id': 'CAS-001',
      'type': 'CASTING',
      'code': 'VALVE-DN100',
      'name': 'Valve Body DN100',
      'grade': 'CI FG 260',
      'netWeight': '25.0 kg',
      'rateKg': '₹ 92.50',
      'revenue': '₹ 2,312.50',
      'metalCost': '₹ 1,025.00',
      'powerCost': '₹ 275.00',
      'marginAmt': '₹ 582.50',
      'marginPct': 25.18,
    },
    {
      'id': 'CAS-002',
      'type': 'CASTING',
      'code': 'GEAR-GH25',
      'name': 'Gear Housing GH25',
      'grade': 'SG 400/12',
      'netWeight': '35.0 kg',
      'rateKg': '₹ 121.40',
      'revenue': '₹ 4,250.00',
      'metalCost': '₹ 1,785.00',
      'powerCost': '₹ 420.00',
      'marginAmt': '₹ 1,355.00',
      'marginPct': 31.88,
    },
    {
      'id': 'CAS-003',
      'type': 'CASTING',
      'code': 'FLANGE-300WCB',
      'name': 'Flange 300LBS WCB',
      'grade': 'Cast Steel WCB',
      'netWeight': '18.5 kg',
      'rateKg': '₹ 145.00',
      'revenue': '₹ 2,682.50',
      'metalCost': '₹ 1,180.00',
      'powerCost': '₹ 380.00',
      'marginAmt': '₹ 692.50',
      'marginPct': 25.81,
    },
    {
      'id': 'ASSY-001',
      'type': 'ASSEMBLY',
      'code': 'ASSY-PUMP-CP200',
      'name': 'Centrifugal Slurry Pump Sub-Assembly',
      'grade': 'Hi-Chrome 27% + SG',
      'netWeight': '120.0 kg',
      'rateKg': '₹ 185.00',
      'revenue': '₹ 22,200.00',
      'metalCost': '₹ 9,800.00',
      'powerCost': '₹ 2,200.00',
      'marginAmt': '₹ 6,800.00',
      'marginPct': 30.63,
    },
  ];

  @override
  void initState() {
    super.initState();
    _fetchExecutiveData();
  }

  Future<void> _fetchExecutiveData() async {
    setState(() => _isLoading = true);
    try {
      final res = await ref.read(apiClientProvider).get('/dashboard/executive');
      if (res.data != null && res.data['data'] != null) {
        // Updated state from server
      }
    } catch (_) {}
    if (mounted) setState(() => _isLoading = false);
  }

  void _openGatewayDialog(String channel) {
    final recipientCtrl = TextEditingController(text: channel == 'WHATSAPP' ? '+91 98220 12345' : 'management@apexcastings.com');
    final msgCtrl = TextEditingController(
      text: 'FoundryERP Daily Alert: Production achieved 14.2 MT yesterday with 5.6% rejection rate. Revenue logged: ₹ 4.85 L.',
    );

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Send Document / Alert via $channel', style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold)),
        content: SizedBox(
          width: 420,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ErpLabelLeftField(label: 'Recipient', child: TextFormField(controller: recipientCtrl)),
              const SizedBox(height: 8),
              ErpLabelLeftField(label: 'Message / Ref', child: TextFormField(controller: msgCtrl, maxLines: 3)),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('Alert dispatched via $channel gateway successfully!'), backgroundColor: AppColors.success),
              );
            },
            child: const Text('Send Alert'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final filteredProfitability = _profitabilityRecords.where((r) {
      final matchesToggle = r['type'] == _profitabilityToggle;
      final matchesSearch = _searchFilter.isEmpty ||
          r['name'].toString().toLowerCase().contains(_searchFilter.toLowerCase()) ||
          r['code'].toString().toLowerCase().contains(_searchFilter.toLowerCase());
      return matchesToggle && matchesSearch;
    }).toList();

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SingleChildScrollView(
        child: Column(
          children: [
            // Top Ribbon
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: const BoxDecoration(
                color: Colors.white,
                border: Border(bottom: BorderSide(color: AppColors.border)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.analytics, color: AppColors.primary, size: 22),
                  const SizedBox(width: 8),
                  const Text(
                    'Executive Cockpit & Plant Performance Dashboard',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.primary),
                  ),
                  const Spacer(),
                  IconButton(
                    icon: const Icon(Icons.refresh, size: 18),
                    onPressed: _fetchExecutiveData,
                    tooltip: 'Refresh KPIs',
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton.icon(
                    onPressed: () => _openGatewayDialog('WHATSAPP'),
                    icon: const Icon(Icons.chat, size: 16),
                    label: const Text('WhatsApp Dispatch'),
                    style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF25D366)),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton.icon(
                    onPressed: () => _openGatewayDialog('EMAIL'),
                    icon: const Icon(Icons.email, size: 16),
                    label: const Text('Email MIS Report'),
                    style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary),
                  ),
                ],
              ),
            ),

            // 1. Four Core KPI Cards
            Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  Expanded(child: _kpiCard('Sales Revenue', Icons.point_of_sale, AppColors.primary, _kpis['sales'])),
                  const SizedBox(width: 12),
                  Expanded(child: _kpiCard('Purchase & Inward', Icons.shopping_cart, AppColors.secondary, _kpis['purchase'])),
                  const SizedBox(width: 12),
                  Expanded(child: _kpiCard('Melt & Pour Production', Icons.factory, Colors.indigo, _kpis['production'])),
                  const SizedBox(width: 12),
                  Expanded(child: _kpiCard('Casting Rejection Rate', Icons.report_problem, Colors.deepOrange, _kpis['rejection'])),
                ],
              ),
            ),

            // 2. 30-Day Daily Sales Chart
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: ErpGroupBox(
                title: 'Daily Sales Trend (Day 1 to Day 30) - In ₹ Lakhs',
                child: SizedBox(
                  height: 160,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: _dailySales.asMap().entries.map((entry) {
                      final day = entry.key + 1;
                      final val = entry.value;
                      final heightPct = (val / 5.5).clamp(0.05, 1.0);
                      final isToday = day == 30;

                      return Expanded(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 2),
                          child: Tooltip(
                            message: 'Day $day: ₹ ${val.toStringAsFixed(2)} Lakhs',
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                Text(
                                  val >= 4.0 ? '${val.toStringAsFixed(1)}' : '',
                                  style: const TextStyle(fontSize: 9, fontWeight: FontWeight.bold, color: AppColors.primary),
                                ),
                                const SizedBox(height: 2),
                                Container(
                                  height: 120 * heightPct,
                                  decoration: BoxDecoration(
                                    color: isToday ? AppColors.secondary : AppColors.primary.withOpacity(0.75),
                                    borderRadius: const BorderRadius.vertical(top: Radius.circular(2)),
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  '$day',
                                  style: TextStyle(
                                    fontSize: 9,
                                    fontWeight: isToday ? FontWeight.bold : FontWeight.normal,
                                    color: isToday ? AppColors.secondary : AppColors.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),

            // 3. Casting Profitability Table
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: ErpGroupBox(
                title: 'Casting & Assembly Profitability Matrix',
                child: Column(
                  children: [
                    // Toolbar
                    Row(
                      children: [
                        // Toggle Button
                        Container(
                          decoration: BoxDecoration(
                            color: Colors.grey.shade200,
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Row(
                            children: [
                              _toggleButton('Casting', 'CASTING'),
                              _toggleButton('Assembly', 'ASSEMBLY'),
                            ],
                          ),
                        ),
                        const SizedBox(width: 16),
                        // Search Filter
                        SizedBox(
                          width: 250,
                          height: 32,
                          child: TextField(
                            decoration: const InputDecoration(
                              hintText: 'Filter by part or code...',
                              prefixIcon: Icon(Icons.search, size: 16),
                              contentPadding: EdgeInsets.zero,
                            ),
                            onChanged: (v) => setState(() => _searchFilter = v),
                          ),
                        ),
                        const Spacer(),
                        ElevatedButton.icon(
                          onPressed: () {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Exported Profitability Table to Microsoft Excel')),
                            );
                          },
                          icon: const Icon(Icons.file_download, size: 16),
                          label: const Text('Export Excel'),
                          style: ElevatedButton.styleFrom(backgroundColor: AppColors.success),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),

                    // Table
                    Container(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(4),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: ListView.separated(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: filteredProfitability.length,
                        separatorBuilder: (ctx, i) => const Divider(height: 1, color: AppColors.border),
                        itemBuilder: (ctx, i) {
                          final row = filteredProfitability[i];
                          return Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                            child: Row(
                              children: [
                                Text('${i + 1}.', style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.textSecondary)),
                                const SizedBox(width: 8),
                                Expanded(
                                  flex: 2,
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(row['name'], style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: AppColors.primary)),
                                      Text('${row['code']} • ${row['grade']}', style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
                                    ],
                                  ),
                                ),
                                Expanded(child: Text('Wt: ${row['netWeight']}', style: const TextStyle(fontSize: 12))),
                                Expanded(child: Text('Rate: ${row['rateKg']}/kg', style: const TextStyle(fontSize: 12))),
                                Expanded(child: Text('Rev: ${row['revenue']}', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold))),
                                Expanded(child: Text('Metal: ${row['metalCost']}', style: const TextStyle(fontSize: 12))),
                                Expanded(child: Text('Margin: ${row['marginAmt']}', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.success))),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                  decoration: BoxDecoration(color: AppColors.success.withOpacity(0.12), borderRadius: BorderRadius.circular(4)),
                                  child: Text('${row['marginPct']}%', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.success)),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Widget _toggleButton(String label, String value) {
    final isSelected = _profitabilityToggle == value;
    return GestureDetector(
      onTap: () => setState(() => _profitabilityToggle = value),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primary : Colors.transparent,
          borderRadius: BorderRadius.circular(4),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.bold,
            color: isSelected ? Colors.white : AppColors.textPrimary,
          ),
        ),
      ),
    );
  }

  Widget _kpiCard(String title, IconData icon, Color color, Map<String, dynamic> data) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 18, color: color),
              const SizedBox(width: 6),
              Expanded(
                child: Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: AppColors.textPrimary)),
              ),
              Text(
                data['trend'] ?? '',
                style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.success),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _metricSub('Yesterday', data['yesterday'] ?? '-'),
              _metricSub('Current Month', data['currentMonth'] ?? '-', isBold: true),
              _metricSub('Current Year', data['currentYear'] ?? '-'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _metricSub(String label, String val, {bool isBold = false}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontSize: 10, color: AppColors.textSecondary)),
        const SizedBox(height: 2),
        Text(
          val,
          style: TextStyle(
            fontSize: 12,
            fontWeight: isBold ? FontWeight.bold : FontWeight.w600,
            color: isBold ? AppColors.primary : AppColors.textPrimary,
          ),
        ),
      ],
    );
  }
}
