import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/widgets/app_avatar.dart';
import '../models/provider_model.dart';

class ProviderHorizontalCard extends StatelessWidget {
  final ProviderModel provider;

  const ProviderHorizontalCard({super.key, required this.provider});

  @override
  Widget build(BuildContext context) {
    final category = provider.categorias.isNotEmpty
        ? provider.categorias.first
        : 'Serviço não informado';
    final temAvaliacao = provider.totalAvaliacoes > 0;
    return SizedBox(
      width: 132,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: provider.id.trim().isEmpty
              ? null
              : () => context.push(
                  '/providers/${Uri.encodeComponent(provider.id)}',
                ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
            child: Column(
              children: [
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(3),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: const Color(0xFFE2DAE7)),
                      ),
                      child: AppAvatar(
                        name: provider.nome,
                        imageUrl: provider.fotoPerfil,
                        radius: 40,
                      ),
                    ),
                    if (provider.isVerificado)
                      Positioned(
                        right: 0,
                        bottom: 4,
                        child: Container(
                          padding: const EdgeInsets.all(2),
                          decoration: const BoxDecoration(
                            color: AppColors.background,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.verified_rounded,
                            color: Color(0xFF593669),
                            size: 20,
                            semanticLabel: 'Prestador verificado',
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  provider.nome,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13,
                    height: 1.2,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  category,
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 6),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      temAvaliacao
                          ? Icons.star_rounded
                          : Icons.star_outline_rounded,
                      size: 15,
                      color: const Color(0xFFB57B24),
                    ),
                    const SizedBox(width: 3),
                    Flexible(
                      child: Text(
                        temAvaliacao
                            ? '${provider.avaliacao.toStringAsFixed(1)} (${provider.totalAvaliacoes})'
                            : 'Sem avaliações',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
