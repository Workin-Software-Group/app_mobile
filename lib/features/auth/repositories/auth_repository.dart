import 'package:dio/dio.dart';
import '../../../core/network/api_client.dart';
import '../../../core/storage/secure_storage.dart';
import '../models/user_model.dart';

class AuthRepository {
  final Dio _dio = ApiClient.dio;

  Future<UserModel> login({required String email, required String senha}) async {
    try {
      final res = await _dio.post('/auth/login', data: {'email': email, 'senha': senha});
      final data = res.data['data'] ?? res.data;
      await SecureStorage.saveTokens(
        accessToken: data['access_token'],
        refreshToken: data['refresh_token'],
      );
      final user = UserModel.fromJson(data['usuario'] ?? data);
      await SecureStorage.saveUserInfo(id: user.id, type: user.tipoUsuario);
      return user;
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<UserModel> register({
    required String nome,
    required String email,
    required String senha,
    required String tipoUsuario,
    String? telefone,
  }) async {
    try {
      final res = await _dio.post('/auth/register', data: {
        'nome': nome,
        'email': email,
        'senha': senha,
        'tipo_usuario': tipoUsuario,
        if (telefone != null) 'telefone': telefone,
      });
      final data = res.data['data'] ?? res.data;
      await SecureStorage.saveTokens(
        accessToken: data['access_token'],
        refreshToken: data['refresh_token'],
      );
      final user = UserModel.fromJson(data['usuario'] ?? data);
      await SecureStorage.saveUserInfo(id: user.id, type: user.tipoUsuario);
      return user;
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<void> logout() async {
    try {
      final refreshToken = await SecureStorage.getRefreshToken();
      if (refreshToken != null) {
        await _dio.post('/auth/logout', data: {'refresh_token': refreshToken});
      }
    } catch (_) {} finally {
      await SecureStorage.clear();
    }
  }

  Future<void> forgotPassword(String email) async {
    try {
      await _dio.post('/auth/forgot-password', data: {'email': email});
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<void> resetPassword({required String token, required String novaSenha}) async {
    try {
      await _dio.post('/auth/reset-password', data: {'token': token, 'nova_senha': novaSenha});
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<UserModel?> getMe() async {
    try {
      final res = await _dio.get('/users/me');
      final data = res.data['data'] ?? res.data;
      return UserModel.fromJson(data);
    } on DioException catch (e) {
      // 401 = token inválido → não logado
      // timeout/sem rede → tratar como não logado (backend pode estar offline)
      if (e.response?.statusCode == 401) return null;
      if (e.type == DioExceptionType.connectionTimeout ||
          e.type == DioExceptionType.receiveTimeout ||
          e.type == DioExceptionType.connectionError ||
          e.type == DioExceptionType.unknown) return null;
      return null; // qualquer erro na splash → vai para login
    } catch (_) {
      return null;
    }
  }
}
