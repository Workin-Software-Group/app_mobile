import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_colors.dart';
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
      } else if (usuario.onboardingClienteConcluido) {
        if (mounted) context.go('/client');
      } else {
        if (mounted) context.go('/onboarding/client-basic-profile');
      }
    } else {
      context.go('/login');
    }
  }

  @override
  void dispose() {
    _controladorAnimacao.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bottomPad = MediaQuery.of(context).padding.bottom;
    return Scaffold(
      backgroundColor: AppColors.dark,
      body: Stack(
        children: [
          Center(
            child: FadeTransition(
              opacity: _animacaoOpacidade,
              child: ScaleTransition(
                scale: _animacaoEscala,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Image.asset(
                      'assets/images/logo_simbolo_branco.png',
                      width: 80,
                      height: 80,
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'workin',
                      style: TextStyle(
                        fontSize: 32,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                        letterSpacing: -1,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Positioned(
            bottom: bottomPad + 32,
            left: 0,
            right: 0,
            child: FadeTransition(
              opacity: _animacaoOpacidade,
              child: const Text(
                'Serviços de confiança, perto de você',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 13,
                  color: AppColors.textTertiary,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
