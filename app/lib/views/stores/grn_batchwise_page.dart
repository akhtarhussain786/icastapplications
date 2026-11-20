import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/constants/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/network/api_client.dart';
import '../../providers/tab_workspace_provider.dart';

class GrnBatchwisePage extends ConsumerStatefulWidget {
  const GrnBatchwisePage({super.key});

  @override
  ConsumerState<GrnBatchwisePage> createState() => _GrnBatchwisePageState();
}

class _GrnBatchwisePageState extends ConsumerState<GrnBatchwisePage> {
  final _formKey = GlobalKey<FormState>();

  String _grnNo = 'Auto (GRN/00201/26-27)';
  DateTime _grnDate = DateTime.now();
  String? _supplierId;
  String _supplierName = 'Select Supplier';
  final _challanNoController = TextEditingController();
  final _vehicleNoController = TextEditingController();
  final _transporterController = TextEditingController();
  final _remarksController = TextEditingController();

  final List<Map<String, dynamic>> _items = [];
  double _totalAcceptedQty = 0;
  double _totalAmount = 0;

  @override
  void initState() {
    super.initState();
    // Sample initial row
    _items.add({
      'item_id': 'item-1',
      'item_code': 'RM-SCRAP-01',
      'item_name': 'Heavy Melting Steel Scrap (HMS 1)',
      'batch_heat_no': 'BATCH-HMS-8812',
      'uom': 'KG',
      'received_qty': 2500.0,
      'accepted_qty': 2500.0,
      'rejected_qty': 0.0,
      'rate': 42.50,
      'amount': 106250.0,
    });
    _recalculate();
  }

  void _recalculate() {
    double totalQ = 0;
    double totalA = 0;
    for (final item in _items) {
      final acc = (item['accepted_qty'] as num?)?.toDouble() ?? 0;
      final rate = (item['rate'] as num?)?.toDouble() ?? 0;
      item['amount'] = acc * rate;
      totalQ += acc;
      totalA += item['amount'];
    }
    setState(() {
      _totalAcceptedQty = totalQ;
      _totalAmount = totalA;
    });
  }

  void _loadPendingPOs() async {
    final api = ApiClient();
    List<dynamic> pos = [];
    try {
      final res = await api.dio.get('/stores/pending-pos');
      pos = res.data['data'] ?? [];
    } catch (_) {}

    if (!mounted) return;

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Load From Approved Purchase Orders', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
        content: SizedBox(
          width: 580,
          child: pos.isEmpty
              ? const Padding(
                  padding: EdgeInsets.all(16),
                  child: Text('No pending approved purchase orders found.', style: TextStyle(fontSize: 12)),
                )
              : ListView.separated(
                  shrinkWrap: true,
                  itemCount: pos.length,
                  separatorBuilder: (_, __) => const Divider(height: 1),
                  itemBuilder: (context, i) {
                    final p = pos[i];
                    return ListTile(
                      dense: true,
                      title: Text('${p['item_name']} (${p['item_code']})', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                      subtitle: Text('PO #${p['po_no']} • Pending Qty: ${p['pending_qty']} ${p['uom']} • Vendor: ${p['supplier_name']}'),
                      trailing: ElevatedButton(
                        style: ElevatedButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4)),
                        onPressed: () {
                          setState(() {
                            _supplierId = p['supplier_id'];
                            _supplierName = p['supplier_name'] ?? '';
                            _items.add({
                              'item_id': p['item_id'],
                              'po_item_id': p['po_item_id'],
                              'item_code': p['item_code'],
                              'item_name': p['item_name'],
                              'batch_heat_no': 'BATCH-${DateTime.now().millisecondsSinceEpoch.toString().slice(-5)}',
                              'uom': p['uom'] ?? 'KG',
                              'received_qty': (p['pending_qty'] as num?)?.toDouble() ?? 100.0,
                              'accepted_qty': (p['pending_qty'] as num?)?.toDouble() ?? 100.0,
                              'rejected_qty': 0.0,
                              'rate': (p['rate'] as num?)?.toDouble() ?? 0.0,
                              'amount': 0.0,
                            });
                            _recalculate();
                          });
                          Navigator.of(ctx).pop();
                        },
                        child: const Text('Receive Item'),
                      ),
                    );
                  },
                ),
        ),
        actions: [
          OutlinedButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('Cancel')),
        ],
      ),
    );
  }

  Future<void> _handleSaveGRN() async {
    final payload = {
      'header': {
        'grn_date': _grnDate.toIso8601String().split('T').first,
        'supplier_id': _supplierId ?? 'SUPP-001',
        'challan_no': _challanNoController.text,
        'vehicle_no': _vehicleNoController.text,
        'transporter': _transporterController.text,
        'remarks': _remarksController.text,
      },
      'items': _items,
    };

    final api = ApiClient();
    try {
      final res = await api.dio.post('/stores/grn', data: payload);
      if (res.statusCode == 200 || res.statusCode == 201) {
        setState(() {
          _grnNo = res.data['data']['grnNo'];
        });
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('GRN $_grnNo posted successfully! Stock ledger updated.'),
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
    _challanNoController.dispose();
    _vehicleNoController.dispose();
    _transporterController.dispose();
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
                    const Icon(Icons.move_to_inbox, color: AppColors.primary, size: 20),
                    const SizedBox(width: 8),
                    const Text(
                      'Material Inward - GRN Batchwise',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.primary),
                    ),
                    const Spacer(),
                    OutlinedButton(
                      onPressed: () => ref.read(tabWorkspaceProvider.notifier).closeTab('STR_GRN'),
                      child: const Text('Close (Esc)'),
                    ),
                    const SizedBox(width: 8),
                    ElevatedButton.icon(
                      icon: const Icon(Icons.check_circle, size: 16),
                      label: const Text('Post GRN & Stock (F2)'),
                      onPressed: _handleSaveGRN,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),

              // Header Details Group Box
              ErpGroupBox(
                title: 'Goods Receipt Note Header',
                child: Row(
                  children: [
                    Expanded(
                      child: ErpLabelLeftField(
                        label: 'GRN Number',
                        field: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                          decoration: BoxDecoration(
                            color: AppColors.surfaceMuted,
                            border: Border.all(color: AppColors.border),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(_grnNo, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: ErpLabelLeftField(
                        label: 'Challan No',
                        field: TextFormField(
                          controller: _challanNoController,
                          decoration: const InputDecoration(hintText: 'Vendor delivery challan'),
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: ErpLabelLeftField(
                        label: 'Vehicle No',
                        field: TextFormField(
                          controller: _vehicleNoController,
                          decoration: const InputDecoration(hintText: 'e.g. MH-09-CV-4421'),
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: ErpLabelLeftField(
                        label: 'Transporter',
                        field: TextFormField(
                          controller: _transporterController,
                          decoration: const InputDecoration(hintText: 'Transport logistics name'),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),

              // Batchwise Item Details Table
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
                              icon: const Icon(Icons.input, size: 14),
                              label: const Text('Load From Approved PO'),
                              onPressed: _loadPendingPOs,
                            ),
                            const Spacer(),
                            Text('Batch Rows: ${_items.length}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 11)),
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
                                DataColumn(label: Text('Heat / Batch No', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11))),
                                DataColumn(label: Text('UOM', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11))),
                                DataColumn(label: Text('Received Qty', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11))),
                                DataColumn(label: Text('Accepted Qty', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11))),
                                DataColumn(label: Text('Rejected Qty', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11))),
                                DataColumn(label: Text('Rate (₹)', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11))),
                                DataColumn(label: Text('Amount (₹)', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11))),
                              ],
                              rows: _items.asMap().entries.map((entry) {
                                final idx = entry.key;
                                final item = entry.value;

                                return DataRow(cells: [
                                  DataCell(Text('${idx + 1}', style: const TextStyle(fontSize: 11))),
                                  DataCell(
                                    SizedBox(
                                      width: 200,
                                      child: Text('${item['item_code']} • ${item['item_name']}', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600)),
                                    ),
                                  ),
                                  DataCell(
                                    SizedBox(
                                      width: 140,
                                      child: TextFormField(
                                        initialValue: item['batch_heat_no'],
                                        style: const TextStyle(fontSize: 11),
                                        onChanged: (v) => item['batch_heat_no'] = v,
                                      ),
                                    ),
                                  ),
                                  DataCell(Text(item['uom'] ?? 'KG', style: const TextStyle(fontSize: 11))),
                                  DataCell(Text('${item['received_qty']}', style: const TextStyle(fontSize: 11))),
                                  DataCell(
                                    SizedBox(
                                      width: 80,
                                      child: TextFormField(
                                        initialValue: item['accepted_qty'].toString(),
                                        style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
                                        onChanged: (v) {
                                          item['accepted_qty'] = double.tryParse(v) ?? 0;
                                          _recalculate();
                                        },
                                      ),
                                    ),
                                  ),
                                  DataCell(
                                    SizedBox(
                                      width: 70,
                                      child: TextFormField(
                                        initialValue: item['rejected_qty'].toString(),
                                        style: const TextStyle(fontSize: 11, color: Colors.red),
                                        onChanged: (v) {
                                          item['rejected_qty'] = double.tryParse(v) ?? 0;
                                          _recalculate();
                                        },
                                      ),
                                    ),
                                  ),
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
                    Text('Total Accepted Quantity: $_totalAcceptedQty KG', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                    Text(
                      'Total Inward Valuation: ₹ ${_totalAmount.toStringAsFixed(2)}',
                      style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: AppColors.primary),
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

extension StringSlice on String {
  String slice(int start, [int? end]) {
    final s = start < 0 ? length + start : start;
    final e = end == null ? length : (end < 0 ? length + end : end);
    return substring(s.clamp(0, length), e.clamp(0, length));
  }
}
