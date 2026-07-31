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

class _RequestsListScreenState extends ConsumerState<RequestsListScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tab;

  static const _tabs = ['Abertas', 'Fechadas', 'Canceladas'];

  @override
  void initState() {
    super.initState();
    _tab = TabController(length: _tabs.length, vsync: this);
  }

  @override
  void dispose() {
    _tab.dispose();
    super.dispose();
  }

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

  void _goBack() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/client');
    }
  }

  @override
  Widget build(BuildContext context) {
    final requestsAsync = ref.watch(clientRequestsProvider);

    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        leading: BackButton(onPressed: _goBack),
        title: const Text(
          'Minhas solicitacoes',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        ),
        actions: [const SizedBox(width: 8)],
        bottom: TabBar(
          controller: _tab,
          labelColor: AppColors.textPrimary,
          unselectedLabelColor: AppColors.textTertiary,
          indicatorColor: AppColors.primary,
          tabs: _tabs
              .map(
                (tab) => Tab(
                  text: requestsAsync.maybeWhen(
                    data: (requests) =>
                        '$tab (${_filterByTab(requests, tab).length})',
                    orElse: () => tab,
                  ),
                ),
              )
              .toList(),
        ),
      ),
      // ─── CORREÇÃO: TabBarView sincronizado com o TabController ───────────
      body: requestsAsync.when(
        loading: () => const Center(
          child: CircularProgressIndicator(color: AppColors.primary),
        ),
        error: (e, _) => Center(
          child: ErrorState(
            subtitle: 'Nao conseguimos carregar suas solicitacoes agora.',
            errorCode: _errorCode(e),
            onRetry: () => ref.invalidate(clientRequestsProvider),
            onSupport: () {},
          ),
        ),
        data: (requests) {
          return TabBarView(
            controller: _tab,
            children: _tabs.map((tab) {
              final filtered = _filterByTab(requests, tab);
              return _RequestsTabContent(
                tab: tab,
                requests: filtered,
                onRefresh: () => ref.refresh(clientRequestsProvider.future),
                onCreate: _openCreateRequest,
              );
            }).toList(),
          );
        },
      ),
      // ─────────────────────────────────────────────────────────────────────
      floatingActionButton: FloatingActionButton(
        heroTag: 'new-client-request',
        onPressed: _openCreateRequest,
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.black,
        tooltip: 'Nova solicitacao',
        child: const Icon(Icons.add_rounded),
      ),
    );
  }
}

// ─── Widgets auxiliares ────────────────────────────────────────────────────────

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
  final Future<void> Function() onRefresh;
  final VoidCallback onCreate;

  const _RequestsTabContent({
    required this.tab,
    required this.requests,
    required this.onRefresh,
    required this.onCreate,
  });

  @override
  Widget build(BuildContext context) {
    if (requests.isEmpty) {
      final isActiveTab = tab == 'Abertas';
      return _EmptyRequestsTab(
        type: EmptyStateType.proposals,
        title: isActiveTab
            ? 'Nenhuma solicitacao aberta.'
            : 'Nada por aqui ainda.',
        subtitle: isActiveTab
            ? 'As solicitacoes abertas ou em negociacao aparecerao aqui.'
            : 'Nenhuma solicitacao ${tab.toLowerCase()} no momento.',
        buttonLabel: isActiveTab ? 'Criar solicitacao' : null,
        onButton: isActiveTab ? onCreate : null,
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
            child: ListView.builder(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 96),
              itemCount: requests.length,
              itemBuilder: (context, index) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _RequestCard(request: requests[index]),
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
    final label = count == 1 ? '1 solicitacao' : '$count solicitacoes';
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
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: () =>
            context.push('/client/requests/${Uri.encodeComponent(request.id)}'),
        borderRadius: BorderRadius.circular(12),
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                width: 5,
                decoration: BoxDecoration(
                  color: status == 'EM_NEGOCIACAO'
                      ? AppColors.warning
                      : AppColors.info,
                  borderRadius: const BorderRadius.horizontal(
                    left: Radius.circular(12),
                  ),
                ),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 12, 10, 10),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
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
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Text(
                        request.titulo.isEmpty
                            ? 'Solicitacao sem titulo'
                            : request.titulo,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        request.descricao.isEmpty
                            ? 'Sem descricao informada.'
                            : request.descricao,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 13,
                          height: 1.35,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 9),
                      Row(
                        children: [
                          const Icon(
                            Icons.schedule_rounded,
                            size: 14,
                            color: AppColors.textTertiary,
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              'Criada em ${_createdAtLabel(request.criadoEm)}',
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
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _createdAtLabel(DateTime? date) {
    if (date == null) return 'data nao informada';
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');
    final year = date.year.toString();
    final hour = date.hour.toString().padLeft(2, '0');
    final minute = date.minute.toString().padLeft(2, '0');
    return '$day/$month/$year $hour:$minute';
  }
}
