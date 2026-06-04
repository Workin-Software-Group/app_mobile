import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_text_field.dart';
import '../providers/auth_provider.dart';

class RegisterScreen extends ConsumerStatefulWidget {
  final String? prefilledNome;
  final String? prefilledEmail;
  final bool fromGoogle;

  const RegisterScreen({
    super.key,
    this.prefilledNome,
    this.prefilledEmail,
    this.fromGoogle = false,
  });

  @override
  ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends ConsumerState<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nomeCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _telefoneCtrl = TextEditingController();
  final _senhaCtrl = TextEditingController();
  final _confirmaSenhaCtrl = TextEditingController();
  String _tipoUsuario = 'CLIENTE';
  bool _aceitouTermos = false;

  @override
  void initState() {
    super.initState();
    if (widget.prefilledNome != null) _nomeCtrl.text = widget.prefilledNome!;
    if (widget.prefilledEmail != null) _emailCtrl.text = widget.prefilledEmail!;
  }

  @override
  void dispose() {
    _nomeCtrl.dispose();
    _emailCtrl.dispose();
    _telefoneCtrl.dispose();
    _senhaCtrl.dispose();
    _confirmaSenhaCtrl.dispose();
    super.dispose();
  }

  Future<void> _register() async {
    if (!_formKey.currentState!.validate()) return;
    if (!_aceitouTermos) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Aceite os termos de uso para continuar')),
      );
      return;
    }

    final telefone = _telefoneCtrl.text.trim().isEmpty ? null : _telefoneCtrl.text.trim();
    bool ok;

    if (widget.fromGoogle) {
      final googleIdToken = ref.read(authProvider).pendingGoogleUser?.googleIdToken;
      if (googleIdToken == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Sessão do Google expirada. Tente novamente.')),
        );
        return;
      }
      ok = await ref.read(authProvider.notifier).registerWithGoogle(
        googleIdToken: googleIdToken,
        tipoUsuario: _tipoUsuario,
        telefone: telefone,
      );
    } else {
      ok = await ref.read(authProvider.notifier).register(
        nome: _nomeCtrl.text.trim(),
        email: _emailCtrl.text.trim(),
        senha: _senhaCtrl.text,
        tipoUsuario: _tipoUsuario,
        telefone: telefone,
      );
    }

    if (!mounted) return;
    if (ok) {
      ref.read(authProvider.notifier).clearPendingGoogleUser();
      final user = ref.read(authProvider).user!;
      if (user.isAmbos) {
        context.go('/role-selection');
      } else if (user.isPrestador) {
        context.go('/provider');
      } else {
        context.go('/client');
      }
    } else {
      final error = ref.read(authProvider).error;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error ?? 'Erro ao criar conta'), backgroundColor: AppColors.error),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isLoading = ref.watch(authProvider).isLoading;
    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(
        title: const Text('Criar conta'),
        leading: BackButton(onPressed: () => context.pop()),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AppTextField(
                label: 'NOME COMPLETO',
                hint: 'Seu nome',
                controller: _nomeCtrl,
                textInputAction: TextInputAction.next,
                validator: (v) => (v == null || v.trim().isEmpty) ? 'Informe seu nome' : null,
              ),
              const SizedBox(height: 16),
              AppTextField(
                label: 'E-MAIL',
                hint: 'seu@email.com',
                controller: _emailCtrl,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.next,
                readOnly: widget.fromGoogle,
                suffixIcon: widget.fromGoogle
                    ? const Icon(Icons.verified_rounded, color: Colors.green, size: 18)
                    : null,
                validator: (v) {
                  if (v == null || v.isEmpty) return 'Informe o e-mail';
                  if (!v.contains('@')) return 'E-mail inválido';
                  return null;
                },
              ),
              const SizedBox(height: 16),
              AppTextField(
                label: 'TELEFONE',
                hint: '(11) 99999-9999',
                controller: _telefoneCtrl,
                keyboardType: TextInputType.phone,
                textInputAction: TextInputAction.next,
              ),
              if (!widget.fromGoogle) ...[
                const SizedBox(height: 16),
                AppTextField(
                  label: 'SENHA',
                  hint: 'Mínimo 8 caracteres',
                  controller: _senhaCtrl,
                  obscureText: true,
                  textInputAction: TextInputAction.next,
                  validator: (v) {
                    if (v == null || v.length < 8) return 'Mínimo 8 caracteres';
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                AppTextField(
                  label: 'CONFIRMAR SENHA',
                  hint: '••••••••',
                  controller: _confirmaSenhaCtrl,
                  obscureText: true,
                  textInputAction: TextInputAction.done,
                  validator: (v) {
                    if (v != _senhaCtrl.text) return 'As senhas não coincidem';
                    return null;
                  },
                ),
              ],
              const SizedBox(height: 24),
              const Text(
                'COMO VOCÊ QUER USAR O WORKIN?',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.textSecondary, letterSpacing: 0.5),
              ),
              const SizedBox(height: 12),
              _RoleSelector(
                value: _tipoUsuario,
                onChanged: (v) => setState(() => _tipoUsuario = v),
              ),
              const SizedBox(height: 24),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Checkbox(
                    value: _aceitouTermos,
                    onChanged: (v) => setState(() => _aceitouTermos = v ?? false),
                    activeColor: AppColors.primary,
                  ),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.only(top: 10),
                      child: RichText(
                        text: const TextSpan(
                          style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
                          children: [
                            TextSpan(text: 'Aceito os '),
                            TextSpan(
                              text: 'Termos de Uso',
                              style: TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.w600, decoration: TextDecoration.underline),
                            ),
                            TextSpan(text: ' e a '),
                            TextSpan(
                              text: 'Política de Privacidade',
                              style: TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.w600, decoration: TextDecoration.underline),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              AppButton(label: 'Criar conta →', onPressed: _register, isLoading: isLoading),
              const SizedBox(height: 24),
              Center(
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text('Já tem conta? ', style: TextStyle(color: AppColors.textSecondary)),
                    GestureDetector(
                      onTap: () => context.pop(),
                      child: const Text('Entrar', style: TextStyle(fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }
}

class _RoleSelector extends StatelessWidget {
  final String value;
  final void Function(String) onChanged;

  const _RoleSelector({required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        _RoleCard(
          title: 'Quero contratar serviços',
          subtitle: 'Encontre profissionais perto de você, peça orçamentos e contrate em poucos toques.',
          icon: Icons.search_rounded,
          value: 'CLIENTE',
          groupValue: value,
          badge: 'MAIS USADO',
          onTap: () => onChanged('CLIENTE'),
        ),
        const SizedBox(height: 10),
        _RoleCard(
          title: 'Quero oferecer serviços',
          subtitle: 'Crie seu perfil profissional, receba pedidos na sua área e ganhe avaliações.',
          icon: Icons.handyman_rounded,
          value: 'PRESTADOR',
          groupValue: value,
          onTap: () => onChanged('PRESTADOR'),
        ),
        const SizedBox(height: 10),
        _RoleCard(
          title: 'Os dois — sou versátil',
          subtitle: 'Use os dois lados da plataforma com um único cadastro e troque a qualquer hora.',
          icon: Icons.bolt_rounded,
          value: 'AMBOS',
          groupValue: value,
          onTap: () => onChanged('AMBOS'),
        ),
      ],
    );
  }
}

class _RoleCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final String value;
  final String groupValue;
  final String? badge;
  final VoidCallback onTap;

  const _RoleCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.value,
    required this.groupValue,
    required this.onTap,
    this.badge,
  });

  @override
  Widget build(BuildContext context) {
    final selected = value == groupValue;
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: selected ? AppColors.dark : AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: selected ? AppColors.dark : AppColors.border,
            width: selected ? 2 : 1,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: selected ? AppColors.primary : AppColors.surfaceVariant,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: selected ? AppColors.dark : AppColors.textSecondary, size: 22),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          title,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: selected ? Colors.white : AppColors.textPrimary,
                          ),
                        ),
                      ),
                      if (badge != null)
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: AppColors.primary,
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            badge!,
                            style: const TextStyle(fontSize: 9, fontWeight: FontWeight.w700, color: AppColors.dark),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontSize: 12,
                      color: selected ? Colors.white70 : AppColors.textSecondary,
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
