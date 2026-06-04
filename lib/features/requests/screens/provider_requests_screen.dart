import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/network/api_client.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/error_state.dart';
import '../../../core/widgets/skeleton.dart';
import '../../../core/widgets/status_chip.dart';
import '../models/request_model.dart';

final providerAvailableRequestsProvider =
    FutureProvider.family<List<RequestModel>, String>((ref, urgenciaFilter) async {
  final params = <String, dynamic>{'limit': 50};
  if (urgenciaFilter.isNotEmpty) params['urgencia'] = urgenciaFilter;
  final res = await ApiClient.dio.get('/requests/available', queryParameters: params);
  final data = res.data['data'] ?? res.data;
  final list = data is Map ? data['requests'] ?? data['data'] ?? [] : data;
  return (list as List<dynamic>)
      .map((e) => RequestModel.fromJson(e as Map<String, dynamic>))
      .toList();
});

class ProviderRequestsScreen extends ConsumerStatefulWidget {
  const ProviderRequestsScreen({super.key});

  @override
  ConsumerState<ProviderRequestsScreen> createState() => _ProviderRequestsScreenState();
}

class _ProviderRequestsScreenState extends ConsumerState<ProviderRequestsScreen> {
  String _urgenciaFilter = '';

  @override
  Widget build(BuildContext context) {
    final requestsAsync = ref.watch(providerAvailableRequestsProvider(_urgenciaFilter));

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
          // ── Filter chips ──────────────────────────────────
          Container(
            color: AppColors.surface,
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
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
            child: requestsAsync.when(
              loading: () => ListView.separated(
                padding: const EdgeInsets.all(16),
                itemCount: 5,
                separatorBuilder: (_, _) => const SizedBox(height: 10),
                itemBuilder: (_, _) => const _RequestCardSkeleton(),
              ),
              error: (e, _) => Center(
                child: ErrorState(
                  subtitle: 'Não conseguimos carregar as solicitações disponíveis.',
                  errorCode: _errorCode(e),
                  onRetry: () =>
                      ref.invalidate(providerAvailableRequestsProvider(_urgenciaFilter)),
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
                    buttonLabel: _urgenciaFilter.isNotEmpty ? 'Ver todas' : null,
                    onButton: _urgenciaFilter.isNotEmpty
                        ? () => setState(() => _urgenciaFilter = '')
                        : null,
                  );
                }
                return RefreshIndicator(
                  color: AppColors.primary,
                  onRefresh: () =>
                      ref.refresh(providerAvailableRequestsProvider(_urgenciaFilter).future),
                  child: ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: requests.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (_, i) => _RequestCard(request: requests[i]),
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
    final firstName = (request.clienteNome ?? 'Cliente').split(' ').first;

    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: () => context.push('/provider/requests/${request.id}'),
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
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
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
                  const Icon(Icons.chevron_right_rounded,
                      color: AppColors.textTertiary, size: 20),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                request.titulo,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                    fontSize: 15, fontWeight: FontWeight.w700, height: 1.25),
              ),
              const SizedBox(height: 6),
              Text(
                request.descricao,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                    fontSize: 13, color: AppColors.textSecondary, height: 1.4),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  const Icon(Icons.person_outline_rounded,
                      size: 14, color: AppColors.textTertiary),
                  const SizedBox(width: 4),
                  Text(
                    firstName,
                    style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                        fontWeight: FontWeight.w500),
                  ),
                  if (request.enderecoBairro != null) ...[
                    const SizedBox(width: 10),
                    const Icon(Icons.location_on_outlined,
                        size: 14, color: AppColors.textTertiary),
                    const SizedBox(width: 2),
                    Expanded(
                      child: Text(
                        request.enderecoBairro!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontSize: 12, color: AppColors.textSecondary),
                      ),
                    ),
                  ] else
                    const Spacer(),
                  if (request.criadoEm != null)
                    Text(
                      AppFormatters.timeAgo(request.criadoEm!),
                      style: const TextStyle(
                          fontSize: 11, color: AppColors.textTertiary),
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
          const Row(children: [
            SkeletonBox(width: 60, height: 22, borderRadius: 6),
            SizedBox(width: 8),
            SkeletonBox(width: 80, height: 22, borderRadius: 6),
          ]),
          const SizedBox(height: 10),
          const SkeletonBox(width: double.infinity, height: 16),
          const SizedBox(height: 6),
          const SkeletonBox(width: 200, height: 14),
          const SizedBox(height: 12),
          const Row(children: [
            SkeletonBox(width: 80, height: 12),
            SizedBox(width: 10),
            SkeletonBox(width: 100, height: 12),
          ]),
        ],
      ),
    );
  }
}
