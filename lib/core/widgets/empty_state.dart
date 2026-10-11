import 'package:flutter/material.dart';
import '../constants/app_colors.dart';
import 'workin_icon.dart';

enum EmptyStateType { orders, search, chat, notifications, proposals }

// ── Empty state ────────────────────────────────────────────────────────────────
class EmptyState extends StatelessWidget {
  final String title;
  final String subtitle;
  final String? buttonLabel;
  final VoidCallback? onButton;
  final String? linkLabel;
  final VoidCallback? onLink;
  final EmptyStateType type;

  const EmptyState({
    super.key,
    required this.title,
    required this.subtitle,
    this.buttonLabel,
    this.onButton,
    this.linkLabel,
    this.onLink,
    this.type = EmptyStateType.orders,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 36),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          // Illustration
          _EmptyIllustration(type: type),
          const SizedBox(height: 28),

          // Title
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: Color(0xFF1A1A1A),
            ),
          ),
          const SizedBox(height: 10),

          // Subtitle
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 14,
              color: AppColors.textSecondary,
              height: 1.6,
            ),
          ),

          // Button
          if (buttonLabel != null) ...[
            const SizedBox(height: 28),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: onButton,
                icon: const WorkinIcon(WorkinIcons.buscar, size: 18),
                label: Text(buttonLabel!),
                style: ElevatedButton.styleFrom(
                  minimumSize: const Size.fromHeight(52),
                ),
              ),
            ),
          ],

          // Link
          if (linkLabel != null) ...[
            const SizedBox(height: 14),
            TextButton(
              onPressed: onLink,
              child: Text(
                'ou $linkLabel',
                style: const TextStyle(
                  fontSize: 13,
                  color: AppColors.textSecondary,
                  decoration: TextDecoration.underline,
                  decorationColor: AppColors.textSecondary,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

// ── Illustration ──────────────────────────────────────────────────────────────
class _EmptyIllustration extends StatelessWidget {
  final EmptyStateType type;
  const _EmptyIllustration({required this.type});

  WorkinIcons get _centerIcon => switch (type) {
    EmptyStateType.search => WorkinIcons.propostas,
    EmptyStateType.chat => WorkinIcons.chat,
    EmptyStateType.notifications => WorkinIcons.sino,
    EmptyStateType.proposals => WorkinIcons.documento,
    _ => WorkinIcons.recibo,
  };

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 180,
      height: 170,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Outer soft purple ring
          Container(
            width: 160,
            height: 160,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.primary.withValues(alpha: 0.08),
            ),
          ),

          // Main purple circle
          Container(
            width: 110,
            height: 110,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.primary.withValues(alpha: 0.15),
            ),
          ),

          // Inner solid purple circle with icon
          Container(
            width: 76,
            height: 76,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.primary,
            ),
            child: WorkinIcon(
              _centerIcon,
              size: 36,
              color: Colors.white,
              accentColor: Colors.white.withValues(alpha: 0.3),
            ),
          ),

          // Secondary icon (magnifying glass floating top-right)
          Positioned(
            right: 8,
            top: 12,
            child: Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
                border: Border.all(color: const Color(0xFFEEEEEE), width: 1.5),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.08),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: const WorkinIcon(
                WorkinIcons.buscar,
                size: 22,
                color: Color(0xFF555555),
              ),
            ),
          ),

          // Decorative dots
          Positioned(
            left: 18,
            bottom: 24,
            child: Container(
              width: 10,
              height: 10,
              decoration: const BoxDecoration(
                color: AppColors.primary,
                shape: BoxShape.circle,
              ),
            ),
          ),
          Positioned(
            right: 30,
            bottom: 16,
            child: Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.4),
                shape: BoxShape.circle,
              ),
            ),
          ),
          Positioned(
            left: 36,
            top: 18,
            child: Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.5),
                shape: BoxShape.circle,
              ),
            ),
          ),
          Positioned(
            right: 14,
            bottom: 44,
            child: Container(
              width: 5,
              height: 5,
              decoration: BoxDecoration(
                color: const Color(0xFF1A1A1A).withValues(alpha: 0.15),
                shape: BoxShape.circle,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
