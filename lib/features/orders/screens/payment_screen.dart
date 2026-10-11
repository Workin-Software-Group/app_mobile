import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:dio/dio.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/network/api_client.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/navegacao.dart';
import '../../../core/widgets/app_avatar.dart';
import '../../home/providers/home_provider.dart';
import '../providers/order_detail_provider.dart';
import '../providers/ordens_pagas.dart';
import '../services/order_schedule_service.dart';
import 'orders_list_screen.dart';
import '../../../core/widgets/workin_icon.dart';

class PaymentScreen extends ConsumerStatefulWidget {
  final String orderId;
  final double valor;
  final String titulo;

  const PaymentScreen({
    super.key,
    required this.orderId,
    required this.valor,
    required this.titulo,
  });

  @override
  ConsumerState<PaymentScreen> createState() => _PaymentScreenState();
}

class _PaymentScreenState extends ConsumerState<PaymentScreen> {
  String _method = 'PIX';
  bool _isLoading = false;

  double get _taxa => widget.valor * 0.05;
  double get _total => widget.valor + _taxa;

  Future<void> _pay() async {
    if (_isLoading) return;
    setState(() => _isLoading = true);
    final messenger = ScaffoldMessenger.of(context);
    try {
      await ApiClient.dio.post(
        '/transactions/pay',
        data: {
          'ordem_servico_id': widget.orderId,
          'gateway': 'MERCADOPAGO',
          'payment_method': _method,
        },
      );
      final order = await fetchOrderAfterPayment(widget.orderId);
      if (!mounted) return;

      if (order.status != 'PAGAMENTO_CONFIRMADO') {
        messenger.showSnackBar(
          const SnackBar(
            content: Text(
              'Pagamento registrado, mas ainda não confirmado no servidor. '
              'Aguarde a confirmação para o prestador agendar o serviço.',
            ),
            backgroundColor: AppColors.error,
          ),
        );
        return;
      }

      await ref
          .read(ordensPagasLocalmenteProvider.notifier)
          .marcar(widget.orderId);
      ref.invalidate(orderDetailProvider(widget.orderId));
      ref.invalidate(ordersProvider);
      ref.invalidate(homeOrdersProvider);
      if (!mounted) return;
      final orderId = Uri.encodeQueryComponent(widget.orderId);
      context.pushReplacement('/payment-success?orderId=$orderId');
    } on DioException catch (e) {
      if (mounted) {
        messenger.showSnackBar(
          SnackBar(
            content: Text(ApiException.fromDio(e).message),
            backgroundColor: AppColors.error,
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        messenger.showSnackBar(
          const SnackBar(
            content: Text('Nao foi possivel processar o pagamento.'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        leading: BackButton(
          onPressed: () => voltar(
            context,
            fallback: '/client/orders/${Uri.encodeComponent(widget.orderId)}',
          ),
        ),
        title: Column(
          children: [
            const Text(
              'Pagamento',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
            ),
            const Text(
              'OS-2026-00432',
              style: TextStyle(fontSize: 11, color: AppColors.textSecondary),
            ),
          ],
        ),
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(height: 1),
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // ── Card do prestador (dark) ──────────────
                  _ProviderCard(
                    titulo: widget.titulo,
                    valor: widget.valor,
                    taxa: _taxa,
                    total: _total,
                  ),
                  const SizedBox(height: 24),

                  // ── Forma de pagamento ────────────────────
                  const Text(
                    'Forma de pagamento',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 12),

                  _PayMethodCard(
                    value: 'PIX',
                    groupValue: _method,
                    icon: const Icon(Icons.pix_rounded),
                    title: 'PIX',
                    subtitle: 'Aprovação na hora · sem taxa',
                    badge: 'INSTANTÂNEO',
                    badgeColor: AppColors.success,
                    onTap: (v) => setState(() => _method = v),
                  ),
                  const SizedBox(height: 8),
                  _PayMethodCard(
                    value: 'CARTAO',
                    groupValue: _method,
                    icon: const WorkinIcon(WorkinIcons.cartao),
                    title: 'Cartão de crédito',
                    subtitle: 'Mastercard ·4521 até 12x',
                    onTap: (v) => setState(() => _method = v),
                  ),
                  const SizedBox(height: 8),
                  _PayMethodCard(
                    value: 'BOLETO',
                    groupValue: _method,
                    icon: const WorkinIcon(WorkinIcons.recibo),
                    title: 'Boleto',
                    subtitle: 'Vence em 3 dias úteis',
                    onTap: (v) => setState(() => _method = v),
                  ),
                  const SizedBox(height: 20),

                  // ── Banner segurança ──────────────────────
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppColors.infoLight,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: AppColors.info.withValues(alpha: 0.2),
                      ),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const WorkinIcon(
                          WorkinIcons.cadeado,
                          color: AppColors.info,
                          size: 18,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: RichText(
                            text: const TextSpan(
                              style: TextStyle(
                                fontSize: 12,
                                color: AppColors.textSecondary,
                                height: 1.5,
                              ),
                              children: [
                                TextSpan(
                                  text: 'Pagamento protegido pela Workin\n',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                                TextSpan(
                                  text:
                                      'Seu dinheiro fica retido com a gente. Liberamos para o prestador só depois que você aprovar o serviço.',
                                ),
                              ],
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

          // ── Botão pagar ──────────────────────────────────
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
              child: ElevatedButton(
                onPressed: _isLoading ? null : _pay,
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: _isLoading
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: AppColors.dark,
                        ),
                      )
                    : Text(
                        'Pagar com $_method – ${AppFormatters.currency(_total)} →',
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Card resumo da OS (dark) ───────────────────────────────────────────────
class _ProviderCard extends StatelessWidget {
  final String titulo;
  final double valor, taxa, total;

  const _ProviderCard({
    required this.titulo,
    required this.valor,
    required this.taxa,
    required this.total,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.dark,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        children: [
          // Header prestador
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                const AppAvatar(name: 'Carlos Mendes', radius: 22),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'PRESTADOR',
                        style: TextStyle(
                          fontSize: 10,
                          color: Colors.white38,
                          letterSpacing: 0.8,
                        ),
                      ),
                      const Text(
                        'Carlos Mendes',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: const Text(
                    'OS · 2023 · 00432',
                    style: TextStyle(
                      fontSize: 10,
                      color: Colors.white54,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          ),
          // Divider
          Container(height: 1, color: Colors.white.withValues(alpha: 0.08)),
          // Linhas de valor
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                _ValueRow(
                  label: titulo,
                  value: AppFormatters.currency(valor),
                  light: true,
                ),
                const SizedBox(height: 8),
                _ValueRow(
                  label: 'Taxa Workin (5%)',
                  value: AppFormatters.currency(taxa),
                  light: true,
                  small: true,
                ),
                Container(
                  margin: const EdgeInsets.symmetric(vertical: 12),
                  height: 1,
                  color: Colors.white.withValues(alpha: 0.1),
                ),
                _ValueRow(
                  label: 'TOTAL',
                  value: AppFormatters.currency(total),
                  light: true,
                  isBold: true,
                  large: true,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ValueRow extends StatelessWidget {
  final String label, value;
  final bool light, small, isBold, large;

  const _ValueRow({
    required this.label,
    required this.value,
    this.light = false,
    this.small = false,
    this.isBold = false,
    this.large = false,
  });

  @override
  Widget build(BuildContext context) {
    final color = light ? Colors.white : AppColors.textPrimary;
    final subColor = light ? Colors.white60 : AppColors.textSecondary;
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: TextStyle(
              fontSize: small ? 12 : 14,
              color: small ? subColor : color,
            ),
          ),
        ),
        Text(
          value,
          style: TextStyle(
            fontSize: large ? 22 : (small ? 13 : 15),
            fontWeight: isBold || large ? FontWeight.w800 : FontWeight.w500,
            color: large ? AppColors.primary : color,
          ),
        ),
      ],
    );
  }
}

// ── Card de método de pagamento ────────────────────────────────────────────
class _PayMethodCard extends StatelessWidget {
  final String value, groupValue, title, subtitle;
  final Widget icon;
  final String? badge;
  final Color? badgeColor;
  final void Function(String) onTap;

  const _PayMethodCard({
    required this.value,
    required this.groupValue,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.badge,
    this.badgeColor,
  });

  @override
  Widget build(BuildContext context) {
    final sel = value == groupValue;
    return GestureDetector(
      onTap: () => onTap(value),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: sel ? AppColors.primary : AppColors.border,
            width: sel ? 2 : 1,
          ),
        ),
        child: Row(
          children: [
            // Ícone
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: sel ? AppColors.dark : AppColors.background,
                borderRadius: BorderRadius.circular(10),
              ),
              child: IconTheme(
                data: IconThemeData(
                  size: 20,
                  color: sel ? AppColors.primary : AppColors.textSecondary,
                ),
                child: icon,
              ),
            ),
            const SizedBox(width: 12),
            // Título + subtítulo
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      if (badge != null) ...[
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: (badgeColor ?? AppColors.success).withValues(
                              alpha: 0.12,
                            ),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            badge!,
                            style: TextStyle(
                              fontSize: 9,
                              fontWeight: FontWeight.w800,
                              color: badgeColor ?? AppColors.success,
                              letterSpacing: 0.3,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            // Radio
            AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              width: 22,
              height: 22,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: sel ? AppColors.primary : Colors.transparent,
                border: Border.all(
                  color: sel ? AppColors.primary : AppColors.border,
                  width: sel ? 0 : 2,
                ),
              ),
              child: sel
                  ? const WorkinIcon(
                      WorkinIcons.confirmar,
                      size: 14,
                      color: AppColors.dark,
                    )
                  : null,
            ),
          ],
        ),
      ),
    );
  }
}
