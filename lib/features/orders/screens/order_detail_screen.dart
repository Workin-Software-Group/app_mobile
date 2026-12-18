import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/network/api_client.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/navegacao.dart';
import '../../../core/widgets/app_avatar.dart';
import '../../home/providers/home_provider.dart';
import '../models/order_model.dart';
import '../providers/order_detail_provider.dart';
import '../services/order_schedule_service.dart';
import '../../schedule/providers/schedule_provider.dart';
import 'orders_list_screen.dart';
import '../../../core/widgets/voice_input_button.dart';
import '../../../core/widgets/workin_icon.dart';

Future<void> _showCancelDialog(
  BuildContext context,
  String orderId,
  String codigoOs,
) async {
  final motivoCtrl = TextEditingController();
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      title: Text(
        'Cancelar $codigoOs?',
        style: const TextStyle(fontWeight: FontWeight.w700),
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Esta ação não pode ser desfeita. Informe o motivo:',
            style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
          ),
          const SizedBox(height: 12),
          VoiceInputCorner(
            controller: motivoCtrl,
            maxLength: 300,
            tooltip: 'Ditar motivo',
            child: TextField(
              controller: motivoCtrl,
              maxLines: 2,
              maxLength: 300,
              decoration: InputDecoration(
                hintText: 'Ex: cliente desistiu, imprevisto...',
                counterText: '',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
                contentPadding: const EdgeInsets.fromLTRB(12, 10, 48, 10),
              ),
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: const Text('Voltar'),
        ),
        ElevatedButton(
          onPressed: () => Navigator.pop(ctx, true),
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.error,
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
          child: const Text('Cancelar OS'),
        ),
      ],
    ),
  );

  if (confirmed != true || !context.mounted) {
    motivoCtrl.dispose();
    return;
  }
  final motivo = motivoCtrl.text.trim().isEmpty
      ? 'Cancelado pelo usuário'
      : motivoCtrl.text.trim();
  motivoCtrl.dispose();

  try {
    await ApiClient.dio.patch(
      '/orders/${Uri.encodeComponent(orderId)}/cancel',
      data: {'motivo': motivo},
    );
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('OS cancelada com sucesso.')),
      );
      context.pop();
    }
  } catch (_) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Nao foi possivel cancelar a OS.'),
          backgroundColor: AppColors.error,
        ),
      );
    }
  }
}

class OrderDetailScreen extends ConsumerWidget {
  final String orderId;
  final bool isProvider;

  const OrderDetailScreen({
    super.key,
    required this.orderId,
    this.isProvider = false,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final orderAsync = ref.watch(orderDetailProvider(orderId));

    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        leading: BackButton(
          onPressed: () => voltar(
            context,
            fallback: isProvider ? '/provider/orders' : '/client/orders',
          ),
        ),
        title: const Text(
          'Detalhes da OS',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
        ),
        actions: [
          orderAsync.when(
            loading: () => const SizedBox(),
            error: (_, _) => const SizedBox(),
            data: (order) {
              final canCancel = [
                'AGUARDANDO_AGENDAMENTO',
                'AGUARDANDO_PAGAMENTO',
                'PAGAMENTO_CONFIRMADO',
                'AGENDADO',
              ].contains(order.status);
              final items = <PopupMenuEntry<String>>[
                if (!isProvider)
                  const PopupMenuItem(
                    value: 'disputa',
                    child: Row(
                      children: [
                        WorkinIcon(
                          WorkinIcons.balanca,
                          size: 18,
                          color: AppColors.error,
                        ),
                        SizedBox(width: 10),
                        Text(
                          'Abrir disputa',
                          style: TextStyle(color: AppColors.error),
                        ),
                      ],
                    ),
                  ),
                if (canCancel)
                  const PopupMenuItem(
                    value: 'cancelar',
                    child: Row(
                      children: [
                        WorkinIcon(
                          WorkinIcons.cancelado,
                          size: 18,
                          color: AppColors.textSecondary,
                        ),
                        SizedBox(width: 10),
                        Text('Cancelar OS'),
                      ],
                    ),
                  ),
              ];
              if (items.isEmpty) return const SizedBox();
              return PopupMenuButton<String>(
                icon: const WorkinIcon(WorkinIcons.maisOpcoes),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                onSelected: (v) {
                  if (v == 'disputa') {
                    final orderId = Uri.encodeComponent(order.id);
                    final query = Uri(
                      queryParameters: {
                        'codigoOs': order.codigoOs,
                        'valor': order.valorFinal.toString(),
                        'prestadorNome': order.prestadorNome ?? '',
                      },
                    ).query;
                    context.push('/open-dispute/$orderId?$query');
                  } else if (v == 'cancelar') {
                    _showCancelDialog(context, order.id, order.codigoOs);
                  }
                },
                itemBuilder: (_) => items,
              );
            },
          ),
        ],
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(height: 1),
        ),
      ),
      body: orderAsync.when(
        loading: () => const Center(
          child: CircularProgressIndicator(color: AppColors.primary),
        ),
        error: (_, _) => const Center(
          child: Text('Nao foi possivel carregar os detalhes da OS.'),
        ),
        data: (order) => _OrderDetailBody(
          orderId: orderId,
          order: order,
          isProvider: isProvider,
        ),
      ),
    );
  }
}

class _OrderDetailBody extends StatelessWidget {
  final String orderId;
  final OrderModel order;
  final bool isProvider;

  const _OrderDetailBody({
    required this.orderId,
    required this.order,
    required this.isProvider,
  });

  @override
  Widget build(BuildContext context) {
    final track = _orderTrack(order, isProvider: isProvider);
    return Column(
      children: [
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _StatusHero(codigoOs: order.codigoOs, track: track),
                const SizedBox(height: 22),
                _PersonCard(
                  name: isProvider
                      ? (order.clienteNome ?? 'Cliente')
                      : (order.prestadorNome ?? 'Prestador'),
                  photo: isProvider ? order.clienteFoto : order.prestadorFoto,
                  subtitle:
                      '${order.servicoTitulo ?? 'Serviço'} · ${AppFormatters.currency(order.valorFinal)}',
                  showSolicitanteStyle: isProvider,
                  chatId: order.chatId,
                  otherName: isProvider
                      ? (order.clienteNome ?? 'Cliente')
                      : (order.prestadorNome ?? 'Prestador'),
                  otherPhoto: isProvider
                      ? order.clienteFoto
                      : order.prestadorFoto,
                  codigoOs: order.codigoOs,
                ),
                const SizedBox(height: 18),
                _Timeline(track: track),
                const SizedBox(height: 20),
                _MetricsRow(order: order),
                const SizedBox(height: 16),

                // ── Endereço ──────────────────────────────
                if (order.enderecoRua != null)
                  _AddressCard(
                    order: order,
                    // Rota só para o prestador, com o pagamento já confirmado.
                    mostrarRota:
                        isProvider &&
                        const [
                          'PAGAMENTO_CONFIRMADO',
                          'AGENDADO',
                          'EM_ANDAMENTO',
                        ].contains(order.status),
                  ),
              ],
            ),
          ),
        ),

        // ── Botão de ação ─────────────────────────────────
        _ActionButton(orderId: orderId, order: order, isProvider: isProvider),
      ],
    );
  }
}

// ── Card do prestador ─────────────────────────────────────────────────────
class _PersonCard extends StatelessWidget {
  final String name;
  final String? subtitle;
  final String? photo;
  final String? chatId;
  final String? otherName;
  final String? otherPhoto;
  final String? codigoOs;
  final bool showSolicitanteStyle;

  const _PersonCard({
    required this.name,
    this.subtitle,
    this.photo,
    this.chatId,
    this.otherName,
    this.otherPhoto,
    this.codigoOs,
    this.showSolicitanteStyle = false,
  });

  @override
  Widget build(BuildContext context) {
    final chatIdentifier = chatId;
    return Row(
      children: [
        AppAvatar(name: name, imageUrl: photo, radius: 24),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 15,
                ),
              ),
              if (subtitle != null)
                Text(
                  subtitle!,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13,
                    height: 1.3,
                    color: AppColors.textSecondary,
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        _RoundAction(
          icon: Icons.chat_bubble_outline_rounded,
          tooltip: 'Mensagem',
          onTap: chatIdentifier == null
              // O chat nasce com a OS; só OS muito antigas podem não ter.
              ? () => ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('O chat desta OS ainda não está disponível.'),
                  ),
                )
              : () => context.push(
                  '/chat/${Uri.encodeComponent(chatIdentifier)}',
                  extra: {
                    'otherName': otherName,
                    'otherPhoto': otherPhoto,
                    'codigoOs': codigoOs ?? '',
                    'souPrestador': showSolicitanteStyle,
                  },
                ),
        ),
      ],
    );
  }
}

class _RoundAction extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback? onTap;

  const _RoundAction({required this.icon, required this.tooltip, this.onTap});

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: AppColors.surface,
        shape: const CircleBorder(side: BorderSide(color: Color(0xFFE0E0DC))),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: SizedBox(
            width: 44,
            height: 44,
            child: Icon(icon, size: 20, color: AppColors.textPrimary),
          ),
        ),
      ),
    );
  }
}

// ── Métricas (valor / agendado / duração) ─────────────────────────────────
class _MetricsRow extends StatelessWidget {
  final OrderModel order;

  const _MetricsRow({required this.order});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        _MetricBox(
          label: 'VALOR',
          value: AppFormatters.currency(order.valorFinal),
        ),
        const SizedBox(width: 8),
        _MetricBox(
          label: 'AGENDADO',
          value: order.dataAgendada != null
              ? AppFormatters.dateTimeCompact(order.dataAgendada!)
              : '—',
        ),
        const SizedBox(width: 8),
        _MetricBox(label: 'DURAÇÃO', value: order.duracaoLabel),
      ],
    );
  }
}

class _MetricBox extends StatelessWidget {
  final String label, value;

  const _MetricBox({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: AppColors.background,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: const TextStyle(
                fontSize: 9,
                color: AppColors.textTertiary,
                letterSpacing: 0.6,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
            ),
          ],
        ),
      ),
    );
  }
}

class _OrderTrack {
  final String pill;
  final String title;
  final String subtitle;
  final int active;
  final bool alert;
  final List<String> labels;
  final List<String?> times;

  const _OrderTrack({
    required this.pill,
    required this.title,
    required this.subtitle,
    required this.active,
    required this.alert,
    required this.labels,
    required this.times,
  });
}

bool _mesmoDia(DateTime data, DateTime hoje) {
  final local = data.toLocal();
  return local.year == hoje.year &&
      local.month == hoje.month &&
      local.day == hoje.day;
}

_OrderTrack _orderTrack(OrderModel order, {required bool isProvider}) {
  final nome = (isProvider ? order.clienteNome : order.prestadorNome) ?? '';
  final partes = nome.trim().split(' ');
  final primeiro = partes.first;
  final agendada = order.dataAgendada;
  final hoje = agendada != null && _mesmoDia(agendada, DateTime.now());
  final horaAgenda = agendada == null ? null : AppFormatters.time(agendada);
  final alert = order.status == 'CANCELADO' || order.status == 'EM_DISPUTA';

  final segundo = switch (order.status) {
    'AGUARDANDO_AGENDAMENTO' => 'Aguardando agendamento',
    'AGUARDANDO_PAGAMENTO' => 'Aguardando pagamento',
    'PAGAMENTO_CONFIRMADO' => 'Pagamento confirmado',
    'AGENDADO' => hoje ? 'A caminho' : 'Agendado',
    _ => 'A caminho',
  };
  final active = switch (order.status) {
    'AGUARDANDO_AGENDAMENTO' ||
    'AGUARDANDO_PAGAMENTO' ||
    'PAGAMENTO_CONFIRMADO' ||
    'AGENDADO' => 1,
    'EM_ANDAMENTO' => 2,
    'CONCLUIDO' => 3,
    'FINALIZADO' => 4,
    _ => 0,
  };
  final title = switch (order.status) {
    'AGUARDANDO_AGENDAMENTO' =>
      isProvider ? 'Agende o serviço' : 'Aguardando agendamento',
    'AGUARDANDO_PAGAMENTO' =>
      isProvider ? 'Aguardando o pagamento' : 'Pague para confirmar',
    'PAGAMENTO_CONFIRMADO' => 'Pagamento confirmado',
    'AGENDADO' =>
      hoje && primeiro.isNotEmpty
          ? '$primeiro está a caminho'
          : 'Serviço agendado',
    'EM_ANDAMENTO' => 'Serviço em andamento',
    'CONCLUIDO' => isProvider ? 'Aguardando a avaliação' : 'Confirme e avalie',
    'FINALIZADO' => 'Serviço concluído',
    'CANCELADO' => 'Pedido cancelado',
    'EM_DISPUTA' => 'Pedido em disputa',
    _ => order.servicoTitulo ?? 'Acompanhamento',
  };
  final subtitle = switch (order.status) {
    'AGUARDANDO_AGENDAMENTO' =>
      isProvider
          ? 'Combine o horário com o cliente pelo chat e marque a data.'
          : 'Combine o horário pelo chat. O prestador vai marcar a data.',
    'AGUARDANDO_PAGAMENTO' =>
      isProvider
          ? 'O agendamento é confirmado quando o cliente pagar.'
          : agendada == null
          ? 'Faça o pagamento para confirmar o agendamento.'
          : 'Marcado para ${AppFormatters.dateTimeCompact(agendada)}. '
                'Pague até lá, senão a OS é cancelada.',
    'PAGAMENTO_CONFIRMADO' =>
      isProvider
          ? 'Combine o horário com o cliente.'
          : 'Pagamento recebido. O próximo passo é o agendamento.',
    'AGENDADO' =>
      agendada == null
          ? 'Horário ainda não definido.'
          : hoje
          ? 'Chegada prevista às ${AppFormatters.time(agendada)}'
          : 'Marcado para ${AppFormatters.dateTimeCompact(agendada)}',
    'EM_ANDAMENTO' => 'O atendimento já começou no local.',
    'CONCLUIDO' =>
      isProvider
          ? 'O cliente ainda precisa confirmar a conclusão.'
          : 'Se estiver tudo certo, confirme para avaliar o serviço.',
    'FINALIZADO' => 'Este pedido já foi encerrado.',
    'CANCELADO' => 'Esta ordem de serviço foi cancelada.',
    'EM_DISPUTA' => 'O pedido está em análise.',
    _ => order.servicoTitulo ?? '',
  };
  final pill = switch (order.status) {
    'AGUARDANDO_AGENDAMENTO' => 'Aguardando agendamento',
    'AGUARDANDO_PAGAMENTO' => 'Aguardando pagamento',
    'AGENDADO' when hoje => 'Ao vivo',
    'EM_ANDAMENTO' => 'Ao vivo',
    'CANCELADO' => 'Cancelado',
    'EM_DISPUTA' => 'Em disputa',
    _ => AppFormatters.statusLabel(order.status),
  };
  final horaDoSegundo = switch (order.status) {
    'AGUARDANDO_PAGAMENTO' ||
    'AGENDADO' ||
    'EM_ANDAMENTO' ||
    'CONCLUIDO' ||
    'FINALIZADO' => horaAgenda,
    _ => null,
  };

  return _OrderTrack(
    pill: pill,
    title: title,
    subtitle: subtitle,
    active: active,
    alert: alert,
    labels: [
      'Pedido confirmado',
      segundo,
      'Serviço em andamento',
      'Concluído e avaliação',
    ],
    times: [
      null,
      horaDoSegundo,
      order.dataInicio == null ? null : AppFormatters.time(order.dataInicio!),
      order.dataFim == null ? null : AppFormatters.time(order.dataFim!),
    ],
  );
}

class _StatusHero extends StatelessWidget {
  final String codigoOs;
  final _OrderTrack track;

  const _StatusHero({required this.codigoOs, required this.track});

  @override
  Widget build(BuildContext context) {
    final alert = track.alert;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          codigoOs,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w500,
            color: AppColors.textSecondary,
          ),
        ),
        const SizedBox(height: 12),
        _LivePill(label: track.pill, alert: alert),
        const SizedBox(height: 10),
        Text(
          track.title,
          style: const TextStyle(
            fontSize: 26,
            height: 1.2,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.4,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          track.subtitle,
          style: const TextStyle(
            fontSize: 15,
            height: 1.35,
            color: AppColors.textSecondary,
          ),
        ),
        if (!alert) ...[
          const SizedBox(height: 16),
          _ProgressBars(active: track.active),
        ],
      ],
    );
  }
}

class _LivePill extends StatelessWidget {
  final String label;
  final bool alert;

  const _LivePill({required this.label, required this.alert});

  @override
  Widget build(BuildContext context) {
    final background = alert ? AppColors.errorLight : AppColors.primaryLight;
    final foreground = alert ? AppColors.error : AppColors.primaryDark;
    final dot = alert ? AppColors.error : AppColors.primary;
    return Container(
      height: 24,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(color: dot, shape: BoxShape.circle),
          ),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: foreground,
            ),
          ),
        ],
      ),
    );
  }
}

class _ProgressBars extends StatelessWidget {
  final int active;

  const _ProgressBars({required this.active});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (var i = 0; i < 4; i++) ...[
          if (i > 0) const SizedBox(width: 4),
          Expanded(
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: i < active
                    ? AppColors.dark
                    : i == active
                    ? AppColors.primary
                    : AppColors.border,
                borderRadius: BorderRadius.circular(2),
              ),
              child: const SizedBox(height: 4),
            ),
          ),
        ],
      ],
    );
  }
}

class _Timeline extends StatelessWidget {
  final _OrderTrack track;

  const _Timeline({required this.track});

  @override
  Widget build(BuildContext context) {
    if (track.alert) return const SizedBox.shrink();
    return Column(
      children: [
        for (var i = 0; i < track.labels.length; i++)
          _TimelineRow(
            label: track.labels[i],
            time: i <= track.active ? track.times[i] : null,
            done: i < track.active,
            current: i == track.active,
            last: i == track.labels.length - 1,
          ),
      ],
    );
  }
}

class _TimelineRow extends StatelessWidget {
  final String label;
  final String? time;
  final bool done;
  final bool current;
  final bool last;

  const _TimelineRow({
    required this.label,
    required this.time,
    required this.done,
    required this.current,
    required this.last,
  });

  @override
  Widget build(BuildContext context) {
    final pending = !done && !current;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 22,
          child: Column(
            children: [
              const SizedBox(height: 3),
              _TrackDot(done: done, current: current),
              if (!last)
                Container(
                  width: 1.5,
                  height: 26,
                  color: done ? AppColors.dark : AppColors.border,
                ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Padding(
            padding: EdgeInsets.only(top: 2, bottom: last ? 0 : 16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Text(
                    label,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: current
                          ? FontWeight.w600
                          : done
                          ? FontWeight.w500
                          : FontWeight.w400,
                      color: pending
                          ? const Color(0xFF8A8A85)
                          : AppColors.textPrimary,
                    ),
                  ),
                ),
                if (time != null)
                  Text(
                    time!,
                    style: const TextStyle(
                      fontSize: 13,
                      color: Color(0xFF8A8A85),
                      fontFeatures: [FontFeature.tabularFigures()],
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _TrackDot extends StatelessWidget {
  final bool done;
  final bool current;

  const _TrackDot({required this.done, required this.current});

  @override
  Widget build(BuildContext context) {
    if (current) {
      return Container(
        width: 22,
        height: 22,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: AppColors.primary.withValues(alpha: 0.18),
        ),
        child: const DecoratedBox(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: AppColors.primary,
          ),
          child: SizedBox(width: 14, height: 14),
        ),
      );
    }

    return Container(
      width: 22,
      height: 22,
      alignment: Alignment.center,
      child: DecoratedBox(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: done ? AppColors.dark : AppColors.surface,
          border: done
              ? null
              : Border.all(color: const Color(0xFFC4C4BF), width: 1.5),
        ),
        child: const SizedBox(width: 14, height: 14),
      ),
    );
  }
}

// ── Card de endereço ──────────────────────────────────────────────────────
class _AddressCard extends StatelessWidget {
  final OrderModel order;
  final bool mostrarRota;

  const _AddressCard({required this.order, this.mostrarRota = false});

  Future<void> _abrirRota(BuildContext context) async {
    final destino = order.enderecoLat != null && order.enderecoLng != null
        ? '${order.enderecoLat},${order.enderecoLng}'
        : [order.enderecoCompleto, order.enderecoEstado ?? ''].join(', ');
    final uri = Uri.https('www.google.com', '/maps/dir/', {
      'api': '1',
      'destination': destino,
    });
    final aberto = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!aberto && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Não foi possível abrir o Google Maps.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.dark,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          const WorkinIcon(
            WorkinIcons.localizacao,
            color: AppColors.primary,
            size: 20,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${order.enderecoRua ?? ''}, ${order.enderecoNumero ?? ''}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                  ),
                ),
                Text(
                  '${order.enderecoBairro ?? ''} · ${order.enderecoCidade ?? ''}, ${order.enderecoEstado ?? ''}',
                  style: const TextStyle(color: Colors.white60, fontSize: 12),
                ),
              ],
            ),
          ),
          if (mostrarRota) ...[
            const SizedBox(width: 8),
            GestureDetector(
              onTap: () => _abrirRota(context),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Text(
                  'Rota',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

// ── Botão de ação (rodapé) ────────────────────────────────────────────────
class _ActionButton extends ConsumerStatefulWidget {
  final String orderId;
  final OrderModel order;
  final bool isProvider;

  const _ActionButton({
    required this.orderId,
    required this.order,
    required this.isProvider,
  });

  @override
  ConsumerState<_ActionButton> createState() => _ActionButtonState();
}

class _ActionButtonState extends ConsumerState<_ActionButton> {
  bool _loading = false;

  Future<void> _act(String endpoint, {Map<String, dynamic>? data}) async {
    if (_loading) return;
    setState(() => _loading = true);
    final messenger = ScaffoldMessenger.of(context);
    final container = ProviderScope.containerOf(context);
    try {
      final orderId = Uri.encodeComponent(widget.orderId);
      await ApiClient.dio.patch('/orders/$orderId/$endpoint', data: data);
      container.invalidate(orderDetailProvider(widget.orderId));
      container.invalidate(ordersProvider);
      invalidateScheduleContainer(container);
      if (endpoint == 'complete') container.invalidate(providerHomeProvider);
      if (!mounted) return;
      if (endpoint == 'approve') {
        final providerId = Uri.encodeQueryComponent(
          widget.order.prestadorId ?? '',
        );
        final providerName = Uri.encodeQueryComponent(
          widget.order.prestadorNome ?? '',
        );
        final title = Uri.encodeQueryComponent(
          widget.order.servicoTitulo ?? '',
        );
        final orderCode = Uri.encodeQueryComponent(widget.order.codigoOs);
        context.pushReplacement(
          '/review/$orderId?prestadorId=$providerId&prestadorNome=$providerName&titulo=$title&codigoOs=$orderCode',
        );
        return;
      }
      messenger.showSnackBar(
        SnackBar(content: Text(_successMessage(endpoint))),
      );
    } on DioException catch (e) {
      messenger.showSnackBar(
        SnackBar(
          content: Text(ApiException.fromDio(e).message),
          backgroundColor: AppColors.error,
        ),
      );
    } catch (_) {
      messenger.showSnackBar(
        const SnackBar(
          content: Text('Não foi possível atualizar a OS.'),
          backgroundColor: AppColors.error,
        ),
      );
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<DateTime?> _chooseScheduleTime() async {
    final ordem = widget.order;
    final data = ordem.dataAtendimento;
    final inicio = ordem.inicioAtendimento;
    if (data != null && inicio != null) {
      if (ordem.horaAtendimento case final hora?) {
        final confirmar = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Confirmar horário solicitado?'),
            content: Text(
              '${AppFormatters.date(data)} às $hora (horário de Brasília).',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Voltar'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text('Confirmar'),
              ),
            ],
          ),
        );
        return confirmar == true ? inicio : null;
      }
      final hora = await showTimePicker(
        context: context,
        initialTime: const TimeOfDay(hour: 9, minute: 0),
        helpText: '${AppFormatters.date(data)} · Horário de Brasília',
      );
      return hora == null
          ? null
          : inicio.add(Duration(hours: hora.hour, minutes: hora.minute));
    }

    final now = DateTime.now();
    final date = await showDatePicker(
      context: context,
      initialDate: now.add(const Duration(days: 1)),
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: now.add(const Duration(days: 365)),
    );
    if (date == null || !mounted) return null;

    final time = await showTimePicker(
      context: context,
      initialTime: const TimeOfDay(hour: 9, minute: 0),
    );
    if (time == null || !mounted) return null;

    return DateTime(date.year, date.month, date.day, time.hour, time.minute);
  }

  Future<void> _schedule() async {
    if (_loading) return;
    final scheduledAt = await _chooseScheduleTime();
    if (scheduledAt == null || !mounted) return;
    if (!scheduledAt.isAfter(DateTime.now())) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Escolha uma data e um horário futuros.'),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    if (_loading) return;
    setState(() => _loading = true);
    final messenger = ScaffoldMessenger.of(context);
    final container = ProviderScope.containerOf(context);
    try {
      await patchOrderSchedule(
        orderId: widget.orderId,
        scheduledAt: scheduledAt,
      );
      container.invalidate(orderDetailProvider(widget.orderId));
      container.invalidate(ordersProvider);
      invalidateScheduleContainer(container);
      if (!mounted) return;
      messenger.showSnackBar(
        const SnackBar(content: Text('Serviço agendado com sucesso.')),
      );
    } on ApiException catch (e) {
      messenger.showSnackBar(
        SnackBar(content: Text(e.message), backgroundColor: AppColors.error),
      );
    } catch (_) {
      messenger.showSnackBar(
        const SnackBar(
          content: Text('Não foi possível agendar o serviço.'),
          backgroundColor: AppColors.error,
        ),
      );
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _openPayment() {
    context.push('/payment/${Uri.encodeComponent(widget.orderId)}');
  }

  String _successMessage(String endpoint) => switch (endpoint) {
    'schedule' => 'Serviço agendado com sucesso.',
    'start' => 'Chegada ao local confirmada.',
    'complete' => 'Serviço marcado como concluído.',
    _ => 'Ordem de serviço atualizada.',
  };

  @override
  Widget build(BuildContext context) {
    final status = ref
        .watch(orderDetailProvider(widget.orderId))
        .when(
          data: (order) => order.status,
          loading: () => widget.order.status,
          error: (_, _) => widget.order.status,
        );
    final (label, endpoint) = _buttonConfig(status);
    if (label == null) return const SizedBox();

    return Container(
      padding: EdgeInsets.fromLTRB(
        20,
        14,
        20,
        MediaQuery.of(context).padding.bottom + 14,
      ),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      child: SizedBox(
        width: double.infinity,
        child: ElevatedButton(
          onPressed: _loading
              ? null
              : () {
                  if (endpoint == 'schedule') {
                    _schedule();
                  } else if (endpoint == 'payment') {
                    _openPayment();
                  } else {
                    _act(endpoint!);
                  }
                },
          style: ElevatedButton.styleFrom(
            padding: const EdgeInsets.symmetric(vertical: 16),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          ),
          child: _loading
              ? const SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : Text(
                  label,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
        ),
      ),
    );
  }

  (String?, String?) _buttonConfig(String status) {
    if (widget.isProvider) {
      return switch (status) {
        'AGUARDANDO_AGENDAMENTO' ||
        'PAGAMENTO_CONFIRMADO' => ('Agendar serviço', 'schedule'),
        'AGUARDANDO_PAGAMENTO' => ('Alterar data', 'schedule'),
        'AGENDADO' => ('Marcar chegada ao local ✓', 'start'),
        'EM_ANDAMENTO' => ('Marcar como concluído ✓', 'complete'),
        _ => (null, null),
      };
    } else {
      return switch (status) {
        'AGUARDANDO_PAGAMENTO' => ('Pagar e confirmar agendamento', 'payment'),
        'CONCLUIDO' => ('Aprovar conclusão ✓', 'approve'),
        _ => (null, null),
      };
    }
  }
}
