import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';

/// Carregamento da busca com IA, exibido na própria home.
class AiSearchProcessingView extends StatefulWidget {
  final VoidCallback onCancel;

  const AiSearchProcessingView({super.key, required this.onCancel});

  @override
  State<AiSearchProcessingView> createState() => _AiSearchProcessingViewState();
}

class _AiSearchProcessingViewState extends State<AiSearchProcessingView>
    with SingleTickerProviderStateMixin {
  static const _stepGap = Duration(milliseconds: 1100);

  late final AnimationController _motion;
  final _stage = ValueNotifier<int>(0);
  late final List<Timer> _stepTimers;

  @override
  void initState() {
    super.initState();
    _motion = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    )..repeat();
    _stepTimers = [
      Timer(_stepGap, () {
        if (mounted) _stage.value = 1;
      }),
      Timer(_stepGap * 2, () {
        if (mounted) _stage.value = 2;
      }),
    ];
  }

  @override
  void dispose() {
    for (final timer in _stepTimers) {
      timer.cancel();
    }
    _stage.dispose();
    _motion.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 12),
        _IndeterminateBar(motion: _motion),
        const SizedBox(height: 28),
        Center(child: _AiPulse(motion: _motion)),
        const SizedBox(height: 20),
        const Text(
          'Entendendo seu pedido',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 22,
            height: 28 / 22,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.2,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 8),
        const Text(
          'Isso leva poucos segundos.',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 15,
            height: 22 / 15,
            color: AppColors.textSecondary,
          ),
        ),
        const SizedBox(height: 28),
        ValueListenableBuilder<int>(
          valueListenable: _stage,
          builder: (context, stage, _) =>
              _Steps(stage: stage, motion: _motion),
        ),
        TextButton(
          onPressed: widget.onCancel,
          child: const Text(
            'Cancelar',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
        ),
      ],
    );
  }
}

class _IndeterminateBar extends StatelessWidget {
  final Animation<double> motion;

  const _IndeterminateBar({required this.motion});

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: ClipRRect(
        borderRadius: BorderRadius.circular(2),
        child: SizedBox(
          height: 3,
          child: Stack(
            fit: StackFit.expand,
            children: [
              const ColoredBox(color: Color(0xFFF3EAFA)),
              AnimatedBuilder(
                animation: motion,
                builder: (context, child) => Align(
                  alignment: Alignment(motion.value * 2 - 1, 0),
                  child: child,
                ),
                child: const FractionallySizedBox(
                  widthFactor: 0.38,
                  child: ColoredBox(color: AppColors.primary),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AiPulse extends StatelessWidget {
  final Animation<double> motion;

  const _AiPulse({required this.motion});

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: SizedBox(
        width: 168,
        height: 168,
        child: AnimatedBuilder(
          animation: motion,
          child: const Center(child: _AiPulseCore()),
          builder: (context, child) => CustomPaint(
            painter: _PulseRingsPainter(motion.value, AppColors.primary),
            child: child,
          ),
        ),
      ),
    );
  }
}

class _AiPulseCore extends StatelessWidget {
  const _AiPulseCore();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 76,
      height: 76,
      decoration: const BoxDecoration(
        color: AppColors.primary,
        shape: BoxShape.circle,
      ),
      child: const Icon(
        Icons.auto_awesome_rounded,
        color: Colors.white,
        size: 30,
      ),
    );
  }
}

class _PulseRingsPainter extends CustomPainter {
  final double t;
  final Color color;

  const _PulseRingsPainter(this.t, this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final maxRadius = size.shortestSide / 2;
    canvas.drawCircle(
      center,
      maxRadius * 0.72,
      Paint()..color = color.withValues(alpha: 0.14),
    );
    for (final shift in const [0.0, 0.5]) {
      final progress = Curves.easeOut.transform((t + shift) % 1);
      canvas.drawCircle(
        center,
        maxRadius * (0.46 + 0.54 * progress),
        Paint()..color = color.withValues(alpha: (1 - progress) * 0.34),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _PulseRingsPainter oldDelegate) =>
      oldDelegate.t != t || oldDelegate.color != color;
}

enum _StepPhase { done, active, pending }

class _Steps extends StatelessWidget {
  final int stage;
  final Animation<double> motion;

  const _Steps({required this.stage, required this.motion});

  @override
  Widget build(BuildContext context) {
    final lines = <({_StepPhase phase, String label})>[
      (
        phase: stage == 0 ? _StepPhase.active : _StepPhase.done,
        label: 'Identificando a categoria',
      ),
      (
        phase: stage == 0
            ? _StepPhase.pending
            : stage == 1
            ? _StepPhase.active
            : _StepPhase.done,
        label: 'Buscando profissionais disponíveis',
      ),
      (
        phase: stage < 2 ? _StepPhase.pending : _StepPhase.active,
        label: 'Ordenando por avaliação e distância',
      ),
    ];

    return Column(
      children: [
        for (var i = 0; i < lines.length; i++) ...[
          if (i > 0) const SizedBox(height: 14),
          _StepLine(
            phase: lines[i].phase,
            label: lines[i].label,
            motion: motion,
          ),
        ],
      ],
    );
  }
}

class _StepLine extends StatelessWidget {
  final _StepPhase phase;
  final String label;
  final Animation<double> motion;

  const _StepLine({
    required this.phase,
    required this.label,
    required this.motion,
  });

  @override
  Widget build(BuildContext context) {
    final pending = phase == _StepPhase.pending;
    return Row(
      children: [
        SizedBox(
          width: 20,
          height: 20,
          child: switch (phase) {
            _StepPhase.done => const Icon(
              Icons.check_circle_rounded,
              size: 20,
              color: AppColors.primary,
            ),
            _StepPhase.active => _ActiveDots(motion: motion),
            _StepPhase.pending => const DecoratedBox(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.fromBorderSide(
                  BorderSide(color: Color(0xFFD6D6D2), width: 1.5),
                ),
              ),
            ),
          },
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            label,
            style: TextStyle(
              fontSize: 14,
              fontWeight: pending ? FontWeight.w400 : FontWeight.w500,
              color: pending ? const Color(0xFFA3A39E) : AppColors.textPrimary,
            ),
          ),
        ),
      ],
    );
  }
}

class _ActiveDots extends StatelessWidget {
  final Animation<double> motion;

  const _ActiveDots({required this.motion});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: motion,
      builder: (context, _) => Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          for (var i = 0; i < 3; i++)
            Padding(
              padding: EdgeInsets.only(left: i == 0 ? 0 : 2),
              child: Container(
                width: 4,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(
                    alpha: ((motion.value + i * 0.18) % 1) < 0.55 ? 1 : 0.28,
                  ),
                  shape: BoxShape.circle,
                ),
              ),
            ),
        ],
      ),
    );
  }
}