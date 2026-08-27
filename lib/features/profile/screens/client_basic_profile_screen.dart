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
        backgroundColor: AppColors.surface,
        appBar: AppBar(
          automaticallyImplyLeading: false,
          title: const Text('Complete seu cadastro'),
        ),
        body: _checkingRegistration
            ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
            : SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Só falta o básico',
                    style: TextStyle(fontSize: 28, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Informe seu CPF e endereço para começar a solicitar serviços.',
                    style: TextStyle(color: AppColors.textSecondary, height: 1.4),
                  ),
                  const SizedBox(height: 28),
                  AppTextField(
                    label: 'CPF',
                    hint: '000.000.000-00',
                    controller: _cpfCtrl,
                    keyboardType: TextInputType.number,
                    inputFormatters: [_cpfMask],
                    validator: _validateCpf,
                  ),
                  const SizedBox(height: 28),
                  const Text('ENDEREÇO', style: TextStyle(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 12),
                  AppTextField(label: 'CEP', hint: '00000-000', controller: _cepCtrl, keyboardType: TextInputType.number, validator: (v) => _required(v, 'o CEP')),
                  const SizedBox(height: 16),
                  AppTextField(label: 'LOGRADOURO', hint: 'Rua, Avenida...', controller: _ruaCtrl, validator: (v) => _required(v, 'o logradouro')),
                  const SizedBox(height: 16),
                  AppTextField(label: 'NÚMERO', hint: '100', controller: _numeroCtrl, keyboardType: TextInputType.number, validator: (v) => _required(v, 'o número')),
                  const SizedBox(height: 16),
                  AppTextField(label: 'BAIRRO', hint: 'Seu bairro', controller: _bairroCtrl, validator: (v) => _required(v, 'o bairro')),
                  const SizedBox(height: 16),
                  AppTextField(label: 'CIDADE', hint: 'Sua cidade', controller: _cidadeCtrl, validator: (v) => _required(v, 'a cidade')),
                  const SizedBox(height: 16),
                  AppTextField(label: 'ESTADO', hint: 'SP', controller: _estadoCtrl, textInputAction: TextInputAction.done, validator: (v) => _required(v, 'o estado')),
                  const SizedBox(height: 28),
                  AppButton(label: 'Concluir cadastro', onPressed: _save, isLoading: _loading),
                ],
              ),
            ),
          ),
        ),
      );
}
