import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/widgets/app_avatar.dart';
import '../../../core/widgets/workin_icon.dart';
import '../../requests/widgets/solicitacoes_widgets.dart' show corTextoUrgente;

/// Foto do perfil (abre o Perfil).
class AvatarPerfil extends StatelessWidget {
  const AvatarPerfil({
    super.key,
    required this.nome,
    required this.onTap,
    this.fotoUrl,
  });

  final String nome;
  final String? fotoUrl;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: 'Meu perfil',
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: AppAvatar(
          name: nome.isEmpty ? 'Perfil' : nome,
          imageUrl: fotoUrl,
          radius: 22,
        ),
      ),
    );
  }
}

/// Pílula com o saldo da carteira (ou o texto de reserva), no estilo
/// "My balances".
class PilulaSaldo extends StatelessWidget {
  const PilulaSaldo({super.key, required this.texto, required this.onTap});

  final String texto;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: 'Abrir carteira',
      child: Material(
        color: AppColors.surfaceVariant,
        borderRadius: BorderRadius.circular(999),
        child: InkWell(
          borderRadius: BorderRadius.circular(999),
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 44),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const WorkinIcon(
                    WorkinIcons.carteira,
                    size: 20,
                    color: AppColors.textPrimary,
                  ),
                  const SizedBox(width: 8),
                  // Diminui em vez de cortar: um saldo "R\$ 12.3…" engana.
                  Flexible(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        texto,
                        maxLines: 1,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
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

/// Atalho em card branco: ícone em cima, rótulo embaixo.
class AtalhoBloco extends StatelessWidget {
  const AtalhoBloco({
    super.key,
    required this.icone,
    required this.rotulo,
    required this.onTap,
    this.destaque = false,
  });

  final WorkinIcons icone;
  final String rotulo;
  final VoidCallback onTap;
  /// Se true, o ícone e rótulo ficam em roxo (ex: Perfil profissional).
  final bool destaque;

  @override
  Widget build(BuildContext context) {
    final iconColor =
        destaque ? AppColors.primary : AppColors.textSecondary;
    final labelColor =
        destaque ? AppColors.primary : AppColors.textPrimary;

    return Material(
      color: AppColors.surfaceVariant,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Ink(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 88),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  WorkinIcon(icone, size: 24, color: iconColor),
                  const SizedBox(height: 14),
                  Text(
                    rotulo,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: labelColor,
                      height: 1.2,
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

/// Banner escuro de destaque, com botão branco opcional.
class BannerDestaque extends StatelessWidget {
  const BannerDestaque({
    super.key,
    required this.titulo,
    required this.texto,
    this.acao,
    this.onAcao,
    this.icone = WorkinIcons.documentoVerificado,
  });

  final String titulo;
  final String texto;
  final String? acao;
  final VoidCallback? onAcao;
  final WorkinIcons icone;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.dark,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  titulo,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textLight,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  texto,
                  style: TextStyle(
                    fontSize: 13,
                    color: AppColors.textLight.withValues(alpha: 0.8),
                  ),
                ),
                if (acao != null) ...[
                  const SizedBox(height: 14),
                  TextButton(
                    onPressed: onAcao,
                    style: TextButton.styleFrom(
                      backgroundColor: AppColors.surface,
                      foregroundColor: AppColors.textPrimary,
                      shape: const StadiumBorder(),
                      padding: const EdgeInsets.symmetric(horizontal: 18),
                      textStyle: _rotuloBotao(context),
                    ),
                    child: Text(acao!),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 12),
          WorkinIcon(
            icone,
            size: 44,
            color: AppColors.textLight.withValues(alpha: 0.9),
          ),
        ],
      ),
    );
  }
}

/// Card do carrossel "Explore mais": topo lilás com ícone e etiqueta,
/// título, quem pediu e um botão em pílula.
class CardExplorar extends StatelessWidget {
  const CardExplorar({
    super.key,
    required this.icone,
    required this.etiqueta,
    required this.titulo,
    required this.subtitulo,
    required this.acao,
    required this.onAcao,
    required this.onTap,
    this.avatar,
    this.urgente = false,
  });

  final WorkinIcons icone;
  final String etiqueta;
  final String titulo;
  final String subtitulo;
  final Widget? avatar;
  final bool urgente;
  final String acao;
  final VoidCallback onAcao;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(18),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Ink(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: double.infinity,
                color: AppColors.surfaceVariant,
                padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        WorkinIcon(
                          icone,
                          size: 30,
                          color: AppColors.textSecondary,
                        ),
                        const Spacer(),
                        if (urgente)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.errorLight,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: const Text(
                              'Urgente',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: corTextoUrgente,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      etiqueta,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      titulo,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                        height: 1.25,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        if (avatar != null) ...[
                          avatar!,
                          const SizedBox(width: 6),
                        ],
                        Expanded(
                          child: Text(
                            subtitulo,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    OutlinedButton(
                      onPressed: onAcao,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.textPrimary,
                        side: const BorderSide(color: AppColors.textPrimary),
                        shape: const StadiumBorder(),
                        textStyle: _rotuloBotao(context),
                      ),
                      child: Text(acao),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Rótulo dos botões: parte do tema (fonte Inter) em vez de trocá-lo.
TextStyle? _rotuloBotao(BuildContext context) => Theme.of(
  context,
).textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w700);
