import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/network/api_client.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/error_state.dart';
import '../../../core/widgets/option_filter_sheet.dart';
import '../../../core/widgets/skeleton.dart';
import '../../proposals/models/proposal_model.dart';
import '../../../core/utils/categoria_icone.dart';
import '../models/request_model.dart';
import '../utils/agrupar_por_dia.dart';
import '../widgets/solicitacoes_widgets.dart';
import '../services/request_response_parser.dart';
import '../../../core/widgets/workin_icon.dart';

final providerAvailableRequestsProvider =
    FutureProvider.family<List<RequestModel>, String>((
      ref,
      urgenciaFilter,
    ) async {
      final params = <String, dynamic>{'limit': 50};
      if (urgenciaFilter.isNotEmpty) params['urgencia'] = urgenciaFilter;
      final res = await ApiClient.dio.get(
        '/requests/available',
        queryParameters: params,
      );
      return parseRequestList(
        res.data,
        'requests',
      ).map(RequestModel.fromJson).toList(growable: false);
    });

final providerMyProposalsProvider = FutureProvider<List<ProposalModel>>((
  ref,
) async {
  final res = await ApiClient.dio.get(
    '/proposals',
    queryParameters: {'limit': 50},
  );
  return parseRequestList(res.data, 'proposals')
      .map(ProposalModel.fromJson)
      .where((p) => p.status == 'ENVIADA' || p.status == 'CONTRAPROPOSTA')
      .toList(growable: false);
});

class ProviderRequestsScreen extends ConsumerStatefulWidget {
  const ProviderRequestsScreen({super.key});

  @override
  ConsumerState<ProviderRequestsScreen> createState() =>
      _ProviderRequestsScreenState();
}

class _ProviderRequestsScreenState
    extends ConsumerState<ProviderRequestsScreen> {
  static const _urgencyOptions = <(String, String)>[
    ('', 'Todas'),
    ('ALTA', 'Urgente'),
    ('MEDIA', 'Média'),
    ('BAIXA', 'Baixa'),
  ];
  late final ValueNotifier<int> _tab;
  late final ValueNotifier<String> _urgenciaFilter;

  @override
  void initState() {
    super.initState();
    _tab = ValueNotifier(0);
    _urgenciaFilter = ValueNotifier('');
  }

  @override
  void dispose() {
    _tab.dispose();
    _urgenciaFilter.dispose();
    super.dispose();
  }

  void _selectTab(int index) {
    if (_tab.value != index) _tab.value = index;
  }

  Future<void> _openFilters() async {
    final selected = await showOptionFilterSheet(
      context: context,
      sectionLabel: 'URGÊNCIA',
      selected: _urgenciaFilter.value,
      options: _urgencyOptions,
    );
    if (!mounted || selected == null) return;
    if (_urgenciaFilter.value != selected) _urgenciaFilter.value = selected;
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
                      'Solicitações',
                      style: TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                  ValueListenableBuilder<String>(
                    valueListenable: _urgenciaFilter,
                    builder: (context, urgency, _) => BotaoFiltroRedondo(
                      ativo: urgency.isNotEmpty,
                      tooltip: 'Filtrar solicitações',
                      onPressed: _openFilters,
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 4),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Consumer(
                  builder: (context, ref, _) {
                    final propostas =
                        ref
                            .watch(providerMyProposalsProvider)
                            .valueOrNull
                            ?.length ??
                        0;
                    return ValueListenableBuilder<int>(
                      valueListenable: _tab,
                      builder: (context, tab, _) => PilulasFiltro<int>(
                        opcoes: [
                          (0, 'Disponíveis'),
                          (
                            1,
                            propostas > 0
                                ? 'Minhas propostas ($propostas)'
                                : 'Minhas propostas',
                          ),
                        ],
                        selecionada: tab,
                        onSelecionar: _selectTab,
                      ),
                    );
                  },
                ),
              ),
            ),
            Expanded(
              child: ValueListenableBuilder<int>(
                valueListenable: _tab,
                builder: (context, tab, _) {
                  if (tab == 1) return const _MyProposalsPane();
                  return ValueListenableBuilder<String>(
                    valueListenable: _urgenciaFilter,
                    builder: (context, urgency, _) => _AvailableRequestsPane(
                      urgency: urgency,
                      onClear: () {
                        if (_urgenciaFilter.value.isNotEmpty) {
                          _urgenciaFilter.value = '';
                        }
                      },
                    ),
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

class _AvailableRequestsPane extends ConsumerWidget {
  final String urgency;
  final VoidCallback onClear;

  const _AvailableRequestsPane({required this.urgency, required this.onClear});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final requestsAsync = ref.watch(providerAvailableRequestsProvider(urgency));
    return requestsAsync.when(
      loading: () => const _ProviderRequestsSkeleton(),
      error: (error, _) => Center(
        child: ErrorState(
          subtitle: 'Não conseguimos carregar as solicitações disponíveis.',
          errorCode: _providerRequestsErrorCode(error),
          onRetry: () =>
              ref.invalidate(providerAvailableRequestsProvider(urgency)),
        ),
      ),
      data: (requests) {
        if (requests.isEmpty) {
          return EmptyState(
            type: EmptyStateType.proposals,
            title: 'Nenhuma solicitação disponível',
            subtitle: urgency.isEmpty
                ? 'Não há solicitações abertas no momento. Verifique mais tarde.'
                : 'Nenhuma solicitação com essa urgência. Tente outro filtro.',
            buttonLabel: urgency.isNotEmpty ? 'Ver todas' : null,
            onButton: urgency.isNotEmpty ? onClear : null,
          );
        }
        return RefreshIndicator(
          color: AppColors.primary,
          onRefresh: () =>
              ref.refresh(providerAvailableRequestsProvider(urgency).future),
          child: _ListaPorDia(
            grupos: agruparPorDia(requests, (r) => r.criadoEm),
            chave: (r) => r.id,
            card: (r) => _cardDisponivel(context, r),
          ),
        );
      },
    );
  }
}

class _MyProposalsPane extends ConsumerWidget {
  const _MyProposalsPane();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final proposalsAsync = ref.watch(providerMyProposalsProvider);
    return proposalsAsync.when(
      loading: () => const _ProviderRequestsSkeleton(),
      error: (error, _) => Center(
        child: ErrorState(
          subtitle: 'Não conseguimos carregar suas propostas.',
          errorCode: _providerRequestsErrorCode(error),
          onRetry: () => ref.invalidate(providerMyProposalsProvider),
        ),
      ),
      data: (proposals) {
        if (proposals.isEmpty) {
          return const EmptyState(
            type: EmptyStateType.proposals,
            title: 'Nenhuma proposta enviada',
            subtitle:
                'As propostas que você enviar e estiverem aguardando resposta do cliente aparecem aqui.',
          );
        }
        return RefreshIndicator(
          color: AppColors.primary,
          onRefresh: () => ref.refresh(providerMyProposalsProvider.future),
          child: _ListaPorDia(
            grupos: agruparPorDia(proposals, (p) => p.criadoEm),
            chave: (p) => p.id,
            card: (p) => _cardProposta(context, p),
          ),
        );
      },
    );
  }
}

class _ProviderRequestsSkeleton extends StatelessWidget {
  const _ProviderRequestsSkeleton();

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.all(16),
      itemCount: 5,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (_, _) => const _RequestCardSkeleton(),
    );
  }
}

String _providerRequestsErrorCode(Object error) {
  final text = error.toString().toUpperCase();
  if (text.contains('401')) return 'UNAUTHORIZED_401';
  if (text.contains('403')) return 'FORBIDDEN_403';
  if (text.contains('TIMEOUT')) return 'NETWORK_TIMEOUT_408';
  return 'REQUESTS_LOAD_ERROR';
}

// ── Section tab ───────────────────────────────────────────────────────────────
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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              SkeletonBox(width: 60, height: 22, borderRadius: 6),
              SizedBox(width: 8),
              SkeletonBox(width: 80, height: 22, borderRadius: 6),
            ],
          ),
          const SizedBox(height: 10),
          const SkeletonBox(width: double.infinity, height: 16),
          const SizedBox(height: 6),
          const SkeletonBox(width: 200, height: 14),
          const SizedBox(height: 12),
          const Row(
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

/// Lista com cabeçalho "Dom, 11/10/2026" por dia.
class _ListaPorDia<T> extends StatelessWidget {
  const _ListaPorDia({
    required this.grupos,
    required this.chave,
    required this.card,
  });

  final List<GrupoDoDia<T>> grupos;
  final String Function(T) chave;
  final Widget Function(T) card;

  @override
  Widget build(BuildContext context) {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 96),
      children: [
        for (final grupo in grupos) ...[
          CabecalhoDia(grupo.rotulo),
          for (final item in grupo.itens)
            Padding(
              key: ValueKey(chave(item)),
              padding: const EdgeInsets.only(bottom: 12),
              child: card(item),
            ),
        ],
      ],
    );
  }
}

Widget _cardDisponivel(BuildContext context, RequestModel request) {
  void abrir() =>
      context.push('/provider/requests/${Uri.encodeComponent(request.id)}');
  final local = [
    request.enderecoBairro,
    request.enderecoCidade,
  ].whereType<String>().where((t) => t.trim().isNotEmpty).join(' · ');
  return CardSolicitacao(
    icone: iconeDaCategoria(request.categoriaNome ?? ''),
    titulo: request.titulo.isEmpty ? 'Solicitação sem título' : request.titulo,
    status: StatusVisual(
      request.criadoEm == null
          ? (request.clienteNome ?? 'Cliente')
          : '${request.clienteNome ?? 'Cliente'} · ${AppFormatters.timeAgo(request.criadoEm!)}',
      AppColors.textSecondary,
      WorkinIcons.usuario,
    ),
    descricao: request.descricao.isEmpty ? null : request.descricao,
    local: local.isEmpty ? null : local,
    urgencia: request.urgencia,
    onTap: abrir,
    acoes: [
      AcaoCard('Ver detalhes', abrir),
      AcaoCard('Enviar proposta', abrir),
    ],
  );
}

Widget _cardProposta(BuildContext context, ProposalModel proposal) {
  final contraproposta = proposal.status == 'CONTRAPROPOSTA';
  void negociar() => context.push(
    '/proposals/${proposal.id}/negotiate?title=${Uri.encodeComponent(proposal.solicitacaoTitulo ?? 'Negociação')}&role=provider',
  );
  void detalhes() => context.push(
    '/provider/requests/${Uri.encodeComponent(proposal.solicitacaoId)}',
  );
  return CardSolicitacao(
    icone: WorkinIcons.propostas,
    titulo: proposal.solicitacaoTitulo ?? 'Solicitação',
    status: contraproposta
        ? const StatusVisual(
            'Contraproposta do cliente',
            AppColors.warning,
            WorkinIcons.conversa,
          )
        : const StatusVisual(
            'Aguardando resposta do cliente',
            AppColors.info,
            WorkinIcons.ampulheta,
          ),
    descricao:
        '${AppFormatters.currency(proposal.valor)} · prazo ${proposal.prazoLabel}'
        '${proposal.clienteNome == null ? '' : ' · ${proposal.clienteNome}'}',
    urgencia: proposal.solicitacaoUrgencia,
    onTap: negociar,
    acoes: [
      AcaoCard('Ver detalhes', detalhes),
      AcaoCard('Abrir negociação', negociar),
    ],
  );
}
