import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../constants/app_colors.dart';

// ── Error state ───────────────────────────────────────────────────────────────
class ErrorState extends StatefulWidget {
  final String title;
  final String subtitle;
  final String? errorCode;
  final String retryLabel;
  final VoidCallback onRetry;
  final VoidCallback? onSupport;

  const ErrorState({
    super.key,
    this.title = 'Algo deu errado.',
    this.subtitle = 'Não conseguimos carregar os dados agora. Verifique sua conexão e tente novamente.',
    this.errorCode,
    this.retryLabel = 'Tentar novamente',
    required this.onRetry,
    this.onSupport,
  });

  @override
  State<ErrorState> createState() => _ErrorStateState();
}

class _ErrorStateState extends State<ErrorState> with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _shake;
  late Animation<double> _fade;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 700));
    _shake = TweenSequence([
      TweenSequenceItem(tween: Tween(begin: 0.0, end: -10.0), weight: 1),
      TweenSequenceItem(tween: Tween(begin: -10.0, end: 10.0), weight: 2),
      TweenSequenceItem(tween: Tween(begin: 10.0, end: -6.0), weight: 2),
      TweenSequenceItem(tween: Tween(begin: -6.0, end: 6.0), weight: 2),
      TweenSequenceItem(tween: Tween(begin: 6.0, end: 0.0), weight: 1),
    ]).animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut));
    _fade = CurvedAnimation(parent: _ctrl, curve: Curves.easeIn);
    _ctrl.forward();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _fade,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Illustration with shake
            AnimatedBuilder(
              animation: _shake,
              builder: (_, child) => Transform.translate(
                offset: Offset(_shake.value, 0),
                child: child,
              ),
              child: const _ErrorIllustration(),
            ),
            const SizedBox(height: 28),

            // Title
            Text(
              widget.title,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: Color(0xFF1A1A1A)),
            ),
            const SizedBox(height: 10),

            // Subtitle
            Text(
              widget.subtitle,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 14, color: AppColors.textSecondary, height: 1.6),
            ),

            // Error code badge
            if (widget.errorCode != null) ...[
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                decoration: BoxDecoration(
                  color: const Color(0xFFF5F5F5),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: const Color(0xFFE0E0E0)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text(
                      'ERR',
                      style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.error, fontFamily: 'monospace', letterSpacing: 0.5),
                    ),
                    const Text(' · ', style: TextStyle(fontSize: 11, color: AppColors.textTertiary)),
                    Text(
                      widget.errorCode!,
                      style: const TextStyle(fontSize: 11, color: AppColors.textSecondary, fontFamily: 'monospace', letterSpacing: 0.3),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 28),

            // Retry button (pill shaped)
            GestureDetector(
              onTap: () {
                _ctrl.reset();
                _ctrl.forward();
                widget.onRetry();
              },
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 16),
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  borderRadius: BorderRadius.circular(28),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      widget.retryLabel,
                      style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: Colors.white),
                    ),
                    const SizedBox(width: 6),
                    const Icon(Icons.arrow_forward_rounded, size: 18, color: Colors.white),
                  ],
                ),
              ),
            ),

            // Support link
            if (widget.onSupport != null) ...[
              const SizedBox(height: 16),
              GestureDetector(
                onTap: widget.onSupport,
                child: const Text(
                  'Falar com o suporte',
                  style: TextStyle(fontSize: 14, color: AppColors.textSecondary, fontWeight: FontWeight.w500),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

// ── Error illustration ─────────────────────────────────────────────────────────
class _ErrorIllustration extends StatelessWidget {
  const _ErrorIllustration();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 180,
      height: 160,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Beige background circle
          Container(
            width: 140,
            height: 140,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: const Color(0xFFFFF3E0).withValues(alpha: 0.8),
            ),
          ),

          // Phone icon (center)
          Container(
            width: 80,
            height: 80,
            decoration: BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
              boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.08), blurRadius: 12, offset: const Offset(0, 4))],
            ),
            child: const Icon(Icons.smartphone_rounded, size: 40, color: Color(0xFFBBBBBB)),
          ),

          // Red X badge (top-right of phone)
          Positioned(
            right: 24,
            top: 14,
            child: Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: AppColors.error,
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 3),
              ),
              child: const Icon(Icons.close_rounded, size: 18, color: Colors.white),
            ),
          ),

          // Lightning bolt left
          Positioned(
            left: 14,
            top: 38,
            child: Transform.rotate(
              angle: -0.3,
              child: Icon(Icons.bolt_rounded, size: 28, color: const Color(0xFFFFB800).withValues(alpha: 0.9)),
            ),
          ),

          // Lightning bolt right
          Positioned(
            right: 10,
            bottom: 34,
            child: Transform.rotate(
              angle: 0.2,
              child: Icon(Icons.bolt_rounded, size: 22, color: const Color(0xFFFFB800).withValues(alpha: 0.7)),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Async handler helper ──────────────────────────────────────────────────────
class AsyncStateHandler<T> extends StatelessWidget {
  final AsyncValue<T> asyncValue;
  final Widget Function(T data) builder;
  final Widget? loadingWidget;
  final VoidCallback? onRetry;
  final String? errorCode;

  const AsyncStateHandler({
    super.key,
    required this.asyncValue,
    required this.builder,
    this.loadingWidget,
    this.onRetry,
    this.errorCode,
  });

  @override
  Widget build(BuildContext context) {
    return asyncValue.when(
      loading: () => loadingWidget ?? const Center(child: CircularProgressIndicator(color: AppColors.primary, strokeWidth: 2)),
      error: (e, _) => Center(
        child: ErrorState(
          errorCode: errorCode ?? _codeFromError(e),
          onRetry: onRetry ?? () {},
          onSupport: () {},
        ),
      ),
      data: builder,
    );
  }

  String _codeFromError(Object e) {
    final s = e.toString().toUpperCase();
    if (s.contains('TIMEOUT')) return 'NETWORK_TIMEOUT_408';
    if (s.contains('CONNECTION')) return 'CONNECTION_REFUSED_503';
    if (s.contains('404')) return 'NOT_FOUND_404';
    if (s.contains('401')) return 'UNAUTHORIZED_401';
    if (s.contains('403')) return 'FORBIDDEN_403';
    return 'UNKNOWN_ERROR';
  }
}
