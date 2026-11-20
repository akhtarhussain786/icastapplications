import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/network/api_client.dart';
import '../models/master_config_model.dart';

class MasterDataState {
  final bool isLoading;
  final MasterDefinitionModel? definition;
  final List<Map<String, dynamic>> items;
  final int total;
  final int page;
  final int limit;
  final int totalPages;
  final String? errorMessage;

  MasterDataState({
    this.isLoading = false,
    this.definition,
    this.items = const [],
    this.total = 0,
    this.page = 1,
    this.limit = 25,
    this.totalPages = 1,
    this.errorMessage,
  });

  MasterDataState copyWith({
    bool? isLoading,
    MasterDefinitionModel? definition,
    List<Map<String, dynamic>>? items,
    int? total,
    int? page,
    int? limit,
    int? totalPages,
    String? errorMessage,
  }) {
    return MasterDataState(
      isLoading: isLoading ?? this.isLoading,
      definition: definition ?? this.definition,
      items: items ?? this.items,
      total: total ?? this.total,
      page: page ?? this.page,
      limit: limit ?? this.limit,
      totalPages: totalPages ?? this.totalPages,
      errorMessage: errorMessage,
    );
  }
}

class MasterNotifier extends StateNotifier<MasterDataState> {
  final ApiClient _api = ApiClient();
  final String masterKey;

  MasterNotifier(this.masterKey) : super(MasterDataState()) {
    loadDefinitionAndData();
  }

  Future<void> loadDefinitionAndData({int page = 1, String? search}) async {
    state = state.copyWith(isLoading: true, errorMessage: null);
    try {
      // 1. Load Definition if not loaded
      MasterDefinitionModel? def = state.definition;
      if (def == null) {
        final defRes = await _api.dio.get('/masters/definitions/$masterKey');
        if (defRes.statusCode == 200 && defRes.data['success'] == true) {
          def = MasterDefinitionModel.fromJson(defRes.data['data']);
        }
      }

      // 2. Load Data
      final dataRes = await _api.dio.get(
        '/masters/data/$masterKey',
        queryParameters: {
          'page': page,
          'limit': 25,
          if (search != null && search.isNotEmpty) 'search': search,
        },
      );

      if (dataRes.statusCode == 200 && dataRes.data['success'] == true) {
        final items = List<Map<String, dynamic>>.from(dataRes.data['data']);
        final meta = dataRes.data['meta'] ?? {};

        state = state.copyWith(
          isLoading: false,
          definition: def,
          items: items,
          total: meta['total'] ?? items.length,
          page: meta['page'] ?? page,
          limit: meta['limit'] ?? 25,
          totalPages: meta['totalPages'] ?? 1,
        );
      }
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: _api.extractErrorMessage(e),
      );
    }
  }

  Future<bool> saveRecord(Map<String, dynamic> data, {String? id}) async {
    state = state.copyWith(isLoading: true, errorMessage: null);
    try {
      if (id != null && id.isNotEmpty) {
        await _api.dio.put('/masters/data/$masterKey/$id', data: data);
      } else {
        await _api.dio.post('/masters/data/$masterKey', data: data);
      }
      await loadDefinitionAndData(page: state.page);
      return true;
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: _api.extractErrorMessage(e),
      );
      return false;
    }
  }

  Future<bool> deleteRecord(String id) async {
    state = state.copyWith(isLoading: true, errorMessage: null);
    try {
      await _api.dio.delete('/masters/data/$masterKey/$id');
      await loadDefinitionAndData(page: state.page);
      return true;
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: _api.extractErrorMessage(e),
      );
      return false;
    }
  }

  Future<List<MasterLookupItem>> fetchLookup(String key) async {
    try {
      final res = await _api.dio.get('/masters/lookup/$key');
      if (res.statusCode == 200 && res.data['success'] == true) {
        return (res.data['data'] as List)
            .map((item) => MasterLookupItem.fromJson(item as Map<String, dynamic>))
            .toList();
      }
    } catch (_) {}
    return [];
  }
}

final masterProviderFamily =
    StateNotifierProvider.family<MasterNotifier, MasterDataState, String>((ref, masterKey) {
  return MasterNotifier(masterKey);
});
