import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_text_field.dart';
import '../providers/auth_provider.dart';
import '../../../core/widgets/workin_icon.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailCtrl = TextEditingController();
  final _senhaCtrl = TextEditingController();

  @override
  void dispose() {
    _emailCtrl.dispose();
    _senhaCtrl.dispose();
    super.dispose();
  }

  Future<void> _loginWithGoogle() async {
    final autenticado = await ref.read(authProvider.notifier).loginWithGoogle();
    if (!mounted) return;
    if (autenticado) {
      _redirecionarUsuarioAutenticado();
    } else {
      final estadoAutenticacao = ref.read(authProvider);
      final usuarioPendente = estadoAutenticacao.pendingGoogleUser;
      if (usuarioPendente != null) {
        // Não limpa pendingGoogleUser aqui — RegisterScreen precisa do googleIdToken
        final uriCadastro = Uri(
          path: '/register',
          queryParameters: {
            'nome': usuarioPendente.nome,
            'email': usuarioPendente.email,
            'from_google': '1',
          },
        );
        context.push(uriCadastro.toString());
        return;
      }
      final erro = estadoAutenticacao.error;
      if (erro != null && !erro.contains('cancelado')) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(erro), backgroundColor: AppColors.error),
        );
      }
    }
  }

  Future<void> _login() async {
    if (!_formKey.currentState!.validate()) return;
    final autenticado = await ref
        .read(authProvider.notifier)
        .login(
          email: _emailCtrl.text.trim().toLowerCase(),
          senha: _senhaCtrl.text,
        );
    if (!mounted) return;
    if (autenticado) {
      _redirecionarUsuarioAutenticado();
    } else {
      final estadoAutenticacao = ref.read(authProvider);
      final emailPendente = estadoAutenticacao.pendingVerificationEmail;
      if (emailPendente != null) {
        context.push(
          Uri(
            path: '/verify-email',
            queryParameters: {'email': emailPendente},
          ).toString(),
        );
        return;
      }
      final error = estadoAutenticacao.error;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error ?? 'Erro ao fazer login'),
          backgroundColor: AppColors.error,
        ),
      );
    }
  }

  void _redirecionarUsuarioAutenticado() {
    final usuario = ref.read(authProvider).user;
    if (usuario == null) return;

    if (usuario.isAmbos) {
      context.go('/role-selection');
    } else if (usuario.isPrestador) {
      context.go('/provider');
    } else {
      context.go(
        usuario.onboardingClienteConcluido
            ? '/client'
            : '/onboarding/client-basic-profile',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final carregando = ref.watch(authProvider).isLoading;

    return Scaffold(
      backgroundColor: AppColors.surface,
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(24, 24, 24, 8),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Container(
                            width: 56,
                            height: 56,
                            decoration: BoxDecoration(
                              color: Colors.transparent,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Image.asset(
                              'assets/images/logo_simbolo.png',
                              width: 56,
                              height: 56,
                            ),
                          ),
                          const SizedBox(width: 8),
                          const Text(
                            'workin.',
                            style: TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w800,
                              color: AppColors.textPrimary,
                              letterSpacing: -0.5,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 28),
                      const Text(
                        'Bem-vindo\nde volta.',
                        style: TextStyle(
                          fontSize: 32,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                          height: 1.1,
                          letterSpacing: -0.5,
                        ),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Encontre o profissional certo em segundos.',
                        style: TextStyle(
                          fontSize: 15,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 28),
                      AppTextField(
                        label: 'E-MAIL',
                        hint: 'seu@email.com',
                        controller: _emailCtrl,
                        keyboardType: TextInputType.emailAddress,
                        textInputAction: TextInputAction.next,
                        prefixIcon: const WorkinIcon(
                          WorkinIcons.email,
                          color: AppColors.textTertiary,
                          size: 20,
                        ),
                        validator: (v) {
                          final email = v?.trim() ?? '';
                          if (email.isEmpty) return 'Informe o e-mail';
                          if (!RegExp(
                            r'^[^\s@]+@[^\s@]+\.[^\s@]+$',
                          ).hasMatch(email)) {
                            return 'E-mail inválido';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 16),
                      AppTextField(
                        label: 'SENHA',
                        hint: '••••••••',
                        controller: _senhaCtrl,
                        obscureText: true,
                        textInputAction: TextInputAction.done,
                        prefixIcon: const WorkinIcon(
                          WorkinIcons.cadeado,
                          color: AppColors.textTertiary,
                          size: 20,
                        ),
                        validator: (v) {
                          if (v == null || v.isEmpty) return 'Informe a senha';
                          return null;
                        },
                      ),
                      const SizedBox(height: 4),
                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton(
                          onPressed: () => context.push('/forgot-password'),
                          child: const Text(
                            'Esqueci minha senha',
                            style: TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: 13,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      AppButton(
                        label: 'Entrar →',
                        onPressed: _login,
                        isLoading: carregando,
                      ),
                      const SizedBox(height: 24),
                      Row(
                        children: [
                          const Expanded(child: Divider()),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                            child: Text(
                              'OU CONTINUE COM',
                              style: TextStyle(
                                fontSize: 11,
                                color: AppColors.textTertiary,
                                letterSpacing: 1,
                              ),
                            ),
                          ),
                          const Expanded(child: Divider()),
                        ],
                      ),
                      const SizedBox(height: 16),
                      _SocialButton(
                        label: 'Google',
                        icon: Icons.g_mobiledata_rounded,
                        onPressed: carregando ? null : _loginWithGoogle,
                      ),
                    ],
                  ),
                ),
              ),
            ),
            // Fora da rolagem: sempre visível, em qualquer tamanho de tela.
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 16),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'Não tem conta? ',
                    style: TextStyle(color: AppColors.textSecondary),
                  ),
                  TextButton(
                    onPressed: () => context.push('/register'),
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      minimumSize: const Size(0, 40),
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    child: const Text(
                      'Criar conta',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SocialButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final VoidCallback? onPressed;

  const _SocialButton({
    required this.label,
    required this.icon,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: OutlinedButton.icon(
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          padding: const EdgeInsets.symmetric(vertical: 14),
          side: const BorderSide(color: AppColors.border),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
        icon: Icon(icon, color: AppColors.textSecondary, size: 22),
        label: Text(
          label,
          style: const TextStyle(
            fontSize: 14,
            color: AppColors.textSecondary,
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
    );
  }
}
