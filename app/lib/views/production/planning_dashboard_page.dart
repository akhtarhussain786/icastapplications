import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/constants/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/network/api_client.dart';

class PlanningDashboardPage extends ConsumerStatefulWidget {
  const PlanningDashboardPage({super.key});

  @override
  ConsumerState<PlanningDashboardPage> createState() => _PlanningDashboardPageState();
}

class _PlanningDashboardPageState extends ConsumerState<PlanningDashboardPage> {
  bool _isLoading = false;
  List<dynamic> _plans = [
    {
      'type': 'DAILY_MOLD_PLAN',
      'title': 'Daily Mold Line Plan',
      'planned': 180,
      'actual': 162,
      'unit': 'Boxes',
      'metalGrade': 'SG 400/12',
      'shift': 'Shift-A & B',
      'completionPct': 90.0,
      'pattern': 'PATT-VALVE-DN100',
    },
    {
      'type': 'DAILY_CORE_PLAN',
      'title': 'Daily Cold Box & Shell Core Plan',
      'planned': 240,
      'actual': 232,
      'unit': 'Cores',
      'metalGrade': 'Shell Sand Grade-A',
      'shift': 'All Shifts',
      'completionPct': 96.6,
      'pattern': 'CORE-BOX-CB50',
    },
    {
      'type': 'DAILY_MELT_PLAN',
      'title': 'Daily Induction Melt & Pour Plan',
      'planned': 12.5,
      'actual': 11.2,
      'unit': 'Metric Tons',
      'metalGrade': 'SG 400/12 & FG 260',
      'shift': 'Heats 086 to 093',
      'completionPct': 89.6,
      'pattern': 'Furnace 01 & 02',
    },
  ];

  @override
  void initState() {
    super.initState();
    _fetchPlanningData();
  }

  Future<void> _fetchPlanningData() async {
    setState(() => _isLoading = true);
    try {
      final res = await ref.read(apiClientProvider).get('/production/plan-vs-actual');
      if (res.data != null && res.data['data'] != null && (res.data['data'] as List).isNotEmpty) {
        setState(() {
          _plans = res.data['data'];
        });
      }
    } catch (_) {
      // Use fallback defaults
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _createPlanDialog() {
    final titleCtrl = TextEditingController(text: 'Daily Mold Plan - Line 2');
    final plannedCtrl = TextEditingController(text: '200');
    final gradeCtrl = TextEditingController(text: 'SG 400/12');
    String type = 'DAILY_MOLD_PLAN';
    String unit = 'Boxes';

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Add Daily Production Plan Target', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold)),
        content: SizedBox(
          width: 420,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ErpLabelLeftField(
                label: 'Plan Type',
                child: DropdownButtonFormField<String>(
                  value: type,
                  items: const [
                    DropdownMenuItem(value: 'DAILY_MOLD_PLAN', child: Text('Daily Mold Plan')),
                    DropdownMenuItem(value: 'DAILY_CORE_PLAN', child: Text('Daily Core Plan')),
                    DropdownMenuItem(value: 'DAILY_MELT_PLAN', child: Text('Daily Melt & Pour Plan')),
                  ],
                  onChanged: (v) {
                    type = v ?? type;
                    unit = type == 'DAILY_MELT_PLAN' ? 'Metric Tons' : (type == 'DAILY_CORE_PLAN' ? 'Cores' : 'Boxes');
                  },
                ),
              ),
              const SizedBox(height: 8),
              ErpLabelLeftField(label: 'Plan Description', child: TextFormField(controller: titleCtrl)),
              const SizedBox(height: 8),
              ErpLabelLeftField(label: 'Target Qty', child: TextFormField(controller: plannedCtrl, keyboardType: TextInputType.number)),
              const SizedBox(height: 8),
              ErpLabelLeftField(label: 'Metal / Grade', child: TextFormField(controller: gradeCtrl)),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () {
              final p = double.tryParse(plannedCtrl.text) ?? 100.0;
              setState(() {
                _plans.add({
                  'type': type,
                  'title': titleCtrl.text,
                  'planned': p,
                  'actual': 0.0,
                  'unit': unit,
                  'metalGrade': gradeCtrl.text,
                  'shift': 'Current Shift',
                  'completionPct': 0.0,
                  'pattern': 'Default Line',
                });
              });
              Navigator.pop(ctx);
            },
            child: const Text('Create Plan'),
          ),
        ],
      ),
    );
  }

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
                const Icon(Icons.table_chart, color: AppColors.primary, size: 22),
                const SizedBox(width: 8),
                const Text(
                  'Production Planning & Plan vs. Actual Tracking',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.primary),
                ),
                const Spacer(),
                ElevatedButton.icon(
                  onPressed: _createPlanDialog,
                  icon: const Icon(Icons.add, size: 16),
                  label: const Text('Add Daily Plan'),
                  style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary),
                ),
                const SizedBox(width: 8),
                OutlinedButton.icon(
                  onPressed: _fetchPlanningData,
                  icon: const Icon(Icons.refresh, size: 16),
                  label: const Text('Refresh'),
                ),
              ],
            ),
          ),

          // Planning Cards
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: _plans.length,
                    itemBuilder: (ctx, i) {
                      final item = _plans[i];
                      final planned = (item['planned'] as num).toDouble();
                      final actual = (item['actual'] as num).toDouble();
                      final pct = planned > 0 ? (actual / planned * 100).clamp(0.0, 100.0) : 0.0;
                      final variance = actual - planned;

                      return Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        padding: const EdgeInsets.all(14),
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
                                Icon(
                                  item['type'] == 'DAILY_MELT_PLAN'
                                      ? Icons.local_fire_department
                                      : (item['type'] == 'DAILY_CORE_PLAN' ? Icons.grain : Icons.view_column),
                                  color: AppColors.primary,
                                  size: 20,
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  item['title'] ?? '',
                                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: AppColors.primary),
                                ),
                                const SizedBox(width: 12),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: AppColors.primary.withOpacity(0.08),
                                    borderRadius: BorderRadius.circular(3),
                                  ),
                                  child: Text(
                                    item['metalGrade'] ?? '',
                                    style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: AppColors.primary),
                                  ),
                                ),
                                const Spacer(),
                                Text(
                                  'Efficiency: ${pct.toStringAsFixed(1)}%',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 14,
                                    color: pct >= 90 ? AppColors.success : (pct >= 75 ? AppColors.warning : AppColors.danger),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            // Progress bar
                            ClipRRect(
                              borderRadius: BorderRadius.circular(4),
                              child: LinearProgressIndicator(
                                value: pct / 100.0,
                                minHeight: 8,
                                backgroundColor: Colors.grey.shade200,
                                valueColor: AlwaysStoppedAnimation<Color>(
                                  pct >= 90 ? AppColors.success : (pct >= 75 ? AppColors.warning : AppColors.danger),
                                ),
                              ),
                            ),
                            const SizedBox(height: 12),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                _metricTile('Target Plan', '${planned.toStringAsFixed(1)} ${item['unit']}'),
                                _metricTile('Actual Produced', '${actual.toStringAsFixed(1)} ${item['unit']}'),
                                _metricTile(
                                  'Variance',
                                  '${variance >= 0 ? "+" : ""}${variance.toStringAsFixed(1)} ${item['unit']}',
                                  color: variance >= 0 ? AppColors.success : AppColors.danger,
                                ),
                                _metricTile('Assigned Shift / Line', '${item['shift']} • ${item['pattern']}'),
                              ],
                            ),
                          ],
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Widget _metricTile(String label, String value, {Color? color}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
        const SizedBox(height: 2),
        Text(
          value,
          style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: color ?? AppColors.textPrimary),
        ),
      ],
    );
  }
}
