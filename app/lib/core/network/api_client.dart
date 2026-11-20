import 'package:dio/dio.dart';
import '../storage/storage_service.dart';

class ApiClient {
  static final ApiClient _instance = ApiClient._internal();
  factory ApiClient() => _instance;

  late final Dio dio;
  static const String baseUrl = 'http://localhost:3000/api';

  ApiClient._internal() {
    dio = Dio(
      BaseOptions(
        baseUrl: baseUrl,
        connectTimeout: const Duration(seconds: 15),
        receiveTimeout: const Duration(seconds: 15),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
      ),
    );

    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          final token = await StorageService.getAccessToken();
          if (token != null && token.isNotEmpty) {
            options.headers['Authorization'] = 'Bearer $token';
          }
          return handler.next(options);
        },
        onError: (DioException error, handler) async {
          if (error.response?.statusCode == 401) {
            // Attempt token refresh
            final refreshToken = await StorageService.getRefreshToken();
            if (refreshToken != null) {
              try {
                final refreshRes = await Dio().post(
                  '$baseUrl/auth/refresh',
                  data: {'refreshToken': refreshToken},
                );
                if (refreshRes.statusCode == 200 || refreshRes.statusCode == 201) {
                  final newAccessToken = refreshRes.data['data']['accessToken'];
                  await StorageService.saveTokens(
                    accessToken: newAccessToken,
                    refreshToken: refreshToken,
                  );
                  // Retry the original request
                  error.requestOptions.headers['Authorization'] = 'Bearer $newAccessToken';
                  final retryRes = await dio.fetch(error.requestOptions);
                  return handler.resolve(retryRes);
                }
              } catch (_) {
                await StorageService.clearAll();
              }
            }
          }
          return handler.next(error);
        },
      ),
    );
  }

  String extractErrorMessage(dynamic error) {
    if (error is DioException) {
      if (error.response?.data != null) {
        final data = error.response!.data;
        if (data is Map && data.containsKey('message')) {
          if (data['message'] is List) {
            return (data['message'] as List).join(', ');
          }
          return data['message'].toString();
        }
      }
      return error.message ?? 'Network error occurred';
    }
    return error.toString();
  }
}
