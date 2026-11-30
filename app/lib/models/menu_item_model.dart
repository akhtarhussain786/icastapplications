class MenuItemPermissions {
  final bool canView;
  final bool canAdd;
  final bool canEdit;
  final bool canDelete;
  final bool canPrint;
  final bool canExport;
  final bool canApprove;

  const MenuItemPermissions({
    this.canView = false,
    this.canAdd = false,
    this.canEdit = false,
    this.canDelete = false,
    this.canPrint = false,
    this.canExport = false,
    this.canApprove = false,
  });

  factory MenuItemPermissions.fromJson(Map<String, dynamic>? json) {
    if (json == null) return MenuItemPermissions();
    return MenuItemPermissions(
      canView: json['canView'] ?? json['can_view'] ?? false,
      canAdd: json['canAdd'] ?? json['can_add'] ?? false,
      canEdit: json['canEdit'] ?? json['can_edit'] ?? false,
      canDelete: json['canDelete'] ?? json['can_delete'] ?? false,
      canPrint: json['canPrint'] ?? json['can_print'] ?? false,
      canExport: json['canExport'] ?? json['can_export'] ?? false,
      canApprove: json['canApprove'] ?? json['can_approve'] ?? false,
    );
  }
}

class MenuItemModel {
  final String id;
  final String? parentId;
  final String code;
  final String title;
  final String? icon;
  final String? route;
  final String module;
  final int sortOrder;
  final bool isMaster;
  final String? masterKey;
  final String? docType;
  final MenuItemPermissions permissions;
  final List<MenuItemModel> children;

  MenuItemModel({
    required this.id,
    this.parentId,
    required this.code,
    required this.title,
    this.icon,
    this.route,
    required this.module,
    int sortOrder = 0,
    int? orderIndex,
    this.isMaster = false,
    this.masterKey,
    this.docType,
    this.permissions = const MenuItemPermissions(
      canView: true,
      canAdd: true,
      canEdit: true,
      canDelete: true,
      canPrint: true,
    ),
    this.children = const [],
  }) : sortOrder = orderIndex ?? sortOrder;

  factory MenuItemModel.fromJson(Map<String, dynamic> json) {
    return MenuItemModel(
      id: json['id'] ?? '',
      parentId: json['parentId'] ?? json['parent_id'],
      code: json['code'] ?? '',
      title: json['title'] ?? '',
      icon: json['icon'],
      route: json['route'],
      module: json['module'] ?? '',
      sortOrder: json['sortOrder'] ?? json['sort_order'] ?? 0,
      isMaster: json['isMaster'] ?? json['is_master'] ?? false,
      masterKey: json['masterKey'] ?? json['master_key'],
      docType: json['docType'] ?? json['doc_type'],
      permissions: MenuItemPermissions.fromJson(json['permissions']),
      children: (json['children'] as List<dynamic>?)
              ?.map((c) => MenuItemModel.fromJson(c as Map<String, dynamic>))
              .toList() ??
          [],
    );
  }
}
