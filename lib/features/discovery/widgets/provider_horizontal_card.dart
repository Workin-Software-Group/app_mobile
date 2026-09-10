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
        : 'Serviços ainda não informados';

    return SizedBox(
      width: 180,
      child: Material(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () =>
              context.push('/providers/${Uri.encodeComponent(provider.id)}'),
          child: Ink(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    AppAvatar(
                      name: provider.nome,
                      imageUrl: provider.fotoPerfil,
                      radius: 25,
                    ),
                    const Spacer(),
                    if (provider.isVerificado)
                      const Icon(
                        Icons.verified_rounded,
                        color: Color(0xFF3B9EFF),
                        size: 18,
                        semanticLabel: 'Prestador verificado',
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  provider.nome,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.w800,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  category,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 12,
                  ),
                ),
                const Spacer(),
                Row(
                  children: [
                    const Icon(
                      Icons.star_rounded,
                      color: AppColors.warning,
                      size: 16,
                    ),
                    const SizedBox(width: 3),
                    Text(
                      provider.avaliacao.toStringAsFixed(1),
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      ' (${provider.totalAvaliacoes})',
                      style: const TextStyle(
                        color: AppColors.textTertiary,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 7),
                Text(
                  _detailLabel(provider),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  String _detailLabel(ProviderModel provider) {
    final details = <String>[];
    if (provider.totalServicos > 0) {
      details.add('${provider.totalServicos} trabalhos');
    }
    final city = provider.cidade?.trim();
    if (city != null && city.isNotEmpty) details.add(city);
    return details.isEmpty ? 'Ver perfil' : details.join(' · ');
  }
}
