import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/constants/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/network/api_client.dart';
import '../../providers/auth_provider.dart';
import '../../providers/tab_workspace_provider.dart';

class PurchaseOrderPage extends ConsumerStatefulWidget {
  final String? poId;

  const PurchaseOrderPage({super.key, this.poId});

  @override
  ConsumerState<PurchaseOrderPage> createState() => _PurchaseOrderPageState();
}

class _PurchaseOrderPageState extends ConsumerState<PurchaseOrderPage>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final _formKey = GlobalKey<FormState>();

  // Header Details
  String _poType = 'Purchase Order-N'; // Purchase Order-N, Service, Casting Purchase, Job Order, Pattern Order
  final _entryNoController = TextEditingController(text: 'ENT-2026-001');
  String _poNo = 'Generating...';
  DateTime _poDate = DateTime.now();
  String? _supplierId;
  String _supplierName = 'Select Supplier';
  final _supplierAddressController = TextEditingController();
  String? _deliveryUnitId;
  final _refDocNoController = TextEditingController();
  String _status = 'DRAFT';

  // Tabs Data
  final List<Map<String, dynamic>> _itemDetails = [];
  final List<Map<String, dynamic>> _serviceItems = [];
  final List<Map<String, dynamic>> _castingPurchases = [];
  final List<Map<String, dynamic>> _jobOrders = [];
  final List<Map<String, dynamic>> _patternOrders = [];
  final List<Map<String, dynamic>> _attachments = [];

  // Other Details
  final _paymentTermsController = TextEditingController(text: '30 Days Net from GRN');
  final _deliveryTermsController = TextEditingController(text: 'Door Delivery to Foundry Shiroli Plant');
  final _remarksController = TextEditingController();

  // Summary Totals
  double _totalQty = 0;
  double _totalAmount = 0;
  double _subtotal = 0;
  double _cgst = 0;
  double _sgst = 0;
  double _igst = 0;

  // Options
  List<Map<String, dynamic>> _suppliers = [];
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 8, vsync: this);
    _loadSuppliers();

    // Default item row
    _itemDetails.add({
      'item_id': 'item-1',
      'item_code': 'RM-SCRAP-01',
      'item_name': 'Heavy Melting Steel Scrap (HMS 1)',
      'uom': 'KG',
      'rate': 42.50,
      'discount_pct': 0.0,
      'delivery_date': DateTime.now().add(const Duration(days: 7)).toIso8601String().split('T').first,
      'tolerance': '+/- 5%',
      'tc_required': true,
      'hsn': '7204',
      'item_parameter': 'Clean HMS 1, max length 500mm',
      'qty': 2000.0,
      'amount': 85000.0,
      'description': 'Standard induction furnace charge',
    });

    _recalculateTotals();
  }

  Future<void> _loadSuppliers() async {
    final api = ApiClient();
    try {
      final res = await api.dio.get('/masters/lookup/supplier');
      if (res.statusCode == 200 && mounted) {
        setState(() {
          _suppliers = List<Map<String, dynamic>>.from(res.data['data'] ?? []);
          if (_suppliers.isNotEmpty) {
            _supplierId = _suppliers.first['id'];
            _supplierName = _suppliers.first['name'];
            _supplierAddressController.text = 'Plot 42, Shiroli Industrial Area, Kolhapur';
          }
        });
      }
    } catch (_) {}
  }

  void _recalculateTotals() {
    double qtySum = 0;
    double subSum = 0;

    for (final item in _itemDetails) {
      final q = (item['qty'] as num?)?.toDouble() ?? 0;
      final r = (item['rate'] as num?)?.toDouble() ?? 0;
      final disc = (item['discount_pct'] as num?)?.toDouble() ?? 0;
      final lineAmt = q * r * (1 - disc / 100);
      item['amount'] = double.parse(lineAmt.toStringAsFixed(2));

      qtySum += q;
      subSum += item['amount'];
    }

    for (final svc in _serviceItems) {
      subSum += ((svc['qty'] as num?)?.toDouble() ?? 1) * ((svc['rate'] as num?)?.toDouble() ?? 0);
    }

    for (final cast in _castingPurchases) {
      subSum += (cast['amount'] as num?)?.toDouble() ?? 0;
    }

    final cg = double.parse((subSum * 0.09).toStringAsFixed(2));
    final sg = double.parse((subSum * 0.09).toStringAsFixed(2));

    setState(() {
      _totalQty = qtySum;
      _subtotal = subSum;
      _cgst = cg;
      _sgst = sg;
      _totalAmount = subSum + cg + sg;
    });
  }

  void _showRateHistory(String itemId, String itemName) async {
    final api = ApiClient();
    List<dynamic> history = [];
    try {
      final res = await api.dio.get('/purchase/rate-history/$itemId');
      history = res.data['data'] ?? [];
    } catch (_) {}

    if (!mounted) return;

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Row(
          children: [
            const Icon(Icons.history, color: AppColors.primary, size: 20),
            const SizedBox(width: 8),
            Text('Rate History - $itemName', style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold)),
          ],
        ),
        content: SizedBox(
          width: 500,
          child: history.isEmpty
              ? const Padding(
                  padding: EdgeInsets.all(16),
                  child: Text('No previous PO purchase history found for this item.', style: TextStyle(fontSize: 12)),
                )
              : DataTable(
                  headingRowHeight: 30,
                  dataRowMinHeight: 28,
                  dataRowMaxHeight: 32,
                  columns: const [
                    DataColumn(label: Text('PO No', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11))),
                    DataColumn(label: Text('Date', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11))),
                    DataColumn(label: Text('Supplier', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11))),
                    DataColumn(label: Text('Rate (₹)', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11))),
                  ],
                  rows: history.map((h) {
                    return DataRow(cells: [
                      DataCell(Text(h['po_no'] ?? '-', style: const TextStyle(fontSize: 11))),
                      DataCell(Text(h['po_date']?.toString().split('T').first ?? '-', style: const TextStyle(fontSize: 11))),
                      DataCell(Text(h['supplier_name'] ?? '-', style: const TextStyle(fontSize: 11))),
                      DataCell(Text('₹ ${h['rate']}', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold))),
                    ]);
                  }).toList(),
                ),
        ),
        actions: [
          ElevatedButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('Close')),
        ],
      ),
    );
  }

  void _loadFromPurchaseIndent() async {
    final api = ApiClient();
    List<dynamic> indents = [];
    try {
      final res = await api.dio.get('/purchase/pending-indents');
      indents = res.data['data'] ?? [];
    } catch (_) {}

    if (!mounted) return;

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Load From Approved Purchase Indents', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
        content: SizedBox(
          width: 580,
          child: indents.isEmpty
              ? const Padding(
                  padding: EdgeInsets.all(16),
                  child: Text('No pending approved indents found.', style: TextStyle(fontSize: 12)),
                )
              : ListView.separated(
                  shrinkWrap: true,
                  itemCount: indents.length,
                  separatorBuilder: (_, __) => const Divider(height: 1),
                  itemBuilder: (context, idx) {
                    final ind = indents[idx];
                    return ListTile(
                      dense: true,
                      title: Text('${ind['item_name']} (${ind['item_code']})', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                      subtitle: Text('Indent #${ind['indent_no']} • Req Qty: ${ind['required_qty']} ${ind['uom']} • Dept: ${ind['dept_name']}'),
                      trailing: ElevatedButton(
                        style: ElevatedButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4)),
                        onPressed: () {
                          setState(() {
                            _itemDetails.add({
                              'item_id': ind['item_id'],
                              'indent_item_id': ind['indent_item_id'],
                              'item_code': ind['item_code'],
                              'item_name': ind['item_name'],
                              'uom': ind['uom'] ?? 'KG',
                              'rate': (ind['standard_rate'] as num?)?.toDouble() ?? 50.0,
                              'discount_pct': 0.0,
                              'delivery_date': DateTime.now().add(const Duration(days: 10)).toIso8601String().split('T').first,
                              'tolerance': '+/- 5%',
                              'tc_required': true,
                              'hsn': '7204',
                              'qty': (ind['required_qty'] as num?)?.toDouble() ?? 100.0,
                              'amount': 0.0,
                              'description': 'Loaded from Indent #${ind['indent_no']}',
                            });
                            _recalculateTotals();
                          });
                          Navigator.of(ctx).pop();
                        },
                        child: const Text('Add Row'),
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

  Future<void> _handleSavePO() async {
    final payload = {
      'header': {
        'po_type': _poType,
        'entry_no': _entryNoController.text,
        'po_date': _poDate.toIso8601String().split('T').first,
        'supplier_id': _supplierId,
        'supplier_address': _supplierAddressController.text,
        'delivery_unit_id': _deliveryUnitId,
        'ref_doc_no': _refDocNoController.text,
        'payment_terms': _paymentTermsController.text,
        'delivery_terms': _deliveryTermsController.text,
        'remarks': _remarksController.text,
      },
      'items': _itemDetails,
      'serviceItems': _serviceItems,
    };

    final api = ApiClient();
    try {
      final res = await api.dio.post('/purchase/orders', data: payload);
      if (res.statusCode == 200 || res.statusCode == 201) {
        setState(() {
          _poNo = res.data['data']['header']['po_no'];
          _status = 'DRAFT';
        });
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('PO $_poNo generated and saved!'), backgroundColor: Colors.green),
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
    _tabController.dispose();
    _entryNoController.dispose();
    _supplierAddressController.dispose();
    _refDocNoController.dispose();
    _paymentTermsController.dispose();
    _deliveryTermsController.dispose();
    _remarksController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Focus(
      autofocus: true,
      onKeyEvent: (node, event) {
        if (event is KeyDownEvent) {
          if (event.logicalKey == LogicalKeyboardKey.f2) {
            _handleSavePO();
            return KeyEventResult.handled;
          } else if (event.logicalKey == LogicalKeyboardKey.escape) {
            ref.read(tabWorkspaceProvider.notifier).closeTab('PUR_PO');
            return KeyEventResult.handled;
          }
        }
        return KeyEventResult.ignored;
      },
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Top Action Bar
              _buildTopActionBar(),

              // PO Header Group Box
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                child: _buildHeaderGroupBox(),
              ),

              // Tab Bar (8 Tabs)
              Container(
                margin: const EdgeInsets.symmetric(horizontal: 12),
                color: Colors.white,
                child: TabBar(
                  controller: _tabController,
                  isScrollable: true,
                  labelColor: AppColors.primary,
                  unselectedLabelColor: AppColors.textSecondary,
                  indicatorColor: AppColors.accent,
                  indicatorWeight: 3,
                  labelStyle: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
                  tabs: const [
                    Tab(icon: Icon(Icons.list_alt, size: 15), text: 'Item Detail'),
                    Tab(icon: Icon(Icons.home_repair_service, size: 15), text: 'Service Items'),
                    Tab(icon: Icon(Icons.view_in_ar, size: 15), text: 'Casting Purchase'),
                    Tab(icon: Icon(Icons.handyman, size: 15), text: 'Job Order'),
                    Tab(icon: Icon(Icons.architecture, size: 15), text: 'Pattern Order'),
                    Tab(icon: Icon(Icons.assignment, size: 15), text: 'Other Detail'),
                    Tab(icon: Icon(Icons.calculate, size: 15), text: 'Tax Calculation'),
                    Tab(icon: Icon(Icons.attach_file, size: 15), text: 'Ref. Doc'),
                  ],
                ),
              ),

              // Tab Views Content
              Expanded(
                child: Container(
                  margin: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    border: Border.all(color: AppColors.border),
                  ),
                  child: TabBarView(
                    controller: _tabController,
                    children: [
                      _buildItemDetailTab(),
                      _buildServiceItemsTab(),
                      _buildCastingPurchaseTab(),
                      _buildJobOrderTab(),
                      _buildPatternOrderTab(),
                      _buildOtherDetailTab(),
                      _buildTaxCalculationTab(),
                      _buildRefDocTab(),
                    ],
                  ),
                ),
              ),

              // Totals Footer Bar
              _buildTotalsFooterBar(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTopActionBar() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(bottom: BorderSide(color: AppColors.border)),
      ),
      child: Row(
        children: [
          const Icon(Icons.shopping_bag, color: AppColors.primary, size: 20),
          const SizedBox(width: 8),
          const Text(
            'Purchase Order',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.primary),
          ),
          const SizedBox(width: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: _status == 'APPROVED' ? Colors.green.withOpacity(0.15) : AppColors.steel.withOpacity(0.15),
              borderRadius: BorderRadius.circular(4),
            ),
            child: Text(
              _status,
              style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: _status == 'APPROVED' ? Colors.green : AppColors.steel),
            ),
          ),
          const Spacer(),
          OutlinedButton.icon(
            icon: const Icon(Icons.print, size: 15),
            label: const Text('Print PDF'),
            onPressed: () {},
          ),
          const SizedBox(width: 8),
          ElevatedButton.icon(
            icon: const Icon(Icons.save, size: 15),
            label: const Text('Save (F2)'),
            onPressed: _handleSavePO,
          ),
        ],
      ),
    );
  }

  Widget _buildHeaderGroupBox() {
    return ErpGroupBox(
      title: 'Order Header & Party Details',
      child: Column(
        children: [
          Row(
            children: [
              // PO Type
              Expanded(
                child: ErpLabelLeftField(
                  label: 'PO Type',
                  isRequired: true,
                  field: DropdownButtonFormField<String>(
                    value: _poType,
                    isExpanded: true,
                    items: const [
                      DropdownMenuItem(value: 'Purchase Order-N', child: Text('Purchase Order-N (Standard)')),
                      DropdownMenuItem(value: 'Service', child: Text('Service Order')),
                      DropdownMenuItem(value: 'Casting Purchase', child: Text('Casting Purchase')),
                      DropdownMenuItem(value: 'Job Order', child: Text('Job Order (Subcontract)')),
                      DropdownMenuItem(value: 'Pattern Order', child: Text('Pattern Order (Tooling)')),
                    ],
                    onChanged: (v) => setState(() => _poType = v!),
                  ),
                ),
              ),
              const SizedBox(width: 16),

              // Entry No
              Expanded(
                child: ErpLabelLeftField(
                  label: 'Entry No',
                  field: TextFormField(controller: _entryNoController),
                ),
              ),
              const SizedBox(width: 16),

              // PO No
              Expanded(
                child: ErpLabelLeftField(
                  label: 'PO No',
                  field: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceMuted,
                      border: Border.all(color: AppColors.border),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      _poNo,
                      style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.primary, fontSize: 12),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              // Supplier & Change Address
              Expanded(
                child: ErpLabelLeftField(
                  label: 'Supplier',
                  isRequired: true,
                  field: Row(
                    children: [
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          value: _supplierId,
                          isExpanded: true,
                          items: _suppliers.map((s) {
                            return DropdownMenuItem<String>(
                              value: s['id'],
                              child: Text('${s['name']} (${s['code']})', style: const TextStyle(fontSize: 12)),
                            );
                          }).toList(),
                          onChanged: (v) {
                            setState(() {
                              _supplierId = v;
                              final match = _suppliers.firstWhere((s) => s['id'] == v, orElse: () => {});
                              _supplierName = match['name'] ?? '';
                            });
                          },
                        ),
                      ),
                      const SizedBox(width: 6),
                      OutlinedButton(
                        style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6)),
                        onPressed: () {
                          // Change address dialog
                        },
                        child: const Text('Edit Address', style: TextStyle(fontSize: 11)),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 16),

              // Delivery Unit
              Expanded(
                child: ErpLabelLeftField(
                  label: 'Delivery Unit',
                  isRequired: true,
                  field: DropdownButtonFormField<String>(
                    value: 'b0000000-0000-0000-0000-000000000001',
                    isExpanded: true,
                    items: const [
                      DropdownMenuItem(value: 'b0000000-0000-0000-0000-000000000001', child: Text('UNIT-01 (Main Shiroli Works)')),
                    ],
                    onChanged: (v) => setState(() => _deliveryUnitId = v),
                  ),
                ),
              ),
              const SizedBox(width: 16),

              // Ref Doc No
              Expanded(
                child: ErpLabelLeftField(
                  label: 'Ref Doc No',
                  field: TextFormField(
                    controller: _refDocNoController,
                    decoration: const InputDecoration(hintText: 'e.g. Quotation ref / Vendor letter'),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildItemDetailTab() {
    return Column(
      children: [
        // Action Bar for items
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          color: AppColors.surfaceMuted,
          child: Row(
            children: [
              OutlinedButton.icon(
                icon: const Icon(Icons.input, size: 14),
                label: const Text('Load From Purchase Indent'),
                onPressed: _loadFromPurchaseIndent,
              ),
              const SizedBox(width: 8),
              OutlinedButton.icon(
                icon: const Icon(Icons.request_quote, size: 14),
                label: const Text('Load From Quotation'),
                onPressed: () {},
              ),
              const SizedBox(width: 8),
              OutlinedButton.icon(
                icon: const Icon(Icons.add, size: 14),
                label: const Text('Add Blank Row'),
                onPressed: () {
                  setState(() {
                    _itemDetails.add({
                      'item_id': 'item-${_itemDetails.length + 1}',
                      'item_code': '',
                      'item_name': '',
                      'uom': 'KG',
                      'rate': 0.0,
                      'discount_pct': 0.0,
                      'delivery_date': DateTime.now().add(const Duration(days: 7)).toIso8601String().split('T').first,
                      'tolerance': '+/- 5%',
                      'tc_required': true,
                      'hsn': '',
                      'qty': 1.0,
                      'amount': 0.0,
                    });
                  });
                },
              ),
              const Spacer(),
              Text('Items: ${_itemDetails.length}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 11)),
            ],
          ),
        ),

        // Dense Grid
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
                  DataColumn(label: Text('UOM', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11))),
                  DataColumn(label: Text('Rate (₹)', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11))),
                  DataColumn(label: Text('Rate History', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11))),
                  DataColumn(label: Text('Disc %', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11))),
                  DataColumn(label: Text('Del. Date', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11))),
                  DataColumn(label: Text('Tolerance', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11))),
                  DataColumn(label: Text('TC Req', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11))),
                  DataColumn(label: Text('HSN', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11))),
                  DataColumn(label: Text('Req. Qty', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11))),
                  DataColumn(label: Text('Amount (₹)', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11))),
                  DataColumn(label: Text('Del', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11))),
                ],
                rows: _itemDetails.asMap().entries.map((entry) {
                  final idx = entry.key;
                  final item = entry.value;

                  return DataRow(cells: [
                    DataCell(Text('${idx + 1}', style: const TextStyle(fontSize: 11))),
                    DataCell(
                      SizedBox(
                        width: 180,
                        child: Text(
                          '${item['item_code']}\n${item['item_name']}',
                          style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
                        ),
                      ),
                    ),
                    DataCell(Text(item['uom'] ?? 'KG', style: const TextStyle(fontSize: 11))),
                    DataCell(
                      SizedBox(
                        width: 75,
                        child: TextFormField(
                          initialValue: item['rate']?.toString(),
                          keyboardType: TextInputType.number,
                          style: const TextStyle(fontSize: 11),
                          onChanged: (v) {
                            item['rate'] = double.tryParse(v) ?? 0;
                            _recalculateTotals();
                          },
                        ),
                      ),
                    ),
                    DataCell(
                      IconButton(
                        icon: const Icon(Icons.history, size: 16, color: Colors.blue),
                        tooltip: 'View Rate History',
                        onPressed: () => _showRateHistory(item['item_id'], item['item_name']),
                      ),
                    ),
                    DataCell(
                      SizedBox(
                        width: 55,
                        child: TextFormField(
                          initialValue: item['discount_pct']?.toString(),
                          keyboardType: TextInputType.number,
                          style: const TextStyle(fontSize: 11),
                          onChanged: (v) {
                            item['discount_pct'] = double.tryParse(v) ?? 0;
                            _recalculateTotals();
                          },
                        ),
                      ),
                    ),
                    DataCell(Text(item['delivery_date'] ?? '-', style: const TextStyle(fontSize: 11))),
                    DataCell(Text(item['tolerance'] ?? '+/- 5%', style: const TextStyle(fontSize: 11))),
                    DataCell(Icon(item['tc_required'] == true ? Icons.check : Icons.close, size: 14, color: item['tc_required'] == true ? Colors.green : Colors.grey)),
                    DataCell(Text(item['hsn'] ?? '7204', style: const TextStyle(fontSize: 11))),
                    DataCell(
                      SizedBox(
                        width: 75,
                        child: TextFormField(
                          initialValue: item['qty']?.toString(),
                          keyboardType: TextInputType.number,
                          style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
                          onChanged: (v) {
                            item['qty'] = double.tryParse(v) ?? 0;
                            _recalculateTotals();
                          },
                        ),
                      ),
                    ),
                    DataCell(
                      Text(
                        (item['amount'] as num?)?.toStringAsFixed(2) ?? '0.00',
                        style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
                      ),
                    ),
                    DataCell(
                      IconButton(
                        icon: const Icon(Icons.delete_outline, size: 16, color: Colors.red),
                        onPressed: () {
                          setState(() {
                            _itemDetails.removeAt(idx);
                            _recalculateTotals();
                          });
                        },
                      ),
                    ),
                  ]);
                }).toList(),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildServiceItemsTab() {
    return Padding(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              OutlinedButton.icon(
                icon: const Icon(Icons.add, size: 14),
                label: const Text('Add Service Line'),
                onPressed: () {
                  setState(() {
                    _serviceItems.add({
                      'service_name': 'Pattern Freight & Handling',
                      'sac': '9965',
                      'qty': 1,
                      'rate': 2500.0,
                      'amount': 2500.0,
                    });
                    _recalculateTotals();
                  });
                },
              ),
            ],
          ),
          const SizedBox(height: 8),
          Expanded(
            child: _serviceItems.isEmpty
                ? const Center(child: Text('No service items added to this PO.', style: TextStyle(fontSize: 12, color: AppColors.textMuted)))
                : ListView.builder(
                    itemCount: _serviceItems.length,
                    itemBuilder: (ctx, i) {
                      final svc = _serviceItems[i];
                      return Card(
                        margin: const EdgeInsets.only(bottom: 6),
                        child: ListTile(
                          dense: true,
                          title: Text(svc['service_name'], style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                          subtitle: Text('SAC: ${svc['sac']} • Qty: ${svc['qty']} @ ₹ ${svc['rate']}'),
                          trailing: Text('₹ ${svc['amount']}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildCastingPurchaseTab() {
    return const Center(child: Text('Casting Purchase specifications & drawing parameters grid.', style: TextStyle(fontSize: 12, color: AppColors.textMuted)));
  }

  Widget _buildJobOrderTab() {
    return const Center(child: Text('Job Order Subcontracting & return schedule tracking.', style: TextStyle(fontSize: 12, color: AppColors.textMuted)));
  }

  Widget _buildPatternOrderTab() {
    return const Center(child: Text('Pattern Tooling & Box Cavity specifications.', style: TextStyle(fontSize: 12, color: AppColors.textMuted)));
  }

  Widget _buildOtherDetailTab() {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          ErpLabelLeftField(label: 'Payment Terms', field: TextFormField(controller: _paymentTermsController)),
          ErpLabelLeftField(label: 'Delivery Terms', field: TextFormField(controller: _deliveryTermsController)),
          ErpLabelLeftField(label: 'Special Remarks', field: TextFormField(controller: _remarksController, maxLines: 3)),
        ],
      ),
    );
  }

  Widget _buildTaxCalculationTab() {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Table(
        border: TableBorder.all(color: AppColors.border),
        children: [
          TableRow(
            decoration: const BoxDecoration(color: AppColors.surfaceMuted),
            children: const [
              Padding(padding: EdgeInsets.all(8), child: Text('Tax Head', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12))),
              Padding(padding: EdgeInsets.all(8), child: Text('Rate %', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12))),
              Padding(padding: EdgeInsets.all(8), child: Text('Amount (₹)', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12))),
            ],
          ),
          TableRow(children: [
            const Padding(padding: EdgeInsets.all(8), child: Text('CGST', style: TextStyle(fontSize: 12))),
            const Padding(padding: EdgeInsets.all(8), child: Text('9.00%', style: TextStyle(fontSize: 12))),
            Padding(padding: const EdgeInsets.all(8), child: Text(_cgst.toStringAsFixed(2), style: const TextStyle(fontSize: 12))),
          ]),
          TableRow(children: [
            const Padding(padding: EdgeInsets.all(8), child: Text('SGST', style: TextStyle(fontSize: 12))),
            const Padding(padding: EdgeInsets.all(8), child: Text('9.00%', style: TextStyle(fontSize: 12))),
            Padding(padding: const EdgeInsets.all(8), child: Text(_sgst.toStringAsFixed(2), style: const TextStyle(fontSize: 12))),
          ]),
        ],
      ),
    );
  }

  Widget _buildRefDocTab() {
    return const Center(child: Text('Attach Supplier Quotation, Engineering Drawing or Technical Specification.', style: TextStyle(fontSize: 12, color: AppColors.textMuted)));
  }

  Widget _buildTotalsFooterBar() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Text('Total Qty: ${_totalQty.toStringAsFixed(2)} KG', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
              const SizedBox(width: 24),
              Text('Subtotal: ₹ ${_subtotal.toStringAsFixed(2)}', style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
              const SizedBox(width: 16),
              Text('Taxes (CGST+SGST): ₹ ${(_cgst + _sgst).toStringAsFixed(2)}', style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
            ],
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
            decoration: BoxDecoration(
              color: AppColors.primary.withOpacity(0.08),
              borderRadius: BorderRadius.circular(4),
              border: Border.all(color: AppColors.primary.withOpacity(0.2)),
            ),
            child: Text(
              'Total Amount: ₹ ${_totalAmount.toStringAsFixed(2)}',
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: AppColors.primary),
            ),
          ),
        ],
      ),
    );
  }
}
