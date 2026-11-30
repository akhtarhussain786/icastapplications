import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/constants/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../models/master_config_model.dart';
import '../../providers/master_provider.dart';

class GenericMasterPage extends ConsumerStatefulWidget {
  final String masterKey;

  const GenericMasterPage({
    super.key,
    required this.masterKey,
  });

  @override
  ConsumerState<GenericMasterPage> createState() => _GenericMasterPageState();
}

class _GenericMasterPageState extends ConsumerState<GenericMasterPage> {
  final _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _openFormDialog([Map<String, dynamic>? initialData]) {
    final state = ref.read(masterProviderFamily(widget.masterKey));
    if (state.definition == null) return;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => _MasterFormDialog(
        masterKey: widget.masterKey,
        definition: state.definition!,
        initialData: initialData,
      ),
    );
  }

  void _confirmDelete(String id, String displayName) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Confirm Deletion', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
        content: Text('Are you sure you want to delete "$displayName"? This action cannot be undone.'),
        actions: [
          OutlinedButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () {
              Navigator.of(ctx).pop();
              ref.read(masterProviderFamily(widget.masterKey).notifier).deleteRecord(id);
            },
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(masterProviderFamily(widget.masterKey));
    final def = state.definition;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Top Toolbar
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(4),
                border: Border.all(color: AppColors.border),
              ),
              child: Row(
                children: [
                  Icon(Icons.settings_applications, color: AppColors.primary, size: 22),
                  const SizedBox(width: 8),
                  Text(
                    def?.title ?? 'Master Engine',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: AppColors.primary,
                    ),
                  ),
                  if (def != null) ...[
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceMuted,
                        border: Border.all(color: AppColors.border),
                        borderRadius: BorderRadius.circular(3),
                      ),
                      child: Text(
                        def.category,
                        style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: AppColors.steel),
                      ),
                    ),
                  ],
                  const Spacer(),

                  // Search Field
                  SizedBox(
                    width: 240,
                    height: 32,
                    child: TextField(
                      controller: _searchController,
                      style: const TextStyle(fontSize: 12),
                      onSubmitted: (q) {
                        ref.read(masterProviderFamily(widget.masterKey).notifier).loadDefinitionAndData(
                              page: 1,
                              search: q,
                            );
                      },
                      decoration: InputDecoration(
                        hintText: 'Search code, name...',
                        prefixIcon: const Icon(Icons.search, size: 16),
                        suffixIcon: _searchController.text.isNotEmpty
                            ? IconButton(
                                icon: const Icon(Icons.clear, size: 14),
                                onPressed: () {
                                  _searchController.clear();
                                  ref.read(masterProviderFamily(widget.masterKey).notifier).loadDefinitionAndData(page: 1);
                                },
                              )
                            : null,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),

                  // Refresh Button
                  OutlinedButton.icon(
                    icon: const Icon(Icons.refresh, size: 16),
                    label: const Text('Refresh'),
                    onPressed: () {
                      ref.read(masterProviderFamily(widget.masterKey).notifier).loadDefinitionAndData(
                            page: state.page,
                            search: _searchController.text,
                          );
                    },
                  ),
                  const SizedBox(width: 8),

                  // Add New Record Button
                  ElevatedButton.icon(
                    icon: const Icon(Icons.add, size: 16),
                    label: Text('+ New ${def?.singularName ?? 'Record'}'),
                    onPressed: () => _openFormDialog(),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),

            // Error Banner if any
            if (state.errorMessage != null) ...[
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                margin: const EdgeInsets.only(bottom: 8),
                decoration: BoxDecoration(
                  color: const Color(0xFFFEE2E2),
                  borderRadius: BorderRadius.circular(4),
                  border: Border.all(color: Colors.red.shade300),
                ),
                child: Text(
                  state.errorMessage!,
                  style: const TextStyle(fontSize: 12, color: Colors.red),
                ),
              ),
            ],

            // Data Table Grid
            Expanded(
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(4),
                  border: Border.all(color: AppColors.border),
                ),
                child: state.isLoading && state.items.isEmpty
                    ? const Center(child: CircularProgressIndicator())
                    : def == null
                        ? const Center(child: Text('Loading master definition...'))
                        : _buildDataTable(state, def),
              ),
            ),

            // Pagination Controls Footer
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(4),
                border: Border.all(color: AppColors.border),
              ),
              child: Row(
                children: [
                  Text(
                    'Showing ${state.items.length} of ${state.total} records',
                    style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
                  ),
                  const Spacer(),
                  IconButton(
                    icon: const Icon(Icons.chevron_left, size: 18),
                    onPressed: state.page > 1
                        ? () {
                            ref.read(masterProviderFamily(widget.masterKey).notifier).loadDefinitionAndData(
                                  page: state.page - 1,
                                  search: _searchController.text,
                                );
                          }
                        : null,
                  ),
                  Text(
                    'Page ${state.page} of ${state.totalPages}',
                    style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
                  ),
                  IconButton(
                    icon: const Icon(Icons.chevron_right, size: 18),
                    onPressed: state.page < state.totalPages
                        ? () {
                            ref.read(masterProviderFamily(widget.masterKey).notifier).loadDefinitionAndData(
                                  page: state.page + 1,
                                  search: _searchController.text,
                                );
                          }
                        : null,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDataTable(MasterDataState state, MasterDefinitionModel def) {
    final gridFields = def.fields.where((f) => f.gridVisible).toList();

    if (state.items.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.inbox_outlined, size: 40, color: AppColors.textMuted),
            const SizedBox(height: 8),
            Text(
              'No records found for ${def.title}',
              style: const TextStyle(fontSize: 13, color: AppColors.textMuted),
            ),
          ],
        ),
      );
    }

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: SingleChildScrollView(
        child: DataTable(
          headingRowHeight: 36,
          dataRowMinHeight: 32,
          dataRowMaxHeight: 36,
          headingRowColor: MaterialStateProperty.all(AppColors.surfaceMuted),
          columns: [
            const DataColumn(
              label: Text('Actions', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
            ),
            ...gridFields.map(
              (f) => DataColumn(
                label: Text(f.label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
              ),
            ),
          ],
          rows: state.items.map((row) {
            final rowId = row['id']?.toString() ?? '';
            final displayName = row['name']?.toString() ?? row['code']?.toString() ?? rowId;

            return DataRow(
              cells: [
                DataCell(
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.edit, size: 15, color: Colors.blue),
                        tooltip: 'Edit Record',
                        onPressed: () => _openFormDialog(row),
                      ),
                      IconButton(
                        icon: const Icon(Icons.delete_outline, size: 15, color: Colors.red),
                        tooltip: 'Delete Record',
                        onPressed: () => _confirmDelete(rowId, displayName),
                      ),
                    ],
                  ),
                ),
                ...gridFields.map((f) {
                  final val = row[f.fieldName];
                  String displayVal = '-';
                  if (val != null) {
                    if (f.dataType == 'boolean') {
                      displayVal = val == true ? 'Yes' : 'No';
                    } else {
                      displayVal = val.toString();
                    }
                  }
                  return DataCell(
                    Text(displayVal, style: const TextStyle(fontSize: 12)),
                  );
                }),
              ],
            );
          }).toList(),
        ),
      ),
    );
  }
}

class _MasterFormDialog extends ConsumerStatefulWidget {
  final String masterKey;
  final MasterDefinitionModel definition;
  final Map<String, dynamic>? initialData;

  const _MasterFormDialog({
    required this.masterKey,
    required this.definition,
    this.initialData,
  });

  @override
  ConsumerState<_MasterFormDialog> createState() => _MasterFormDialogState();
}

class _MasterFormDialogState extends ConsumerState<_MasterFormDialog> {
  final _formKey = GlobalKey<FormState>();
  final Map<String, dynamic> _formData = {};
  final Map<String, TextEditingController> _controllers = {};
  final Map<String, List<MasterLookupItem>> _lookupOptions = {};

  @override
  void initState() {
    super.initState();
    for (final field in widget.definition.fields) {
      final initialVal = widget.initialData?[field.fieldName] ?? field.defaultValue;
      _formData[field.fieldName] = initialVal;

      if (['string', 'number', 'textarea'].contains(field.dataType)) {
        _controllers[field.fieldName] = TextEditingController(
          text: initialVal != null ? initialVal.toString() : '',
        );
      }

      if (field.dataType == 'lookup' && field.lookupMasterKey != null) {
        _loadLookup(field.lookupMasterKey!);
      }
    }
  }

  Future<void> _loadLookup(String key) async {
    final list = await ref.read(masterProviderFamily(widget.masterKey).notifier).fetchLookup(key);
    if (mounted) {
      setState(() => _lookupOptions[key] = list);
    }
  }

  @override
  void dispose() {
    for (final c in _controllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _handleSave() async {
    if (!_formKey.currentState!.validate()) return;

    for (final field in widget.definition.fields) {
      if (_controllers.containsKey(field.fieldName)) {
        final text = _controllers[field.fieldName]!.text.trim();
        if (field.dataType == 'number') {
          _formData[field.fieldName] = num.tryParse(text) ?? 0;
        } else {
          _formData[field.fieldName] = text;
        }
      }
    }

    final success = await ref.read(masterProviderFamily(widget.masterKey).notifier).saveRecord(
          _formData,
          id: widget.initialData?['id']?.toString(),
        );

    if (success && mounted) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.initialData != null;
    final title = isEdit ? 'Edit ${widget.definition.singularName}' : 'New ${widget.definition.singularName}';

    return Focus(
      autofocus: true,
      onKeyEvent: (node, event) {
        if (event is KeyDownEvent) {
          if (event.logicalKey == LogicalKeyboardKey.f2) {
            _handleSave();
            return KeyEventResult.handled;
          } else if (event.logicalKey == LogicalKeyboardKey.escape) {
            Navigator.of(context).pop();
            return KeyEventResult.handled;
          }
        }
        return KeyEventResult.ignored;
      },
      child: Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
        child: Container(
          width: 580,
          constraints: const BoxConstraints(maxHeight: 650),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Header
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: const BoxDecoration(
                  color: AppColors.primary,
                  borderRadius: BorderRadius.vertical(top: Radius.circular(6)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.edit_note, color: Colors.white, size: 20),
                    const SizedBox(width: 8),
                    Text(
                      title,
                      style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Colors.white),
                    ),
                    const Spacer(),
                    IconButton(
                      icon: const Icon(Icons.close, color: Colors.white, size: 18),
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ],
                ),
              ),

              // Form Fields Body
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: Form(
                    key: _formKey,
                    child: ErpGroupBox(
                      title: 'General Details',
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: widget.definition.fields.map((f) => _buildFieldWidget(f)).toList(),
                      ),
                    ),
                  ),
                ),
              ),

              // Footer Actions with F2 Save and Esc Close shortcuts
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                decoration: const BoxDecoration(
                  color: AppColors.surfaceMuted,
                  border: Border(top: BorderSide(color: AppColors.borderLight)),
                  borderRadius: BorderRadius.vertical(bottom: Radius.circular(6)),
                ),
                child: Row(
                  children: [
                    const Text('[F2] Save  •  [Esc] Close', style: TextStyle(fontSize: 11, color: AppColors.textMuted)),
                    const Spacer(),
                    OutlinedButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: const Text('Cancel (Esc)'),
                    ),
                    const SizedBox(width: 8),
                    ElevatedButton(
                      onPressed: _handleSave,
                      child: Text(isEdit ? 'Update (F2)' : 'Save (F2)'),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFieldWidget(MasterFieldModel field) {
    Widget inputWidget;

    if (field.dataType == 'boolean') {
      inputWidget = Align(
        alignment: Alignment.centerLeft,
        child: Switch(
          value: _formData[field.fieldName] == true,
          onChanged: (val) => setState(() => _formData[field.fieldName] = val),
        ),
      );
    } else if (field.dataType == 'lookup' && field.lookupMasterKey != null) {
      final options = _lookupOptions[field.lookupMasterKey] ?? [];
      inputWidget = Row(
        children: [
          Expanded(
            child: DropdownButtonFormField<String>(
              value: _formData[field.fieldName]?.toString(),
              isExpanded: true,
              decoration: const InputDecoration(),
              items: options.map((opt) {
                return DropdownMenuItem(
                  value: opt.id,
                  child: Text('${opt.name} (${opt.code})', style: const TextStyle(fontSize: 12)),
                );
              }).toList(),
              onChanged: (val) => setState(() => _formData[field.fieldName] = val),
              validator: field.isRequired
                  ? (v) => v == null || v.isEmpty ? '${field.label} is required' : null
                  : null,
            ),
          ),
          const SizedBox(width: 6),
          IconButton(
            icon: const Icon(Icons.add_circle_outline, size: 18, color: AppColors.primary),
            tooltip: 'Quick Add ${field.label}',
            onPressed: () {
              // Open quick-add dialog for lookup master
            },
          ),
        ],
      );
    } else if (field.dataType == 'select' && field.selectOptions != null) {
      inputWidget = DropdownButtonFormField<dynamic>(
        value: _formData[field.fieldName],
        isExpanded: true,
        items: field.selectOptions!.map((opt) {
          return DropdownMenuItem(
            value: opt['value'],
            child: Text(opt['label']?.toString() ?? '', style: const TextStyle(fontSize: 12)),
          );
        }).toList(),
        onChanged: (val) => setState(() => _formData[field.fieldName] = val),
        validator: field.isRequired
            ? (v) => v == null ? '${field.label} is required' : null
            : null,
      );
    } else {
      inputWidget = TextFormField(
        controller: _controllers[field.fieldName],
        keyboardType: field.dataType == 'number' ? TextInputType.number : TextInputType.text,
        maxLines: field.dataType == 'textarea' ? 3 : 1,
        style: const TextStyle(fontSize: 12),
        decoration: InputDecoration(
          hintText: 'Enter ${field.label.toLowerCase()}',
        ),
        validator: (val) {
          if (field.isRequired && (val == null || val.trim().isEmpty)) {
            return '${field.label} is required';
          }
          return null;
        },
      );
    }

    return ErpLabelLeftField(
      label: field.label,
      isRequired: field.isRequired,
      field: inputWidget,
    );
  }
}
