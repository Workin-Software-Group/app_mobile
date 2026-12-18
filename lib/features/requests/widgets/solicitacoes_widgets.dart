import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/widgets/workin_icon.dart';

/// Filtros em pílulas numa faixa cinza (padrão das telas de lista).
class PilulasFiltro<T> extends StatelessWidget {
  const PilulasFiltro({
    super.key,
    required this.opcoes,
    required this.selecionada,
    required this.onSelecionar,
    this.selectedColor,
    this.compacto = false,
  });

  final List<(T, String)> opcoes;
  final T selecionada;
  final ValueChanged<T> onSelecionar;

  /// Cor do fundo da pílula selecionada. Padrão: preto (AppColors.dark).
  final Color? selectedColor;
  final bool compacto;

  @override
  Widget build(BuildContext context) {
    final cor = selectedColor ?? AppColors.dark;
    return Container(
      padding: EdgeInsets.all(compacto ? 2 : 4),
      decoration: BoxDecoration(
        color: AppColors.surfaceVariant,
        borderRadius: BorderRadius.circular(999),
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final (valor, rotulo) in opcoes)
              _Pilula(
                rotulo: rotulo,
                selecionada: valor == selecionada,
                selectedColor: cor,
                compacto: compacto,
                onTap: () => onSelecionar(valor),
              ),
          ],
        ),
      ),
    );
  }
}

class _Pilula extends StatelessWidget {
  const _Pilula({
    required this.rotulo,
    required this.selecionada,
    required this.selectedColor,
    required this.onTap,
    this.compacto = false,
  });

  final String rotulo;
  final bool selecionada;
  final Color selectedColor;
  final VoidCallback onTap;
  final bool compacto;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selecionada,
      child: Material(
        color: selecionada ? selectedColor : Colors.transparent,
        borderRadius: BorderRadius.circular(999),
        child: InkWell(
          borderRadius: BorderRadius.circular(999),
          onTap: onTap,
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: compacto ? 10 : 16,
              vertical: compacto ? 5 : 9,
            ),
            child: Text(
              rotulo,
              style: TextStyle(
                fontSize: compacto ? 12 : 14,
                fontWeight: FontWeight.w600,
                color: selecionada ? Colors.white : AppColors.textSecondary,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Botão redondo de filtro (canto do título), com ponto quando ativo.
class BotaoFiltroRedondo extends StatelessWidget {
  const BotaoFiltroRedondo({
    super.key,
    required this.ativo,
    required this.tooltip,
    required this.onPressed,
  });

  final bool ativo;
  final String tooltip;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        IconButton(
          tooltip: tooltip,
          onPressed: onPressed,
          style: IconButton.styleFrom(
            backgroundColor: AppColors.surfaceVariant,
            fixedSize: const Size(44, 44),
          ),
          icon: const WorkinIcon(
            WorkinIcons.filtros,
            size: 22,
            color: AppColors.textPrimary,
          ),
        ),
        if (ativo)
          Positioned(
            right: 8,
            top: 8,
            child: Container(
              key: const Key('filtro-ativo'),
              width: 9,
              height: 9,
              decoration: BoxDecoration(
                color: AppColors.dark,
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 1.5),
              ),
            ),
          ),
      ],
    );
  }
}

/// "Dom, 11/10/2026" acima de cada grupo de cards.
class CabecalhoDia extends StatelessWidget {
  const CabecalhoDia(this.rotulo, {super.key});

  final String rotulo;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 20, 4, 10),
      child: Text(
        rotulo,
        style: const TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w600,
          color: AppColors.textSecondary,
        ),
      ),
    );
  }
}

// Tons escuros para TEXTO de status e selos (contraste AA, >= 4.5:1 no
// branco). Os fundos dos selos continuam com as cores claras do AppColors.
const corTextoSucesso = Color(0xFF1E8449);
const corTextoUrgente = Color(0xFFC0392B);
const corTextoMedia = Color(0xFF9A6200);
const corTextoAviso = Color(0xFF9A6200);
const corTextoInfo = Color(0xFF1F6FA8);

/// Texto, cor e ícone do status de uma solicitação.
class StatusVisual {
  const StatusVisual(this.texto, this.cor, this.icone);

  final String texto;
  final Color cor;
  final WorkinIcons icone;
}

StatusVisual statusDaSolicitacao(String status) => switch (status) {
  'EM_NEGOCIACAO' => const StatusVisual(
    'Em negociação',
    AppColors.primary,
    WorkinIcons.conversa,
  ),
  'FECHADA' => const StatusVisual(
    'Fechada',
    corTextoSucesso,
    WorkinIcons.check,
  ),
  'CANCELADA' => const StatusVisual(
    'Cancelada',
    AppColors.textSecondary,
    WorkinIcons.cancelado,
  ),
  _ => const StatusVisual(
    'Recebendo propostas',
    AppColors.primary,
    WorkinIcons.relogio,
  ),
};

/// Ação em texto no rodapé do card ("Ver detalhes", "Enviar proposta"...).
class AcaoCard {
  const AcaoCard(this.rotulo, this.onTap);

  final String rotulo;
  final VoidCallback onTap;
}

/// Card de solicitação no padrão de lista: ícone da categoria, título,
/// status, descrição, local/urgência e ações no rodapé.
class CardSolicitacao extends StatelessWidget {
  const CardSolicitacao({
    super.key,
    required this.icone,
    required this.titulo,
    required this.status,
    required this.onTap,
    this.descricao,
    this.local,
    this.urgencia,
    this.acoes = const [],
    this.avatar,
    this.rodape,
    this.destaque,
  });

  final WorkinIcons icone;
  final String titulo;
  final StatusVisual status;
  final String? descricao;
  final String? local;
  final String? urgencia;
  final List<AcaoCard> acoes;
  final VoidCallback onTap;

  /// Substitui o ícone da categoria (ex.: foto do cliente).
  final Widget? avatar;

  /// Linha pequena no fim do conteúdo (ex.: código da OS).
  final String? rodape;
  final Widget? destaque;

  @override
  Widget build(BuildContext context) {
    // (texto, cor do texto, cor do fundo)
    final selo = switch (urgencia) {
      'ALTA' => ('Urgente', corTextoUrgente, AppColors.error),
      'MEDIA' => ('Média', corTextoMedia, AppColors.warning),
      _ => null,
    };

    return Material(
      color: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: AppColors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      avatar ??
                          Container(
                            width: 44,
                            height: 44,
                            decoration: const BoxDecoration(
                              color: AppColors.surfaceVariant,
                              shape: BoxShape.circle,
                            ),
                            child: Center(
                              child: WorkinIcon(
                                icone,
                                size: 26,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              titulo,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                                color: AppColors.textPrimary,
                                height: 1.2,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Row(
                              children: [
                                Flexible(
                                  child: Text(
                                    status.texto,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w500,
                                      color: status.cor,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 4),
                                WorkinIcon(
                                  status.icone,
                                  size: 15,
                                  color: status.cor,
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      if (destaque case final seloData?) ...[
                        const SizedBox(width: 8),
                        Flexible(child: seloData),
                      ],
                    ],
                  ),
                  if (descricao != null && descricao!.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Text(
                      descricao!,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 14,
                        height: 1.35,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                  if (local != null || selo != null) ...[
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 10,
                      runSpacing: 6,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        if (local != null)
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const WorkinIcon(
                                WorkinIcons.localizacao,
                                size: 15,
                                color: AppColors.textTertiary,
                              ),
                              const SizedBox(width: 4),
                              Flexible(
                                child: Text(
                                  local!,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 13,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        if (selo != null)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: selo.$3.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              selo.$1,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: selo.$2,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                  if (rodape != null && rodape!.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Text(
                      rodape!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textTertiary,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            if (acoes.isNotEmpty)
              Container(
                key: const Key('acoes-card'),
                decoration: const BoxDecoration(
                  border: Border(top: BorderSide(color: AppColors.divider)),
                ),
                child: Row(
                  children: [
                    for (final acao in acoes)
                      Expanded(
                        child: TextButton(
                          onPressed: acao.onTap,
                          style: TextButton.styleFrom(
                            foregroundColor: AppColors.textPrimary,
                            padding: const EdgeInsets.symmetric(
                              vertical: 14,
                              horizontal: 8,
                            ),
                            shape: const RoundedRectangleBorder(),
                          ),
                          child: Text(
                            acao.rotulo,
                            textAlign: TextAlign.center,
                            style: Theme.of(context).textTheme.labelLarge
                                ?.copyWith(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.textPrimary,
                                ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
