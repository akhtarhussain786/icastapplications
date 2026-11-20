import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class StorageService {
  static const _storage = FlutterSecureStorage();

  static const String _tokenKey = 'access_token';
  static const String _refreshTokenKey = 'refresh_token';
  static const String _companyIdKey = 'company_id';
  static const String _companyNameKey = 'company_name';
  static const String _unitIdKey = 'unit_id';
  static const String _unitNameKey = 'unit_name';
  static const String _fyIdKey = 'fy_id';
  static const String _fyCodeKey = 'fy_code';
  static const String _usernameKey = 'username';
  static const String _userFullNameKey = 'user_full_name';
  static const String _roleNameKey = 'role_name';

  static Future<void> saveTokens({
    required String accessToken,
    required String refreshToken,
  }) async {
    await _storage.write(key: _tokenKey, value: accessToken);
    await _storage.write(key: _refreshTokenKey, value: refreshToken);
  }

  static Future<String?> getAccessToken() async => await _storage.read(key: _tokenKey);
  static Future<String?> getRefreshToken() async => await _storage.read(key: _refreshTokenKey);

  static Future<void> saveContext({
    required String companyId,
    required String companyName,
    required String unitId,
    required String unitName,
    required String fyId,
    required String fyCode,
  }) async {
    await _storage.write(key: _companyIdKey, value: companyId);
    await _storage.write(key: _companyNameKey, value: companyName);
    await _storage.write(key: _unitIdKey, value: unitId);
    await _storage.write(key: _unitNameKey, value: unitName);
    await _storage.write(key: _fyIdKey, value: fyId);
    await _storage.write(key: _fyCodeKey, value: fyCode);
  }

  static Future<Map<String, String?>> getContext() async {
    return {
      'companyId': await _storage.read(key: _companyIdKey),
      'companyName': await _storage.read(key: _companyNameKey),
      'unitId': await _storage.read(key: _unitIdKey),
      'unitName': await _storage.read(key: _unitNameKey),
      'fyId': await _storage.read(key: _fyIdKey),
      'fyCode': await _storage.read(key: _fyCodeKey),
    };
  }

  static Future<void> saveUser({
    required String username,
    required String fullName,
    required String roleName,
  }) async {
    await _storage.write(key: _usernameKey, value: username);
    await _storage.write(key: _userFullNameKey, value: fullName);
    await _storage.write(key: _roleNameKey, value: roleName);
  }

  static Future<Map<String, String?>> getUser() async {
    return {
      'username': await _storage.read(key: _usernameKey),
      'fullName': await _storage.read(key: _userFullNameKey),
      'roleName': await _storage.read(key: _roleNameKey),
    };
  }

  static Future<void> clearAll() async {
    await _storage.deleteAll();
  }
}
