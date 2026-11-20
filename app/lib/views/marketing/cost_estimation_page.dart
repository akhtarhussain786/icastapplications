import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/constants/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/network/api_client.dart';
import '../../providers/tab_workspace_provider.dart';

class CostEstimationPage extends ConsumerStatefulWidget {
  const CostEstimationPage({super.key});

  @override
  ConsumerState<CostEstimationPage> createState() => _CostEstimationPageState();
}

class _CostEstimationPageState extends ConsumerState<CostEstimationPage> {
  final _grossWeightCtrl = TextEditingController(text: '21.0');
  final _netWeightCtrl = TextEditingController(text: '14.5');
  final _metalRateCtrl = TextEditingController(text: '48.0');
  final _meltingCostCtrl = TextEditingController(text: '12.5');
  final _moldingCostCtrl = TextEditingController(text: '85.0');
  final _coreCostCtrl = TextEditingController(text: '45.0');
  final _fettlingCostCtrl = TextEditingController(text: '6.0');
  final _machiningCostCtrl = TextEditingController(text: '120.0');
  final _overheadPctCtrl = TextEditingController(text: '10.0');
  final _profitPctCtrl = TextEditingController(text: '15.0');

  Map<String, dynamic>? _calculation;
  bool _isCalculating = false;

  @override
  void initState() {
    super.initState();
    _recalculate();
  }

  Future<void> _recalculate() async {
    final api = ApiClient();
    try {
      final res = await api.dio.post('/marketing/cost-estimation/calculate', data: {
        'grossWeightKg': double.tryParse(_grossWeightCtrl.text) ?? 21.0,
        'netWeightKg': double.tryParse(_netWeightCtrl.text) ?? 14.5,
        'metalRatePerKg': double.tryParse(_metalRateCtrl.text) ?? 48.0,
        'meltingCostPerKg': double.tryParse(_meltingCostCtrl.text) ?? 12.5,
        'moldingCostPerMold': double.tryParse(_moldingCostCtrl.text) ?? 85.0,
        'coreCostPerPiece': double.tryParse(_coreCostCtrl.text) ?? 45.0,
        'fettlingCostPerKg': double.tryParse(_fettlingCostCtrl.text) ?? 6.0,
        'machiningCostPerPiece': double.tryParse(_machiningCostCtrl.text) ?? 120.0,
        'overheadPct': double.tryParse(_overheadPctCtrl.text) ?? 10.0,
        'profitPct': double.tryParse(_profitPctCtrl.text) ?? 15.0,
      });

      if (res.statusCode == 200 && mounted) {
        setState(() => _calculation = res.data['data']);
      }
    } catch (_) {}
  }

  Future<void> _handleSaveEstimation() async {
    final api = ApiClient();
    try {
      final res = await api.dio.post('/marketing/cost-estimation', data: {
        'grossWeightKg': double.tryParse(_grossWeightCtrl.text) ?? 21.0,
        'netWeightKg': double.tryParse(_netWeightCtrl.text) ?? 14.5,
        'metalRatePerKg': double.tryParse(_metalRateCtrl.text) ?? 48.0,
        'meltingCostPerKg': double.tryParse(_meltingCostCtrl.text) ?? 12.5,
        'moldingCostPerMold': double.tryParse(_moldingCostCtrl.text) ?? 85.0,
        'coreCostPerPiece': double.tryParse(_coreCostCtrl.text) ?? 45.0,
        'fettlingCostPerKg': double.tryParse(_fettlingCostCtrl.text) ?? 6.0,
        'machiningCostPerPiece': double.tryParse(_machiningCostCtrl.text) ?? 120.0,
        'overheadPct': double.tryParse(_overheadPctCtrl.text) ?? 10.0,
        'profitPct': double.tryParse(_profitPctCtrl.text) ?? 15.0,
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Cost Estimation ${res.data['data']['estimation']['estimation_no']} saved!'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (_) {}
  }

  @override
  void dispose() {
    _grossWeightCtrl.dispose();
    _netWeightCtrl.dispose();
    _metalRateCtrl.dispose();
    _meltingCostCtrl.dispose();
    _moldingCostCtrl.dispose();
    _coreCostCtrl.dispose();
    _fettlingCostCtrl.dispose();
    _machiningCostCtrl.dispose();
    _overheadPctCtrl.dispose();
    _profitPctCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final b = _calculation?['breakdown'] ?? {};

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
                  const Icon(Icons.calculate, color: AppColors.primary, size: 22),
                  const SizedBox(width: 8),
                  const Text(
                    'Casting Cost Estimation & Pricing Engine',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.primary),
                  ),
                  const Spacer(),
                  OutlinedButton(
                    onPressed: () => ref.read(tabWorkspaceProvider.notifier).closeTab('MKT_COSTING'),
                    child: const Text('Close (Esc)'),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton.icon(
                    icon: const Icon(Icons.save, size: 16),
                    label: const Text('Save Approved Costing'),
                    onPressed: _handleSaveEstimation,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),

            Expanded(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Left Form: Parameter Inputs
                  Expanded(
                    flex: 5,
                    child: SingleChildScrollView(
                      child: Column(
                        children: [
                          ErpGroupBox(
                            title: '1. Casting Weights & Metal Parameters',
                            child: Column(
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: ErpLabelLeftField(
                                        label: 'Gross Weight (KG)',
                                        isRequired: true,
                                        field: TextFormField(
                                          controller: _grossWeightCtrl,
                                          onChanged: (_) => _recalculate(),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: ErpLabelLeftField(
                                        label: 'Net Weight (KG)',
                                        isRequired: true,
                                        field: TextFormField(
                                          controller: _netWeightCtrl,
                                          onChanged: (_) => _recalculate(),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                Row(
                                  children: [
                                    Expanded(
                                      child: ErpLabelLeftField(
                                        label: 'Raw Metal Rate (₹/KG)',
                                        isRequired: true,
                                        field: TextFormField(
                                          controller: _metalRateCtrl,
                                          onChanged: (_) => _recalculate(),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: ErpLabelLeftField(
                                        label: 'Melting Energy (₹/KG)',
                                        field: TextFormField(
                                          controller: _meltingCostCtrl,
                                          onChanged: (_) => _recalculate(),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 8),

                          ErpGroupBox(
                            title: '2. Foundry Process & Finishing Costs',
                            child: Column(
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: ErpLabelLeftField(
                                        label: 'Molding Cost (₹/Mold)',
                                        field: TextFormField(
                                          controller: _moldingCostCtrl,
                                          onChanged: (_) => _recalculate(),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: ErpLabelLeftField(
                                        label: 'Core Making (₹/Pc)',
                                        field: TextFormField(
                                          controller: _coreCostCtrl,
                                          onChanged: (_) => _recalculate(),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                Row(
                                  children: [
                                    Expanded(
                                      child: ErpLabelLeftField(
                                        label: 'Fettling & Shotblast (₹/KG)',
                                        field: TextFormField(
                                          controller: _fettlingCostCtrl,
                                          onChanged: (_) => _recalculate(),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: ErpLabelLeftField(
                                        label: 'Machining (₹/Pc)',
                                        field: TextFormField(
                                          controller: _machiningCostCtrl,
                                          onChanged: (_) => _recalculate(),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 8),

                          ErpGroupBox(
                            title: '3. Overheads & Profit Margins',
                            child: Row(
                              children: [
                                Expanded(
                                  child: ErpLabelLeftField(
                                    label: 'Plant Overheads %',
                                    field: TextFormField(
                                      controller: _overheadPctCtrl,
                                      onChanged: (_) => _recalculate(),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: ErpLabelLeftField(
                                    label: 'Target Profit Margin %',
                                    field: TextFormField(
                                      controller: _profitPctCtrl,
                                      onChanged: (_) => _recalculate(),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),

                  // Right Panel: Computed Cost Sheet
                  Expanded(
                    flex: 4,
                    child: Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(4),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text('Computed Cost Sheet', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: AppColors.primary)),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                decoration: BoxDecoration(
                                  color: Colors.blue.withOpacity(0.12),
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: Text(
                                  'Yield: ${_calculation?['yieldPct'] ?? 69.05} %',
                                  style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.blue, fontSize: 11),
                                ),
                              ),
                            ],
                          ),
                          const Divider(height: 20),

                          _buildCostRow('Gross Metal Cost', '₹ ${b['rawMetalCost'] ?? '-'}'),
                          _buildCostRow('Scrap Credit (R&R Returns)', '- ₹ ${b['runnerRiserScrapCredit'] ?? '-'}', isDeduction: true),
                          _buildCostRow('Net Molten Metal Cost', '₹ ${b['netMetalCost'] ?? '-'}', isBold: true),
                          const Divider(height: 12),
                          _buildCostRow('Induction Melting Power', '₹ ${b['meltingCost'] ?? '-'}'),
                          _buildCostRow('Sand Molding Process', '₹ ${b['moldingCost'] ?? '-'}'),
                          _buildCostRow('Core Making & Binder', '₹ ${b['coreCost'] ?? '-'}'),
                          _buildCostRow('Fettling, Blasting & Grinding', '₹ ${b['fettlingCost'] ?? '-'}'),
                          _buildCostRow('Proof / CNC Machining', '₹ ${b['machiningCost'] ?? '-'}'),
                          const Divider(height: 16),
                          _buildCostRow('Direct Manufacturing Cost', '₹ ${b['directManufacturingCost'] ?? '-'}', isBold: true),
                          _buildCostRow('Factory Overheads', '+ ₹ ${b['overheadAmount'] ?? '-'}'),
                          _buildCostRow('Commercial Margin', '+ ₹ ${b['profitAmount'] ?? '-'}'),
                          const Spacer(),

                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: AppColors.primary.withOpacity(0.06),
                              borderRadius: BorderRadius.circular(4),
                              border: Border.all(color: AppColors.primary.withOpacity(0.2)),
                            ),
                            child: Column(
                              children: [
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    const Text('Final Quote Rate / Piece:', style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
                                    Text('₹ ${_calculation?['finalQuotedPricePerPiece'] ?? '0.00'}', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.primary)),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    const Text('Equivalent Rate / KG:', style: TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                                    Text('₹ ${_calculation?['finalQuotedPricePerKg'] ?? '0.00'} / KG', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: AppColors.accent)),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCostRow(String title, String val, {bool isBold = false, bool isDeduction = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3.5),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(title, style: TextStyle(fontSize: 12, fontWeight: isBold ? FontWeight.bold : FontWeight.normal)),
          Text(
            val,
            style: TextStyle(
              fontSize: 12,
              fontWeight: isBold ? FontWeight.bold : FontWeight.normal,
              color: isDeduction ? Colors.green : AppColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}
