import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/network/api_client.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/error_state.dart';
import '../../../core/widgets/option_filter_sheet.dart';
import '../../../core/widgets/skeleton.dart';
import '../../../core/widgets/status_chip.dart';
import '../models/request_model.dart';

final clientRequestsProvider = FutureProvider.autoDispose<List<RequestModel>>((
  ref,
) async {
  final list = await _loadClientRequests(
    status: 'ABERTA,EM_NEGOCIACAO,FECHADA,CANCELADA',
  );
  final requests = list
      .whereType<Map>()
      .map((item) => RequestModel.fromJson(Map<String, dynamic>.from(item)))
      .where((request) => request.id.isNotEmpty)
      .toList();

  requests.sort((a, b) {
    final aDate = a.criadoEm;
    final bDate = b.criadoEm;
    if (aDate == null && bDate == null) return 0;
    if (aDate == null) return 1;
    if (bDate == null) return -1;
    return bDate.compareTo(aDate);
  });
  return requests;
});

Future<List<dynamic>> _loadClientRequests({String? status}) async {
  final requests = <dynamic>[];
  String? cursor;

  do {
    final params = <String, dynamic>{
      'limit': 100,
      ...cursor == null ? const {} : {'cursor': cursor},
    };
    if (status case final status?) params['status'] = status;

    final res = await ApiClient.dio.get('/requests', queryParameters: params);
    requests.addAll(_extractRequestsList(res.data));

    final meta = res.data is Map ? res.data['meta'] : null;
    cursor = meta is Map ? meta['next_cursor']?.toString() : null;
  } while (cursor != null && cursor.isNotEmpty);

  return requests;
}

List<dynamic> _extractRequestsList(dynamic responseData) {
  final data = responseData is Map && responseData.containsKey('data')
      ? responseData['data']
      : responseData;
  if (data is List) return data;
  if (data is Map) {
    final list =
        data['requests'] ??
        data['solicitacoes'] ??
        data['items'] ??
        data['data'] ??
        [];
    if (list is List) return list;
  }
  return const [];
}

class _TabBucket {
  const _TabBucket({
    required this.all,
    required this.alta,
    required this.media,
    required this.baixa,
  });

  final List<RequestModel> all;
  final List<RequestModel> alta;
  final List<RequestModel> media;
  final List<RequestModel> baixa;

  int get count => all.length;

  List<RequestModel> byUrgency(String urgency) => switch (urgency) {
    'ALTA' => alta,
    'MEDIA' => media,
    'BAIXA' => baixa,
    _ => all,
  };
}

class _GroupedRequests {
  const _GroupedRequests({
    required this.abertas,
    required this.fechadas,
    required this.canceladas,
  });

  final _TabBucket abertas;
  final _TabBucket fechadas;
  final _TabBucket canceladas;

  _TabBucket byIndex(int index) => switch (index) {
    1 => fechadas,
    2 => canceladas,
    _ => abertas,
  };
}

final _groupedClientRequestsProvider =
    Provider.autoDispose<AsyncValue<_GroupedRequests>>((ref) {
      return ref.watch(clientRequestsProvider).whenData(_groupRequests);
    });

_GroupedRequests _groupRequests(List<RequestModel> requests) {
  final abertas = _BucketBuilder();
  final fechadas = _BucketBuilder();
  final canceladas = _BucketBuilder();

  for (final request in requests) {
    final bucket = switch (request.normalizedStatus) {
      'FECHADA' => fechadas,
      'CANCELADA' => canceladas,
      _ => abertas,
    };
    bucket.add(request);
  }

  return _GroupedRequests(
    abertas: abertas.build(),
    fechadas: fechadas.build(),
    canceladas: canceladas.build(),
  );
}

class _BucketBuilder {
  final _all = <RequestModel>[];
  final _alta = <RequestModel>[];
  final _media = <RequestModel>[];
  final _baixa = <RequestModel>[];

  void add(RequestModel request) {
    _all.add(request);
    switch (request.urgencia) {
      case 'ALTA':
        _alta.add(request);
      case 'MEDIA':
        _media.add(request);
      case 'BAIXA':
        _baixa.add(request);
    }
  }

  _TabBucket build() => _TabBucket(
    all: List<RequestModel>.unmodifiable(_all),
    alta: List<RequestModel>.unmodifiable(_alta),
    media: List<RequestModel>.unmodifiable(_media),
    baixa: List<RequestModel>.unmodifiable(_baixa),
  );
}

class RequestsListScreen extends ConsumerStatefulWidget {
  const RequestsListScreen({super.key});

  @override
  ConsumerState<RequestsListScreen> createState() => _RequestsListScreenState();
}

class _RequestsListScreenState extends ConsumerState<RequestsListScreen> {
  static const _tabs = ['Abertas', 'Fechadas', 'Canceladas'];
  late final ValueNotifier<int> _selectedTab;
  late final ValueNotifier<String> _urgencyFilter;
  late final Listenable _listFilters;

  @override
  void initState() {
    super.initState();
    _selectedTab = ValueNotifier(0);
    _urgencyFilter = ValueNotifier('');
    _listFilters = Listenable.merge([_selectedTab, _urgencyFilter]);
  }

  @override
  void dispose() {
    _selectedTab.dispose();
    _urgencyFilter.dispose();
    super.dispose();
  }

  String _errorCode(Object error) {
    final text = error.toString().toUpperCase();
    if (text.contains('401')) return 'UNAUTHORIZED_401';
    if (text.contains('403')) return 'FORBIDDEN_403';
    if (text.contains('TIMEOUT')) return 'NETWORK_TIMEOUT_408';
    return 'REQUESTS_LOAD_ERROR';
  }

  Future<void> _openCreateRequest() async {
    await context.push('/client/requests/new');
    if (mounted) ref.invalidate(clientRequestsProvider);
  }

  void _selectTab(int index) {
    if (_selectedTab.value != index) _selectedTab.value = index;
  }

  void _selectUrgency(String urgency) {
    if (_urgencyFilter.value != urgency) _urgencyFilter.value = urgency;
  }

  double _subidaDoBotao(BuildContext context) {
    if (MediaQuery.viewInsetsOf(context).bottom > 0) return 0;
    final menu = MediaQuery.paddingOf(context).bottom;
    final sistema = MediaQuery.viewPaddingOf(context).bottom;
    final subida = menu - sistema;
    return subida > 0 ? subida : 0;
  }

  Future<void> _openUrgencyFilters() async {
    final selected = await showOptionFilterSheet(
      context: context,
      sectionLabel: 'URGÊNCIA',
      selected: _urgencyFilter.value,
      options: const [
        ('', 'Todas'),
        ('ALTA', 'Urgente'),
        ('MEDIA', 'Média'),
        ('BAIXA', 'Baixa'),
      ],
    );
    if (!mounted || selected == null) return;
    _selectUrgency(selected);
  }

  @override
  Widget build(BuildContext context) {
    final requestsAsync = ref.watch(_groupedClientRequestsProvider);
    final grouped = requestsAsync.valueOrNull;
    final menu = MediaQuery.paddingOf(context).bottom;
    final subidaBotao = _subidaDoBotao(context);

    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        automaticallyImplyLeading: false,
        title: const Text(
          'Solicitações',
          style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
        ),
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(height: 1),
        ),
      ),
      body: Column(
        children: [
          ColoredBox(
            color: AppColors.surface,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
              child: ValueListenableBuilder<int>(
                valueListenable: _selectedTab,
                builder: (context, selectedTab, _) {
                  return Row(
                    children: [
                      for (var index = 0; index < _tabs.length; index++)
                        Expanded(
                          child: Padding(
                            padding: EdgeInsets.only(
                              right: index == _tabs.length - 1 ? 0 : 8,
                            ),
                            child: _SectionTab(
                              label: _tabs[index],
                              badge: grouped == null
                                  ? null
                                  : '${grouped.byIndex(index).count}',
                              selected: selectedTab == index,
                              onTap: () => _selectTab(index),
                            ),
                          ),
                        ),
                      const SizedBox(width: 8),
                      ValueListenableBuilder<String>(
                        valueListenable: _urgencyFilter,
                        builder: (context, urgency, _) {
                          return FilterTuneButton(
                            active: urgency.isNotEmpty,
                            tooltip: 'Filtrar solicitações',
                            onPressed: _openUrgencyFilters,
                          );
                        },
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: requestsAsync.when(
              loading: () => _RequestsLoadingSkeleton(reservaMenu: menu),
              error: (error, _) => Center(
                child: ErrorState(
                  subtitle: 'Não conseguimos carregar suas solicitações agora.',
                  errorCode: _errorCode(error),
                  onRetry: () => ref.invalidate(clientRequestsProvider),
                ),
              ),
              data: (groups) => ListenableBuilder(
                listenable: _listFilters,
                builder: (context, _) {
                  final tabIndex = _selectedTab.value;
                  final urgency = _urgencyFilter.value;
                  return _RequestsTabContent(
                    tab: _tabs[tabIndex],
                    requests: groups.byIndex(tabIndex).byUrgency(urgency),
                    hasUrgencyFilter: urgency.isNotEmpty,
                    reservaMenu: menu,
                    onClearFilter: () => _selectUrgency(''),
                    onRefresh: () => ref.refresh(clientRequestsProvider.future),
                    onCreate: _openCreateRequest,
                  );
                },
              ),
            ),
          ),
        ],
      ),
      floatingActionButtonLocation: subidaBotao > 0
          ? _FabAcimaDoMenu(subidaBotao)
          : FloatingActionButtonLocation.endFloat,
      floatingActionButton: FloatingActionButton(
        heroTag: 'new-client-request',
        onPressed: _openCreateRequest,
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        tooltip: 'Nova solicitação',
        child: const Icon(Icons.add_rounded),
      ),
    );
  }
}

// ─── Widgets auxiliares ────────────────────────────────────────────────────────

class _SectionTab extends StatelessWidget {
  final String label;
  final String? badge;
  final bool selected;
  final VoidCallback onTap;

  const _SectionTab({
    required this.label,
    required this.selected,
    required this.onTap,
    this.badge,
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
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: selected ? Colors.white : AppColors.textSecondary,
                ),
              ),
            ),
            if (badge != null) ...[
              const SizedBox(width: 5),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                decoration: BoxDecoration(
                  color: selected
                      ? AppColors.primary
                      : AppColors.primary.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  badge!,
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    color: selected ? Colors.white : AppColors.primary,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _EmptyRequestsTab extends StatelessWidget {
  final EmptyStateType type;
  final String title;
  final String subtitle;
  final String? buttonLabel;
  final VoidCallback? onButton;
  final Future<void> Function() onRefresh;

  const _EmptyRequestsTab({
    required this.type,
    required this.title,
    required this.subtitle,
    required this.onRefresh,
    this.buttonLabel,
    this.onButton,
  });

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      color: AppColors.primary,
      onRefresh: onRefresh,
      child: LayoutBuilder(
        builder: (context, constraints) {
          return ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: EdgeInsets.zero,
            children: [
              SizedBox(
                height: constraints.maxHeight,
                child: EmptyState(
                  type: type,
                  title: title,
                  subtitle: subtitle,
                  buttonLabel: buttonLabel,
                  onButton: onButton,
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _RequestsTabContent extends StatelessWidget {
  final String tab;
  final List<RequestModel> requests;
  final bool hasUrgencyFilter;
  final double reservaMenu;
  final VoidCallback onClearFilter;
  final Future<void> Function() onRefresh;
  final VoidCallback onCreate;

  const _RequestsTabContent({
    required this.tab,
    required this.requests,
    required this.hasUrgencyFilter,
    required this.reservaMenu,
    required this.onClearFilter,
    required this.onRefresh,
    required this.onCreate,
  });

  @override
  Widget build(BuildContext context) {
    if (requests.isEmpty) {
      final isActiveTab = tab == 'Abertas';
      return _EmptyRequestsTab(
        type: EmptyStateType.proposals,
        title: hasUrgencyFilter
            ? 'Nenhuma solicitação com essa urgência'
            : isActiveTab
            ? 'Nenhuma solicitação aberta'
            : 'Nada por aqui ainda',
        subtitle: hasUrgencyFilter
            ? 'Tente selecionar outro filtro para encontrar solicitações.'
            : isActiveTab
            ? 'As solicitações abertas ou em negociação aparecerão aqui.'
            : 'Nenhuma solicitação ${tab.toLowerCase()} no momento.',
        buttonLabel: hasUrgencyFilter
            ? 'Ver todas'
            : isActiveTab
            ? 'Criar solicitação'
            : null,
        onButton: hasUrgencyFilter
            ? onClearFilter
            : isActiveTab
            ? onCreate
            : null,
        onRefresh: onRefresh,
      );
    }

    return Container(
      color: AppColors.background,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: _RequestsCountHeader(tab: tab, count: requests.length),
          ),
          Expanded(
            child: RefreshIndicator(
              color: AppColors.primary,
              onRefresh: onRefresh,
              child: ListView.builder(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: EdgeInsets.fromLTRB(16, 0, 16, 96 + reservaMenu),
                itemCount: requests.length,
                itemBuilder: (context, index) {
                  final request = requests[index];
                  return Padding(
                    key: ValueKey(request.id),
                    padding: const EdgeInsets.only(bottom: 10),
                    child: _RequestCard(request: request),
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RequestsCountHeader extends StatelessWidget {
  final String tab;
  final int count;

  const _RequestsCountHeader({required this.tab, required this.count});

  @override
  Widget build(BuildContext context) {
    final label = count == 1 ? '1 solicitação' : '$count solicitações';
    return Padding(
      padding: const EdgeInsets.only(bottom: 2),
      child: Text(
        '$label ${tab.toLowerCase()}',
        style: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w700,
          color: AppColors.textSecondary,
        ),
      ),
    );
  }
}

class _RequestCard extends StatelessWidget {
  static final _cardRadius = BorderRadius.circular(16);
  static final _urgentBorder = AppColors.error.withValues(alpha: 0.3);

  final RequestModel request;

  const _RequestCard({required this.request});

  @override
  Widget build(BuildContext context) {
    final status = request.normalizedStatus;

    return Material(
      color: AppColors.surface,
      borderRadius: _cardRadius,
      child: InkWell(
        onTap: () =>
            context.push('/client/requests/${Uri.encodeComponent(request.id)}'),
        borderRadius: _cardRadius,
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: _cardRadius,
            border: Border.all(
              color: request.urgencia == 'ALTA'
                  ? _urgentBorder
                  : AppColors.border,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  StatusChip(status: status),
                  const SizedBox(width: 8),
                  UrgencyChip(urgency: request.urgencia),
                  const Spacer(),
                  const Icon(
                    Icons.chevron_right_rounded,
                    color: AppColors.textTertiary,
                    size: 20,
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                request.titulo.isEmpty
                    ? 'Solicitação sem título'
                    : request.titulo,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  height: 1.25,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                request.descricao.isEmpty
                    ? 'Sem descrição informada.'
                    : request.descricao,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 13,
                  height: 1.4,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  if (request.categoriaNome != null) ...[
                    const Icon(
                      Icons.category_outlined,
                      size: 14,
                      color: AppColors.textTertiary,
                    ),
                    const SizedBox(width: 4),
                    Flexible(
                      child: Text(
                        request.categoriaNome!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                  ],
                  const Spacer(),
                  const Icon(
                    Icons.schedule_rounded,
                    size: 14,
                    color: AppColors.textTertiary,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    _createdAtLabel(request.criadoEm),
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppColors.textTertiary,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _createdAtLabel(DateTime? date) {
    if (date == null) return 'Data não informada';
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');
    final year = date.year.toString();
    final hour = date.hour.toString().padLeft(2, '0');
    final minute = date.minute.toString().padLeft(2, '0');
    return '$day/$month/$year $hour:$minute';
  }
}

class _RequestsLoadingSkeleton extends StatelessWidget {
  final double reservaMenu;

  const _RequestsLoadingSkeleton({required this.reservaMenu});

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: AppColors.background,
      child: ListView.separated(
        physics: const NeverScrollableScrollPhysics(),
        padding: EdgeInsets.fromLTRB(16, 12, 16, 96 + reservaMenu),
        itemCount: 5,
        separatorBuilder: (_, _) => const SizedBox(height: 10),
        itemBuilder: (_, _) => const _RequestCardSkeleton(),
      ),
    );
  }
}

class _RequestCardSkeleton extends StatelessWidget {
  const _RequestCardSkeleton();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              SkeletonBox(width: 60, height: 22, borderRadius: 6),
              SizedBox(width: 8),
              SkeletonBox(width: 80, height: 22, borderRadius: 6),
            ],
          ),
          SizedBox(height: 10),
          SkeletonBox(width: double.infinity, height: 16),
          SizedBox(height: 6),
          SkeletonBox(width: 200, height: 14),
          SizedBox(height: 12),
          Row(
            children: [
              SkeletonBox(width: 80, height: 12),
              SizedBox(width: 10),
              SkeletonBox(width: 100, height: 12),
            ],
          ),
        ],
      ),
    );
  }
}

class _FabAcimaDoMenu extends FloatingActionButtonLocation {
  const _FabAcimaDoMenu(this.subida);

  final double subida;

  @override
  Offset getOffset(ScaffoldPrelayoutGeometry scaffoldGeometry) {
    final origem = FloatingActionButtonLocation.endFloat.getOffset(
      scaffoldGeometry,
    );
    return Offset(origem.dx, origem.dy - subida);
  }

  @override
  bool operator ==(Object other) =>
      other is _FabAcimaDoMenu && other.subida == subida;

  @override
  int get hashCode => subida.hashCode;
}
