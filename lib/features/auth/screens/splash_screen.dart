import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/network/api_client.dart';
import '../providers/auth_provider.dart';

class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controladorAnimacao;
  late final Animation<double> _animacaoOpacidade;
  late final Animation<double> _animacaoEscala;

  @override
  void initState() {
    super.initState();
    _controladorAnimacao = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );
    _animacaoOpacidade = CurvedAnimation(
      parent: _controladorAnimacao,
      curve: Curves.easeIn,
    );
    _animacaoEscala = Tween<double>(begin: 0.8, end: 1.0).animate(
      CurvedAnimation(parent: _controladorAnimacao, curve: Curves.elasticOut),
    );
    _controladorAnimacao.forward();
    _inicializarApp();
  }

  Future<void> _inicializarApp() async {
    await Future.delayed(const Duration(milliseconds: 1200));
    await ref.read(authProvider.notifier).init();
    if (!mounted) return;
    final autenticacao = ref.read(authProvider);
    if (autenticacao.isAuthenticated) {
      final usuario = autenticacao.user!;
      if (usuario.isAmbos) {
        context.go('/role-selection');
      } else if (usuario.isPrestador) {
        context.go('/provider');
      } else if (await _hasCompletedClientRegistration(usuario.cpf)) {
        context.go('/client');
      } else {
        await ref.read(authProvider.notifier).logout();
        if (mounted) context.go('/login');
      }
    } else {
      context.go('/login');
    }
  }

  Future<bool> _hasCompletedClientRegistration(String? cpf) async {
    if (cpf == null || cpf.trim().isEmpty) return false;
    try {
      final response = await ApiClient.dio.get('/addresses');
      final data = response.data['data'] ?? response.data;
      final addresses = data is Map
          ? data['addresses'] ?? data['data'] ?? const []
          : data;
      return addresses is List && addresses.isNotEmpty;
    } catch (_) {
      return false;
    }
  }

  @override
  void dispose() {
    _controladorAnimacao.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.dark,
      body: Center(
        child: FadeTransition(
          opacity: _animacaoOpacidade,
          child: ScaleTransition(
            scale: _animacaoEscala,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 128,
                  height: 128,
                  decoration: BoxDecoration(
                    color: Colors.transparent,
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: Image.asset(
                    'assets/images/workin_logo.png',
                    width: 128,
                    height: 128,
                  ),
                ),
                const SizedBox(height: 20),
                const Text(
                  'workin.',
                  style: TextStyle(
                    fontSize: 36,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                    letterSpacing: -1,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'SERVIÇOS · SOB MEDIDA · PERTO DE VOCÊ',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w500,
                    color: AppColors.textTertiary,
                    letterSpacing: 2,
                  ),
                ),
                const SizedBox(height: 60),
                const SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: AppColors.primary,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
