import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/network/api_client.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/app_avatar.dart';
import '../../../core/widgets/skeleton.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/error_state.dart';
import '../../../core/widgets/option_filter_sheet.dart';
import '../../requests/models/request_model.dart';
import '../../requests/utils/agrupar_por_dia.dart';
import '../../requests/widgets/solicitacoes_widgets.dart';
import '../models/order_model.dart';
import '../widgets/ordens_widgets.dart';
import '../providers/ordens_pagas.dart';
import '../services/order_response_parser.dart';
import '../../../core/widgets/workin_icon.dart';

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

class _OrdersByStatus {
  const _OrdersByStatus(this.all, this.byStatus);

  final List<OrderModel> all;
  final Map<String, List<OrderModel>> byStatus;

  List<OrderModel> forStatus(String status) {
    if (status.isEmpty) return all;
    return byStatus[status] ?? const [];
  }
}

_OrdersByStatus _groupOrders(List<OrderModel> orders) {
  final byStatus = <String, List<OrderModel>>{};
  for (final order in orders) {
    (byStatus[order.status] ??= <OrderModel>[]).add(order);
  }
  return _OrdersByStatus(
    List<OrderModel>.unmodifiable(orders),
    Map<String, List<OrderModel>>.unmodifiable({
      for (final entry in byStatus.entries)
        entry.key: List<OrderModel>.unmodifiable(entry.value),
    }),
  );
}

final _ordersViewProvider = Provider.autoDispose
    .family<AsyncValue<_OrdersByStatus>, ({bool isProvider, String status})>((
      ref,
      filter,
    ) {
      return ref.watch(ordersProvider(filter)).whenData(_groupOrders);
    });

String _ordersErrorCode(Object error) {
  final text = error.toString().toUpperCase();
  if (text.contains('TIMEOUT')) return 'NETWORK_TIMEOUT_408';
  if (text.contains('401')) return 'UNAUTHORIZED_401';
  if (text.contains('403')) return 'FORBIDDEN_403';
  if (text.contains('404')) return 'NOT_FOUND_404';
  if (text.contains('CONNECTION')) return 'CONNECTION_REFUSED_503';
  return 'ORDERS_LOAD_ERROR';
}

class OrdersListScreen extends ConsumerStatefulWidget {
  final bool isProvider;

  const OrdersListScreen({super.key, this.isProvider = false});

  @override
  ConsumerState<OrdersListScreen> createState() => _OrdersListScreenState();
}

class _OrdersListScreenState extends ConsumerState<OrdersListScreen> {
  static const _tabs = [
    (
      'Ativas',
      'AGUARDANDO_PAGAMENTO,PAGAMENTO_CONFIRMADO,AGENDADO,EM_ANDAMENTO,CONCLUIDO,EM_DISPUTA',
      'ativa',
    ),
    ('Concluídas', 'FINALIZADO', 'concluída'),
    ('Canceladas', 'CANCELADO', 'cancelada'),
  ];
  static const _statusOptions = <(String, String)>[
    ('', 'Todos'),
    ('AGUARDANDO_PAGAMENTO', 'Pagamento'),
    ('PAGAMENTO_CONFIRMADO', 'Pago'),
    ('AGENDADO', 'Agendados'),
    ('EM_ANDAMENTO', 'Em andamento'),
    ('CONCLUIDO', 'Concluídos'),
    ('EM_DISPUTA', 'Em disputa'),
  ];
  late final ValueNotifier<int> _selectedTab;
  late final ValueNotifier<String> _activeStatusFilter;

  @override
  void initState() {
    super.initState();
    _selectedTab = ValueNotifier(0);
    _activeStatusFilter = ValueNotifier('');
  }

  @override
  void dispose() {
    _selectedTab.dispose();
    _activeStatusFilter.dispose();
    super.dispose();
  }

  void _selectTab(int index) {
    if (_selectedTab.value == index) return;
    _selectedTab.value = index;
    if (_activeStatusFilter.value.isNotEmpty) {
      _activeStatusFilter.value = '';
    }
  }

  void _selectStatus(String status) {
    if (_activeStatusFilter.value != status) {
      _activeStatusFilter.value = status;
    }
  }

  Future<void> _openStatusFilters() async {
    final selected = await showOptionFilterSheet(
      context: context,
      sectionLabel: 'STATUS',
      selected: _activeStatusFilter.value,
      options: _statusOptions,
    );
    if (!mounted || selected == null) return;
    if (selected.isNotEmpty && _selectedTab.value != 0) {
      _selectedTab.value = 0;
    }
    _selectStatus(selected);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surface,
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 12, 12),
              child: Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Ordens de serviço',
                      style: TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                  ValueListenableBuilder<String>(
                    valueListenable: _activeStatusFilter,
                    builder: (context, status, _) => BotaoFiltroRedondo(
                      ativo: status.isNotEmpty,
                      tooltip: 'Filtrar ordens',
                      onPressed: _openStatusFilters,
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 4),
              child: Align(
                alignment: Alignment.centerLeft,
                child: ValueListenableBuilder<int>(
                  valueListenable: _selectedTab,
                  builder: (context, selectedTab, _) => PilulasFiltro<int>(
                    opcoes: [
                      for (var i = 0; i < _tabs.length; i++) (i, _tabs[i].$1),
                    ],
                    selecionada: selectedTab,
                    onSelecionar: _selectTab,
                  ),
                ),
              ),
            ),
            Expanded(
              child: ValueListenableBuilder<int>(
                valueListenable: _selectedTab,
                builder: (context, selectedTab, _) {
                  final tab = _tabs[selectedTab];
                  return _OrdersBody(
                    isProvider: widget.isProvider,
                    filter: (isProvider: widget.isProvider, status: tab.$2),
                    sectionLabel: tab.$3,
                    isActiveSection: selectedTab == 0,
                    statusFilter: _activeStatusFilter,
                    onClearStatus: () => _selectStatus(''),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _OrdersBody extends ConsumerWidget {
  final bool isProvider;
  final ({bool isProvider, String status}) filter;
  final String sectionLabel;
  final bool isActiveSection;
  final ValueNotifier<String> statusFilter;
  final VoidCallback onClearStatus;

  const _OrdersBody({
    required this.isProvider,
    required this.filter,
    required this.sectionLabel,
    required this.isActiveSection,
    required this.statusFilter,
    required this.onClearStatus,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncOrders = ref.watch(_ordersViewProvider(filter));
    return asyncOrders.when(
      loading: () => const _OrdersLoadingSkeleton(),
      error: (error, _) => Center(
        child: ErrorState(
          subtitle:
              'Não conseguimos carregar suas ordens de serviço. Verifique sua conexão.',
          errorCode: _ordersErrorCode(error),
          onRetry: () => ref.invalidate(ordersProvider(filter)),
        ),
      ),
      data: (grouped) => ListenableBuilder(
        listenable: statusFilter,
        builder: (context, _) {
          final selectedStatus = isActiveSection ? statusFilter.value : '';
          return _OrdersContent(
            orders: grouped.forStatus(selectedStatus),
            isProvider: isProvider,
            filter: filter,
            sectionLabel: sectionLabel,
            isActiveSection: isActiveSection,
            hasStatusFilter: selectedStatus.isNotEmpty,
            onClearStatus: onClearStatus,
          );
        },
      ),
    );
  }
}

class _OrdersLoadingSkeleton extends StatelessWidget {
  const _OrdersLoadingSkeleton();

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.all(16),
      itemCount: 4,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (_, _) => const OrderCardSkeleton(),
    );
  }
}

class _OrdersContent extends ConsumerWidget {
  final List<OrderModel> orders;
  final bool isProvider;
  final ({bool isProvider, String status}) filter;
  final String sectionLabel;
  final bool isActiveSection;
  final bool hasStatusFilter;
  final VoidCallback onClearStatus;

  const _OrdersContent({
    required this.orders,
    required this.isProvider,
    required this.filter,
    required this.sectionLabel,
    required this.isActiveSection,
    required this.hasStatusFilter,
    required this.onClearStatus,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (orders.isEmpty) {
      if (hasStatusFilter) {
        return EmptyState(
          type: EmptyStateType.orders,
          title: 'Nenhuma OS nesse status',
          subtitle:
              'Escolha outro filtro para visualizar suas ordens de serviço.',
          buttonLabel: 'Ver todas',
          onButton: onClearStatus,
        );
      }
      if (isProvider) {
        return EmptyState(
          type: EmptyStateType.orders,
          title: 'Nada por aqui ainda',
          subtitle: isActiveSection
              ? 'Suas OS aparecem aqui quando uma proposta sua for aceita pelo cliente.'
              : 'Nenhuma OS $sectionLabel no momento.',
          buttonLabel: isActiveSection ? 'Ver solicitações disponíveis' : null,
          onButton: isActiveSection
              ? () => context.go('/provider/requests')
              : null,
        );
      }
      if (isActiveSection) {
        return _OpenRequestsFallback(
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
        subtitle: 'Nenhuma OS $sectionLabel no momento.',
      );
    }

    final grupos = agruparPorDia(orders, (o) => o.criadoEm);
    return RefreshIndicator(
      color: AppColors.primary,
      onRefresh: () => ref.refresh(ordersProvider(filter).future),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 96),
        children: [
          for (final grupo in grupos) ...[
            CabecalhoDia(grupo.rotulo),
            for (final order in grupo.itens)
              Padding(
                key: ValueKey(order.id),
                padding: const EdgeInsets.only(bottom: 12),
                child: _cardDaOrdem(context, order, isProvider: isProvider),
              ),
          ],
        ],
      ),
    );
  }
}

/// Card de OS no mesmo formato do card de Solicitações: foto da outra
/// pessoa, serviço, status, "Com Fulano · valor", local e código.
Widget _cardDaOrdem(
  BuildContext context,
  OrderModel order, {
  required bool isProvider,
}) {
  final id = Uri.encodeComponent(order.id);
  void abrir() =>
      context.push(isProvider ? '/provider/orders/$id' : '/client/orders/$id');
  final pessoa = isProvider
      ? (order.clienteNome ?? 'Cliente')
      : (order.prestadorNome ?? 'Prestador');
  final foto = isProvider ? order.clienteFoto : order.prestadorFoto;
  final local = [
    order.enderecoBairro,
    order.enderecoCidade,
  ].whereType<String>().where((t) => t.trim().isNotEmpty).join(' · ');
  final titulo = order.servicoTitulo?.trim();
  return CardSolicitacao(
    icone: WorkinIcons.reparos,
    avatar: AppAvatar(name: pessoa, imageUrl: foto, radius: 22),
    titulo: titulo == null || titulo.isEmpty ? 'Serviço' : titulo,
    status: statusDaOrdem(order),
    descricao: 'Com $pessoa · ${AppFormatters.currency(order.valorFinal)}',
    local: local.isEmpty ? null : local,
    rodape: order.codigoOs.isEmpty ? null : order.codigoOs,
    onTap: abrir,
    acoes: [AcaoCard('Ver detalhes', abrir)],
  );
}

class _OpenRequestsFallback extends ConsumerWidget {
  final Future<void> Function() onRefresh;

  const _OpenRequestsFallback({required this.onRefresh});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final requestsAsync = ref.watch(clientOpenRequestsProvider);
    return requestsAsync.when(
      loading: () => const _OrdersLoadingSkeleton(),
      error: (error, _) => Center(
        child: ErrorState(
          subtitle: 'Não conseguimos carregar suas solicitações abertas.',
          errorCode: _ordersErrorCode(error),
          onRetry: () => ref.invalidate(clientOpenRequestsProvider),
        ),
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
                  color: AppColors.surfaceVariant,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const WorkinIcon(
                  WorkinIcons.ampulheta,
                  color: AppColors.textSecondary,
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
                const WorkinIcon(
                  WorkinIcons.anotacao,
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
              icon: WorkinIcon(
                WorkinIcons.prancheta,
                size: 18,
                maskColor: AppColors.dark,
              ),
              label: const Text('Ver solicitações'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.dark,
                foregroundColor: Colors.white,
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
