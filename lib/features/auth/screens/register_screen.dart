import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mask_text_input_formatter/mask_text_input_formatter.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_text_field.dart';
import '../providers/auth_provider.dart';

class RegisterScreen extends ConsumerStatefulWidget {
  final String? nomePreenchido;
  final String? emailPreenchido;
  final bool cadastroGoogle;

  const RegisterScreen({
    super.key,
    this.nomePreenchido,
    this.emailPreenchido,
    this.cadastroGoogle = false,
  });

  @override
  ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends ConsumerState<RegisterScreen> {
  final _chaveFormulario = GlobalKey<FormState>();
  final _controladorNome = TextEditingController();
  final _controladorEmail = TextEditingController();
  final _controladorTelefone = TextEditingController();
  final _controladorSenha = TextEditingController();
  final _controladorConfirmacaoSenha = TextEditingController();
  final _mascaraTelefone = MaskTextInputFormatter(
    mask: '(##) #####-####',
    filter: {'#': RegExp(r'[0-9]')},
    type: MaskAutoCompletionType.lazy,
  );
  String _tipoUsuario = 'CLIENTE';
  bool _aceitouTermos = false;

  @override
  void initState() {
    super.initState();
    if (widget.nomePreenchido != null) {
      _controladorNome.text = widget.nomePreenchido!;
    }
    if (widget.emailPreenchido != null) {
      _controladorEmail.text = widget.emailPreenchido!;
    }
  }

  @override
  void dispose() {
    _controladorNome.dispose();
    _controladorEmail.dispose();
    _controladorTelefone.dispose();
    _controladorSenha.dispose();
    _controladorConfirmacaoSenha.dispose();
    super.dispose();
  }

  String? _validarNome(String? valor) {
    final nome = valor?.trim() ?? '';
    if (nome.isEmpty) return 'Informe seu nome completo';
    if (nome.length < 3) return 'O nome deve ter pelo menos 3 caracteres';
    if (!RegExp(r"^[A-Za-zÀ-ÖØ-öø-ÿ' -]+$").hasMatch(nome)) {
      return 'O nome contém caracteres inválidos';
    }
    return null;
  }

  String? _validarEmail(String? valor) {
    final email = valor?.trim() ?? '';
    if (email.isEmpty) return 'Informe o e-mail';
    final formatoEmail = RegExp(
      r"^[A-Za-z0-9.!#$%&'*+/=?^_`{|}~-]+@[A-Za-z0-9](?:[A-Za-z0-9-]{0,61}[A-Za-z0-9])?(?:\.[A-Za-z0-9](?:[A-Za-z0-9-]{0,61}[A-Za-z0-9])?)+$",
    );
    if (email.length > 254 || !formatoEmail.hasMatch(email)) {
      return 'Informe um e-mail válido';
    }
    return null;
  }

  String? _validarTelefone(String? valor) {
    final digitos = (valor ?? '').replaceAll(RegExp(r'\D'), '');
    if (digitos.isEmpty) return 'Informe seu celular';
    if (digitos.length != 11) return 'Informe DDD e celular com 11 dígitos';
    if (digitos[2] != '9') return 'Informe um número de celular válido';
    if (RegExp(r'^(\d)\1+$').hasMatch(digitos)) {
      return 'Informe um número de celular válido';
    }
    return null;
  }

  String? _validarSenha(String? valor) {
    final senha = valor ?? '';
    if (senha.length < 8) return 'Use pelo menos 8 caracteres';
    if (!RegExp(r'[A-Z]').hasMatch(senha)) {
      return 'Inclua pelo menos uma letra maiúscula';
    }
    if (!RegExp(r'[a-z]').hasMatch(senha)) {
      return 'Inclua pelo menos uma letra minúscula';
    }
    if (!RegExp(r'[0-9]').hasMatch(senha)) {
      return 'Inclua pelo menos um número';
    }
    if (!RegExp(r'[!@#$%^&*(),.?":{}|<>\-_=+\[\]\\/;]').hasMatch(senha)) {
      return 'Inclua pelo menos um caractere especial';
    }
    if (senha.contains(RegExp(r'\s'))) return 'A senha não pode conter espaços';
    return null;
  }

  Future<void> _register() async {
    if (!_chaveFormulario.currentState!.validate()) return;
    if (!_aceitouTermos) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Aceite os termos de uso para continuar')),
      );
      return;
    }

    final telefone = _mascaraTelefone.getUnmaskedText();
    final telefoneParaEnvio = telefone.isEmpty ? null : telefone;
    bool cadastroRealizado;

    if (widget.cadastroGoogle) {
      final googleIdToken = ref
          .read(authProvider)
          .pendingGoogleUser
          ?.googleIdToken;
      if (googleIdToken == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Sessão do Google expirada. Tente novamente.'),
          ),
        );
        return;
      }
      cadastroRealizado = await ref
          .read(authProvider.notifier)
          .registerWithGoogle(
            googleIdToken: googleIdToken,
            tipoUsuario: _tipoUsuario,
            telefone: telefoneParaEnvio,
          );
    } else {
      cadastroRealizado = await ref
          .read(authProvider.notifier)
          .register(
            nome: _controladorNome.text.trim(),
            email: _controladorEmail.text.trim().toLowerCase(),
            senha: _controladorSenha.text,
            tipoUsuario: _tipoUsuario,
            telefone: telefoneParaEnvio,
          );
    }

    if (!mounted) return;
    if (cadastroRealizado) {
      ref.read(authProvider.notifier).clearPendingGoogleUser();
      final user = ref.read(authProvider).user!;
      if (user.isAmbos) {
        context.go('/role-selection');
      } else if (user.isPrestador) {
        context.go('/provider/professional-profile/onboarding');
      } else {
        context.go('/client');
      }
    } else {
      final erro = ref.read(authProvider).error;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(erro ?? 'Erro ao criar conta'),
          backgroundColor: AppColors.error,
        ),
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
          key: _chaveFormulario,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'COMO VOCÊ QUER USAR O WORKIN?',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textSecondary,
                  letterSpacing: 0.5,
                ),
              ),
              const SizedBox(height: 12),
              _SeletorTipoConta(
                valor: _tipoUsuario,
                aoAlterar: (valor) => setState(() => _tipoUsuario = valor),
              ),
              const SizedBox(height: 28),
              Text(
                _tipoUsuario == 'PRESTADOR'
                    ? 'DADOS INICIAIS DO PRESTADOR'
                    : 'DADOS DA CONTA',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textSecondary,
                  letterSpacing: 0.5,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                _tipoUsuario == 'PRESTADOR'
                    ? 'Depois de criar a conta, você informará sua localização, área de atendimento e serviços oferecidos.'
                    : 'Preencha seus dados para começar a contratar serviços.',
                style: const TextStyle(
                  fontSize: 13,
                  color: AppColors.textSecondary,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 20),
              AppTextField(
                label: 'NOME COMPLETO',
                hint: 'Seu nome',
                controller: _controladorNome,
                textInputAction: TextInputAction.next,
                validator: _validarNome,
              ),
              const SizedBox(height: 16),
              AppTextField(
                label: 'E-MAIL',
                hint: 'seu@email.com',
                controller: _controladorEmail,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.next,
                readOnly: widget.cadastroGoogle,
                suffixIcon: widget.cadastroGoogle
                    ? const Icon(
                        Icons.verified_rounded,
                        color: Colors.green,
                        size: 18,
                      )
                    : null,
                validator: _validarEmail,
              ),
              const SizedBox(height: 16),
              AppTextField(
                label: 'TELEFONE',
                hint: '(11) 99999-9999',
                controller: _controladorTelefone,
                keyboardType: TextInputType.phone,
                textInputAction: TextInputAction.next,
                inputFormatters: [_mascaraTelefone],
                validator: _validarTelefone,
              ),
              if (!widget.cadastroGoogle) ...[
                const SizedBox(height: 16),
                AppTextField(
                  label: 'SENHA',
                  hint: 'Mínimo 8 caracteres',
                  controller: _controladorSenha,
                  obscureText: true,
                  textInputAction: TextInputAction.next,
                  validator: _validarSenha,
                ),
                const SizedBox(height: 16),
                AppTextField(
                  label: 'CONFIRMAR SENHA',
                  hint: '••••••••',
                  controller: _controladorConfirmacaoSenha,
                  obscureText: true,
                  textInputAction: TextInputAction.done,
                  validator: (v) {
                    if (v == null || v.isEmpty) {
                      return 'Confirme sua senha';
                    }
                    if (v != _controladorSenha.text) {
                      return 'As senhas não coincidem';
                    }
                    return null;
                  },
                ),
              ],
              const SizedBox(height: 24),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Checkbox(
                    value: _aceitouTermos,
                    onChanged: (v) =>
                        setState(() => _aceitouTermos = v ?? false),
                    activeColor: AppColors.primary,
                  ),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.only(top: 10),
                      child: RichText(
                        text: const TextSpan(
                          style: TextStyle(
                            fontSize: 13,
                            color: AppColors.textSecondary,
                          ),
                          children: [
                            TextSpan(text: 'Aceito os '),
                            TextSpan(
                              text: 'Termos de Uso',
                              style: TextStyle(
                                color: AppColors.textPrimary,
                                fontWeight: FontWeight.w600,
                                decoration: TextDecoration.underline,
                              ),
                            ),
                            TextSpan(text: ' e a '),
                            TextSpan(
                              text: 'Política de Privacidade',
                              style: TextStyle(
                                color: AppColors.textPrimary,
                                fontWeight: FontWeight.w600,
                                decoration: TextDecoration.underline,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              AppButton(
                label: 'Criar conta →',
                onPressed: _register,
                isLoading: isLoading,
              ),
              const SizedBox(height: 24),
              Center(
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text(
                      'Já tem conta? ',
                      style: TextStyle(color: AppColors.textSecondary),
                    ),
                    GestureDetector(
                      onTap: () => context.pop(),
                      child: const Text(
                        'Entrar',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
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

class _SeletorTipoConta extends StatelessWidget {
  final String valor;
  final void Function(String) aoAlterar;

  const _SeletorTipoConta({required this.valor, required this.aoAlterar});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        _CartaoTipoConta(
          title: 'Quero contratar serviços',
          subtitle:
              'Encontre profissionais perto de você, peça orçamentos e contrate em poucos toques.',
          icon: Icons.search_rounded,
          valor: 'CLIENTE',
          valorSelecionado: valor,
          aoTocar: () => aoAlterar('CLIENTE'),
        ),
        const SizedBox(height: 10),
        _CartaoTipoConta(
          title: 'Quero oferecer serviços',
          subtitle:
              'Crie seu perfil profissional, receba pedidos na sua área e ganhe avaliações.',
          icon: Icons.handyman_rounded,
          valor: 'PRESTADOR',
          valorSelecionado: valor,
          aoTocar: () => aoAlterar('PRESTADOR'),
        ),
      ],
    );
  }
}

class _CartaoTipoConta extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final String valor;
  final String valorSelecionado;
  final VoidCallback aoTocar;

  const _CartaoTipoConta({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.valor,
    required this.valorSelecionado,
    required this.aoTocar,
  });

  @override
  Widget build(BuildContext context) {
    final selecionado = valor == valorSelecionado;
    return GestureDetector(
      onTap: aoTocar,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: selecionado ? AppColors.dark : AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: selecionado ? AppColors.dark : AppColors.border,
            width: selecionado ? 2 : 1,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: selecionado
                    ? AppColors.primary
                    : AppColors.surfaceVariant,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                icon,
                color: selecionado ? AppColors.dark : AppColors.textSecondary,
                size: 22,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: selecionado ? Colors.white : AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontSize: 12,
                      color: selecionado
                          ? Colors.white70
                          : AppColors.textSecondary,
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
