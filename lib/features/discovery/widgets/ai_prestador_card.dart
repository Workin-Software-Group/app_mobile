import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/widgets/foto_com_selos.dart';
import '../models/provider_model.dart';

String _localDe(String? cidade, String? estado) {
  final cidadeLimpa = cidade?.trim() ?? '';
  final estadoLimpo = estado?.trim() ?? '';
  if (cidadeLimpa.isEmpty) return estadoLimpo;
  if (estadoLimpo.isEmpty) return cidadeLimpa;
  return '$cidadeLimpa · $estadoLimpo';
}

String rotuloAtuacao(ProviderModel provider) {
  final areas = AreaAtendimento.porCidadeEstado(provider.areas);
  AreaAtendimento? principal;
  for (final area in areas) {
    if (area.principal) {
      principal = area;
      break;
    }
    principal ??= area;
  }
  if (principal != null) {
    final local = _localDe(principal.cidade, principal.estado);
    if (local.isNotEmpty) return local;
  }
  return _localDe(provider.cidade, provider.estado);
}

class PrestadorIaSelos extends StatelessWidget {
  final ProviderModel provider;

  const PrestadorIaSelos({super.key, required this.provider});

  @override
  Widget build(BuildContext context) {
    final local = rotuloAtuacao(provider);
    final certificados = provider.certificados;
    final temCertificado = certificados.isNotEmpty;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (local.isNotEmpty)
          _Selo(
            icone: Icons.place_outlined,
            texto: local,
            cor: AppColors.textSecondary,
            fundo: const Color(0xFFF3F1F6),
          ),
        if (local.isNotEmpty) const SizedBox(height: 6),
        _Selo(
          icone: Icons.workspace_premium_outlined,
          texto: temCertificado
              ? 'Certificado em ${certificados.join(', ')}'
              : 'Sem certificado',
          cor: temCertificado ? AppColors.success : AppColors.textSecondary,
          fundo: temCertificado
              ? AppColors.successLight
              : const Color(0xFFF3F1F6),
        ),
      ],
    );
  }
}

class AiPrestadorCard extends StatelessWidget {
  static const double largura = 132;
  static const double altura = 188;

  final ProviderModel provider;

  const AiPrestadorCard({super.key, required this.provider});

  @override
  Widget build(BuildContext context) {
    final categoria = provider.categorias.isEmpty
        ? null
        : provider.categorias.first;
    final local = rotuloAtuacao(provider);
    final temCertificado = provider.certificados.isNotEmpty;
    final certificado = temCertificado
        ? 'Certificado em ${provider.certificados.join(', ')}'
        : 'Sem certificado';
    return Semantics(
      button: true,
      label: 'Abrir perfil de ${provider.nome}',
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: provider.id.trim().isEmpty
              ? null
              : () => context.push(
                  '/providers/${Uri.encodeComponent(provider.id)}',
                ),
          borderRadius: BorderRadius.circular(12),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
            child: Column(
              children: [
                FotoComSelos(
                  nome: provider.nome,
                  fotoUrl: provider.fotoPerfil,
                  radius: 30,
                  verificado: provider.isVerificado,
                  premium: provider.isPremium,
                ),
                const SizedBox(height: 8),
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
                if (categoria != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    categoria,
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
                if (local.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    local,
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 11,
                      height: 1.2,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
                const SizedBox(height: 2),
                Text(
                  certificado,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11,
                    height: 1.2,
                    fontWeight: FontWeight.w600,
                    color: temCertificado
                        ? AppColors.success
                        : AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Selo extends StatelessWidget {
  final IconData icone;
  final String texto;
  final Color cor;
  final Color fundo;

  const _Selo({
    required this.icone,
    required this.texto,
    required this.cor,
    required this.fundo,
  });

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: fundo,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        child: Row(
          children: [
            Icon(icone, size: 13, color: cor),
            const SizedBox(width: 4),
            Expanded(
              child: Text(
                texto,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: cor,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
