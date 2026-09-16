import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/network/api_client.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/error_state.dart';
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

class RequestsListScreen extends ConsumerStatefulWidget {
  const RequestsListScreen({super.key});

  @override
  ConsumerState<RequestsListScreen> createState() => _RequestsListScreenState();
}

class _RequestsListScreenState extends ConsumerState<RequestsListScreen> {
  static const _tabs = ['Abertas', 'Fechadas', 'Canceladas'];
  int _selectedTab = 0;
  String _urgencyFilter = '';

  List<RequestModel> _filterByTab(List<RequestModel> requests, String tab) {
    return requests.where((request) {
      final status = request.normalizedStatus;
      return switch (tab) {
        'Fechadas' => status == 'FECHADA',
        'Canceladas' => status == 'CANCELADA',
        _ => status != 'FECHADA' && status != 'CANCELADA',
      };
    }).toList();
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

  @override
  Widget build(BuildContext context) {
    final requestsAsync = ref.watch(clientRequestsProvider);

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
          Container(
            color: AppColors.surface,
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
            child: Row(
              children: List.generate(_tabs.length, (index) {
                final count = requestsAsync.valueOrNull == null
                    ? null
                    : _filterByTab(
                        requestsAsync.valueOrNull!,
                        _tabs[index],
                      ).length;
                return Expanded(
                  child: Padding(
                    padding: EdgeInsets.only(
                      right: index == _tabs.length - 1 ? 0 : 8,
                    ),
                    child: _SectionTab(
                      label: _tabs[index],
                      badge: count == null ? null : '$count',
                      selected: _selectedTab == index,
                      onTap: () => setState(() => _selectedTab = index),
                    ),
                  ),
                );
              }),
            ),
          ),
          Container(
            color: AppColors.surface,
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
              child: Row(
                children: [
                  _UrgencyFilter(
                    label: 'Todas',
                    selected: _urgencyFilter.isEmpty,
                    onTap: () => setState(() => _urgencyFilter = ''),
                  ),
                  const SizedBox(width: 8),
                  _UrgencyFilter(
                    label: 'Urgente',
                    color: AppColors.error,
                    selected: _urgencyFilter == 'ALTA',
                    onTap: () => setState(() => _urgencyFilter = 'ALTA'),
                  ),
                  const SizedBox(width: 8),
                  _UrgencyFilter(
                    label: 'Média',
                    color: AppColors.warning,
                    selected: _urgencyFilter == 'MEDIA',
                    onTap: () => setState(() => _urgencyFilter = 'MEDIA'),
                  ),
                  const SizedBox(width: 8),
                  _UrgencyFilter(
                    label: 'Baixa',
                    color: AppColors.success,
                    selected: _urgencyFilter == 'BAIXA',
                    onTap: () => setState(() => _urgencyFilter = 'BAIXA'),
                  ),
                ],
              ),
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: requestsAsync.when(
              loading: () => const Center(
                child: CircularProgressIndicator(color: AppColors.primary),
              ),
              error: (e, _) => Center(
                child: ErrorState(
                  subtitle: 'Não conseguimos carregar suas solicitações agora.',
                  errorCode: _errorCode(e),
                  onRetry: () => ref.invalidate(clientRequestsProvider),
                  onSupport: () {},
                ),
              ),
              data: (requests) {
                final tab = _tabs[_selectedTab];
                final filtered = _filterByTab(requests, tab)
                    .where(
                      (request) =>
                          _urgencyFilter.isEmpty ||
                          request.urgencia == _urgencyFilter,
                    )
                    .toList(growable: false);
                return _RequestsTabContent(
                  tab: tab,
                  requests: filtered,
                  hasUrgencyFilter: _urgencyFilter.isNotEmpty,
                  onClearFilter: () => setState(() => _urgencyFilter = ''),
                  onRefresh: () => ref.refresh(clientRequestsProvider.future),
                  onCreate: _openCreateRequest,
                );
              },
            ),
          ),
        ],
      ),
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

class _UrgencyFilter extends StatelessWidget {
  final String label;
  final Color? color;
  final bool selected;
  final VoidCallback onTap;

  const _UrgencyFilter({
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
  final VoidCallback onClearFilter;
  final Future<void> Function() onRefresh;
  final VoidCallback onCreate;

  const _RequestsTabContent({
    required this.tab,
    required this.requests,
    required this.hasUrgencyFilter,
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
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 96),
                itemCount: requests.length,
                itemBuilder: (context, index) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: _RequestCard(request: requests[index]),
                ),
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
  final RequestModel request;

  const _RequestCard({required this.request});

  @override
  Widget build(BuildContext context) {
    final status = request.normalizedStatus;

    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: () =>
            context.push('/client/requests/${Uri.encodeComponent(request.id)}'),
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: request.urgencia == 'ALTA'
                  ? AppColors.error.withValues(alpha: 0.3)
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
