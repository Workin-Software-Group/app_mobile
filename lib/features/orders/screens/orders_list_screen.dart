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
import '../models/order_model.dart';

final ordersProvider = FutureProvider.family<List<OrderModel>, String>((ref, status) async {
  final params = status.isNotEmpty ? {'status': status} : <String, dynamic>{};
  final res = await ApiClient.dio.get('/orders', queryParameters: params);
  final data = res.data['data'] ?? res.data;
  final list = data['orders'] ?? data;
  return (list as List<dynamic>).map((e) => OrderModel.fromJson(e as Map<String, dynamic>)).toList();
});

class OrdersListScreen extends ConsumerStatefulWidget {
  final bool isProvider;

  const OrdersListScreen({super.key, this.isProvider = false});

  @override
  ConsumerState<OrdersListScreen> createState() => _OrdersListScreenState();
}

class _OrdersListScreenState extends ConsumerState<OrdersListScreen> with SingleTickerProviderStateMixin {
  late TabController _tab;
  final tabs = [
    ('Ativos', 'AGENDADO,EM_ANDAMENTO'),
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
        leading: BackButton(onPressed: () => context.pop()),
        // Botão nova solicitação no AppBar (cliente)
        actions: !widget.isProvider
            ? [
                Padding(
                  padding: const EdgeInsets.only(right: 12),
                  child: GestureDetector(
                    onTap: () => context.push('/client/requests/new'),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                      decoration: BoxDecoration(
                        color: AppColors.primary,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.add_rounded, size: 16, color: AppColors.dark),
                          SizedBox(width: 4),
                          Text('Nova', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.dark)),
                        ],
                      ),
                    ),
                  ),
                ),
              ]
            : null,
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
          final asyncOrders = ref.watch(ordersProvider(t.$2));
          return asyncOrders.when(
            loading: () => ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: 4,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (_, __) => const OrderCardSkeleton(),
            ),
            error: (e, _) => Center(
              child: ErrorState(
                subtitle: 'Não conseguimos carregar suas ordens de serviço. Verifique sua conexão.',
                errorCode: 'NETWORK_TIMEOUT_408',
                onRetry: () => ref.invalidate(ordersProvider(t.$2)),
                onSupport: () {},
              ),
            ),
            data: (orders) {
              if (orders.isEmpty) {
                final isAtivos = t.$1 == 'Ativos';
                return EmptyState(
                  type: EmptyStateType.orders,
                  title: 'Nada por aqui ainda.',
                  subtitle: isAtivos
                      ? 'Você ainda não solicitou nenhum serviço. Que tal começar contratando seu primeiro profissional?'
                      : 'Nenhuma OS ${t.$1.toLowerCase()} no momento.',
                  buttonLabel: isAtivos ? 'Buscar prestadores' : null,
                  onButton: isAtivos ? () => context.push('/search') : null,
                  linkLabel: isAtivos ? 'publicar uma solicitação aberta' : null,
                  onLink: isAtivos ? () => context.push('/client/requests/new') : null,
                );
              }
              return RefreshIndicator(
                color: AppColors.primary,
                onRefresh: () => ref.refresh(ordersProvider(t.$2).future),
                child: ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: orders.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (_, i) => _OrderCard(order: orders[i], isProvider: widget.isProvider),
                ),
              );
            },
          );
        }).toList(),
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
    final route = isProvider ? '/provider/orders/${order.id}' : '/client/orders/${order.id}';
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
                  Text(order.codigoOs, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary, fontWeight: FontWeight.w500)),
                  const Spacer(),
                  StatusChip(status: order.status),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                order.servicoTitulo ?? 'Serviço',
                style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 4),
              Row(
                children: [
                  const Icon(Icons.person_outline_rounded, size: 14, color: AppColors.textTertiary),
                  const SizedBox(width: 4),
                  Text(
                    isProvider ? (order.clienteNome ?? 'Cliente') : (order.prestadorNome ?? 'Prestador'),
                    style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
                  ),
                  const Spacer(),
                  Text(
                    AppFormatters.currency(order.valorFinal),
                    style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                  ),
                ],
              ),
              if (order.dataAgendada != null) ...[
                const SizedBox(height: 6),
                Row(
                  children: [
                    const Icon(Icons.schedule_rounded, size: 14, color: AppColors.textTertiary),
                    const SizedBox(width: 4),
                    Text(
                      AppFormatters.dateTime(order.dataAgendada!),
                      style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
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
