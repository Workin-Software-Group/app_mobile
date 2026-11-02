import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/network/api_client.dart';
import '../../../core/widgets/workin_icon.dart';
import '../../auth/providers/auth_provider.dart';

const _erroGenerico = 'Não foi possível alterar a senha.';

/// Troca de senha em 2 etapas: senha atual, depois a nova senha.
///
/// O backend só confere a senha atual no envio final; se ela estiver
/// errada, a tela volta para a etapa 1 com o erro no campo.
class AlterarSenhaScreen extends ConsumerStatefulWidget {
  const AlterarSenhaScreen({super.key});

  @override
  ConsumerState<AlterarSenhaScreen> createState() => _AlterarSenhaScreenState();
}

class _AlterarSenhaScreenState extends ConsumerState<AlterarSenhaScreen> {
  final _atualCtrl = TextEditingController();
  final _novaCtrl = TextEditingController();
  final _confirmaCtrl = TextEditingController();

  int _etapa = 0;
  bool _enviando = false;
  String? _erroAtual;
  String? _erroNova;

  @override
  void initState() {
    super.initState();
    for (final c in [_atualCtrl, _novaCtrl, _confirmaCtrl]) {
      c.addListener(() => setState(() {}));
    }
  }

  @override
  void dispose() {
    _atualCtrl.dispose();
    _novaCtrl.dispose();
    _confirmaCtrl.dispose();
    super.dispose();
  }

  bool get _podeSeguir => _etapa == 0
      ? _atualCtrl.text.isNotEmpty
      : _novaCtrl.text.isNotEmpty && _confirmaCtrl.text.isNotEmpty;

  void _voltar() {
    if (_etapa == 1) {
      setState(() {
        _etapa = 0;
        _erroNova = null;
      });
    } else {
      context.pop();
    }
  }

  Future<void> _seguir() async {
    // O Enter do teclado também chama aqui: não repete um envio em andamento.
    if (_enviando) return;
    if (_etapa == 0) {
      setState(() => _etapa = 1);
      return;
    }
    final nova = _novaCtrl.text;
    final erro = nova != _confirmaCtrl.text
        ? 'As senhas não coincidem'
        : nova.length < 8
        ? 'Mínimo 8 caracteres'
        : nova == _atualCtrl.text
        ? 'A nova senha precisa ser diferente da atual'
        : null;
    setState(() => _erroNova = erro);
    if (erro != null) return;

    setState(() => _enviando = true);
    try {
      await ApiClient.dio.patch(
        '/users/me/password',
        data: {'senha_atual': _atualCtrl.text, 'nova_senha': nova},
      );
      if (!mounted) return;
      _concluir();
    } on DioException catch (e) {
      final corpo = e.response?.data;
      final erroApi = corpo is Map && corpo['error'] is Map
          ? corpo['error'] as Map
          : null;
      final mensagem = erroApi?['message']?.toString() ?? _erroGenerico;
      if (!mounted) return;
      setState(() {
        if (erroApi?['field'] == 'senha_atual') {
          _etapa = 0;
          _erroAtual = mensagem;
        } else {
          _erroNova = mensagem;
        }
      });
    } catch (_) {
      if (mounted) setState(() => _erroNova = _erroGenerico);
    } finally {
      if (mounted) setState(() => _enviando = false);
    }
  }

  void _concluir() {
    final messenger = ScaffoldMessenger.of(context);
    final repositorio = ref.read(authRepositoryProvider);
    final auth = ref.read(authProvider.notifier);
    // Atualiza os dados do usuário (ex.: nota de segurança) sem segurar a tela.
    unawaited(() async {
      try {
        final usuario = await repositorio.getMe();
        if (usuario != null && auth.mounted) auth.updateUser(usuario);
      } catch (_) {}
    }());
    context.pop();
    messenger.showSnackBar(
      const SnackBar(
        content: Text('Senha alterada com sucesso!'),
        backgroundColor: AppColors.success,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final primeira = _etapa == 0;
    return PopScope(
      canPop: primeira,
      onPopInvokedWithResult: (saiu, _) {
        if (!saiu && !_enviando) _voltar();
      },
      child: Scaffold(
        backgroundColor: AppColors.surface,
        appBar: AppBar(
          backgroundColor: AppColors.surface,
          surfaceTintColor: AppColors.surface,
          centerTitle: true,
          leading: IconButton(
            tooltip: 'Voltar',
            onPressed: _enviando ? null : _voltar,
            icon: const WorkinIcon(
              WorkinIcons.chevronEsquerda,
              size: 24,
              color: AppColors.textPrimary,
            ),
          ),
          title: _Progresso(etapa: _etapa),
        ),
        body: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
                  children: [
                    Text(
                      primeira
                          ? 'Digite sua senha atual'
                          : 'Crie uma nova senha',
                      style: const TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      primeira
                          ? 'Por segurança, digite a senha que você usa para entrar no Workin'
                          : 'Use pelo menos 8 caracteres, diferente da senha atual',
                      style: const TextStyle(
                        fontSize: 15,
                        color: AppColors.textSecondary,
                        height: 1.35,
                      ),
                    ),
                    const SizedBox(height: 28),
                    if (primeira)
                      _CampoSenha(
                        key: const ValueKey('senha-atual'),
                        controller: _atualCtrl,
                        rotulo: 'Senha atual',
                        erro: _erroAtual,
                        autofocus: true,
                        onChanged: (_) {
                          if (_erroAtual != null) {
                            setState(() => _erroAtual = null);
                          }
                        },
                        onSubmitted: _podeSeguir ? _seguir : null,
                      )
                    else ...[
                      _CampoSenha(
                        key: const ValueKey('senha-nova'),
                        controller: _novaCtrl,
                        rotulo: 'Nova senha',
                        autofocus: true,
                      ),
                      const SizedBox(height: 16),
                      _CampoSenha(
                        key: const ValueKey('senha-confirma'),
                        controller: _confirmaCtrl,
                        rotulo: 'Confirme a nova senha',
                        erro: _erroNova,
                        onSubmitted: _podeSeguir ? _seguir : null,
                      ),
                    ],
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                child: ElevatedButton(
                  onPressed: _podeSeguir && !_enviando ? _seguir : null,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: AppColors.textLight,
                    disabledBackgroundColor: AppColors.surfaceVariant,
                    disabledForegroundColor: AppColors.textTertiary,
                    minimumSize: const Size.fromHeight(52),
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  child: _enviando
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: AppColors.primary,
                          ),
                        )
                      : Text(
                          primeira ? 'Continuar' : 'Alterar senha',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Dois tracinhos: o da etapa atual comprido e roxo.
class _Progresso extends StatelessWidget {
  const _Progresso({required this.etapa});

  final int etapa;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Etapa ${etapa + 1} de 2',
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < 2; i++) ...[
            if (i > 0) const SizedBox(width: 6),
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: i == etapa ? 28 : 8,
              height: 8,
              decoration: BoxDecoration(
                color: i == etapa ? AppColors.primary : AppColors.border,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _CampoSenha extends StatefulWidget {
  const _CampoSenha({
    super.key,
    required this.controller,
    required this.rotulo,
    this.erro,
    this.autofocus = false,
    this.onChanged,
    this.onSubmitted,
  });

  final TextEditingController controller;
  final String rotulo;
  final String? erro;
  final bool autofocus;
  final ValueChanged<String>? onChanged;
  final VoidCallback? onSubmitted;

  @override
  State<_CampoSenha> createState() => _CampoSenhaState();
}

class _CampoSenhaState extends State<_CampoSenha> {
  bool _visivel = false;

  @override
  Widget build(BuildContext context) {
    OutlineInputBorder borda(Color cor, [double largura = 1]) =>
        OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: cor, width: largura),
        );
    return TextField(
      controller: widget.controller,
      obscureText: !_visivel,
      autofocus: widget.autofocus,
      autocorrect: false,
      enableSuggestions: false,
      onChanged: widget.onChanged,
      onSubmitted: widget.onSubmitted == null
          ? null
          : (_) => widget.onSubmitted!(),
      decoration: InputDecoration(
        labelText: widget.rotulo,
        errorText: widget.erro,
        errorMaxLines: 3,
        floatingLabelBehavior: FloatingLabelBehavior.always,
        contentPadding: const EdgeInsets.fromLTRB(14, 18, 4, 18),
        border: borda(AppColors.textPrimary),
        enabledBorder: borda(AppColors.textPrimary),
        focusedBorder: borda(AppColors.primary, 2),
        errorBorder: borda(AppColors.error),
        focusedErrorBorder: borda(AppColors.error, 2),
        suffixIcon: IconButton(
          tooltip: _visivel ? 'Ocultar senha' : 'Mostrar senha',
          onPressed: () => setState(() => _visivel = !_visivel),
          icon: WorkinIcon(
            _visivel ? WorkinIcons.mostrar : WorkinIcons.ocultar,
            size: 22,
            color: AppColors.textPrimary,
          ),
        ),
      ),
    );
  }
}
