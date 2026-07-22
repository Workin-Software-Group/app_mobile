import 'package:dio/dio.dart';
import 'package:google_sign_in/google_sign_in.dart';
import '../../../core/network/api_client.dart';
import '../../../core/storage/secure_storage.dart';
import '../models/user_model.dart';

class GoogleUserNotFoundException implements Exception {
  final String nome;
  final String email;
  final String googleIdToken;

  const GoogleUserNotFoundException({
    required this.nome,
    required this.email,
    required this.googleIdToken,
  });

  @override
  String toString() => 'Usuario Google nao cadastrado';
}

class AuthRepository {
  final Dio _dio = ApiClient.dio;

  static const _googleWebClientId =
      '702329625996-8hdfoiais95hqvo52r5og2ep7k551kqr.apps.googleusercontent.com';

  Future<UserModel> loginWithGoogle() async {
    final googleSignIn = GoogleSignIn(serverClientId: _googleWebClientId);
    await googleSignIn.signOut();
    final account = await googleSignIn.signIn();
    if (account == null) throw ApiException('Login com Google cancelado');

    final auth = await account.authentication;
    final idToken = auth.idToken;
    if (idToken == null) throw ApiException('Falha ao obter token do Google');

    try {
      final res = await _dio.post('/auth/google', data: {'id_token': idToken});
      final data = res.data['data'] ?? res.data;
      await SecureStorage.saveTokens(
        accessToken: data['access_token'],
        refreshToken: data['refresh_token'],
      );
      final user = UserModel.fromJson(data['usuario'] ?? data);
      await SecureStorage.saveUserInfo(id: user.id, type: user.tipoUsuario);
      return user;
    } on DioException catch (e) {
      final status = e.response?.statusCode;
      if (status != null && status >= 400 && status < 500) {
        throw GoogleUserNotFoundException(
          nome: account.displayName ?? '',
          email: account.email,
          googleIdToken: idToken,
        );
      }
      throw ApiException.fromDio(e);
    }
  }

  Future<UserModel> registerWithGoogle({
    required String googleIdToken,
    required String tipoUsuario,
    String? telefone,
  }) async {
    try {
      final res = await _dio.post('/auth/google/register', data: {
        'id_token': googleIdToken,
        'tipo_usuario': tipoUsuario,
        'telefone': ?telefone,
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
        'telefone': ?telefone,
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

  Future<void> verifyResetCode({required String email, required String codigo}) async {
    try {
      await _dio.post('/auth/verify-reset-code', data: {'email': email, 'codigo': codigo});
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<void> resetPassword({required String email, required String codigo, required String novaSenha}) async {
    try {
      await _dio.post('/auth/reset-password', data: {'email': email, 'codigo': codigo, 'nova_senha': novaSenha});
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
          e.type == DioExceptionType.unknown) {
        return null;
      }
      return null; // qualquer erro na splash → vai para login
    } catch (_) {
      return null;
    }
  }
}
