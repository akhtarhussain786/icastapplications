import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/constants/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../models/document_model.dart';
import '../../providers/document_provider.dart';
import '../../providers/tab_workspace_provider.dart';
import 'base_document_form.dart';

class RegisterView extends ConsumerStatefulWidget {
  final String docType;
  final String title;

  const RegisterView({
    super.key,
    required this.docType,
    required this.title,
  });

  @override
  ConsumerState<RegisterView> createState() => _RegisterViewState();
}

class _RegisterViewState extends ConsumerState<RegisterView> {
  final _searchController = TextEditingController();
  String _selectedStatus = 'ALL';
  DateTime? _fromDate;
  DateTime? _toDate;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _applyFilters();
    });
  }

  void _applyFilters({int page = 1}) {
    ref.read(documentProviderFamily(widget.docType).notifier).fetchRegister(
          page: page,
          search: _searchController.text.trim(),
          status: _selectedStatus != 'ALL' ? _selectedStatus : null,
          fromDate: _fromDate?.toIso8601String().split('T').first,
          toDate: _toDate?.toIso8601String().split('T').first,
        );
  }

  void _openDocument([String? documentId]) {
    final title = documentId != null ? 'Edit ${widget.title}' : 'New ${widget.title}';
    final tabId = documentId != null ? '${widget.docType}_$documentId' : '${widget.docType}_new';

    ref.read(tabWorkspaceProvider.notifier).openTab(
          WorkspaceTab(
            id: tabId,
            title: title,
            icon: Icons.edit_document,
            widget: BaseDocumentForm(
              docType: widget.docType,
              title: widget.title,
              documentId: documentId,
            ),
          ),
        );
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(documentProviderFamily(widget.docType));

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Top Action Header
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(4),
                border: Border.all(color: AppColors.border),
              ),
              child: Row(
                children: [
                  const Icon(Icons.table_view, color: AppColors.primary, size: 22),
                  const SizedBox(width: 8),
                  Text(
                    '${widget.title} Register',
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.primary),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceMuted,
                      border: Border.all(color: AppColors.border),
                      borderRadius: BorderRadius.circular(3),
                    ),
                    child: Text(
                      '${state.total} Records',
                      style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: AppColors.steel),
                    ),
                  ),
                  const Spacer(),
                  OutlinedButton.icon(
                    icon: const Icon(Icons.file_download, size: 16),
                    label: const Text('Export Excel'),
                    onPressed: () {},
                  ),
                  const SizedBox(width: 8),
                  OutlinedButton.icon(
                    icon: const Icon(Icons.print, size: 16),
                    label: const Text('Print Register'),
                    onPressed: () {},
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton.icon(
                    icon: const Icon(Icons.add, size: 16),
                    label: Text('+ New ${widget.title}'),
                    onPressed: () => _openDocument(),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),

            // Filter Bar
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(4),
                border: Border.all(color: AppColors.border),
              ),
              child: Row(
                children: [
                  // Status Filter
                  SizedBox(
                    width: 140,
                    height: 32,
                    child: DropdownButtonFormField<String>(
                      value: _selectedStatus,
                      style: const TextStyle(fontSize: 12, color: AppColors.textPrimary),
                      decoration: const InputDecoration(
                        contentPadding: EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                      ),
                      items: const [
                        DropdownMenuItem(value: 'ALL', child: Text('Status: All')),
                        DropdownMenuItem(value: 'DRAFT', child: Text('Draft')),
                        DropdownMenuItem(value: 'APPROVED', child: Text('Approved')),
                        DropdownMenuItem(value: 'PARTIAL', child: Text('Partial')),
                        DropdownMenuItem(value: 'CLOSED', child: Text('Closed')),
                        DropdownMenuItem(value: 'CANCELLED', child: Text('Cancelled')),
                      ],
                      onChanged: (v) {
                        setState(() => _selectedStatus = v ?? 'ALL');
                        _applyFilters();
                      },
                    ),
                  ),
                  const SizedBox(width: 8),

                  // Search Box
                  Expanded(
                    child: SizedBox(
                      height: 32,
                      child: TextField(
                        controller: _searchController,
                        style: const TextStyle(fontSize: 12),
                        onSubmitted: (_) => _applyFilters(),
                        decoration: InputDecoration(
                          hintText: 'Search doc number, party name...',
                          prefixIcon: const Icon(Icons.search, size: 16),
                          suffixIcon: _searchController.text.isNotEmpty
                              ? IconButton(
                                  icon: const Icon(Icons.clear, size: 14),
                                  onPressed: () {
                                    _searchController.clear();
                                    _applyFilters();
                                  },
                                )
                              : null,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),

                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    ),
                    onPressed: () => _applyFilters(),
                    child: const Text('Filter'),
                  ),
                  const SizedBox(width: 6),
                  OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    ),
                    onPressed: () {
                      _searchController.clear();
                      setState(() {
                        _selectedStatus = 'ALL';
                        _fromDate = null;
                        _toDate = null;
                      });
                      _applyFilters();
                    },
                    child: const Text('Reset'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),

            // Register Data Grid
            Expanded(
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(4),
                  border: Border.all(color: AppColors.border),
                ),
                child: state.isLoading && state.registerItems.isEmpty
                    ? const Center(child: CircularProgressIndicator())
                    : state.registerItems.isEmpty
                        ? const Center(
                            child: Text(
                              'No records found matching filters',
                              style: TextStyle(fontSize: 13, color: AppColors.textMuted),
                            ),
                          )
                        : _buildRegisterTable(state.registerItems),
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
                    'Showing ${state.registerItems.length} of ${state.total} records',
                    style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
                  ),
                  const Spacer(),
                  IconButton(
                    icon: const Icon(Icons.chevron_left, size: 18),
                    onPressed: state.page > 1 ? () => _applyFilters(page: state.page - 1) : null,
                  ),
                  Text(
                    'Page ${state.page} of ${state.totalPages}',
                    style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
                  ),
                  IconButton(
                    icon: const Icon(Icons.chevron_right, size: 18),
                    onPressed: state.page < state.totalPages ? () => _applyFilters(page: state.page + 1) : null,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRegisterTable(List<DocumentHeaderModel> items) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: SingleChildScrollView(
        child: DataTable(
          headingRowHeight: 34,
          dataRowMinHeight: 32,
          dataRowMaxHeight: 36,
          headingRowColor: MaterialStateProperty.all(AppColors.surfaceMuted),
          columns: const [
            DataColumn(label: Text('Doc No', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold))),
            DataColumn(label: Text('Date', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold))),
            DataColumn(label: Text('Status', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold))),
            DataColumn(label: Text('Total Qty', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold))),
            DataColumn(label: Text('Subtotal (₹)', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold))),
            DataColumn(label: Text('Total Amount (₹)', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold))),
            DataColumn(label: Text('Remarks', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold))),
            DataColumn(label: Text('Action', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold))),
          ],
          rows: items.map((doc) {
            return DataRow(
              cells: [
                DataCell(
                  InkWell(
                    onTap: () => _openDocument(doc.id),
                    child: Text(
                      doc.docNo,
                      style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.blue),
                    ),
                  ),
                ),
                DataCell(Text(doc.docDate, style: const TextStyle(fontSize: 11))),
                DataCell(_buildStatusChip(doc.status)),
                DataCell(Text(doc.totalQty.toStringAsFixed(2), style: const TextStyle(fontSize: 11))),
                DataCell(Text(doc.subtotalAmount.toStringAsFixed(2), style: const TextStyle(fontSize: 11))),
                DataCell(Text(doc.totalAmount.toStringAsFixed(2), style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold))),
                DataCell(Text(doc.remarks ?? '-', style: const TextStyle(fontSize: 11))),
                DataCell(
                  IconButton(
                    icon: const Icon(Icons.edit, size: 15, color: AppColors.primary),
                    tooltip: 'Edit Document',
                    onPressed: () => _openDocument(doc.id),
                  ),
                ),
              ],
            );
          }).toList(),
        ),
      ),
    );
  }

  Widget _buildStatusChip(String status) {
    Color color = AppColors.steel;
    if (status == 'APPROVED') color = Colors.green;
    if (status == 'CANCELLED') color = Colors.red;
    if (status == 'PARTIAL') color = Colors.amber.shade800;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: color.withOpacity(0.12),
        borderRadius: BorderRadius.circular(3),
      ),
      child: Text(
        status,
        style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: color),
      ),
    );
  }
}
