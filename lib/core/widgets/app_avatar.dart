import 'dart:io';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import '../constants/app_colors.dart';
import '../utils/midia_url.dart';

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
    final resolvedImageUrl = _resolverCaminhoServidor(imageUrl?.trim());
    final hasImage = resolvedImageUrl != null && resolvedImageUrl.isNotEmpty;
    final isNetworkImage = hasImage && _ehUrlHttps(resolvedImageUrl);
    final isLocalImage = hasImage && _ehCaminhoLocal(resolvedImageUrl);

    final ladoEmPixels = (radius * 2 * MediaQuery.devicePixelRatioOf(context))
        .round();
    final widget = CircleAvatar(
      radius: radius,
      backgroundColor: _corParaNome(name),
      child: hasImage && (isNetworkImage || isLocalImage)
          ? ClipOval(
              child: isNetworkImage
                  ? CachedNetworkImage(
                      imageUrl: resolvedImageUrl,
                      width: radius * 2,
                      height: radius * 2,
                      memCacheWidth: ladoEmPixels,
                      memCacheHeight: ladoEmPixels,
                      fit: BoxFit.cover,
                      errorWidget: (context, error, stackTrace) => _iniciais,
                    )
                  : Image.file(
                      File(resolvedImageUrl),
                      width: radius * 2,
                      height: radius * 2,
                      cacheWidth: ladoEmPixels,
                      cacheHeight: ladoEmPixels,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) => _iniciais,
                    ),
            )
          : _iniciais,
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

  Widget get _iniciais {
    final partes = name.trim().split(RegExp(r'\s+'));
    final iniciais = partes.length >= 2
        ? '${_primeiroCaractere(partes.first)}${_primeiroCaractere(partes.last)}'
              .toUpperCase()
        : _primeirosCaracteres(name.trim(), 2).toUpperCase();
    return Text(
      iniciais,
      style: TextStyle(
        color: Colors.white,
        fontSize: radius * 0.55,
        fontWeight: FontWeight.w700,
      ),
    );
  }

  /// Fotos enviadas ao servidor chegam como `/uploads/...`, relativas à API;
  /// sem isso seriam tratadas como arquivo do aparelho.
  String? _resolverCaminhoServidor(String? valor) {
    if (valor == null) return null;
    final caminho = valor.startsWith('/') ? valor : '/$valor';
    return caminho.startsWith('/uploads/') ? resolverUrlMidia(valor) : valor;
  }

  bool _ehUrlHttps(String valor) {
    final uri = Uri.tryParse(valor);
    return uri != null &&
        (uri.scheme == 'https' || uri.scheme == 'http') &&
        uri.host.isNotEmpty;
  }

  bool _ehCaminhoLocal(String valor) {
    final uri = Uri.tryParse(valor);
    return RegExp(r'^[a-zA-Z]:[\\/]').hasMatch(valor) ||
        (uri != null && !uri.hasScheme);
  }

  String _primeiroCaractere(String valor) => _primeirosCaracteres(valor, 1);

  String _primeirosCaracteres(String valor, int quantidade) {
    return String.fromCharCodes(valor.runes.take(quantidade));
  }

  Color _corParaNome(String name) {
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
