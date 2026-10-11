import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/network/api_client.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/navegacao.dart';
import '../../../core/widgets/app_avatar.dart';
import '../../../core/widgets/solicitante_info.dart';
import '../../../core/widgets/status_chip.dart';
import '../models/order_model.dart';
import '../providers/order_detail_provider.dart';
import '../providers/ordens_pagas.dart';
import '../services/order_schedule_service.dart';
import '../../schedule/providers/schedule_provider.dart';
import 'orders_list_screen.dart';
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
          TextField(
            controller: motivoCtrl,
            maxLines: 2,
            decoration: InputDecoration(
              hintText: 'Ex: cliente desistiu, imprevisto...',
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
              ),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 10,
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

  if (confirmed != true || !context.mounted) return;
  final motivo = motivoCtrl.text.trim().isEmpty
      ? 'Cancelado pelo usuário'
      : motivoCtrl.text.trim();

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
    final pagasLocalmente = ref.watch(ordensPagasLocalmenteProvider);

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
              order = statusAposPagamentoLocal(
                order,
                pagasLocalmente,
                routeId: orderId,
                isProvider: isProvider,
              );
              final canCancel = [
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
          order: statusAposPagamentoLocal(
            order,
            pagasLocalmente,
            routeId: orderId,
            isProvider: isProvider,
          ),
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
    return Column(
      children: [
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ── Código + status ────────────────────────
                Row(
                  children: [
                    Text(
                      order.codigoOs,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const Spacer(),
                    StatusChip(status: order.status),
                  ],
                ),
                const SizedBox(height: 10),

                // ── Título do serviço ─────────────────────
                Text(
                  order.servicoTitulo ?? 'Serviço',
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.3,
                    height: 1.2,
                  ),
                ),
                const SizedBox(height: 16),

                // ── Card do prestador/cliente ─────────────
                _PersonCard(
                  name: isProvider
                      ? (order.clienteNome ?? 'Cliente')
                      : (order.prestadorNome ?? 'Prestador'),
                  photo: isProvider ? order.clienteFoto : order.prestadorFoto,
                  subtitle: isProvider ? null : '4.9 · Eletricista',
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
                const SizedBox(height: 16),

                // ── Métricas ──────────────────────────────
                _MetricsRow(order: order),
                const SizedBox(height: 20),

                // ── Acompanhamento / timeline ─────────────
                const Text(
                  'Acompanhamento',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 14),
                _Timeline(status: order.status, order: order),
                const SizedBox(height: 20),

                // ── Endereço ──────────────────────────────
                if (order.enderecoRua != null) _AddressCard(order: order),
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
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          if (showSolicitanteStyle)
            Expanded(
              child: SolicitanteInfo(
                name: name,
                photoUrl: photo,
                radius: SolicitanteAvatarSize.md,
                nameStyle: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
            )
          else ...[
            AppAvatar(name: name, imageUrl: photo, radius: 22),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 15,
                    ),
                  ),
                  if (subtitle != null)
                    Text(
                      subtitle!,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                ],
              ),
            ),
          ],
          // Botão chat
          if (chatIdentifier != null)
            GestureDetector(
              onTap: () => context.push(
                '/chat/${Uri.encodeComponent(chatIdentifier)}',
                extra: {
                  'otherName': otherName,
                  'otherPhoto': otherPhoto,
                  'codigoOs': codigoOs ?? '',
                  'souPrestador': showSolicitanteStyle,
                },
              ),
              child: Container(
                width: 38,
                height: 38,
                margin: const EdgeInsets.only(right: 8),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppColors.border),
                ),
                child: const WorkinIcon(
                  WorkinIcons.chat,
                  size: 18,
                  color: AppColors.textSecondary,
                ),
              ),
            ),
          // Botão ligar
          Container(
            width: 38,
            height: 38,
            decoration: const BoxDecoration(
              color: AppColors.primary,
              shape: BoxShape.circle,
            ),
            child: const WorkinIcon(
              WorkinIcons.telefone,
              size: 18,
              color: AppColors.dark,
            ),
          ),
        ],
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

// ── Timeline de acompanhamento ────────────────────────────────────────────
class _Timeline extends StatelessWidget {
  final String status;
  final OrderModel order;

  const _Timeline({required this.status, required this.order});

  List<(String, String)> get _steps => [
    status == 'AGUARDANDO_PAGAMENTO'
        ? ('Aguardando pagamento', 'pendente')
        : ('Pagamento confirmado', 'confirmado'),
    (
      'Serviço agendado',
      order.dataAgendada == null
          ? 'aguardando'
          : AppFormatters.dateTime(order.dataAgendada!),
    ),
    (
      'Prestador chegou ao local',
      order.dataInicio == null
          ? 'aguardando'
          : AppFormatters.dateTime(order.dataInicio!),
    ),
    (
      'Serviço finalizado pelo prestador',
      order.dataFim == null
          ? 'aguardando'
          : AppFormatters.dateTime(order.dataFim!),
    ),
    (
      'Conclusão aprovada pelo cliente',
      order.clienteAprovou ? 'aprovada' : 'aguardando',
    ),
  ];

  int get _activeIndex => switch (status) {
    'AGUARDANDO_PAGAMENTO' => 0,
    'PAGAMENTO_CONFIRMADO' => 1,
    'AGENDADO' => 2,
    'EM_ANDAMENTO' => 3,
    'CONCLUIDO' => 4,
    'FINALIZADO' => 5,
    _ => 0,
  };

  @override
  Widget build(BuildContext context) {
    final active = _activeIndex;
    return Column(
      children: List.generate(_steps.length, (i) {
        final done = i < active;
        final current = i == active;
        final pending = i > active;
        final isLast = i == _steps.length - 1;

        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Linha vertical + círculo
            SizedBox(
              width: 24,
              child: Column(
                children: [
                  // Circulo indicador
                  Container(
                    width: 22,
                    height: 22,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: done
                          ? AppColors.success
                          : current
                          ? AppColors.primary
                          : AppColors.border,
                    ),
                    child: done
                        ? const WorkinIcon(
                            WorkinIcons.confirmar,
                            size: 13,
                            color: Colors.white,
                          )
                        : current
                        ? Container(
                            margin: const EdgeInsets.all(5),
                            decoration: const BoxDecoration(
                              color: AppColors.dark,
                              shape: BoxShape.circle,
                            ),
                          )
                        : null,
                  ),
                  // Linha
                  if (!isLast)
                    Container(
                      width: 2,
                      height: 36,
                      color: done
                          ? AppColors.success.withValues(alpha: 0.3)
                          : AppColors.border,
                    ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            // Texto
            Expanded(
              child: Padding(
                padding: EdgeInsets.only(top: 2, bottom: isLast ? 0 : 28),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        _steps[i].$1,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: current
                              ? FontWeight.w700
                              : FontWeight.w400,
                          color: pending
                              ? AppColors.textTertiary
                              : AppColors.textPrimary,
                        ),
                      ),
                    ),
                    Text(
                      _steps[i].$2,
                      style: TextStyle(
                        fontSize: 11,
                        color: current
                            ? AppColors.primary
                            : AppColors.textTertiary,
                        fontWeight: current ? FontWeight.w600 : FontWeight.w400,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        );
      }),
    );
  }
}

// ── Card de endereço ──────────────────────────────────────────────────────
class _AddressCard extends StatelessWidget {
  final OrderModel order;

  const _AddressCard({required this.order});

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
          const SizedBox(width: 8),
          GestureDetector(
            onTap: () {},
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: AppColors.primary,
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Text(
                'Rota',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: AppColors.dark,
                ),
              ),
            ),
          ),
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

  Future<void> _schedule() async {
    final now = DateTime.now();
    final date = await showDatePicker(
      context: context,
      initialDate: now.add(const Duration(days: 1)),
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: now.add(const Duration(days: 365)),
    );
    if (date == null || !mounted) return;

    final time = await showTimePicker(
      context: context,
      initialTime: const TimeOfDay(hour: 9, minute: 0),
    );
    if (time == null || !mounted) return;

    final scheduledAt = DateTime(
      date.year,
      date.month,
      date.day,
      time.hour,
      time.minute,
    );
    if (!scheduledAt.isAfter(now)) {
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
    final orderId = Uri.encodeComponent(widget.orderId);
    final query = Uri(
      queryParameters: {
        'valor': widget.order.valorFinal.toString(),
        'titulo': widget.order.servicoTitulo ?? 'Serviço',
      },
    ).query;
    context.push('/payment/$orderId?$query');
  }

  String _successMessage(String endpoint) => switch (endpoint) {
    'schedule' => 'Serviço agendado com sucesso.',
    'start' => 'Chegada ao local confirmada.',
    'complete' => 'Serviço marcado como concluído.',
    _ => 'Ordem de serviço atualizada.',
  };

  @override
  Widget build(BuildContext context) {
    final pagas = ref.watch(ordensPagasLocalmenteProvider);
    final status = ref
        .watch(orderDetailProvider(widget.orderId))
        .when(
          data: (order) => statusAposPagamentoLocal(
            order,
            pagas,
            routeId: widget.orderId,
            isProvider: widget.isProvider,
          ).status,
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
                    color: AppColors.dark,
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
        'PAGAMENTO_CONFIRMADO' => ('Agendar serviço', 'schedule'),
        'AGENDADO' => ('Marcar chegada ao local ✓', 'start'),
        'EM_ANDAMENTO' => ('Marcar como concluído ✓', 'complete'),
        _ => (null, null),
      };
    } else {
      return switch (status) {
        'AGUARDANDO_PAGAMENTO' => ('Realizar pagamento', 'payment'),
        'CONCLUIDO' => ('Aprovar conclusão ✓', 'approve'),
        _ => (null, null),
      };
    }
  }
}
