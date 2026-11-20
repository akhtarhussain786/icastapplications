import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/constants/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/network/api_client.dart';
import '../../providers/auth_provider.dart';
import '../../providers/tab_workspace_provider.dart';

class EmployeeMasterPage extends ConsumerStatefulWidget {
  final String? employeeId;

  const EmployeeMasterPage({super.key, this.employeeId});

  @override
  ConsumerState<EmployeeMasterPage> createState() => _EmployeeMasterPageState();
}

class _EmployeeMasterPageState extends ConsumerState<EmployeeMasterPage>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final _formKey = GlobalKey<FormState>();

  // General Details Controllers
  final _codeController = TextEditingController(text: 'EMP-0101');
  final _firstNameController = TextEditingController();
  final _lastNameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _designationController = TextEditingController();
  final _panController = TextEditingController();
  final _aadhaarController = TextEditingController();
  final _bankAccountController = TextEditingController();
  final _bankIfscController = TextEditingController();
  final _addressController = TextEditingController();

  // Employment Details
  String _payrollType = 'Company'; // 'Company', 'Contractor', 'Employee of contractor'
  final _contractorNameController = TextEditingController();
  DateTime _joiningDate = DateTime.now();
  final Set<String> _selectedDepartmentIds = {};
  String? _payrunDeptId;
  String? _shiftId;
  String? _holidayTemplateId;

  // Options
  List<Map<String, dynamic>> _departments = [];
  List<Map<String, dynamic>> _shifts = [];
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _loadOptions();
  }

  Future<void> _loadOptions() async {
    setState(() => _isLoading = true);
    final api = ApiClient();
    try {
      final deptRes = await api.dio.get('/org/departments');
      final shiftRes = await api.dio.get('/org/shifts');

      if (mounted) {
        setState(() {
          _departments = List<Map<String, dynamic>>.from(deptRes.data['data'] ?? []);
          _shifts = List<Map<String, dynamic>>.from(shiftRes.data['data'] ?? []);
          if (_departments.isNotEmpty) _payrunDeptId = _departments.first['id'];
          if (_shifts.isNotEmpty) _shiftId = _shifts.first['id'];
          _isLoading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _showQuickAddShiftDialog() {
    final codeCtrl = TextEditingController();
    final nameCtrl = TextEditingController();
    TimeOfDay startTime = const TimeOfDay(hour: 6, minute: 0);
    TimeOfDay endTime = const TimeOfDay(hour: 14, minute: 30);

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Quick Add Shift', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: codeCtrl, decoration: const InputDecoration(labelText: 'Shift Code (e.g. SHIFT-D)')),
            const SizedBox(height: 8),
            TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'Shift Name')),
          ],
        ),
        actions: [
          OutlinedButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () {
              if (codeCtrl.text.isNotEmpty) {
                setState(() {
                  _shifts.add({
                    'id': 'shift-temp-${DateTime.now().millisecondsSinceEpoch}',
                    'code': codeCtrl.text,
                    'name': nameCtrl.text.isNotEmpty ? nameCtrl.text : codeCtrl.text,
                  });
                  _shiftId = _shifts.last['id'];
                });
                Navigator.of(ctx).pop();
              }
            },
            child: const Text('Add Shift'),
          ),
        ],
      ),
    );
  }

  Future<void> _handleSave() async {
    if (!_formKey.currentState!.validate()) return;

    final payload = {
      'code': _codeController.text.trim(),
      'first_name': _firstNameController.text.trim(),
      'last_name': _lastNameController.text.trim(),
      'email': _emailController.text.trim(),
      'phone': _phoneController.text.trim(),
      'designation': _designationController.text.trim(),
      'pan': _panController.text.trim(),
      'aadhaar': _aadhaarController.text.trim(),
      'bank_account_no': _bankAccountController.text.trim(),
      'bank_ifsc': _bankIfscController.text.trim(),
      'address': _addressController.text.trim(),
      'payroll_type': _payrollType,
      'contractor_name': _contractorNameController.text.trim(),
      'joining_date': _joiningDate.toIso8601String().split('T').first,
      'payrun_dept_id': _payrunDeptId,
      'shift_id': _shiftId,
      'department_ids': _selectedDepartmentIds.toList(),
    };

    final api = ApiClient();
    try {
      await api.dio.post('/masters/data/employee', data: payload);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Employee Master record saved!'), backgroundColor: Colors.green),
        );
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
    _codeController.dispose();
    _firstNameController.dispose();
    _lastNameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _designationController.dispose();
    _panController.dispose();
    _aadhaarController.dispose();
    _bankAccountController.dispose();
    _bankIfscController.dispose();
    _addressController.dispose();
    _contractorNameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Focus(
      autofocus: true,
      onKeyEvent: (node, event) {
        if (event is KeyDownEvent) {
          if (event.logicalKey == LogicalKeyboardKey.f2) {
            _handleSave();
            return KeyEventResult.handled;
          } else if (event.logicalKey == LogicalKeyboardKey.escape) {
            ref.read(tabWorkspaceProvider.notifier).closeTab('MST_EMPLOYEE');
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
              // Header Toolbar
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: const BoxDecoration(
                  color: Colors.white,
                  border: Border(bottom: BorderSide(color: AppColors.border)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.badge, color: AppColors.primary, size: 22),
                    const SizedBox(width: 8),
                    const Text(
                      'Employee Master (HR & Payroll)',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.primary),
                    ),
                    const Spacer(),
                    OutlinedButton(
                      onPressed: () => ref.read(tabWorkspaceProvider.notifier).closeTab('MST_EMPLOYEE'),
                      child: const Text('Close (Esc)'),
                    ),
                    const SizedBox(width: 8),
                    ElevatedButton.icon(
                      icon: const Icon(Icons.save, size: 16),
                      label: const Text('Save Employee (F2)'),
                      onPressed: _handleSave,
                    ),
                  ],
                ),
              ),

              // Tabs
              Container(
                margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                color: Colors.white,
                child: TabBar(
                  controller: _tabController,
                  labelColor: AppColors.primary,
                  unselectedLabelColor: AppColors.textSecondary,
                  indicatorColor: AppColors.accent,
                  indicatorWeight: 3,
                  labelStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                  tabs: const [
                    Tab(icon: Icon(Icons.person, size: 16), text: 'General Details'),
                    Tab(icon: Icon(Icons.work_history, size: 16), text: 'Employment Details'),
                    Tab(icon: Icon(Icons.attach_file, size: 16), text: 'Ref. Doc (Documents)'),
                  ],
                ),
              ),

              // Tab View
              Expanded(
                child: Container(
                  margin: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    border: Border.all(color: AppColors.border),
                  ),
                  child: TabBarView(
                    controller: _tabController,
                    children: [
                      _buildGeneralDetailsTab(),
                      _buildEmploymentDetailsTab(),
                      _buildRefDocTab(),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildGeneralDetailsTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          ErpGroupBox(
            title: 'Personal & Contact Information',
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: ErpLabelLeftField(
                        label: 'Employee Code',
                        isRequired: true,
                        field: TextFormField(
                          controller: _codeController,
                          validator: (v) => v!.isEmpty ? 'Code required' : null,
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: ErpLabelLeftField(
                        label: 'Designation',
                        isRequired: true,
                        field: TextFormField(
                          controller: _designationController,
                          validator: (v) => v!.isEmpty ? 'Designation required' : null,
                        ),
                      ),
                    ),
                  ],
                ),
                Row(
                  children: [
                    Expanded(
                      child: ErpLabelLeftField(
                        label: 'First Name',
                        isRequired: true,
                        field: TextFormField(
                          controller: _firstNameController,
                          validator: (v) => v!.isEmpty ? 'First name required' : null,
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: ErpLabelLeftField(
                        label: 'Last Name',
                        field: TextFormField(controller: _lastNameController),
                      ),
                    ),
                  ],
                ),
                Row(
                  children: [
                    Expanded(
                      child: ErpLabelLeftField(
                        label: 'Email Address',
                        field: TextFormField(controller: _emailController),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: ErpLabelLeftField(
                        label: 'Phone / Mobile',
                        isRequired: true,
                        field: TextFormField(
                          controller: _phoneController,
                          validator: (v) => v!.isEmpty ? 'Phone required' : null,
                        ),
                      ),
                    ),
                  ],
                ),
                ErpLabelLeftField(
                  label: 'Residential Address',
                  field: TextFormField(
                    controller: _addressController,
                    maxLines: 2,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          ErpGroupBox(
            title: 'Statutory & Banking Details',
            child: Row(
              children: [
                Expanded(
                  child: ErpLabelLeftField(
                    label: 'PAN Card No',
                    field: TextFormField(controller: _panController),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: ErpLabelLeftField(
                    label: 'Aadhaar Card No',
                    field: TextFormField(controller: _aadhaarController),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: ErpLabelLeftField(
                    label: 'Bank Account No',
                    field: TextFormField(controller: _bankAccountController),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: ErpLabelLeftField(
                    label: 'Bank IFSC Code',
                    field: TextFormField(controller: _bankIfscController),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmploymentDetailsTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          ErpGroupBox(
            title: 'Employment Classification & Setup',
            child: Column(
              children: [
                Row(
                  children: [
                    // Payroll Type
                    Expanded(
                      child: ErpLabelLeftField(
                        label: 'Payroll Type',
                        isRequired: true,
                        field: DropdownButtonFormField<String>(
                          value: _payrollType,
                          items: const [
                            DropdownMenuItem(value: 'Company', child: Text('Company (On Roll)')),
                            DropdownMenuItem(value: 'Contractor', child: Text('Contractor (Vendor)')),
                            DropdownMenuItem(value: 'Employee of contractor', child: Text('Employee of contractor (Labor)')),
                          ],
                          onChanged: (v) => setState(() => _payrollType = v!),
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),

                    // Contractor Name if applicable
                    if (_payrollType != 'Company') ...[
                      Expanded(
                        child: ErpLabelLeftField(
                          label: 'Contractor Name',
                          isRequired: true,
                          field: TextFormField(
                            controller: _contractorNameController,
                            validator: (v) => v!.isEmpty ? 'Contractor name required' : null,
                          ),
                        ),
                      ),
                      const SizedBox(width: 16),
                    ],

                    // Joining Date
                    Expanded(
                      child: ErpLabelLeftField(
                        label: 'Joining Date',
                        isRequired: true,
                        field: InkWell(
                          onTap: () async {
                            final picked = await showDatePicker(
                              context: context,
                              initialDate: _joiningDate,
                              firstDate: DateTime(2000),
                              lastDate: DateTime(2035),
                            );
                            if (picked != null) setState(() => _joiningDate = picked);
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                            decoration: BoxDecoration(
                              border: Border.all(color: AppColors.border),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Row(
                              children: [
                                const Icon(Icons.calendar_today, size: 14, color: AppColors.steel),
                                const SizedBox(width: 8),
                                Text('${_joiningDate.year}-${_joiningDate.month.toString().padLeft(2, '0')}-${_joiningDate.day.toString().padLeft(2, '0')}'),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                // Payrun Department & Shift with Quick-Add
                Row(
                  children: [
                    Expanded(
                      child: ErpLabelLeftField(
                        label: 'Payrun Department',
                        isRequired: true,
                        field: DropdownButtonFormField<String>(
                          value: _payrunDeptId,
                          isExpanded: true,
                          items: _departments.map((d) {
                            return DropdownMenuItem<String>(
                              value: d['id'].toString(),
                              child: Text('${d['name']} (${d['code']})', style: const TextStyle(fontSize: 12)),
                            );
                          }).toList(),
                          onChanged: (v) => setState(() => _payrunDeptId = v),
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),

                    Expanded(
                      child: Row(
                        children: [
                          Expanded(
                            child: ErpLabelLeftField(
                              label: 'Assigned Shift',
                              isRequired: true,
                              field: DropdownButtonFormField<String>(
                                value: _shiftId,
                                isExpanded: true,
                                items: _shifts.map((s) {
                                  return DropdownMenuItem<String>(
                                    value: s['id'].toString(),
                                    child: Text('${s['name']} (${s['code']})', style: const TextStyle(fontSize: 12)),
                                  );
                                }).toList(),
                                onChanged: (v) => setState(() => _shiftId = v),
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          IconButton(
                            icon: const Icon(Icons.add_circle, color: AppColors.accent, size: 22),
                            tooltip: 'Quick-Add Shift',
                            onPressed: _showQuickAddShiftDialog,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Department Multi-Select Box
          ErpGroupBox(
            title: 'Department Multi-Select (Authorized Operating Areas)',
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _departments.map((d) {
                final dId = d['id'].toString();
                final isSelected = _selectedDepartmentIds.contains(dId);

                return FilterChip(
                  label: Text('${d['name']} [${d['code']}]'),
                  selected: isSelected,
                  selectedColor: AppColors.primary.withOpacity(0.15),
                  checkmarkColor: AppColors.primary,
                  onSelected: (val) {
                    setState(() {
                      if (val) {
                        _selectedDepartmentIds.add(dId);
                      } else {
                        _selectedDepartmentIds.remove(dId);
                      }
                    });
                  },
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRefDocTab() {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(12),
          color: AppColors.surfaceMuted,
          child: Row(
            children: [
              ElevatedButton.icon(
                icon: const Icon(Icons.upload_file, size: 16),
                label: const Text('Upload Employee Attachment'),
                onPressed: () {},
              ),
              const Spacer(),
              const Text('Accepts PDF, JPG, PNG up to 10MB', style: TextStyle(fontSize: 11, color: AppColors.textMuted)),
            ],
          ),
        ),
        const Expanded(
          child: Center(
            child: Text('No documents attached yet.', style: TextStyle(fontSize: 12, color: AppColors.textMuted)),
          ),
        ),
      ],
    );
  }
}
