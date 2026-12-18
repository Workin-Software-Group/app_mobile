import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../widgets/data_atendimento_badge.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/network/api_client.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/error_state.dart';
import '../../../core/widgets/option_filter_sheet.dart';
import '../../../core/widgets/skeleton.dart';
import '../../../core/utils/categoria_icone.dart';
import '../models/request_model.dart';
import '../utils/agrupar_por_dia.dart';
import '../widgets/solicitacoes_widgets.dart';
import '../../../core/widgets/workin_icon.dart';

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
    required this.todas,
    required this.abertas,
    required this.fechadas,
    required this.canceladas,
  });

  final _TabBucket todas;
  final _TabBucket abertas;
  final _TabBucket fechadas;
  final _TabBucket canceladas;

  _TabBucket byIndex(int index) => switch (index) {
    1 => abertas,
    2 => fechadas,
    3 => canceladas,
    _ => todas,
  };
}

final _groupedClientRequestsProvider =
    Provider.autoDispose<AsyncValue<_GroupedRequests>>((ref) {
      return ref.watch(clientRequestsProvider).whenData(_groupRequests);
    });

_GroupedRequests _groupRequests(List<RequestModel> requests) {
  final todas = _BucketBuilder();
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
    todas.add(request);
  }

  return _GroupedRequests(
    todas: todas.build(),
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
  static const _tabs = ['Todas', 'Abertas', 'Fechadas', 'Canceladas'];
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
    final menu = MediaQuery.paddingOf(context).bottom;
    final subidaBotao = _subidaDoBotao(context);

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
                      'Solicitações',
                      style: TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                  ValueListenableBuilder<String>(
                    valueListenable: _urgencyFilter,
                    builder: (context, urgency, _) => BotaoFiltroRedondo(
                      ativo: urgency.isNotEmpty,
                      tooltip: 'Filtrar solicitações',
                      onPressed: _openUrgencyFilters,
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
                      for (var i = 0; i < _tabs.length; i++) (i, _tabs[i]),
                    ],
                    selecionada: selectedTab,
                    onSelecionar: _selectTab,
                  ),
                ),
              ),
            ),
            Expanded(
              child: requestsAsync.when(
                loading: () => _RequestsLoadingSkeleton(reservaMenu: menu),
                error: (error, _) => Center(
                  child: ErrorState(
                    subtitle:
                        'Não conseguimos carregar suas solicitações agora.',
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
                      onRefresh: () =>
                          ref.refresh(clientRequestsProvider.future),
                      onCreate: _openCreateRequest,
                    );
                  },
                ),
              ),
            ),
          ],
        ),
      ),
      floatingActionButtonLocation: subidaBotao > 0
          ? _FabAcimaDoMenu(subidaBotao)
          : FloatingActionButtonLocation.endFloat,
      floatingActionButton: FloatingActionButton(
        heroTag: 'new-client-request',
        onPressed: _openCreateRequest,
        backgroundColor: AppColors.dark,
        foregroundColor: Colors.white,
        tooltip: 'Nova solicitação',
        child: const WorkinIcon(WorkinIcons.mais),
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
      final isActiveTab = tab == 'Abertas' || tab == 'Todas';
      return _EmptyRequestsTab(
        type: EmptyStateType.proposals,
        title: hasUrgencyFilter
            ? 'Nenhuma solicitação com essa urgência'
            : tab == 'Todas'
            ? 'Nenhuma solicitação ainda'
            : isActiveTab
            ? 'Nenhuma solicitação aberta'
            : 'Nada por aqui ainda',
        subtitle: hasUrgencyFilter
            ? 'Tente selecionar outro filtro para encontrar solicitações.'
            : tab == 'Todas'
            ? 'Crie uma solicitação e receba propostas de profissionais.'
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

    final grupos = agruparPorDia(
      requests,
      (r) => r.dataAtendimento ?? r.criadoEm,
    );
    return RefreshIndicator(
      color: AppColors.primary,
      onRefresh: onRefresh,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.fromLTRB(16, 0, 16, 96 + reservaMenu),
        children: [
          for (final grupo in grupos) ...[
            CabecalhoDia(grupo.rotulo),
            for (final request in grupo.itens)
              Padding(
                key: ValueKey(request.id),
                padding: const EdgeInsets.only(bottom: 12),
                child: _cardDaSolicitacao(context, request),
              ),
          ],
        ],
      ),
    );
  }
}

Widget _cardDaSolicitacao(BuildContext context, RequestModel request) {
  final status = request.normalizedStatus;
  void abrir() =>
      context.push('/client/requests/${Uri.encodeComponent(request.id)}');
  final encerrada = status == 'FECHADA' || status == 'CANCELADA';
  final local = [
    request.enderecoBairro,
    request.enderecoCidade,
  ].whereType<String>().where((t) => t.trim().isNotEmpty).join(' · ');
  return CardSolicitacao(
    icone: iconeDaCategoria(request.categoriaNome ?? ''),
    titulo: request.titulo.isEmpty ? 'Solicitação sem título' : request.titulo,
    status: statusDaSolicitacao(status),
    descricao: request.descricao.isEmpty ? null : request.descricao,
    local: local.isEmpty ? null : local,
    urgencia: request.urgencia,
    destaque: switch (request.dataAtendimento) {
      final data? => DataAtendimentoBadge(
        data: data,
        hora: request.horaAtendimento,
        compacto: true,
      ),
      null => null,
    },
    onTap: abrir,
    acoes: [
      AcaoCard('Ver detalhes', abrir),
      if (!encerrada)
        AcaoCard('Ver propostas (${request.totalPropostas ?? 0})', abrir),
    ],
  );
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
