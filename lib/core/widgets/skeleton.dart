import 'package:flutter/material.dart';
import '../constants/app_colors.dart';

// ── Base shimmer block ─────────────────────────────────────────────────────────
class SkeletonBox extends StatefulWidget {
  final double width;
  final double height;
  final double borderRadius;

  const SkeletonBox({
    super.key,
    required this.width,
    required this.height,
    this.borderRadius = 8,
  });

  @override
  State<SkeletonBox> createState() => _SkeletonBoxState();
}

class _SkeletonBoxState extends State<SkeletonBox>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _anim;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 1400))..repeat();
    _anim = Tween<double>(begin: -2.0, end: 2.0).animate(
      CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _anim,
      builder: (_, __) => Container(
        width: widget.width,
        height: widget.height,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(widget.borderRadius),
          gradient: LinearGradient(
            begin: Alignment(_anim.value - 1, 0),
            end: Alignment(_anim.value + 1, 0),
            colors: const [
              Color(0xFFEDEDED),
              Color(0xFFF8F8F8),
              Color(0xFFEDEDED),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Provider card skeleton (matches search list card) ──────────────────────────
class ProviderCardSkeleton extends StatelessWidget {
  const ProviderCardSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Avatar circle
          const SkeletonBox(width: 56, height: 56, borderRadius: 28),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Name + verified badge
                Row(
                  children: [
                    const SkeletonBox(width: 140, height: 14),
                    const Spacer(),
                    const SkeletonBox(width: 44, height: 14, borderRadius: 4),
                  ],
                ),
                const SizedBox(height: 7),
                // Profession
                const SkeletonBox(width: 100, height: 11),
                const SizedBox(height: 7),
                // Rating + distance
                const SkeletonBox(width: 170, height: 11),
                const SizedBox(height: 10),
                // Price + button
                Row(
                  children: [
                    const SkeletonBox(width: 90, height: 20),
                    const Spacer(),
                    const SkeletonBox(width: 84, height: 36, borderRadius: 20),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ── Search loading state (matches "Buscando..." mockup) ───────────────────────
class SearchLoadingSkeleton extends StatelessWidget {
  const SearchLoadingSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // "Procurando prestadores" status bar
        Container(
          margin: const EdgeInsets.fromLTRB(16, 12, 16, 16),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFFEEEEEE)),
            boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 8)],
          ),
          child: Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: AppColors.primaryLight,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.search_rounded, size: 18, color: AppColors.primary),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Procurando prestadores',
                      style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: Color(0xFF1A1A1A)),
                    ),
                    const SizedBox(height: 2),
                    _AnimatedSearchStatus(),
                  ],
                ),
              ),
            ],
          ),
        ),

        // Skeleton cards list
        Expanded(
          child: ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 100),
            physics: const NeverScrollableScrollPhysics(),
            itemCount: 4,
            separatorBuilder: (_, _) => const Divider(height: 1, color: Color(0xFFF5F5F5)),
            itemBuilder: (_, _) => const ProviderCardSkeleton(),
          ),
        ),
      ],
    );
  }
}

class _AnimatedSearchStatus extends StatefulWidget {
  @override
  State<_AnimatedSearchStatus> createState() => _AnimatedSearchStatusState();
}

class _AnimatedSearchStatusState extends State<_AnimatedSearchStatus>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  int _step = 0;

  static const _msgs = [
    '● analisando 312 perfis na sua região',
    '●● filtrando por avaliação e distância',
    '●●● quase lá...',
  ];

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 900))
      ..addStatusListener((s) {
        if (s == AnimationStatus.completed) {
          setState(() => _step = (_step + 1) % _msgs.length);
          _ctrl.reset();
          _ctrl.forward();
        }
      });
    _ctrl.forward();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Text(
      _msgs[_step],
      style: const TextStyle(fontSize: 11, color: AppColors.textTertiary),
    );
  }
}

// ── Order card skeleton ────────────────────────────────────────────────────────
class OrderCardSkeleton extends StatelessWidget {
  const OrderCardSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFEEEEEE)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const SkeletonBox(width: 70, height: 11),
              const Spacer(),
              const SkeletonBox(width: 72, height: 22, borderRadius: 6),
            ],
          ),
          const SizedBox(height: 10),
          const SkeletonBox(width: double.infinity, height: 14),
          const SizedBox(height: 7),
          Row(
            children: [
              const SkeletonBox(width: 110, height: 11),
              const Spacer(),
              const SkeletonBox(width: 60, height: 14),
            ],
          ),
        ],
      ),
    );
  }
}
