import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/network/api_client.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/navegacao.dart';
import '../../../core/utils/kyc_guard.dart';
import '../../../core/widgets/app_avatar.dart';
import '../../orders/screens/orders_list_screen.dart';
import '../models/proposal_model.dart';
import '../services/proposal_response_parser.dart';
import '../../../core/widgets/workin_icon.dart';

final proposalHistoryProvider =
    FutureProvider.family<List<ProposalModel>, String>((ref, id) async {
      final safeId = Uri.encodeComponent(id);
      final res = await ApiClient.dio.get('/proposals/$safeId/history');
      return parseProposalList(
        res.data,
        'rounds',
      ).map(ProposalModel.fromJson).toList(growable: false);
    });

class NegotiationScreen extends ConsumerStatefulWidget {
  final String proposalId;
  final String requestTitle;
  final String? codigoOs;
  final String? prestadorNome;
  final bool isClient;

  const NegotiationScreen({
    super.key,
    required this.proposalId,
    required this.requestTitle,
    this.codigoOs,
    this.prestadorNome,
    this.isClient = true,
  });

  @override
  ConsumerState<NegotiationScreen> createState() => _NegotiationScreenState();
}

class _NegotiationScreenState extends ConsumerState<NegotiationScreen> {
  bool _showCounter = false;
  final _valorCtrl = TextEditingController();
  final _msgCtrl = TextEditingController();
  final _scrollCtrl = ScrollController();
  bool _isLoading = false;

  @override
  void dispose() {
    _valorCtrl.dispose();
    _msgCtrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  void _scrollBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollCtrl.hasClients) {
        _scrollCtrl.animateTo(
          _scrollCtrl.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _accept(String id, double valor) async {
    if (_isLoading) return;
    setState(() => _isLoading = true);
    try {
      final safeId = Uri.encodeComponent(id);
      final res = await ApiClient.dio.patch('/proposals/$safeId/accept');
      final data = parseProposalMap(res.data);
      final order = data['ordem_servico'] ?? data['order'];
      final orderId = order is Map ? order['id']?.toString().trim() : null;
      if (orderId == null || orderId.isEmpty) {
        throw const FormatException(
          'OS criada, mas sem identificador retornado',
        );
      }
      ref.invalidate(
        ordersProvider((
          isProvider: !widget.isClient,
          status:
              'AGUARDANDO_PAGAMENTO,PAGAMENTO_CONFIRMADO,AGENDADO,EM_ANDAMENTO,CONCLUIDO,EM_DISPUTA',
        )),
      );
      if (mounted) {
        if (widget.isClient) {
          // Vai para tela de pagamento com o valor
          final safeOrderId = Uri.encodeComponent(orderId);
          final query = Uri(
            queryParameters: {
              'valor': valor.toString(),
              'titulo': widget.requestTitle,
            },
          ).query;
          context.pushReplacement('/payment/$safeOrderId?$query');
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                'Proposta aceita! Aguardando pagamento do cliente.',
              ),
            ),
          );
          context.pop();
        }
      }
    } on DioException catch (e) {
      if (isKycRequiredError(ApiException.fromDio(e))) {
        if (mounted) await showKycRequiredDialog(context);
      } else if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Nao foi possivel aceitar a proposta.'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Nao foi possivel aceitar a proposta.'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _reject(String id) async {
    if (_isLoading) return;
    final ok = await _confirm(
      'Recusar proposta?',
      widget.isClient
          ? 'O prestador será notificado. Você poderá aceitar outras propostas.'
          : 'O cliente será notificado da recusa.',
    );
    if (!ok || !mounted) return;
    setState(() => _isLoading = true);
    try {
      await ApiClient.dio.patch('/proposals/${Uri.encodeComponent(id)}/reject');
      if (mounted) context.pop();
    } catch (_) {
      if (mounted) _showProposalActionError(context);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _sendCounter(String parentId) async {
    if (_isLoading) return;
    final valorText = _valorCtrl.text
        .replaceAll(',', '.')
        .replaceAll('R\$', '')
        .trim();
    final valor = double.tryParse(valorText);
    if (valor == null || valor <= 0) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Informe um valor válido')));
      return;
    }
    if (_msgCtrl.text.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Informe uma mensagem')));
      return;
    }
    setState(() => _isLoading = true);
    try {
      await ApiClient.dio.post(
        '/proposals/${Uri.encodeComponent(parentId)}/counter',
        data: {
          'valor': valor,
          'prazo_dias': 1,
          'mensagem': _msgCtrl.text.trim(),
        },
      );
      _valorCtrl.clear();
      _msgCtrl.clear();
      setState(() {
        _showCounter = false;
      });
      ref.invalidate(proposalHistoryProvider(widget.proposalId));
      _scrollBottom();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Nao foi possivel enviar a contraproposta.'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<bool> _confirm(String title, String body) async {
    return await showDialog<bool>(
          context: context,
          builder: (_) => AlertDialog(
            title: Text(
              title,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            content: Text(body),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Cancelar'),
              ),
              ElevatedButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text('Confirmar'),
              ),
            ],
          ),
        ) ??
        false;
  }

  @override
  Widget build(BuildContext context) {
    final historyAsync = ref.watch(proposalHistoryProvider(widget.proposalId));

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        leading: BackButton(
          onPressed: () => voltar(
            context,
            fallback: widget.isClient
                ? '/client/requests'
                : '/provider/requests',
          ),
        ),
        title: Column(
          children: [
            const Text(
              'Negociação',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
            ),
            Text(
              [
                if (widget.codigoOs != null) widget.codigoOs!,
                if (widget.prestadorNome != null) widget.prestadorNome!,
              ].join(' · '),
              style: const TextStyle(
                fontSize: 11,
                color: AppColors.textSecondary,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(height: 1),
        ),
      ),
      body: historyAsync.when(
        loading: () => const Center(
          child: CircularProgressIndicator(color: AppColors.primary),
        ),
        error: (_, _) => const Center(
          child: Text('Nao foi possivel carregar a negociacao.'),
        ),
        data: (rounds) {
          if (rounds.isEmpty) {
            return const Center(
              child: Text(
                'Nenhuma proposta encontrada',
                style: TextStyle(color: AppColors.textSecondary),
              ),
            );
          }
          final latest = rounds.last;
          final canRespond =
              latest.status == 'ENVIADA' || latest.status == 'CONTRAPROPOSTA';
          // Rodadas ímpares são enviadas pelo prestador (vez do cliente);
          // rodadas pares são contrapropostas do cliente (vez do prestador).
          final sentByProvider = latest.rodadaNegociacao.isOdd;
          final isMyTurn =
              canRespond &&
              (widget.isClient ? sentByProvider : !sentByProvider);

          _scrollBottom();

          return Column(
            children: [
              // ── Banner "Sua vez de responder" ───────────
              if (isMyTurn)
                _TurnBanner(
                  proposal: latest,
                  totalRounds: rounds.length,
                  isClient: widget.isClient,
                ),

              // ── Lista de propostas/contrapropostas ───────
              Expanded(
                child: ListView.builder(
                  controller: _scrollCtrl,
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                  itemCount: rounds.length,
                  itemBuilder: (_, i) {
                    final p = rounds[i];
                    // Rodadas ímpares são enviadas pelo prestador, pares pelo cliente.
                    final isProvider = p.rodadaNegociacao.isOdd;
                    final isLast = i == rounds.length - 1;
                    return _NegoBubble(
                      proposal: p,
                      isProvider: isProvider,
                      isLast: isLast,
                      roundNum: i + 1,
                    );
                  },
                ),
              ),

              // ── Painel inferior ──────────────────────────
              if (!_showCounter && isMyTurn)
                _ActionBar(
                  valor: latest.valor,
                  isLoading: _isLoading,
                  onAccept: () => _accept(latest.id, latest.valor),
                  onCounter: () => setState(() => _showCounter = true),
                  onReject: () => _reject(latest.id),
                ),
              if (_showCounter)
                _CounterSheet(
                  valorCtrl: _valorCtrl,
                  msgCtrl: _msgCtrl,
                  isLoading: _isLoading,
                  latestId: latest.id,
                  onSend: () => _sendCounter(latest.id),
                  onCancel: () => setState(() => _showCounter = false),
                ),
            ],
          );
        },
      ),
    );
  }
}

void _showProposalActionError(BuildContext context) {
  ScaffoldMessenger.of(context).showSnackBar(
    const SnackBar(
      content: Text('Nao foi possivel atualizar a proposta.'),
      backgroundColor: AppColors.error,
    ),
  );
}

// ── Banner "Sua vez de responder" ─────────────────────────────────────────
class _TurnBanner extends StatelessWidget {
  final ProposalModel proposal;
  final int totalRounds;
  final bool isClient;

  const _TurnBanner({
    required this.proposal,
    required this.totalRounds,
    required this.isClient,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.dark,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          // Contador de rodadas
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: AppColors.primary,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Center(
              child: Text(
                '$totalRounds/0',
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: AppColors.dark,
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Sua vez de responder',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                  ),
                ),
                Text(
                  isClient
                      ? 'O prestador enviou uma proposta há ${AppFormatters.timeAgo(proposal.criadoEm ?? DateTime.now())}'
                      : 'O cliente enviou uma contraproposta há ${AppFormatters.timeAgo(proposal.criadoEm ?? DateTime.now())}',
                  style: const TextStyle(color: Colors.white60, fontSize: 11),
                ),
              ],
            ),
          ),
          const WorkinIcon(WorkinIcons.raio, color: AppColors.primary, size: 20),
        ],
      ),
    );
  }
}

// ── Bolha de negociação ────────────────────────────────────────────────────
class _NegoBubble extends StatelessWidget {
  final ProposalModel proposal;
  final bool isProvider;
  final bool isLast;
  final int roundNum;

  const _NegoBubble({
    required this.proposal,
    required this.isProvider,
    required this.isLast,
    required this.roundNum,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Avatar
          AppAvatar(
            name: isProvider ? (proposal.prestadorNome ?? 'P') : 'Você',
            imageUrl: isProvider ? proposal.prestadorFoto : null,
            radius: 16,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Cabeçalho: VALOR + PRAZO tags
                Row(
                  children: [
                    _Tag(
                      label: 'VALOR',
                      value: AppFormatters.currency(proposal.valor),
                      dark: isProvider,
                    ),
                    const SizedBox(width: 8),
                    _Tag(
                      label: 'PRAZO',
                      value: proposal.prazoLabel,
                      dark: isProvider,
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                // Mensagem
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: isProvider ? AppColors.dark : AppColors.surface,
                    borderRadius: const BorderRadius.only(
                      topLeft: Radius.circular(4),
                      topRight: Radius.circular(16),
                      bottomLeft: Radius.circular(16),
                      bottomRight: Radius.circular(16),
                    ),
                    border: isProvider
                        ? null
                        : Border.all(color: AppColors.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        proposal.mensagem,
                        style: TextStyle(
                          fontSize: 14,
                          color: isProvider
                              ? Colors.white
                              : AppColors.textPrimary,
                          height: 1.4,
                        ),
                      ),
                      // Banner garantia (só no provider)
                      if (isProvider && isLast) ...[
                        const SizedBox(height: 10),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              WorkinIcon(
                                WorkinIcons.check,
                                size: 14,
                                color: AppColors.success,
                              ),
                              SizedBox(width: 6),
                              Text(
                                'Inclui garantia 90 dias',
                                style: TextStyle(
                                  fontSize: 11,
                                  color: Colors.white70,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 4),
                // Timestamp
                if (proposal.criadoEm != null)
                  Text(
                    '${_dayLabel(proposal.criadoEm!)} · ${AppFormatters.time(proposal.criadoEm!)}',
                    style: const TextStyle(
                      fontSize: 10,
                      color: AppColors.textTertiary,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _dayLabel(DateTime dt) {
    final now = DateTime.now();
    final diff = now.difference(dt).inDays;
    if (diff == 0) return 'hoje';
    if (diff == 1) return 'ontem';
    final days = ['dom', 'seg', 'ter', 'qua', 'qui', 'sex', 'sáb'];
    return days[dt.weekday % 7];
  }
}

class _Tag extends StatelessWidget {
  final String label, value;
  final bool dark;

  const _Tag({required this.label, required this.value, required this.dark});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: dark ? AppColors.dark : AppColors.surfaceVariant,
        borderRadius: BorderRadius.circular(10),
        border: dark ? null : Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 9,
              color: dark ? Colors.white54 : AppColors.textTertiary,
              letterSpacing: 0.5,
            ),
          ),
          const SizedBox(height: 1),
          Text(
            value,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: dark ? Colors.white : AppColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}

// ── Barra de ações ────────────────────────────────────────────────────────
class _ActionBar extends StatelessWidget {
  final double valor;
  final bool isLoading;
  final VoidCallback onAccept, onCounter, onReject;

  const _ActionBar({
    required this.valor,
    required this.isLoading,
    required this.onAccept,
    required this.onCounter,
    required this.onReject,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.fromLTRB(
        16,
        14,
        16,
        MediaQuery.of(context).padding.bottom + 14,
      ),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Aceitar CTA
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: isLoading ? null : onAccept,
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 15),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: isLoading
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: AppColors.dark,
                      ),
                    )
                  : Text(
                      'Aceitar por ${AppFormatters.currency(valor)} ✓',
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
            ),
          ),
          const SizedBox(height: 10),
          // Recusar + Contraproposta
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: onReject,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.error,
                    side: const BorderSide(color: AppColors.error),
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Text(
                    'Recusar',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton(
                  onPressed: onCounter,
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Text(
                    'Contraproposta',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ── Sheet de contraproposta ────────────────────────────────────────────────
class _CounterSheet extends StatelessWidget {
  final TextEditingController valorCtrl, msgCtrl;
  final bool isLoading;
  final String latestId;
  final VoidCallback onSend, onCancel;

  const _CounterSheet({
    required this.valorCtrl,
    required this.msgCtrl,
    required this.isLoading,
    required this.latestId,
    required this.onSend,
    required this.onCancel,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.fromLTRB(
        16,
        16,
        16,
        MediaQuery.of(context).padding.bottom + 16,
      ),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Text(
                'Sua contraproposta',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
              ),
              const Spacer(),
              IconButton(
                onPressed: onCancel,
                icon: const WorkinIcon(WorkinIcons.fechar, size: 20),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: valorCtrl,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: const InputDecoration(
                    labelText: 'Valor (R\$)',
                    prefixText: 'R\$ ',
                    border: OutlineInputBorder(),
                    contentPadding: EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 12,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          TextField(
            controller: msgCtrl,
            maxLines: 2,
            decoration: const InputDecoration(
              hintText: 'Justifique sua contraproposta...',
              border: OutlineInputBorder(),
              contentPadding: EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 12,
              ),
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: isLoading ? null : onSend,
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: isLoading
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: AppColors.dark,
                      ),
                    )
                  : const Text(
                      'Enviar contraproposta',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
            ),
          ),
        ],
      ),
    );
  }
}
