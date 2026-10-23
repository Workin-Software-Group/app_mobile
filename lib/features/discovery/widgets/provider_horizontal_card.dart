import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/widgets/app_avatar.dart';
import '../../../core/widgets/workin_icon.dart';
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
      width: 150,
      child: Material(
        color: AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: AppColors.border),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: provider.id.trim().isEmpty
              ? null
              : () => context.push(
                  '/providers/${Uri.encodeComponent(provider.id)}',
                ),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    AppAvatar(
                      name: provider.nome,
                      imageUrl: provider.fotoPerfil,
                      radius: 26,
                    ),
                    if (provider.isVerificado)
                      Positioned(
                        right: -4,
                        bottom: -2,
                        child: Container(
                          padding: const EdgeInsets.all(2),
                          decoration: const BoxDecoration(
                            color: AppColors.surface,
                            shape: BoxShape.circle,
                          ),
                          child: const WorkinIcon(
                            WorkinIcons.seloVerificado,
                            color: AppColors.primary,
                            size: 18,
                            semanticLabel: 'Prestador verificado',
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  provider.nome,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 14,
                    height: 1.2,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  category,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    WorkinIcon(
                      temAvaliacao
                          ? WorkinIcons.estrelaCheia
                          : WorkinIcons.estrelaVazia,
                      size: 14,
                      color: const Color(0xFFB57B24),
                    ),
                    const SizedBox(width: 4),
                    Flexible(
                      child: Text(
                        temAvaliacao
                            ? '${provider.avaliacao.toStringAsFixed(1)} (${provider.totalAvaliacoes})'
                            : 'Sem avaliações',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12,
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
