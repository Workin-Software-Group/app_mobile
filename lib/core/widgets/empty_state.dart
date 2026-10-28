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
          const SizedBox(height: 24),

          // Title
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: AppColors.dark,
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
            ElevatedButton.icon(
              onPressed: onButton,
              icon: const WorkinIcon(
                WorkinIcons.buscar,
                size: 18,
                color: Colors.white,
              ),
              label: Text(buttonLabel!),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.dark,
                foregroundColor: Colors.white,
                minimumSize: const Size(0, 48),
                padding: const EdgeInsets.symmetric(horizontal: 28),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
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
    return Container(
      width: 88,
      height: 88,
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        color: AppColors.surfaceVariant,
      ),
      child: Center(
        child: WorkinIcon(_centerIcon, size: 34, color: AppColors.dark),
      ),
    );
  }
}
