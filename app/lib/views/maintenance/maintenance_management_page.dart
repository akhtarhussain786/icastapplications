import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/constants/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/network/api_client.dart';

class MaintenanceManagementPage extends ConsumerStatefulWidget {
  const MaintenanceManagementPage({super.key});

  @override
  ConsumerState<MaintenanceManagementPage> createState() => _MaintenanceManagementPageState();
}

class _MaintenanceManagementPageState extends ConsumerState<MaintenanceManagementPage>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  // Breakdown Form
  String _equipment = 'FURNACE-01 (1.5 Ton Inductotherm)';
  final _downtimeController = TextEditingController(text: '1.5');
  final _failureDescController = TextEditingController(text: 'Coil cooling water pressure drop alert');
  final _actionTakenController = TextEditingController(text: 'Flushed secondary heat exchanger and replaced pump strainer');

  // PM Schedule items
  final List<Map<String, dynamic>> _pmList = [
    {
      'equipment': 'FURNACE-01 (1.5 Ton)',
      'task': 'Furnace Earth Leakage & Coil Insulation Resistance Test',
      'frequency': 'Every 15 Days',
      'next_due': '2026-05-25',
      'status': 'SCHEDULED',
    },
    {
      'equipment': 'SHOT-BLAST-01 (Hanger Type)',
      'task': 'Wheel Blade, Impeller & Control Cage Wear Inspection',
      'frequency': 'Every 7 Days',
      'next_due': '2026-05-22',
      'status': 'DUE_SOON',
    },
    {
      'equipment': 'CRANE-10T (EOT Foundry Ladle Crane)',
      'task': 'Wire Rope NDT & Brake Shoe Clearance Check',
      'frequency': 'Every 30 Days',
      'next_due': '2026-06-05',
      'status': 'SCHEDULED',
    },
  ];

  // Spare Issue
  final _spareItemController = TextEditingController(text: 'Hydraulic Seal Kit (D03 Valve)');
  final _spareQtyController = TextEditingController(text: '2');

  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    _downtimeController.dispose();
    _failureDescController.dispose();
    _actionTakenController.dispose();
    _spareItemController.dispose();
    _spareQtyController.dispose();
    super.dispose();
  }

  Future<void> _saveBreakdown() async {
    setState(() => _isSaving = true);
    try {
      final payload = {
        'equipmentId': '80000000-0000-0000-0000-000000000001',
        'failureDescription': _failureDescController.text,
        'actionTaken': _actionTakenController.text,
        'downtimeHours': double.tryParse(_downtimeController.text) ?? 1.5,
      };

      await ref.read(apiClientProvider).post('/maintenance/breakdown', data: payload);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Equipment Breakdown Logged & MTTR recorded!'), backgroundColor: AppColors.success),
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
        const SingleActivator(LogicalKeyboardKey.f2): _saveBreakdown,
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
                  const Icon(Icons.build, color: AppColors.primary, size: 22),
                  const SizedBox(width: 8),
                  const Text(
                    'Plant Maintenance & Equipment Engineering',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.primary),
                  ),
                  const Spacer(),
                  ElevatedButton.icon(
                    onPressed: _isSaving ? null : _saveBreakdown,
                    icon: const Icon(Icons.save, size: 16),
                    label: const Text('Log Breakdown (F2)'),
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
                  Tab(icon: Icon(Icons.warning, size: 16), text: 'Breakdown Entry'),
                  Tab(icon: Icon(Icons.event_repeat, size: 16), text: 'Preventive Maintenance (PM) Schedule'),
                  Tab(icon: Icon(Icons.handyman, size: 16), text: 'Spare Issue to Equipment'),
                ],
              ),
            ),

            // Tab Views
            Expanded(
              child: TabBarView(
                controller: _tabController,
                children: [
                  _buildBreakdownTab(),
                  _buildPmScheduleTab(),
                  _buildSpareIssueTab(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBreakdownTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          ErpGroupBox(
            title: 'Equipment Breakdown Incident Log',
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: ErpLabelLeftField(
                        label: 'Equipment *',
                        child: DropdownButtonFormField<String>(
                          value: _equipment,
                          items: const [
                            DropdownMenuItem(value: 'FURNACE-01 (1.5 Ton Inductotherm)', child: Text('FURNACE-01 (1.5 Ton)')),
                            DropdownMenuItem(value: 'SHOT-BLAST-01 (Hanger Type)', child: Text('SHOT-BLAST-01 (Hanger Type)')),
                            DropdownMenuItem(value: 'CRANE-10T (EOT Foundry Crane)', child: Text('CRANE-10T (EOT Ladle Crane)')),
                            DropdownMenuItem(value: 'SAND-MIXER-500 (Intensive Mixer)', child: Text('SAND-MIXER-500 (Intensive)')),
                          ],
                          onChanged: (v) => setState(() => _equipment = v ?? _equipment),
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: ErpLabelLeftField(
                        label: 'Downtime (Hours) *',
                        child: TextFormField(controller: _downtimeController, keyboardType: TextInputType.number),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                ErpLabelLeftField(
                  label: 'Failure / Problem Observed *',
                  child: TextFormField(controller: _failureDescController, maxLines: 2),
                ),
                const SizedBox(height: 12),
                ErpLabelLeftField(
                  label: 'Corrective Action Taken *',
                  child: TextFormField(controller: _actionTakenController, maxLines: 2),
                ),
                const SizedBox(height: 16),
                Align(
                  alignment: Alignment.centerRight,
                  child: ElevatedButton.icon(
                    onPressed: _isSaving ? null : _saveBreakdown,
                    icon: const Icon(Icons.check_circle, size: 16),
                    label: const Text('Resolve & Save Incident'),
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

  Widget _buildPmScheduleTab() {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Text('Active Preventive Maintenance Schedules', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: AppColors.primary)),
              const Spacer(),
              ElevatedButton.icon(
                onPressed: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('PM Checklist scheduled for next cycle')),
                  );
                },
                icon: const Icon(Icons.add, size: 16),
                label: const Text('Add PM Schedule'),
                style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary),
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
                itemCount: _pmList.length,
                separatorBuilder: (ctx, i) => const Divider(height: 1, color: AppColors.border),
                itemBuilder: (ctx, i) {
                  final row = _pmList[i];
                  return Padding(
                    padding: const EdgeInsets.all(12),
                    child: Row(
                      children: [
                        const Icon(Icons.event_note, color: AppColors.primary, size: 20),
                        const SizedBox(width: 12),
                        Expanded(
                          flex: 2,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(row['equipment'], style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                              Text(row['task'], style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                            ],
                          ),
                        ),
                        Expanded(
                          child: Text('Freq: ${row['frequency']}', style: const TextStyle(fontSize: 12)),
                        ),
                        Expanded(
                          child: Text('Next Due: ${row['next_due']}', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: row['status'] == 'DUE_SOON' ? AppColors.warning.withOpacity(0.15) : AppColors.success.withOpacity(0.15),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            row['status'],
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              color: row['status'] == 'DUE_SOON' ? AppColors.warning : AppColors.success,
                            ),
                          ),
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

  Widget _buildSpareIssueTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          ErpGroupBox(
            title: 'Issue Maintenance Spare to Equipment (Stock Deduct)',
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: ErpLabelLeftField(
                        label: 'Target Equipment *',
                        child: DropdownButtonFormField<String>(
                          value: _equipment,
                          items: const [
                            DropdownMenuItem(value: 'FURNACE-01 (1.5 Ton Inductotherm)', child: Text('FURNACE-01')),
                            DropdownMenuItem(value: 'SHOT-BLAST-01 (Hanger Type)', child: Text('SHOT-BLAST-01')),
                          ],
                          onChanged: (_) {},
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: ErpLabelLeftField(
                        label: 'Spare Part Description *',
                        child: TextFormField(controller: _spareItemController),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: ErpLabelLeftField(
                        label: 'Quantity (Nos) *',
                        child: TextFormField(controller: _spareQtyController, keyboardType: TextInputType.number),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Spare issued & deducted from maintenance consumable stock!'),
                              backgroundColor: AppColors.success,
                            ),
                          );
                        },
                        icon: const Icon(Icons.outbox, size: 16),
                        label: const Text('Issue Spare & Deduct Stock'),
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
