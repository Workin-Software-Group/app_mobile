import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_colors.dart';
import '../providers/auth_provider.dart';

class ForgotPasswordScreen extends ConsumerStatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  ConsumerState<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends ConsumerState<ForgotPasswordScreen> {
  // step 1 = email, step 2 = código, step 3 = nova senha
  int _step = 1;
  bool _loading = false;

  // Step 1
  final _emailCtrl = TextEditingController();

  // Step 2
  final List<TextEditingController> _digitCtrl = List.generate(6, (_) => TextEditingController());
  final List<FocusNode> _digitFocus = List.generate(6, (_) => FocusNode());
  Timer? _timer;
  int _segundos = 0;

  // Step 3
  final _passCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();
  bool _passVisible = false;
  bool _confirmVisible = false;

  @override
  void dispose() {
    _emailCtrl.dispose();
    for (final c in _digitCtrl) { c.dispose(); }
    for (final f in _digitFocus) { f.dispose(); }
    _passCtrl.dispose();
    _confirmCtrl.dispose();
    _timer?.cancel();
    super.dispose();
  }

  // ── Helpers ──────────────────────────────────────────────────────────────────

  String get _codigo => _digitCtrl.map((c) => c.text).join();

  String _maskEmail(String email) {
    final parts = email.split('@');
    if (parts.length != 2) return email;
    final name = parts[0];
    if (name.length <= 2) return '${name[0]}•••@${parts[1]}';
    return '${name[0]}${'•' * (name.length - 2)}${name[name.length - 1]}@${parts[1]}';
  }

  void _startTimer() {
    _segundos = 60;
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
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

  // ── Actions ───────────────────────────────────────────────────────────────────

  Future<void> _sendCode() async {
    final email = _emailCtrl.text.trim();
    if (email.isEmpty || !email.contains('@')) {
      _showError('Digite um e-mail válido');
      return;
    }
    setState(() => _loading = true);
    try {
      await ref.read(authRepositoryProvider).forgotPassword(email);
      _startTimer();
      setState(() { _step = 2; _loading = false; });
    } catch (e) {
      setState(() => _loading = false);
      _showError(e.toString());
    }
  }

  Future<void> _resendCode() async {
    if (_segundos > 0) return;
    try {
      await ref.read(authRepositoryProvider).forgotPassword(_emailCtrl.text.trim());
      _startTimer();
      // Clear digit fields
      for (final c in _digitCtrl) { c.clear(); }
      _digitFocus[0].requestFocus();
      setState(() {});
    } catch (e) {
      _showError(e.toString());
    }
  }

  Future<void> _verifyCode() async {
    if (_codigo.length < 6) {
      _showError('Digite os 6 dígitos do código');
      return;
    }
    setState(() => _loading = true);
    try {
      await ref.read(authRepositoryProvider).verifyResetCode(
        email: _emailCtrl.text.trim(),
        codigo: _codigo,
      );
      setState(() { _step = 3; _loading = false; });
    } catch (e) {
      setState(() => _loading = false);
      // Shake / clear all digits and refocus
      for (final c in _digitCtrl) { c.clear(); }
      _digitFocus[0].requestFocus();
      _showError('Código inválido ou expirado');
    }
  }

  Future<void> _resetPassword() async {
    final pass = _passCtrl.text;
    final confirm = _confirmCtrl.text;
    if (pass.length < 8) {
      _showError('A senha deve ter pelo menos 8 caracteres');
      return;
    }
    if (pass != confirm) {
      _showError('As senhas não coincidem');
      return;
    }
    setState(() => _loading = true);
    try {
      await ref.read(authRepositoryProvider).resetPassword(
        email: _emailCtrl.text.trim(),
        codigo: _codigo,
        novaSenha: pass,
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Senha redefinida com sucesso!'),
            backgroundColor: AppColors.success,
          ),
        );
        context.go('/login');
      }
    } catch (e) {
      setState(() => _loading = false);
      _showError(e.toString());
    }
  }

  // ── Build ─────────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surface,
      body: SafeArea(
        child: Column(
          children: [
            // Top bar
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 8, 16, 0),
              child: Row(
                children: [
                  IconButton(
                    onPressed: () {
                      if (_step > 1) {
                        setState(() {
                          _step--;
                          if (_step == 1) _timer?.cancel();
                        });
                      } else {
                        context.pop();
                      }
                    },
                    icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
                  ),
                  // Progress dots
                  const Spacer(),
                  Row(
                    children: List.generate(3, (i) => _StepDot(active: i + 1 == _step, done: i + 1 < _step)),
                  ),
                  const Spacer(),
                  const SizedBox(width: 40), // balance
                ],
              ),
            ),

            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(24, 24, 24, 24),
                child: switch (_step) {
                  1 => _buildEmailStep(),
                  2 => _buildCodeStep(),
                  _ => _buildPasswordStep(),
                },
              ),
            ),

            // Bottom bar
            Container(
              padding: EdgeInsets.fromLTRB(24, 16, 24, MediaQuery.of(context).padding.bottom + 16),
              decoration: const BoxDecoration(
                color: AppColors.surface,
                border: Border(top: BorderSide(color: AppColors.border)),
              ),
              child: SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _loading ? null : _onPrimary,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    elevation: 0,
                  ),
                  child: _loading
                      ? const SizedBox(
                          width: 22, height: 22,
                          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                        )
                      : Text(
                          switch (_step) {
                            1 => 'Enviar código',
                            2 => 'Verificar código',
                            _ => 'Redefinir senha',
                          },
                          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                        ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _onPrimary() {
    switch (_step) {
      case 1: _sendCode(); break;
      case 2: _verifyCode(); break;
      default: _resetPassword();
    }
  }

  // ── Passo 1: E-mail ────────────────────────────────────────────────────────────

  Widget _buildEmailStep() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Center(child: _IconCircle(icon: Icons.mail_outline_rounded, color: AppColors.primary)),
        const SizedBox(height: 28),
        const Text(
          'Esqueceu sua senha?\nA gente te ajuda.',
          style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800, height: 1.2),
        ),
        const SizedBox(height: 10),
        const Text(
          'Digite o e-mail da sua conta. Enviaremos um código de 6 dígitos para redefinir sua senha.',
          style: TextStyle(fontSize: 14, color: AppColors.textSecondary, height: 1.5),
        ),
        const SizedBox(height: 32),
        const Text(
          'E-MAIL CADASTRADO',
          style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.textSecondary, letterSpacing: 0.8),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _emailCtrl,
          keyboardType: TextInputType.emailAddress,
          textInputAction: TextInputAction.done,
          onSubmitted: (_) => _sendCode(),
          decoration: InputDecoration(
            hintText: 'seu@email.com',
            prefixIcon: const Icon(Icons.mail_outline_rounded, size: 20, color: AppColors.textTertiary),
            filled: true,
            fillColor: AppColors.background,
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: AppColors.border)),
            enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: AppColors.border)),
            focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: AppColors.primary, width: 2)),
          ),
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(color: AppColors.surfaceVariant, borderRadius: BorderRadius.circular(12)),
          child: const Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.lock_outline_rounded, size: 16, color: AppColors.textTertiary),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Por segurança, não confirmamos se o e-mail existe.',
                  style: TextStyle(fontSize: 12, color: AppColors.textSecondary, height: 1.4),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // ── Passo 2: Código ────────────────────────────────────────────────────────────

  Widget _buildCodeStep() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Center(child: _IconCircle(icon: Icons.pin_outlined, color: AppColors.primary)),
        const SizedBox(height: 28),
        const Text(
          'Digite o código',
          style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 10),
        RichText(
          textAlign: TextAlign.center,
          text: TextSpan(
            style: const TextStyle(fontSize: 14, color: AppColors.textSecondary, height: 1.5),
            children: [
              const TextSpan(text: 'Enviamos um código de 6 dígitos para '),
              TextSpan(
                text: _maskEmail(_emailCtrl.text.trim()),
                style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.textPrimary),
              ),
            ],
          ),
        ),
        const SizedBox(height: 36),

        // OTP boxes
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(6, (i) => _buildDigitBox(i)),
        ),

        const SizedBox(height: 32),

        // Reenviar
        GestureDetector(
          onTap: _segundos == 0 ? _resendCode : null,
          child: Text(
            _segundos > 0
                ? 'Reenviar código em $_segundos s'
                : 'Não recebeu? Reenviar código',
            style: TextStyle(
              fontSize: 13,
              color: _segundos > 0 ? AppColors.textTertiary : AppColors.primary,
              fontWeight: _segundos == 0 ? FontWeight.w600 : FontWeight.w400,
              decoration: _segundos == 0 ? TextDecoration.underline : null,
            ),
          ),
        ),
        const SizedBox(height: 8),
        const Text(
          'Cheque também a pasta de spam.',
          style: TextStyle(fontSize: 12, color: AppColors.textTertiary),
        ),
      ],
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
          color: isFocused ? AppColors.primary : (hasValue ? AppColors.primary.withValues(alpha: 0.4) : AppColors.border),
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
        style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: AppColors.textPrimary),
        decoration: const InputDecoration(
          counterText: '',
          border: InputBorder.none,
          contentPadding: EdgeInsets.zero,
        ),
        onChanged: (val) {
          setState(() {});
          if (val.isNotEmpty) {
            if (i < 5) {
              _digitFocus[i + 1].requestFocus();
            } else {
              // Last digit filled — auto-verify
              _digitFocus[i].unfocus();
              if (_codigo.length == 6) _verifyCode();
            }
          } else if (i > 0) {
            _digitFocus[i - 1].requestFocus();
          }
        },
        onTap: () => setState(() {}),
      ),
    );
  }

  // ── Passo 3: Nova senha ────────────────────────────────────────────────────────

  Widget _buildPasswordStep() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Center(child: _IconCircle(icon: Icons.lock_reset_rounded, color: AppColors.success)),
        const SizedBox(height: 28),
        const Text(
          'Crie uma nova senha',
          style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800, height: 1.2),
        ),
        const SizedBox(height: 10),
        const Text(
          'Escolha uma senha segura com pelo menos 8 caracteres.',
          style: TextStyle(fontSize: 14, color: AppColors.textSecondary, height: 1.5),
        ),
        const SizedBox(height: 32),

        const Text(
          'NOVA SENHA',
          style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.textSecondary, letterSpacing: 0.8),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _passCtrl,
          obscureText: !_passVisible,
          textInputAction: TextInputAction.next,
          onChanged: (_) => setState(() {}),
          decoration: InputDecoration(
            hintText: '••••••••',
            prefixIcon: const Icon(Icons.lock_outline_rounded, size: 20, color: AppColors.textTertiary),
            suffixIcon: IconButton(
              onPressed: () => setState(() => _passVisible = !_passVisible),
              icon: Icon(_passVisible ? Icons.visibility_off_outlined : Icons.visibility_outlined, size: 20, color: AppColors.textTertiary),
            ),
            filled: true,
            fillColor: AppColors.background,
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: AppColors.border)),
            enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: AppColors.border)),
            focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: AppColors.primary, width: 2)),
          ),
        ),

        const SizedBox(height: 8),
        _PasswordStrengthBar(password: _passCtrl.text),

        const SizedBox(height: 20),
        const Text(
          'CONFIRMAR SENHA',
          style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.textSecondary, letterSpacing: 0.8),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _confirmCtrl,
          obscureText: !_confirmVisible,
          textInputAction: TextInputAction.done,
          onSubmitted: (_) => _resetPassword(),
          decoration: InputDecoration(
            hintText: '••••••••',
            prefixIcon: const Icon(Icons.lock_outline_rounded, size: 20, color: AppColors.textTertiary),
            suffixIcon: IconButton(
              onPressed: () => setState(() => _confirmVisible = !_confirmVisible),
              icon: Icon(_confirmVisible ? Icons.visibility_off_outlined : Icons.visibility_outlined, size: 20, color: AppColors.textTertiary),
            ),
            filled: true,
            fillColor: AppColors.background,
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: AppColors.border)),
            enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: AppColors.border)),
            focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: AppColors.primary, width: 2)),
          ),
        ),
      ],
    );
  }
}

// ── Widgets auxiliares ────────────────────────────────────────────────────────

class _StepDot extends StatelessWidget {
  final bool active;
  final bool done;
  const _StepDot({required this.active, required this.done});

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      margin: const EdgeInsets.symmetric(horizontal: 3),
      width: active ? 20 : 8,
      height: 8,
      decoration: BoxDecoration(
        color: (active || done) ? AppColors.primary : AppColors.border,
        borderRadius: BorderRadius.circular(4),
      ),
    );
  }
}

class _IconCircle extends StatelessWidget {
  final IconData icon;
  final Color color;
  const _IconCircle({required this.icon, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 80, height: 80,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: color.withValues(alpha: 0.10),
        border: Border.all(color: color.withValues(alpha: 0.25), width: 1.5),
      ),
      child: Icon(icon, size: 36, color: color),
    );
  }
}

class _PasswordStrengthBar extends StatelessWidget {
  final String password;
  const _PasswordStrengthBar({required this.password});

  (int, String, Color) get _strength {
    if (password.isEmpty) return (0, '', AppColors.border);
    int score = 0;
    if (password.length >= 8) score++;
    if (password.contains(RegExp(r'[A-Z]'))) score++;
    if (password.contains(RegExp(r'[0-9]'))) score++;
    if (password.contains(RegExp(r'[!@#\$%^&*]'))) score++;
    return switch (score) {
      1 => (1, 'Fraca', Colors.red),
      2 => (2, 'Razoável', Colors.orange),
      3 => (3, 'Boa', Colors.lightGreen),
      4 => (4, 'Forte', AppColors.success),
      _ => (0, '', AppColors.border),
    };
  }

  @override
  Widget build(BuildContext context) {
    final (score, label, color) = _strength;
    if (score == 0) return const SizedBox.shrink();
    return Row(
      children: [
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: score / 4,
              backgroundColor: AppColors.border,
              valueColor: AlwaysStoppedAnimation(color),
              minHeight: 4,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Text(label, style: TextStyle(fontSize: 11, color: color, fontWeight: FontWeight.w600)),
      ],
    );
  }
}
