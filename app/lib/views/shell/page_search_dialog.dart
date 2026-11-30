import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/constants/app_colors.dart';
import '../../providers/menu_provider.dart';
import '../../providers/tab_workspace_provider.dart';
import '../masters/generic_master_page.dart';
import '../documents/base_document_form.dart';
import '../documents/register_view.dart';

class PageSearchDialog extends ConsumerStatefulWidget {
  const PageSearchDialog({super.key});

  @override
  ConsumerState<PageSearchDialog> createState() => _PageSearchDialogState();
}

class _PageSearchDialogState extends ConsumerState<PageSearchDialog> {
  final _searchController = TextEditingController();
  int _selectedIndex = 0;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _onSearch(String query) {
    ref.read(menuProvider.notifier).searchPages(query);
    setState(() => _selectedIndex = 0);
  }

  void _openPage(Map<String, dynamic> item) {
    Navigator.of(context).pop();

    final title = item['title'] ?? 'Page';
    final code = item['code'] ?? '';
    final route = item['route'] ?? '';
    final isMaster = item['is_master'] == true;
    final masterKey = item['master_key'];
    final docType = item['doc_type'];

    Widget pageWidget;

    if (isMaster && masterKey != null) {
      pageWidget = GenericMasterPage(masterKey: masterKey);
    } else if (docType != null && route.contains('/registers/')) {
      pageWidget = RegisterView(docType: docType, title: title);
    } else if (docType != null) {
      pageWidget = BaseDocumentForm(docType: docType, title: title);
    } else {
      pageWidget = Center(
        child: Text(
          '$title ($code)\nRoute: $route',
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 14, color: AppColors.textSecondary),
        ),
      );
    }

    ref.read(tabWorkspaceProvider.notifier).openTab(
          WorkspaceTab(
            id: code.isNotEmpty ? code : route,
            title: title,
            route: route,
            widget: pageWidget,
            icon: Icons.window,
          ),
        );
  }

  @override
  Widget build(BuildContext context) {
    final searchResults = ref.watch(menuProvider).searchResults;

    return Focus(
      autofocus: true,
      onKeyEvent: (node, event) {
        if (event is KeyDownEvent) {
          if (event.logicalKey == LogicalKeyboardKey.arrowDown) {
            setState(() {
              if (_selectedIndex < searchResults.length - 1) {
                _selectedIndex++;
              }
            });
            return KeyEventResult.handled;
          } else if (event.logicalKey == LogicalKeyboardKey.arrowUp) {
            setState(() {
              if (_selectedIndex > 0) {
                _selectedIndex--;
              }
            });
            return KeyEventResult.handled;
          } else if (event.logicalKey == LogicalKeyboardKey.enter) {
            if (searchResults.isNotEmpty && _selectedIndex < searchResults.length) {
              _openPage(searchResults[_selectedIndex]);
              return KeyEventResult.handled;
            }
          } else if (event.logicalKey == LogicalKeyboardKey.escape) {
            Navigator.of(context).pop();
            return KeyEventResult.handled;
          }
        }
        return KeyEventResult.ignored;
      },
      child: Dialog(
        alignment: Alignment.topCenter,
        insetPadding: const EdgeInsets.only(top: 80),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        child: Container(
          width: 560,
          constraints: const BoxConstraints(maxHeight: 460),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(8),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.2),
                blurRadius: 16,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Search Input Header
              Padding(
                padding: const EdgeInsets.all(12),
                child: TextField(
                  controller: _searchController,
                  autofocus: true,
                  onChanged: _onSearch,
                  style: const TextStyle(fontSize: 14),
                  decoration: InputDecoration(
                    hintText: 'Type to search all modules, screens, and masters (Ctrl+F)...',
                    prefixIcon: const Icon(Icons.search, size: 20, color: AppColors.primary),
                    suffixIcon: _searchController.text.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear, size: 16),
                            onPressed: () {
                              _searchController.clear();
                              _onSearch('');
                            },
                          )
                        : null,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(6),
                      borderSide: const BorderSide(color: AppColors.primary),
                    ),
                  ),
                ),
              ),
              const Divider(height: 1),

              // Search Results List
              Expanded(
                child: searchResults.isEmpty
                    ? Center(
                        child: Text(
                          _searchController.text.isEmpty
                              ? 'Start typing to search pages and masters'
                              : 'No matching pages found',
                          style: const TextStyle(fontSize: 12, color: AppColors.textMuted),
                        ),
                      )
                    : ListView.separated(
                        itemCount: searchResults.length,
                        separatorBuilder: (_, __) => const Divider(height: 1),
                        itemBuilder: (context, index) {
                          final item = searchResults[index];
                          final isSelected = index == _selectedIndex;

                          return ListTile(
                            dense: true,
                            selected: isSelected,
                            selectedTileColor: AppColors.primary.withOpacity(0.08),
                            leading: Container(
                              padding: const EdgeInsets.all(6),
                              decoration: BoxDecoration(
                                color: AppColors.surfaceMuted,
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: const Icon(
                                Icons.web_asset,
                                size: 16,
                                color: AppColors.primary,
                              ),
                            ),
                            title: Text(
                              item['title'] ?? '',
                              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                            ),
                            subtitle: Text(
                              '${item['module'] ?? ''} > ${item['code'] ?? ''}',
                              style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
                            ),
                            trailing: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(
                                color: item['is_master'] == true
                                    ? Colors.blue.withOpacity(0.1)
                                    : AppColors.accent.withOpacity(0.1),
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: Text(
                                item['is_master'] == true ? 'Master' : 'Screen',
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                  color: item['is_master'] == true
                                      ? Colors.blue[800]
                                      : AppColors.accent,
                                ),
                              ),
                            ),
                            onTap: () => _openPage(item),
                          );
                        },
                      ),
              ),

              // Keyboard hint bar
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                decoration: const BoxDecoration(
                  color: AppColors.surfaceMuted,
                  border: Border(top: BorderSide(color: AppColors.borderLight)),
                  borderRadius: BorderRadius.vertical(bottom: Radius.circular(8)),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: const [
                    Text('Use ↑ / ↓ to navigate', style: TextStyle(fontSize: 11, color: AppColors.textMuted)),
                    Text('[Enter] to select • [Esc] to close', style: TextStyle(fontSize: 11, color: AppColors.textMuted)),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
