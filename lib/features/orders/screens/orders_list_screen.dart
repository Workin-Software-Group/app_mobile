import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/network/api_client.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/app_avatar.dart';
import '../../../core/widgets/solicitante_info.dart';
import '../../../core/widgets/status_chip.dart';
import '../../../core/widgets/skeleton.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/error_state.dart';
import '../../requests/models/request_model.dart';
import '../models/order_model.dart';
import '../providers/ordens_pagas.dart';
import '../services/order_response_parser.dart';

final ordersProvider =
    FutureProvider.family<List<OrderModel>, ({bool isProvider, String status})>(
      (ref, filter) async {
        final pagas = ref.watch(ordensPagasLocalmenteProvider);
        final params = <String, dynamic>{
          'role': filter.isProvider ? 'provider' : 'client',
          if (filter.status.isNotEmpty) 'status': filter.status,
        };
        final res = await ApiClient.dio.get('/orders', queryParameters: params);
        return parseOrderList(res.data, 'orders')
            .map((json) {
              return statusAposPagamentoLocal(
                OrderModel.fromJson(json),
                pagas,
                isProvider: filter.isProvider,
              );
            })
            .toList(growable: false);
      },
    );

final clientOpenRequestsProvider = FutureProvider<List<RequestModel>>((
  ref,
) async {
  final res = await ApiClient.dio.get(
    '/requests',
    queryParameters: {'status': 'ABERTA', 'limit': 20},
  );
  return parseOrderList(
    res.data,
    'requests',
  ).map(RequestModel.fromJson).toList(growable: false);
});

class OrdersListScreen extends ConsumerStatefulWidget {
  final bool isProvider;

  const OrdersListScreen({super.key, this.isProvider = false});

  @override
  ConsumerState<OrdersListScreen> createState() => _OrdersListScreenState();
}

class _OrdersListScreenState extends ConsumerState<OrdersListScreen> {
  static const _tabs = [
    (
      'Ativos',
      'AGUARDANDO_PAGAMENTO,PAGAMENTO_CONFIRMADO,AGENDADO,EM_ANDAMENTO,CONCLUIDO,EM_DISPUTA',
    ),
    ('Concluídos', 'FINALIZADO'),
    ('Cancelados', 'CANCELADO'),
  ];
  int _selectedTab = 0;
  String _activeStatusFilter = '';

  @override
  Widget build(BuildContext context) {
    final selected = _tabs[_selectedTab];
    final filter = (isProvider: widget.isProvider, status: selected.$2);
    final asyncOrders = ref.watch(ordersProvider(filter));

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        title: const Text(
          'Ordens de serviço',
          style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
        ),
        automaticallyImplyLeading: false,
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(height: 1),
        ),
      ),
      body: Column(
        children: [
          Container(
            color: AppColors.surface,
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
            child: Row(
              children: List.generate(_tabs.length, (index) {
                return Expanded(
                  child: Padding(
                    padding: EdgeInsets.only(
                      right: index == _tabs.length - 1 ? 0 : 8,
                    ),
                    child: _OrderSectionTab(
                      label: _tabs[index].$1,
                      selected: _selectedTab == index,
                      onTap: () => setState(() {
                        _selectedTab = index;
                        _activeStatusFilter = '';
                      }),
                    ),
                  ),
                );
              }),
            ),
          ),
          if (_selectedTab == 0)
            Container(
              color: AppColors.surface,
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                child: Row(
                  children: [
                    _OrderStatusFilter(
                      label: 'Todos',
                      selected: _activeStatusFilter.isEmpty,
                      onTap: () => setState(() => _activeStatusFilter = ''),
                    ),
                    const SizedBox(width: 8),
                    _OrderStatusFilter(
                      label: 'Pagamento',
                      color: AppColors.statusPendente,
                      selected: _activeStatusFilter == 'AGUARDANDO_PAGAMENTO',
                      onTap: () => setState(
                        () => _activeStatusFilter = 'AGUARDANDO_PAGAMENTO',
                      ),
                    ),
                    const SizedBox(width: 8),
                    _OrderStatusFilter(
                      label: 'Pago',
                      color: AppColors.success,
                      selected: _activeStatusFilter == 'PAGAMENTO_CONFIRMADO',
                      onTap: () => setState(
                        () => _activeStatusFilter = 'PAGAMENTO_CONFIRMADO',
                      ),
                    ),
                    const SizedBox(width: 8),
                    _OrderStatusFilter(
                      label: 'Agendados',
                      color: AppColors.info,
                      selected: _activeStatusFilter == 'AGENDADO',
                      onTap: () =>
                          setState(() => _activeStatusFilter = 'AGENDADO'),
                    ),
                    const SizedBox(width: 8),
                    _OrderStatusFilter(
                      label: 'Em andamento',
                      color: AppColors.warning,
                      selected: _activeStatusFilter == 'EM_ANDAMENTO',
                      onTap: () =>
                          setState(() => _activeStatusFilter = 'EM_ANDAMENTO'),
                    ),
                    const SizedBox(width: 8),
                    _OrderStatusFilter(
                      label: 'Concluídos',
                      color: AppColors.success,
                      selected: _activeStatusFilter == 'CONCLUIDO',
                      onTap: () =>
                          setState(() => _activeStatusFilter = 'CONCLUIDO'),
                    ),
                    const SizedBox(width: 8),
                    _OrderStatusFilter(
                      label: 'Em disputa',
                      color: AppColors.error,
                      selected: _activeStatusFilter == 'EM_DISPUTA',
                      onTap: () =>
                          setState(() => _activeStatusFilter = 'EM_DISPUTA'),
                    ),
                  ],
                ),
              ),
            ),
          const Divider(height: 1),
          Expanded(
            child: asyncOrders.when(
              loading: () => ListView.separated(
                padding: const EdgeInsets.all(16),
                itemCount: 4,
                separatorBuilder: (_, _) => const SizedBox(height: 10),
                itemBuilder: (_, _) => const OrderCardSkeleton(),
              ),
              error: (e, _) => Center(
                child: ErrorState(
                  subtitle:
                      'Não conseguimos carregar suas ordens de serviço. Verifique sua conexão.',
                  errorCode: _errorCode(e),
                  onRetry: () => ref.invalidate(ordersProvider(filter)),
                  onSupport: () {},
                ),
              ),
              data: (orders) => _buildOrdersContent(
                context,
                orders: orders,
                filter: filter,
                sectionLabel: selected.$1,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOrdersContent(
    BuildContext context, {
    required List<OrderModel> orders,
    required ({bool isProvider, String status}) filter,
    required String sectionLabel,
  }) {
    final isActiveSection = _selectedTab == 0;
    if (orders.isEmpty) {
      if (widget.isProvider) {
        return EmptyState(
          type: EmptyStateType.orders,
          title: 'Nada por aqui ainda',
          subtitle: isActiveSection
              ? 'Suas OS aparecem aqui quando uma proposta sua for aceita pelo cliente.'
              : 'Nenhuma OS ${sectionLabel.toLowerCase()} no momento.',
          buttonLabel: isActiveSection ? 'Ver solicitações disponíveis' : null,
          onButton: isActiveSection
              ? () => context.go('/provider/requests')
              : null,
        );
      }
      if (isActiveSection) {
        return _OpenRequestsFallback(
          requestsAsync: ref.watch(clientOpenRequestsProvider),
          onRefresh: () async {
            ref.invalidate(ordersProvider(filter));
            ref.invalidate(clientOpenRequestsProvider);
            await ref.read(clientOpenRequestsProvider.future);
          },
        );
      }
      return EmptyState(
        type: EmptyStateType.orders,
        title: 'Nada por aqui ainda',
        subtitle: 'Nenhuma OS ${sectionLabel.toLowerCase()} no momento.',
      );
    }

    final visibleOrders = _activeStatusFilter.isEmpty
        ? orders
        : orders
              .where((order) => order.status == _activeStatusFilter)
              .toList(growable: false);
    if (visibleOrders.isEmpty) {
      return EmptyState(
        type: EmptyStateType.orders,
        title: 'Nenhuma OS nesse status',
        subtitle:
            'Escolha outro filtro para visualizar suas ordens de serviço.',
        buttonLabel: 'Ver todas',
        onButton: () => setState(() => _activeStatusFilter = ''),
      );
    }

    final countLabel = visibleOrders.length == 1
        ? '1 ordem de serviço'
        : '${visibleOrders.length} ordens de serviço';
    return RefreshIndicator(
      color: AppColors.primary,
      onRefresh: () => ref.refresh(ordersProvider(filter).future),
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
        itemCount: visibleOrders.length + 1,
        separatorBuilder: (_, index) => SizedBox(height: index == 0 ? 10 : 12),
        itemBuilder: (_, index) {
          if (index == 0) {
            return Text(
              '$countLabel · ${sectionLabel.toLowerCase()}',
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: AppColors.textSecondary,
              ),
            );
          }
          return _OrderCard(
            order: visibleOrders[index - 1],
            isProvider: widget.isProvider,
          );
        },
      ),
    );
  }

  String _errorCode(Object e) {
    final s = e.toString().toUpperCase();
    if (s.contains('TIMEOUT')) return 'NETWORK_TIMEOUT_408';
    if (s.contains('401')) return 'UNAUTHORIZED_401';
    if (s.contains('403')) return 'FORBIDDEN_403';
    if (s.contains('404')) return 'NOT_FOUND_404';
    if (s.contains('CONNECTION')) return 'CONNECTION_REFUSED_503';
    return 'ORDERS_LOAD_ERROR';
  }
}

class _OrderSectionTab extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _OrderSectionTab({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
        decoration: BoxDecoration(
          color: selected ? AppColors.dark : AppColors.background,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text(
          label,
          textAlign: TextAlign.center,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: selected ? Colors.white : AppColors.textSecondary,
          ),
        ),
      ),
    );
  }
}

class _OrderStatusFilter extends StatelessWidget {
  final String label;
  final Color? color;
  final bool selected;
  final VoidCallback onTap;

  const _OrderStatusFilter({
    required this.label,
    required this.selected,
    required this.onTap,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    final activeColor = color ?? AppColors.primary;
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: BoxDecoration(
          color: selected ? activeColor : AppColors.background,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: selected ? activeColor : AppColors.border),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: selected ? Colors.white : AppColors.textSecondary,
          ),
        ),
      ),
    );
  }
}

class _OpenRequestsFallback extends StatelessWidget {
  final AsyncValue<List<RequestModel>> requestsAsync;
  final Future<void> Function() onRefresh;

  const _OpenRequestsFallback({
    required this.requestsAsync,
    required this.onRefresh,
  });

  @override
  Widget build(BuildContext context) {
    return requestsAsync.when(
      loading: () => ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: 3,
        separatorBuilder: (context, index) => const SizedBox(height: 10),
        itemBuilder: (context, index) => const OrderCardSkeleton(),
      ),
      error: (error, stackTrace) => EmptyState(
        type: EmptyStateType.orders,
        title: 'Nada por aqui ainda.',
        subtitle:
            'Suas ordens aparecem aqui depois que uma proposta for aceita.',
        buttonLabel: 'Buscar prestadores',
        onButton: () => context.push('/search'),
      ),
      data: (requests) {
        if (requests.isEmpty) {
          return EmptyState(
            type: EmptyStateType.orders,
            title: 'Nada por aqui ainda',
            subtitle:
                'Você ainda não solicitou nenhum serviço. Que tal começar contratando seu primeiro profissional?',
            buttonLabel: 'Buscar prestadores',
            onButton: () => context.push('/search'),
          );
        }

        return RefreshIndicator(
          color: AppColors.primary,
          onRefresh: onRefresh,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(18, 28, 18, 28),
            children: [_PendingOrderCard(requests: requests)],
          ),
        );
      },
    );
  }
}

class _PendingOrderCard extends StatelessWidget {
  final List<RequestModel> requests;

  const _PendingOrderCard({required this.requests});

  @override
  Widget build(BuildContext context) {
    final latest = requests.first;
    final countLabel = requests.length == 1
        ? '1 solicitação aberta'
        : '${requests.length} solicitações abertas';

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(
                  Icons.hourglass_top_rounded,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Aguardando virar OS',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      countLabel,
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppColors.textSecondary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          const Text(
            'Suas ordens de serviço aparecem aqui depois que você aceitar uma proposta de um prestador.',
            style: TextStyle(
              fontSize: 14,
              height: 1.45,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.background,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.edit_note_rounded,
                  size: 20,
                  color: AppColors.textSecondary,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        latest.titulo,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 2),
                      const Text(
                        'Solicitação mais recente aguardando propostas',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: () => context.push('/client/requests'),
              icon: const Icon(Icons.list_alt_rounded, size: 18),
              label: const Text('Ver solicitações'),
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 13),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _OrderCard extends StatelessWidget {
  final OrderModel order;
  final bool isProvider;

  const _OrderCard({required this.order, required this.isProvider});

  @override
  Widget build(BuildContext context) {
    final route = isProvider
        ? '/provider/orders/${Uri.encodeComponent(order.id)}'
        : '/client/orders/${Uri.encodeComponent(order.id)}';
    final accentColor = _statusColor(order.status);
    final personName = isProvider
        ? (order.clienteNome ?? 'Cliente')
        : (order.prestadorNome ?? 'Prestador');
    final personPhoto = isProvider ? order.clienteFoto : order.prestadorFoto;
    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: () => context.push(route),
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            border: Border.all(
              color: order.status == 'EM_DISPUTA'
                  ? AppColors.error.withValues(alpha: 0.35)
                  : AppColors.border,
            ),
            borderRadius: BorderRadius.circular(18),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.035),
                blurRadius: 10,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: accentColor.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      _statusIcon(order.status),
                      color: accentColor,
                      size: 21,
                    ),
                  ),
                  const SizedBox(width: 11),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          order.codigoOs.isEmpty
                              ? 'ORDEM DE SERVIÇO'
                              : order.codigoOs,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 11,
                            letterSpacing: 0.3,
                            color: AppColors.textTertiary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          order.servicoTitulo ?? 'Serviço',
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            height: 1.2,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  const Icon(
                    Icons.chevron_right_rounded,
                    color: AppColors.textTertiary,
                    size: 20,
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  StatusChip(status: order.status),
                  const Spacer(),
                  Text(
                    AppFormatters.currency(order.valorFinal),
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ],
              ),
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 12),
                child: Divider(height: 1),
              ),
              Row(
                children: [
                  if (isProvider)
                    Expanded(
                      child: SolicitanteInfo(
                        name: personName,
                        photoUrl: personPhoto,
                      ),
                    )
                  else ...[
                    AppAvatar(
                      name: personName,
                      imageUrl: personPhoto,
                      radius: 16,
                    ),
                    const SizedBox(width: 9),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Prestador',
                            style: TextStyle(
                              fontSize: 10,
                              color: AppColors.textTertiary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          Text(
                            personName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.textSecondary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  if (order.dataAgendada != null)
                    _OrderMeta(
                      icon: Icons.schedule_rounded,
                      label: AppFormatters.dateTime(order.dataAgendada!),
                    ),
                ],
              ),
              if (order.enderecoCompleto.isNotEmpty) ...[
                const SizedBox(height: 10),
                Row(
                  children: [
                    const Icon(
                      Icons.location_on_outlined,
                      size: 14,
                      color: AppColors.textTertiary,
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        order.enderecoCompleto,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 11,
                          color: AppColors.textTertiary,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Color _statusColor(String status) => switch (status) {
    'AGUARDANDO_PAGAMENTO' => AppColors.statusPendente,
    'PAGAMENTO_CONFIRMADO' => AppColors.success,
    'AGENDADO' => AppColors.info,
    'EM_ANDAMENTO' => AppColors.warning,
    'CONCLUIDO' || 'FINALIZADO' => AppColors.success,
    'CANCELADO' || 'EM_DISPUTA' => AppColors.error,
    _ => AppColors.primary,
  };

  IconData _statusIcon(String status) => switch (status) {
    'AGUARDANDO_PAGAMENTO' => Icons.payments_outlined,
    'PAGAMENTO_CONFIRMADO' => Icons.verified_outlined,
    'AGENDADO' => Icons.event_available_outlined,
    'EM_ANDAMENTO' => Icons.handyman_outlined,
    'CONCLUIDO' || 'FINALIZADO' => Icons.task_alt_rounded,
    'CANCELADO' => Icons.cancel_outlined,
    'EM_DISPUTA' => Icons.gavel_outlined,
    _ => Icons.receipt_long_outlined,
  };
}

class _OrderMeta extends StatelessWidget {
  final IconData icon;
  final String label;

  const _OrderMeta({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: AppColors.textTertiary),
        const SizedBox(width: 4),
        Text(
          label,
          style: const TextStyle(
            fontSize: 11,
            color: AppColors.textSecondary,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}
