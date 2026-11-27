import 'package:flutter/material.dart';

import '../constants/app_colors.dart';
import 'app_avatar.dart';
import 'workin_icon.dart';

/// Foto de perfil com selo de identidade verificada e selo de assinante premium.
class FotoComSelos extends StatelessWidget {
  const FotoComSelos({
    super.key,
    required this.nome,
    this.fotoUrl,
    this.radius = 24,
    this.verificado = false,
    this.premium = false,
    this.verificadoAEsquerda = false,
  });

  final String nome;
  final String? fotoUrl;
  final double radius;
  final bool verificado;
  final bool premium;

  /// O botão da câmera ocupa o canto inferior direito na capa editável.
  final bool verificadoAEsquerda;

  @override
  Widget build(BuildContext context) {
    final foto = AppAvatar(name: nome, imageUrl: fotoUrl, radius: radius);
    if (!verificado && !premium) return foto;

    final tamanho = (radius * 0.6).clamp(14.0, 22.0);
    return SizedBox(
      width: radius * 2,
      height: radius * 2,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          foto,
          if (premium) const Positioned.fill(child: _AnelPremium()),
          if (premium)
            Positioned(
              top: -2,
              right: -4,
              child: _SeloFoto(
                icone: WorkinIcons.premio,
                cor: AppColors.warning,
                tamanho: tamanho,
                rotulo: 'Assinante premium',
              ),
            ),
          if (verificado)
            Positioned(
              left: verificadoAEsquerda ? -4 : null,
              right: verificadoAEsquerda ? null : -4,
              bottom: -2,
              child: _SeloFoto(
                icone: WorkinIcons.seloVerificado,
                cor: AppColors.primary,
                tamanho: tamanho,
                rotulo: 'Identidade verificada',
              ),
            ),
        ],
      ),
    );
  }
}

class _AnelPremium extends StatelessWidget {
  const _AnelPremium();

  @override
  Widget build(BuildContext context) {
    return const IgnorePointer(
      child: DecoratedBox(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.fromBorderSide(
            BorderSide(color: AppColors.warning, width: 2.5),
          ),
        ),
      ),
    );
  }
}

class _SeloFoto extends StatelessWidget {
  const _SeloFoto({
    required this.icone,
    required this.cor,
    required this.tamanho,
    required this.rotulo,
  });

  final WorkinIcons icone;
  final Color cor;
  final double tamanho;
  final String rotulo;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        shape: BoxShape.circle,
      ),
      child: Padding(
        padding: const EdgeInsets.all(2),
        child: WorkinIcon(
          icone,
          color: cor,
          size: tamanho,
          semanticLabel: rotulo,
        ),
      ),
    );
  }
}
