import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/network/api_client.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/error_state.dart';
import '../../../core/utils/categoria_icone.dart';
import '../../../core/widgets/skeleton.dart';
import '../../../core/widgets/workin_icon.dart';
import '../../profile/local_cadastro.dart';
import '../../profile/screens/addresses_screen.dart';
import '../../proposals/models/proposal_model.dart';
import '../widgets/data_atendimento_badge.dart';
import '../filtro_solicitacoes.dart';
import '../models/request_model.dart';
import '../services/request_response_parser.dart';
import '../utils/agrupar_por_dia.dart';
import '../widgets/pedidos_filtro_sheet.dart';
import '../widgets/solicitacoes_widgets.dart';

final providerAvailableRequestsProvider =
    FutureProvider.family<List<RequestModel>, FiltroSolicitacoes>((
      ref,
      filtro,
    ) async {
      if (filtro.estado.isEmpty) return const [];
      final params = <String, dynamic>{
        'limit': 50,
        'estado': filtro.estado,
        if (filtro.urgencia.isNotEmpty) 'urgencia': filtro.urgencia,
        if (filtro.cidade.isNotEmpty) 'cidade': filtro.cidade,
      };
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
  late final ValueNotifier<int> _tab;
  late final ValueNotifier<String> _urgenciaFilter;
  late final ValueNotifier<String> _estado;
  late final ValueNotifier<String> _cidade;
  String? _estadoPadrao;
  String? _cidadeDoCadastro;

  @override
  void initState() {
    super.initState();
    _tab = ValueNotifier(0);
    _urgenciaFilter = ValueNotifier('');
    _estado = ValueNotifier('');
    _cidade = ValueNotifier('');
  }

  @override
  void dispose() {
    _tab.dispose();
    _urgenciaFilter.dispose();
    _estado.dispose();
    _cidade.dispose();
    super.dispose();
  }

  void _selectTab(int index) {
    if (_tab.value != index) _tab.value = index;
  }

  void _aplicarCadastro(LocalCadastro local) {
    _estadoPadrao ??= local.estado;
    _cidadeDoCadastro ??= local.cidade;
    if (_estado.value.isEmpty) _estado.value = local.estado;
  }

  Future<void> _openFilters() async {
    final estadoPadrao = _estadoPadrao;
    if (estadoPadrao == null) return;
    final atual = FiltroSolicitacoes(
      urgencia: _urgenciaFilter.value,
      estado: _estado.value,
      cidade: _cidade.value,
    );
    final selecionado = await showPedidosFiltroSheet(
      context: context,
      atual: atual,
      estadoPadrao: estadoPadrao,
      cidadeDoCadastro: _cidadeDoCadastro,
    );
    if (!mounted || selecionado == null) return;
    _urgenciaFilter.value = selecionado.urgencia;
    _estado.value = selecionado.estado;
    _cidade.value = selecionado.cidade;
  }

  void _limparFiltros() {
    _urgenciaFilter.value = '';
    _cidade.value = '';
    final padrao = _estadoPadrao;
    if (padrao != null) _estado.value = padrao;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surface,
      body: SafeArea(
        bottom: false,
        child: ref
            .watch(localCadastroProvider)
            .when(
              loading: () => const Center(
                child: CircularProgressIndicator(color: AppColors.primary),
              ),
              error: (error, _) => Center(
                child: ErrorState(
                  subtitle: 'Não conseguimos carregar sua localização.',
                  errorCode: _providerRequestsErrorCode(error),
                  onRetry: () => ref.invalidate(addressesProvider),
                ),
              ),
              data: (local) {
                if (local == null) {
                  return EmptyState(
                    type: EmptyStateType.proposals,
                    title: 'Complete seu endereço',
                    subtitle:
                        'As solicitações aparecem só no estado do seu cadastro.',
                    buttonLabel: 'Cadastrar endereço',
                    onButton: () => context.push('/profile/addresses'),
                  );
                }
                _aplicarCadastro(local);
                final estadoPadrao = _estadoPadrao ?? local.estado;
                return Column(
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
                          ListenableBuilder(
                            listenable: Listenable.merge([
                              _urgenciaFilter,
                              _estado,
                              _cidade,
                            ]),
                            builder: (context, _) {
                              final ativo = FiltroSolicitacoes(
                                urgencia: _urgenciaFilter.value,
                                estado: _estado.value,
                                cidade: _cidade.value,
                              ).restringe(estadoPadrao);
                              return BotaoFiltroRedondo(
                                ativo: ativo,
                                tooltip: 'Filtrar solicitações',
                                onPressed: _openFilters,
                              );
                            },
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
                          return ListenableBuilder(
                            listenable: Listenable.merge([
                              _urgenciaFilter,
                              _estado,
                              _cidade,
                            ]),
                            builder: (context, _) => _AvailableRequestsPane(
                              filtro: FiltroSolicitacoes(
                                urgencia: _urgenciaFilter.value,
                                estado: _estado.value,
                                cidade: _cidade.value,
                              ),
                              estadoPadrao: estadoPadrao,
                              onClear: _limparFiltros,
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                );
              },
            ),
      ),
    );
  }
}

class _AvailableRequestsPane extends ConsumerWidget {
  final FiltroSolicitacoes filtro;
  final String estadoPadrao;
  final VoidCallback onClear;

  const _AvailableRequestsPane({
    required this.filtro,
    required this.estadoPadrao,
    required this.onClear,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final requestsAsync = ref.watch(providerAvailableRequestsProvider(filtro));
    final restringe = filtro.restringe(estadoPadrao);
    return requestsAsync.when(
      loading: () => const _ProviderRequestsSkeleton(),
      error: (error, _) => Center(
        child: ErrorState(
          subtitle: 'Não conseguimos carregar as solicitações disponíveis.',
          errorCode: _providerRequestsErrorCode(error),
          onRetry: () =>
              ref.invalidate(providerAvailableRequestsProvider(filtro)),
        ),
      ),
      data: (requests) {
        if (requests.isEmpty) {
          return EmptyState(
            type: EmptyStateType.proposals,
            title: 'Nenhuma solicitação disponível',
            subtitle: restringe
                ? 'Nenhuma solicitação com esses filtros. Tente outro estado ou cidade.'
                : 'Não há solicitações abertas em $estadoPadrao no momento.',
            buttonLabel: restringe ? 'Limpar filtros' : null,
            onButton: restringe ? onClear : null,
          );
        }
        return RefreshIndicator(
          color: AppColors.primary,
          onRefresh: () =>
              ref.refresh(providerAvailableRequestsProvider(filtro).future),
          child: _ListaPorDia(
            grupos: agruparPorDia(
              requests,
              (r) => r.dataAtendimento ?? r.criadoEm,
            ),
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
            corTextoAviso,
            WorkinIcons.conversa,
          )
        : const StatusVisual(
            'Aguardando resposta do cliente',
            corTextoInfo,
            WorkinIcons.ampulheta,
          ),
    descricao:
        '${AppFormatters.currency(proposal.valor)} · prazo ${proposal.prazoLabel}'
        '${proposal.clienteNome == null ? '' : ' · ${proposal.clienteNome}'}',
    urgencia: proposal.solicitacaoUrgencia,
    destaque: switch (proposal.dataAtendimento) {
      final data? => DataAtendimentoBadge(
        data: data,
        hora: proposal.horaAtendimento,
        compacto: true,
      ),
      null => null,
    },
    onTap: negociar,
    acoes: [
      AcaoCard('Ver detalhes', detalhes),
      AcaoCard('Abrir negociação', negociar),
    ],
  );
}
