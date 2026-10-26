import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/network/api_client.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/solicitante_info.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/error_state.dart';
import '../../../core/widgets/option_filter_sheet.dart';
import '../../../core/widgets/skeleton.dart';
import '../../../core/widgets/status_chip.dart';
import '../../profile/local_cadastro.dart';
import '../../profile/screens/addresses_screen.dart';
import '../../proposals/models/proposal_model.dart';
import '../filtro_solicitacoes.dart';
import '../models/request_model.dart';
import '../services/request_response_parser.dart';
import '../widgets/pedidos_filtro_sheet.dart';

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
      backgroundColor: AppColors.background,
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
      body: ref.watch(localCadastroProvider).when(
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
            children: [
              ColoredBox(
                color: AppColors.surface,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                  child: ValueListenableBuilder<int>(
                    valueListenable: _tab,
                    builder: (context, tab, _) {
                      return Row(
                        children: [
                          Expanded(
                            child: _SectionTab(
                              label: 'Disponíveis',
                              selected: tab == 0,
                              onTap: () => _selectTab(0),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: _ProposalsTab(
                              selected: tab == 1,
                              onTap: () => _selectTab(1),
                            ),
                          ),
                          const SizedBox(width: 8),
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
                              return FilterTuneButton(
                                active: ativo,
                                tooltip: 'Filtrar solicitações',
                                onPressed: _openFilters,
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
    );
  }
}

class _ProposalsTab extends ConsumerWidget {
  final bool selected;
  final VoidCallback onTap;

  const _ProposalsTab({required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final count =
        ref.watch(providerMyProposalsProvider).valueOrNull?.length ?? 0;
    return _SectionTab(
      label: 'Minhas propostas',
      badge: count > 0 ? '$count' : null,
      selected: selected,
      onTap: onTap,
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
          child: ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: requests.length,
            separatorBuilder: (_, _) => const SizedBox(height: 10),
            itemBuilder: (_, index) => _RequestCard(request: requests[index]),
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
          child: ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: proposals.length,
            separatorBuilder: (_, _) => const SizedBox(height: 10),
            itemBuilder: (_, index) =>
                _MyProposalCard(proposal: proposals[index]),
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
class _SectionTab extends StatelessWidget {
  final String label;
  final String? badge;
  final bool selected;
  final VoidCallback onTap;

  const _SectionTab({
    required this.label,
    this.badge,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: selected ? AppColors.dark : AppColors.background,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              label,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: selected ? Colors.white : AppColors.textSecondary,
              ),
            ),
            if (badge != null) ...[
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: selected
                      ? AppColors.primary
                      : AppColors.primary.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  badge!,
                  style: TextStyle(
                    fontSize: 11,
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

// ── Request card ───────────────────────────────────────────────────────────────
class _RequestCard extends StatelessWidget {
  final RequestModel request;

  const _RequestCard({required this.request});

  @override
  Widget build(BuildContext context) {
    final nomeSolicitante = request.clienteNome ?? 'Cliente';

    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: () => context.push(
          '/provider/requests/${Uri.encodeComponent(request.id)}',
        ),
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
                  UrgencyChip(urgency: request.urgencia),
                  if (request.categoriaNome != null) ...[
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.background,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        request.categoriaNome!,
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ),
                  ],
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
                request.titulo,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  height: 1.25,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                request.descricao,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 13,
                  color: AppColors.textSecondary,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: SolicitanteInfo(
                      name: nomeSolicitante,
                      photoUrl: request.clienteFoto,
                    ),
                  ),
                  if (request.localResumo != null) ...[
                    const SizedBox(width: 10),
                    const Icon(
                      Icons.location_on_outlined,
                      size: 14,
                      color: AppColors.textTertiary,
                    ),
                    const SizedBox(width: 2),
                    Flexible(
                      child: Text(
                        request.localResumo!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ),
                  ],
                  if (request.criadoEm != null)
                    Padding(
                      padding: const EdgeInsets.only(left: 10),
                      child: Text(
                        AppFormatters.timeAgo(request.criadoEm!),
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
    );
  }
}

// ── My proposal card ─────────────────────────────────────────────────────────
class _MyProposalCard extends StatelessWidget {
  final ProposalModel proposal;

  const _MyProposalCard({required this.proposal});

  @override
  Widget build(BuildContext context) {
    final isCounter = proposal.status == 'CONTRAPROPOSTA';
    final nomeSolicitante = proposal.clienteNome ?? 'Cliente';
    final statusLabel = isCounter
        ? 'Contraproposta do cliente'
        : 'Aguardando resposta do cliente';
    final statusColor = isCounter ? AppColors.warning : AppColors.info;

    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: () => context.push(
          '/proposals/${proposal.id}/negotiate?title=${Uri.encodeComponent(proposal.solicitacaoTitulo ?? 'Negociação')}&role=provider',
        ),
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: statusColor.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      statusLabel,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: statusColor,
                      ),
                    ),
                  ),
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
                proposal.solicitacaoTitulo ?? 'Solicitação',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  height: 1.25,
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: SolicitanteInfo(
                      name: nomeSolicitante,
                      photoUrl: proposal.clienteFoto,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    'Prazo: ${proposal.prazoLabel}',
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                'R\$ ${proposal.valor.toStringAsFixed(2)}',
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: AppColors.primary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Skeleton ───────────────────────────────────────────────────────────────────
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
