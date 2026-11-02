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

typedef RegisterResult = ({String email, bool emailEnviado});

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
      final resposta = await _dio.post<Map<String, dynamic>>(
        '/auth/google',
        data: {'id_token': idToken},
      );
      return _persistirSessao(resposta.data, google: true);
    } on DioException catch (e) {
      final excecao = ApiException.fromDio(e);
      if (excecao.code == 'USER_NOT_FOUND') {
        throw GoogleUserNotFoundException(
          nome: account.displayName ?? '',
          email: account.email,
          googleIdToken: idToken,
        );
      }
      throw excecao;
    }
  }

  Future<UserModel> registerWithGoogle({
    required String googleIdToken,
    required String tipoUsuario,
    String? telefone,
  }) async {
    try {
      final resposta = await _dio.post<Map<String, dynamic>>(
        '/auth/google/register',
        data: {
          'id_token': googleIdToken,
          'tipo_usuario': tipoUsuario,
          'telefone': ?telefone,
        },
      );
      return _persistirSessao(resposta.data, google: true);
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<UserModel> login({
    required String email,
    required String senha,
  }) async {
    try {
      final resposta = await _dio.post<Map<String, dynamic>>(
        '/auth/login',
        data: {'email': email, 'senha': senha},
      );
      return _persistirSessao(resposta.data);
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<RegisterResult> register({
    required String nome,
    required String email,
    required String senha,
    required String tipoUsuario,
    String? telefone,
  }) async {
    try {
      final resposta = await _dio.post<Map<String, dynamic>>(
        '/auth/register',
        data: {
          'nome': nome,
          'email': email,
          'senha': senha,
          'tipo_usuario': tipoUsuario,
          'telefone': ?telefone,
        },
      );
      final dados = _extrairDados(resposta.data);
      return (
        email: (dados['email'] as String?) ?? email,
        emailEnviado: dados['email_enviado'] as bool? ?? true,
      );
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<UserModel> verifyEmail({
    required String email,
    required String codigo,
  }) async {
    try {
      final resposta = await _dio.post<Map<String, dynamic>>(
        '/auth/verify-email',
        data: {'email': email, 'codigo': codigo},
      );
      return _persistirSessao(resposta.data);
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<void> resendVerification(String email) async {
    try {
      await _dio.post('/auth/resend-verification', data: {'email': email});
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
    } catch (_) {
    } finally {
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

  Future<void> verifyResetCode({
    required String email,
    required String codigo,
  }) async {
    try {
      await _dio.post(
        '/auth/verify-reset-code',
        data: {'email': email, 'codigo': codigo},
      );
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<void> resetPassword({
    required String email,
    required String codigo,
    required String novaSenha,
  }) async {
    try {
      await _dio.post(
        '/auth/reset-password',
        data: {'email': email, 'codigo': codigo, 'nova_senha': novaSenha},
      );
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<UserModel?> getMe() async {
    try {
      final resposta = await _dio.get<Map<String, dynamic>>('/users/me');
      return UserModel.fromJson(_extrairDados(resposta.data));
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

  Future<UserModel> _persistirSessao(
    Map<String, dynamic>? corpo, {
    bool google = false,
  }) async {
    final dados = _extrairDados(corpo);
    final accessToken = dados['access_token'];
    final refreshToken = dados['refresh_token'];
    final dadosUsuario = dados['usuario'];

    if (accessToken is! String ||
        accessToken.isEmpty ||
        refreshToken is! String ||
        refreshToken.isEmpty ||
        dadosUsuario is! Map) {
      throw ApiException('Resposta de autenticação inválida');
    }

    final usuario = UserModel.fromJson(Map<String, dynamic>.from(dadosUsuario));
    if (usuario.id.isEmpty) {
      throw ApiException('Resposta de autenticação inválida');
    }

    await SecureStorage.saveTokens(
      accessToken: accessToken,
      refreshToken: refreshToken,
    );
    await SecureStorage.saveUserInfo(id: usuario.id, type: usuario.tipoUsuario);
    await SecureStorage.setLoginGoogle(google);
    return usuario;
  }

  Map<String, dynamic> _extrairDados(Map<String, dynamic>? corpo) {
    if (corpo == null) throw ApiException('Resposta vazia do servidor');
    final dados = corpo['data'] ?? corpo;
    if (dados is! Map) throw ApiException('Resposta inválida do servidor');
    return Map<String, dynamic>.from(dados);
  }
}
