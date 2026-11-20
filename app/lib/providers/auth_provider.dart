import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/network/api_client.dart';
import '../core/storage/storage_service.dart';
import '../models/user_model.dart';

class AuthState {
  final bool isLoading;
  final bool isAuthenticated;
  final UserModel? user;
  final CompanyModel? selectedCompany;
  final UnitModel? selectedUnit;
  final FinancialYearModel? selectedFY;
  final List<CompanyModel> companies;
  final List<UnitModel> units;
  final List<FinancialYearModel> financialYears;
  final String? errorMessage;

  AuthState({
    this.isLoading = false,
    this.isAuthenticated = false,
    this.user,
    this.selectedCompany,
    this.selectedUnit,
    this.selectedFY,
    this.companies = const [],
    this.units = const [],
    this.financialYears = const [],
    this.errorMessage,
  });

  AuthState copyWith({
    bool? isLoading,
    bool? isAuthenticated,
    UserModel? user,
    CompanyModel? selectedCompany,
    UnitModel? selectedUnit,
    FinancialYearModel? selectedFY,
    List<CompanyModel> balances,
    List<CompanyModel>? companies,
    List<UnitModel>? units,
    List<FinancialYearModel>? financialYears,
    String? errorMessage,
  }) {
    return AuthState(
      isLoading: isLoading ?? this.isLoading,
      isAuthenticated: isAuthenticated ?? this.isAuthenticated,
      user: user ?? this.user,
      selectedCompany: selectedCompany ?? this.selectedCompany,
      selectedUnit: selectedUnit ?? this.selectedUnit,
      selectedFY: selectedFY ?? this.selectedFY,
      companies: companies ?? this.companies,
      units: units ?? this.units,
      financialYears: financialYears ?? this.financialYears,
      errorMessage: errorMessage,
    );
  }
}

class AuthNotifier extends StateNotifier<AuthState> {
  final ApiClient _api = ApiClient();

  AuthNotifier() : super(AuthState()) {
    checkInitialAuth();
  }

  Future<void> checkInitialAuth() async {
    final token = await StorageService.getAccessToken();
    if (token != null && token.isNotEmpty) {
      try {
        final res = await _api.dio.get('/auth/me');
        if (res.statusCode == 200 && res.data['success'] == true) {
          final user = UserModel.fromJson(res.data['data']);
          final ctx = await StorageService.getContext();

          CompanyModel? comp;
          UnitModel? unit;
          FinancialYearModel? fy;

          if (ctx['companyId'] != null) {
            comp = CompanyModel(
              id: ctx['companyId']!,
              code: '',
              name: ctx['companyName'] ?? 'Selected Company',
            );
          }
          if (ctx['unitId'] != null) {
            unit = UnitModel(
              id: ctx['unitId']!,
              companyId: ctx['companyId'] ?? '',
              code: '',
              name: ctx['unitName'] ?? 'Selected Unit',
            );
          }
          if (ctx['fyId'] != null) {
            fy = FinancialYearModel(
              id: ctx['fyId']!,
              companyId: ctx['companyId'] ?? '',
              code: ctx['fyCode'] ?? '26-27',
              name: 'FY ${ctx['fyCode'] ?? '26-27'}',
            );
          }

          state = state.copyWith(
            isAuthenticated: true,
            user: user,
            selectedCompany: comp,
            selectedUnit: unit,
            selectedFY: fy,
          );
          return;
        }
      } catch (_) {
        await StorageService.clearAll();
      }
    }
    state = state.copyWith(isAuthenticated: false);
  }

  Future<bool> login(String username, String password) async {
    state = state.copyWith(isLoading: true, errorMessage: null);
    try {
      final res = await _api.dio.post('/auth/login', data: {
        'username': username,
        'password': password,
      });

      if (res.statusCode == 200 || res.statusCode == 201) {
        final data = res.data['data'];
        final accessToken = data['accessToken'];
        final refreshToken = data['refreshToken'];

        await StorageService.saveTokens(
          accessToken: accessToken,
          refreshToken: refreshToken,
        );

        final user = UserModel.fromJson(data['user']);
        final companies = (data['options']['companies'] as List)
            .map((c) => CompanyModel.fromJson(c))
            .toList();
        final units = (data['options']['units'] as List)
            .map((u) => UnitModel.fromJson(u))
            .toList();
        final financialYears = (data['options']['financialYears'] as List)
            .map((f) => FinancialYearModel.fromJson(f))
            .toList();

        final selectedComp = companies.isNotEmpty ? companies.first : null;
        final selectedUnit = units.isNotEmpty ? units.first : null;
        final selectedFy = financialYears.firstWhere(
          (f) => f.isCurrent,
          orElse: () => financialYears.isNotEmpty
              ? financialYears.first
              : FinancialYearModel(id: '', companyId: '', code: '26-27', name: 'FY 26-27'),
        );

        if (selectedComp != null && selectedUnit != null && selectedFy != null) {
          await StorageService.saveContext(
            companyId: selectedComp.id,
            companyName: selectedComp.name,
            unitId: selectedUnit.id,
            unitName: selectedUnit.name,
            fyId: selectedFy.id,
            fyCode: selectedFy.code,
          );
        }

        await StorageService.saveUser(
          username: user.username,
          fullName: user.fullName,
          roleName: user.roleName ?? 'User',
        );

        state = state.copyWith(
          isLoading: false,
          isAuthenticated: true,
          user: user,
          companies: companies,
          units: units,
          financialYears: financialYears,
          selectedCompany: selectedComp,
          selectedUnit: selectedUnit,
          selectedFY: selectedFy,
        );
        return true;
      }
      return false;
    } catch (e) {
      final msg = _api.extractErrorMessage(e);
      state = state.copyWith(isLoading: false, errorMessage: msg);
      return false;
    }
  }

  Future<void> updateContext({
    required CompanyModel company,
    required UnitModel unit,
    required FinancialYearModel fy,
  }) async {
    try {
      await _api.dio.post('/auth/select-context', data: {
        'companyId': company.id,
        'unitId': unit.id,
        'fyId': fy.id,
      });

      await StorageService.saveContext(
        companyId: company.id,
        companyName: company.name,
        unitId: unit.id,
        unitName: unit.name,
        fyId: fy.id,
        fyCode: fy.code,
      );

      state = state.copyWith(
        selectedCompany: company,
        selectedUnit: unit,
        selectedFY: fy,
      );
    } catch (e) {
      state = state.copyWith(errorMessage: _api.extractErrorMessage(e));
    }
  }

  Future<void> logout() async {
    await StorageService.clearAll();
    state = AuthState();
  }
}

final authProvider = StateNotifierProvider<AuthNotifier, AuthState>((ref) {
  return AuthNotifier();
});
