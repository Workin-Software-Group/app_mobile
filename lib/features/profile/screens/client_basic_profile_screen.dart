import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mask_text_input_formatter/mask_text_input_formatter.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/network/api_client.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_text_field.dart';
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
  final _bairroCtrl = TextEditingController();
  final _cidadeCtrl = TextEditingController();
  final _estadoCtrl = TextEditingController();
  final _cpfMask = MaskTextInputFormatter(
    mask: '###.###.###-##',
    filter: {'#': RegExp(r'\d')},
  );
  bool _loading = false;
  bool _checkingRegistration = true;

  @override
  void initState() {
    super.initState();
    _cpfCtrl.text = ref.read(currentUserProvider)?.cpf ?? '';
    _checkRegistration();
  }

  Future<void> _checkRegistration() async {
    try {
      final response = await ApiClient.dio.get('/addresses');
      final data = response.data['data'] ?? response.data;
      final addresses = data is Map
          ? data['addresses'] ?? data['data'] ?? const []
          : data;
      if (_cpfCtrl.text.trim().isNotEmpty && addresses is List && addresses.isNotEmpty) {
        if (mounted) context.go('/client');
        return;
      }
    } catch (_) {
      // Mantém o formulário disponível para que o cadastro possa ser concluído.
    }
    if (mounted) setState(() => _checkingRegistration = false);
  }

  @override
  void dispose() {
    for (final controller in [
      _cpfCtrl,
      _cepCtrl,
      _ruaCtrl,
      _numeroCtrl,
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
    if (digits.length != 11 || RegExp(r'^(\d)\1{10}$').hasMatch(digits)) {
      return 'Informe um CPF válido';
    }
    int checkDigit(int length) {
      var sum = 0;
      for (var i = 0; i < length; i++) {
        sum += int.parse(digits[i]) * (length + 1 - i);
      }
      final remainder = sum % 11;
      return remainder < 2 ? 0 : 11 - remainder;
    }

    if (checkDigit(9) != int.parse(digits[9]) ||
        checkDigit(10) != int.parse(digits[10])) {
      return 'Informe um CPF válido';
    }
    return null;
  }

  String? _required(String? value, String label) =>
      value == null || value.trim().isEmpty ? 'Informe $label' : null;

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _loading = true);
    try {
      final cpf = _cpfCtrl.text.replaceAll(RegExp(r'\D'), '');
      await ApiClient.dio.put('/users/me', data: {'cpf': cpf});
      await ApiClient.dio.post('/addresses', data: {
        'rua': _ruaCtrl.text.trim(),
        'numero': _numeroCtrl.text.trim(),
        'bairro': _bairroCtrl.text.trim(),
        'cidade': _cidadeCtrl.text.trim(),
        'estado': _estadoCtrl.text.trim().toUpperCase(),
        'cep': _cepCtrl.text.trim(),
        'is_principal': true,
      });
      final user = ref.read(currentUserProvider)!;
      ref.read(authProvider.notifier).updateUser(user.copyWith(cpf: cpf));
      ref.invalidate(addressesProvider);
      if (mounted) context.go('/client');
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString()), backgroundColor: AppColors.error),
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
            : SafeArea(
                child: Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(24, 20, 24, 18),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Row(
                            children: [
                              Icon(
                                Icons.auto_awesome_rounded,
                                color: AppColors.primary,
                                size: 18,
                              ),
                              SizedBox(width: 8),
                              Text(
                                'PRIMEIRO ACESSO',
                                style: TextStyle(
                                  color: AppColors.primary,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 12,
                                  letterSpacing: 1,
                                ),
                              ),
                              Spacer(),
                              Text(
                                'Etapa 1 de 1',
                                style: TextStyle(
                                  color: AppColors.textSecondary,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: const LinearProgressIndicator(
                              value: 1,
                              minHeight: 5,
                              color: AppColors.primary,
                              backgroundColor: AppColors.primaryLight,
                            ),
                          ),
                          const SizedBox(height: 24),
                          const Text(
                            'Complete seu cadastro',
                            style: TextStyle(
                              fontSize: 28,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.5,
                            ),
                          ),
                          const SizedBox(height: 8),
                          const Text(
                            'Essas informações ajudam a manter a plataforma segura e permitem solicitar serviços.',
                            style: TextStyle(
                              color: AppColors.textSecondary,
                              height: 1.4,
                              fontSize: 14,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Divider(height: 1),
                    Expanded(
                      child: Form(
                        key: _formKey,
                        child: ListView(
                          padding: const EdgeInsets.fromLTRB(24, 22, 24, 24),
                          children: [
                            _SectionTitle(
                              icon: Icons.badge_outlined,
                              title: 'Identificação',
                              subtitle: 'Seu CPF fica protegido e é usado somente para segurança.',
                            ),
                            const SizedBox(height: 14),
                            AppTextField(
                              label: 'CPF',
                              hint: '000.000.000-00',
                              controller: _cpfCtrl,
                              obscureText: true,
                              keyboardType: TextInputType.number,
                              inputFormatters: [_cpfMask],
                              prefixIcon: const Icon(Icons.lock_outline_rounded),
                              validator: _validateCpf,
                            ),
                            const SizedBox(height: 12),
                            const _PrivacyNotice(),
                            const SizedBox(height: 28),
                            _SectionTitle(
                              icon: Icons.location_on_outlined,
                              title: 'Endereço principal',
                              subtitle: 'Será usado como padrão nas suas solicitações.',
                            ),
                            const SizedBox(height: 16),
                            AppTextField(
                              label: 'CEP',
                              hint: '00000-000',
                              controller: _cepCtrl,
                              keyboardType: TextInputType.number,
                              prefixIcon: const Icon(Icons.pin_drop_outlined),
                              validator: (v) => _required(v, 'o CEP'),
                            ),
                            const SizedBox(height: 16),
                            AppTextField(
                              label: 'LOGRADOURO',
                              hint: 'Rua, Avenida...',
                              controller: _ruaCtrl,
                              prefixIcon: const Icon(Icons.signpost_outlined),
                              validator: (v) => _required(v, 'o logradouro'),
                            ),
                            const SizedBox(height: 16),
                            AppTextField(
                              label: 'NÚMERO',
                              hint: '100',
                              controller: _numeroCtrl,
                              keyboardType: TextInputType.number,
                              prefixIcon: const Icon(Icons.numbers_rounded),
                              validator: (v) => _required(v, 'o número'),
                            ),
                            const SizedBox(height: 16),
                            AppTextField(
                              label: 'BAIRRO',
                              hint: 'Seu bairro',
                              controller: _bairroCtrl,
                              prefixIcon: const Icon(Icons.location_city_outlined),
                              validator: (v) => _required(v, 'o bairro'),
                            ),
                            const SizedBox(height: 16),
                            AppTextField(
                              label: 'CIDADE',
                              hint: 'Sua cidade',
                              controller: _cidadeCtrl,
                              prefixIcon: const Icon(Icons.apartment_outlined),
                              validator: (v) => _required(v, 'a cidade'),
                            ),
                            const SizedBox(height: 16),
                            AppTextField(
                              label: 'ESTADO',
                              hint: 'SP',
                              controller: _estadoCtrl,
                              textInputAction: TextInputAction.done,
                              prefixIcon: const Icon(Icons.map_outlined),
                              validator: (v) => _required(v, 'o estado'),
                            ),
                          ],
                        ),
                      ),
                    ),
                    Container(
                      padding: EdgeInsets.fromLTRB(
                        24,
                        14,
                        24,
                        MediaQuery.of(context).padding.bottom + 14,
                      ),
                      decoration: const BoxDecoration(
                        color: AppColors.surface,
                        border: Border(top: BorderSide(color: AppColors.border)),
                      ),
                      child: AppButton(
                        label: 'Concluir cadastro',
                        onPressed: _save,
                        isLoading: _loading,
                      ),
                    ),
                  ],
                ),
              ),
      );
}

class _SectionTitle extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;

  const _SectionTitle({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) => Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(9),
            decoration: BoxDecoration(
              color: AppColors.primaryLight,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: AppColors.primary, size: 19),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                const SizedBox(height: 3),
                Text(subtitle, style: const TextStyle(color: AppColors.textSecondary, fontSize: 12, height: 1.35)),
              ],
            ),
          ),
        ],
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
                style: TextStyle(color: AppColors.textSecondary, fontSize: 12, height: 1.35),
              ),
            ),
          ],
        ),
      );
}
