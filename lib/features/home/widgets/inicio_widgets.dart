import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/widgets/app_avatar.dart';
import '../../../core/widgets/workin_icon.dart';

/// "Bom dia" (5h–11h59), "Boa tarde" (12h–17h59) ou "Boa noite".
String saudacaoDoHorario(DateTime agora) {
  if (agora.hour >= 5 && agora.hour < 12) return 'Bom dia';
  if (agora.hour >= 12 && agora.hour < 18) return 'Boa tarde';
  return 'Boa noite';
}

/// Foto do perfil (abre o Perfil). Mesmo ícone na home do contratante e
/// na do prestador: só o círculo da foto, sem bloco nem borda em volta.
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

/// Topo das telas iniciais: foto, saudação, linha principal (endereço ou
/// nome) e o sino de notificações num botão redondo.
class TopoInicio extends StatelessWidget {
  const TopoInicio({
    super.key,
    required this.nome,
    required this.linha1,
    required this.linha2,
    required this.onPerfil,
    required this.onNotificacoes,
    required this.sino,
    this.fotoUrl,
    this.onLinha2,
    this.onAgenda,
  });

  final String nome;
  final String? fotoUrl;
  final String linha1;
  final String linha2;
  final VoidCallback onPerfil;
  final VoidCallback? onLinha2;
  final VoidCallback onNotificacoes;
  final VoidCallback? onAgenda;

  /// Ícone do sino (com contador), ex.: `NotificationBellIcon`.
  final Widget sino;

  @override
  Widget build(BuildContext context) {
    final principal = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Flexible(
          child: Text(
            linha2,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
        ),
        if (onLinha2 != null)
          const WorkinIcon(
            WorkinIcons.chevronBaixo,
            size: 18,
            color: AppColors.textPrimary,
          ),
      ],
    );

    return Row(
      children: [
        AvatarPerfil(nome: nome, fotoUrl: fotoUrl, onTap: onPerfil),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                linha1,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 13,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 2),
              if (onLinha2 == null)
                principal
              else
                InkWell(
                  borderRadius: BorderRadius.circular(8),
                  onTap: onLinha2,
                  child: principal,
                ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        if (onAgenda != null) ...[
          _BotaoTopo(
            tooltip: 'Agenda',
            onPressed: onAgenda!,
            icon: const WorkinIcon(
              WorkinIcons.agenda,
              size: 20,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(width: 8),
        ],
        _BotaoTopo(
          tooltip: 'Notificações',
          onPressed: onNotificacoes,
          icon: sino,
        ),
      ],
    );
  }
}

class _BotaoTopo extends StatelessWidget {
  const _BotaoTopo({
    required this.tooltip,
    required this.onPressed,
    required this.icon,
  });

  final String tooltip;
  final VoidCallback onPressed;
  final Widget icon;

  static final _estilo = IconButton.styleFrom(
    backgroundColor: AppColors.surfaceVariant,
    fixedSize: const Size(44, 44),
  );

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: tooltip,
      onPressed: onPressed,
      style: _estilo,
      icon: icon,
    );
  }
}

/// Título de seção ("Categorias", "Mais bem avaliados") com ação à direita.
class TituloSecao extends StatelessWidget {
  const TituloSecao(this.titulo, {super.key, this.acao, this.onAcao});

  final String titulo;
  final String? acao;
  final VoidCallback? onAcao;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            titulo,
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
        ),
        if (acao != null)
          TextButton(
            onPressed: onAcao,
            style: TextButton.styleFrom(foregroundColor: AppColors.primary),
            child: Text(acao!),
          ),
      ],
    );
  }
}

/// Faixa lilás fina e tocável (ex.: oferta Premium).
class FaixaDestaque extends StatelessWidget {
  const FaixaDestaque({
    super.key,
    required this.icone,
    required this.texto,
    required this.onTap,
  });

  final WorkinIcons icone;
  final String texto;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.primaryLight,
      borderRadius: BorderRadius.circular(999),
      child: InkWell(
        borderRadius: BorderRadius.circular(999),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          child: Row(
            children: [
              WorkinIcon(icone, size: 20, color: AppColors.primaryDark),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  texto,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.primaryDark,
                  ),
                ),
              ),
              const WorkinIcon(
                WorkinIcons.chevronDireita,
                size: 16,
                color: AppColors.primaryDark,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Indicador de desempenho com rótulo, valor e contexto.
class CardIndicador extends StatelessWidget {
  const CardIndicador({
    super.key,
    required this.icone,
    required this.rotulo,
    required this.valor,
    this.complemento,
  });

  final WorkinIcons icone;
  final String rotulo;
  final String valor;
  final String? complemento;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(16),
        boxShadow: const [
          BoxShadow(
            color: Color(0x18121212),
            blurRadius: 8,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              WorkinIcon(icone, size: 16, color: AppColors.primary),
              const SizedBox(width: 5),
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    rotulo,
                    maxLines: 1,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          // Diminui para caber em vez de cortar ("10…") em telas estreitas.
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              valor,
              maxLines: 1,
              style: const TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
              ),
            ),
          ),
          if (complemento != null) ...[
            const SizedBox(height: 2),
            Text(
              complemento!,
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 11,
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
