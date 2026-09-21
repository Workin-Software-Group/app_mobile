import 'package:flutter/material.dart';

import '../constants/app_colors.dart';
import 'app_avatar.dart';

/// Tamanhos padronizados para avatares de solicitante.
abstract final class SolicitanteAvatarSize {
  static const double sm = 16;
  static const double md = 22;
}

/// Avatar circular padronizado do solicitante, com borda suave.
class SolicitanteAvatar extends StatelessWidget {
  final String name;
  final String? photoUrl;
  final double radius;

  const SolicitanteAvatar({
    super.key,
    required this.name,
    this.photoUrl,
    this.radius = SolicitanteAvatarSize.sm,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: const Color(0xFFE2DAE7)),
      ),
      child: AppAvatar(
        name: name,
        imageUrl: photoUrl,
        radius: radius,
      ),
    );
  }
}

/// Linha padronizada com avatar redondo, label "SOLICITANTE" e nome.
class SolicitanteInfo extends StatelessWidget {
  final String name;
  final String? photoUrl;
  final double radius;
  final bool showLabel;
  final TextStyle? nameStyle;
  final int nameMaxLines;

  const SolicitanteInfo({
    super.key,
    required this.name,
    this.photoUrl,
    this.radius = SolicitanteAvatarSize.sm,
    this.showLabel = true,
    this.nameStyle,
    this.nameMaxLines = 1,
  });

  static const _labelStyle = TextStyle(
    fontSize: 10,
    letterSpacing: 0.3,
    color: AppColors.textTertiary,
    fontWeight: FontWeight.w700,
  );

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        SolicitanteAvatar(name: name, photoUrl: photoUrl, radius: radius),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (showLabel) ...[
                const Text('SOLICITANTE', style: _labelStyle),
                if (nameMaxLines == 1) const SizedBox(height: 1),
              ],
              Text(
                name,
                maxLines: nameMaxLines,
                overflow: TextOverflow.ellipsis,
                style:
                    nameStyle ??
                    const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textSecondary,
                    ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
