import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/network/api_client.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/status_chip.dart';
import '../../../core/widgets/skeleton.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/error_state.dart';
import '../../requests/models/request_model.dart';
import '../models/order_model.dart';

final ordersProvider =
    FutureProvider.family<List<OrderModel>, ({bool isProvider, String status})>(
      (ref, filter) async {
        final params = <String, dynamic>{
          'role': filter.isProvider ? 'provider' : 'client',
          if (filter.status.isNotEmpty) 'status': filter.status,
        };
        final res = await ApiClient.dio.get('/orders', queryParameters: params);
        final data = res.data['data'] ?? res.data;
        final list = data is Map ? data['orders'] ?? data['data'] ?? [] : data;
        return (list as List<dynamic>)
            .map((e) => OrderModel.fromJson(e as Map<String, dynamic>))
            .toList();
      },
    );

final clientOpenRequestsProvider = FutureProvider<List<RequestModel>>((
  ref,
) async {
  final res = await ApiClient.dio.get(
    '/requests',
    queryParameters: {'status': 'ABERTA', 'limit': 20},
  );
  final data = res.data['data'] ?? res.data;
  final list = data is Map ? data['requests'] ?? data['data'] ?? [] : data;
  return (list as List<dynamic>)
      .map((e) => RequestModel.fromJson(e as Map<String, dynamic>))
      .toList();
});

class OrdersListScreen extends ConsumerStatefulWidget {
  final bool isProvider;

  const OrdersListScreen({super.key, this.isProvider = false});

  @override
  ConsumerState<OrdersListScreen> createState() => _OrdersListScreenState();
}

class _OrdersListScreenState extends ConsumerState<OrdersListScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tab;
  final tabs = [
    (
      'Ativos',
      'AGUARDANDO_PAGAMENTO,AGENDADO,EM_ANDAMENTO,CONCLUIDO,EM_DISPUTA',
    ),
    ('Concluídos', 'FINALIZADO'),
    ('Cancelados', 'CANCELADO'),
  ];

  @override
  void initState() {
    super.initState();
    _tab = TabController(length: tabs.length, vsync: this);
  }

  @override
  void dispose() {
    _tab.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.isProvider ? 'Minhas OS' : 'Ordens de Serviço'),
        automaticallyImplyLeading: false,
        bottom: TabBar(
          controller: _tab,
          labelColor: AppColors.textPrimary,
          unselectedLabelColor: AppColors.textTertiary,
          indicatorColor: AppColors.primary,
          indicatorWeight: 3,
          tabs: tabs.map((t) => Tab(text: t.$1)).toList(),
        ),
      ),
      body: TabBarView(
        controller: _tab,
        children: tabs.map((t) {
          final filter = (isProvider: widget.isProvider, status: t.$2);
          final asyncOrders = ref.watch(ordersProvider(filter));
          return asyncOrders.when(
            loading: () => ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: 4,
              separatorBuilder: (context, index) => const SizedBox(height: 10),
              itemBuilder: (context, index) => const OrderCardSkeleton(),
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
            data: (orders) {
              if (orders.isEmpty) {
                final isAtivos = t.$1 == 'Ativos';

                if (widget.isProvider) {
                  return EmptyState(
                    type: EmptyStateType.orders,
                    title: 'Nada por aqui ainda.',
                    subtitle: isAtivos
                        ? 'Suas OS aparecem aqui quando uma proposta sua for aceita pelo cliente.'
                        : 'Nenhuma OS ${t.$1.toLowerCase()} no momento.',
                    buttonLabel: isAtivos ? 'Ver solicitações disponíveis' : null,
                    onButton: isAtivos
                        ? () => context.go('/provider/requests')
                        : null,
                  );
                }

                if (isAtivos) {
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
                  title: 'Nada por aqui ainda.',
                  subtitle: 'Nenhuma OS ${t.$1.toLowerCase()} no momento.',
                );
              }
              return RefreshIndicator(
                color: AppColors.primary,
                onRefresh: () => ref.refresh(ordersProvider(filter).future),
                child: ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: orders.length,
                  separatorBuilder: (context, index) =>
                      const SizedBox(height: 10),
                  itemBuilder: (_, i) => _OrderCard(
                    order: orders[i],
                    isProvider: widget.isProvider,
                  ),
                ),
              );
            },
          );
        }).toList(),
      ),
      floatingActionButton: widget.isProvider
          ? null
          : FloatingActionButton(
              heroTag: 'new-service-request',
              onPressed: () => context.push('/client/requests/new'),
              backgroundColor: AppColors.primary,
              foregroundColor: AppColors.dark,
              tooltip: 'Nova solicitacao',
              child: const Icon(Icons.add_rounded),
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
        linkLabel: 'publicar uma solicitacao aberta',
        onLink: () => context.push('/client/requests/new'),
      ),
      data: (requests) {
        if (requests.isEmpty) {
          return EmptyState(
            type: EmptyStateType.orders,
            title: 'Nada por aqui ainda.',
            subtitle:
                'Voce ainda nao solicitou nenhum servico. Que tal comecar contratando seu primeiro profissional?',
            buttonLabel: 'Buscar prestadores',
            onButton: () => context.push('/search'),
            linkLabel: 'publicar uma solicitacao aberta',
            onLink: () => context.push('/client/requests/new'),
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
        ? '1 solicitacao aberta'
        : '${requests.length} solicitacoes abertas';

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
            'Suas ordens de servico aparecem aqui depois que voce aceitar uma proposta de um prestador.',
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
                        'Solicitacao mais recente aguardando propostas',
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
              label: const Text('Ver solicitacoes'),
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
        ? '/provider/orders/${order.id}'
        : '/client/orders/${order.id}';
    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: () => context.push(route),
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            border: Border.all(color: AppColors.border),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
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
              const SizedBox(height: 8),
              Text(
                order.servicoTitulo ?? 'Serviço',
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 4),
              Row(
                children: [
                  const Icon(
                    Icons.person_outline_rounded,
                    size: 14,
                    color: AppColors.textTertiary,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    isProvider
                        ? (order.clienteNome ?? 'Cliente')
                        : (order.prestadorNome ?? 'Prestador'),
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    AppFormatters.currency(order.valorFinal),
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              if (order.dataAgendada != null) ...[
                const SizedBox(height: 6),
                Row(
                  children: [
                    const Icon(
                      Icons.schedule_rounded,
                      size: 14,
                      color: AppColors.textTertiary,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      AppFormatters.dateTime(order.dataAgendada!),
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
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
}
