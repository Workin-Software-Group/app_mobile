import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mask_text_input_formatter/mask_text_input_formatter.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/network/api_client.dart';
import '../../../core/utils/document_validators.dart';
import '../../../core/utils/formatters.dart';
import '../../auth/providers/auth_provider.dart';
import '../../providers/providers/provider_profile_provider.dart';
import '../models/bank_account_model.dart';
import '../wallet_providers.dart';

class PixKeyCard extends ConsumerWidget {
  const PixKeyCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final contasAsync = ref.watch(bankAccountsProvider);

    return contasAsync.when(
      loading: () => const _Shell(
        child: SizedBox(
          height: 48,
          child: Center(
            child: CircularProgressIndicator(
              color: AppColors.primary,
              strokeWidth: 2,
            ),
          ),
        ),
      ),
      error: (_, __) => _Shell(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Chave Pix',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            const Text(
              'Não foi possível carregar sua chave Pix.',
              style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
            ),
            const SizedBox(height: 8),
            TextButton(
              onPressed: () => ref.invalidate(bankAccountsProvider),
              child: const Text('Tentar novamente'),
            ),
          ],
        ),
      ),
      data: (contas) {
        final conta = contas.isEmpty ? null : contas.first;
        return _Shell(
          child: conta == null
              ? _SemChave(onCadastrar: () => _abrirFormulario(context, ref))
              : _ComChave(
                  conta: conta,
                  onAlterar: () => _abrirFormulario(context, ref, conta: conta),
                ),
        );
      },
    );
  }

  Future<void> _abrirFormulario(
    BuildContext context,
    WidgetRef ref, {
    BankAccountModel? conta,
  }) async {
    final salvou = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _PixKeySheet(contaAtual: conta),
    );
    if (salvou == true) {
      ref.invalidate(bankAccountsProvider);
    }
  }
}

class _Shell extends StatelessWidget {
  final Widget child;

  const _Shell({required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: child,
    );
  }
}

class _SemChave extends StatelessWidget {
  final VoidCallback onCadastrar;

  const _SemChave({required this.onCadastrar});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Chave Pix para receber',
          style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 6),
        const Text(
          'Cadastre a chave Pix onde você quer receber o valor dos serviços já pagos e liberados na carteira.',
          style: TextStyle(fontSize: 13, color: AppColors.textSecondary, height: 1.35),
        ),
        const SizedBox(height: 12),
        SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            onPressed: onCadastrar,
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            icon: const Icon(Icons.pix_rounded, size: 20),
            label: const Text('Cadastrar chave Pix'),
          ),
        ),
      ],
    );
  }
}

class _ComChave extends StatelessWidget {
  final BankAccountModel conta;
  final VoidCallback onAlterar;

  const _ComChave({required this.conta, required this.onAlterar});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Expanded(
              child: Text(
                'Chave Pix de recebimento',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
              ),
            ),
            TextButton(onPressed: onAlterar, child: const Text('Alterar')),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          _rotuloTipoChave(conta.tipoChave),
          style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
        ),
        const SizedBox(height: 4),
        Text(
          conta.exibicaoChave,
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 4),
        Text(
          'Titular: ${conta.titular}',
          style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
        ),
        if (!conta.saqueLiberado && conta.liberadaEm != null) ...[
          const SizedBox(height: 8),
          Text(
            'Por segurança, saques liberam em ${AppFormatters.dateTime(conta.liberadaEm!)}.',
            style: const TextStyle(fontSize: 12, color: AppColors.warning),
          ),
        ],
      ],
    );
  }

  String _rotuloTipoChave(String? tipo) => switch (tipo) {
    'CPF' => 'Chave CPF',
    'CNPJ' => 'Chave CNPJ',
    'EMAIL' => 'Chave e-mail',
    'CELULAR' => 'Chave celular',
    'ALEATORIA' => 'Chave aleatória',
    _ => 'Chave Pix',
  };
}

class _PixKeySheet extends ConsumerStatefulWidget {
  final BankAccountModel? contaAtual;

  const _PixKeySheet({this.contaAtual});

  @override
  ConsumerState<_PixKeySheet> createState() => _PixKeySheetState();
}

class _PixKeySheetState extends ConsumerState<_PixKeySheet> {
  String _tipoChave = 'CPF';
  final _chaveCtrl = TextEditingController();
  final _titularCtrl = TextEditingController();
  final _docCtrl = TextEditingController();
  String? _erro;
  bool _salvando = false;

  final _mascaraCpf = MaskTextInputFormatter(
    mask: '###.###.###-##',
    filter: {'#': RegExp(r'[0-9]')},
  );
  final _mascaraCnpj = MaskTextInputFormatter(
    mask: '##.###.###/####-##',
    filter: {'#': RegExp(r'[0-9]')},
  );
  final _mascaraCelular = MaskTextInputFormatter(
    mask: '(##) #####-####',
    filter: {'#': RegExp(r'[0-9]')},
  );

  /// Documento vindo do cadastro; quando existe, o campo não é editável aqui.
  String _documentoCadastro = '';

  @override
  void initState() {
    super.initState();
    final conta = widget.contaAtual;
    if (conta != null) {
      _tipoChave = conta.tipoChave ?? 'CPF';
      _titularCtrl.text = conta.titular;
    } else {
      _titularCtrl.text = ref.read(authProvider).user?.nome ?? '';
    }
  }

  /// O CPF/CNPJ do prestador fica em `/providers/me`; o do cliente, no usuário.
  void _aplicarDocumentoDoCadastro(String digitos) {
    if (digitos.isEmpty || digitos == _documentoCadastro) return;
    _documentoCadastro = digitos;
    _docCtrl.text = _formatarDoc(digitos);
    if (_tipoChave == 'CPF' || _tipoChave == 'CNPJ') {
      _tipoChave = digitos.length > 11 ? 'CNPJ' : 'CPF';
      if (_chaveCtrl.text.trim().isEmpty) {
        _chaveCtrl.text = _formatarDoc(digitos);
      }
    }
  }

  @override
  void dispose() {
    _chaveCtrl.dispose();
    _titularCtrl.dispose();
    _docCtrl.dispose();
    super.dispose();
  }

  String _apenasDigitos(String texto) => texto.replaceAll(RegExp(r'\D'), '');

  String _formatarDoc(String digitos) {
    if (digitos.isEmpty) return '';
    if (digitos.length <= 11) {
      return _mascaraCpf.maskText(digitos);
    }
    return _mascaraCnpj.maskText(digitos);
  }

  TextInputType get _tecladoChave => switch (_tipoChave) {
    'EMAIL' => TextInputType.emailAddress,
    'CELULAR' => TextInputType.phone,
    'ALEATORIA' => TextInputType.text,
    _ => TextInputType.number,
  };

  List<TextInputFormatter>? get _mascaraChave => switch (_tipoChave) {
    'CPF' => [_mascaraCpf],
    'CNPJ' => [_mascaraCnpj],
    'CELULAR' => [_mascaraCelular],
    _ => null,
  };

  void _selecionarTipo(String tipo) {
    setState(() {
      _tipoChave = tipo;
      // Chave CPF/CNPJ tem de ser o próprio documento: já vem preenchida.
      _chaveCtrl.text = (tipo == 'CPF' || tipo == 'CNPJ')
          ? _formatarDoc(_documentoCadastro)
          : '';
      _erro = null;
    });
  }

  Future<void> _salvar() async {
    final chave = _chaveCtrl.text.trim();
    final titular = _titularCtrl.text.trim();
    final docDigitos = _apenasDigitos(_docCtrl.text);

    if (titular.length < 3) {
      setState(() => _erro = 'Informe o nome do titular da chave.');
      return;
    }
    if (docDigitos.isEmpty) {
      setState(
        () => _erro =
            'Cadastre seu CPF ou CNPJ no perfil antes de salvar a chave Pix.',
      );
      return;
    }
    if (!DocumentValidators.isValid(
      docDigitos,
      docDigitos.length > 11 ? 'CNPJ' : 'CPF',
    )) {
      setState(() => _erro = 'CPF/CNPJ do titular inválido.');
      return;
    }
    if (chave.isEmpty) {
      setState(() => _erro = 'Informe a chave Pix.');
      return;
    }

    setState(() {
      _salvando = true;
      _erro = null;
    });

    try {
      await ApiClient.dio.post(
        '/bank-accounts',
        data: {
          'tipo_chave': _tipoChave,
          'chave': chave,
          'titular': titular,
          'cpf_cnpj': docDigitos,
        },
      );
      if (mounted) Navigator.of(context).pop(true);
    } on DioException catch (e) {
      if (mounted) {
        setState(() => _erro = ApiException.fromDio(e).message);
      }
    } catch (_) {
      if (mounted) {
        setState(() => _erro = 'Não foi possível salvar a chave Pix.');
      }
    } finally {
      if (mounted) setState(() => _salvando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final viewInsets = MediaQuery.of(context).viewInsets.bottom;
    final user = ref.watch(authProvider).user;
    final perfilPrestador = user?.isPrestador == true
        ? ref.watch(providerProfileProvider).valueOrNull
        : null;
    _aplicarDocumentoDoCadastro(
      _apenasDigitos(
        widget.contaAtual?.cpfCnpj ??
            perfilPrestador?['cpf_cnpj']?.toString() ??
            user?.cpf ??
            '',
      ),
    );
    final documentoTravado = _documentoCadastro.isNotEmpty;

    return Padding(
      padding: EdgeInsets.only(bottom: viewInsets),
      child: Container(
        decoration: const BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.border,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'Chave Pix',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 4),
              const Text(
                'Usada para receber repasses dos serviços concluídos e para sacar via Pix.',
                style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
              ),
              const SizedBox(height: 14),
              const Text(
                'Tipo da chave',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final tipo in [
                    'CPF',
                    'CNPJ',
                    'EMAIL',
                    'CELULAR',
                    'ALEATORIA',
                  ])
                    _ChipTipoChave(
                      rotulo: tipo,
                      selecionado: _tipoChave == tipo,
                      onTap: () => _selecionarTipo(tipo),
                    ),
                ],
              ),
              const SizedBox(height: 14),
              _Campo(
                label: 'Chave',
                controller: _chaveCtrl,
                keyboardType: _tecladoChave,
                inputFormatters: _mascaraChave,
                hint: switch (_tipoChave) {
                  'EMAIL' => 'seu@email.com',
                  'CELULAR' => '(11) 99999-9999',
                  'ALEATORIA' => 'cole a chave aleatória',
                  'CPF' => '000.000.000-00',
                  _ => '00.000.000/0000-00',
                },
              ),
              const SizedBox(height: 12),
              _Campo(
                label: 'Titular da conta',
                controller: _titularCtrl,
                textCapitalization: TextCapitalization.words,
              ),
              const SizedBox(height: 12),
              _Campo(
                label: 'CPF/CNPJ do titular',
                controller: _docCtrl,
                keyboardType: TextInputType.number,
                readOnly: documentoTravado,
                ajuda: documentoTravado
                    ? 'Documento da sua conta Workin.'
                    : null,
                inputFormatters: [
                  _apenasDigitos(_docCtrl.text).length > 11
                      ? _mascaraCnpj
                      : _mascaraCpf,
                ],
              ),
              if (_erro != null) ...[
                const SizedBox(height: 10),
                Text(_erro!, style: const TextStyle(color: AppColors.error, fontSize: 13)),
              ],
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: _salvando ? null : _salvar,
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: _salvando
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Text('Salvar chave Pix'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ChipTipoChave extends StatelessWidget {
  final String rotulo;
  final bool selecionado;
  final VoidCallback onTap;

  const _ChipTipoChave({
    required this.rotulo,
    required this.selecionado,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: selecionado ? AppColors.primary : AppColors.background,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selecionado ? AppColors.primary : AppColors.border,
          ),
        ),
        child: Text(
          rotulo,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: selecionado ? Colors.white : AppColors.textPrimary,
          ),
        ),
      ),
    );
  }
}

class _Campo extends StatelessWidget {
  final String label;
  final TextEditingController controller;
  final TextInputType? keyboardType;
  final List<TextInputFormatter>? inputFormatters;
  final String? hint;
  final String? ajuda;
  final bool readOnly;
  final TextCapitalization textCapitalization;

  const _Campo({
    required this.label,
    required this.controller,
    this.keyboardType,
    this.inputFormatters,
    this.hint,
    this.ajuda,
    this.readOnly = false,
    this.textCapitalization = TextCapitalization.none,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 6),
        TextField(
          controller: controller,
          keyboardType: keyboardType,
          inputFormatters: inputFormatters,
          textCapitalization: textCapitalization,
          readOnly: readOnly,
          style: TextStyle(
            color: readOnly ? AppColors.textSecondary : AppColors.textPrimary,
          ),
          decoration: InputDecoration(
            hintText: hint,
            helperText: ajuda,
            helperStyle: const TextStyle(
              fontSize: 11,
              color: AppColors.textTertiary,
            ),
            suffixIcon: readOnly
                ? const Icon(
                    Icons.lock_outline_rounded,
                    size: 16,
                    color: AppColors.textTertiary,
                  )
                : null,
            filled: true,
            fillColor: readOnly
                ? AppColors.background
                : AppColors.surfaceVariant,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: AppColors.border),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: AppColors.border),
            ),
          ),
        ),
      ],
    );
  }
}