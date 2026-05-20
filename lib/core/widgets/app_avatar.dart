import 'dart:io';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import '../constants/app_colors.dart';

class AppAvatar extends StatelessWidget {
  final String? imageUrl;
  final String name;
  final double radius;
  final bool showBadge;
  final bool isOnline;

  const AppAvatar({
    super.key,
    this.imageUrl,
    required this.name,
    this.radius = 24,
    this.showBadge = false,
    this.isOnline = false,
  });

  @override
  Widget build(BuildContext context) {
    final resolvedImageUrl = imageUrl?.trim();
    final hasImage = resolvedImageUrl != null && resolvedImageUrl.isNotEmpty;
    final isNetworkImage =
        hasImage &&
        (resolvedImageUrl.startsWith('http://') ||
            resolvedImageUrl.startsWith('https://'));

    final widget = CircleAvatar(
      radius: radius,
      backgroundColor: _colorForName(name),
      child: hasImage
          ? ClipOval(
              child: isNetworkImage
                  ? CachedNetworkImage(
                      imageUrl: resolvedImageUrl,
                      width: radius * 2,
                      height: radius * 2,
                      fit: BoxFit.cover,
                      errorWidget: (context, error, stackTrace) => _initials,
                    )
                  : Image.file(
                      File(resolvedImageUrl),
                      width: radius * 2,
                      height: radius * 2,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) => _initials,
                    ),
            )
          : _initials,
    );

    if (!showBadge) return widget;

    return Stack(
      children: [
        widget,
        Positioned(
          right: 0,
          bottom: 0,
          child: Container(
            width: radius * 0.6,
            height: radius * 0.6,
            decoration: BoxDecoration(
              color: isOnline ? AppColors.online : AppColors.offline,
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white, width: 1.5),
            ),
          ),
        ),
      ],
    );
  }

  Widget get _initials {
    final parts = name.trim().split(' ');
    final initials = parts.length >= 2
        ? '${parts.first[0]}${parts.last[0]}'.toUpperCase()
        : name.substring(0, name.length.clamp(0, 2)).toUpperCase();
    return Text(
      initials,
      style: TextStyle(
        color: Colors.white,
        fontSize: radius * 0.55,
        fontWeight: FontWeight.w700,
      ),
    );
  }

  Color _colorForName(String name) {
    final colors = [
      const Color(0xFF1ABC9C),
      const Color(0xFF2980B9),
      const Color(0xFF8E44AD),
      const Color(0xFF27AE60),
      const Color(0xFFE67E22),
      const Color(0xFFE74C3C),
      const Color(0xFF2C3E50),
      const Color(0xFF16A085),
    ];
    final index = name.codeUnits.fold(0, (a, b) => a + b) % colors.length;
    return colors[index];
  }
}
