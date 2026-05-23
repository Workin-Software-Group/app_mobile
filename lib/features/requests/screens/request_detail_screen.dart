import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/network/api_client.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/status_chip.dart';
import '../../proposals/models/proposal_model.dart';
import '../models/request_model.dart';

final requestDetailProvider = FutureProvider.family<RequestModel, String>((
  ref,
  id,
) async {
  final res = await ApiClient.dio.get('/requests/$id');
  final data = res.data['data'] ?? res.data;
  return RequestModel.fromJson(data['request'] ?? data);
});

final requestProposalsProvider =
    FutureProvider.family<List<ProposalModel>, String>((ref, requestId) async {
      final res = await ApiClient.dio.get(
        '/proposals',
        queryParameters: {'solicitacao_id': requestId, 'limit': 50},
      );
      final data = res.data['data'] ?? res.data;
      final list = data is Map ? data['proposals'] ?? data['data'] ?? [] : data;
      return (list as List<dynamic>)
          .map((e) => ProposalModel.fromJson(e as Map<String, dynamic>))
          .toList();
    });

class RequestDetailScreen extends ConsumerWidget {
  final String requestId;

  const RequestDetailScreen({super.key, required this.requestId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final requestAsync = ref.watch(requestDetailProvider(requestId));

    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        leading: BackButton(onPressed: () => context.pop()),
        title: const Text(
          'Solicitacao criada',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
        ),
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(height: 1),
        ),
      ),
      body: requestAsync.when(
        loading: () => const Center(
          child: CircularProgressIndicator(color: AppColors.primary),
        ),
        error: (e, _) => _RequestError(
          message: e.toString(),
          onRetry: () => ref.invalidate(requestDetailProvider(requestId)),
        ),
        data: (request) => _RequestDetailBody(request: request),
      ),
    );
  }
}

class _RequestDetailBody extends ConsumerStatefulWidget {
  final RequestModel request;

  const _RequestDetailBody({required this.request});

  @override
  ConsumerState<_RequestDetailBody> createState() => _RequestDetailBodyState();
}

class _RequestDetailBodyState extends ConsumerState<_RequestDetailBody> {
  bool _isCancelling = false;

  Future<void> _cancel() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Cancelar solicitacao?'),
        content: const Text(
          'Prestadores nao poderao mais enviar propostas para este pedido.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Voltar'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Cancelar solicitacao'),
          ),
        ],
      ),
    );
    if (ok != true) return;

    setState(() => _isCancelling = true);
    try {
      await ApiClient.dio.patch('/requests/${widget.request.id}/cancel');
      ref.invalidate(requestDetailProvider(widget.request.id));
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Solicitacao cancelada')));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.toString()),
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
    final canCancel =
        request.status == 'ABERTA' || request.status == 'EM_NEGOCIACAO';
    final proposalsAsync = ref.watch(requestProposalsProvider(request.id));

    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Row(
                children: [
                  StatusChip(status: request.status),
                  const SizedBox(width: 8),
                  UrgencyChip(urgency: request.urgencia),
                ],
              ),
              const SizedBox(height: 18),
              _FlowTracker(status: request.status),
              const SizedBox(height: 18),
              Text(
                request.titulo,
                style: const TextStyle(
                  fontSize: 24,
                  height: 1.15,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                request.descricao,
                style: const TextStyle(
                  fontSize: 14,
                  height: 1.5,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 22),
              _InfoCard(
                children: [
                  _InfoRow(
                    icon: Icons.category_outlined,
                    label: 'Categoria',
                    value: request.categoriaNome ?? 'Categoria selecionada',
                  ),
                  _InfoRow(
                    icon: Icons.location_on_outlined,
                    label: 'Endereco',
                    value: request.enderecoLabel ?? 'Endereco selecionado',
                  ),
                  if (request.criadoEm != null)
                    _InfoRow(
                      icon: Icons.schedule_outlined,
                      label: 'Criada em',
                      value: AppFormatters.dateTime(request.criadoEm!),
                    ),
                ],
              ),
              const SizedBox(height: 18),
              _NextStepPanel(status: request.status),
              const SizedBox(height: 18),
              _ProposalsSection(
                request: request,
                proposalsAsync: proposalsAsync,
                onRefresh: () =>
                    ref.invalidate(requestProposalsProvider(request.id)),
              ),
            ],
          ),
        ),
        Container(
          padding: EdgeInsets.fromLTRB(
            20,
            14,
            20,
            MediaQuery.of(context).padding.bottom + 14,
          ),
          decoration: const BoxDecoration(
            color: AppColors.surface,
            border: Border(top: BorderSide(color: AppColors.border)),
          ),
          child: Row(
            children: [
              if (canCancel) ...[
                Expanded(
                  child: OutlinedButton(
                    onPressed: _isCancelling ? null : _cancel,
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: _isCancelling
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Text('Cancelar'),
                  ),
                ),
                const SizedBox(width: 10),
              ],
              Expanded(
                flex: 2,
                child: ElevatedButton(
                  onPressed: () => context.go('/client/orders'),
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Text(
                    'Acompanhar OS',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _FlowTracker extends StatelessWidget {
  final String status;

  const _FlowTracker({required this.status});

  int get _activeStep => switch (status) {
    'FECHADA' => 2,
    'CANCELADA' => 0,
    'EM_NEGOCIACAO' => 1,
    _ => 0,
  };

  @override
  Widget build(BuildContext context) {
    const steps = [
      ('Solicitacao', Icons.edit_note_rounded),
      ('Propostas', Icons.handshake_outlined),
      ('OS', Icons.receipt_long_rounded),
    ];

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          for (var i = 0; i < steps.length; i++) ...[
            Expanded(
              child: _StepItem(
                label: steps[i].$1,
                icon: steps[i].$2,
                isActive: i <= _activeStep,
              ),
            ),
            if (i < steps.length - 1)
              Container(
                width: 22,
                height: 2,
                color: i < _activeStep ? AppColors.primary : AppColors.border,
              ),
          ],
        ],
      ),
    );
  }
}

class _StepItem extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool isActive;

  const _StepItem({
    required this.label,
    required this.icon,
    required this.isActive,
  });

  @override
  Widget build(BuildContext context) {
    final color = isActive ? AppColors.primary : AppColors.textTertiary;
    return Column(
      children: [
        Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: isActive
                ? AppColors.primary.withValues(alpha: 0.14)
                : AppColors.surfaceVariant,
          ),
          child: Icon(icon, size: 20, color: color),
        ),
        const SizedBox(height: 6),
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: color,
          ),
        ),
      ],
    );
  }
}

class _NextStepPanel extends StatelessWidget {
  final String status;

  const _NextStepPanel({required this.status});

  @override
  Widget build(BuildContext context) {
    final (title, body, icon) = switch (status) {
      'EM_NEGOCIACAO' => (
        'Compare as propostas',
        'Veja valor, prazo e mensagem do prestador. Ao aceitar, a solicitacao vira uma ordem de servico.',
        Icons.handshake_outlined,
      ),
      'FECHADA' => (
        'Ordem de servico criada',
        'A proposta foi aceita. Agora acompanhe pagamento, agendamento e execucao pela area de OS.',
        Icons.receipt_long_rounded,
      ),
      'CANCELADA' => (
        'Solicitacao cancelada',
        'Essa solicitacao nao recebe mais propostas. Voce pode criar outra quando quiser.',
        Icons.cancel_outlined,
      ),
      _ => (
        'Aguardando propostas',
        'Sua solicitacao esta publicada. Quando um prestador responder, as propostas aparecem aqui.',
        Icons.hourglass_top_rounded,
      ),
    };

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.primaryLight.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.25)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: AppColors.primary),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  body,
                  style: const TextStyle(
                    fontSize: 13,
                    height: 1.4,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ProposalsSection extends StatelessWidget {
  final RequestModel request;
  final AsyncValue<List<ProposalModel>> proposalsAsync;
  final VoidCallback onRefresh;

  const _ProposalsSection({
    required this.request,
    required this.proposalsAsync,
    required this.onRefresh,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Expanded(
              child: Text(
                'Propostas recebidas',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
              ),
            ),
            IconButton(
              onPressed: onRefresh,
              icon: const Icon(Icons.refresh_rounded),
              tooltip: 'Atualizar',
            ),
          ],
        ),
        const SizedBox(height: 8),
        proposalsAsync.when(
          loading: () => const _ProposalLoadingCard(),
          error: (error, stackTrace) => _ProposalInfoCard(
            icon: Icons.wifi_off_rounded,
            title: 'Nao foi possivel carregar propostas',
            body: 'Toque em atualizar para tentar novamente.',
          ),
          data: (proposals) {
            if (proposals.isEmpty) {
              return const _ProposalInfoCard(
                icon: Icons.inbox_outlined,
                title: 'Nenhuma proposta ainda',
                body:
                    'Assim que algum prestador enviar uma proposta, ela aparece nesta tela para voce negociar.',
              );
            }

            return Column(
              children: proposals
                  .map(
                    (proposal) => Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: _ProposalCard(
                        proposal: proposal,
                        requestTitle: request.titulo,
                      ),
                    ),
                  )
                  .toList(),
            );
          },
        ),
      ],
    );
  }
}

class _ProposalCard extends StatelessWidget {
  final ProposalModel proposal;
  final String requestTitle;

  const _ProposalCard({required this.proposal, required this.requestTitle});

  @override
  Widget build(BuildContext context) {
    final providerName = proposal.prestadorNome ?? 'Prestador';
    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: () => context.push(
          '/proposals/${proposal.id}/negotiate?title=${Uri.encodeComponent(requestTitle)}',
        ),
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      providerName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  StatusChip(status: proposal.status),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  _ProposalMetric(
                    icon: Icons.payments_outlined,
                    label: 'Valor',
                    value: AppFormatters.currency(proposal.valor),
                  ),
                  const SizedBox(width: 10),
                  _ProposalMetric(
                    icon: Icons.event_available_outlined,
                    label: 'Prazo',
                    value: proposal.prazoLabel,
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                proposal.mensagem,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 13,
                  height: 1.35,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 10),
              const Row(
                children: [
                  Text(
                    'Negociar ou aceitar',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: AppColors.primary,
                    ),
                  ),
                  SizedBox(width: 4),
                  Icon(
                    Icons.arrow_forward_rounded,
                    size: 16,
                    color: AppColors.primary,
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

class _ProposalMetric extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _ProposalMetric({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: AppColors.background,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          children: [
            Icon(icon, size: 18, color: AppColors.textSecondary),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: const TextStyle(
                      fontSize: 10,
                      color: AppColors.textTertiary,
                    ),
                  ),
                  Text(
                    value,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProposalInfoCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String body;

  const _ProposalInfoCard({
    required this.icon,
    required this.title,
    required this.body,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: AppColors.textSecondary),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  body,
                  style: const TextStyle(
                    fontSize: 13,
                    height: 1.4,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ProposalLoadingCard extends StatelessWidget {
  const _ProposalLoadingCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 116,
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: const Center(
        child: CircularProgressIndicator(color: AppColors.primary),
      ),
    );
  }
}

class _InfoCard extends StatelessWidget {
  final List<Widget> children;

  const _InfoCard({required this.children});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(children: children),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Icon(icon, size: 20, color: AppColors.textSecondary),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.textTertiary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _RequestError extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const _RequestError({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.error_outline_rounded,
              color: AppColors.error,
              size: 40,
            ),
            const SizedBox(height: 12),
            const Text(
              'Nao foi possivel abrir a solicitacao',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 6),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: onRetry,
              child: const Text('Tentar novamente'),
            ),
          ],
        ),
      ),
    );
  }
}
