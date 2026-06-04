import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/api_client.dart';
import '../models/user_model.dart';
import '../repositories/auth_repository.dart';

final authRepositoryProvider = Provider<AuthRepository>((ref) => AuthRepository());

typedef GoogleUserInfo = ({String nome, String email, String googleIdToken});

class AuthState {
  final UserModel? user;
  final bool isLoading;
  final String? error;
  final String activeRole; // 'CLIENTE' or 'PRESTADOR'
  final GoogleUserInfo? pendingGoogleUser;

  const AuthState({
    this.user,
    this.isLoading = false,
    this.error,
    this.activeRole = 'CLIENTE',
    this.pendingGoogleUser,
  });

  bool get isAuthenticated => user != null;

  AuthState copyWith({
    UserModel? user,
    bool? isLoading,
    String? error,
    String? activeRole,
    GoogleUserInfo? pendingGoogleUser,
    bool clearUser = false,
    bool clearError = false,
    bool clearPendingGoogleUser = false,
  }) => AuthState(
    user: clearUser ? null : (user ?? this.user),
    isLoading: isLoading ?? this.isLoading,
    error: clearError ? null : (error ?? this.error),
    activeRole: activeRole ?? this.activeRole,
    pendingGoogleUser: clearPendingGoogleUser ? null : (pendingGoogleUser ?? this.pendingGoogleUser),
  );
}

class AuthNotifier extends StateNotifier<AuthState> {
  final AuthRepository _repo;

  AuthNotifier(this._repo) : super(const AuthState());

  Future<void> init() async {
    state = state.copyWith(isLoading: true);
    try {
      final user = await _repo.getMe();
      if (user != null) {
        final role = user.isAmbos ? 'CLIENTE' : user.tipoUsuario;
        state = state.copyWith(user: user, activeRole: role, isLoading: false);
      } else {
        state = state.copyWith(isLoading: false);
      }
    } catch (_) {
      // Qualquer erro inesperado → vai para login
      state = state.copyWith(isLoading: false);
    }
  }

  Future<bool> loginWithGoogle() async {
    state = state.copyWith(isLoading: true, clearError: true, clearPendingGoogleUser: true);
    try {
      final user = await _repo.loginWithGoogle();
      final role = user.isAmbos ? 'CLIENTE' : user.tipoUsuario;
      state = state.copyWith(user: user, activeRole: role, isLoading: false);
      return true;
    } on GoogleUserNotFoundException catch (e) {
      state = state.copyWith(
        isLoading: false,
        pendingGoogleUser: (nome: e.nome, email: e.email, googleIdToken: e.googleIdToken),
        clearError: true,
      );
      return false;
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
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
      final user = await _repo.registerWithGoogle(
        googleIdToken: googleIdToken,
        tipoUsuario: tipoUsuario,
        telefone: telefone,
      );
      final role = user.isAmbos ? 'CLIENTE' : user.tipoUsuario;
      state = state.copyWith(user: user, activeRole: role, isLoading: false);
      return true;
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
      return false;
    }
  }

  Future<bool> login({required String email, required String senha}) async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final user = await _repo.login(email: email, senha: senha);
      final role = user.isAmbos ? 'CLIENTE' : user.tipoUsuario;
      state = state.copyWith(user: user, activeRole: role, isLoading: false);
      return true;
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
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
      final user = await _repo.register(
        nome: nome,
        email: email,
        senha: senha,
        tipoUsuario: tipoUsuario,
        telefone: telefone,
      );
      final role = user.isAmbos ? 'CLIENTE' : user.tipoUsuario;
      state = state.copyWith(user: user, activeRole: role, isLoading: false);
      return true;
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
      return false;
    }
  }

  Future<void> logout() async {
    await _repo.logout();
    state = const AuthState();
  }

  void switchRole(String role) {
    state = state.copyWith(activeRole: role);
  }

  void updateUser(UserModel user) => state = state.copyWith(user: user);
  void clearError() => state = state.copyWith(clearError: true);
}

final authProvider = StateNotifierProvider<AuthNotifier, AuthState>((ref) {
  return AuthNotifier(ref.read(authRepositoryProvider));
});

final currentUserProvider = Provider<UserModel?>((ref) => ref.watch(authProvider).user);
final isAuthenticatedProvider = Provider<bool>((ref) => ref.watch(authProvider).isAuthenticated);
final activeRoleProvider = Provider<String>((ref) => ref.watch(authProvider).activeRole);
