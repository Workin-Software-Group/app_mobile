import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../notifications/services/push_service.dart';
import '../../profile/services/foto_perfil_service.dart';
import '../models/user_model.dart';
import '../repositories/auth_repository.dart';

final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => AuthRepository(),
);

typedef GoogleUserInfo = ({String nome, String email, String googleIdToken});

class AuthState {
  final UserModel? user;
  final bool isLoading;
  final String? error;
  final String activeRole;
  final GoogleUserInfo? pendingGoogleUser;
  final String? pendingVerificationEmail;

  const AuthState({
    this.user,
    this.isLoading = false,
    this.error,
    this.activeRole = 'CLIENTE',
    this.pendingGoogleUser,
    this.pendingVerificationEmail,
  });

  bool get isAuthenticated => user != null;

  AuthState copyWith({
    UserModel? user,
    bool? isLoading,
    String? error,
    String? activeRole,
    GoogleUserInfo? pendingGoogleUser,
    String? pendingVerificationEmail,
    bool clearUser = false,
    bool clearError = false,
    bool clearPendingGoogleUser = false,
    bool clearPendingVerificationEmail = false,
  }) => AuthState(
    user: clearUser ? null : (user ?? this.user),
    isLoading: isLoading ?? this.isLoading,
    error: clearError ? null : (error ?? this.error),
    activeRole: activeRole ?? this.activeRole,
    pendingGoogleUser: clearPendingGoogleUser
        ? null
        : (pendingGoogleUser ?? this.pendingGoogleUser),
    pendingVerificationEmail: clearPendingVerificationEmail
        ? null
        : (pendingVerificationEmail ?? this.pendingVerificationEmail),
  );
}

class AuthNotifier extends StateNotifier<AuthState> {
  final AuthRepository _repositorio;

  AuthNotifier(this._repositorio) : super(const AuthState());

  Future<void> init() async {
    state = state.copyWith(isLoading: true);
    try {
      final usuario = await _repositorio.getMe();
      state = usuario == null
          ? state.copyWith(isLoading: false)
          : _estadoAutenticado(usuario);
    } catch (_) {
      // Qualquer erro inesperado → vai para login
      state = state.copyWith(isLoading: false);
    }
  }

  Future<bool> loginWithGoogle() async {
    state = state.copyWith(
      isLoading: true,
      clearError: true,
      clearPendingGoogleUser: true,
    );
    try {
      final usuario = await _repositorio.loginWithGoogle();
      state = _estadoAutenticado(usuario);
      return true;
    } on GoogleUserNotFoundException catch (e) {
      state = state.copyWith(
        isLoading: false,
        pendingGoogleUser: (
          nome: e.nome,
          email: e.email,
          googleIdToken: e.googleIdToken,
        ),
        clearError: true,
      );
      return false;
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        error: _mensagemSegura(e, 'Não foi possível entrar com o Google'),
      );
      return false;
    }
  }

  void clearPendingGoogleUser() =>
      state = state.copyWith(clearPendingGoogleUser: true);

  Future<bool> registerWithGoogle({
    required String googleIdToken,
    required String tipoUsuario,
    String? telefone,
  }) async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final usuario = await _repositorio.registerWithGoogle(
        googleIdToken: googleIdToken,
        tipoUsuario: tipoUsuario,
        telefone: telefone,
      );
      state = _estadoAutenticado(usuario);
      return true;
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        error: _mensagemSegura(e, 'Não foi possível concluir o cadastro'),
      );
      return false;
    }
  }

  Future<bool> login({required String email, required String senha}) async {
    state = state.copyWith(
      isLoading: true,
      clearError: true,
      clearPendingVerificationEmail: true,
    );
    try {
      final usuario = await _repositorio.login(email: email, senha: senha);
      state = _estadoAutenticado(usuario);
      return true;
    } on ApiException catch (e) {
      if (e.code == 'EMAIL_NOT_VERIFIED') {
        state = state.copyWith(
          isLoading: false,
          pendingVerificationEmail: email,
          clearError: true,
        );
        return false;
      }
      state = state.copyWith(isLoading: false, error: e.message);
      return false;
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        error: _mensagemSegura(e, 'Não foi possível entrar'),
      );
      return false;
    }
  }

  Future<bool> register({
    required String nome,
    required String email,
    required String senha,
    required String tipoUsuario,
    String? telefone,
  }) async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final resultado = await _repositorio.register(
        nome: nome,
        email: email,
        senha: senha,
        tipoUsuario: tipoUsuario,
        telefone: telefone,
      );
      state = state.copyWith(
        isLoading: false,
        pendingVerificationEmail: resultado.email,
        clearError: true,
      );
      return true;
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        error: _mensagemSegura(e, 'Não foi possível concluir o cadastro'),
      );
      return false;
    }
  }

  Future<bool> verifyEmail({
    required String email,
    required String codigo,
  }) async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final usuario = await _repositorio.verifyEmail(
        email: email,
        codigo: codigo,
      );
      state = _estadoAutenticado(
        usuario,
      ).copyWith(clearPendingVerificationEmail: true);
      return true;
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        error: _mensagemSegura(e, 'Código inválido ou expirado'),
      );
      return false;
    }
  }

  Future<bool> resendVerification(String email) async {
    try {
      await _repositorio.resendVerification(email);
      return true;
    } catch (e) {
      state = state.copyWith(
        error: _mensagemSegura(e, 'Não foi possível reenviar o código'),
      );
      return false;
    }
  }

  void clearPendingVerificationEmail() =>
      state = state.copyWith(clearPendingVerificationEmail: true);

  Future<void> logout() async {
    await PushService.desregistrar();
    await _repositorio.logout();
    _migracaoFotoIniciada = false;
    state = const AuthState();
  }

  void switchRole(String role) {
    state = state.copyWith(activeRole: role);
  }

  void updateUser(UserModel user) => state = state.copyWith(user: user);
  void clearError() => state = state.copyWith(clearError: true);

  bool _migracaoFotoIniciada = false;

  Future<void> _migrarFotoLocal(UserModel usuario) async {
    if (_migracaoFotoIniciada) return;
    _migracaoFotoIniciada = true;
    try {
      final atualizado = await migrarFotoPerfilLocal(usuario);
      if (atualizado != null && mounted && state.user?.id == usuario.id) {
        state = state.copyWith(user: atualizado);
      }
    } catch (_) {
      // Sem conexão ou sem upload no servidor: tenta de novo no próximo login.
      _migracaoFotoIniciada = false;
    }
  }

  AuthState _estadoAutenticado(UserModel usuario) {
    unawaited(_migrarFotoLocal(usuario));
    unawaited(PushService.registrar());
    return state.copyWith(
      user: usuario,
      activeRole: usuario.isAmbos ? 'CLIENTE' : usuario.tipoUsuario,
      isLoading: false,
      clearError: true,
    );
  }

  String _mensagemSegura(Object erro, String mensagemPadrao) {
    return erro is ApiException ? erro.message : mensagemPadrao;
  }
}

final authProvider = StateNotifierProvider<AuthNotifier, AuthState>((ref) {
  return AuthNotifier(ref.read(authRepositoryProvider));
});

final currentUserProvider = Provider<UserModel?>(
  (ref) => ref.watch(authProvider).user,
);
final isAuthenticatedProvider = Provider<bool>(
  (ref) => ref.watch(authProvider).isAuthenticated,
);
final activeRoleProvider = Provider<String>(
  (ref) => ref.watch(authProvider).activeRole,
);
