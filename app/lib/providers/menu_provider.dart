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

  MenuNotifier() : super(MenuState());

  Future<void> fetchMenu() async {
    state = state.copyWith(isLoading: true, errorMessage: null);
    try {
      final res = await _api.dio.get('/menu');
      if (res.statusCode == 200 && res.data['success'] == true) {
        final list = (res.data['data'] as List)
            .map((item) => MenuItemModel.fromJson(item as Map<String, dynamic>))
            .toList();
        state = state.copyWith(isLoading: false, menuTree: list);
      }
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: _api.extractErrorMessage(e),
      );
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
      }
    } catch (e) {
      state = state.copyWith(errorMessage: _api.extractErrorMessage(e));
    }
  }
}

final menuProvider = StateNotifierProvider<MenuNotifier, MenuState>((ref) {
  return MenuNotifier();
});
