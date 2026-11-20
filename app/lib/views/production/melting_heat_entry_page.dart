import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/constants/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/network/api_client.dart';
import '../../models/auth_state.dart';

class ChargeMixItem {
  String itemCode;
  String itemName;
  String itemType;
  double weightKg;
  double ratePerKg;

  ChargeMixItem({
    required this.itemCode,
    required this.itemName,
    required this.itemType,
    required this.weightKg,
    required this.ratePerKg,
  });

  double get amount => weightKg * ratePerKg;
}

class MeltingHeatEntryPage extends ConsumerStatefulWidget {
  const MeltingHeatEntryPage({super.key});

  @override
  ConsumerState<MeltingHeatEntryPage> createState() => _MeltingHeatEntryPageState();
}

class _MeltingHeatEntryPageState extends ConsumerState<MeltingHeatEntryPage>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final _formKey = GlobalKey<FormState>();

  // Header Details
  final _heatNoController = TextEditingController(text: 'HEAT-2026-089');
  String _furnace = 'FURNACE-01 (1.5 Ton Inductotherm)';
  String _shift = 'Shift-A (07:00 - 15:30)';
  String _metalGrade = 'SG 400/12 (Ductile Iron)';
  final _targetTempController = TextEditingController(text: '1480');
  final _tapTempController = TextEditingController(text: '1475');

  // Power Consumption
  final _powerInitialController = TextEditingController(text: '124500');
  final _powerFinalController = TextEditingController(text: '125150');
  double _powerKwh = 650.0;

  // Chemical Analysis Spectro Elements
  final _cController = TextEditingController(text: '3.65');
  final _siController = TextEditingController(text: '2.40');
  final _mnController = TextEditingController(text: '0.35');
  final _pController = TextEditingController(text: '0.035');
  final _sController = TextEditingController(text: '0.012');
  final _mgController = TextEditingController(text: '0.042');
  final _crController = TextEditingController(text: '0.03');
  final _cuController = TextEditingController(text: '0.05');
  double _carbonEquivalent = 4.46;

  // Charge Mix Items
  final List<ChargeMixItem> _chargeItems = [
    ChargeMixItem(itemCode: 'RM-PIG-01', itemName: 'Foundry Grade Pig Iron', itemType: 'RAW_MATERIAL', weightKg: 750, ratePerKg: 46.5),
    ChargeMixItem(itemCode: 'RM-SCRAP-MS', itemName: 'Heavy Melting Steel Scrap', itemType: 'RAW_MATERIAL', weightKg: 350, ratePerKg: 38.0),
    ChargeMixItem(itemCode: 'RET-SG-RUNNER', itemName: 'In-House SG Iron Returns (Runners/Risers)', itemType: 'FOUNDRY_RETURNS', weightKg: 380, ratePerKg: 39.5),
    ChargeMixItem(itemCode: 'RM-FESI-75', itemName: 'Ferro Silicon 75%', itemType: 'FERRO_ALLOY', weightKg: 12.5, ratePerKg: 135.0),
    ChargeMixItem(itemCode: 'RM-FEMN-70', itemName: 'Ferro Manganese 70%', itemType: 'FERRO_ALLOY', weightKg: 3.5, ratePerKg: 110.0),
    ChargeMixItem(itemCode: 'RM-CARB-99', itemName: 'High Carbon Recarburizer 98.5%', itemType: 'CONSUMABLE', weightKg: 8.0, ratePerKg: 85.0),
  ];

  // Pouring details
  final _ladleNoController = TextEditingController(text: 'LADLE-03 (Teapot 500kg)');
  final _castingController = TextEditingController(text: 'VALVE_BODY_DN100');
  final _moldsPouredController = TextEditingController(text: '24');
  final _pouredWeightKgController = TextEditingController(text: '1420');

  bool _isSaving = false;
  String _heatStatus = 'MELTING_IN_PROGRESS';

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
    _calculateCE();
    _calculatePower();
  }

  @override
  void dispose() {
    _tabController.dispose();
    _heatNoController.dispose();
    _targetTempController.dispose();
    _tapTempController.dispose();
    _powerInitialController.dispose();
    _powerFinalController.dispose();
    _cController.dispose();
    _siController.dispose();
    _mnController.dispose();
    _pController.dispose();
    _sController.dispose();
    _mgController.dispose();
    _crController.dispose();
    _cuController.dispose();
    _ladleNoController.dispose();
    _castingController.dispose();
    _moldsPouredController.dispose();
    _pouredWeightKgController.dispose();
    super.dispose();
  }

  void _calculateCE() {
    final c = double.tryParse(_cController.text) ?? 0.0;
    final si = double.tryParse(_siController.text) ?? 0.0;
    final p = double.tryParse(_pController.text) ?? 0.0;
    setState(() {
      _carbonEquivalent = c + ((si + p) / 3.0);
    });
  }

  void _calculatePower() {
    final init = double.tryParse(_powerInitialController.text) ?? 0.0;
    final fin = double.tryParse(_powerFinalController.text) ?? 0.0;
    setState(() {
      _powerKwh = fin >= init ? (fin - init) : 0.0;
    });
  }

  double get _totalChargeWeightKg =>
      _chargeItems.fold(0.0, (sum, item) => sum + item.weightKg);

  double get _totalChargeAmount =>
      _chargeItems.fold(0.0, (sum, item) => sum + item.amount);

  Future<void> _saveMeltingHeat() async {
    setState(() => _isSaving = true);
    try {
      final payload = {
        'heatNo': _heatNoController.text,
        'furnaceName': _furnace,
        'shiftName': _shift,
        'metalGrade': _metalGrade,
        'targetTemp': double.tryParse(_targetTempController.text) ?? 1480,
        'tapTemp': double.tryParse(_tapTempController.text) ?? 1475,
        'powerInitialKwh': double.tryParse(_powerInitialController.text) ?? 0,
        'powerFinalKwh': double.tryParse(_powerFinalController.text) ?? 0,
        'powerUnitsKwh': _powerKwh,
        'chargeMix': _chargeItems
            .map((c) => {
                  'itemCode': c.itemCode,
                  'itemName': c.itemName,
                  'itemType': c.itemType,
                  'weightKg': c.weightKg,
                  'ratePerKg': c.ratePerKg,
                  'amount': c.amount,
                })
            .toList(),
        'spectroElements': {
          'C': double.tryParse(_cController.text) ?? 0,
          'Si': double.tryParse(_siController.text) ?? 0,
          'Mn': double.tryParse(_mnController.text) ?? 0,
          'P': double.tryParse(_pController.text) ?? 0,
          'S': double.tryParse(_sController.text) ?? 0,
          'Mg': double.tryParse(_mgController.text) ?? 0,
          'Cr': double.tryParse(_crController.text) ?? 0,
          'Cu': double.tryParse(_cuController.text) ?? 0,
          'CE': _carbonEquivalent,
        },
      };

      await ref.read(apiClientProvider).post('/production/melting', data: payload);
      setState(() => _heatStatus = 'TAPPED_AND_LOGGED');

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Heat ${_heatNoController.text} saved & Stock Ledger deducted successfully!'),
            backgroundColor: AppColors.success,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to save heat: $e'), backgroundColor: AppColors.danger),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  void _addChargeItemDialog() {
    final codeCtrl = TextEditingController(text: 'RM-SCRAP-02');
    final nameCtrl = TextEditingController(text: 'Steel Turning Scrap');
    final weightCtrl = TextEditingController(text: '50');
    final rateCtrl = TextEditingController(text: '35.0');
    String type = 'RAW_MATERIAL';

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Add Charge Material', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold)),
        content: SizedBox(
          width: 400,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ErpLabelLeftField(label: 'Item Code', child: TextFormField(controller: codeCtrl)),
              const SizedBox(height: 8),
              ErpLabelLeftField(label: 'Item Name', child: TextFormField(controller: nameCtrl)),
              const SizedBox(height: 8),
              ErpLabelLeftField(
                label: 'Type',
                child: DropdownButtonFormField<String>(
                  value: type,
                  items: const [
                    DropdownMenuItem(value: 'RAW_MATERIAL', child: Text('Raw Material')),
                    DropdownMenuItem(value: 'FOUNDRY_RETURNS', child: Text('Foundry Returns')),
                    DropdownMenuItem(value: 'FERRO_ALLOY', child: Text('Ferro Alloy')),
                    DropdownMenuItem(value: 'CONSUMABLE', child: Text('Consumable')),
                  ],
                  onChanged: (v) => type = v ?? type,
                ),
              ),
              const SizedBox(height: 8),
              ErpLabelLeftField(label: 'Weight (Kg)', child: TextFormField(controller: weightCtrl, keyboardType: TextInputType.number)),
              const SizedBox(height: 8),
              ErpLabelLeftField(label: 'Rate / Kg', child: TextFormField(controller: rateCtrl, keyboardType: TextInputType.number)),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () {
              final w = double.tryParse(weightCtrl.text) ?? 0.0;
              final r = double.tryParse(rateCtrl.text) ?? 0.0;
              if (w > 0) {
                setState(() {
                  _chargeItems.add(ChargeMixItem(
                    itemCode: codeCtrl.text,
                    itemName: nameCtrl.text,
                    itemType: type,
                    weightKg: w,
                    ratePerKg: r,
                  ));
                });
              }
              Navigator.pop(ctx);
            },
            child: const Text('Add Item'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.f2): _saveMeltingHeat,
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
                  const Icon(Icons.local_fire_department, color: AppColors.primary, size: 22),
                  const SizedBox(width: 8),
                  const Text(
                    'Melting & Heat Production Entry',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.primary),
                  ),
                  const SizedBox(width: 12),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: _heatStatus == 'MELTING_IN_PROGRESS'
                          ? AppColors.warning.withOpacity(0.15)
                          : AppColors.success.withOpacity(0.15),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      _heatStatus,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: _heatStatus == 'MELTING_IN_PROGRESS' ? AppColors.warning : AppColors.success,
                      ),
                    ),
                  ),
                  const Spacer(),
                  ElevatedButton.icon(
                    onPressed: _isSaving ? null : _saveMeltingHeat,
                    icon: _isSaving
                        ? const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2))
                        : const Icon(Icons.save, size: 16),
                    label: const Text('Save Heat (F2)'),
                    style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary),
                  ),
                ],
              ),
            ),

            // Header Section
            Padding(
              padding: const EdgeInsets.all(12),
              child: ErpGroupBox(
                title: 'Furnace & Heat Parameter Header',
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        children: [
                          ErpLabelLeftField(
                            label: 'Heat Number *',
                            child: TextFormField(
                              controller: _heatNoController,
                              style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.primary),
                            ),
                          ),
                          const SizedBox(height: 6),
                          ErpLabelLeftField(
                            label: 'Induction Furnace',
                            child: DropdownButtonFormField<String>(
                              value: _furnace,
                              items: const [
                                DropdownMenuItem(value: 'FURNACE-01 (1.5 Ton Inductotherm)', child: Text('FURNACE-01 (1.5 Ton)')),
                                DropdownMenuItem(value: 'FURNACE-02 (2.0 Ton Inductotherm)', child: Text('FURNACE-02 (2.0 Ton)')),
                                DropdownMenuItem(value: 'FURNACE-03 (500 Kg Induction)', child: Text('FURNACE-03 (500 Kg)')),
                              ],
                              onChanged: (v) => setState(() => _furnace = v ?? _furnace),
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
                            label: 'Shift',
                            child: DropdownButtonFormField<String>(
                              value: _shift,
                              items: const [
                                DropdownMenuItem(value: 'Shift-A (07:00 - 15:30)', child: Text('Shift-A (07:00 - 15:30)')),
                                DropdownMenuItem(value: 'Shift-B (15:30 - 00:00)', child: Text('Shift-B (15:30 - 00:00)')),
                                DropdownMenuItem(value: 'Shift-C (00:00 - 07:00)', child: Text('Shift-C (00:00 - 07:00)')),
                              ],
                              onChanged: (v) => setState(() => _shift = v ?? _shift),
                            ),
                          ),
                          const SizedBox(height: 6),
                          ErpLabelLeftField(
                            label: 'Metal Grade *',
                            child: DropdownButtonFormField<String>(
                              value: _metalGrade,
                              items: const [
                                DropdownMenuItem(value: 'SG 400/12 (Ductile Iron)', child: Text('SG 400/12 (Ductile Iron)')),
                                DropdownMenuItem(value: 'SG 500/7 (Ductile Iron)', child: Text('SG 500/7 (Ductile Iron)')),
                                DropdownMenuItem(value: 'CI FG 260 (Grey Iron)', child: Text('CI FG 260 (Grey Iron)')),
                                DropdownMenuItem(value: 'Cast Steel WCB (Carbon Steel)', child: Text('Cast Steel WCB (Carbon Steel)')),
                              ],
                              onChanged: (v) => setState(() => _metalGrade = v ?? _metalGrade),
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
                            label: 'Target Temp (°C)',
                            child: TextFormField(controller: _targetTempController, keyboardType: TextInputType.number),
                          ),
                          const SizedBox(height: 6),
                          ErpLabelLeftField(
                            label: 'Tap Temp (°C)',
                            child: TextFormField(controller: _tapTempController, keyboardType: TextInputType.number),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Tab bar for details
            Container(
              color: Colors.white,
              child: TabBar(
                controller: _tabController,
                labelColor: AppColors.primary,
                unselectedLabelColor: AppColors.textSecondary,
                indicatorColor: AppColors.secondary,
                tabs: const [
                  Tab(icon: Icon(Icons.grain, size: 16), text: 'Charge Mix & Weight'),
                  Tab(icon: Icon(Icons.science, size: 16), text: 'Spectro Chemical Analysis'),
                  Tab(icon: Icon(Icons.bolt, size: 16), text: 'Power Consumption'),
                  Tab(icon: Icon(Icons.soup_kitchen, size: 16), text: 'Pouring & Ladle Log'),
                ],
              ),
            ),

            // Tab Contents
            Expanded(
              child: TabBarView(
                controller: _tabController,
                children: [
                  _buildChargeMixTab(),
                  _buildChemicalTab(),
                  _buildPowerTab(),
                  _buildPouringTab(),
                ],
              ),
            ),

            // Bottom Summary Bar
            _buildBottomSummary(),
          ],
        ),
      ),
    );
  }

  Widget _buildChargeMixTab() {
    return Padding(
      padding: const EdgeInsets.all(12),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Total Components: ${_chargeItems.length} items',
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
              ),
              ElevatedButton.icon(
                onPressed: _addChargeItemDialog,
                icon: const Icon(Icons.add, size: 14),
                label: const Text('Add Charge Material'),
                style: ElevatedButton.styleFrom(backgroundColor: AppColors.secondary, padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6)),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white,
                border: Border.all(color: AppColors.border),
                borderRadius: BorderRadius.circular(4),
              ),
              child: ListView.separated(
                itemCount: _chargeItems.length,
                separatorBuilder: (ctx, i) => const Divider(height: 1, color: AppColors.border),
                itemBuilder: (ctx, i) {
                  final item = _chargeItems[i];
                  final pct = _totalChargeWeightKg > 0 ? (item.weightKg / _totalChargeWeightKg * 100) : 0.0;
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
                              Text(item.itemName, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                              Text('${item.itemCode} • ${item.itemType}', style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
                            ],
                          ),
                        ),
                        Expanded(
                          child: Text('${item.weightKg.toStringAsFixed(1)} kg (${pct.toStringAsFixed(1)}%)',
                              style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                        ),
                        Expanded(
                          child: Text('₹${item.ratePerKg.toStringAsFixed(2)} /kg', style: const TextStyle(fontSize: 12)),
                        ),
                        Expanded(
                          child: Text('₹${item.amount.toStringAsFixed(2)}',
                              style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.primary, fontSize: 13)),
                        ),
                        IconButton(
                          icon: const Icon(Icons.delete_outline, size: 18, color: AppColors.danger),
                          onPressed: () => setState(() => _chargeItems.removeAt(i)),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildChemicalTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ErpGroupBox(
            title: 'Optical Emission Spectrometer (OES) Reading & CE',
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: ErpLabelLeftField(
                        label: 'Carbon (C) %',
                        child: TextFormField(
                          controller: _cController,
                          onChanged: (_) => _calculateCE(),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ErpLabelLeftField(
                        label: 'Silicon (Si) %',
                        child: TextFormField(
                          controller: _siController,
                          onChanged: (_) => _calculateCE(),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ErpLabelLeftField(
                        label: 'Manganese (Mn) %',
                        child: TextFormField(controller: _mnController),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ErpLabelLeftField(
                        label: 'Phosphorus (P) %',
                        child: TextFormField(
                          controller: _pController,
                          onChanged: (_) => _calculateCE(),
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
                        label: 'Sulphur (S) %',
                        child: TextFormField(controller: _sController),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ErpLabelLeftField(
                        label: 'Magnesium (Mg) %',
                        child: TextFormField(controller: _mgController),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ErpLabelLeftField(
                        label: 'Chromium (Cr) %',
                        child: TextFormField(controller: _crController),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ErpLabelLeftField(
                        label: 'Copper (Cu) %',
                        child: TextFormField(controller: _cuController),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withOpacity(0.06),
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: AppColors.primary.withOpacity(0.2)),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.calculate, color: AppColors.primary),
                      const SizedBox(width: 8),
                      Text(
                        'Carbon Equivalent (CE = %C + (%Si + %P)/3):  ${_carbonEquivalent.toStringAsFixed(3)} %',
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: AppColors.primary),
                      ),
                      const Spacer(),
                      ElevatedButton.icon(
                        onPressed: () {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Simulated reading imported from Spectrometer COM port')),
                          );
                        },
                        icon: const Icon(Icons.usb, size: 14),
                        label: const Text('Read from Spectro Device'),
                        style: ElevatedButton.styleFrom(backgroundColor: AppColors.textPrimary),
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

  Widget _buildPowerTab() {
    return Padding(
      padding: const EdgeInsets.all(12),
      child: ErpGroupBox(
        title: 'Furnace Sub-station Energy Meter Reading',
        child: Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: ErpLabelLeftField(
                    label: 'Initial Meter kWh',
                    child: TextFormField(
                      controller: _powerInitialController,
                      onChanged: (_) => _calculatePower(),
                      keyboardType: TextInputType.number,
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: ErpLabelLeftField(
                    label: 'Final Meter kWh',
                    child: TextFormField(
                      controller: _powerFinalController,
                      onChanged: (_) => _calculatePower(),
                      keyboardType: TextInputType.number,
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: ErpLabelLeftField(
                    label: 'Units Consumed',
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                      decoration: BoxDecoration(
                        color: Colors.grey.shade100,
                        border: Border.all(color: AppColors.border),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        '${_powerKwh.toStringAsFixed(1)} kWh',
                        style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.primary, fontSize: 14),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.amber.withOpacity(0.1),
                border: Border.all(color: Colors.amber.shade400),
                borderRadius: BorderRadius.circular(4),
              ),
              child: Row(
                children: [
                  const Icon(Icons.electric_bolt, color: Colors.amber),
                  const SizedBox(width: 8),
                  Text(
                    'Specific Energy Consumption: ${(_totalChargeWeightKg > 0 ? (_powerKwh / (_totalChargeWeightKg / 1000)).toStringAsFixed(1) : "0")} kWh / Metric Ton',
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPouringTab() {
    return Padding(
      padding: const EdgeInsets.all(12),
      child: ErpGroupBox(
        title: 'Ladle Pouring Details into Mold Line',
        child: Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: ErpLabelLeftField(
                    label: 'Ladle Identification',
                    child: TextFormField(controller: _ladleNoController),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: ErpLabelLeftField(
                    label: 'Casting Part',
                    child: TextFormField(controller: _castingController),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: ErpLabelLeftField(
                    label: 'Molds Poured',
                    child: TextFormField(controller: _moldsPouredController, keyboardType: TextInputType.number),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: ErpLabelLeftField(
                    label: 'Poured Weight (Kg)',
                    child: TextFormField(controller: _pouredWeightKgController, keyboardType: TextInputType.number),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBottomSummary() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: const BoxDecoration(
        color: AppColors.headerBg,
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      child: Row(
        children: [
          _summaryCard('Total Charge Wt', '${_totalChargeWeightKg.toStringAsFixed(1)} kg (${(_totalChargeWeightKg / 1000).toStringAsFixed(3)} MT)'),
          const SizedBox(width: 16),
          _summaryCard('Total Material Cost', '₹${_totalChargeAmount.toStringAsFixed(2)}'),
          const SizedBox(width: 16),
          _summaryCard('Cost / kg Molten Metal', '₹${(_totalChargeWeightKg > 0 ? (_totalChargeAmount / _totalChargeWeightKg).toStringAsFixed(2) : "0.00")} /kg'),
          const SizedBox(width: 16),
          _summaryCard('Carbon Eq. (CE)', '${_carbonEquivalent.toStringAsFixed(3)} %'),
          const Spacer(),
          Text(
            'F2: Save Heat  |  Esc: Close',
            style: TextStyle(color: Colors.white.withOpacity(0.6), fontSize: 12),
          ),
        ],
      ),
    );
  }

  Widget _summaryCard(String title, String val) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(title, style: TextStyle(color: Colors.white.withOpacity(0.7), fontSize: 11)),
        const SizedBox(height: 2),
        Text(val, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14)),
      ],
    );
  }
}
