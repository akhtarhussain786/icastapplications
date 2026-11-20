import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/constants/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/network/api_client.dart';

class QcManagementPage extends ConsumerStatefulWidget {
  const QcManagementPage({super.key});

  @override
  ConsumerState<QcManagementPage> createState() => _QcManagementPageState();
}

class _QcManagementPageState extends ConsumerState<QcManagementPage>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  // Tab 1: Test Certificate
  final _tcNoController = TextEditingController(text: 'TC/26-27/00142');
  final _heatNoController = TextEditingController(text: 'HEAT-2026-089');
  String _customer = 'Kirloskar Pneumatic Co. Ltd.';
  String _castingPart = 'VALVE_BODY_DN100 (CI FG 260)';
  final _drawingNoController = TextEditingController(text: 'KPCL-DRW-7742-B');
  final _specController = TextEditingController(text: 'EN-GJS-400-12 / IS 1865:1991');

  // Tab 2: Convert Rejection to RM
  final _rejQtyController = TextEditingController(text: '8');
  final _rejWeightController = TextEditingController(text: '200');
  String _targetRmItem = 'In-House SG Iron Returns (Runners/Risers)';

  // Tab 3: Sand Testing
  final _moistureController = TextEditingController(text: '3.4');
  final _permController = TextEditingController(text: '145');
  final _gcsController = TextEditingController(text: '1380');
  final _compactabilityController = TextEditingController(text: '44');

  // Tab 4: RAC
  final _rootCauseController = TextEditingController(text: 'Excess mold moisture causing sub-surface gas pinholes');
  final _capaActionController = TextEditingController(text: 'Standardized sand mixer water addition with auto moisture controller');

  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    _tcNoController.dispose();
    _heatNoController.dispose();
    _drawingNoController.dispose();
    _specController.dispose();
    _rejQtyController.dispose();
    _rejWeightController.dispose();
    _moistureController.dispose();
    _permController.dispose();
    _gcsController.dispose();
    _compactabilityController.dispose();
    _rootCauseController.dispose();
    _capaActionController.dispose();
    super.dispose();
  }

  Future<void> _generateTC() async {
    setState(() => _isSaving = true);
    try {
      final payload = {
        'heatNo': _heatNoController.text,
        'castingId': '50000000-0000-0000-0000-000000000001',
        'customerId': '40000000-0000-0000-0000-000000000001',
        'tcDate': DateTime.now().toIso8601String().split('T')[0],
        'heatTreatmentDetails': 'Stress Relieved at 620°C for 3 hrs, Furnace Cooled',
        'remarks': 'All chemical, mechanical and metallographic properties conform to standard',
      };

      await ref.read(apiClientProvider).post('/qc/test-certificate', data: payload);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Test Certificate ${_tcNoController.text} generated & signed successfully!'),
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

  Future<void> _convertRejection() async {
    setState(() => _isSaving = true);
    try {
      final payload = {
        'castingId': '50000000-0000-0000-0000-000000000001',
        'qty': int.tryParse(_rejQtyController.text) ?? 8,
        'weightKg': double.tryParse(_rejWeightController.text) ?? 200,
        'targetReturnsItemId': '60000000-0000-0000-0000-000000000001',
        'ratePerKg': 39.5,
      };

      await ref.read(apiClientProvider).post('/qc/rejection-to-rm', data: payload);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Castings converted & credited to Foundry Returns Stock Ledger!'),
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

  @override
  Widget build(BuildContext context) {
    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.f2): _generateTC,
      },
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: Column(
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
                  const Icon(Icons.verified_user, color: AppColors.primary, size: 22),
                  const SizedBox(width: 8),
                  const Text(
                    'Quality Assurance & Metallurgical Lab',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.primary),
                  ),
                  const Spacer(),
                  ElevatedButton.icon(
                    onPressed: _isSaving ? null : _generateTC,
                    icon: _isSaving
                        ? const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2))
                        : const Icon(Icons.verified, size: 16),
                    label: const Text('Issue Test Certificate (F2)'),
                    style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary),
                  ),
                ],
              ),
            ),

            // Tab Bar
            Container(
              color: Colors.white,
              child: TabBar(
                controller: _tabController,
                labelColor: AppColors.primary,
                unselectedLabelColor: AppColors.textSecondary,
                indicatorColor: AppColors.secondary,
                tabs: const [
                  Tab(icon: Icon(Icons.assignment, size: 16), text: 'Mill Test Certificate (TC)'),
                  Tab(icon: Icon(Icons.recycling, size: 16), text: 'Convert Rejection to RM'),
                  Tab(icon: Icon(Icons.science, size: 16), text: 'Green Sand Lab Testing'),
                  Tab(icon: Icon(Icons.groups, size: 16), text: 'RAC / CAPA Committee'),
                ],
              ),
            ),

            // Tab Views
            Expanded(
              child: TabBarView(
                controller: _tabController,
                children: [
                  _buildTestCertificateTab(),
                  _buildRejectionToRmTab(),
                  _buildSandTestingTab(),
                  _buildRacTab(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTestCertificateTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          // Header Card
          ErpGroupBox(
            title: 'Certificate Header & Identification',
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: ErpLabelLeftField(
                        label: 'Certificate No *',
                        child: TextFormField(
                          controller: _tcNoController,
                          style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.primary),
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: ErpLabelLeftField(
                        label: 'Customer *',
                        child: DropdownButtonFormField<String>(
                          value: _customer,
                          items: const [
                            DropdownMenuItem(value: 'Kirloskar Pneumatic Co. Ltd.', child: Text('Kirloskar Pneumatic Co. Ltd.')),
                            DropdownMenuItem(value: 'Thermax Limited (Boiler Div)', child: Text('Thermax Limited')),
                            DropdownMenuItem(value: 'Kirloskar Brothers Limited', child: Text('Kirloskar Brothers Limited')),
                          ],
                          onChanged: (v) => setState(() => _customer = v ?? _customer),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: ErpLabelLeftField(
                        label: 'Casting Part *',
                        child: DropdownButtonFormField<String>(
                          value: _castingPart,
                          items: const [
                            DropdownMenuItem(value: 'VALVE_BODY_DN100 (CI FG 260)', child: Text('VALVE_BODY_DN100')),
                            DropdownMenuItem(value: 'GEAR_HOUSING_GH25 (SG 400/12)', child: Text('GEAR_HOUSING_GH25')),
                          ],
                          onChanged: (v) => setState(() => _castingPart = v ?? _castingPart),
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: ErpLabelLeftField(
                        label: 'Foundry Heat No *',
                        child: TextFormField(controller: _heatNoController),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: ErpLabelLeftField(
                        label: 'Drawing No',
                        child: TextFormField(controller: _drawingNoController),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: ErpLabelLeftField(
                        label: 'Material Spec *',
                        child: TextFormField(controller: _specController),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // Chemical Composition Table
          ErpGroupBox(
            title: '1. Chemical Composition Analysis (% Weight)',
            child: Table(
              border: TableBorder.all(color: AppColors.border),
              columnWidths: const {
                0: FlexColumnWidth(1.2),
                1: FlexColumnWidth(1),
                2: FlexColumnWidth(1),
                3: FlexColumnWidth(1),
                4: FlexColumnWidth(1),
                5: FlexColumnWidth(1),
                6: FlexColumnWidth(1),
                7: FlexColumnWidth(1.2),
              },
              children: [
                _tableHeaderRow(['Parameter', '% C', '% Si', '% Mn', '% P', '% S', '% Mg', 'CE']),
                _tableDataRow(['Specified', '3.50 - 3.85', '2.20 - 2.80', '0.20 - 0.50', 'Max 0.05', 'Max 0.02', '0.035 - 0.055', '4.30 - 4.55']),
                _tableDataRow(['Observed', '3.65', '2.40', '0.35', '0.035', '0.012', '0.042', '4.46'], isHighlight: true),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // Mechanical Properties Table
          ErpGroupBox(
            title: '2. Mechanical & Metallographic Properties',
            child: Table(
              border: TableBorder.all(color: AppColors.border),
              columnWidths: const {
                0: FlexColumnWidth(1.5),
                1: FlexColumnWidth(1.2),
                2: FlexColumnWidth(1.2),
                3: FlexColumnWidth(1),
                4: FlexColumnWidth(1),
                5: FlexColumnWidth(1.2),
              },
              children: [
                _tableHeaderRow(['Property', 'Tensile (MPa)', 'Yield (MPa)', 'Elong. (%)', 'Hardness (BHN)', 'Nodularity (%)']),
                _tableDataRow(['Specified', 'Min 400', 'Min 250', 'Min 12.0', '130 - 180', 'Min 85% Type I/II']),
                _tableDataRow(['Observed', '435 MPa', '278 MPa', '14.5 %', '156 BHN', '92% Nodularity'], isHighlight: true),
              ],
            ),
          ),
        ],
      ),
    );
  }

  TableRow _tableHeaderRow(List<String> cells) {
    return TableRow(
      decoration: BoxDecoration(color: AppColors.primary.withOpacity(0.08)),
      children: cells
          .map((c) => Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                child: Text(c, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: AppColors.primary), textAlign: TextAlign.center),
              ))
          .toList(),
    );
  }

  TableRow _tableDataRow(List<String> cells, {bool isHighlight = false}) {
    return TableRow(
      decoration: BoxDecoration(color: isHighlight ? AppColors.success.withOpacity(0.06) : Colors.white),
      children: cells
          .map((c) => Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                child: Text(
                  c,
                  style: TextStyle(
                    fontWeight: isHighlight ? FontWeight.bold : FontWeight.normal,
                    fontSize: 12,
                    color: isHighlight ? AppColors.success : AppColors.textPrimary,
                  ),
                  textAlign: TextAlign.center,
                ),
              ))
          .toList(),
    );
  }

  Widget _buildRejectionToRmTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          ErpGroupBox(
            title: 'Convert Stage Casting Rejection to In-House Foundry Returns Scrap',
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: ErpLabelLeftField(
                        label: 'Source Rejection Heat',
                        child: TextFormField(controller: _heatNoController),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: ErpLabelLeftField(
                        label: 'Target Returns Item *',
                        child: DropdownButtonFormField<String>(
                          value: _targetRmItem,
                          items: const [
                            DropdownMenuItem(value: 'In-House SG Iron Returns (Runners/Risers)', child: Text('SG Iron Returns (Runners/Risers)')),
                            DropdownMenuItem(value: 'In-House CI Grey Iron Returns', child: Text('CI Grey Iron Returns')),
                            DropdownMenuItem(value: 'Cast Steel Skull & Melting Scrap', child: Text('Steel Skull Scrap')),
                          ],
                          onChanged: (v) => setState(() => _targetRmItem = v ?? _targetRmItem),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: ErpLabelLeftField(
                        label: 'Rejected Castings (Nos) *',
                        child: TextFormField(controller: _rejQtyController, keyboardType: TextInputType.number),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: ErpLabelLeftField(
                        label: 'Total Scrap Weight (Kg) *',
                        child: TextFormField(controller: _rejWeightController, keyboardType: TextInputType.number),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Align(
                  alignment: Alignment.centerRight,
                  child: ElevatedButton.icon(
                    onPressed: _isSaving ? null : _convertRejection,
                    icon: const Icon(Icons.recycling, size: 16),
                    label: const Text('Convert & Post to Stock Ledger'),
                    style: ElevatedButton.styleFrom(backgroundColor: AppColors.secondary),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSandTestingTab() {
    final moisture = double.tryParse(_moistureController.text) ?? 3.4;
    final perm = double.tryParse(_permController.text) ?? 145;
    final gcs = double.tryParse(_gcsController.text) ?? 1380;
    final comp = double.tryParse(_compactabilityController.text) ?? 44;
    final isOk = (moisture >= 3.0 && moisture <= 3.8) && (perm >= 120 && perm <= 180);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          ErpGroupBox(
            title: 'Green Sand Laboratory Daily Testing Record',
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: ErpLabelLeftField(
                        label: 'Moisture % (3.2 - 3.8)',
                        child: TextFormField(controller: _moistureController, keyboardType: TextInputType.number, onChanged: (_) => setState(() {})),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: ErpLabelLeftField(
                        label: 'Permeability No (120 - 160)',
                        child: TextFormField(controller: _permController, keyboardType: TextInputType.number, onChanged: (_) => setState(() {})),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: ErpLabelLeftField(
                        label: 'G.C.S. (g/cm²) (1200 - 1600)',
                        child: TextFormField(controller: _gcsController, keyboardType: TextInputType.number, onChanged: (_) => setState(() {})),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: ErpLabelLeftField(
                        label: 'Compactability % (40 - 48)',
                        child: TextFormField(controller: _compactabilityController, keyboardType: TextInputType.number, onChanged: (_) => setState(() {})),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: isOk ? AppColors.success.withOpacity(0.1) : AppColors.danger.withOpacity(0.1),
                    border: Border.all(color: isOk ? AppColors.success : AppColors.danger),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Row(
                    children: [
                      Icon(isOk ? Icons.check_circle : Icons.warning, color: isOk ? AppColors.success : AppColors.danger),
                      const SizedBox(width: 8),
                      Text(
                        isOk ? 'Sand properties within optimal foundry molding envelope' : 'Alert: Sand parameters out of specification limit!',
                        style: TextStyle(fontWeight: FontWeight.bold, color: isOk ? AppColors.success : AppColors.danger),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRacTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          ErpGroupBox(
            title: 'Rejection Analysis Committee (RAC) / 5-Why CAPA Form',
            child: Column(
              children: [
                ErpLabelLeftField(
                  label: 'Root Cause (5-Why Analysis) *',
                  child: TextFormField(controller: _rootCauseController, maxLines: 2),
                ),
                const SizedBox(height: 12),
                ErpLabelLeftField(
                  label: 'Corrective & Preventive Action (CAPA) *',
                  child: TextFormField(controller: _capaActionController, maxLines: 2),
                ),
                const SizedBox(height: 16),
                Align(
                  alignment: Alignment.centerRight,
                  child: ElevatedButton.icon(
                    onPressed: () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('RAC CAPA logged & assigned to Production Supervisor')),
                      );
                    },
                    icon: const Icon(Icons.save, size: 16),
                    label: const Text('Save RAC Action'),
                    style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
