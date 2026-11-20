import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/constants/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../models/document_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/document_provider.dart';
import '../../providers/tab_workspace_provider.dart';

class BaseDocumentForm extends ConsumerStatefulWidget {
  final String docType;
  final String title;
  final String? documentId;

  const BaseDocumentForm({
    super.key,
    required this.docType,
    required this.title,
    this.documentId,
  });

  @override
  ConsumerState<BaseDocumentForm> createState() => _BaseDocumentFormState();
}

class _BaseDocumentFormState extends ConsumerState<BaseDocumentForm>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final _formKey = GlobalKey<FormState>();

  // Header State
  String _docNo = 'Generating...';
  DateTime _docDate = DateTime.now();
  String _status = 'DRAFT';
  String? _supplierOrCustomerId;
  String? _deliveryUnitId;
  String? _poType = 'Purchase Order-N';
  final _remarksController = TextEditingController();
  final _partyAddressController = TextEditingController();

  // Line Items State
  final List<DocumentItemModel> _items = [];

  // Summary Totals
  double _totalQty = 0;
  double _subtotal = 0;
  double _cgst = 0;
  double _sgst = 0;
  double _igst = 0;
  double _roundOff = 0;
  double _grandTotal = 0;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 5, vsync: this);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (widget.documentId != null) {
        _loadExistingDocument(widget.documentId!);
      } else {
        _initNewDocument();
      }
    });
  }

  void _initNewDocument() {
    ref.read(documentProviderFamily(widget.docType).notifier).fetchPreviewDocNo();
    final auth = ref.read(authProvider);
    _deliveryUnitId = auth.selectedUnit?.id;

    // Add initial empty line item
    _items.add(
      DocumentItemModel(
        itemId: 'ITEM-001',
        itemCode: 'RM-SCRAP-01',
        itemName: 'Steel Scrap Grade A',
        uom: 'KG',
        qty: 1000,
        rate: 42.50,
        amount: 42500,
        cgstRate: 9,
        sgstRate: 9,
        cgstAmount: 3825,
        sgstAmount: 3825,
      ),
    );
    _recalculateTotals();
  }

  Future<void> _loadExistingDocument(String id) async {
    await ref.read(documentProviderFamily(widget.docType).notifier).loadDocument(id);
    final state = ref.read(documentProviderFamily(widget.docType));

    if (state.header != null) {
      setState(() {
        _docNo = state.header!.docNo;
        _status = state.header!.status;
        _remarksController.text = state.header!.remarks ?? '';
        _items.clear();
        _items.addAll(state.items);
        _recalculateTotals();
      });
    }
  }

  void _recalculateTotals() {
    double totalQ = 0;
    double sub = 0;
    double cg = 0;
    double sg = 0;
    double ig = 0;

    for (final item in _items) {
      final lineBase = item.qty * item.rate * (1 - (item.discountPct / 100));
      item.amount = double.parse(lineBase.toStringAsFixed(2));

      item.cgstAmount = double.parse(((item.amount * item.cgstRate) / 100).toStringAsFixed(2));
      item.sgstAmount = double.parse(((item.amount * item.sgstRate) / 100).toStringAsFixed(2));
      item.igstAmount = double.parse(((item.amount * item.igstRate) / 100).toStringAsFixed(2));

      totalQ += item.qty;
      sub += item.amount;
      cg += item.cgstAmount;
      sg += item.sgstAmount;
      ig += item.igstAmount;
    }

    final rawTotal = sub + cg + sg + ig;
    final rounded = rawTotal.roundToDouble();
    final round = double.parse((rounded - rawTotal).toStringAsFixed(2));

    setState(() {
      _totalQty = totalQ;
      _subtotal = sub;
      _cgst = cg;
      _sgst = sg;
      _igst = ig;
      _roundOff = round;
      _grandTotal = rounded;
    });
  }

  void _addNewRow() {
    setState(() {
      _items.add(
        DocumentItemModel(
          itemId: 'ITEM-${_items.length + 1}',
          itemCode: '',
          itemName: '',
          uom: 'KG',
          qty: 1,
          rate: 0,
          amount: 0,
        ),
      );
    });
  }

  void _removeRow(int index) {
    setState(() {
      _items.removeAt(index);
      _recalculateTotals();
    });
  }

  Future<void> _handleSave() async {
    if (!_formKey.currentState!.validate()) return;

    final headerPayload = {
      'status': _status,
      'remarks': _remarksController.text,
      'total_qty': _totalQty,
      'subtotal_amount': _subtotal,
      'tax_amount': _cgst + _sgst + _igst,
      'total_amount': _grandTotal,
      'delivery_unit_id': _deliveryUnitId,
    };

    final savedId = await ref.read(documentProviderFamily(widget.docType).notifier).saveDocument(
          header: headerPayload,
          items: _items,
          id: widget.documentId,
        );

    if (savedId != null && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${widget.title} saved successfully!'),
          backgroundColor: Colors.green,
        ),
      );
    }
  }

  Future<void> _handleApprove() async {
    if (widget.documentId == null) {
      await _handleSave();
    }
    if (widget.documentId != null) {
      final success = await ref
          .read(documentProviderFamily(widget.docType).notifier)
          .changeStatus(widget.documentId!, 'APPROVE', comments: 'Approved by authorized user');
      if (success && mounted) {
        setState(() => _status = 'APPROVED');
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Document approved! Stock & ledgers updated.'), backgroundColor: Colors.green),
        );
      }
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    _remarksController.dispose();
    _partyAddressController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(documentProviderFamily(widget.docType));
    final previewDocNo = state.previewDocNo ?? _docNo;

    return Focus(
      autofocus: true,
      onKeyEvent: (node, event) {
        if (event is KeyDownEvent) {
          if (event.logicalKey == LogicalKeyboardKey.f2) {
            _handleSave();
            return KeyEventResult.handled;
          } else if (event.logicalKey == LogicalKeyboardKey.escape) {
            ref.read(tabWorkspaceProvider.notifier).closeTab(widget.docType);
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

              // Document Header Group Box
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                child: _buildHeaderBox(previewDocNo),
              ),

              // Document Tabs Header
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
                  labelStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                  tabs: const [
                    Tab(icon: Icon(Icons.list_alt, size: 16), text: 'Item Details'),
                    Tab(icon: Icon(Icons.settings, size: 16), text: 'Other Details'),
                    Tab(icon: Icon(Icons.calculate, size: 16), text: 'Tax Calculation'),
                    Tab(icon: Icon(Icons.attach_file, size: 16), text: 'Ref. Docs (Attachments)'),
                    Tab(icon: Icon(Icons.history, size: 16), text: 'Approvals & Audit'),
                  ],
                ),
              ),

              // Tab Views Body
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
                      _buildItemGridTab(),
                      _buildOtherDetailsTab(),
                      _buildTaxCalculationTab(),
                      _buildRefDocsTab(state),
                      _buildApprovalsTab(state),
                    ],
                  ),
                ),
              ),

              // Summary Totals Bottom Bar
              _buildTotalsBottomBar(),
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
          Icon(Icons.description, color: AppColors.primary, size: 20),
          const SizedBox(width: 8),
          Text(
            widget.title,
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: AppColors.primary),
          ),
          const SizedBox(width: 12),
          _buildStatusBadge(_status),
          const Spacer(),

          // Actions
          OutlinedButton.icon(
            icon: const Icon(Icons.print, size: 15),
            label: const Text('Print PDF'),
            onPressed: () {},
          ),
          const SizedBox(width: 8),
          OutlinedButton.icon(
            icon: const Icon(Icons.check_circle_outline, size: 15, color: Colors.green),
            label: const Text('Approve'),
            onPressed: _status == 'DRAFT' ? _handleApprove : null,
          ),
          const SizedBox(width: 8),
          ElevatedButton.icon(
            icon: const Icon(Icons.save, size: 15),
            label: const Text('Save (F2)'),
            onPressed: _handleSave,
          ),
        ],
      ),
    );
  }

  Widget _buildHeaderBox(String displayDocNo) {
    return ErpGroupBox(
      title: 'Document Header Information',
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Doc No & PO Type
          Expanded(
            child: Column(
              children: [
                ErpLabelLeftField(
                  label: 'Document No',
                  field: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceMuted,
                      border: Border.all(color: AppColors.border),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      widget.documentId != null ? _docNo : displayDocNo,
                      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.primary),
                    ),
                  ),
                ),
                ErpLabelLeftField(
                  label: 'Order Type',
                  field: DropdownButtonFormField<String>(
                    value: _poType,
                    isExpanded: true,
                    items: const [
                      DropdownMenuItem(value: 'Purchase Order-N', child: Text('Purchase Order-N')),
                      DropdownMenuItem(value: 'Service', child: Text('Service Order')),
                      DropdownMenuItem(value: 'Casting Purchase', child: Text('Casting Purchase')),
                      DropdownMenuItem(value: 'Job Order', child: Text('Job Order')),
                      DropdownMenuItem(value: 'Pattern Order', child: Text('Pattern Order')),
                    ],
                    onChanged: (v) => setState(() => _poType = v),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 16),

          // Date & Delivery Unit
          Expanded(
            child: Column(
              children: [
                ErpLabelLeftField(
                  label: 'Document Date',
                  isRequired: true,
                  field: InkWell(
                    onTap: () async {
                      final picked = await showDatePicker(
                        context: context,
                        initialDate: _docDate,
                        firstDate: DateTime(2020),
                        lastDate: DateTime(2030),
                      );
                      if (picked != null) setState(() => _docDate = picked);
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        border: Border.all(color: AppColors.border),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.calendar_today, size: 15, color: AppColors.steel),
                          const SizedBox(width: 8),
                          Text('${_docDate.year}-${_docDate.month.toString().padLeft(2, '0')}-${_docDate.day.toString().padLeft(2, '0')}'),
                        ],
                      ),
                    ),
                  ),
                ),
                ErpLabelLeftField(
                  label: 'Delivery Unit',
                  isRequired: true,
                  field: DropdownButtonFormField<String>(
                    value: _deliveryUnitId,
                    isExpanded: true,
                    items: const [
                      DropdownMenuItem(value: 'b0000000-0000-0000-0000-000000000001', child: Text('UNIT-01 (Main Foundry & Pouring)')),
                    ],
                    onChanged: (v) => setState(() => _deliveryUnitId = v),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildItemGridTab() {
    return Column(
      children: [
        // Action toolbar for line items
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          color: AppColors.surfaceMuted,
          child: Row(
            children: [
              OutlinedButton.icon(
                icon: const Icon(Icons.add, size: 14),
                label: const Text('Add Item Row'),
                onPressed: _addNewRow,
              ),
              const SizedBox(width: 8),
              OutlinedButton.icon(
                icon: const Icon(Icons.input, size: 14),
                label: const Text('Load From Indent'),
                onPressed: () {},
              ),
              const SizedBox(width: 8),
              OutlinedButton.icon(
                icon: const Icon(Icons.request_quote, size: 14),
                label: const Text('Load From Quotation'),
                onPressed: () {},
              ),
              const Spacer(),
              Text(
                'Total Rows: ${_items.length}',
                style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.textSecondary),
              ),
            ],
          ),
        ),

        // Table Grid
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
                  DataColumn(label: Text('Item Code', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11))),
                  DataColumn(label: Text('Description', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11))),
                  DataColumn(label: Text('UOM', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11))),
                  DataColumn(label: Text('Qty', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11))),
                  DataColumn(label: Text('Rate (₹)', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11))),
                  DataColumn(label: Text('Disc %', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11))),
                  DataColumn(label: Text('Amount (₹)', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11))),
                  DataColumn(label: Text('Del. Date', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11))),
                  DataColumn(label: Text('Actions', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11))),
                ],
                rows: _items.asMap().entries.map((entry) {
                  final idx = entry.key;
                  final item = entry.value;

                  return DataRow(
                    cells: [
                      DataCell(Text('${idx + 1}', style: const TextStyle(fontSize: 11))),
                      DataCell(
                        SizedBox(
                          width: 110,
                          child: TextFormField(
                            initialValue: item.itemCode,
                            style: const TextStyle(fontSize: 11),
                            onChanged: (v) => item.itemCode = v,
                          ),
                        ),
                      ),
                      DataCell(
                        SizedBox(
                          width: 180,
                          child: TextFormField(
                            initialValue: item.itemName,
                            style: const TextStyle(fontSize: 11),
                            onChanged: (v) => item.itemName = v,
                          ),
                        ),
                      ),
                      DataCell(
                        SizedBox(
                          width: 65,
                          child: TextFormField(
                            initialValue: item.uom,
                            style: const TextStyle(fontSize: 11),
                            onChanged: (v) => item.uom = v,
                          ),
                        ),
                      ),
                      DataCell(
                        SizedBox(
                          width: 80,
                          child: TextFormField(
                            initialValue: item.qty.toString(),
                            keyboardType: TextInputType.number,
                            style: const TextStyle(fontSize: 11),
                            onChanged: (v) {
                              item.qty = double.tryParse(v) ?? 0;
                              _recalculateTotals();
                            },
                          ),
                        ),
                      ),
                      DataCell(
                        SizedBox(
                          width: 80,
                          child: TextFormField(
                            initialValue: item.rate.toString(),
                            keyboardType: TextInputType.number,
                            style: const TextStyle(fontSize: 11),
                            onChanged: (v) {
                              item.rate = double.tryParse(v) ?? 0;
                              _recalculateTotals();
                            },
                          ),
                        ),
                      ),
                      DataCell(
                        SizedBox(
                          width: 60,
                          child: TextFormField(
                            initialValue: item.discountPct.toString(),
                            keyboardType: TextInputType.number,
                            style: const TextStyle(fontSize: 11),
                            onChanged: (v) {
                              item.discountPct = double.tryParse(v) ?? 0;
                              _recalculateTotals();
                            },
                          ),
                        ),
                      ),
                      DataCell(
                        Text(
                          item.amount.toStringAsFixed(2),
                          style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
                        ),
                      ),
                      DataCell(
                        Text(item.deliveryDate ?? '-', style: const TextStyle(fontSize: 11)),
                      ),
                      DataCell(
                        IconButton(
                          icon: const Icon(Icons.delete_outline, size: 16, color: Colors.red),
                          onPressed: () => _removeRow(idx),
                        ),
                      ),
                    ],
                  );
                }).toList(),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildOtherDetailsTab() {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ErpLabelLeftField(
            label: 'Remarks / Terms',
            field: TextFormField(
              controller: _remarksController,
              maxLines: 4,
              decoration: const InputDecoration(hintText: 'Enter payment, delivery terms, or notes...'),
            ),
          ),
          const SizedBox(height: 12),
          ErpLabelLeftField(
            label: 'Supplier / Party Address',
            field: TextFormField(
              controller: _partyAddressController,
              maxLines: 2,
              decoration: const InputDecoration(hintText: 'Billing & shipping address details...'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTaxCalculationTab() {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text('GST Breakdown (Calculated by Tax Engine)', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
          const SizedBox(height: 12),
          Table(
            border: TableBorder.all(color: AppColors.border),
            children: [
              TableRow(
                decoration: const BoxDecoration(color: AppColors.surfaceMuted),
                children: const [
                  Padding(padding: EdgeInsets.all(8), child: Text('Tax Head', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12))),
                  Padding(padding: EdgeInsets.all(8), child: Text('Rate %', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12))),
                  Padding(padding: EdgeInsets.all(8), child: Text('Tax Amount (₹)', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12))),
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
              TableRow(children: [
                const Padding(padding: EdgeInsets.all(8), child: Text('IGST', style: TextStyle(fontSize: 12))),
                const Padding(padding: EdgeInsets.all(8), child: Text('18.00% (Interstate)', style: TextStyle(fontSize: 12))),
                Padding(padding: const EdgeInsets.all(8), child: Text(_igst.toStringAsFixed(2), style: const TextStyle(fontSize: 12))),
              ]),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildRefDocsTab(DocumentState state) {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(10),
          color: AppColors.surfaceMuted,
          child: Row(
            children: [
              ElevatedButton.icon(
                icon: const Icon(Icons.upload_file, size: 15),
                label: const Text('Attach Reference Document'),
                onPressed: () {},
              ),
              const Spacer(),
              Text('Attached Files: ${state.attachments.length}', style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
            ],
          ),
        ),
        Expanded(
          child: state.attachments.isEmpty
              ? const Center(child: Text('No attachments uploaded yet for Ref. Doc tab.', style: TextStyle(fontSize: 12, color: AppColors.textMuted)))
              : ListView.separated(
                  itemCount: state.attachments.length,
                  separatorBuilder: (_, __) => const Divider(height: 1),
                  itemBuilder: (context, index) {
                    final att = state.attachments[index];
                    return ListTile(
                      dense: true,
                      leading: const Icon(Icons.picture_as_pdf, color: Colors.red),
                      title: Text(att.fileName, style: const TextStyle(fontSize: 12)),
                      subtitle: Text('${(att.fileSize / 1024).toStringAsFixed(1)} KB • ${att.uploadedAt ?? ''}'),
                      trailing: IconButton(icon: const Icon(Icons.download, size: 16), onPressed: () {}),
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget _buildApprovalsTab(DocumentState state) {
    return state.approvals.isEmpty
        ? const Center(child: Text('No approval history logged yet.', style: TextStyle(fontSize: 12, color: AppColors.textMuted)))
        : ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: state.approvals.length,
            itemBuilder: (context, index) {
              final app = state.approvals[index];
              return Card(
                margin: const EdgeInsets.only(bottom: 8),
                child: Padding(
                  padding: const EdgeInsets.all(10),
                  child: Row(
                    children: [
                      Icon(
                        app.action == 'APPROVE' ? Icons.check_circle : Icons.info_outline,
                        color: app.action == 'APPROVE' ? Colors.green : AppColors.primary,
                        size: 20,
                      ),
                      const SizedBox(width: 10),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${app.action} by ${app.userName ?? 'System'}',
                            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                          ),
                          if (app.comments != null && app.comments!.isNotEmpty)
                            Text(app.comments!, style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
                        ],
                      ),
                      const Spacer(),
                      Text(app.createdAt ?? '', style: const TextStyle(fontSize: 11, color: AppColors.textMuted)),
                    ],
                  ),
                ),
              );
            },
          );
  }

  Widget _buildTotalsBottomBar() {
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
              Text('Total Qty: ${_totalQty.toStringAsFixed(2)}', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
              const SizedBox(width: 24),
              Text('Subtotal: ₹${_subtotal.toStringAsFixed(2)}', style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
              const SizedBox(width: 16),
              Text('Total Tax: ₹${(_cgst + _sgst + _igst).toStringAsFixed(2)}', style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
              const SizedBox(width: 16),
              Text('Round-off: ₹${_roundOff.toStringAsFixed(2)}', style: const TextStyle(fontSize: 12, color: AppColors.textMuted)),
            ],
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            decoration: BoxDecoration(
              color: AppColors.primary.withOpacity(0.08),
              borderRadius: BorderRadius.circular(4),
              border: Border.all(color: AppColors.primary.withOpacity(0.2)),
            ),
            child: Text(
              'Grand Total: ₹${_grandTotal.toStringAsFixed(2)}',
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: AppColors.primary),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatusBadge(String status) {
    Color bg = AppColors.draft.withOpacity(0.15);
    Color fg = AppColors.draft;

    if (status == 'APPROVED') {
      bg = AppColors.approved.withOpacity(0.15);
      fg = AppColors.approved;
    } else if (status == 'PARTIAL') {
      bg = AppColors.partial.withOpacity(0.15);
      fg = AppColors.partial;
    } else if (status == 'CANCELLED') {
      bg = AppColors.cancelled.withOpacity(0.15);
      fg = AppColors.cancelled;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        status,
        style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: fg),
      ),
    );
  }
}
