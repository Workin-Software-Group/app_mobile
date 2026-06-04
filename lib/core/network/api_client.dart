import 'package:dio/dio.dart';
import '../storage/secure_storage.dart';

class ApiClient {
  // 10.0.2.2   → Android Emulator (aponta para 127.0.0.1 do PC)
  // 192.168.1.14 → Celular físico na mesma rede Wi-Fi
  static const String baseUrl = 'http://192.168.0.232:8000/api/v1';

  static Dio? _dio;

  static Dio get dio {
    _dio ??= _createDio();
    return _dio!;
  }

  static Dio _createDio() {
    final dio = Dio(BaseOptions(
      baseUrl: baseUrl,
      connectTimeout: const Duration(seconds: 30),
      receiveTimeout: const Duration(seconds: 30),
      headers: {'Content-Type': 'application/json', 'Accept': 'application/json'},
    ));

    dio.interceptors.add(AuthInterceptor());
    dio.interceptors.add(LogInterceptor(
      request: true,
      responseBody: true,
      error: true,
      requestBody: true,
    ));

    return dio;
  }

  static void reset() => _dio = null;
}

class AuthInterceptor extends Interceptor {
  @override
  Future<void> onRequest(RequestOptions options, RequestInterceptorHandler handler) async {
    final token = await SecureStorage.getAccessToken();
    if (token != null) {
      options.headers['Authorization'] = 'Bearer $token';
    }
    handler.next(options);
  }

  @override
  Future<void> onError(DioException err, ErrorInterceptorHandler handler) async {
    if (err.response?.statusCode == 401) {
      final refreshed = await _tryRefresh();
      if (refreshed) {
        final opts = err.requestOptions;
        final token = await SecureStorage.getAccessToken();
        opts.headers['Authorization'] = 'Bearer $token';
        try {
          final response = await ApiClient.dio.fetch(opts);
          handler.resolve(response);
          return;
        } catch (_) {}
      }
      await SecureStorage.clear();
    }
    handler.next(err);
  }

  Future<bool> _tryRefresh() async {
    final refreshToken = await SecureStorage.getRefreshToken();
    if (refreshToken == null) return false;
    try {
      final response = await Dio().post(
        '${ApiClient.baseUrl}/auth/refresh',
        data: {'refresh_token': refreshToken},
      );
      final data = response.data['data'] ?? response.data;
      await SecureStorage.saveTokens(
        accessToken: data['access_token'],
        refreshToken: refreshToken,
      );
      return true;
    } catch (_) {
      return false;
    }
  }
}

class GoogleUserNotFoundException implements Exception {
  final String nome;
  final String email;
  final String googleIdToken;
  GoogleUserNotFoundException({required this.nome, required this.email, required this.googleIdToken});
}

class ApiException implements Exception {
  final String message;
  final String? code;
  final int? statusCode;

  ApiException(this.message, {this.code, this.statusCode});

  factory ApiException.fromDio(DioException e) {
    final data = e.response?.data;
    String message = 'Erro de conexão';
    String? code;

    if (data is Map && data['error'] != null) {
      message = data['error']['message'] ?? message;
      code = data['error']['code'];
    } else if (e.type == DioExceptionType.connectionTimeout) {
      message = 'Tempo de conexão esgotado';
    } else if (e.type == DioExceptionType.receiveTimeout) {
      message = 'Tempo de resposta esgotado';
    } else if (e.response?.statusCode == 404) {
      message = 'Recurso não encontrado';
    } else if (e.response?.statusCode == 403) {
      message = 'Sem permissão para esta ação';
    } else if (e.response?.statusCode == 429) {
      message = 'Muitas tentativas. Aguarde um momento.';
    }

    return ApiException(message, code: code, statusCode: e.response?.statusCode);
  }

  @override
  String toString() => message;
}
