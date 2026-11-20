import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/network/api_client.dart';
import '../models/document_model.dart';

class DocumentState {
  final bool isLoading;
  final DocumentHeaderModel? header;
  final List<DocumentItemModel> items;
  final List<DocumentAttachmentModel> attachments;
  final List<DocumentApprovalModel> approvals;
  final List<DocumentHeaderModel> registerItems;
  final int total;
  final int page;
  final int limit;
  final int totalPages;
  final String? errorMessage;
  final String? previewDocNo;

  DocumentState({
    this.isLoading = false,
    this.header,
    this.items = const [],
    this.attachments = const [],
    this.approvals = const [],
    this.registerItems = const [],
    this.total = 0,
    this.page = 1,
    this.limit = 25,
    this.totalPages = 1,
    this.errorMessage,
    this.previewDocNo,
  });

  DocumentState copyWith({
    bool? isLoading,
    DocumentHeaderModel? header,
    List<DocumentItemModel>? items,
    List<DocumentAttachmentModel>? attachments,
    List<DocumentApprovalModel>? approvals,
    List<DocumentHeaderModel>? registerItems,
    int? total,
    int? page,
    int? limit,
    int? totalPages,
    String? errorMessage,
    String? previewDocNo,
  }) {
    return DocumentState(
      isLoading: isLoading ?? this.isLoading,
      header: header ?? this.header,
      items: items ?? this.items,
      attachments: attachments ?? this.attachments,
      approvals: approvals ?? this.approvals,
      registerItems: registerItems ?? this.registerItems,
      total: total ?? this.total,
      page: page ?? this.page,
      limit: limit ?? this.limit,
      totalPages: totalPages ?? this.totalPages,
      errorMessage: errorMessage,
      previewDocNo: previewDocNo ?? this.previewDocNo,
    );
  }
}

class DocumentNotifier extends StateNotifier<DocumentState> {
  final ApiClient _api = ApiClient();
  final String docType;

  DocumentNotifier(this.docType) : super(DocumentState());

  Future<void> fetchPreviewDocNo() async {
    try {
      final res = await _api.dio.get('/numbering/preview/$docType');
      if (res.statusCode == 200 && res.data['success'] == true) {
        state = state.copyWith(previewDocNo: res.data['data']['docNo']);
      }
    } catch (_) {}
  }

  Future<void> fetchRegister({
    int page = 1,
    String? search,
    String? status,
    String? fromDate,
    String? toDate,
  }) async {
    state = state.copyWith(isLoading: true, errorMessage: null);
    try {
      final res = await _api.dio.get(
        '/documents/$docType/register',
        queryParameters: {
          'page': page,
          'limit': 25,
          if (search != null && search.isNotEmpty) 'search': search,
          if (status != null && status != 'ALL') 'status': status,
          if (fromDate != null && fromDate.isNotEmpty) 'fromDate': fromDate,
          if (toDate != null && toDate.isNotEmpty) 'toDate': toDate,
        },
      );

      if (res.statusCode == 200 && res.data['success'] == true) {
        final list = (res.data['data'] as List)
            .map((item) => DocumentHeaderModel.fromJson(item as Map<String, dynamic>))
            .toList();
        final meta = res.data['meta'] ?? {};

        state = state.copyWith(
          isLoading: false,
          registerItems: list,
          total: meta['total'] ?? list.length,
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

  Future<void> loadDocument(String id) async {
    state = state.copyWith(isLoading: true, errorMessage: null);
    try {
      final res = await _api.dio.get('/documents/$docType/$id');
      if (res.statusCode == 200 && res.data['success'] == true) {
        final data = res.data['data'];
        final header = DocumentHeaderModel.fromJson(data['header']);
        final items = (data['items'] as List)
            .map((item) => DocumentItemModel.fromJson(item as Map<String, dynamic>))
            .toList();
        final attachments = (data['attachments'] as List)
            .map((a) => DocumentAttachmentModel.fromJson(a as Map<String, dynamic>))
            .toList();
        final approvals = (data['approvals'] as List)
            .map((ap) => DocumentApprovalModel.fromJson(ap as Map<String, dynamic>))
            .toList();

        state = state.copyWith(
          isLoading: false,
          header: header,
          items: items,
          attachments: attachments,
          approvals: approvals,
        );
      }
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: _api.extractErrorMessage(e),
      );
    }
  }

  Future<String?> saveDocument({
    required Map<String, dynamic> header,
    required List<DocumentItemModel> items,
    String? id,
  }) async {
    state = state.copyWith(isLoading: true, errorMessage: null);
    try {
      final itemsPayload = items.map((i) => i.toJson()).toList();

      if (id != null && id.isNotEmpty) {
        final res = await _api.dio.put('/documents/$docType/$id', data: {
          'header': header,
          'items': itemsPayload,
        });
        state = state.copyWith(isLoading: false);
        return id;
      } else {
        final res = await _api.dio.post('/documents/$docType', data: {
          'header': header,
          'items': itemsPayload,
        });
        state = state.copyWith(isLoading: false);
        return res.data['data']['header']['id'];
      }
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: _api.extractErrorMessage(e),
      );
      return null;
    }
  }

  Future<bool> changeStatus(
    String id,
    String action, {
    String comments = '',
  }) async {
    state = state.copyWith(isLoading: true, errorMessage: null);
    try {
      await _api.dio.post('/documents/$docType/$id/status', data: {
        'action': action,
        'comments': comments,
      });
      await loadDocument(id);
      return true;
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: _api.extractErrorMessage(e),
      );
      return false;
    }
  }

  Future<Map<String, dynamic>?> calculateTax({
    required String unitStateCode,
    required String partyStateCode,
    required double taxableAmount,
    String? hsnCode,
    String? templateId,
  }) async {
    try {
      final res = await _api.dio.post('/tax/calculate', data: {
        'unitStateCode': unitStateCode,
        'partyStateCode': partyStateCode,
        'taxableAmount': taxableAmount,
        'hsnCode': hsnCode,
        'templateId': templateId,
      });
      if (res.statusCode == 200 && res.data['success'] == true) {
        return res.data['data'];
      }
    } catch (_) {}
    return null;
  }
}

final documentProviderFamily =
    StateNotifierProvider.family<DocumentNotifier, DocumentState, String>((ref, docType) {
  return DocumentNotifier(docType);
});
