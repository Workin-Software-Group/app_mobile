import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/network/api_client.dart';
import '../../../core/utils/formatters.dart';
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
  int _selectedTabIndex = 0;

  static const _tabs = ['Ativas', 'Fechadas', 'Canceladas'];

  @override
  void initState() {
    super.initState();
    _tab = TabController(length: _tabs.length, vsync: this);
    _tab.addListener(_onTabChanged);
  }

  @override
  void dispose() {
    _tab.removeListener(_onTabChanged);
    _tab.dispose();
    super.dispose();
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
          tabs: _tabs.map((tab) => Tab(text: tab)).toList(),
        ),
      ),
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
        data: (requests) => _RequestsTabContent(
          tab: _tabs[_selectedTabIndex],
          requests: _filterByTab(requests, _tabs[_selectedTabIndex]),
          onRefresh: () => ref.refresh(clientRequestsProvider.future),
          onCreate: _openCreateRequest,
        ),
      ),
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

  String _errorCode(Object error) {
    final text = error.toString().toUpperCase();
    if (text.contains('401')) return 'UNAUTHORIZED_401';
    if (text.contains('403')) return 'FORBIDDEN_403';
    if (text.contains('TIMEOUT')) return 'NETWORK_TIMEOUT_408';
    return 'REQUESTS_LOAD_ERROR';
  }

  void _onTabChanged() {
    if (_tab.index == _selectedTabIndex) return;
    setState(() => _selectedTabIndex = _tab.index);
  }

  Future<void> _openCreateRequest() async {
    await context.push('/client/requests/new');
    if (mounted) ref.invalidate(clientRequestsProvider);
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

  void _goBack() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/client');
    }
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
      final isActiveTab = tab == 'Ativas';
      return _EmptyRequestsTab(
        type: EmptyStateType.proposals,
        title: isActiveTab
            ? 'Nenhuma solicitacao ativa.'
            : 'Nada por aqui ainda.',
        subtitle: isActiveTab
            ? 'As solicitacoes abertas ou em negociacao aparecerao aqui.'
            : 'Nenhuma solicitacao ${tab.toLowerCase()} no momento.',
        buttonLabel: isActiveTab ? 'Criar solicitacao' : null,
        onButton: isActiveTab ? onCreate : null,
        onRefresh: onRefresh,
      );
    }

    return RefreshIndicator(
      color: AppColors.primary,
      onRefresh: onRefresh,
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        itemCount: requests.length,
        separatorBuilder: (context, index) => const SizedBox(height: 10),
        itemBuilder: (context, index) => _RequestCard(request: requests[index]),
      ),
    );
  }
}

class _RequestCard extends ConsumerStatefulWidget {
  final RequestModel request;

  const _RequestCard({required this.request});

  @override
  ConsumerState<_RequestCard> createState() => _RequestCardState();
}

class _RequestCardState extends ConsumerState<_RequestCard> {
  bool _isCancelling = false;

  void _editRequest() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Edicao de solicitacao em breve.')),
    );
  }

  Future<void> _cancelRequest() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Cancelar solicitacao?'),
        content: const Text(
          'Prestadores nao poderao mais enviar propostas para esta solicitacao.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Voltar'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: TextButton.styleFrom(foregroundColor: AppColors.error),
            child: const Text('Cancelar'),
          ),
        ],
      ),
    );
    if (ok != true) return;

    setState(() => _isCancelling = true);
    try {
      await ApiClient.dio.patch('/requests/${widget.request.id}/cancel');
      ref.invalidate(clientRequestsProvider);
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Solicitacao cancelada')));
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(error.toString()),
            backgroundColor: AppColors.error,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isCancelling = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final request = widget.request;
    final status = request.normalizedStatus;
    final canCancel = status == 'ABERTA' || status == 'EM_NEGOCIACAO';

    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          onTap: () => context.push('/client/requests/${request.id}'),
          borderRadius: BorderRadius.circular(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 14, 14, 10),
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
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      request.titulo,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      request.descricao,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13,
                        height: 1.4,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    if (request.criadoEm != null) ...[
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          const Icon(
                            Icons.schedule_rounded,
                            size: 14,
                            color: AppColors.textTertiary,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            'Criada em ${AppFormatters.dateTime(request.criadoEm!)}',
                            style: const TextStyle(
                              fontSize: 11,
                              color: AppColors.textTertiary,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              if (canCancel) ...[
                const Divider(height: 1),
                Padding(
                  padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
                  child: Row(
                    children: [
                      OutlinedButton.icon(
                        onPressed: _editRequest,
                        icon: const Icon(Icons.edit_outlined, size: 16),
                        label: const Text('Editar'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.primary,
                          side: BorderSide(
                            color: AppColors.primary.withValues(alpha: 0.35),
                          ),
                          visualDensity: VisualDensity.compact,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                        ),
                      ),
                      const Spacer(),
                      IconButton(
                        onPressed: _isCancelling ? null : _cancelRequest,
                        tooltip: 'Excluir solicitacao',
                        style: IconButton.styleFrom(
                          foregroundColor: AppColors.error,
                          backgroundColor: AppColors.errorLight,
                          disabledForegroundColor: AppColors.textTertiary,
                          disabledBackgroundColor: AppColors.surfaceVariant,
                          visualDensity: VisualDensity.compact,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                        icon: _isCancelling
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Icon(Icons.delete_outline_rounded),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
