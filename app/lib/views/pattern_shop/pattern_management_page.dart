import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/constants/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/network/api_client.dart';
import '../../providers/tab_workspace_provider.dart';

class PatternManagementPage extends ConsumerStatefulWidget {
  const PatternManagementPage({super.key});

  @override
  ConsumerState<PatternManagementPage> createState() => _PatternManagementPageState();
}

class _PatternManagementPageState extends ConsumerState<PatternManagementPage> {
  List<Map<String, dynamic>> _patterns = [];
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _loadPatterns();
  }

  Future<void> _loadPatterns() async {
    setState(() => _isLoading = true);
    final api = ApiClient();
    try {
      final res = await api.dio.get('/pattern-shop/dashboard');
      if (res.statusCode == 200 && mounted) {
        setState(() {
          _patterns = List<Map<String, dynamic>>.from(res.data['data'] ?? []);
          _isLoading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _showReleaseDialog(Map<String, dynamic> pattern) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Release ${pattern['name']} to Mold Line', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Pattern Code: ${pattern['code']} • Location: ${pattern['location']}'),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              value: 'line-1',
              decoration: const InputDecoration(labelText: 'Target Mold Line'),
              items: const [
                DropdownMenuItem(value: 'line-1', child: Text('DISA Match 130 High Pressure Line')),
                DropdownMenuItem(value: 'line-2', child: Text('Simultaneous Jolt Squeeze Line')),
              ],
              onChanged: (_) {},
            ),
          ],
        ),
        actions: [
          OutlinedButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              Navigator.of(ctx).pop();
              final api = ApiClient();
              await api.dio.post('/pattern-shop/release', data: {
                'patternId': pattern['id'],
                'moldlineId': 'b0000000-0000-0000-0000-000000000001',
              });
              _loadPatterns();
            },
            child: const Text('Confirm Release'),
          ),
        ],
      ),
    );
  }

  void _showReturnDialog(Map<String, dynamic> pattern) {
    final moldsCtrl = TextEditingController(text: '350');
    final condCtrl = TextEditingController(text: 'Good - Visual check OK');

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Return ${pattern['name']} from Mold Line', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: moldsCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Molds Produced in this Run'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: condCtrl,
              decoration: const InputDecoration(labelText: 'Condition on Return'),
            ),
          ],
        ),
        actions: [
          OutlinedButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              Navigator.of(ctx).pop();
              final api = ApiClient();
              await api.dio.post('/pattern-shop/return', data: {
                'patternId': pattern['id'],
                'moldsProduced': int.tryParse(moldsCtrl.text) ?? 0,
                'condition': condCtrl.text,
              });
              _loadPatterns();
            },
            child: const Text('Log Return & Cycles'),
          ),
        ],
      ),
    );
  }

  void _showResetDialog(Map<String, dynamic> pattern) {
    final newLimitCtrl = TextEditingController(text: '60000');
    final reasonCtrl = TextEditingController(text: 'Complete CNC Tooling Recut and Surface Hardening');

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Tool Life Reset - ${pattern['code']}', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: newLimitCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'New Total Cycle Capacity'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: reasonCtrl,
              decoration: const InputDecoration(labelText: 'Reset Reason / Tooling Rework Details'),
            ),
          ],
        ),
        actions: [
          OutlinedButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('Cancel')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.accent),
            onPressed: () async {
              Navigator.of(ctx).pop();
              final api = ApiClient();
              await api.dio.post('/pattern-shop/tool-life-reset', data: {
                'patternId': pattern['id'],
                'newLifeCycles': int.tryParse(newLimitCtrl.text) ?? 50000,
                'reason': reasonCtrl.text,
              });
              _loadPatterns();
            },
            child: const Text('Reset Life Meter'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Top Toolbar
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(4),
                border: Border.all(color: AppColors.border),
              ),
              child: Row(
                children: [
                  const Icon(Icons.architecture, color: AppColors.primary, size: 22),
                  const SizedBox(width: 8),
                  const Text(
                    'Pattern Shop & Tool Life Management',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.primary),
                  ),
                  const Spacer(),
                  OutlinedButton.icon(
                    icon: const Icon(Icons.refresh, size: 16),
                    label: const Text('Refresh'),
                    onPressed: _loadPatterns,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),

            // Pattern Fleet Grid
            Expanded(
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(4),
                  border: Border.all(color: AppColors.border),
                ),
                child: _isLoading
                    ? const Center(child: CircularProgressIndicator())
                    : _patterns.isEmpty
                        ? const Center(child: Text('No patterns found in shop directory.', style: TextStyle(color: AppColors.textMuted)))
                        : SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: SingleChildScrollView(
                              child: DataTable(
                                headingRowHeight: 34,
                                dataRowMinHeight: 36,
                                dataRowMaxHeight: 40,
                                headingRowColor: MaterialStateProperty.all(AppColors.surfaceMuted),
                                columns: const [
                                  DataColumn(label: Text('Pattern Code', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12))),
                                  DataColumn(label: Text('Pattern Name', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12))),
                                  DataColumn(label: Text('Customer', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12))),
                                  DataColumn(label: Text('Cavities', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12))),
                                  DataColumn(label: Text('Status', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12))),
                                  DataColumn(label: Text('Location', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12))),
                                  DataColumn(label: Text('Tool Life Used', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12))),
                                  DataColumn(label: Text('Actions', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12))),
                                ],
                                rows: _patterns.map((p) {
                                  final usedPct = (p['life_used_pct'] as num?)?.toDouble() ?? 0;
                                  final status = p['status'] ?? 'ACTIVE';

                                  return DataRow(cells: [
                                    DataCell(Text(p['code'] ?? '-', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12))),
                                    DataCell(Text(p['name'] ?? '-', style: const TextStyle(fontSize: 12))),
                                    DataCell(Text(p['customer_name'] ?? '-', style: const TextStyle(fontSize: 12))),
                                    DataCell(Text('${p['cavity_count'] ?? 1} Nos', style: const TextStyle(fontSize: 12))),
                                    DataCell(
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                        decoration: BoxDecoration(
                                          color: status == 'ON_MOLDLINE' ? Colors.amber.withOpacity(0.15) : Colors.green.withOpacity(0.15),
                                          borderRadius: BorderRadius.circular(3),
                                        ),
                                        child: Text(
                                          status,
                                          style: TextStyle(
                                            fontSize: 10,
                                            fontWeight: FontWeight.bold,
                                            color: status == 'ON_MOLDLINE' ? Colors.amber.shade900 : Colors.green,
                                          ),
                                        ),
                                      ),
                                    ),
                                    DataCell(Text(p['location'] ?? 'Rack-01', style: const TextStyle(fontSize: 12))),
                                    DataCell(
                                      SizedBox(
                                        width: 140,
                                        child: Column(
                                          mainAxisAlignment: MainAxisAlignment.center,
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Row(
                                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                              children: [
                                                Text('${p['current_life_cycles']} / ${p['total_life_cycles']}', style: const TextStyle(fontSize: 10)),
                                                Text('$usedPct %', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: usedPct > 80 ? Colors.red : AppColors.primary)),
                                              ],
                                            ),
                                            const SizedBox(height: 3),
                                            LinearProgressIndicator(
                                              value: (usedPct / 100).clamp(0.0, 1.0),
                                              backgroundColor: AppColors.borderLight,
                                              color: usedPct > 80 ? Colors.red : AppColors.accent,
                                              minHeight: 4,
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                    DataCell(
                                      Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          if (status != 'ON_MOLDLINE')
                                            IconButton(
                                              icon: const Icon(Icons.output, size: 16, color: Colors.blue),
                                              tooltip: 'Release to Mold Line',
                                              onPressed: () => _showReleaseDialog(p),
                                            )
                                          else
                                            IconButton(
                                              icon: const Icon(Icons.input, size: 16, color: Colors.green),
                                              tooltip: 'Return & Log Molds',
                                              onPressed: () => _showReturnDialog(p),
                                            ),
                                          IconButton(
                                            icon: const Icon(Icons.restore, size: 16, color: AppColors.accent),
                                            tooltip: 'Reset Tool Life',
                                            onPressed: () => _showResetDialog(p),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ]);
                                }).toList(),
                              ),
                            ),
                          ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
