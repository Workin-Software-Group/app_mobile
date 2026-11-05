import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/network/api_client.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../auth/providers/auth_provider.dart';
import '../models/wallet_model.dart';
import '../services/wallet_service.dart';

class PixKeyScreen extends ConsumerStatefulWidget {
  const PixKeyScreen({super.key});

  @override
  ConsumerState<PixKeyScreen> createState() => _PixKeyScreenState();
}

class _PixKeyScreenState extends ConsumerState<PixKeyScreen> {
  final _form = GlobalKey<FormState>();
  final _chave = TextEditingController();
  late final TextEditingController _titular;
  late final TextEditingController _documento;
  String _tipo = 'CPF';
  bool _salvando = false;

  @override
  void initState() {
    super.initState();
    final usuario = ref.read(authProvider).user;
    _titular = TextEditingController(text: usuario?.nome ?? '');
    _documento = TextEditingController(text: usuario?.cpf ?? '');
    _chave.text = usuario?.cpf ?? '';
  }

  @override
  void dispose() {
    _chave.dispose();
    _titular.dispose();
    _documento.dispose();
    super.dispose();
  }

  // Chave CPF/CNPJ é o próprio documento do titular: não precisa pedir duas vezes.
  bool get _chaveEhDocumento => _tipo == 'CPF' || _tipo == 'CNPJ';

  void _trocarTipo(String tipo) {
    final usuario = ref.read(authProvider).user;
    setState(() {
      _tipo = tipo;
      _chave.text = switch (tipo) {
        'CPF' => usuario?.cpf ?? '',
        'EMAIL' => usuario?.email ?? '',
        'CELULAR' => usuario?.telefone ?? '',
        _ => '',
      };
    });
  }

  String get _dicaChave => switch (_tipo) {
    'CPF' => '000.000.000-00',
    'CNPJ' => '00.000.000/0000-00',
    'EMAIL' => 'seu@email.com',
    'CELULAR' => '(11) 98765-4321',
    _ => 'Cole a chave aleatória',
  };

  TextInputType get _teclado => switch (_tipo) {
    'CPF' || 'CNPJ' => TextInputType.number,
    'EMAIL' => TextInputType.emailAddress,
    'CELULAR' => TextInputType.phone,
    _ => TextInputType.text,
  };

  Future<void> _salvar() async {
    if (_salvando || !_form.currentState!.validate()) return;
    setState(() => _salvando = true);
    try {
      await salvarChavePix(
        tipoChave: _tipo,
        chave: _chave.text.trim(),
        titular: _titular.text.trim(),
        cpfCnpj: _chaveEhDocumento
            ? _chave.text.trim()
            : _documento.text.trim(),
      );
      ref.invalidate(pixKeyProvider);
      if (!mounted) return;
      context.pop(true);
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message), backgroundColor: AppColors.error),
      );
    } finally {
      if (mounted) setState(() => _salvando = false);
    }
  }

  String? _obrigatorio(String? valor) =>
      (valor ?? '').trim().isEmpty ? 'Preencha este campo' : null;

  @override
  Widget build(BuildContext context) {
    final chaveAtual = ref.watch(pixKeyProvider).valueOrNull;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        title: const Text(
          'Chave Pix para receber',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
        ),
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(height: 1),
        ),
      ),
      body: SafeArea(
        child: Form(
          key: _form,
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const Text(
                          'Os saques vão para esta chave. Ela precisa estar no seu nome ou CPF/CNPJ.',
                          style: TextStyle(
                            fontSize: 13,
                            height: 1.4,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        if (chaveAtual != null) ...[
                          const SizedBox(height: 12),
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: AppColors.warningLight,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              'Sua chave atual é ${chaveAtual.chaveMascarada}. Ao trocar, os saques '
                              'ficam bloqueados por 24 horas, para proteger sua conta.',
                              style: const TextStyle(fontSize: 13, height: 1.4),
                            ),
                          ),
                        ],
                        const SizedBox(height: 16),
                        const Text(
                          'Tipo da chave',
                          style: TextStyle(
                            fontSize: 13,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            for (final (valor, nome) in tiposChavePix)
                              _TipoChip(
                                nome: nome,
                                selecionado: valor == _tipo,
                                onTap: () => _trocarTipo(valor),
                              ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        AppTextField(
                          key: ValueKey('chave-$_tipo'),
                          label: 'Chave',
                          hint: _dicaChave,
                          controller: _chave,
                          keyboardType: _teclado,
                          validator: _obrigatorio,
                        ),
                        const SizedBox(height: 12),
                        AppTextField(
                          label: 'Nome do titular',
                          controller: _titular,
                          validator: _obrigatorio,
                        ),
                        if (!_chaveEhDocumento) ...[
                          const SizedBox(height: 12),
                          AppTextField(
                            label: 'CPF ou CNPJ do titular',
                            controller: _documento,
                            keyboardType: TextInputType.number,
                            validator: _obrigatorio,
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                AppButton(
                  label: 'Salvar chave',
                  isLoading: _salvando,
                  onPressed: _salvar,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _TipoChip extends StatelessWidget {
  final String nome;
  final bool selecionado;
  final VoidCallback onTap;

  const _TipoChip({
    required this.nome,
    required this.selecionado,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
        decoration: BoxDecoration(
          color: selecionado ? AppColors.dark : AppColors.surface,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: selecionado ? AppColors.dark : AppColors.border,
          ),
        ),
        child: Text(
          nome,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: selecionado ? Colors.white : AppColors.textPrimary,
          ),
        ),
      ),
    );
  }
}
