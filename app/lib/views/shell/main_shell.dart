import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../core/constants/app_colors.dart';
import '../../models/menu_item_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/menu_provider.dart';
import '../../providers/tab_workspace_provider.dart';
import '../auth/context_selection_dialog.dart';
import 'page_search_dialog.dart';
import '../masters/generic_master_page.dart';
import '../masters/employee_master_page.dart';
import '../purchase/purchase_order_page.dart';
import '../stores/grn_batchwise_page.dart';
import '../stores/material_issue_page.dart';
import '../marketing/cost_estimation_page.dart';
import '../pattern_shop/pattern_management_page.dart';
import '../production/melting_heat_entry_page.dart';
import '../production/planning_dashboard_page.dart';
import '../jobwork/jobwork_management_page.dart';
import '../qc/qc_management_page.dart';
import '../sales/sales_invoice_page.dart';
import '../maintenance/maintenance_management_page.dart';
import '../reports/reports_dashboard_page.dart';
import '../options/options_management_page.dart';
import '../dashboard/executive_dashboard_page.dart';
import '../documents/base_document_form.dart';
import '../documents/register_view.dart';

class MainShell extends ConsumerStatefulWidget {
  const MainShell({super.key});

  @override
  ConsumerState<MainShell> createState() => _MainShellState();
}

class _MainShellState extends ConsumerState<MainShell> {
  late Timer _clockTimer;
  DateTime _currentTime = DateTime.now();

  @override
  void initState() {
    super.initState();
    _clockTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => _currentTime = DateTime.now());
    });

    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(menuProvider.notifier).fetchMenu();

      // Open initial default tab (Executive Dashboard)
      final tabs = ref.read(tabWorkspaceProvider).tabs;
      if (tabs.isEmpty) {
        ref.read(tabWorkspaceProvider.notifier).openTab(
              WorkspaceTab(
                id: 'DASH_EXEC',
                title: 'Executive Dashboard',
                icon: Icons.analytics,
                isClosable: false,
                widget: const ExecutiveDashboardPage(),
              ),
            );
      }
    });
  }

  @override
  void dispose() {
    _clockTimer.cancel();
    super.dispose();
  }

  void _openPageSearch() {
    showDialog(
      context: context,
      builder: (ctx) => const PageSearchDialog(),
    );
  }

  void _openContextDialog() {
    showDialog(
      context: context,
      builder: (ctx) => const ContextSelectionDialog(),
    );
  }

  void _onMenuItemSelected(MenuItemModel item) {
    if (item.route == null && item.children.isNotEmpty) return;

    Widget pageWidget;
    if (item.code == 'MST_EMPLOYEE') {
      pageWidget = const EmployeeMasterPage();
    } else if (item.code == 'PUR_PO') {
      pageWidget = const PurchaseOrderPage();
    } else if (item.code == 'STR_GRN') {
      pageWidget = const GrnBatchwisePage();
    } else if (item.code == 'STR_ISSUE') {
      pageWidget = const MaterialIssuePage();
    } else if (item.code == 'MKT_COSTING') {
      pageWidget = const CostEstimationPage();
    } else if (item.code.startsWith('PATT_')) {
      pageWidget = const PatternManagementPage();
    } else if (item.code == 'PRD_MELTING' || item.code == 'PRD_POURING' || item.code == 'PRD_CHEM') {
      pageWidget = const MeltingHeatEntryPage();
    } else if (item.code.startsWith('PLN_')) {
      pageWidget = const PlanningDashboardPage();
    } else if (item.code.startsWith('JW_') || item.code.startsWith('MC_')) {
      pageWidget = const JobworkManagementPage();
    } else if (item.code.startsWith('QC_')) {
      pageWidget = const QcManagementPage();
    } else if (item.code.startsWith('SAL_')) {
      pageWidget = const SalesInvoicePage();
    } else if (item.code.startsWith('MNT_')) {
      pageWidget = const MaintenanceManagementPage();
    } else if (item.code.startsWith('RPT_')) {
      pageWidget = const ReportsDashboardPage();
    } else if (item.code.startsWith('OPT_')) {
      pageWidget = const OptionsManagementPage();
    } else if (item.code.startsWith('DASH_')) {
      pageWidget = const ExecutiveDashboardPage();
    } else if (item.isMaster && item.masterKey != null) {
      pageWidget = GenericMasterPage(masterKey: item.masterKey!);
    } else if (item.route != null && item.route!.contains('/registers/')) {
      final docType = item.docType ?? item.code.replaceAll('REG_', '');
      pageWidget = RegisterView(docType: docType, title: item.title);
    } else if (item.docType != null) {
      pageWidget = BaseDocumentForm(docType: item.docType!, title: item.title);
    } else {
      pageWidget = Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.dashboard_customize, size: 48, color: AppColors.primary.withOpacity(0.5)),
            const SizedBox(height: 12),
            Text(
              item.title,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.primary),
            ),
            const SizedBox(height: 6),
            Text(
              'Module: ${item.module} • Route: ${item.route ?? '-'}',
              style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
            ),
          ],
        ),
      );
    }

    ref.read(tabWorkspaceProvider.notifier).openTab(
          WorkspaceTab(
            id: item.code,
            title: item.title,
            route: item.route,
            widget: pageWidget,
            icon: Icons.window,
          ),
        );
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authProvider);
    final menu = ref.watch(menuProvider);
    final workspace = ref.watch(tabWorkspaceProvider);

    return Focus(
      autofocus: true,
      onKeyEvent: (node, event) {
        if (event is KeyDownEvent) {
          // Global Ctrl+F Shortcut for Quick Page Search
          if (HardwareKeyboard.instance.isControlPressed &&
              event.logicalKey == LogicalKeyboardKey.keyF) {
            _openPageSearch();
            return KeyEventResult.handled;
          }
        }
        return KeyEventResult.ignored;
      },
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: Column(
          children: [
            // 1. Top Application Header
            _buildAppHeader(auth),

            // 2. Dynamic Top Menu Bar
            _buildDynamicMenuBar(menu.menuTree),

            // 3. Tabbed Workspace Bar
            _buildWorkspaceTabBar(workspace),

            // 4. Active Tab Workspace Body
            Expanded(
              child: workspace.tabs.isEmpty
                  ? const Center(child: Text('No active workspace tabs open.'))
                  : IndexedStack(
                      index: workspace.activeIndex,
                      children: workspace.tabs.map((t) => t.widget).toList(),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAppHeader(AuthState auth) {
    final dateStr = DateFormat('EEE, dd MMM yyyy').format(_currentTime);
    final timeStr = DateFormat('HH:mm:ss').format(_currentTime);

    return Container(
      height: 44,
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: const BoxDecoration(
        color: AppColors.primaryDark,
        border: Border(bottom: BorderSide(color: Color(0xFF334155))),
      ),
      child: Row(
        children: [
          // Logo & App Branding
          Row(
            children: const [
              Icon(Icons.local_fire_department, color: AppColors.accent, size: 20),
              SizedBox(width: 8),
              Text(
                'FoundryERP',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                  letterSpacing: 0.5,
                ),
              ),
            ],
          ),
          const SizedBox(width: 24),

          // Operating Context: Company
          InkWell(
            onTap: _openContextDialog,
            borderRadius: BorderRadius.circular(4),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.08),
                borderRadius: BorderRadius.circular(4),
                border: Border.all(color: Colors.white.withOpacity(0.15)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.apartment, size: 14, color: Colors.white70),
                  const SizedBox(width: 6),
                  Text(
                    auth.selectedCompany?.name ?? 'Select Company',
                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Colors.white),
                  ),
                  const SizedBox(width: 4),
                  const Icon(Icons.arrow_drop_down, size: 16, color: Colors.white70),
                ],
              ),
            ),
          ),
          const SizedBox(width: 8),

          // Operating Context: Unit & FY
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.08),
              borderRadius: BorderRadius.circular(4),
            ),
            child: Row(
              children: [
                const Icon(Icons.factory, size: 13, color: Colors.white70),
                const SizedBox(width: 4),
                Text(
                  auth.selectedUnit?.code ?? 'UNIT-01',
                  style: const TextStyle(fontSize: 11, color: Colors.white70),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                  decoration: BoxDecoration(
                    color: AppColors.accent,
                    borderRadius: BorderRadius.circular(3),
                  ),
                  child: Text(
                    auth.selectedFY?.code ?? '26-27',
                    style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.white),
                  ),
                ),
              ],
            ),
          ),
          const Spacer(),

          // Global Search Trigger (Ctrl+F)
          InkWell(
            onTap: _openPageSearch,
            borderRadius: BorderRadius.circular(4),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.08),
                borderRadius: BorderRadius.circular(4),
                border: Border.all(color: Colors.white.withOpacity(0.12)),
              ),
              child: Row(
                children: const [
                  Icon(Icons.search, size: 14, color: Colors.white70),
                  SizedBox(width: 6),
                  Text(
                    'Search pages (Ctrl+F)',
                    style: TextStyle(fontSize: 11, color: Colors.white70),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 16),

          // Current Date & Clock
          Row(
            children: [
              const Icon(Icons.access_time, size: 14, color: Colors.white70),
              const SizedBox(width: 6),
              Text(
                '$dateStr  $timeStr',
                style: const TextStyle(fontSize: 11, color: Colors.white70),
              ),
            ],
          ),
          const SizedBox(width: 16),

          // Active User Badge
          Row(
            children: [
              const CircleAvatar(
                radius: 12,
                backgroundColor: AppColors.accent,
                child: Icon(Icons.person, size: 14, color: Colors.white),
              ),
              const SizedBox(width: 6),
              Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    auth.user?.fullName ?? 'Admin',
                    style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.white),
                  ),
                  Text(
                    auth.user?.roleName ?? 'Super Admin',
                    style: const TextStyle(fontSize: 9, color: Colors.white60),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(width: 12),

          // Logout Button
          IconButton(
            icon: const Icon(Icons.logout, size: 16, color: Colors.white70),
            tooltip: 'Logout',
            onPressed: () {
              ref.read(authProvider.notifier).logout();
            },
          ),
        ],
      ),
    );
  }

  Widget _buildDynamicMenuBar(List<MenuItemModel> menuTree) {
    return Container(
      height: 32,
      decoration: const BoxDecoration(
        color: AppColors.primary,
        border: Border(bottom: BorderSide(color: Color(0xFF334155))),
      ),
      child: menuTree.isEmpty
          ? const Center(
              child: SizedBox(
                height: 14,
                width: 14,
                child: CircularProgressIndicator(strokeWidth: 1.5, color: Colors.white),
              ),
            )
          : ListView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: menuTree.length,
              itemBuilder: (context, index) {
                final rootItem = menuTree[index];
                return _buildTopMenuButton(rootItem);
              },
            ),
    );
  }

  Widget _buildTopMenuButton(MenuItemModel item) {
    if (item.children.isEmpty) {
      return TextButton(
        style: TextButton.styleFrom(
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          textStyle: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
        ),
        onPressed: () => _onMenuItemSelected(item),
        child: Text(item.title.toUpperCase()),
      );
    }

    return MenuBar(
      style: const MenuBarStyle(
        backgroundColor: MaterialStatePropertyAll(AppColors.primary),
        elevation: MaterialStatePropertyAll(0),
        padding: MaterialStatePropertyAll(EdgeInsets.zero),
      ),
      children: [
        SubmenuButton(
          style: ButtonStyle(
            foregroundColor: const MaterialStatePropertyAll(Colors.white),
            padding: const MaterialStatePropertyAll(EdgeInsets.symmetric(horizontal: 12)),
            textStyle: const MaterialStatePropertyAll(TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
          ),
          menuChildren: item.children.map((sub) => _buildSubmenuItem(sub)).toList(),
          child: Text(item.title.toUpperCase()),
        ),
      ],
    );
  }

  Widget _buildSubmenuItem(MenuItemModel item) {
    if (item.children.isNotEmpty) {
      return SubmenuButton(
        menuChildren: item.children.map((c) => _buildSubmenuItem(c)).toList(),
        child: Row(
          children: [
            const Icon(Icons.folder_open, size: 15, color: AppColors.steel),
            const SizedBox(width: 8),
            Text(item.title, style: const TextStyle(fontSize: 12)),
          ],
        ),
      );
    }

    return MenuItemButton(
      onPressed: () => _onMenuItemSelected(item),
      leadingIcon: Icon(
        item.isMaster ? Icons.tune : Icons.article_outlined,
        size: 15,
        color: AppColors.primary,
      ),
      child: Text(item.title, style: const TextStyle(fontSize: 12)),
    );
  }

  Widget _buildWorkspaceTabBar(TabWorkspaceState workspace) {
    return Container(
      height: 34,
      decoration: const BoxDecoration(
        color: AppColors.surfaceMuted,
        border: Border(bottom: BorderSide(color: AppColors.border)),
      ),
      child: Row(
        children: [
          Expanded(
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: workspace.tabs.length,
              itemBuilder: (context, index) {
                final tab = workspace.tabs[index];
                final isActive = index == workspace.activeIndex;

                return InkWell(
                  onTap: () => ref.read(tabWorkspaceProvider.notifier).switchTab(index),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    decoration: BoxDecoration(
                      color: isActive ? Colors.white : Colors.transparent,
                      border: Border(
                        right: const BorderSide(color: AppColors.borderLight),
                        top: isActive ? const BorderSide(color: AppColors.accent, width: 2.5) : BorderSide.none,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(tab.icon, size: 14, color: isActive ? AppColors.primary : AppColors.steel),
                        const SizedBox(width: 6),
                        Text(
                          tab.title,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: isActive ? FontWeight.bold : FontWeight.normal,
                            color: isActive ? AppColors.primary : AppColors.textSecondary,
                          ),
                        ),
                        if (tab.isClosable) ...[
                          const SizedBox(width: 8),
                          InkWell(
                            onTap: () => ref.read(tabWorkspaceProvider.notifier).closeTab(tab.id),
                            borderRadius: BorderRadius.circular(10),
                            child: const Padding(
                              padding: EdgeInsets.all(2.0),
                              child: Icon(Icons.close, size: 13, color: AppColors.steel),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          IconButton(
            icon: const Icon(Icons.search, size: 16),
            tooltip: 'Search Pages (Ctrl+F)',
            onPressed: _openPageSearch,
          ),
        ],
      ),
    );
  }

  Widget _buildDashboardHome() {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Icon(Icons.analytics, color: AppColors.primary, size: 24),
              const SizedBox(width: 8),
              const Text(
                'Foundry Executive Overview',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.primary),
              ),
              const Spacer(),
              ElevatedButton.icon(
                icon: const Icon(Icons.refresh, size: 16),
                label: const Text('Refresh KPIs'),
                onPressed: () {},
              ),
            ],
          ),
          const SizedBox(height: 16),

          // 4 Main KPI Cards: Sales, Purchase, Production, Rejection
          Row(
            children: [
              _buildKpiCard('Sales Revenue', '₹ 1,48,25,000', '+12.4% vs last month', Icons.trending_up, Colors.blue),
              const SizedBox(width: 12),
              _buildKpiCard('Procurement', '₹ 84,50,000', '48 Pending Orders', Icons.shopping_bag, Colors.amber.shade800),
              const SizedBox(width: 12),
              _buildKpiCard('Production (Ton)', '385.4 MT', 'Yield: 68.2%', Icons.factory, Colors.emerald ?? Colors.green),
              const SizedBox(width: 12),
              _buildKpiCard('Rejection Rate', '3.82 %', 'Target: < 4.0%', Icons.report_problem, Colors.red),
            ],
          ),
          const SizedBox(height: 20),

          // Quick Access Grid
          Expanded(
            child: ErpGroupBox(
              title: 'Quick Operations & Frequent Registers',
              child: GridView.count(
                crossAxisCount: 4,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                childAspectRatio: 2.4,
                children: [
                  _buildQuickAction('Purchase Order', 'Create / View POs', Icons.shopping_cart, 'PO'),
                  _buildQuickAction('Material Inward (GRN)', 'Batchwise GRN', Icons.inventory, 'GRN'),
                  _buildQuickAction('Melting Heat Entry', 'Track Charge Mix & Power', Icons.local_fire_department, 'MELTING'),
                  _buildQuickAction('Sales Tax Invoice', 'GST E-Invoice & DA', Icons.receipt_long, 'INVOICE'),
                  _buildQuickAction('Stock Ledger Register', 'Real-time Stock Balances', Icons.account_balance_wallet, 'REG_STOCK'),
                  _buildQuickAction('Quality Test Certificate', 'Spectro & Mech TC', Icons.verified, 'TC'),
                  _buildQuickAction('Pattern Inspection', 'Check Cavities & Cycles', Icons.architecture, 'PATT_INSP'),
                  _buildQuickAction('Customer Master', 'Master Directory', Icons.person, 'MST_CUSTOMER'),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildKpiCard(String title, String value, String subtext, IconData icon, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(4),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, size: 18, color: color),
                const SizedBox(width: 8),
                Text(title, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              value,
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.primary),
            ),
            const SizedBox(height: 4),
            Text(subtext, style: TextStyle(fontSize: 11, color: color, fontWeight: FontWeight.w500)),
          ],
        ),
      ),
    );
  }

  Widget _buildQuickAction(String title, String subtitle, IconData icon, String targetCode) {
    return InkWell(
      onTap: () {
        if (targetCode.startsWith('MST_')) {
          ref.read(tabWorkspaceProvider.notifier).openTab(
                WorkspaceTab(
                  id: targetCode,
                  title: title,
                  widget: GenericMasterPage(masterKey: targetCode.replaceAll('MST_', '').toLowerCase()),
                ),
              );
        } else if (targetCode.startsWith('REG_')) {
          ref.read(tabWorkspaceProvider.notifier).openTab(
                WorkspaceTab(
                  id: targetCode,
                  title: title,
                  widget: RegisterView(docType: targetCode.replaceAll('REG_', ''), title: title),
                ),
              );
        } else {
          ref.read(tabWorkspaceProvider.notifier).openTab(
                WorkspaceTab(
                  id: targetCode,
                  title: title,
                  widget: BaseDocumentForm(docType: targetCode, title: title),
                ),
              );
        }
      },
      borderRadius: BorderRadius.circular(4),
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: AppColors.surfaceMuted,
          border: Border.all(color: AppColors.border),
          borderRadius: BorderRadius.circular(4),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(4),
                border: Border.all(color: AppColors.borderLight),
              ),
              child: Icon(icon, size: 20, color: AppColors.primary),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.primary)),
                  const SizedBox(height: 2),
                  Text(subtitle, style: const TextStyle(fontSize: 10, color: AppColors.textSecondary), overflow: TextOverflow.ellipsis),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
