import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mask_text_input_formatter/mask_text_input_formatter.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/unidades_federativas.dart';
import '../../../core/network/api_client.dart';
import '../../../core/utils/document_validators.dart';
import '../../../core/widgets/onboarding_progress.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/voice_input_button.dart';
import '../../auth/providers/auth_provider.dart';
import 'addresses_screen.dart';

/// Cadastro exigido para clientes antes do acesso inicial à plataforma.
class ClientBasicProfileScreen extends ConsumerStatefulWidget {
  const ClientBasicProfileScreen({super.key});

  @override
  ConsumerState<ClientBasicProfileScreen> createState() =>
      _ClientBasicProfileScreenState();
}

class _ClientBasicProfileScreenState
    extends ConsumerState<ClientBasicProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  final _cpfCtrl = TextEditingController();
  final _cepCtrl = TextEditingController();
  final _ruaCtrl = TextEditingController();
  final _numeroCtrl = TextEditingController();
  final _complementoCtrl = TextEditingController();
  final _bairroCtrl = TextEditingController();
  final _cidadeCtrl = TextEditingController();
  final _estadoCtrl = TextEditingController();
  final _cpfMask = MaskTextInputFormatter(
    mask: '###.###.###-##',
    filter: {'#': RegExp(r'\d')},
  );
  final _mascaraCep = MaskTextInputFormatter(
    mask: '#####-###',
    filter: {'#': RegExp(r'\d')},
  );
  final _consultaCep = Dio(
    BaseOptions(
      connectTimeout: const Duration(seconds: 10),
      receiveTimeout: const Duration(seconds: 10),
    ),
  );
  int _versaoConsultaCep = 0;
  bool _buscandoCep = false;
  String? _mensagemCep;
  bool _tentouSalvar = false;
  bool _loading = false;
  bool _checkingRegistration = true;
  bool _erroVerificacao = false;

  @override
  void initState() {
    super.initState();
    _cpfCtrl.text = ref.read(currentUserProvider)?.cpf ?? '';
    _checkRegistration();
  }

  Future<void> _checkRegistration() async {
    setState(() {
      _checkingRegistration = true;
      _erroVerificacao = false;
    });
    try {
      final usuario = await ref.read(authRepositoryProvider).getMe();
      if (!mounted) return;
      if (usuario == null) {
        context.go('/login');
        return;
      }
      ref.read(authProvider.notifier).updateUser(usuario);
      _cpfCtrl.text = usuario.cpf ?? '';
      if (usuario.onboardingClienteConcluido) {
        context.go('/client');
        return;
      }
    } catch (_) {
      if (!mounted) return;
      setState(() => _erroVerificacao = true);
    }
    if (mounted) setState(() => _checkingRegistration = false);
  }

  @override
  void dispose() {
    _consultaCep.close(force: true);
    for (final controller in [
      _cpfCtrl,
      _cepCtrl,
      _ruaCtrl,
      _numeroCtrl,
      _complementoCtrl,
      _bairroCtrl,
      _cidadeCtrl,
      _estadoCtrl,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  String? _validateCpf(String? value) {
    final digits = (value ?? '').replaceAll(RegExp(r'\D'), '');
    if (digits.isEmpty) return 'Informe seu CPF';
    if (digits.length != 11) return 'O CPF deve ter 11 n\u00fameros';
    if (!DocumentValidators.isValidCpf(digits)) return 'CPF inv\u00e1lido';
    return null;
  }

  Future<void> _buscarCep(String valor) async {
    final versao = ++_versaoConsultaCep;
    final cep = valor.replaceAll(RegExp(r'\D'), '');
    setState(() {
      _mensagemCep = null;
      _buscandoCep = cep.length == 8;
    });
    if (cep.length != 8) return;
    try {
      final resposta = await _consultaCep.get(
        'https://viacep.com.br/ws/$cep/json/',
      );
      if (!mounted || versao != _versaoConsultaCep) return;
      final dados = resposta.data;
      if (dados is! Map || dados['erro'].toString() == 'true') {
        setState(
          () => _mensagemCep =
              'CEP n\u00e3o encontrado. Confira o CEP ou preencha o endere\u00e7o manualmente.',
        );
        return;
      }
      setState(() {
        _ruaCtrl.text = dados['logradouro']?.toString() ?? '';
        _bairroCtrl.text = dados['bairro']?.toString() ?? '';
        _cidadeCtrl.text = dados['localidade']?.toString() ?? '';
        _estadoCtrl.text = dados['uf']?.toString() ?? '';
        _mensagemCep =
            'Endere\u00e7o preenchido. Confira os dados e informe o n\u00famero.';
      });
    } catch (_) {
      if (!mounted || versao != _versaoConsultaCep) return;
      setState(
        () => _mensagemCep =
            'N\u00e3o foi poss\u00edvel consultar o CEP. Preencha o endere\u00e7o manualmente ou tente novamente.',
      );
    } finally {
      if (mounted && versao == _versaoConsultaCep) {
        setState(() => _buscandoCep = false);
      }
    }
  }

  String? _required(String? value, String label, int maxLength) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return 'Informe $label';
    if (text.length > maxLength) {
      return 'Use no máximo $maxLength caracteres';
    }
    return null;
  }

  Future<void> _save() async {
    if (_loading || _buscandoCep) return;
    setState(() => _tentouSalvar = true);
    if (!_formKey.currentState!.validate()) return;
    setState(() => _loading = true);
    var etapa = 'salvar o CPF';
    try {
      final cpf = _cpfCtrl.text.replaceAll(RegExp(r'\D'), '');
      await ApiClient.dio.put('/users/me', data: {'cpf': cpf});
      etapa = 'salvar o endereço';
      await ApiClient.dio.post(
        '/addresses',
        data: {
          'apelido': 'Principal',
          'rua': _ruaCtrl.text.trim(),
          'numero': _numeroCtrl.text.trim(),
          if (_complementoCtrl.text.trim().isNotEmpty)
            'complemento': _complementoCtrl.text.trim(),
          'bairro': _bairroCtrl.text.trim(),
          'cidade': _cidadeCtrl.text.trim(),
          'estado': normalizarUf(_estadoCtrl.text) ?? _estadoCtrl.text.trim(),
          'cep': _cepCtrl.text.replaceAll(RegExp(r'\D'), ''),
          'is_principal': true,
        },
      );
      etapa = 'confirmar o cadastro';
      final usuario = await ref.read(authRepositoryProvider).getMe();
      if (usuario == null || !usuario.onboardingClienteConcluido) {
        throw StateError(
          'N\u00e3o foi poss\u00edvel confirmar a conclus\u00e3o do cadastro.',
        );
      }
      ref.read(authProvider.notifier).updateUser(usuario);
      ref.invalidate(addressesProvider);
      if (mounted) context.go('/client');
    } on DioException catch (e) {
      if (mounted) {
        final status = e.response?.statusCode;
        final mensagem = status != null && status >= 500
            ? 'O servidor falhou ao $etapa (erro $status). Tente novamente em instantes.'
            : 'Não foi possível $etapa. ${ApiException.fromDio(e).message}';
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(mensagem), backgroundColor: AppColors.error),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Não foi possível $etapa. Tente novamente.'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppColors.background,
    body: _checkingRegistration
        ? const Center(
            child: CircularProgressIndicator(color: AppColors.primary),
          )
        : _erroVerificacao
        ? Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'N\u00e3o foi poss\u00edvel verificar seu cadastro.',
                ),
                TextButton(
                  onPressed: _checkRegistration,
                  child: const Text('Tentar novamente'),
                ),
              ],
            ),
          )
        : SafeArea(
            child: Column(
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(20),
                    child: Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const OnboardingProgress(step: 2, total: 2),
                          const SizedBox(height: 24),
                          const Text(
                            'Complete seu cadastro',
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 6),
                          const Text(
                            'Confirme seu CPF e seu endere\u00e7o principal para solicitar servi\u00e7os.',
                            style: TextStyle(
                              fontSize: 13,
                              color: AppColors.textSecondary,
                              height: 1.4,
                            ),
                          ),
                          const SizedBox(height: 28),
                          AppTextField(
                            onboarding: true,
                            label: 'CPF',
                            hint: '000.000.000-00',
                            controller: _cpfCtrl,
                            obscureText: true,
                            keyboardType: TextInputType.number,
                            inputFormatters: [_cpfMask],
                            prefixIcon: const Icon(
                              Icons.lock_outline_rounded,
                              size: 18,
                              color: AppColors.textTertiary,
                            ),
                            validator: _validateCpf,
                            autovalidateMode: _tentouSalvar
                                ? AutovalidateMode.onUserInteraction
                                : AutovalidateMode.disabled,
                          ),
                          const SizedBox(height: 12),
                          const _PrivacyNotice(),
                          const SizedBox(height: 28),
                          AppTextField(
                            onboarding: true,
                            label: 'CEP',
                            hint: '00000-000',
                            controller: _cepCtrl,
                            inputFormatters: [_mascaraCep],
                            onChanged: _buscarCep,
                            suffixIcon: _buscandoCep
                                ? const Padding(
                                    padding: EdgeInsets.all(14),
                                    child: SizedBox(
                                      width: 16,
                                      height: 16,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                      ),
                                    ),
                                  )
                                : IconButton(
                                    tooltip: 'Consultar CEP',
                                    onPressed: () => _buscarCep(_cepCtrl.text),
                                    icon: const Icon(Icons.search),
                                  ),
                            keyboardType: TextInputType.number,
                            prefixIcon: const Icon(
                              Icons.pin_drop_outlined,
                              size: 18,
                              color: AppColors.textTertiary,
                            ),
                            validator: (v) =>
                                (v ?? '')
                                        .replaceAll(RegExp(r'\D'), '')
                                        .length ==
                                    8
                                ? null
                                : 'O CEP deve ter 8 n\u00fameros',
                          ),
                          if (_mensagemCep != null) ...[
                            const SizedBox(height: 6),
                            Text(
                              _mensagemCep!,
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                          const SizedBox(height: 16),
                          VoiceInputCorner(
                            controller: _ruaCtrl,
                            maxLength: 255,
                            tooltip: 'Ditar endereço',
                            child: AppTextField(
                            onboarding: true,
                            label: 'LOGRADOURO',
                            hint: 'Rua, Avenida...',
                            controller: _ruaCtrl,
                            suffixIcon: VoiceInputCorner.spacer,
                            prefixIcon: const Icon(
                              Icons.signpost_outlined,
                              size: 18,
                              color: AppColors.textTertiary,
                            ),
                            validator: (v) => _required(v, 'o logradouro', 255),
                            ),
                          ),
                          const SizedBox(height: 16),
                          AppTextField(
                            onboarding: true,
                            label: 'NÚMERO',
                            hint: '100',
                            controller: _numeroCtrl,
                            keyboardType: TextInputType.number,
                            prefixIcon: const Icon(
                              Icons.numbers_rounded,
                              size: 18,
                              color: AppColors.textTertiary,
                            ),
                            validator: (v) => _required(v, 'o número', 20),
                          ),
                          const SizedBox(height: 16),
                          VoiceInputCorner(
                            controller: _complementoCtrl,
                            maxLength: 100,
                            tooltip: 'Ditar endereço',
                            child: AppTextField(
                            onboarding: true,
                            label: 'COMPLEMENTO (OPCIONAL)',
                            hint: 'Apto, Bloco, Sala...',
                            controller: _complementoCtrl,
                            suffixIcon: VoiceInputCorner.spacer,
                            prefixIcon: const Icon(
                              Icons.domain_outlined,
                              size: 18,
                              color: AppColors.textTertiary,
                            ),
                            validator: (v) => (v ?? '').trim().length > 100
                                ? 'Use no máximo 100 caracteres'
                                : null,
                            ),
                          ),
                          const SizedBox(height: 16),
                          VoiceInputCorner(
                            controller: _bairroCtrl,
                            maxLength: 100,
                            tooltip: 'Ditar endereço',
                            child: AppTextField(
                            onboarding: true,
                            label: 'BAIRRO',
                            hint: 'Seu bairro',
                            controller: _bairroCtrl,
                            suffixIcon: VoiceInputCorner.spacer,
                            prefixIcon: const Icon(
                              Icons.location_city_outlined,
                            ),
                            validator: (v) => _required(v, 'o bairro', 100),
                            ),
                          ),
                          const SizedBox(height: 16),
                          VoiceInputCorner(
                            controller: _cidadeCtrl,
                            maxLength: 100,
                            tooltip: 'Ditar endereço',
                            child: AppTextField(
                            onboarding: true,
                            label: 'CIDADE',
                            hint: 'Sua cidade',
                            controller: _cidadeCtrl,
                            suffixIcon: VoiceInputCorner.spacer,
                            prefixIcon: const Icon(
                              Icons.apartment_outlined,
                              size: 18,
                              color: AppColors.textTertiary,
                            ),
                            validator: (v) => _required(v, 'a cidade', 100),
                            ),
                          ),
                          const SizedBox(height: 16),
                          AppTextField(
                            onboarding: true,
                            label: 'ESTADO',
                            hint: 'SP',
                            controller: _estadoCtrl,
                            textInputAction: TextInputAction.done,
                            prefixIcon: const Icon(
                              Icons.map_outlined,
                              size: 18,
                              color: AppColors.textTertiary,
                            ),
                            validator: (v) {
                              final obrigatorio = _required(v, 'o estado', 50);
                              if (obrigatorio != null) return obrigatorio;
                              if (normalizarUf(v) == null) {
                                return 'Use a sigla, como SP';
                              }
                              return null;
                            },
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
                  decoration: const BoxDecoration(
                    color: AppColors.surface,
                    border: Border(top: BorderSide(color: AppColors.border)),
                  ),
                  child: SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: _loading || _buscandoCep ? null : _save,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 15),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                        elevation: 0,
                      ),
                      child: _loading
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
                                  'Concluir cadastro',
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

class _PrivacyNotice extends StatelessWidget {
  const _PrivacyNotice();

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: AppColors.infoLight,
      borderRadius: BorderRadius.circular(12),
    ),
    child: const Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(Icons.shield_outlined, color: AppColors.info, size: 18),
        SizedBox(width: 9),
        Expanded(
          child: Text(
            'Ocultamos dados sensíveis. Toque no ícone de olho para visualizar o CPF enquanto preenche.',
            style: TextStyle(
              color: AppColors.textSecondary,
              fontSize: 12,
              height: 1.35,
            ),
          ),
        ),
      ],
    ),
  );
}
