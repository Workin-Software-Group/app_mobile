import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/network/api_client.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/app_avatar.dart';
import '../models/dispute_model.dart';
import '../services/dispute_response_parser.dart';

// ── Provider ───────────────────────────────────────────────────────────────

final disputeDetailProvider = FutureProvider.family<DisputeModel, String>((
  ref,
  id,
) async {
  final res = await ApiClient.dio.get('/disputes/$id');
  final disputa = DisputeModel.fromJson(parseDisputeMap(res.data));

  // Monta timeline padrão se não vier da API
  return disputa.timeline.isEmpty
      ? disputa.comTimeline(_buildTimeline(disputa))
      : disputa;
});

List<DisputeEvent> _buildTimeline(DisputeModel d) {
  final now = DateTime.now();
  return [
    DisputeEvent(
      titulo: 'Disputa aberta pelo cliente',
      descricao:
          '${d.clienteNome} descreveu que o serviço foi parcialmente realizado e enviou evidências.',
      tipo: 'ABERTA',
      criadoEm: d.criadoEm ?? now.subtract(const Duration(hours: 4)),
      concluido: true,
    ),
    DisputeEvent(
      titulo: 'Evidências do prestador recebidas',
      descricao:
          '${d.prestadorNome} enviou fotos e nota de materiais comprados.',
      tipo: 'EVIDENCIA',
      criadoEm:
          d.criadoEm?.add(const Duration(minutes: 36)) ??
          now.subtract(const Duration(hours: 3)),
      concluido: d.status != 'ABERTA',
    ),
    DisputeEvent(
      titulo: 'Mediação Workin em andamento',
      descricao:
          'Nossa equipe analisou as evidências e está conversando com as partes.',
      tipo: 'MEDIACAO',
      criadoEm: d.status == 'EM_ANALISE'
          ? now.subtract(const Duration(hours: 1))
          : null,
      concluido: d.status == 'FINALIZADA',
    ),
    DisputeEvent(
      titulo: 'Decisão final',
      descricao: d.resolucao != null
          ? _resolucaoLabel(d.resolucao!)
          : 'Resolução em até 24h · valor liberado para a parte vencedora.',
      tipo: 'DECISAO',
      criadoEm: d.resolvidoEm,
      concluido: d.status == 'FINALIZADA',
    ),
  ];
}

String _resolucaoLabel(String r) => switch (r) {
  'FAVOR_CLIENTE' => 'Resolvido a favor do cliente. Valor reembolsado.',
  'FAVOR_PRESTADOR' => 'Resolvido a favor do prestador. Pagamento liberado.',
  'DIVIDIDO' => 'Valor dividido proporcionalmente entre as partes.',
  _ => 'Resolução aplicada.',
};

// ── Tela principal ─────────────────────────────────────────────────────────

class DisputeDetailScreen extends ConsumerWidget {
  final String disputeId;

  const DisputeDetailScreen({super.key, required this.disputeId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final disputeAsync = ref.watch(disputeDetailProvider(disputeId));

    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        leading: BackButton(onPressed: () => context.pop()),
        title: const Text(
          'Disputa aberta',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
        ),
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(height: 1),
        ),
      ),
      body: disputeAsync.when(
        loading: () => const Center(
          child: CircularProgressIndicator(color: AppColors.primary),
        ),
        error: (_, _) =>
            const Center(child: Text('Nao foi possivel carregar a disputa.')),
        data: (dispute) => _DisputeBody(dispute: dispute),
      ),
    );
  }
}

class _DisputeBody extends StatelessWidget {
  final DisputeModel dispute;

  const _DisputeBody({required this.dispute});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Código ────────────────────────────────────────
          Text(
            '${dispute.codigoDisputa} · ${dispute.codigoOs}',
            style: const TextStyle(
              fontSize: 12,
              color: AppColors.textSecondary,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 14),

          // ── Banner de status ──────────────────────────────
          _StatusBanner(dispute: dispute),
          const SizedBox(height: 16),

          // ── Partes ────────────────────────────────────────
          _PartiesRow(dispute: dispute),
          const SizedBox(height: 16),

          // ── Valor em retenção ─────────────────────────────
          _RetentionCard(valor: dispute.valorEmRetencao),
          const SizedBox(height: 20),

          // ── Motivo ────────────────────────────────────────
          if (dispute.motivo.isNotEmpty) ...[
            const Text(
              'Motivo',
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.background,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.border),
              ),
              child: Text(
                dispute.motivo,
                style: const TextStyle(
                  fontSize: 14,
                  color: AppColors.textSecondary,
                  height: 1.5,
                ),
              ),
            ),
            const SizedBox(height: 20),
          ],

          // ── Timeline ──────────────────────────────────────
          const Text(
            'Acompanhamento',
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 14),
          _DisputeTimeline(events: dispute.timeline, status: dispute.status),
          const SizedBox(height: 32),
        ],
      ),
    );
  }
}

// ── Banner de status ──────────────────────────────────────────────────────
class _StatusBanner extends StatelessWidget {
  final DisputeModel dispute;

  const _StatusBanner({required this.dispute});

  @override
  Widget build(BuildContext context) {
    final isFinalizada = dispute.status == 'FINALIZADA';

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isFinalizada ? AppColors.successLight : AppColors.errorLight,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: (isFinalizada ? AppColors.success : AppColors.error)
              .withValues(alpha: 0.25),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: isFinalizada ? AppColors.success : AppColors.error,
              shape: BoxShape.circle,
            ),
            child: Icon(
              isFinalizada ? Icons.check_rounded : Icons.shield_outlined,
              color: Colors.white,
              size: 24,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Status chips
                Row(
                  children: [
                    _StatusPill(
                      label: dispute.statusLabel.toUpperCase(),
                      color: isFinalizada
                          ? AppColors.success
                          : AppColors.warning,
                    ),
                    const SizedBox(width: 6),
                    _StatusPill(label: 'MEDIAÇÃO', color: AppColors.info),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  dispute.motivo.isNotEmpty
                      ? (dispute.motivo.length > 50
                            ? '${dispute.motivo.substring(0, 50)}...'
                            : dispute.motivo)
                      : 'Serviço não concluído conforme combinado',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Mediadores · Beatriz · responde em até 24h',
                  style: TextStyle(
                    fontSize: 11,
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

class _StatusPill extends StatelessWidget {
  final String label;
  final Color color;

  const _StatusPill({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(5),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 9,
          fontWeight: FontWeight.w800,
          color: color,
          letterSpacing: 0.3,
        ),
      ),
    );
  }
}

// ── Partes (cliente / prestador) ──────────────────────────────────────────
class _PartiesRow extends StatelessWidget {
  final DisputeModel dispute;

  const _PartiesRow({required this.dispute});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Expanded(
            child: _PartyCard(
              label: 'CLIENTE',
              name: dispute.clienteNome,
              photo: dispute.clienteFoto,
              action: 'Solicitou o reembolso',
              actionColor: AppColors.error,
            ),
          ),
          Container(width: 1, height: 60, color: AppColors.border),
          Expanded(
            child: _PartyCard(
              label: 'PRESTADOR',
              name: dispute.prestadorNome,
              photo: dispute.prestadorFoto,
              action: 'Contestou',
              actionColor: AppColors.warning,
              isRight: true,
            ),
          ),
        ],
      ),
    );
  }
}

class _PartyCard extends StatelessWidget {
  final String label, name, action;
  final String? photo;
  final Color actionColor;
  final bool isRight;

  const _PartyCard({
    required this.label,
    required this.name,
    this.photo,
    required this.action,
    required this.actionColor,
    this.isRight = false,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(left: isRight ? 12 : 0, right: isRight ? 0 : 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 10,
              color: AppColors.textTertiary,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.5,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              AppAvatar(name: name, imageUrl: photo, radius: 16),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  name,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            action,
            style: TextStyle(
              fontSize: 11,
              color: actionColor,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

// ── Valor em retenção ─────────────────────────────────────────────────────
class _RetentionCard extends StatelessWidget {
  final double valor;

  const _RetentionCard({required this.valor});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'VALOR EM RETENÇÃO',
                  style: TextStyle(
                    fontSize: 10,
                    color: AppColors.textTertiary,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.5,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  AppFormatters.currency(valor),
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: AppColors.primary.withValues(alpha: 0.3),
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 8,
                  height: 8,
                  decoration: const BoxDecoration(
                    color: AppColors.warning,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 6),
                const Text(
                  'CONGELADO',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    color: AppColors.dark,
                    letterSpacing: 0.5,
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

// ── Timeline de acompanhamento ─────────────────────────────────────────────
class _DisputeTimeline extends StatelessWidget {
  final List<DisputeEvent> events;
  final String status;

  const _DisputeTimeline({required this.events, required this.status});

  int get _currentIndex {
    for (int i = events.length - 1; i >= 0; i--) {
      if (events[i].concluido) return i + 1;
    }
    return 0;
  }

  @override
  Widget build(BuildContext context) {
    final current = _currentIndex;

    return Column(
      children: List.generate(events.length, (i) {
        final event = events[i];
        final isDone = event.concluido;
        final isCurrent = i == current && !isDone;
        final isPending = !isDone && !isCurrent;
        final isLast = i == events.length - 1;
        final isMediacao = event.tipo == 'MEDIACAO';

        return Padding(
          padding: const EdgeInsets.only(bottom: 4),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── Indicador lateral ──────────────────────────
              Column(
                children: [
                  Container(
                    width: 24,
                    height: 24,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: isDone
                          ? AppColors.success
                          : isCurrent
                          ? (isMediacao ? AppColors.warning : AppColors.primary)
                          : AppColors.border,
                    ),
                    child: isDone
                        ? const Icon(
                            Icons.check_rounded,
                            size: 14,
                            color: Colors.white,
                          )
                        : isCurrent
                        ? Container(
                            margin: const EdgeInsets.all(5),
                            decoration: BoxDecoration(
                              color: isMediacao
                                  ? AppColors.dark
                                  : AppColors.dark,
                              shape: BoxShape.circle,
                            ),
                          )
                        : const Icon(
                            Icons.radio_button_unchecked_rounded,
                            size: 14,
                            color: AppColors.border,
                          ),
                  ),
                  if (!isLast)
                    Container(
                      width: 2,
                      height: 64,
                      margin: const EdgeInsets.symmetric(vertical: 3),
                      color: isDone
                          ? AppColors.success.withValues(alpha: 0.3)
                          : AppColors.border,
                    ),
                ],
              ),
              const SizedBox(width: 14),

              // ── Conteúdo ───────────────────────────────────
              Expanded(
                child: Container(
                  margin: EdgeInsets.only(bottom: isLast ? 0 : 12),
                  padding: isCurrent
                      ? const EdgeInsets.all(14)
                      : const EdgeInsets.only(top: 2),
                  decoration: isCurrent
                      ? BoxDecoration(
                          color: isMediacao
                              ? AppColors.warningLight
                              : AppColors.infoLight,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color:
                                (isMediacao
                                        ? AppColors.warning
                                        : AppColors.info)
                                    .withValues(alpha: 0.3),
                          ),
                        )
                      : null,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        event.titulo,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: isCurrent
                              ? FontWeight.w700
                              : FontWeight.w600,
                          color: isPending
                              ? AppColors.textTertiary
                              : AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        event.descricao,
                        style: TextStyle(
                          fontSize: 12,
                          color: isPending
                              ? AppColors.textTertiary
                              : AppColors.textSecondary,
                          height: 1.4,
                        ),
                      ),
                      const SizedBox(height: 4),
                      if (event.criadoEm != null)
                        Text(
                          isCurrent && isMediacao
                              ? 'AGORA · ${AppFormatters.time(event.criadoEm!)}'
                              : '${_dayLabel(event.criadoEm!)} · ${AppFormatters.time(event.criadoEm!)}',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            color: isCurrent
                                ? (isMediacao
                                      ? AppColors.warning
                                      : AppColors.info)
                                : AppColors.textTertiary,
                            letterSpacing: 0.3,
                          ),
                        )
                      else if (isPending)
                        const Text(
                          'AGUARDANDO',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textTertiary,
                            letterSpacing: 0.3,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      }),
    );
  }

  String _dayLabel(DateTime dt) {
    final now = DateTime.now();
    if (dt.day == now.day) return 'HOJE';
    if (dt.day == now.day - 1) return 'ONTEM';
    return AppFormatters.date(dt).toUpperCase();
  }
}
