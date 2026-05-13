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
  // ── Step control ─────────────────────────────────────────────────────────────
  int _step = 1; // 1 = email, 2 = OTP + nova senha

  // ── Step 1 ───────────────────────────────────────────────────────────────────
  final _emailCtrl = TextEditingController();
  bool _loadingStep1 = false;

  // ── Step 2 ───────────────────────────────────────────────────────────────────
  final List<TextEditingController> _otpCtrl =
      List.generate(6, (_) { return TextEditingController(); });
  final List<FocusNode> _otpFocus =
      List.generate(6, (_) { return FocusNode(); });

  final _senhaCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();
  bool _showSenha = false;
  bool _showConfirm = false;
  bool _loadingStep2 = false;

  // ── Timer ────────────────────────────────────────────────────────────────────
  Timer? _timer;
  int _segundos = 40;

  @override
  void dispose() {
    _emailCtrl.dispose();
    for (final c in _otpCtrl) { c.dispose(); }
    for (final f in _otpFocus) { f.dispose(); }
    _senhaCtrl.dispose();
    _confirmCtrl.dispose();
    _timer?.cancel();
    super.dispose();
  }

  void _startTimer() {
    _segundos = 40;
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (_segundos > 0) {
        setState(() => _segundos--);
      } else {
        _timer?.cancel();
      }
    });
  }

  // ── Mask email ────────────────────────────────────────────────────────────────
  String _maskEmail(String email) {
    final parts = email.split('@');
    if (parts.length != 2) return email;
    final name = parts[0];
    final domain = parts[1];
    if (name.length <= 2) return '${name[0]}•••@$domain';
    return '${name[0]}${'•' * (name.length - 2)}${name[name.length - 1]}@$domain';
  }

  // ── Password strength ─────────────────────────────────────────────────────────
  _PasswordStrength _checkStrength(String senha) {
    if (senha.isEmpty) return _PasswordStrength.none;
    final hasLen = senha.length >= 8;
    final hasUpper = senha.contains(RegExp(r'[A-Z]'));
    final hasNum = senha.contains(RegExp(r'[0-9]'));
    final hasSpecial = senha.contains(RegExp(r'[!@#$%^&*(),.?":{}|<>]'));
    final score = [hasLen, hasUpper, hasNum, hasSpecial].where((b) => b).length;
    if (score <= 1) return _PasswordStrength.weak;
    if (score <= 2) return _PasswordStrength.medium;
    if (score == 3) return _PasswordStrength.good;
    return _PasswordStrength.strong;
  }

  // ── OTP box input handler ─────────────────────────────────────────────────────
  void _onOtpChanged(String val, int index) {
    if (val.length == 1 && index < 5) {
      _otpFocus[index + 1].requestFocus();
    } else if (val.isEmpty && index > 0) {
      _otpFocus[index - 1].requestFocus();
    }
    setState(() {});
  }

  String get _otpCode => _otpCtrl.map((c) => c.text).join();

  // ── Step 1: send code ─────────────────────────────────────────────────────────
  Future<void> _sendCode() async {
    final email = _emailCtrl.text.trim();
    if (email.isEmpty || !email.contains('@')) {
      _showError('Digite um e-mail válido');
      return;
    }
    setState(() => _loadingStep1 = true);
    try {
      await ref.read(authRepositoryProvider).forgotPassword(email);
      _startTimer();
      setState(() { _step = 2; _loadingStep1 = false; });
      // auto-focus first OTP box
      Future.delayed(const Duration(milliseconds: 300), () {
        if (mounted) _otpFocus[0].requestFocus();
      });
    } catch (e) {
      setState(() => _loadingStep1 = false);
      _showError(e.toString());
    }
  }

  // ── Step 2: reset password ────────────────────────────────────────────────────
  Future<void> _resetPassword() async {
    if (_otpCode.length < 6) {
      _showError('Insira o código de 6 dígitos');
      return;
    }
    if (_senhaCtrl.text.length < 8) {
      _showError('A senha deve ter pelo menos 8 caracteres');
      return;
    }
    if (_senhaCtrl.text != _confirmCtrl.text) {
      _showError('As senhas não coincidem');
      return;
    }
    setState(() => _loadingStep2 = true);
    try {
      await ref.read(authRepositoryProvider).resetPassword(
        token: _otpCode,
        novaSenha: _senhaCtrl.text,
      );
      if (mounted) {
        _showSuccess('Senha redefinida com sucesso!');
        context.go('/login');
      }
    } catch (e) {
      setState(() => _loadingStep2 = false);
      _showError(e.toString());
    }
  }

  void _showError(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), backgroundColor: AppColors.error),
    );
  }

  void _showSuccess(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), backgroundColor: AppColors.success),
    );
  }

  // ── Resend ────────────────────────────────────────────────────────────────────
  Future<void> _resend() async {
    if (_segundos > 0) return;
    try {
      await ref.read(authRepositoryProvider).forgotPassword(_emailCtrl.text.trim());
      _startTimer();
    } catch (e) {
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
            // ── Top bar ──────────────────────────────────────────────────────
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 8, 16, 0),
              child: Row(
                children: [
                  IconButton(
                    onPressed: () {
                      if (_step == 2) {
                        setState(() { _step = 1; _timer?.cancel(); });
                      } else {
                        context.pop();
                      }
                    },
                    icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
                  ),
                  const Spacer(),
                  // Step indicator
                  _StepIndicator(currentStep: _step),
                ],
              ),
            ),

            // ── Scrollable body ───────────────────────────────────────────────
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(24, 24, 24, 24),
                child: _step == 1 ? _buildStep1() : _buildStep2(),
              ),
            ),

            // ── Bottom action ─────────────────────────────────────────────────
            _buildBottomBar(),
          ],
        ),
      ),
    );
  }

  // ══════════════════════════════════════════════════════════════════════════════
  // STEP 1
  // ══════════════════════════════════════════════════════════════════════════════
  Widget _buildStep1() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Icon
        Center(
          child: _DashedCircleIcon(
            icon: Icons.mail_outline_rounded,
            color: AppColors.primary,
          ),
        ),
        const SizedBox(height: 28),

        // Title
        const Text(
          'Esqueceu sua senha?\nA gente te ajuda.',
          style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800, height: 1.2),
        ),
        const SizedBox(height: 10),
        const Text(
          'Digite o e-mail da sua conta Workin. Enviaremos um código de 6 dígitos em poucos segundos.',
          style: TextStyle(fontSize: 14, color: AppColors.textSecondary, height: 1.5),
        ),
        const SizedBox(height: 32),

        // Email field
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
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: AppColors.border),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: AppColors.border),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: AppColors.primary, width: 2),
            ),
          ),
        ),
        const SizedBox(height: 16),

        // Security note
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppColors.surfaceVariant,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(Icons.lock_outline_rounded, size: 16, color: AppColors.textTertiary),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'Por segurança, não revelamos se o e-mail existe. Cheque sua caixa de entrada.',
                  style: TextStyle(fontSize: 12, color: AppColors.textSecondary, height: 1.4),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // ══════════════════════════════════════════════════════════════════════════════
  // STEP 2
  // ══════════════════════════════════════════════════════════════════════════════
  Widget _buildStep2() {
    final strength = _checkStrength(_senhaCtrl.text);
    final senhaCoincide = _confirmCtrl.text.isNotEmpty &&
        _senhaCtrl.text == _confirmCtrl.text;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Icon
        Center(
          child: _DashedCircleIcon(
            icon: Icons.lock_outline_rounded,
            color: AppColors.primary,
          ),
        ),
        const SizedBox(height: 28),

        // Title
        const Text(
          'Cole o código que enviamos.',
          style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800, height: 1.2),
        ),
        const SizedBox(height: 10),
        RichText(
          text: TextSpan(
            style: const TextStyle(fontSize: 14, color: AppColors.textSecondary, height: 1.5),
            children: [
              const TextSpan(text: 'Enviamos para '),
              TextSpan(
                text: _maskEmail(_emailCtrl.text.trim()),
                style: const TextStyle(fontWeight: FontWeight.w600, color: AppColors.textPrimary),
              ),
              TextSpan(
                text: '. O código expira em 0:${_segundos.toString().padLeft(2, '0')}',
              ),
            ],
          ),
        ),
        const SizedBox(height: 28),

        // OTP boxes
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: List.generate(6, (i) => _OtpBox(
            controller: _otpCtrl[i],
            focusNode: _otpFocus[i],
            onChanged: (val) => _onOtpChanged(val, i),
          )),
        ),
        const SizedBox(height: 12),

        // Resend
        Center(
          child: GestureDetector(
            onTap: _segundos == 0 ? _resend : null,
            child: Text(
              _segundos > 0
                  ? 'Não recebeu? Reenviar em $_segundos s'
                  : 'Não recebeu? Reenviar agora',
              style: TextStyle(
                fontSize: 13,
                color: _segundos > 0 ? AppColors.textTertiary : AppColors.primary,
                fontWeight: _segundos == 0 ? FontWeight.w600 : FontWeight.w400,
                decoration: _segundos == 0 ? TextDecoration.underline : null,
              ),
            ),
          ),
        ),
        const SizedBox(height: 28),

        // Nova senha
        const Text(
          'NOVA SENHA',
          style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.textSecondary, letterSpacing: 0.8),
        ),
        const SizedBox(height: 8),
        ValueListenableBuilder(
          valueListenable: _senhaCtrl,
          builder: (context2, value, child) {
            return TextField(
              controller: _senhaCtrl,
              obscureText: !_showSenha,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                hintText: '••••••••',
                prefixIcon: const Icon(Icons.lock_outline_rounded, size: 20, color: AppColors.textTertiary),
                suffixIcon: IconButton(
                  icon: Icon(
                    _showSenha ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                    size: 20,
                    color: AppColors.textTertiary,
                  ),
                  onPressed: () => setState(() => _showSenha = !_showSenha),
                ),
                filled: true,
                fillColor: AppColors.background,
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: AppColors.border)),
                enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: AppColors.border)),
                focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: AppColors.primary, width: 2)),
              ),
            );
          },
        ),

        // Strength indicator
        if (_senhaCtrl.text.isNotEmpty) ...[
          const SizedBox(height: 8),
          _PasswordStrengthBar(strength: strength),
          const SizedBox(height: 6),
          _PasswordStrengthHints(senha: _senhaCtrl.text),
        ],

        const SizedBox(height: 16),

        // Confirmar senha
        const Text(
          'CONFIRMAR NOVA SENHA',
          style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.textSecondary, letterSpacing: 0.8),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _confirmCtrl,
          obscureText: !_showConfirm,
          onChanged: (_) => setState(() {}),
          decoration: InputDecoration(
            hintText: '••••••••',
            prefixIcon: const Icon(Icons.lock_outline_rounded, size: 20, color: AppColors.textTertiary),
            suffixIcon: _confirmCtrl.text.isEmpty
                ? IconButton(
                    icon: Icon(
                      _showConfirm ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                      size: 20,
                      color: AppColors.textTertiary,
                    ),
                    onPressed: () => setState(() => _showConfirm = !_showConfirm),
                  )
                : Icon(
                    senhaCoincide ? Icons.check_circle_rounded : Icons.cancel_rounded,
                    size: 20,
                    color: senhaCoincide ? AppColors.success : AppColors.error,
                  ),
            filled: true,
            fillColor: AppColors.background,
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: AppColors.border)),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide(
                color: _confirmCtrl.text.isEmpty
                    ? AppColors.border
                    : senhaCoincide
                        ? AppColors.success
                        : AppColors.error,
              ),
            ),
            focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: AppColors.primary, width: 2)),
          ),
        ),
      ],
    );
  }

  // ── Bottom bar ────────────────────────────────────────────────────────────────
  Widget _buildBottomBar() {
    return Container(
      padding: EdgeInsets.fromLTRB(24, 16, 24, MediaQuery.of(context).padding.bottom + 16),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Action button
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: (_loadingStep1 || _loadingStep2)
                  ? null
                  : (_step == 1 ? _sendCode : _resetPassword),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                elevation: 0,
              ),
              child: (_loadingStep1 || _loadingStep2)
                  ? const SizedBox(
                      width: 22, height: 22,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                    )
                  : Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          _step == 1 ? 'Enviar código' : 'Redefinir senha',
                          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(width: 8),
                        const Icon(Icons.arrow_forward_rounded, size: 18),
                      ],
                    ),
            ),
          ),
          const SizedBox(height: 14),
          // Back to login
          GestureDetector(
            onTap: () => context.go('/login'),
            child: const Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.arrow_back_rounded, size: 14, color: AppColors.textSecondary),
                SizedBox(width: 4),
                Text(
                  'Voltar para o login',
                  style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ══════════════════════════════════════════════════════════════════════════════
// Step indicator
// ══════════════════════════════════════════════════════════════════════════════
class _StepIndicator extends StatelessWidget {
  final int currentStep;
  const _StepIndicator({required this.currentStep});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _StepDot(index: 1, currentStep: currentStep),
        Container(
          width: 32,
          height: 2,
          decoration: BoxDecoration(
            color: currentStep >= 2 ? AppColors.primary : AppColors.border,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        _StepDot(index: 2, currentStep: currentStep),
        const SizedBox(width: 8),
        Text(
          '$currentStep/2',
          style: const TextStyle(fontSize: 12, color: AppColors.textTertiary, fontWeight: FontWeight.w600),
        ),
      ],
    );
  }
}

class _StepDot extends StatelessWidget {
  final int index;
  final int currentStep;
  const _StepDot({required this.index, required this.currentStep});

  @override
  Widget build(BuildContext context) {
    final done = index < currentStep;
    final active = index == currentStep;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      width: 24,
      height: 24,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: (done || active) ? AppColors.primary : Colors.transparent,
        border: Border.all(
          color: (done || active) ? AppColors.primary : AppColors.border,
          width: 2,
        ),
      ),
      child: Center(
        child: done
            ? const Icon(Icons.check_rounded, size: 14, color: Colors.white)
            : active
                ? Text('$index', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Colors.white))
                : Text('$index', style: const TextStyle(fontSize: 12, color: AppColors.textTertiary)),
      ),
    );
  }
}

// ══════════════════════════════════════════════════════════════════════════════
// Dashed circle icon
// ══════════════════════════════════════════════════════════════════════════════
class _DashedCircleIcon extends StatelessWidget {
  final IconData icon;
  final Color color;
  const _DashedCircleIcon({required this.icon, required this.color});

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _DashedCirclePainter(color: color),
      child: Container(
        width: 90,
        height: 90,
        alignment: Alignment.center,
        child: Container(
          width: 66,
          height: 66,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: color.withValues(alpha: 0.10),
          ),
          child: Icon(icon, size: 30, color: color),
        ),
      ),
    );
  }
}

class _DashedCirclePainter extends CustomPainter {
  final Color color;
  const _DashedCirclePainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color.withValues(alpha: 0.35)
      ..strokeWidth = 1.5
      ..style = PaintingStyle.stroke;

    const dashCount = 24;
    const dashAngle = 3.14159 * 2 / dashCount;
    final radius = size.width / 2 - 1;
    final center = Offset(size.width / 2, size.height / 2);

    for (int i = 0; i < dashCount; i++) {
      final startAngle = i * dashAngle;
      final endAngle = startAngle + dashAngle * 0.55;
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        startAngle,
        endAngle - startAngle,
        false,
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_DashedCirclePainter old) => old.color != color;
}

// ══════════════════════════════════════════════════════════════════════════════
// OTP box
// ══════════════════════════════════════════════════════════════════════════════
class _OtpBox extends StatefulWidget {
  final TextEditingController controller;
  final FocusNode focusNode;
  final ValueChanged<String> onChanged;
  const _OtpBox({required this.controller, required this.focusNode, required this.onChanged});

  @override
  State<_OtpBox> createState() => _OtpBoxState();
}

class _OtpBoxState extends State<_OtpBox> {
  bool _focused = false;

  @override
  void initState() {
    super.initState();
    widget.focusNode.addListener(() => setState(() => _focused = widget.focusNode.hasFocus));
  }

  @override
  Widget build(BuildContext context) {
    final filled = widget.controller.text.isNotEmpty;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 150),
      width: 46,
      height: 54,
      decoration: BoxDecoration(
        color: _focused ? AppColors.primaryLight : AppColors.background,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: _focused
              ? AppColors.primary
              : filled
                  ? AppColors.primary.withValues(alpha: 0.4)
                  : AppColors.border,
          width: _focused ? 2 : 1.5,
        ),
      ),
      child: TextField(
        controller: widget.controller,
        focusNode: widget.focusNode,
        textAlign: TextAlign.center,
        keyboardType: TextInputType.number,
        maxLength: 1,
        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
        style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: AppColors.primary),
        decoration: const InputDecoration(
          counterText: '',
          border: InputBorder.none,
          contentPadding: EdgeInsets.zero,
        ),
        onChanged: widget.onChanged,
      ),
    );
  }
}

// ══════════════════════════════════════════════════════════════════════════════
// Password strength
// ══════════════════════════════════════════════════════════════════════════════
enum _PasswordStrength { none, weak, medium, good, strong }

class _PasswordStrengthBar extends StatelessWidget {
  final _PasswordStrength strength;
  const _PasswordStrengthBar({required this.strength});

  Color get _color {
    switch (strength) {
      case _PasswordStrength.weak: return AppColors.error;
      case _PasswordStrength.medium: return AppColors.warning;
      case _PasswordStrength.good: return AppColors.info;
      case _PasswordStrength.strong: return AppColors.success;
      case _PasswordStrength.none: return AppColors.border;
    }
  }

  double get _fill {
    switch (strength) {
      case _PasswordStrength.weak: return 0.25;
      case _PasswordStrength.medium: return 0.5;
      case _PasswordStrength.good: return 0.75;
      case _PasswordStrength.strong: return 1.0;
      case _PasswordStrength.none: return 0;
    }
  }

  String get _label {
    switch (strength) {
      case _PasswordStrength.weak: return 'Senha fraca';
      case _PasswordStrength.medium: return 'Senha razoável';
      case _PasswordStrength.good: return 'Senha boa';
      case _PasswordStrength.strong: return 'Senha forte';
      case _PasswordStrength.none: return '';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: _fill,
              minHeight: 4,
              backgroundColor: AppColors.border,
              valueColor: AlwaysStoppedAnimation<Color>(_color),
            ),
          ),
        ),
        const SizedBox(width: 8),
        Text(_label, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: _color)),
      ],
    );
  }
}

class _PasswordStrengthHints extends StatelessWidget {
  final String senha;
  const _PasswordStrengthHints({required this.senha});

  @override
  Widget build(BuildContext context) {
    final checks = [
      (senha.length >= 8, '8+ chars'),
      (senha.contains(RegExp(r'[A-Z]')), 'maiúscula'),
      (senha.contains(RegExp(r'[0-9]')), 'número'),
      (senha.contains(RegExp(r'[!@#$%^&*(),.?":{}|<>]')), 'especial'),
    ];

    final allOk = checks.every((c) => c.$1);

    return Row(
      children: [
        Icon(
          allOk ? Icons.check_circle_rounded : Icons.check_circle_outline_rounded,
          size: 14,
          color: allOk ? AppColors.success : AppColors.textTertiary,
        ),
        const SizedBox(width: 4),
        Expanded(
          child: Text(
            checks.map((c) => c.$2).join(' · '),
            style: TextStyle(
              fontSize: 11,
              color: allOk ? AppColors.success : AppColors.textTertiary,
            ),
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}
