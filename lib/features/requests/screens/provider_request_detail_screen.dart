// ignore_for_file: curly_braces_in_flow_control_structures

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/network/api_client.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/navegacao.dart';
import '../../../core/utils/kyc_guard.dart';
import '../../../core/widgets/solicitante_info.dart';
import '../../../core/widgets/status_chip.dart';
import '../models/request_model.dart';
import '../services/request_response_parser.dart';
import '../services/request_schedule_check.dart';
import '../widgets/data_atendimento_badge.dart';
import '../widgets/fotos_solicitacao.dart';
import '../../../core/widgets/voice_input_button.dart';
import '../../../core/widgets/workin_icon.dart';

final _providerRequestDetailProvider =
    FutureProvider.family<RequestModel, String>((ref, id) async {
      final res = await ApiClient.dio.get(
        '/requests/${Uri.encodeComponent(id)}',
      );
      return RequestModel.fromJson(parseRequestMap(res.data));
    });

class ProviderRequestDetailScreen extends ConsumerWidget {
  final String requestId;

  const ProviderRequestDetailScreen({super.key, required this.requestId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final requestAsync = ref.watch(_providerRequestDetailProvider(requestId));

    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        leading: BackButton(
          onPressed: () => voltar(context, fallback: '/provider/requests'),
        ),
        title: const Text(
          'Detalhes da solicitação',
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
        error: (e, _) => Center(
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
                  'Não foi possível carregar a solicitação',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: () =>
                      ref.invalidate(_providerRequestDetailProvider(requestId)),
                  child: const Text('Tentar novamente'),
                ),
              ],
            ),
          ),
        ),
        data: (request) => _DetailBody(request: request),
      ),
    );
  }
}

class _DetailBody extends StatelessWidget {
  final RequestModel request;

  const _DetailBody({required this.request});

  @override
  Widget build(BuildContext context) {
    final nomeSolicitante = request.clienteNome ?? 'Cliente';

    return Column(
      children: [
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ── Status + urgência ──────────────────────
                Row(
                  children: [
                    StatusChip(status: request.status),
                    const SizedBox(width: 8),
                    UrgencyChip(urgency: request.urgencia),
                  ],
                ),
                const SizedBox(height: 16),

                // ── Título ────────────────────────────────
                Text(
                  request.titulo,
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    height: 1.2,
                    letterSpacing: -0.3,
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

                // ── Descrição ─────────────────────────────
                Text(
                  request.descricao,
                  style: const TextStyle(
                    fontSize: 14,
                    height: 1.55,
                    color: AppColors.textSecondary,
                  ),
                ),
                FotosSolicitacao(fotos: request.fotos),
                const SizedBox(height: 20),

                _RequesterCard(
                  name: nomeSolicitante,
                  photo: request.clienteFoto,
                ),
                const SizedBox(height: 16),

                // ── Info card ─────────────────────────────
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.background,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Column(
                    children: [
                      if (request.categoriaNome != null)
                        _InfoRow(
                          icon: WorkinIcons.categoria,
                          label: 'Categoria',
                          value: request.categoriaNome!,
                        ),
                      if (request.localResumo != null)
                        _InfoRow(
                          icon: WorkinIcons.localizacao,
                          label: 'Localização',
                          value: request.localResumo!,
                        ),
                      if (request.criadoEm != null)
                        _InfoRow(
                          icon: WorkinIcons.relogio,
                          label: 'Publicada',
                          value: AppFormatters.dateTime(request.criadoEm!),
                          isLast: true,
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),

                // ── Aviso KYC (soft) ──────────────────────
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.primaryLight,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: AppColors.primary.withValues(alpha: 0.2),
                    ),
                  ),
                  child: const Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      WorkinIcon(
                        WorkinIcons.info,
                        color: AppColors.primary,
                        size: 18,
                      ),
                      SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Sua verificação KYC precisa estar aprovada para enviar propostas e receber pagamentos.',
                          style: TextStyle(
                            fontSize: 12,
                            height: 1.4,
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),

        // ── Botão de proposta ─────────────────────────────
        if (request.status == 'ABERTA' || request.status == 'EM_NEGOCIACAO')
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
            child: SizedBox(
              width: double.infinity,
              child: request.minhaPropostaId != null
                  ? ElevatedButton.icon(
                      onPressed: () => context.push(
                        '/proposals/${request.minhaPropostaId}/negotiate'
                        '?title=${Uri.encodeComponent(request.titulo)}&role=provider',
                      ),
                      icon: const WorkinIcon(WorkinIcons.mostrar, size: 18),
                      label: const Text(
                        'Ver minha proposta',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    )
                  : ElevatedButton.icon(
                      onPressed: () => _showProposalSheet(context, request),
                      icon: const WorkinIcon(WorkinIcons.enviar, size: 18),
                      label: const Text(
                        'Enviar proposta',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    ),
            ),
          ),
      ],
    );
  }

  void _showProposalSheet(BuildContext context, RequestModel request) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _ProposalSheet(request: request),
    );
  }
}

// ── Info row ───────────────────────────────────────────────────────────────
class _RequesterCard extends StatelessWidget {
  final String name;
  final String? photo;

  const _RequesterCard({required this.name, this.photo});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: SolicitanteInfo(
        name: name,
        photoUrl: photo,
        radius: SolicitanteAvatarSize.md,
        nameStyle: const TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w700,
          color: AppColors.textPrimary,
        ),
      ),
    );
  }
}

// ── Info row ──────────────────────────────────────────────
class _InfoRow extends StatelessWidget {
  final WorkinIcons icon;
  final String label;
  final String value;
  final bool isLast;

  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
    this.isLast = false,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: isLast ? 0 : 12),
      child: Row(
        children: [
          WorkinIcon(icon, size: 18, color: AppColors.textSecondary),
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
                    fontWeight: FontWeight.w600,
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

// ── Proposal bottom sheet ──────────────────────────────────────────────────
class _ProposalSheet extends ConsumerStatefulWidget {
  final RequestModel request;

  const _ProposalSheet({required this.request});

  @override
  ConsumerState<_ProposalSheet> createState() => _ProposalSheetState();
}

class _ProposalSheetState extends ConsumerState<_ProposalSheet> {
  final _formKey = GlobalKey<FormState>();
  final _valorCtrl = TextEditingController();
  final _mensagemCtrl = TextEditingController();
  int _prazoDias = 1;
  bool _submitting = false;

  static const _prazos = [
    (0, 'Hoje'),
    (1, 'Amanhã'),
    (3, 'Em 3 dias'),
    (7, 'Em 1 semana'),
    (14, 'Em 2 semanas'),
  ];

  @override
  void dispose() {
    _valorCtrl.dispose();
    _mensagemCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_submitting) return;
    if (widget.request.dataAtendimento != null &&
        ref
                .read(requestScheduleCheckProvider(widget.request.id))
                .valueOrNull
                ?.disponivel !=
            true) {
      return;
    }
    if (!_formKey.currentState!.validate()) return;
    setState(() => _submitting = true);
    try {
      final res = await ApiClient.dio.post(
        '/proposals',
        data: {
          'solicitacao_id': widget.request.id,
          'valor': double.parse(_valorCtrl.text.replaceAll(',', '.')),
          'prazo_dias': _prazoDias,
          'mensagem': _mensagemCtrl.text.trim(),
        },
      );
      final proposalId =
          res.data['data']?['id']?.toString() ?? res.data['id']?.toString();
      ref.invalidate(_providerRequestDetailProvider(widget.request.id));
      if (mounted) {
        final router = GoRouter.of(context);
        final messenger = ScaffoldMessenger.of(context);
        Navigator.of(context).pop();
        if (proposalId != null) {
          router.push(
            '/proposals/$proposalId/negotiate?title=${Uri.encodeComponent(widget.request.titulo)}&role=provider',
          );
        } else {
          messenger.showSnackBar(
            const SnackBar(content: Text('Proposta enviada com sucesso!')),
          );
        }
      }
    } on DioException catch (e) {
      final erro = ApiException.fromDio(e);
      if (isKycRequiredError(erro)) {
        if (mounted) await showKycRequiredDialog(context);
      } else if (mounted) {
        if (widget.request.dataAtendimento != null) {
          ref.invalidate(requestScheduleCheckProvider(widget.request.id));
        }
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(erro.message),
            backgroundColor: AppColors.error,
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Não foi possível enviar a proposta.')),
        );
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.of(context).viewInsets.bottom;
    final data = widget.request.dataAtendimento;
    final checkProvider = requestScheduleCheckProvider(widget.request.id);
    final statusAgenda = data == null ? null : ref.watch(checkProvider);
    final podeEnviar =
        data == null ||
        (statusAgenda?.isLoading == false &&
            statusAgenda?.hasError == false &&
            statusAgenda?.valueOrNull?.disponivel == true);

    return Container(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(20, 20, 20, bottom + 20),
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Handle
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.border,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),

              const Text(
                'Enviar proposta',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
              ),
              Text(
                widget.request.titulo,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 13,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 20),
              if (data != null && statusAgenda != null) ...[
                DataAtendimentoBadge(
                  data: data,
                  hora: widget.request.horaAtendimento,
                ),
                const SizedBox(height: 6),
                Semantics(
                  liveRegion: true,
                  child: statusAgenda.when(
                    skipLoadingOnRefresh: false,
                    loading: () => const Text('Verificando disponibilidade…'),
                    error: (_, _) => TextButton(
                      onPressed: () => ref.invalidate(checkProvider),
                      child: const Text('Tentar verificar a agenda novamente'),
                    ),
                    data: (status) => Text(
                      status.disponivel
                          ? 'Disponibilidade verificada para esta solicitação.'
                          : status.mensagem ??
                                'Há um conflito na data solicitada.',
                      style: TextStyle(
                        color: status.disponivel
                            ? AppColors.success
                            : AppColors.error,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
                TextButton.icon(
                  onPressed: _submitting
                      ? null
                      : () async {
                          await context.push(
                            Uri(
                              path: '/provider/schedule',
                              queryParameters: {
                                'data': data.toIso8601String().split('T').first,
                              },
                            ).toString(),
                          );
                          if (mounted) ref.invalidate(checkProvider);
                        },
                  icon: const WorkinIcon(WorkinIcons.agenda, size: 18),
                  label: const Text('Ver dia na agenda'),
                ),
                const SizedBox(height: 4),
              ],

              // ── Valor ─────────────────────────────────────
              TextFormField(
                controller: _valorCtrl,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'[\d,.]')),
                ],
                decoration: InputDecoration(
                  labelText: 'Valor (R\$)',
                  prefixIcon: const WorkinIcon(WorkinIcons.dinheiro),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                validator: (v) {
                  if (v == null || v.trim().isEmpty) return 'Informe o valor';
                  final n = double.tryParse(v.replaceAll(',', '.'));
                  if (n == null || n <= 0) return 'Valor inválido';
                  return null;
                },
              ),
              const SizedBox(height: 14),

              // ── Prazo ─────────────────────────────────────
              if (data == null) ...[
                DropdownButtonFormField<int>(
                  initialValue: _prazoDias,
                  decoration: InputDecoration(
                    labelText: 'Prazo',
                    prefixIcon: const WorkinIcon(WorkinIcons.agenda),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  items: _prazos
                      .map(
                        (p) => DropdownMenuItem(value: p.$1, child: Text(p.$2)),
                      )
                      .toList(),
                  onChanged: (v) => setState(() => _prazoDias = v ?? 1),
                ),
                const SizedBox(height: 14),
              ],

              // ── Mensagem ──────────────────────────────────
              VoiceInputCorner(
                controller: _mensagemCtrl,
                maxLength: 500,
                child: TextFormField(
                  controller: _mensagemCtrl,
                  maxLines: 3,
                  maxLength: 500,
                  decoration: InputDecoration(
                    labelText: 'Mensagem para o cliente',
                    hintText:
                        'Explique como você pode ajudar, sua experiência...',
                    alignLabelWithHint: true,
                    counterText: '',
                    contentPadding: const EdgeInsets.fromLTRB(12, 16, 48, 12),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  validator: (v) {
                    if (v == null || v.trim().isEmpty) {
                      return 'Escreva uma mensagem para o cliente';
                    }
                    if (v.trim().length < 10) {
                      return 'Mensagem muito curta (mínimo 10 caracteres)';
                    }
                    return null;
                  },
                ),
              ),
              const SizedBox(height: 16),

              // ── Submit ────────────────────────────────────
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _submitting || !podeEnviar ? null : _submit,
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: _submitting
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: AppColors.dark,
                          ),
                        )
                      : const Text(
                          'Confirmar proposta',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
