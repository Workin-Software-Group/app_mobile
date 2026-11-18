import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/widgets/app_avatar.dart';
import '../../../core/widgets/workin_icon.dart';
import '../models/provider_model.dart';

class ProviderHorizontalCard extends StatelessWidget {
  final ProviderModel provider;

  const ProviderHorizontalCard({super.key, required this.provider});

  static const double avatarRadius = 30;
  static const double largura = 88;
  static const double _espacoFotoNome = 8;
  static const double _paddingVertical = 2;
  static const double _nomeFonte = 13;
  static const double _nomeAlturaLinha = 1.2;
  static const int _nomeLinhas = 2;

  /// Altura da lista horizontal: foto + nome (2 linhas) + padding inferior.
  static double alturaNaLista(
    BuildContext context, {
    double paddingInferior = 16,
  }) {
    const foto = avatarRadius * 2;
    const folga = _espacoFotoNome + _paddingVertical * 2 + 8;
    const nome = _nomeFonte * _nomeAlturaLinha * _nomeLinhas;
    return foto +
        folga +
        paddingInferior +
        MediaQuery.textScalerOf(context).scale(nome);
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: largura,
      child: Semantics(
        button: true,
        label: 'Abrir perfil de ${provider.nome}',
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: provider.id.trim().isEmpty
                ? null
                : () => context.push(
                    '/providers/${Uri.encodeComponent(provider.id)}',
                  ),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: 4,
                vertical: _paddingVertical,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Stack(
                    clipBehavior: Clip.none,
                    children: [
                      AppAvatar(
                        name: provider.nome,
                        imageUrl: provider.fotoPerfil,
                        radius: avatarRadius,
                      ),
                      if (provider.isVerificado)
                        const Positioned(
                          right: -4,
                          bottom: -2,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              color: AppColors.surface,
                              shape: BoxShape.circle,
                            ),
                            child: Padding(
                              padding: EdgeInsets.all(2),
                              child: WorkinIcon(
                                WorkinIcons.seloVerificado,
                                color: AppColors.primary,
                                size: 18,
                                semanticLabel: 'Prestador verificado',
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: _espacoFotoNome),
                  Text(
                    provider.nome,
                    textAlign: TextAlign.center,
                    maxLines: _nomeLinhas,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: _nomeFonte,
                      height: _nomeAlturaLinha,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
