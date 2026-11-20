import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/constants/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/network/api_client.dart';
import '../../providers/tab_workspace_provider.dart';

class MaterialIssuePage extends ConsumerStatefulWidget {
  const MaterialIssuePage({super.key});

  @override
  ConsumerState<MaterialIssuePage> createState() => _MaterialIssuePageState();
}

class _MaterialIssuePageState extends ConsumerState<MaterialIssuePage> {
  final _formKey = GlobalKey<FormState>();

  String _issueNo = 'Auto (ISS/00151/26-27)';
  DateTime _issueDate = DateTime.now();
  String _issueType = 'PRODUCTION'; // PRODUCTION, MAINTENANCE, JOBWORK
  final _heatNoController = TextEditingController(text: 'HEAT-2026-088');
  final _remarksController = TextEditingController();

  final List<Map<String, dynamic>> _items = [];
  double _totalIssueQty = 0;

  @override
  void initState() {
    super.initState();
    _items.add({
      'item_id': 'item-1',
      'item_code': 'RM-SCRAP-01',
      'item_name': 'Heavy Melting Steel Scrap (HMS 1)',
      'batch_heat_no': 'BATCH-HMS-8812',
      'current_balance': 2500.0,
      'qty': 1200.0,
      'uom': 'KG',
      'rate': 42.50,
      'amount': 51000.0,
    });
    _recalculate();
  }

  void _recalculate() {
    double totalQ = 0;
    for (final item in _items) {
      totalQ += (item['qty'] as num?)?.toDouble() ?? 0;
    }
    setState(() => _totalIssueQty = totalQ);
  }

  Future<void> _handleSaveIssue() async {
    final payload = {
      'header': {
        'issue_date': _issueDate.toIso8601String().split('T').first,
        'issue_type': _issueType,
        'heat_no': _heatNoController.text.trim(),
        'remarks': _remarksController.text.trim(),
      },
      'items': _items,
    };

    final api = ApiClient();
    try {
      final res = await api.dio.post('/stores/issue', data: payload);
      if (res.statusCode == 200 || res.statusCode == 201) {
        setState(() {
          _issueNo = res.data['data']['issueNo'];
        });
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Material Issue $_issueNo posted! Stock deducted.'),
              backgroundColor: Colors.green,
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(api.extractErrorMessage(e)), backgroundColor: Colors.red),
        );
      }
    }
  }

  @override
  void dispose() {
    _heatNoController.dispose();
    _remarksController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Form(
        key: _formKey,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Top Action Bar
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(4),
                  border: Border.all(color: AppColors.border),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.unarchive, color: AppColors.primary, size: 20),
                    const SizedBox(width: 8),
                    const Text(
                      'Material Issue (Melting Heat / Plant)',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.primary),
                    ),
                    const Spacer(),
                    OutlinedButton(
                      onPressed: () => ref.read(tabWorkspaceProvider.notifier).closeTab('STR_ISSUE'),
                      child: const Text('Close (Esc)'),
                    ),
                    const SizedBox(width: 8),
                    ElevatedButton.icon(
                      icon: const Icon(Icons.check_circle, size: 16),
                      label: const Text('Post Issue & Deduct Stock (F2)'),
                      onPressed: _handleSaveIssue,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),

              // Header Details Group Box
              ErpGroupBox(
                title: 'Issue Details & Destination',
                child: Row(
                  children: [
                    Expanded(
                      child: ErpLabelLeftField(
                        label: 'Issue Number',
                        field: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                          decoration: BoxDecoration(
                            color: AppColors.surfaceMuted,
                            border: Border.all(color: AppColors.border),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(_issueNo, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: ErpLabelLeftField(
                        label: 'Issue Type',
                        isRequired: true,
                        field: DropdownButtonFormField<String>(
                          value: _issueType,
                          items: const [
                            DropdownMenuItem(value: 'PRODUCTION', child: Text('Melting Production (Heat Mix)')),
                            DropdownMenuItem(value: 'MAINTENANCE', child: Text('Maintenance Spare / Refractory')),
                            DropdownMenuItem(value: 'JOBWORK', child: Text('Job Work Outward')),
                          ],
                          onChanged: (v) => setState(() => _issueType = v!),
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: ErpLabelLeftField(
                        label: 'Furnace Heat No',
                        isRequired: _issueType == 'PRODUCTION',
                        field: TextFormField(
                          controller: _heatNoController,
                          decoration: const InputDecoration(hintText: 'e.g. HEAT-2026-088'),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),

              // Items Grid with Available Stock Validation
              Expanded(
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(4),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Column(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                        color: AppColors.surfaceMuted,
                        child: Row(
                          children: [
                            OutlinedButton.icon(
                              icon: const Icon(Icons.add, size: 14),
                              label: const Text('Add Raw Material Row'),
                              onPressed: () {
                                setState(() {
                                  _items.add({
                                    'item_id': 'item-2',
                                    'item_code': 'FA-FE-SI-75',
                                    'item_name': 'Ferro Silicon 75%',
                                    'batch_heat_no': 'BATCH-FESI-01',
                                    'current_balance': 850.0,
                                    'qty': 25.0,
                                    'uom': 'KG',
                                    'rate': 135.0,
                                    'amount': 3375.0,
                                  });
                                  _recalculate();
                                });
                              },
                            ),
                            const Spacer(),
                            Text('Items to Issue: ${_items.length}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 11)),
                          ],
                        ),
                      ),
                      Expanded(
                        child: SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: SingleChildScrollView(
                            child: DataTable(
                              headingRowHeight: 32,
                              dataRowMinHeight: 32,
                              dataRowMaxHeight: 36,
                              headingRowColor: MaterialStateProperty.all(const Color(0xFFF1F5F9)),
                              columns: const [
                                DataColumn(label: Text('#', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11))),
                                DataColumn(label: Text('Item Code / Name', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11))),
                                DataColumn(label: Text('Batch No', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11))),
                                DataColumn(label: Text('Current Stock', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11))),
                                DataColumn(label: Text('Issue Qty', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11))),
                                DataColumn(label: Text('UOM', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11))),
                                DataColumn(label: Text('Rate (₹)', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11))),
                                DataColumn(label: Text('Total Valuation (₹)', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11))),
                              ],
                              rows: _items.asMap().entries.map((entry) {
                                final idx = entry.key;
                                final item = entry.value;

                                return DataRow(cells: [
                                  DataCell(Text('${idx + 1}', style: const TextStyle(fontSize: 11))),
                                  DataCell(Text('${item['item_code']} • ${item['item_name']}', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold))),
                                  DataCell(Text('${item['batch_heat_no']}', style: const TextStyle(fontSize: 11))),
                                  DataCell(
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                      decoration: BoxDecoration(
                                        color: Colors.green.withOpacity(0.12),
                                        borderRadius: BorderRadius.circular(3),
                                      ),
                                      child: Text(
                                        '${item['current_balance']} ${item['uom']}',
                                        style: const TextStyle(color: Colors.green, fontWeight: FontWeight.bold, fontSize: 11),
                                      ),
                                    ),
                                  ),
                                  DataCell(
                                    SizedBox(
                                      width: 85,
                                      child: TextFormField(
                                        initialValue: item['qty'].toString(),
                                        style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
                                        onChanged: (v) {
                                          item['qty'] = double.tryParse(v) ?? 0;
                                          _recalculate();
                                        },
                                      ),
                                    ),
                                  ),
                                  DataCell(Text('${item['uom']}', style: const TextStyle(fontSize: 11))),
                                  DataCell(Text('₹ ${item['rate']}', style: const TextStyle(fontSize: 11))),
                                  DataCell(Text('₹ ${(item['amount'] as num?)?.toStringAsFixed(2)}', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold))),
                                ]);
                              }).toList(),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 8),

              // Bottom Summary Bar
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(4),
                  border: Border.all(color: AppColors.border),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Total Material Issued: $_totalIssueQty KG', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                    Text(
                      'Ready for Melting & Charge Preparation',
                      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.accent),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
