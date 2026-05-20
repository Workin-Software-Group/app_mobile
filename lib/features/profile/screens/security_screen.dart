import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/network/api_client.dart';

// ── Models ────────────────────────────────────────────────────────────────────
class SessionModel {
  final String id;
  final String device;
  final String location;
  final String timeAgo;
  final bool isCurrent;
  final String deviceType; // 'phone', 'tablet', 'desktop', 'browser'

  const SessionModel({
    required this.id,
    required this.device,
    required this.location,
    required this.timeAgo,
    required this.isCurrent,
    required this.deviceType,
  });

  factory SessionModel.fromJson(Map<String, dynamic> j) => SessionModel(
    id: j['id'] ?? '',
    device: j['device'] ?? j['dispositivo'] ?? 'Dispositivo desconhecido',
    location: j['location'] ?? j['localizacao'] ?? 'Local desconhecido',
    timeAgo: j['time_ago'] ?? j['tempo'] ?? 'Agora',
    isCurrent: j['is_current'] ?? j['atual'] ?? false,
    deviceType: j['device_type'] ?? 'browser',
  );
}

class SecurityHistoryModel {
  final String label;
  final String time;
  final bool isAlert;

  const SecurityHistoryModel({
    required this.label,
    required this.time,
    required this.isAlert,
  });

  factory SecurityHistoryModel.fromJson(Map<String, dynamic> j) =>
      SecurityHistoryModel(
        label: j['label'] ?? 'Evento de seguranca',
        time: j['time'] ?? '',
        isAlert: j['is_alert'] ?? false,
      );
}

// ── Providers ─────────────────────────────────────────────────────────────────
final securityScoreProvider = FutureProvider<double>((ref) async {
  try {
    final res = await ApiClient.dio.get('/users/me/security-score');
    final data = res.data['data'] ?? res.data;
    return (data['score'] as num?)?.toDouble() ?? 7.0;
  } catch (_) {
    return 7.0;
  }
});

final sessionsProvider = FutureProvider<List<SessionModel>>((ref) async {
  try {
    final res = await ApiClient.dio.get('/users/me/sessions');
    final data = res.data['data'] ?? res.data;
    final list = data['sessions'] ?? data;
    return (list as List)
        .map((e) => SessionModel.fromJson(e as Map<String, dynamic>))
        .toList();
  } catch (_) {
    return [
      const SessionModel(
        id: '1',
        device: 'Este dispositivo',
        location: 'Sua localização',
        timeAgo: 'Agora',
        isCurrent: true,
        deviceType: 'phone',
      ),
    ];
  }
});

final securityHistoryProvider = FutureProvider<List<SecurityHistoryModel>>((
  ref,
) async {
  final res = await ApiClient.dio.get('/users/me/security-history');
  final data = res.data['data'] ?? res.data;
  return (data as List)
      .map((e) => SecurityHistoryModel.fromJson(e as Map<String, dynamic>))
      .toList();
});

// ── Screen ────────────────────────────────────────────────────────────────────
class SecurityScreen extends ConsumerStatefulWidget {
  const SecurityScreen({super.key});

  @override
  ConsumerState<SecurityScreen> createState() => _SecurityScreenState();
}

class _SecurityScreenState extends ConsumerState<SecurityScreen> {
  final bool _twoFactor = false;
  final bool _biometrics = true;

  // ── Change password ───────────────────────────────────────────────────────
  void _changePassword() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _ChangePasswordSheet(),
    );
  }

  void _showUnavailable(String feature) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('$feature ainda nao esta disponivel no backend.'),
        backgroundColor: AppColors.textPrimary,
      ),
    );
  }

  // ── Revoke session ────────────────────────────────────────────────────────
  Future<void> _revokeSession(SessionModel session) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text(
          'Encerrar sessão?',
          style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
        ),
        content: Text('Dispositivo: ${session.device}'),
        actions: [
          TextButton(
            onPressed: () => ctx.pop(false),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () => ctx.pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.error,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            child: const Text('Encerrar'),
          ),
        ],
      ),
    );
    if (ok == true) {
      try {
        await ApiClient.dio.delete('/users/me/sessions/${session.id}');
        ref.invalidate(sessionsProvider);
      } catch (_) {}
    }
  }

  Future<void> _revokeAll() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text(
          'Encerrar todas as sessões?',
          style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
        ),
        content: const Text(
          'Você será deslogado em todos os dispositivos, exceto neste.',
        ),
        actions: [
          TextButton(
            onPressed: () => ctx.pop(false),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () => ctx.pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.error,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            child: const Text('Encerrar todas'),
          ),
        ],
      ),
    );
    if (ok == true) {
      try {
        await ApiClient.dio.delete('/users/me/sessions');
        ref.invalidate(sessionsProvider);
      } catch (_) {}
    }
  }

  @override
  Widget build(BuildContext context) {
    final scoreAsync = ref.watch(securityScoreProvider);
    final sessionsAsync = ref.watch(sessionsProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        leading: BackButton(onPressed: () => context.pop()),
        title: const Column(
          children: [
            Text(
              'Segurança',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
            ),
            Text(
              'Conta protegida',
              style: TextStyle(fontSize: 11, color: AppColors.textSecondary),
            ),
          ],
        ),
        centerTitle: true,
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(height: 1),
        ),
      ),
      body: RefreshIndicator(
        color: AppColors.primary,
        onRefresh: () async {
          ref.invalidate(securityScoreProvider);
          ref.invalidate(sessionsProvider);
          ref.invalidate(securityHistoryProvider);
        },
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // ── Security score ────────────────────────────────────────
              scoreAsync.when(
                loading: () => const SizedBox(
                  height: 140,
                  child: Center(
                    child: CircularProgressIndicator(color: AppColors.primary),
                  ),
                ),
                error: (_, _) => const SizedBox(),
                data: (score) => _ScoreCard(score: score),
              ),
              const SizedBox(height: 20),

              // ── Access section ────────────────────────────────────────
              _SectionLabel('ACESSO'),
              const SizedBox(height: 8),
              Container(
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.border),
                ),
                child: Column(
                  children: [
                    _SecMenuItem(
                      icon: Icons.lock_outline_rounded,
                      title: 'Alterar senha',
                      subtitle: 'Recomendado a cada 3 meses',
                      onTap: _changePassword,
                      isFirst: true,
                      isLast: false,
                    ),
                    const Divider(height: 1, indent: 56),
                    _SecToggleItem(
                      icon: Icons.security_outlined,
                      title: 'Verificação em 2 etapas',
                      subtitle: 'Receba código via SMS a cada login',
                      value: _twoFactor,
                      onChanged: (_) =>
                          _showUnavailable('Verificacao em 2 etapas'),
                    ),
                    const Divider(height: 1, indent: 56),
                    _SecToggleItem(
                      icon: Icons.fingerprint_rounded,
                      title: 'Login com biometria',
                      subtitle: 'Digital ou Face ID',
                      value: _biometrics,
                      onChanged: (_) => _showUnavailable('Login com biometria'),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // ── Sessions ──────────────────────────────────────────────
              sessionsAsync.when(
                loading: () => const SizedBox(
                  height: 80,
                  child: Center(
                    child: CircularProgressIndicator(
                      color: AppColors.primary,
                      strokeWidth: 2,
                    ),
                  ),
                ),
                error: (_, _) => const SizedBox(),
                data: (sessions) => Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        const _SectionLabel('SESSÕES ATIVAS'),
                        const Spacer(),
                        if (sessions.length > 1)
                          GestureDetector(
                            onTap: _revokeAll,
                            child: const Text(
                              'Encerrar todas',
                              style: TextStyle(
                                fontSize: 12,
                                color: AppColors.error,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Container(
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Column(
                        children: List.generate(sessions.length * 2 - 1, (i) {
                          if (i.isOdd) {
                            return const Divider(height: 1, indent: 16);
                          }
                          final s = sessions[i ~/ 2];
                          return _SessionItem(
                            session: s,
                            onRevoke: () => _revokeSession(s),
                          );
                        }),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // ── History ───────────────────────────────────────────────
              const _SectionLabel('HISTÓRICO'),
              const SizedBox(height: 8),
              Container(
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.border),
                ),
                child: Column(
                  children: const [
                    _HistoryItem(
                      label: 'Login bem-sucedido · iPhone',
                      time: 'hoje · 08:14',
                      isAlert: false,
                    ),
                    Divider(height: 1, indent: 16),
                    _HistoryItem(
                      label: 'Senha alterada',
                      time: '09 mar',
                      isAlert: false,
                    ),
                    Divider(height: 1, indent: 16),
                    _HistoryItem(
                      label: '2 tentativas inválidas',
                      time: '02 mar',
                      isAlert: true,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 32),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Score card ────────────────────────────────────────────────────────────────
class _ScoreCard extends StatelessWidget {
  final double score;
  const _ScoreCard({required this.score});

  Color get _color {
    if (score >= 8) return AppColors.success;
    if (score >= 6) return AppColors.warning;
    return AppColors.error;
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          // Circular score
          SizedBox(
            width: 90,
            height: 90,
            child: CustomPaint(
              painter: _ScoreRingPainter(score: score, color: _color),
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      score.toStringAsFixed(1),
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        color: _color,
                      ),
                    ),
                    Text(
                      '/10',
                      style: TextStyle(
                        fontSize: 11,
                        color: _color.withValues(alpha: 0.7),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(width: 20),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'SCORE DE SEGURANÇA',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textSecondary,
                    letterSpacing: 0.7,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  score >= 8
                      ? 'Conta bem protegida!'
                      : score >= 6
                      ? 'Segurança razoável'
                      : 'Atenção necessária',
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                // Mini progress bars
                ...[
                  ('Senha forte', score >= 7),
                  ('2FA ativo', false),
                  ('Biometria', true),
                ].map(
                  (item) => Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: Row(
                      children: [
                        Icon(
                          item.$2
                              ? Icons.check_circle_rounded
                              : Icons.radio_button_unchecked_rounded,
                          size: 13,
                          color: item.$2
                              ? AppColors.success
                              : AppColors.textTertiary,
                        ),
                        const SizedBox(width: 5),
                        Text(
                          item.$1,
                          style: TextStyle(
                            fontSize: 11,
                            color: item.$2
                                ? AppColors.textPrimary
                                : AppColors.textTertiary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ScoreRingPainter extends CustomPainter {
  final double score;
  final Color color;
  const _ScoreRingPainter({required this.score, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 - 6;
    final bgPaint = Paint()
      ..color = AppColors.border
      ..strokeWidth = 8
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    final fgPaint = Paint()
      ..color = color
      ..strokeWidth = 8
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    canvas.drawCircle(center, radius, bgPaint);
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      (score / 10) * 2 * math.pi,
      false,
      fgPaint,
    );
  }

  @override
  bool shouldRepaint(_ScoreRingPainter old) =>
      old.score != score || old.color != color;
}

// ── Session item ──────────────────────────────────────────────────────────────
class _SessionItem extends StatelessWidget {
  final SessionModel session;
  final VoidCallback onRevoke;
  const _SessionItem({required this.session, required this.onRevoke});

  IconData get _icon {
    switch (session.deviceType) {
      case 'phone':
        return Icons.smartphone_rounded;
      case 'tablet':
        return Icons.tablet_rounded;
      case 'desktop':
        return Icons.computer_rounded;
      default:
        return Icons.public_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: session.isCurrent
                  ? AppColors.primaryLight
                  : AppColors.background,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              _icon,
              size: 18,
              color: session.isCurrent
                  ? AppColors.primary
                  : AppColors.textSecondary,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      session.device,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (session.isCurrent) ...[
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.success,
                          borderRadius: BorderRadius.circular(5),
                        ),
                        child: const Text(
                          'ATUAL',
                          style: TextStyle(
                            fontSize: 9,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                Text(
                  '${session.location} · ${session.timeAgo}',
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          if (!session.isCurrent)
            GestureDetector(
              onTap: onRevoke,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: AppColors.errorLight,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: AppColors.error.withValues(alpha: 0.3),
                  ),
                ),
                child: const Text(
                  'Sair',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppColors.error,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

// ── History item ──────────────────────────────────────────────────────────────
class _HistoryItem extends StatelessWidget {
  final String label;
  final String time;
  final bool isAlert;
  const _HistoryItem({
    required this.label,
    required this.time,
    required this.isAlert,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: isAlert ? AppColors.error : AppColors.textTertiary,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                fontSize: 13,
                color: isAlert ? AppColors.error : AppColors.textPrimary,
                fontWeight: isAlert ? FontWeight.w600 : FontWeight.normal,
              ),
            ),
          ),
          Text(
            time,
            style: const TextStyle(fontSize: 11, color: AppColors.textTertiary),
          ),
        ],
      ),
    );
  }
}

// ── Helpers ───────────────────────────────────────────────────────────────────
class _SectionLabel extends StatelessWidget {
  final String text;
  const _SectionLabel(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 11,
        fontWeight: FontWeight.w700,
        color: AppColors.textTertiary,
        letterSpacing: 0.8,
      ),
    );
  }
}

class _SecMenuItem extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final bool isFirst;
  final bool isLast;
  const _SecMenuItem({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    required this.isFirst,
    required this.isLast,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.only(
        topLeft: Radius.circular(isFirst ? 16 : 0),
        topRight: Radius.circular(isFirst ? 16 : 0),
        bottomLeft: Radius.circular(isLast ? 16 : 0),
        bottomRight: Radius.circular(isLast ? 16 : 0),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: AppColors.background,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, size: 18, color: AppColors.textSecondary),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.chevron_right_rounded,
              size: 18,
              color: AppColors.textTertiary,
            ),
          ],
        ),
      ),
    );
  }
}

class _SecToggleItem extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;
  const _SecToggleItem({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: AppColors.background,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 18, color: AppColors.textSecondary),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  subtitle,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          Switch(
            value: value,
            onChanged: onChanged,
            activeTrackColor: AppColors.primary,
          ),
        ],
      ),
    );
  }
}

// ── Change password sheet ─────────────────────────────────────────────────────
class _ChangePasswordSheet extends StatefulWidget {
  @override
  State<_ChangePasswordSheet> createState() => _ChangePasswordSheetState();
}

class _ChangePasswordSheetState extends State<_ChangePasswordSheet> {
  final _atualCtrl = TextEditingController();
  final _novaCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();
  bool _showAtual = false;
  bool _showNova = false;
  bool _loading = false;

  @override
  void dispose() {
    _atualCtrl.dispose();
    _novaCtrl.dispose();
    _confirmCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_atualCtrl.text.trim().isEmpty ||
        _novaCtrl.text.trim().isEmpty ||
        _confirmCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Preencha todos os campos'),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }
    if (_novaCtrl.text != _confirmCtrl.text) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('As senhas nao coincidem'),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }
    if (_novaCtrl.text.length < 8) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Minimo 8 caracteres'),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }
    if (_atualCtrl.text == _novaCtrl.text) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('A nova senha precisa ser diferente da atual'),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }
    setState(() => _loading = true);
    try {
      await ApiClient.dio.patch(
        '/users/me/password',
        data: {'senha_atual': _atualCtrl.text, 'nova_senha': _novaCtrl.text},
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Senha alterada com sucesso!'),
            backgroundColor: AppColors.success,
          ),
        );
        Navigator.of(context).pop();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.toString()),
            backgroundColor: AppColors.error,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Container(
        decoration: const BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.border,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                const Text(
                  'Alterar senha',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
                ),
                const Spacer(),
                IconButton(
                  icon: const Icon(Icons.close_rounded),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
            const SizedBox(height: 20),
            _PassField(
              ctrl: _atualCtrl,
              label: 'SENHA ATUAL',
              show: _showAtual,
              onToggle: () => setState(() => _showAtual = !_showAtual),
            ),
            const SizedBox(height: 14),
            _PassField(
              ctrl: _novaCtrl,
              label: 'NOVA SENHA',
              show: _showNova,
              onToggle: () => setState(() => _showNova = !_showNova),
            ),
            const SizedBox(height: 14),
            _PassField(
              ctrl: _confirmCtrl,
              label: 'CONFIRMAR NOVA SENHA',
              show: _showNova,
              onToggle: null,
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _loading ? null : _save,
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
                    : const Text(
                        'Salvar nova senha',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 15,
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

class _PassField extends StatelessWidget {
  final TextEditingController ctrl;
  final String label;
  final bool show;
  final VoidCallback? onToggle;
  const _PassField({
    required this.ctrl,
    required this.label,
    required this.show,
    this.onToggle,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w700,
            color: AppColors.textSecondary,
            letterSpacing: 0.7,
          ),
        ),
        const SizedBox(height: 6),
        TextField(
          controller: ctrl,
          obscureText: !show,
          decoration: InputDecoration(
            hintText: '••••••••',
            prefixIcon: const Icon(
              Icons.lock_outline_rounded,
              size: 18,
              color: AppColors.textTertiary,
            ),
            suffixIcon: onToggle != null
                ? IconButton(
                    icon: Icon(
                      show
                          ? Icons.visibility_outlined
                          : Icons.visibility_off_outlined,
                      size: 18,
                      color: AppColors.textTertiary,
                    ),
                    onPressed: onToggle,
                  )
                : null,
            filled: true,
            fillColor: AppColors.background,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 14,
            ),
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
      ],
    );
  }
}
