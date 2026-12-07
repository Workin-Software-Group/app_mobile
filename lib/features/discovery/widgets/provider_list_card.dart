import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/widgets/foto_com_selos.dart';
import '../../../core/utils/formatters.dart';
import '../models/provider_model.dart';
import 'ai_prestador_card.dart';

String _localDoPrestador(ProviderModel provider) {
  final cidade = provider.cidade?.trim() ?? '';
  final estado = provider.estado?.trim() ?? '';
  if (cidade.isEmpty) return estado;
  if (estado.isEmpty) return cidade;
  return '$cidade · $estado';
}

class ProviderListCard extends StatelessWidget {
  final ProviderModel provider;
  final bool isTop;
  final bool isAiSuggested;
  final bool compact;
  const ProviderListCard({
    required this.provider,
    this.isTop = false,
    this.isAiSuggested = false,
    this.compact = false,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final profilePath = '/providers/${Uri.encodeComponent(provider.id)}';
    return Semantics(
      button: true,
      label: 'Abrir perfil de ${provider.nome}',
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: provider.id.isEmpty ? null : () => context.push(profilePath),
          borderRadius: BorderRadius.circular(12),
          child: Padding(
            padding: EdgeInsets.symmetric(
              vertical: compact ? 10 : 14,
              horizontal: compact ? 8 : 0,
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Avatar
                FotoComSelos(
                  nome: provider.nome,
                  fotoUrl: provider.fotoPerfil,
                  radius: 28,
                  verificado: provider.isVerificado,
                  premium: provider.isPremium,
                ),
                const SizedBox(width: 12),

                // Info
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Name + verified + TOP badge
                      Row(
                        children: [
                          Expanded(
                            child: Row(
                              children: [
                                Flexible(
                                  child: Text(
                                    provider.nome,
                                    style: const TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w700,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                if (provider.isVerificado) ...[
                                  const SizedBox(width: 4),
                                  const Icon(
                                    Icons.verified_rounded,
                                    size: 15,
                                    color: Color(0xFF3B9EFF),
                                  ),
                                ],
                                if (isTop) ...[
                                  const SizedBox(width: 6),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 6,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFFF7A00),
                                      borderRadius: BorderRadius.circular(5),
                                    ),
                                    child: const Text(
                                      '★ TOP',
                                      style: TextStyle(
                                        fontSize: 9,
                                        fontWeight: FontWeight.w800,
                                        color: Colors.white,
                                        letterSpacing: 0.3,
                                      ),
                                    ),
                                  ),
                                ],
                                if (isAiSuggested) ...[
                                  const SizedBox(width: 6),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 6,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AppColors.primary,
                                      borderRadius: BorderRadius.circular(5),
                                    ),
                                    child: const Text(
                                      'IA',
                                      style: TextStyle(
                                        fontSize: 9,
                                        fontWeight: FontWeight.w800,
                                        color: Colors.white,
                                        letterSpacing: 0.3,
                                      ),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 2),
                      // Profession + years
                      Text(
                        provider.categorias.isNotEmpty
                            ? provider.categorias.first
                            : 'Serviços ainda não informados',
                        style: const TextStyle(
                          fontSize: 13,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      if (isAiSuggested)
                        Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: PrestadorIaSelos(provider: provider),
                        )
                      else if (_localDoPrestador(provider).isNotEmpty)
                        Text(
                          _localDoPrestador(provider),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 12,
                          ),
                        ),
                      const SizedBox(height: 6),
                      // Rating + distance + works
                      Wrap(
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          const Icon(
                            Icons.star_rounded,
                            size: 13,
                            color: AppColors.warning,
                          ),
                          const SizedBox(width: 2),
                          Text(
                            '${provider.avaliacao.toStringAsFixed(1)} ',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Text(
                            '(${provider.totalAvaliacoes})',
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.textTertiary,
                            ),
                          ),
                          if (provider.distanciaKm != null &&
                              provider.distanciaKm!.isFinite &&
                              provider.distanciaKm! >= 0) ...[
                            const Text(
                              ' · ',
                              style: TextStyle(
                                color: AppColors.textTertiary,
                                fontSize: 12,
                              ),
                            ),
                            Text(
                              provider.distanciaLabel,
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                          if (provider.totalServicos > 0) ...[
                            const Text(
                              ' · ',
                              style: TextStyle(
                                color: AppColors.textTertiary,
                                fontSize: 12,
                              ),
                            ),
                            Text(
                              '${provider.totalServicos} trabalhos',
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 8),
                      // Price + Solicitar button
                      if (!compact)
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            if (provider.precoFrom != null)
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'A PARTIR DE',
                                    style: TextStyle(
                                      fontSize: 9,
                                      color: AppColors.textTertiary,
                                      letterSpacing: 0.3,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  RichText(
                                    text: TextSpan(
                                      children: [
                                        TextSpan(
                                          text: AppFormatters.currency(
                                            provider.precoFrom!,
                                          ),
                                          style: const TextStyle(
                                            fontSize: 18,
                                            fontWeight: FontWeight.w800,
                                            color: Color(0xFF1A1A1A),
                                          ),
                                        ),
                                        const TextSpan(
                                          text: '/visita',
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: AppColors.textTertiary,
                                            fontWeight: FontWeight.w400,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            const Spacer(),
                            GestureDetector(
                              onTap: () => context.push(
                                '/providers/${Uri.encodeComponent(provider.id)}',
                              ),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 18,
                                  vertical: 10,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.primary,
                                  borderRadius: BorderRadius.circular(22),
                                ),
                                child: const Text(
                                  'Solicitar',
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                    ],
                  ),
                ),
                if (compact) ...[
                  const SizedBox(width: 8),
                  const Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.chevron_right_rounded,
                        size: 22,
                        color: AppColors.primary,
                      ),
                      Text(
                        'Ver perfil',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: AppColors.primary,
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ── Colored avatar (consistent color per name) ────────────────────────────────
