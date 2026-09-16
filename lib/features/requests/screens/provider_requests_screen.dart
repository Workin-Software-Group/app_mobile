import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/network/api_client.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/app_avatar.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/error_state.dart';
import '../../../core/widgets/skeleton.dart';
import '../../../core/widgets/status_chip.dart';
import '../../proposals/models/proposal_model.dart';
import '../models/request_model.dart';
import '../services/request_response_parser.dart';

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
  String _urgenciaFilter = '';
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    final requestsAsync = ref.watch(
      providerAvailableRequestsProvider(_urgenciaFilter),
    );
    final myProposalsAsync = ref.watch(providerMyProposalsProvider);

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
      body: Column(
        children: [
          // ── Tab selector ──────────────────────────────────
          Container(
            color: AppColors.surface,
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
            child: Row(
              children: [
                Expanded(
                  child: _SectionTab(
                    label: 'Disponíveis',
                    selected: _tab == 0,
                    onTap: () => setState(() => _tab = 0),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _SectionTab(
                    label: 'Minhas propostas',
                    badge: (myProposalsAsync.valueOrNull?.length ?? 0) > 0
                        ? '${myProposalsAsync.valueOrNull!.length}'
                        : null,
                    selected: _tab == 1,
                    onTap: () => setState(() => _tab = 1),
                  ),
                ),
              ],
            ),
          ),

          if (_tab == 0)
            // ── Filter chips ──────────────────────────────────
            Container(
              color: AppColors.surface,
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                child: Row(
                  children: [
                    _UrgencyFilter(
                      label: 'Todas',
                      selected: _urgenciaFilter.isEmpty,
                      onTap: () => setState(() => _urgenciaFilter = ''),
                    ),
                    const SizedBox(width: 8),
                    _UrgencyFilter(
                      label: 'Urgente',
                      color: AppColors.error,
                      selected: _urgenciaFilter == 'ALTA',
                      onTap: () => setState(() => _urgenciaFilter = 'ALTA'),
                    ),
                    const SizedBox(width: 8),
                    _UrgencyFilter(
                      label: 'Média',
                      color: AppColors.warning,
                      selected: _urgenciaFilter == 'MEDIA',
                      onTap: () => setState(() => _urgenciaFilter = 'MEDIA'),
                    ),
                    const SizedBox(width: 8),
                    _UrgencyFilter(
                      label: 'Baixa',
                      color: AppColors.success,
                      selected: _urgenciaFilter == 'BAIXA',
                      onTap: () => setState(() => _urgenciaFilter = 'BAIXA'),
                    ),
                  ],
                ),
              ),
            ),
          const Divider(height: 1),

          // ── List ─────────────────────────────────────────
          Expanded(
            child: _tab == 0
                ? requestsAsync.when(
                    loading: () => ListView.separated(
                      padding: const EdgeInsets.all(16),
                      itemCount: 5,
                      separatorBuilder: (_, _) => const SizedBox(height: 10),
                      itemBuilder: (_, _) => const _RequestCardSkeleton(),
                    ),
                    error: (e, _) => Center(
                      child: ErrorState(
                        subtitle:
                            'Não conseguimos carregar as solicitações disponíveis.',
                        errorCode: _errorCode(e),
                        onRetry: () => ref.invalidate(
                          providerAvailableRequestsProvider(_urgenciaFilter),
                        ),
                        onSupport: () {},
                      ),
                    ),
                    data: (requests) {
                      if (requests.isEmpty) {
                        return EmptyState(
                          type: EmptyStateType.proposals,
                          title: 'Nenhuma solicitação disponível',
                          subtitle: _urgenciaFilter.isEmpty
                              ? 'Não há solicitações abertas no momento. Verifique mais tarde.'
                              : 'Nenhuma solicitação com essa urgência. Tente outro filtro.',
                          buttonLabel: _urgenciaFilter.isNotEmpty
                              ? 'Ver todas'
                              : null,
                          onButton: _urgenciaFilter.isNotEmpty
                              ? () => setState(() => _urgenciaFilter = '')
                              : null,
                        );
                      }
                      return RefreshIndicator(
                        color: AppColors.primary,
                        onRefresh: () => ref.refresh(
                          providerAvailableRequestsProvider(
                            _urgenciaFilter,
                          ).future,
                        ),
                        child: ListView.separated(
                          padding: const EdgeInsets.all(16),
                          itemCount: requests.length,
                          separatorBuilder: (_, _) =>
                              const SizedBox(height: 10),
                          itemBuilder: (_, i) =>
                              _RequestCard(request: requests[i]),
                        ),
                      );
                    },
                  )
                : myProposalsAsync.when(
                    loading: () => ListView.separated(
                      padding: const EdgeInsets.all(16),
                      itemCount: 5,
                      separatorBuilder: (_, _) => const SizedBox(height: 10),
                      itemBuilder: (_, _) => const _RequestCardSkeleton(),
                    ),
                    error: (e, _) => Center(
                      child: ErrorState(
                        subtitle: 'Não conseguimos carregar suas propostas.',
                        errorCode: _errorCode(e),
                        onRetry: () =>
                            ref.invalidate(providerMyProposalsProvider),
                        onSupport: () {},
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
                        onRefresh: () =>
                            ref.refresh(providerMyProposalsProvider.future),
                        child: ListView.separated(
                          padding: const EdgeInsets.all(16),
                          itemCount: proposals.length,
                          separatorBuilder: (_, _) =>
                              const SizedBox(height: 10),
                          itemBuilder: (_, i) =>
                              _MyProposalCard(proposal: proposals[i]),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  String _errorCode(Object e) {
    final s = e.toString().toUpperCase();
    if (s.contains('401')) return 'UNAUTHORIZED_401';
    if (s.contains('403')) return 'FORBIDDEN_403';
    if (s.contains('TIMEOUT')) return 'NETWORK_TIMEOUT_408';
    return 'REQUESTS_LOAD_ERROR';
  }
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

// ── Filter chip ────────────────────────────────────────────────────────────────
class _UrgencyFilter extends StatelessWidget {
  final String label;
  final Color? color;
  final bool selected;
  final VoidCallback onTap;

  const _UrgencyFilter({
    required this.label,
    this.color,
    required this.selected,
    required this.onTap,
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
                  AppAvatar(
                    name: nomeSolicitante,
                    imageUrl: request.clienteFoto,
                    radius: 15,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'SOLICITANTE',
                          style: TextStyle(
                            fontSize: 9,
                            letterSpacing: 0.2,
                            color: AppColors.textTertiary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          nomeSolicitante,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.textSecondary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (request.enderecoBairro != null) ...[
                    const SizedBox(width: 10),
                    const Icon(
                      Icons.location_on_outlined,
                      size: 14,
                      color: AppColors.textTertiary,
                    ),
                    const SizedBox(width: 2),
                    Flexible(
                      child: Text(
                        request.enderecoBairro!,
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
                  AppAvatar(
                    name: nomeSolicitante,
                    imageUrl: proposal.clienteFoto,
                    radius: 14,
                  ),
                  const SizedBox(width: 7),
                  Expanded(
                    child: Text(
                      nomeSolicitante,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                        fontWeight: FontWeight.w600,
                      ),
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
