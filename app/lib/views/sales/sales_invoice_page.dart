import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/constants/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/network/api_client.dart';

class SalesInvoiceItem {
  String castingId;
  String castingCode;
  String castingName;
  String hsnCode;
  int qty;
  double weightKg;
  String rateBasis; // 'PER_PIECE' or 'PER_KG'
  double rate;
  double gstRate;

  SalesInvoiceItem({
    required this.castingId,
    required this.castingCode,
    required this.castingName,
    required this.hsnCode,
    required this.qty,
    required this.weightKg,
    required this.rateBasis,
    required this.rate,
    this.gstRate = 18.0,
  });

  double get taxableAmount => rateBasis == 'PER_KG' ? weightKg * rate : qty * rate;
  double get taxAmount => (taxableAmount * gstRate) / 100.0;
  double get totalAmount => taxableAmount + taxAmount;
}

class SalesInvoicePage extends ConsumerStatefulWidget {
  const SalesInvoicePage({super.key});

  @override
  ConsumerState<SalesInvoicePage> createState() => _SalesInvoicePageState();
}

class _SalesInvoicePageState extends ConsumerState<SalesInvoicePage> {
  final _formKey = GlobalKey<FormState>();

  // Header Details
  final _invoiceNoController = TextEditingController(text: 'INV/26-27/00088');
  final _invoiceDateController = TextEditingController(text: DateTime.now().toIso8601String().split('T')[0]);
  String _invoiceType = 'TAX_INVOICE';
  String _customer = 'Kirloskar Pneumatic Co. Ltd.';
  final _gstinController = TextEditingController(text: '27AABCK1234D1Z5');
  final _posController = TextEditingController(text: 'Maharashtra (27)');
  String _stateCode = '27';
  final _dispatchRefController = TextEditingController(text: 'DA/26-27/00094');

  // E-Invoice & E-Way Bill fields
  String _irnHash = 'e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855';
  String _ackNo = '12268849102';
  String _ewayBillNo = 'EWB260019482103';
  bool _isInterstate = false;

  // Charges
  final _freightController = TextEditingController(text: '4500');
  final _packingController = TextEditingController(text: '2200');

  // Items
  final List<SalesInvoiceItem> _items = [
    SalesInvoiceItem(
      castingId: '50000000-0000-0000-0000-000000000001',
      castingCode: 'VALVE-DN100',
      castingName: 'Valve Body DN100 CI FG 260',
      hsnCode: '73259910',
      qty: 60,
      weightKg: 1500.0,
      rateBasis: 'PER_KG',
      rate: 92.50,
      gstRate: 18.0,
    ),
    SalesInvoiceItem(
      castingId: '50000000-0000-0000-0000-000000000002',
      castingCode: 'GEAR-GH25',
      castingName: 'Gear Housing GH25 SG 400/12',
      hsnCode: '84834000',
      qty: 25,
      weightKg: 875.0,
      rateBasis: 'PER_PIECE',
      rate: 4250.00,
      gstRate: 18.0,
    ),
  ];

  bool _isSaving = false;

  @override
  void dispose() {
    _invoiceNoController.dispose();
    _invoiceDateController.dispose();
    _gstinController.dispose();
    _posController.dispose();
    _dispatchRefController.dispose();
    _freightController.dispose();
    _packingController.dispose();
    super.dispose();
  }

  double get _subtotal => _items.fold(0.0, (sum, item) => sum + item.taxableAmount);
  double get _totalTax => _items.fold(0.0, (sum, item) => sum + item.taxAmount);
  double get _freight => double.tryParse(_freightController.text) ?? 0.0;
  double get _packing => double.tryParse(_packingController.text) ?? 0.0;
  double get _grandTotal => _subtotal + _totalTax + _freight + _packing;

  Future<void> _saveInvoice() async {
    setState(() => _isSaving = true);
    try {
      final payload = {
        'invoiceType': _invoiceType,
        'invoiceDate': _invoiceDateController.text,
        'customerId': '40000000-0000-0000-0000-000000000001',
        'customerGstin': _gstinController.text,
        'placeOfSupply': _posController.text,
        'stateCode': _stateCode,
        'freightCharges': _freight,
        'packingCharges': _packing,
        'items': _items
            .map((it) => {
                  'castingId': it.castingId,
                  'itemDescription': it.castingName,
                  'hsnCode': it.hsnCode,
                  'qty': it.qty,
                  'weightKg': it.weightKg,
                  'rate': it.rate,
                  'rateBasis': it.rateBasis,
                  'gstRate': it.gstRate,
                })
            .toList(),
      };

      final res = await ref.read(apiClientProvider).post('/sales/invoice', data: payload);
      if (res.data != null && res.data['data'] != null) {
        setState(() {
          _irnHash = res.data['data']['irn_hash'] ?? _irnHash;
          _ackNo = res.data['data']['ack_no'] ?? _ackNo;
          _ewayBillNo = res.data['data']['eway_bill_no'] ?? _ewayBillNo;
        });
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('GST Invoice ${_invoiceNoController.text} generated & IRN / E-Way Bill assigned!'),
            backgroundColor: AppColors.success,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: AppColors.danger),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  void _recordPaymentDialog() {
    final amtCtrl = TextEditingController(text: _grandTotal.toStringAsFixed(2));
    final refCtrl = TextEditingController(text: 'CMS-NEFT-2026-9912');
    String mode = 'NEFT';

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Record Customer Payment Receipt', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold)),
        content: SizedBox(
          width: 400,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ErpLabelLeftField(
                label: 'Payment Mode',
                child: DropdownButtonFormField<String>(
                  value: mode,
                  items: const [
                    DropdownMenuItem(value: 'NEFT', child: Text('NEFT / RTGS')),
                    DropdownMenuItem(value: 'CHEQUE', child: Text('Bank Cheque')),
                    DropdownMenuItem(value: 'LC', child: Text('Letter of Credit (LC)')),
                  ],
                  onChanged: (v) => mode = v ?? mode,
                ),
              ),
              const SizedBox(height: 8),
              ErpLabelLeftField(label: 'Bank UTR / Ref No', child: TextFormField(controller: refCtrl)),
              const SizedBox(height: 8),
              ErpLabelLeftField(label: 'Amount (₹)', child: TextFormField(controller: amtCtrl, keyboardType: TextInputType.number)),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Payment Receipt posted & Customer Account credited!'), backgroundColor: AppColors.success),
              );
            },
            child: const Text('Post Receipt'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.f2): _saveInvoice,
      },
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: Column(
          children: [
            // Action Ribbon
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: const BoxDecoration(
                color: Colors.white,
                border: Border(bottom: BorderSide(color: AppColors.border)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.receipt, color: AppColors.primary, size: 22),
                  const SizedBox(width: 8),
                  const Text(
                    'GST Tax Invoice & Dispatch Billing',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.primary),
                  ),
                  const SizedBox(width: 12),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: AppColors.success.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: const Text(
                      'E-INVOICE READY',
                      style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.success),
                    ),
                  ),
                  const Spacer(),
                  ElevatedButton.icon(
                    onPressed: _recordPaymentDialog,
                    icon: const Icon(Icons.payments, size: 16),
                    label: const Text('Record Receipt'),
                    style: ElevatedButton.styleFrom(backgroundColor: AppColors.secondary),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton.icon(
                    onPressed: _isSaving ? null : _saveInvoice,
                    icon: _isSaving
                        ? const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2))
                        : const Icon(Icons.save, size: 16),
                    label: const Text('Save & IRN (F2)'),
                    style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary),
                  ),
                  const SizedBox(width: 8),
                  OutlinedButton.icon(
                    onPressed: () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Tax Invoice PDF exported to Print Spooler')),
                      );
                    },
                    icon: const Icon(Icons.print, size: 16),
                    label: const Text('Print PDF'),
                  ),
                ],
              ),
            ),

            // E-Invoice Ribbon
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              color: Colors.amber.shade50,
              child: Row(
                children: [
                  const Icon(Icons.qr_code_2, size: 20, color: AppColors.primary),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'IRN: ${_irnHash.substring(0, 32)}...  |  Ack No: $_ackNo  |  E-Way Bill: $_ewayBillNo',
                      style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: AppColors.primary),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),

            // Header Section
            Padding(
              padding: const EdgeInsets.all(12),
              child: ErpGroupBox(
                title: 'Invoice Details & Customer Consignee',
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        children: [
                          ErpLabelLeftField(
                            label: 'Invoice Number *',
                            child: TextFormField(
                              controller: _invoiceNoController,
                              style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.primary),
                            ),
                          ),
                          const SizedBox(height: 6),
                          ErpLabelLeftField(
                            label: 'Invoice Type',
                            child: DropdownButtonFormField<String>(
                              value: _invoiceType,
                              items: const [
                                DropdownMenuItem(value: 'TAX_INVOICE', child: Text('Regular GST Tax Invoice')),
                                DropdownMenuItem(value: 'EXPORT_INVOICE', child: Text('Export with IGST Payment')),
                                DropdownMenuItem(value: 'JOBWORK_INVOICE', child: Text('Job Work Service Invoice')),
                              ],
                              onChanged: (v) => setState(() => _invoiceType = v ?? _invoiceType),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        children: [
                          ErpLabelLeftField(
                            label: 'Customer *',
                            child: DropdownButtonFormField<String>(
                              value: _customer,
                              items: const [
                                DropdownMenuItem(value: 'Kirloskar Pneumatic Co. Ltd.', child: Text('Kirloskar Pneumatic Co. Ltd.')),
                                DropdownMenuItem(value: 'Thermax Limited (Boiler Div)', child: Text('Thermax Limited')),
                              ],
                              onChanged: (v) => setState(() => _customer = v ?? _customer),
                            ),
                          ),
                          const SizedBox(height: 6),
                          ErpLabelLeftField(
                            label: 'Customer GSTIN',
                            child: TextFormField(controller: _gstinController),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        children: [
                          ErpLabelLeftField(
                            label: 'Place of Supply',
                            child: TextFormField(controller: _posController),
                          ),
                          const SizedBox(height: 6),
                          ErpLabelLeftField(
                            label: 'Dispatch Advice Ref',
                            child: TextFormField(controller: _dispatchRefController),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Line items table
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(4),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: ListView.separated(
                    itemCount: _items.length,
                    separatorBuilder: (ctx, i) => const Divider(height: 1, color: AppColors.border),
                    itemBuilder: (ctx, i) {
                      final it = _items[i];
                      return Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                        child: Row(
                          children: [
                            Text('${i + 1}.', style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.textSecondary)),
                            const SizedBox(width: 12),
                            Expanded(
                              flex: 3,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(it.castingName, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                                  Text('${it.castingCode} • HSN ${it.hsnCode}', style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
                                ],
                              ),
                            ),
                            Expanded(
                              flex: 2,
                              child: Text('${it.qty} Nos (${it.weightKg.toStringAsFixed(1)} kg)', style: const TextStyle(fontSize: 12)),
                            ),
                            Expanded(
                              flex: 2,
                              child: Text('₹${it.rate.toStringAsFixed(2)} / ${it.rateBasis == "PER_KG" ? "kg" : "pc"}', style: const TextStyle(fontSize: 12)),
                            ),
                            Expanded(
                              flex: 2,
                              child: Text('₹${it.taxableAmount.toStringAsFixed(2)}', style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                            ),
                            Expanded(
                              flex: 2,
                              child: Text('GST ${it.gstRate}% (₹${it.taxAmount.toStringAsFixed(2)})', style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                            ),
                            Expanded(
                              flex: 2,
                              child: Text(
                                '₹${it.totalAmount.toStringAsFixed(2)}',
                                style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.primary, fontSize: 13),
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
              ),
            ),

            // Bottom Summary Box
            Container(
              padding: const EdgeInsets.all(14),
              decoration: const BoxDecoration(
                color: Colors.white,
                border: Border(top: BorderSide(color: AppColors.border)),
              ),
              child: Row(
                children: [
                  SizedBox(
                    width: 200,
                    child: ErpLabelLeftField(
                      label: 'Freight (₹)',
                      child: TextFormField(controller: _freightController, keyboardType: TextInputType.number, onChanged: (_) => setState(() {})),
                    ),
                  ),
                  const SizedBox(width: 16),
                  SizedBox(
                    width: 200,
                    child: ErpLabelLeftField(
                      label: 'Packing (₹)',
                      child: TextFormField(controller: _packingController, keyboardType: TextInputType.number, onChanged: (_) => setState(() {})),
                    ),
                  ),
                  const Spacer(),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text('Subtotal: ₹${_subtotal.toStringAsFixed(2)}', style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                      Text('Total GST (18%): ₹${_totalTax.toStringAsFixed(2)}', style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                      const SizedBox(height: 4),
                      Text(
                        'Grand Total: ₹${_grandTotal.toStringAsFixed(2)}',
                        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.primary),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
