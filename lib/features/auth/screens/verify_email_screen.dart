import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_colors.dart';
import '../providers/auth_provider.dart';
import '../../../core/widgets/workin_icon.dart';

class VerifyEmailScreen extends ConsumerStatefulWidget {
  final String email;

  const VerifyEmailScreen({super.key, required this.email});

  @override
  ConsumerState<VerifyEmailScreen> createState() => _VerifyEmailScreenState();
}

class _VerifyEmailScreenState extends ConsumerState<VerifyEmailScreen> {
  static const _totalDigitos = 6;

  final List<TextEditingController> _digitCtrl = List.generate(
    _totalDigitos,
    (_) => TextEditingController(),
  );
  final List<FocusNode> _digitFocus = List.generate(
    _totalDigitos,
    (_) => FocusNode(),
  );
  Timer? _timer;
  int _segundos = 60;
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _startTimer();
  }

  @override
  void dispose() {
    for (final controlador in _digitCtrl) {
      controlador.dispose();
    }
    for (final foco in _digitFocus) {
      foco.dispose();
    }
    _timer?.cancel();
    super.dispose();
  }

  String get _codigo => _digitCtrl.map((c) => c.text).join();

  String _maskEmail(String email) {
    final partes = email.split('@');
    if (partes.length != 2 || partes.first.isEmpty) return email;
    final nome = partes.first;
    final dominio = partes.last;
    if (nome.length <= 2) return '${nome[0]}•••@$dominio';
    return '${nome[0]}${'•' * (nome.length - 2)}${nome[nome.length - 1]}@$dominio';
  }

  void _startTimer() {
    _segundos = 60;
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) {
        _timer?.cancel();
        return;
      }
      if (_segundos > 0) {
        setState(() => _segundos--);
      } else {
        _timer?.cancel();
      }
    });
  }

  void _showError(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), backgroundColor: AppColors.error),
    );
  }

  void _redirecionarUsuarioAutenticado() {
    final usuario = ref.read(authProvider).user;
    if (usuario == null) return;
    if (usuario.isAmbos) {
      context.go('/role-selection');
    } else if (usuario.isPrestador) {
      context.go('/provider/documents/onboarding');
    } else {
      context.go('/onboarding/client-basic-profile');
    }
  }

  Future<void> _verify() async {
    if (_codigo.length < _totalDigitos) {
      _showError('Digite os 6 dígitos do código');
      return;
    }
    setState(() => _loading = true);
    final ok = await ref
        .read(authProvider.notifier)
        .verifyEmail(email: widget.email, codigo: _codigo);
    if (!mounted) return;
    setState(() => _loading = false);
    if (ok) {
      _redirecionarUsuarioAutenticado();
    } else {
      for (final controlador in _digitCtrl) {
        controlador.clear();
      }
      _digitFocus[0].requestFocus();
      _showError(ref.read(authProvider).error ?? 'Código inválido ou expirado');
    }
  }

  Future<void> _resend() async {
    if (_segundos > 0 || _loading) return;
    setState(() => _loading = true);
    final ok = await ref
        .read(authProvider.notifier)
        .resendVerification(widget.email);
    if (!mounted) return;
    setState(() => _loading = false);
    if (ok) {
      _startTimer();
      for (final controlador in _digitCtrl) {
        controlador.clear();
      }
      _digitFocus[0].requestFocus();
    } else {
      _showError(
        ref.read(authProvider).error ?? 'Não foi possível reenviar o código',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surface,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 8, 16, 0),
              child: Row(
                children: [
                  IconButton(
                    onPressed: () => context.go('/login'),
                    icon: const WorkinIcon(
                      WorkinIcons.voltar,
                      size: 20,
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(24, 24, 24, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Center(
                      child: Container(
                        width: 80,
                        height: 80,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: AppColors.primary.withValues(alpha: 0.10),
                          border: Border.all(
                            color: AppColors.primary.withValues(alpha: 0.25),
                            width: 1.5,
                          ),
                        ),
                        child: const WorkinIcon(
                          WorkinIcons.emailLido,
                          size: 36,
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                    const SizedBox(height: 28),
                    const Text(
                      'Confirme seu e-mail',
                      style: TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.w800,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 10),
                    RichText(
                      textAlign: TextAlign.center,
                      text: TextSpan(
                        style: const TextStyle(
                          fontSize: 14,
                          color: AppColors.textSecondary,
                          height: 1.5,
                        ),
                        children: [
                          const TextSpan(
                            text: 'Enviamos um código de 6 dígitos para ',
                          ),
                          TextSpan(
                            text: _maskEmail(widget.email),
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 36),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: List.generate(_totalDigitos, _buildDigitBox),
                    ),
                    const SizedBox(height: 32),
                    GestureDetector(
                      onTap: _segundos == 0 ? _resend : null,
                      child: Text(
                        _segundos > 0
                            ? 'Reenviar código em $_segundos s'
                            : 'Não recebeu? Reenviar código',
                        style: TextStyle(
                          fontSize: 13,
                          color: _segundos > 0
                              ? AppColors.textTertiary
                              : AppColors.primary,
                          fontWeight: _segundos == 0
                              ? FontWeight.w600
                              : FontWeight.w400,
                          decoration: _segundos == 0
                              ? TextDecoration.underline
                              : null,
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Cheque também a pasta de spam.',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppColors.textTertiary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Container(
              padding: EdgeInsets.fromLTRB(
                24,
                16,
                24,
                MediaQuery.of(context).padding.bottom + 16,
              ),
              decoration: const BoxDecoration(
                color: AppColors.surface,
                border: Border(top: BorderSide(color: AppColors.border)),
              ),
              child: SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _loading ? null : _verify,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    elevation: 0,
                  ),
                  child: _loading
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Text(
                          'Verificar código',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDigitBox(int i) {
    final isFocused = _digitFocus[i].hasFocus;
    final hasValue = _digitCtrl[i].text.isNotEmpty;
    return Container(
      width: 44,
      height: 54,
      margin: const EdgeInsets.symmetric(horizontal: 4),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isFocused
              ? AppColors.primary
              : (hasValue
                    ? AppColors.primary.withValues(alpha: 0.4)
                    : AppColors.border),
          width: isFocused ? 2 : 1.5,
        ),
      ),
      child: TextField(
        controller: _digitCtrl[i],
        focusNode: _digitFocus[i],
        keyboardType: TextInputType.number,
        textAlign: TextAlign.center,
        maxLength: 1,
        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
        style: const TextStyle(
          fontSize: 22,
          fontWeight: FontWeight.w800,
          color: AppColors.textPrimary,
        ),
        decoration: const InputDecoration(
          counterText: '',
          border: InputBorder.none,
          contentPadding: EdgeInsets.zero,
        ),
        onChanged: (val) {
          setState(() {});
          if (val.isNotEmpty) {
            if (i < _totalDigitos - 1) {
              _digitFocus[i + 1].requestFocus();
            } else {
              _digitFocus[i].unfocus();
              if (_codigo.length == _totalDigitos) _verify();
            }
          } else if (i > 0) {
            _digitFocus[i - 1].requestFocus();
          }
        },
        onTap: () => setState(() {}),
      ),
    );
  }
}
