import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/constants/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/network/api_client.dart';

class OptionsManagementPage extends ConsumerStatefulWidget {
  const OptionsManagementPage({super.key});

  @override
  ConsumerState<OptionsManagementPage> createState() => _OptionsManagementPageState();
}

class _OptionsManagementPageState extends ConsumerState<OptionsManagementPage>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  final List<Map<String, dynamic>> _users = [
    {'username': 'admin', 'email': 'admin@apexcastings.com', 'name': 'System Administrator', 'role': 'SUPER_ADMIN', 'status': 'ACTIVE'},
    {'username': 'qc_head', 'email': 'qc@apexcastings.com', 'name': 'Lab & QC Incharge', 'role': 'QC_HEAD', 'status': 'ACTIVE'},
    {'username': 'prod_sup', 'email': 'prod@apexcastings.com', 'name': 'Melting Supervisor', 'role': 'PROD_SUPERVISOR', 'status': 'ACTIVE'},
    {'username': 'stores_mgr', 'email': 'stores@apexcastings.com', 'name': 'Stores Manager', 'role': 'STORES_INCHARGE', 'status': 'ACTIVE'},
  ];

  final List<Map<String, dynamic>> _permissions = [
    {'module': 'Masters', 'can_view': true, 'can_add': true, 'can_edit': true, 'can_delete': false, 'can_print': true},
    {'module': 'Purchase', 'can_view': true, 'can_add': true, 'can_edit': true, 'can_delete': false, 'can_print': true},
    {'module': 'Stores', 'can_view': true, 'can_add': true, 'can_edit': true, 'can_delete': false, 'can_print': true},
    {'module': 'Production', 'can_view': true, 'can_add': true, 'can_edit': true, 'can_delete': false, 'can_print': true},
    {'module': 'Quality Control (QC)', 'can_view': true, 'can_add': true, 'can_edit': true, 'can_delete': false, 'can_print': true},
    {'module': 'Sales & Dispatch', 'can_view': true, 'can_add': true, 'can_edit': true, 'can_delete': false, 'can_print': true},
    {'module': 'Options & Admin', 'can_view': false, 'can_add': false, 'can_edit': false, 'can_delete': false, 'can_print': false},
  ];

  final List<Map<String, dynamic>> _series = [
    {'doc_type': 'Purchase Order (PUR_PO)', 'prefix': 'PO/26-27/', 'padding': 5, 'separator': '/', 'next': 42},
    {'doc_type': 'Material Inward GRN (STR_GRN)', 'prefix': 'GRN/26-27/', 'padding': 5, 'separator': '/', 'next': 158},
    {'doc_type': 'Melting Heat Entry (PRD_MELT)', 'prefix': 'HEAT-2026-', 'padding': 3, 'separator': '-', 'next': 90},
    {'doc_type': 'Sales Tax Invoice (SAL_INV)', 'prefix': 'INV/26-27/', 'padding': 5, 'separator': '/', 'next': 89},
    {'doc_type': 'Test Certificate (QC_TC)', 'prefix': 'TC/26-27/', 'padding': 5, 'separator': '/', 'next': 143},
    {'doc_type': 'Job Out Challan (JW_OUT)', 'prefix': 'JW-DC-2026-', 'padding': 4, 'separator': '-', 'next': 43},
  ];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  void _addUserDialog() {
    final userCtrl = TextEditingController();
    final emailCtrl = TextEditingController();
    final nameCtrl = TextEditingController();
    String role = 'USER';

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Create New ERP User', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold)),
        content: SizedBox(
          width: 400,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ErpLabelLeftField(label: 'Username *', child: TextFormField(controller: userCtrl)),
              const SizedBox(height: 8),
              ErpLabelLeftField(label: 'Email Address *', child: TextFormField(controller: emailCtrl)),
              const SizedBox(height: 8),
              ErpLabelLeftField(label: 'Full Name *', child: TextFormField(controller: nameCtrl)),
              const SizedBox(height: 8),
              ErpLabelLeftField(
                label: 'Assigned Role',
                child: DropdownButtonFormField<String>(
                  value: role,
                  items: const [
                    DropdownMenuItem(value: 'USER', child: Text('Standard User')),
                    DropdownMenuItem(value: 'QC_HEAD', child: Text('QC Lab Head')),
                    DropdownMenuItem(value: 'STORES_INCHARGE', child: Text('Stores Manager')),
                    DropdownMenuItem(value: 'SUPER_ADMIN', child: Text('Administrator')),
                  ],
                  onChanged: (v) => role = v ?? role,
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () {
              if (userCtrl.text.isNotEmpty) {
                setState(() {
                  _users.add({
                    'username': userCtrl.text,
                    'email': emailCtrl.text,
                    'name': nameCtrl.text,
                    'role': role,
                    'status': 'ACTIVE',
                  });
                });
              }
              Navigator.pop(ctx);
            },
            child: const Text('Create User'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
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
                const Icon(Icons.tune, color: AppColors.primary, size: 22),
                const SizedBox(width: 8),
                const Text(
                  'System Options & Administration Control Panel',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.primary),
                ),
                const Spacer(),
                ElevatedButton.icon(
                  onPressed: _addUserDialog,
                  icon: const Icon(Icons.person_add, size: 16),
                  label: const Text('Add User'),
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
                Tab(icon: Icon(Icons.manage_accounts, size: 16), text: 'User Management'),
                Tab(icon: Icon(Icons.admin_panel_settings, size: 16), text: 'Role Permissions Matrix'),
                Tab(icon: Icon(Icons.format_list_numbered, size: 16), text: 'Number Series Settings'),
                Tab(icon: Icon(Icons.backup, size: 16), text: 'Database Backup & Restore'),
              ],
            ),
          ),

          // Tab Views
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                _buildUsersTab(),
                _buildPermissionsTab(),
                _buildSeriesTab(),
                _buildBackupTab(),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildUsersTab() {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(4),
          border: Border.all(color: AppColors.border),
        ),
        child: ListView.separated(
          itemCount: _users.length,
          separatorBuilder: (ctx, i) => const Divider(height: 1, color: AppColors.border),
          itemBuilder: (ctx, i) {
            final u = _users[i];
            return Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  CircleAvatar(
                    backgroundColor: AppColors.primary.withOpacity(0.1),
                    child: Text(u['username'][0].toUpperCase(), style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.primary)),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    flex: 2,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(u['name'], style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                        Text('${u['username']} • ${u['email']}', style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
                      ],
                    ),
                  ),
                  Expanded(
                    child: Text(u['role'], style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 12)),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(color: AppColors.success.withOpacity(0.12), borderRadius: BorderRadius.circular(4)),
                    child: Text(u['status'], style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.success)),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildPermissionsTab() {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          Row(
            children: [
              const Text('Active Role: QC Head & Laboratory Incharge', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: AppColors.primary)),
              const Spacer(),
              ElevatedButton.icon(
                onPressed: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Permissions matrix committed successfully!'), backgroundColor: AppColors.success),
                  );
                },
                icon: const Icon(Icons.save, size: 16),
                label: const Text('Save Permissions'),
                style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Expanded(
            child: Container(
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(4), border: Border.all(color: AppColors.border)),
              child: ListView.separated(
                itemCount: _permissions.length,
                separatorBuilder: (ctx, i) => const Divider(height: 1, color: AppColors.border),
                itemBuilder: (ctx, i) {
                  final p = _permissions[i];
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    child: Row(
                      children: [
                        Expanded(flex: 3, child: Text(p['module'], style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13))),
                        _permCheckbox('View', p['can_view'], (v) => setState(() => p['can_view'] = v)),
                        _permCheckbox('Add', p['can_add'], (v) => setState(() => p['can_add'] = v)),
                        _permCheckbox('Edit', p['can_edit'], (v) => setState(() => p['can_edit'] = v)),
                        _permCheckbox('Delete', p['can_delete'], (v) => setState(() => p['can_delete'] = v)),
                        _permCheckbox('Print', p['can_print'], (v) => setState(() => p['can_print'] = v)),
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

  Widget _permCheckbox(String label, bool val, Function(bool) onChanged) {
    return Expanded(
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Checkbox(
            value: val,
            onChanged: (v) => onChanged(v ?? false),
            activeColor: AppColors.primary,
          ),
          Text(label, style: const TextStyle(fontSize: 12)),
        ],
      ),
    );
  }

  Widget _buildSeriesTab() {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Container(
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(4), border: Border.all(color: AppColors.border)),
        child: ListView.separated(
          itemCount: _series.length,
          separatorBuilder: (ctx, i) => const Divider(height: 1, color: AppColors.border),
          itemBuilder: (ctx, i) {
            final s = _series[i];
            return Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  const Icon(Icons.format_list_numbered, color: AppColors.primary, size: 20),
                  const SizedBox(width: 12),
                  Expanded(
                    flex: 3,
                    child: Text(s['doc_type'], style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                  ),
                  Expanded(
                    flex: 2,
                    child: Text('Prefix: ${s['prefix']}', style: const TextStyle(fontSize: 12)),
                  ),
                  Expanded(
                    child: Text('Padding: ${s['padding']} zeros', style: const TextStyle(fontSize: 12)),
                  ),
                  Expanded(
                    child: Text('Next: ${s['next']}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: AppColors.primary)),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildBackupTab() {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ErpGroupBox(
            title: 'Automated & On-Demand Database Backup',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Antigravity FoundryERP PostgreSQL database automated hot backups run daily at 02:00 AM UTC. You can trigger an on-demand encrypted snapshot at any time.',
                  style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
                ),
                const SizedBox(height: 16),
                ElevatedButton.icon(
                  onPressed: () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Database snapshot completed: foundry_erp_backup.sql.gz'), backgroundColor: AppColors.success),
                    );
                  },
                  icon: const Icon(Icons.cloud_upload, size: 16),
                  label: const Text('Take Instant Snapshot Now'),
                  style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
