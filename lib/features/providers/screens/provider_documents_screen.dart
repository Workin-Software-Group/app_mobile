import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mask_text_input_formatter/mask_text_input_formatter.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/network/api_client.dart';
import '../../../core/utils/document_validators.dart';
import '../../../core/widgets/onboarding_progress.dart';
import '../../auth/providers/auth_provider.dart';

class ProviderDocumentsScreen extends ConsumerStatefulWidget {
  const ProviderDocumentsScreen({super.key});

  @override
  ConsumerState<ProviderDocumentsScreen> createState() =>
      _ProviderDocumentsScreenState();
}

class _ProviderDocumentsScreenState
    extends ConsumerState<ProviderDocumentsScreen> {
  String _tipoDocumento = 'CPF';
  final _docCtrl = TextEditingController();
  final _cepCtrl = TextEditingController();
  final _apelidoCtrl = TextEditingController();
  final _numeroCtrl = TextEditingController();
  String? _docErro;
  String? _cepErro;
  String? _numeroErro;
  bool _buscandoCep = false;
  bool _salvando = false;
  Map<String, dynamic>? _enderecoResolvido;
  String? _ultimoCepBuscado;

  final _mascaraCpf = MaskTextInputFormatter(
    mask: '###.###.###-##',
    filter: {'#': RegExp(r'[0-9]')},
  );
  final _mascaraCnpj = MaskTextInputFormatter(
    mask: '##.###.###/####-##',
    filter: {'#': RegExp(r'[0-9]')},
  );
  final _mascaraCep = MaskTextInputFormatter(
    mask: '#####-###',
    filter: {'#': RegExp(r'[0-9]')},
  );

  MaskTextInputFormatter get _mascaraDocumento =>
      _tipoDocumento == 'CNPJ' ? _mascaraCnpj : _mascaraCpf;

  @override
  void initState() {
    super.initState();
    _cepCtrl.addListener(_onCepAlterado);
  }

  @override
  void dispose() {
    _cepCtrl.removeListener(_onCepAlterado);
    _docCtrl.dispose();
    _cepCtrl.dispose();
    _apelidoCtrl.dispose();
    _numeroCtrl.dispose();
    super.dispose();
  }

  String _somenteDigitos(String value) => value.replaceAll(RegExp(r'\D'), '');

  void _selecionarTipo(String tipo) {
    if (_tipoDocumento == tipo) return;
    setState(() {
      _tipoDocumento = tipo;
      _docCtrl.clear();
      _mascaraCpf.clear();
      _mascaraCnpj.clear();
      _docErro = null;
    });
  }

  void _onCepAlterado() {
    final digitos = _somenteDigitos(_cepCtrl.text);
    if (digitos.length < 8) {
      if (_cepErro != null || _enderecoResolvido != null) {
        setState(() {
          _cepErro = null;
          _enderecoResolvido = null;
        });
      }
      return;
    }
    if (digitos == _ultimoCepBuscado) return;
    _ultimoCepBuscado = digitos;
    _buscarCep(digitos);
  }

  Future<void> _buscarCep(String cep) async {
    setState(() {
      _buscandoCep = true;
      _cepErro = null;
      _enderecoResolvido = null;
    });
    try {
      final resposta = await Dio().get('https://viacep.com.br/ws/$cep/json/');
      final dados = resposta.data;
      if (dados is! Map || dados['erro'].toString() == 'true') {
        if (mounted) setState(() => _cepErro = 'CEP não encontrado');
        return;
      }
      if (mounted) {
        setState(() {
          _enderecoResolvido = Map<String, dynamic>.from(dados);
        });
      }
    } catch (_) {
      if (mounted) setState(() => _cepErro = 'Não foi possível buscar o CEP');
    } finally {
      if (mounted) setState(() => _buscandoCep = false);
    }
  }

  Future<void> _continuar() async {
    setState(() {
      _docErro = null;
      _numeroErro = null;
    });

    final digitosDoc = _somenteDigitos(_docCtrl.text);
    if (!DocumentValidators.isValid(digitosDoc, _tipoDocumento)) {
      setState(
        () => _docErro = _tipoDocumento == 'CPF'
            ? 'CPF inválido'
            : 'CNPJ inválido',
      );
      return;
    }

    if (_somenteDigitos(_cepCtrl.text).length != 8) {
      setState(() => _cepErro = 'Informe um CEP válido');
      return;
    }
    if (_enderecoResolvido == null) {
      setState(() => _cepErro = 'Aguarde a validação do CEP');
      return;
    }
    if (_numeroCtrl.text.trim().isEmpty) {
      setState(() => _numeroErro = 'Informe o número');
      return;
    }

    setState(() => _salvando = true);
    try {
      if (_tipoDocumento == 'CPF') {
        await ApiClient.dio.put('/users/me', data: {'cpf': digitosDoc});
        final usuario = await ref.read(authRepositoryProvider).getMe();
        if (usuario != null) {
          ref.read(authProvider.notifier).updateUser(usuario);
        }
      }
      await ApiClient.dio.post(
        '/addresses',
        data: {
          'apelido': _apelidoCtrl.text.trim().isEmpty
              ? 'Área de atuação'
              : _apelidoCtrl.text.trim(),
          'rua': _enderecoResolvido!['logradouro'] ?? '',
          'numero': _numeroCtrl.text.trim(),
          'bairro': _enderecoResolvido!['bairro'] ?? '',
          'cidade': _enderecoResolvido!['localidade'] ?? '',
          'estado': _enderecoResolvido!['uf'] ?? '',
          'cep': _cepCtrl.text.trim(),
          'is_principal': true,
        },
      );
      if (mounted) {
        context.go('/provider/professional-profile/onboarding');
      }
    } on DioException catch (e) {
      final resposta = e.response?.data;
      final mensagem = (resposta is Map && resposta['error'] is Map)
          ? (resposta['error']['message']?.toString() ??
                'Não foi possível salvar seus dados.')
          : 'Não foi possível salvar seus dados.';
      if (mounted) setState(() => _docErro = mensagem);
    } catch (_) {
      if (mounted) {
        setState(() => _docErro = 'Não foi possível salvar seus dados.');
      }
    } finally {
      if (mounted) setState(() => _salvando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const OnboardingProgress(step: 2, total: 3),
                    const SizedBox(height: 24),
                    const Text(
                      'Documento e localização',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Precisamos confirmar seu documento e sua área de atuação para ativar seu perfil profissional.',
                      style: TextStyle(
                        fontSize: 13,
                        color: AppColors.textSecondary,
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 28),

                    // ── Tipo de documento ────────────────────────────
                    const Text(
                      'TIPO DE DOCUMENTO',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textSecondary,
                        letterSpacing: 0.6,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        _TipoDocumentoButton(
                          label: 'CPF',
                          selecionado: _tipoDocumento == 'CPF',
                          onTap: () => _selecionarTipo('CPF'),
                        ),
                        const SizedBox(width: 20),
                        _TipoDocumentoButton(
                          label: 'CNPJ',
                          selecionado: _tipoDocumento == 'CNPJ',
                          onTap: () => _selecionarTipo('CNPJ'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    _FieldLabel(_tipoDocumento),
                    const SizedBox(height: 6),
                    TextField(
                      controller: _docCtrl,
                      keyboardType: TextInputType.number,
                      inputFormatters: [_mascaraDocumento],
                      style: const TextStyle(fontSize: 14),
                      decoration: InputDecoration(
                        hintText: _tipoDocumento == 'CPF'
                            ? '000.000.000-00'
                            : '00.000.000/0000-00',
                        errorText: _docErro,
                        prefixIcon: const Icon(
                          Icons.badge_outlined,
                          size: 18,
                          color: AppColors.textTertiary,
                        ),
                        filled: true,
                        fillColor: AppColors.surface,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(color: AppColors.border),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(color: AppColors.border),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(
                            color: AppColors.primary,
                            width: 1.5,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 28),

                    // ── CEP ───────────────────────────────────────────
                    const Text(
                      'ÁREA DE ATUAÇÃO (CEP)',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textSecondary,
                        letterSpacing: 0.6,
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _cepCtrl,
                      keyboardType: TextInputType.number,
                      inputFormatters: [_mascaraCep],
                      style: const TextStyle(fontSize: 14),
                      decoration: InputDecoration(
                        hintText: '00000-000',
                        errorText: _cepErro,
                        prefixIcon: const Icon(
                          Icons.pin_outlined,
                          size: 18,
                          color: AppColors.textTertiary,
                        ),
                        suffixIcon: _buscandoCep
                            ? const Padding(
                                padding: EdgeInsets.all(14),
                                child: SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: AppColors.primary,
                                  ),
                                ),
                              )
                            : _enderecoResolvido != null
                            ? const Icon(
                                Icons.check_circle_rounded,
                                color: AppColors.success,
                              )
                            : null,
                        filled: true,
                        fillColor: AppColors.surface,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(color: AppColors.border),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(color: AppColors.border),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(
                            color: AppColors.primary,
                            width: 1.5,
                          ),
                        ),
                      ),
                    ),
                    if (_enderecoResolvido != null) ...[
                      const SizedBox(height: 10),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppColors.successLight,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: AppColors.success.withValues(alpha: 0.3),
                          ),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.verified_rounded,
                              size: 16,
                              color: AppColors.success,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                '${_enderecoResolvido!['logradouro'] ?? ''}'
                                '${(_enderecoResolvido!['bairro'] ?? '').toString().isNotEmpty ? ' · ${_enderecoResolvido!['bairro']}' : ''}'
                                ' · ${_enderecoResolvido!['localidade'] ?? ''}-${_enderecoResolvido!['uf'] ?? ''}',
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: 20),
                    Row(
                      children: [
                        Expanded(
                          flex: 3,
                          child: _SimpleField(
                            label: 'APELIDO DO ENDEREÇO',
                            ctrl: _apelidoCtrl,
                            hint: 'Ex: Casa, Escritório',
                            icon: Icons.label_outline_rounded,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          flex: 2,
                          child: _SimpleField(
                            label: 'NÚMERO',
                            ctrl: _numeroCtrl,
                            hint: '100',
                            icon: Icons.tag_rounded,
                            keyboard: TextInputType.number,
                            errorText: _numeroErro,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),

            // ── Bottom button ──────────────────────────────────────────
            Container(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
              decoration: const BoxDecoration(
                color: AppColors.surface,
                border: Border(top: BorderSide(color: AppColors.border)),
              ),
              child: SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _salvando ? null : _continuar,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 15),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    elevation: 0,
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
                      : const Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              'Continuar',
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 15,
                              ),
                            ),
                            SizedBox(width: 6),
                            Icon(Icons.arrow_forward_rounded, size: 16),
                          ],
                        ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SimpleField extends StatelessWidget {
  final String label;
  final TextEditingController ctrl;
  final String hint;
  final IconData icon;
  final TextInputType? keyboard;
  final String? errorText;

  const _SimpleField({
    required this.label,
    required this.ctrl,
    required this.hint,
    required this.icon,
    this.keyboard,
    this.errorText,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: AppColors.textSecondary,
            letterSpacing: 0.6,
          ),
        ),
        const SizedBox(height: 6),
        TextField(
          controller: ctrl,
          keyboardType: keyboard,
          style: const TextStyle(fontSize: 14),
          decoration: InputDecoration(
            hintText: hint,
            errorText: errorText,
            prefixIcon: Icon(icon, size: 17, color: AppColors.textTertiary),
            filled: true,
            fillColor: AppColors.surface,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 12,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: AppColors.border),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: AppColors.border),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(
                color: AppColors.primary,
                width: 1.5,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _FieldLabel extends StatelessWidget {
  final String tipo;
  const _FieldLabel(this.tipo);

  @override
  Widget build(BuildContext context) {
    return Text(
      tipo,
      style: const TextStyle(
        fontSize: 11,
        fontWeight: FontWeight.w700,
        color: AppColors.textSecondary,
        letterSpacing: 0.6,
      ),
    );
  }
}

class _TipoDocumentoButton extends StatelessWidget {
  final String label;
  final bool selecionado;
  final VoidCallback onTap;
  const _TipoDocumentoButton({
    required this.label,
    required this.selecionado,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            width: 72,
            height: 72,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: selecionado ? AppColors.primary : AppColors.surface,
              border: Border.all(
                color: selecionado ? AppColors.primary : AppColors.border,
                width: selecionado ? 2 : 1.5,
              ),
              boxShadow: selecionado
                  ? [
                      BoxShadow(
                        color: AppColors.primary.withValues(alpha: 0.25),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ]
                  : null,
            ),
            child: Center(
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: selecionado ? Colors.white : AppColors.textPrimary,
                ),
              ),
            ),
          ),
          const SizedBox(height: 6),
          Icon(
            selecionado ? Icons.check_circle_rounded : Icons.circle_outlined,
            size: 14,
            color: selecionado ? AppColors.primary : AppColors.textTertiary,
          ),
        ],
      ),
    );
  }
}
