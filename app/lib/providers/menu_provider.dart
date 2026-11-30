import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/network/api_client.dart';
import '../models/menu_item_model.dart';

class MenuState {
  final bool isLoading;
  final List<MenuItemModel> menuTree;
  final List<Map<String, dynamic>> searchResults;
  final String? errorMessage;

  MenuState({
    this.isLoading = false,
    this.menuTree = const [],
    this.searchResults = const [],
    this.errorMessage,
  });

  MenuState copyWith({
    bool? isLoading,
    List<MenuItemModel>? menuTree,
    List<Map<String, dynamic>>? searchResults,
    String? errorMessage,
  }) {
    return MenuState(
      isLoading: isLoading ?? this.isLoading,
      menuTree: menuTree ?? this.menuTree,
      searchResults: searchResults ?? this.searchResults,
      errorMessage: errorMessage,
    );
  }
}

class MenuNotifier extends StateNotifier<MenuState> {
  final ApiClient _api = ApiClient();

  MenuNotifier() : super(MenuState(menuTree: _defaultMenuTree));

  Future<void> fetchMenu() async {
    state = state.copyWith(isLoading: true, errorMessage: null);
    try {
      final res = await _api.dio.get('/menu');
      if (res.statusCode == 200 && res.data['success'] == true) {
        final list = (res.data['data'] as List)
            .map((item) => MenuItemModel.fromJson(item as Map<String, dynamic>))
            .toList();
        state = state.copyWith(isLoading: false, menuTree: list);
        return;
      }
    } catch (_) {
      // Fallback to offline pre-loaded 16-module ERP menu
      state = state.copyWith(isLoading: false, menuTree: _defaultMenuTree);
    }
  }

  Future<void> searchPages(String query) async {
    if (query.trim().isEmpty) {
      state = state.copyWith(searchResults: []);
      return;
    }
    try {
      final res = await _api.dio.get('/menu/search', queryParameters: {'q': query});
      if (res.statusCode == 200 && res.data['success'] == true) {
        final results = List<Map<String, dynamic>>.from(res.data['data']);
        state = state.copyWith(searchResults: results);
        return;
      }
    } catch (_) {
      // Offline search fallback
      final q = query.toLowerCase();
      final results = <Map<String, dynamic>>[];
      void searchItems(List<MenuItemModel> items) {
        for (final item in items) {
          if (item.title.toLowerCase().contains(q) || item.code.toLowerCase().contains(q)) {
            results.add({
              'id': item.id,
              'code': item.code,
              'title': item.title,
              'module': item.module,
              'route': item.route,
              'docType': item.docType,
            });
          }
          if (item.children.isNotEmpty) searchItems(item.children);
        }
      }
      searchItems(_defaultMenuTree);
      state = state.copyWith(searchResults: results);
    }
  }

  static final List<MenuItemModel> _defaultMenuTree = [
    MenuItemModel(
      id: '1',
      code: 'MOD_DASHBOARD',
      title: 'Dashboard',
      icon: 'dashboard',
      module: 'DASHBOARD',
      orderIndex: 1,
      children: [
        MenuItemModel(id: '101', code: 'DASH_EXEC', title: 'Executive Cockpit', icon: 'analytics', route: '/dashboard/executive', module: 'DASHBOARD', orderIndex: 1),
        MenuItemModel(id: '102', code: 'DASH_STORES', title: 'Store Summary', icon: 'warehouse', route: '/dashboard/stores', module: 'DASHBOARD', orderIndex: 2),
      ],
    ),
    MenuItemModel(
      id: '2',
      code: 'MOD_MASTERS',
      title: 'Masters',
      icon: 'database',
      module: 'MASTERS',
      orderIndex: 2,
      children: [
        MenuItemModel(id: '201', code: 'MST_CUSTOMER', title: 'Customer Master', icon: 'groups', route: '/masters/customer', module: 'MASTERS', orderIndex: 1, isMaster: true, masterKey: 'customer'),
        MenuItemModel(id: '202', code: 'MST_SUPPLIER', title: 'Supplier Master', icon: 'local_shipping', route: '/masters/supplier', module: 'MASTERS', orderIndex: 2, isMaster: true, masterKey: 'supplier'),
        MenuItemModel(id: '203', code: 'MST_CASTING', title: 'Casting Part Master', icon: 'precision_manufacturing', route: '/masters/casting', module: 'MASTERS', orderIndex: 3, isMaster: true, masterKey: 'casting'),
        MenuItemModel(id: '204', code: 'MST_PATTERN', title: 'Pattern Master', icon: 'category', route: '/masters/pattern', module: 'MASTERS', orderIndex: 4, isMaster: true, masterKey: 'pattern'),
        MenuItemModel(id: '205', code: 'MST_EMPLOYEE', title: 'Employee Master', icon: 'badge', route: '/masters/employee', module: 'MASTERS', orderIndex: 5),
        MenuItemModel(id: '206', code: 'MST_METAL', title: 'Metal Grade Master', icon: 'layers', route: '/masters/metal', module: 'MASTERS', orderIndex: 6, isMaster: true, masterKey: 'metal'),
        MenuItemModel(id: '207', code: 'MST_FURNACE', title: 'Furnace Master', icon: 'local_fire_department', route: '/masters/furnace', module: 'MASTERS', orderIndex: 7, isMaster: true, masterKey: 'furnace'),
      ],
    ),
    MenuItemModel(
      id: '3',
      code: 'MOD_PURCHASE',
      title: 'Purchase',
      icon: 'shopping_cart',
      module: 'PURCHASE',
      orderIndex: 3,
      children: [
        MenuItemModel(id: '301', code: 'PUR_PO', title: 'Purchase Order', icon: 'description', route: '/purchase/po', module: 'PURCHASE', orderIndex: 1, docType: 'PUR_PO'),
      ],
    ),
    MenuItemModel(
      id: '4',
      code: 'MOD_STORES',
      title: 'Stores',
      icon: 'inventory_2',
      module: 'STORES',
      orderIndex: 4,
      children: [
        MenuItemModel(id: '401', code: 'STR_GRN', title: 'Material Inward - GRN Batchwise', icon: 'input', route: '/stores/grn', module: 'STORES', orderIndex: 1, docType: 'STR_GRN'),
        MenuItemModel(id: '402', code: 'STR_ISSUE', title: 'Material Issue to Furnace', icon: 'output', route: '/stores/issue', module: 'STORES', orderIndex: 2, docType: 'STR_ISSUE'),
      ],
    ),
    MenuItemModel(
      id: '5',
      code: 'MOD_MARKETING',
      title: 'Marketing & Pattern',
      icon: 'campaign',
      module: 'MARKETING',
      orderIndex: 5,
      children: [
        MenuItemModel(id: '501', code: 'MKT_COSTING', title: 'Cost Estimation Calculator', icon: 'calculate', route: '/marketing/cost-estimation', module: 'MARKETING', orderIndex: 1),
        MenuItemModel(id: '502', code: 'PATT_MANAGEMENT', title: 'Pattern Fleet & Tool Life', icon: 'build_circle', route: '/pattern-shop/management', module: 'PATTERN SHOP', orderIndex: 2),
      ],
    ),
    MenuItemModel(
      id: '6',
      code: 'MOD_PRODUCTION',
      title: 'Production & Melt',
      icon: 'local_fire_department',
      module: 'PRODUCTION',
      orderIndex: 6,
      children: [
        MenuItemModel(id: '601', code: 'PRD_MELTING', title: 'Melting Heat Entry', icon: 'local_fire_department', route: '/production/melting', module: 'PRODUCTION', orderIndex: 1),
        MenuItemModel(id: '602', code: 'PLN_MOLD', title: 'Plan vs Actual Tracking', icon: 'table_chart', route: '/planning/dashboard', module: 'PLANNING', orderIndex: 2),
      ],
    ),
    MenuItemModel(
      id: '7',
      code: 'MOD_JOBWORK',
      title: 'Job Work',
      icon: 'handyman',
      module: 'JOB WORK',
      orderIndex: 7,
      children: [
        MenuItemModel(id: '701', code: 'JW_OUT', title: 'Job Out DC & ITC-5C', icon: 'handyman', route: '/job-work/management', module: 'JOB WORK', orderIndex: 1),
      ],
    ),
    MenuItemModel(
      id: '8',
      code: 'MOD_QC',
      title: 'QC & Lab',
      icon: 'verified_user',
      module: 'QC',
      orderIndex: 8,
      children: [
        MenuItemModel(id: '801', code: 'QC_TC', title: 'Test Certificate & Sand Lab', icon: 'verified_user', route: '/qc/management', module: 'QC', orderIndex: 1),
      ],
    ),
    MenuItemModel(
      id: '9',
      code: 'MOD_SALES',
      title: 'Sales & Dispatch',
      icon: 'receipt',
      module: 'SALES',
      orderIndex: 9,
      children: [
        MenuItemModel(id: '901', code: 'SAL_INV', title: 'GST Tax Invoice & Dispatch', icon: 'receipt', route: '/sales/invoice', module: 'SALES', orderIndex: 1),
      ],
    ),
    MenuItemModel(
      id: '10',
      code: 'MOD_MAINTENANCE',
      title: 'Maintenance',
      icon: 'build',
      module: 'MAINTENANCE',
      orderIndex: 10,
      children: [
        MenuItemModel(id: '1001', code: 'MNT_BREAKDOWN', title: 'Breakdown & PM Schedule', icon: 'build', route: '/maintenance/breakdown', module: 'MAINTENANCE', orderIndex: 1),
      ],
    ),
    MenuItemModel(
      id: '11',
      code: 'MOD_REPORTS',
      title: 'Reports',
      icon: 'assessment',
      module: 'REPORTS',
      orderIndex: 11,
      children: [
        MenuItemModel(id: '1101', code: 'RPT_STOCK', title: 'MIS Reports & Analytics', icon: 'assessment', route: '/reports/dashboard', module: 'REPORTS', orderIndex: 1),
      ],
    ),
    MenuItemModel(
      id: '12',
      code: 'MOD_OPTIONS',
      title: 'Options',
      icon: 'tune',
      module: 'OPTIONS',
      orderIndex: 12,
      children: [
        MenuItemModel(id: '1201', code: 'OPT_USERS', title: 'User Admin & Settings', icon: 'tune', route: '/options/users', module: 'OPTIONS', orderIndex: 1),
      ],
    ),
  ];
}

final menuProvider = StateNotifierProvider<MenuNotifier, MenuState>((ref) {
  return MenuNotifier();
});
