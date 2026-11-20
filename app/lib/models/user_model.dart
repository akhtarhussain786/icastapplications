class UserModel {
  final String id;
  final String username;
  final String fullName;
  final String email;
  final String? roleId;
  final String? roleCode;
  final String? roleName;
  final bool isSuperAdmin;

  UserModel({
    required this.id,
    required this.username,
    required this.fullName,
    required this.email,
    this.roleId,
    this.roleCode,
    this.roleName,
    this.isSuperAdmin = false,
  });

  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      id: json['id'] ?? '',
      username: json['username'] ?? '',
      fullName: json['fullName'] ?? json['full_name'] ?? '',
      email: json['email'] ?? '',
      roleId: json['roleId'] ?? json['role_id'],
      roleCode: json['roleCode'] ?? json['role_code'],
      roleName: json['roleName'] ?? json['role_name'],
      isSuperAdmin: json['isSuperAdmin'] ?? json['is_superadmin'] ?? false,
    );
  }
}

class CompanyModel {
  final String id;
  final String code;
  final String name;
  final String? gstin;
  final String? stateCode;

  CompanyModel({
    required this.id,
    required this.code,
    required this.name,
    this.gstin,
    this.stateCode,
  });

  factory CompanyModel.fromJson(Map<String, dynamic> json) {
    return CompanyModel(
      id: json['id'] ?? '',
      code: json['code'] ?? '',
      name: json['name'] ?? '',
      gstin: json['gstin'],
      stateCode: json['state_code'],
    );
  }
}

class UnitModel {
  final String id;
  final String companyId;
  final String code;
  final String name;
  final String? stateCode;

  UnitModel({
    required this.id,
    required this.companyId,
    required this.code,
    required this.name,
    this.stateCode,
  });

  factory UnitModel.fromJson(Map<String, dynamic> json) {
    return UnitModel(
      id: json['id'] ?? '',
      companyId: json['company_id'] ?? '',
      code: json['code'] ?? '',
      name: json['name'] ?? '',
      stateCode: json['state_code'],
    );
  }
}

class FinancialYearModel {
  final String id;
  final String companyId;
  final String code;
  final String name;
  final bool isCurrent;

  FinancialYearModel({
    required this.id,
    required this.companyId,
    required this.code,
    required this.name,
    this.isCurrent = false,
  });

  factory FinancialYearModel.fromJson(Map<String, dynamic> json) {
    return FinancialYearModel(
      id: json['id'] ?? '',
      companyId: json['company_id'] ?? '',
      code: json['code'] ?? '',
      name: json['name'] ?? '',
      isCurrent: json['is_current'] ?? false,
    );
  }
}
