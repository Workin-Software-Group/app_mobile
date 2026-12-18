import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/network/api_client.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/navegacao.dart';
import '../../../core/widgets/status_chip.dart';
import '../../proposals/models/proposal_model.dart';
import '../../schedule/providers/schedule_provider.dart';
import '../widgets/data_atendimento_badge.dart';
import '../models/request_model.dart';
import '../services/request_response_parser.dart';
import '../widgets/fotos_solicitacao.dart';
import '../../../core/widgets/workin_icon.dart';

final requestDetailProvider = FutureProvider.family<RequestModel, String>((
  ref,
  id,
) async {
  final res = await ApiClient.dio.get('/requests/${Uri.encodeComponent(id)}');
  return RequestModel.fromJson(parseRequestMap(res.data));
});

final requestProposalsProvider =
    FutureProvider.family<List<ProposalModel>, String>((ref, requestId) async {
      final res = await ApiClient.dio.get(
        '/proposals',
        queryParameters: {'solicitacao_id': requestId, 'limit': 50},
      );
      return parseRequestList(
        res.data,
        'proposals',
      ).map(ProposalModel.fromJson).toList(growable: false);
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
        leading: BackButton(
          onPressed: () => voltar(context, fallback: '/client/requests'),
        ),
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
        error: (_, _) => _RequestError(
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
      await ApiClient.dio.patch(
        '/requests/${Uri.encodeComponent(widget.request.id)}/cancel',
      );
      ref.invalidate(requestDetailProvider(widget.request.id));
      ref.invalidate(clientRequestedEventsProvider);
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Solicitacao cancelada')));
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Nao foi possivel cancelar a solicitacao.'),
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
              if (request.dataAtendimento case final data?) ...[
                Align(
                  alignment: Alignment.centerLeft,
                  child: DataAtendimentoBadge(
                    data: data,
                    hora: request.horaAtendimento,
                  ),
                ),
                const SizedBox(height: 10),
              ],
              Text(
                request.descricao,
                style: const TextStyle(
                  fontSize: 14,
                  height: 1.5,
                  color: AppColors.textSecondary,
                ),
              ),
              FotosSolicitacao(fotos: request.fotos),
              const SizedBox(height: 22),
              _InfoCard(
                children: [
                  _InfoRow(
                    icon: WorkinIcons.categoria,
                    label: 'Categoria',
                    value: request.categoriaNome ?? 'Categoria selecionada',
                  ),
                  _InfoRow(
                    icon: WorkinIcons.localizacao,
                    label: 'Endereco',
                    value: request.enderecoLabel ?? 'Endereco selecionado',
                  ),
                  if (request.criadoEm != null)
                    _InfoRow(
                      icon: WorkinIcons.relogio,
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
                  onPressed: request.status == 'FECHADA'
                      ? () => context.go('/client/orders')
                      : null,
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
      ('Solicitacao', WorkinIcons.anotacao),
      ('Propostas', WorkinIcons.acordo),
      ('OS', WorkinIcons.recibo),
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
  final WorkinIcons icon;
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
          child: WorkinIcon(icon, size: 20, color: color),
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
        WorkinIcons.acordo,
      ),
      'FECHADA' => (
        'Ordem de servico criada',
        'A proposta foi aceita. Agora acompanhe pagamento, agendamento e execucao pela area de OS.',
        WorkinIcons.recibo,
      ),
      'CANCELADA' => (
        'Solicitacao cancelada',
        'Essa solicitacao nao recebe mais propostas. Voce pode criar outra quando quiser.',
        WorkinIcons.cancelado,
      ),
      _ => (
        'Aguardando propostas',
        'Sua solicitacao esta publicada. Quando um prestador responder, as propostas aparecem aqui.',
        WorkinIcons.ampulheta,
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
          WorkinIcon(icon, color: AppColors.primary),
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
              icon: const WorkinIcon(WorkinIcons.atualizar),
              tooltip: 'Atualizar',
            ),
          ],
        ),
        const SizedBox(height: 8),
        proposalsAsync.when(
          loading: () => const _ProposalLoadingCard(),
          error: (error, stackTrace) => _ProposalInfoCard(
            icon: WorkinIcons.semConexao,
            title: 'Nao foi possivel carregar propostas',
            body: 'Toque em atualizar para tentar novamente.',
          ),
          data: (proposals) {
            if (proposals.isEmpty) {
              return const _ProposalInfoCard(
                icon: WorkinIcons.propostas,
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
    final negociavel =
        proposal.status == 'ENVIADA' || proposal.status == 'CONTRAPROPOSTA';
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
                    icon: WorkinIcons.dinheiro,
                    label: 'Valor',
                    value: AppFormatters.currency(proposal.valor),
                  ),
                  const SizedBox(width: 10),
                  _ProposalMetric(
                    icon: WorkinIcons.agendaConfirmada,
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
              Row(
                children: [
                  Text(
                    negociavel ? 'Negociar ou aceitar' : 'Ver histórico',
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: AppColors.primary,
                    ),
                  ),
                  const SizedBox(width: 4),
                  const WorkinIcon(
                    WorkinIcons.avancar,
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
  final WorkinIcons icon;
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
            WorkinIcon(icon, size: 18, color: AppColors.textSecondary),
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
  final WorkinIcons icon;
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
          WorkinIcon(icon, color: AppColors.textSecondary),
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
  final WorkinIcons icon;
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
          WorkinIcon(icon, size: 20, color: AppColors.textSecondary),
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
  final VoidCallback onRetry;

  const _RequestError({required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const WorkinIcon(
              WorkinIcons.erro,
              color: AppColors.error,
              size: 40,
            ),
            const SizedBox(height: 12),
            const Text(
              'Nao foi possivel abrir a solicitacao',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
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
