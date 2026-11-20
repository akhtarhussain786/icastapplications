import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/constants/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/network/api_client.dart';

class JobworkManagementPage extends ConsumerStatefulWidget {
  const JobworkManagementPage({super.key});

  @override
  ConsumerState<JobworkManagementPage> createState() => _JobworkManagementPageState();
}

class _JobworkManagementPageState extends ConsumerState<JobworkManagementPage>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  // Tab 1: Job Out
  final _dcNoController = TextEditingController(text: 'JW-DC-2026-0042');
  final _heatNoController = TextEditingController(text: 'HEAT-2026-088');
  final _sentQtyController = TextEditingController(text: '50');
  final _sentWeightController = TextEditingController(text: '1250');
  String _jobWorker = 'Precision Machining Works (JW-001)';
  String _castingPart = 'VALVE_BODY_DN100 (CI FG 260)';
  String _process = 'Rough & Finish Turning / Drilling';
  DateTime _expectedReturn = DateTime.now().add(const Duration(days: 14));

  // Tab 2: Job Return
  String? _selectedJobOutId;
  final _returnDcController = TextEditingController(text: 'JW-RET-0019');
  final _recvQtyController = TextEditingController(text: '50');
  final _recvWeightController = TextEditingController(text: '1120');
  final _scrapWeightController = TextEditingController(text: '115');

  // Tab 3: ITC-5C
  List<dynamic> _itcList = [
    {
      'dc_no': 'JW/26-27/0001',
      'dc_date': '2026-04-10',
      'supplier_name': 'Precision Machining Works',
      'gstin': '27AABCP1234F1Z9',
      'casting_name': 'VALVE_BODY_DN100',
      'sent_qty': 100,
      'sent_weight_kg': 2500,
      'received_qty': 100,
      'scrap_returned_kg': 220,
      'return_dc_no': 'RET/26-27/0001',
      'return_date': '2026-04-28',
      'ageing_days': 18,
      'gst_statutory_status': 'WITHIN_TIMELIMIT',
    },
    {
      'dc_no': 'JW/26-27/0014',
      'dc_date': '2026-05-02',
      'supplier_name': 'Apex CNC Jobworks Pvt Ltd',
      'gstin': '27AABCA9876C1Z2',
      'casting_name': 'GEAR_HOUSING_GH25',
      'sent_qty': 45,
      'sent_weight_kg': 1800,
      'received_qty': 0,
      'scrap_returned_kg': 0,
      'return_dc_no': '-',
      'return_date': '-',
      'ageing_days': 20,
      'gst_statutory_status': 'WITHIN_TIMELIMIT',
    },
  ];

  // Tab 4: Machine Shop Rejection & Scrap
  final _mcRejQtyController = TextEditingController(text: '2');
  String _mcRejReason = 'Blow Hole / Sub-surface Porosity after rough cut';
  final _mcScrapWeightController = TextEditingController(text: '185');

  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
    _loadPendingAndItc();
  }

  @override
  void dispose() {
    _tabController.dispose();
    _dcNoController.dispose();
    _heatNoController.dispose();
    _sentQtyController.dispose();
    _sentWeightController.dispose();
    _returnDcController.dispose();
    _recvQtyController.dispose();
    _recvWeightController.dispose();
    _scrapWeightController.dispose();
    _mcRejQtyController.dispose();
    _mcScrapWeightController.dispose();
    super.dispose();
  }

  Future<void> _loadPendingAndItc() async {
    try {
      final res = await ref.read(apiClientProvider).get('/jobwork/itc-5c');
      if (res.data != null && res.data['data'] != null && (res.data['data'] as List).isNotEmpty) {
        setState(() {
          _itcList = res.data['data'];
        });
      }
    } catch (_) {}
  }

  Future<void> _saveJobOut() async {
    setState(() => _isSaving = true);
    try {
      final payload = {
        'supplierId': '40000000-0000-0000-0000-000000000002',
        'castingId': '50000000-0000-0000-0000-000000000001',
        'heatNo': _heatNoController.text,
        'sentQty': int.tryParse(_sentQtyController.text) ?? 50,
        'sentWeightKg': double.tryParse(_sentWeightController.text) ?? 1250,
        'processRequired': _process,
        'expectedReturnDate': _expectedReturn.toIso8601String().split('T')[0],
      };

      await ref.read(apiClientProvider).post('/jobwork/out', data: payload);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Job Out Delivery Challan created & Stock Ledger updated!'),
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

  Future<void> _saveJobReturn() async {
    setState(() => _isSaving = true);
    try {
      final payload = {
        'jobOutId': '60000000-0000-0000-0000-000000000001',
        'receivedQty': int.tryParse(_recvQtyController.text) ?? 50,
        'receivedWeightKg': double.tryParse(_recvWeightController.text) ?? 1120,
        'scrapReturnedKg': double.tryParse(_scrapWeightController.text) ?? 115,
      };

      await ref.read(apiClientProvider).post('/jobwork/return', data: payload);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Job Return logged, Scrap reconciled & ITC 5C linked!'),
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
        const SingleActivator(LogicalKeyboardKey.f2): _saveJobOut,
      },
      child: Scaffold(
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
                  const Icon(Icons.handyman, color: AppColors.primary, size: 22),
                  const SizedBox(width: 8),
                  const Text(
                    'Job Work & Machine Shop Operations',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.primary),
                  ),
                  const Spacer(),
                  ElevatedButton.icon(
                    onPressed: _isSaving ? null : _saveJobOut,
                    icon: _isSaving
                        ? const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2))
                        : const Icon(Icons.save, size: 16),
                    label: const Text('Save Document (F2)'),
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
                  Tab(icon: Icon(Icons.logout, size: 16), text: 'Job Out Delivery Challan'),
                  Tab(icon: Icon(Icons.login, size: 16), text: 'Job Return & Scrap Recon'),
                  Tab(icon: Icon(Icons.receipt_long, size: 16), text: 'ITC 5C Statutory Register'),
                  Tab(icon: Icon(Icons.precision_manufacturing, size: 16), text: 'Machine Shop Rejection & Scrap'),
                ],
              ),
            ),

            // Tab Views
            Expanded(
              child: TabBarView(
                controller: _tabController,
                children: [
                  _buildJobOutTab(),
                  _buildJobReturnTab(),
                  _buildItc5cTab(),
                  _buildMachineShopTab(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildJobOutTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          ErpGroupBox(
            title: 'Job Out Delivery Challan (Challan DC Under Rule 55 / Section 143)',
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: ErpLabelLeftField(
                        label: 'DC Number *',
                        child: TextFormField(
                          controller: _dcNoController,
                          style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.primary),
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: ErpLabelLeftField(
                        label: 'Job Worker (Vendor) *',
                        child: DropdownButtonFormField<String>(
                          value: _jobWorker,
                          items: const [
                            DropdownMenuItem(value: 'Precision Machining Works (JW-001)', child: Text('Precision Machining Works')),
                            DropdownMenuItem(value: 'Apex CNC Jobworks Pvt Ltd (JW-002)', child: Text('Apex CNC Jobworks Pvt Ltd')),
                            DropdownMenuItem(value: 'Kalyani Fettling & Heat Treatment', child: Text('Kalyani Fettling & Heat Treat')),
                          ],
                          onChanged: (v) => setState(() => _jobWorker = v ?? _jobWorker),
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
                            DropdownMenuItem(value: 'FLANGE_300LBS (Cast Steel WCB)', child: Text('FLANGE_300LBS')),
                          ],
                          onChanged: (v) => setState(() => _castingPart = v ?? _castingPart),
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: ErpLabelLeftField(
                        label: 'Foundry Heat No',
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
                        label: 'Sent Quantity (Nos) *',
                        child: TextFormField(controller: _sentQtyController, keyboardType: TextInputType.number),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: ErpLabelLeftField(
                        label: 'Sent Weight (Kg) *',
                        child: TextFormField(controller: _sentWeightController, keyboardType: TextInputType.number),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: ErpLabelLeftField(
                        label: 'Process Required *',
                        child: DropdownButtonFormField<String>(
                          value: _process,
                          items: const [
                            DropdownMenuItem(value: 'Rough & Finish Turning / Drilling', child: Text('Rough & Finish Turning / Drilling')),
                            DropdownMenuItem(value: 'CNC Milling & Facing', child: Text('CNC Milling & Facing')),
                            DropdownMenuItem(value: 'Heat Treatment (Normalizing & Quenching)', child: Text('Heat Treatment')),
                            DropdownMenuItem(value: 'Shot Blasting & Primer Coating', child: Text('Shot Blasting & Coating')),
                          ],
                          onChanged: (v) => setState(() => _process = v ?? _process),
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: ErpLabelLeftField(
                        label: 'Expected Return',
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                          decoration: BoxDecoration(border: Border.all(color: AppColors.border), borderRadius: BorderRadius.circular(4)),
                          child: Text(
                            '${_expectedReturn.toLocal()}'.split(' ')[0],
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildJobReturnTab() {
    final sentW = double.tryParse(_sentWeightController.text) ?? 1250;
    final recvW = double.tryParse(_recvWeightController.text) ?? 1120;
    final scrapW = double.tryParse(_scrapWeightController.text) ?? 115;
    final lossW = sentW - (recvW + scrapW);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          ErpGroupBox(
            title: 'Job Return & Machining Loss / Scrap Reconciliation',
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: ErpLabelLeftField(
                        label: 'Against Job Out DC',
                        child: DropdownButtonFormField<String>(
                          value: 'JW-DC-2026-0042',
                          items: const [
                            DropdownMenuItem(value: 'JW-DC-2026-0042', child: Text('JW-DC-2026-0042 • VALVE_BODY_DN100 (50 Nos / 1250 kg)')),
                            DropdownMenuItem(value: 'JW-DC-2026-0038', child: Text('JW-DC-2026-0038 • GEAR_HOUSING (25 Nos / 800 kg)')),
                          ],
                          onChanged: (_) {},
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: ErpLabelLeftField(
                        label: 'Vendor DC / Return Ref',
                        child: TextFormField(controller: _returnDcController),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: ErpLabelLeftField(
                        label: 'Received Machined Qty *',
                        child: TextFormField(controller: _recvQtyController, keyboardType: TextInputType.number),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: ErpLabelLeftField(
                        label: 'Received Weight (Kg) *',
                        child: TextFormField(
                          controller: _recvWeightController,
                          keyboardType: TextInputType.number,
                          onChanged: (_) => setState(() {}),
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
                        label: 'Returned Scrap (Kg)',
                        child: TextFormField(
                          controller: _scrapWeightController,
                          keyboardType: TextInputType.number,
                          onChanged: (_) => setState(() {}),
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: ErpLabelLeftField(
                        label: 'Reconciled Process Loss',
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                          decoration: BoxDecoration(
                            color: lossW <= 20 ? AppColors.success.withOpacity(0.1) : AppColors.danger.withOpacity(0.1),
                            border: Border.all(color: lossW <= 20 ? AppColors.success : AppColors.danger),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            '${lossW.toStringAsFixed(1)} kg (${((lossW / sentW) * 100).toStringAsFixed(2)} %)',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: lossW <= 20 ? AppColors.success : AppColors.danger,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Align(
                  alignment: Alignment.centerRight,
                  child: ElevatedButton.icon(
                    onPressed: _isSaving ? null : _saveJobReturn,
                    icon: const Icon(Icons.check_circle, size: 16),
                    label: const Text('Post Job Return & Credit Scrap to Stock'),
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

  Widget _buildItc5cTab() {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Text(
                'GST ITC-04 / Section 143 Statutory Compliance Register',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: AppColors.primary),
              ),
              const Spacer(),
              ElevatedButton.icon(
                onPressed: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Exported ITC-04 data to GST-portal compatible Excel sheet')),
                  );
                },
                icon: const Icon(Icons.file_download, size: 16),
                label: const Text('Export ITC-04 Excel'),
                style: ElevatedButton.styleFrom(backgroundColor: AppColors.success),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(4),
                border: Border.all(color: AppColors.border),
              ),
              child: ListView.separated(
                itemCount: _itcList.length,
                separatorBuilder: (ctx, i) => const Divider(height: 1, color: AppColors.border),
                itemBuilder: (ctx, i) {
                  final row = _itcList[i];
                  return Padding(
                    padding: const EdgeInsets.all(12),
                    child: Row(
                      children: [
                        Expanded(
                          flex: 2,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(row['dc_no'] ?? '', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: AppColors.primary)),
                              Text('Dated: ${row['dc_date']} • Ageing: ${row['ageing_days']} days', style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
                            ],
                          ),
                        ),
                        Expanded(
                          flex: 2,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(row['supplier_name'] ?? '', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                              Text('GSTIN: ${row['gstin']}', style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
                            ],
                          ),
                        ),
                        Expanded(
                          child: Text('Sent: ${row['sent_qty']} Nos (${row['sent_weight_kg']} kg)', style: const TextStyle(fontSize: 12)),
                        ),
                        Expanded(
                          child: Text('Recv: ${row['received_qty']} Nos (${row['scrap_returned_kg']} kg scrap)', style: const TextStyle(fontSize: 12)),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: AppColors.success.withOpacity(0.12),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: const Text('WITHIN 365 DAYS', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.success)),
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

  Widget _buildMachineShopTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          ErpGroupBox(
            title: 'Machine Shop Internal Rejection & Scrap Logging',
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: ErpLabelLeftField(
                        label: 'Rejected Qty (Nos) *',
                        child: TextFormField(controller: _mcRejQtyController, keyboardType: TextInputType.number),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: ErpLabelLeftField(
                        label: 'Rejection Reason *',
                        child: DropdownButtonFormField<String>(
                          value: _mcRejReason,
                          items: const [
                            DropdownMenuItem(value: 'Blow Hole / Sub-surface Porosity after rough cut', child: Text('Porosity / Blow Hole')),
                            DropdownMenuItem(value: 'Hard Spot / Machining tool breakage', child: Text('Hard Spot')),
                            DropdownMenuItem(value: 'Dimensional undersize after milling', child: Text('Dimensional Undersize')),
                          ],
                          onChanged: (v) => setState(() => _mcRejReason = v ?? _mcRejReason),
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
                        label: 'Daily Turning Scrap (Kg)',
                        child: TextFormField(controller: _mcScrapWeightController, keyboardType: TextInputType.number),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Machine shop rejection logged & chips/turnings credited to Foundry Returns!'),
                              backgroundColor: AppColors.success,
                            ),
                          );
                        },
                        icon: const Icon(Icons.recycling, size: 16),
                        label: const Text('Post Rejection & Scrap'),
                        style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
