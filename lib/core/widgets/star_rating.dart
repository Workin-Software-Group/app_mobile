import 'package:flutter/material.dart';
import '../constants/app_colors.dart';

class StarRating extends StatelessWidget {
  final double rating;
  final int maxStars;
  final double size;
  final bool showValue;

  const StarRating({
    super.key,
    required this.rating,
    this.maxStars = 5,
    this.size = 16,
    this.showValue = false,
  });

  @override
  Widget build(BuildContext context) {
    final totalEstrelas = maxStars.clamp(0, 10);
    final nota = rating.clamp(0, totalEstrelas.toDouble());
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        ...List.generate(totalEstrelas, (i) {
          if (i < nota.floor()) {
            return Icon(
              Icons.star_rounded,
              size: size,
              color: AppColors.primary,
            );
          } else if (nota - i >= 0.25) {
            return Icon(
              Icons.star_half_rounded,
              size: size,
              color: AppColors.primary,
            );
          }
          return Icon(
            Icons.star_outline_rounded,
            size: size,
            color: AppColors.border,
          );
        }),
        if (showValue) ...[
          const SizedBox(width: 4),
          Text(
            nota.toStringAsFixed(1),
            style: TextStyle(
              fontSize: size * 0.8,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
        ],
      ],
    );
  }
}
