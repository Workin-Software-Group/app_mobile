import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/network/api_client.dart';
import '../../../core/utils/formatters.dart';
import '../../orders/models/order_model.dart';
import '../models/client_payment_card.dart';

final clientPayableOrdersProvider = FutureProvider<List<OrderModel>>((
  ref,
) async {
  try {
    final res = await ApiClient.dio.get(
      '/orders',
      queryParameters: {
        'role': 'client',
        'status': 'AGUARDANDO_PAGAMENTO,CONCLUIDO,FINALIZADO',
        'limit': 20,
      },
    );
    final data = res.data['data'] ?? res.data;
    final list = data is Map ? data['orders'] ?? data['data'] ?? [] : data;
    final orders = (list as List<dynamic>)
        .map((e) => OrderModel.fromJson(e as Map<String, dynamic>))
        .toList();

    return orders.isEmpty ? _demoPayableOrders : orders;
  } catch (_) {
    return _demoPayableOrders;
  }
});

final _demoPayableOrders = [
  OrderModel(
    id: 'demo-os-00432',
    codigoOs: 'OS-2026-00432',
    status: 'CONCLUIDO',
    valorFinal: 110,
    dataFim: DateTime(2026, 5, 25, 15, 40),
    prestadorNome: 'Carlos Mendes',
    servicoTitulo: 'Instalacao chuveiro eletrico',
    clienteAprovou: true,
  ),
  OrderModel(
    id: 'demo-os-00433',
    codigoOs: 'OS-2026-00433',
    status: 'AGUARDANDO_PAGAMENTO',
    valorFinal: 240,
    dataFim: DateTime(2026, 5, 24, 11, 10),
    prestadorNome: 'Mariana Costa',
    servicoTitulo: 'Manutencao de ar-condicionado',
    clienteAprovou: true,
  ),
  OrderModel(
    id: 'demo-os-00434',
    codigoOs: 'OS-2026-00434',
    status: 'FINALIZADO',
    valorFinal: 85,
    dataFim: DateTime(2026, 5, 22, 9, 30),
    prestadorNome: 'Rafael Lima',
    servicoTitulo: 'Troca de torneira',
    clienteAprovou: true,
  ),
];

class ClientPaymentsScreen extends ConsumerStatefulWidget {
  const ClientPaymentsScreen({super.key});

  @override
  ConsumerState<ClientPaymentsScreen> createState() =>
      _ClientPaymentsScreenState();
}

class _ClientPaymentsScreenState extends ConsumerState<ClientPaymentsScreen> {
  final ClientCardsStore _cardsStore = ClientCardsStore.instance;
  final Set<String> _paidOrderIds = <String>{};
  int _selectedPaymentMethod = 0;
  String? _selectedCardId = ClientCardsStore.instance.cards.firstOrNull?.id;
  String? _selectedOrderId;

  ClientPaymentCard get _selectedCard {
    final cards = _cardsStore.cards;
    return cards.firstWhere(
      (card) => card.id == _selectedCardId,
      orElse: () => cards.first,
    );
  }

  @override
  Widget build(BuildContext context) {
    final ordersAsync = ref.watch(clientPayableOrdersProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        centerTitle: false,
        automaticallyImplyLeading: false,
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Pagamentos',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
            ),
            SizedBox(height: 1),
            Text(
              'OS finalizadas aguardando pagamento',
              style: TextStyle(
                color: AppColors.textSecondary,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
      body: RefreshIndicator(
        color: AppColors.primary,
        onRefresh: () => ref.refresh(clientPayableOrdersProvider.future),
        child: ordersAsync.when(
          loading: () => const _PaymentsLoading(),
          error: (error, stackTrace) => _PaymentsError(
            onRetry: () => ref.invalidate(clientPayableOrdersProvider),
          ),
          data: _buildDashboard,
        ),
      ),
    );
  }

  Widget _buildDashboard(List<OrderModel> orders) {
    final payableOrders = orders
        .where((order) => !_paidOrderIds.contains(order.id))
        .toList();

    if (payableOrders.isEmpty) {
      return const _EmptyPaymentsDashboard();
    }

    final selectedOrder = payableOrders.firstWhere(
      (order) => order.id == _selectedOrderId,
      orElse: () => payableOrders.first,
    );
    final totalPending = payableOrders.fold<double>(
      0,
      (sum, order) => sum + _paymentTotal(order),
    );

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 120),
      children: [
        _PaymentsDashboardHeader(
          pendingCount: payableOrders.length,
          totalPending: totalPending,
        ),
        const SizedBox(height: 18),
        const _SectionTitle('Selecionar OS para pagamento'),
        const SizedBox(height: 10),
        ...payableOrders.map(
          (order) => Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: _PayableOrderTile(
              order: order,
              selected: order.id == selectedOrder.id,
              onTap: () => setState(() => _selectedOrderId = order.id),
            ),
          ),
        ),
        const SizedBox(height: 12),
        _PaymentSummaryCard(order: selectedOrder),
        const SizedBox(height: 18),
        const _SectionTitle('Forma de pagamento'),
        const SizedBox(height: 10),
        AnimatedBuilder(
          animation: _cardsStore,
          builder: (context, _) {
            final selectedCard = _selectedCard;
            final paymentMethods = [
              const _PaymentOptionData(
                icon: Icons.pix_rounded,
                title: 'PIX',
                subtitle: 'Aprovacao na hora - sem taxa',
                badge: 'INSTANTANEO',
              ),
              _PaymentOptionData(
                icon: Icons.credit_card_rounded,
                title: 'Cartao de credito',
                subtitle:
                    '${selectedCard.brand} ****${selectedCard.last4} - ate 12x',
                hasPicker: true,
              ),
              const _PaymentOptionData(
                icon: Icons.receipt_long_rounded,
                title: 'Boleto',
                subtitle: 'Vence em 3 dias uteis',
              ),
            ];

            return Column(
              children: List.generate(paymentMethods.length, (index) {
                final method = paymentMethods[index];
                return Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: _PaymentOptionTile(
                    method: method,
                    selected: _selectedPaymentMethod == index,
                    onTap: () {
                      setState(() => _selectedPaymentMethod = index);
                      if (method.hasPicker) _showCardPicker();
                    },
                  ),
                );
              }),
            );
          },
        ),
        const SizedBox(height: 4),
        const _ProtectionNotice(),
        const SizedBox(height: 22),
        SizedBox(
          width: double.infinity,
          child: ElevatedButton.icon(
            onPressed: () => _confirmPayment(selectedOrder),
            icon: const Icon(Icons.lock_rounded),
            label: Text('Pagar ${selectedOrder.codigoOs}'),
            style: ElevatedButton.styleFrom(
              minimumSize: const Size.fromHeight(54),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
          ),
        ),
      ],
    );
  }

  void _showCardPicker() {
    showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      backgroundColor: AppColors.background,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        return SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Escolher cartao',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900),
                ),
                const SizedBox(height: 14),
                ..._cardsStore.cards.map(
                  (card) => _CardPickerTile(
                    card: card,
                    selected: card.id == _selectedCard.id,
                    onTap: () {
                      setState(() {
                        _selectedPaymentMethod = 1;
                        _selectedCardId = card.id;
                      });
                      Navigator.pop(context);
                      ScaffoldMessenger.of(this.context).showSnackBar(
                        SnackBar(
                          content: Text(
                            'Cartao ${card.brand} final ${card.last4} selecionado.',
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _confirmPayment(OrderModel order) async {
    final method = _selectedPaymentMethodLabel;

    setState(() {
      _paidOrderIds.add(order.id);
      _selectedOrderId = null;
    });

    if (!mounted) return;
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Pagamento confirmado'),
        content: Text(
          '${order.codigoOs} foi paga com $method. Esta simulacao sera trocada pela confirmacao do Stripe.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  String get _selectedPaymentMethodLabel {
    return switch (_selectedPaymentMethod) {
      0 => 'PIX',
      1 => 'cartao final ${_selectedCard.last4}',
      2 => 'boleto',
      _ => 'pagamento',
    };
  }
}

class _PaymentsDashboardHeader extends StatelessWidget {
  final int pendingCount;
  final double totalPending;

  const _PaymentsDashboardHeader({
    required this.pendingCount,
    required this.totalPending,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: AppColors.primaryLight,
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Icon(
              Icons.account_balance_wallet_outlined,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '$pendingCount OS aguardando pagamento',
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Total pendente ${AppFormatters.currency(totalPending)}',
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 12,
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

class _PayableOrderTile extends StatelessWidget {
  final OrderModel order;
  final bool selected;
  final VoidCallback onTap;

  const _PayableOrderTile({
    required this.order,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: selected ? AppColors.primary : AppColors.border,
            width: selected ? 1.7 : 1,
          ),
        ),
        child: Row(
          children: [
            CircleAvatar(
              radius: 20,
              backgroundColor: selected
                  ? AppColors.primary
                  : AppColors.surfaceVariant,
              child: Text(
                _providerInitials(order),
                style: TextStyle(
                  color: selected ? Colors.white : AppColors.textPrimary,
                  fontWeight: FontWeight.w900,
                  fontSize: 12,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    order.servicoTitulo ?? 'Servico finalizado',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    '${order.codigoOs} · ${order.prestadorNome ?? 'Prestador'}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  AppFormatters.currency(_paymentTotal(order)),
                  style: const TextStyle(
                    fontWeight: FontWeight.w900,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 4),
                Icon(
                  selected
                      ? Icons.radio_button_checked
                      : Icons.radio_button_off,
                  color: selected ? AppColors.primary : AppColors.textTertiary,
                  size: 20,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _PaymentSummaryCard extends StatelessWidget {
  final OrderModel order;

  const _PaymentSummaryCard({required this.order});

  @override
  Widget build(BuildContext context) {
    final serviceValue = order.valorFinal;
    final fee = _workinFee(order);
    final total = _paymentTotal(order);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF10182A),
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.12),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  gradient: AppColors.primaryGradient,
                  borderRadius: BorderRadius.circular(14),
                ),
                alignment: Alignment.center,
                child: Text(
                  _providerInitials(order),
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'PRESTADOR',
                      style: TextStyle(
                        color: Colors.white54,
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.5,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      order.prestadorNome ?? 'Prestador selecionado',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
              Text(
                order.codigoOs,
                style: const TextStyle(
                  color: AppColors.primary,
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Divider(color: Colors.white.withValues(alpha: 0.08), height: 1),
          const SizedBox(height: 14),
          _SummaryLine(
            label: order.servicoTitulo ?? 'Servico finalizado',
            value: AppFormatters.currency(serviceValue),
          ),
          const SizedBox(height: 7),
          _SummaryLine(
            label: 'Taxa Workin (5%)',
            value: AppFormatters.currency(fee),
          ),
          const SizedBox(height: 18),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              const Text(
                'TOTAL',
                style: TextStyle(
                  color: Colors.white54,
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.6,
                ),
              ),
              const Spacer(),
              Text(
                AppFormatters.currency(total),
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 30,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PaymentOptionTile extends StatelessWidget {
  final _PaymentOptionData method;
  final bool selected;
  final VoidCallback onTap;

  const _PaymentOptionTile({
    required this.method,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: selected ? AppColors.primary : AppColors.border,
            width: selected ? 2 : 1,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: selected ? 0.08 : 0.04),
              blurRadius: selected ? 18 : 10,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                color: const Color(0xFFF2EFE5),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(method.icon, color: AppColors.textSecondary),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          method.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      if (method.badge != null) ...[
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.primaryLight,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            method.badge!,
                            style: const TextStyle(
                              color: AppColors.primary,
                              fontSize: 10,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(
                    method.subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            if (method.hasPicker)
              const Icon(Icons.keyboard_arrow_down_rounded)
            else
              AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: selected ? AppColors.primary : AppColors.border,
                    width: selected ? 7 : 2,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _CardPickerTile extends StatelessWidget {
  final ClientPaymentCard card;
  final bool selected;
  final VoidCallback onTap;

  const _CardPickerTile({
    required this.card,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(
        card.isVirtual ? Icons.phone_iphone_rounded : Icons.credit_card,
      ),
      title: Text(card.holder),
      subtitle: Text('${card.brand} ****${card.last4}'),
      trailing: Icon(
        selected ? Icons.radio_button_checked : Icons.radio_button_off,
        color: selected ? AppColors.primary : AppColors.textTertiary,
      ),
      onTap: onTap,
    );
  }
}

class _ProtectionNotice extends StatelessWidget {
  const _ProtectionNotice();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFDDF8EA),
        borderRadius: BorderRadius.circular(18),
      ),
      child: const Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.shield_outlined, color: AppColors.success, size: 18),
          SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Pagamento protegido pela Workin',
                  style: TextStyle(
                    color: Color(0xFF148B50),
                    fontWeight: FontWeight.w900,
                    fontSize: 13,
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  'Seu dinheiro fica retido com a gente. Liberamos para o prestador so depois que voce aprovar o servico.',
                  style: TextStyle(color: Color(0xFF217A4D), fontSize: 12),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PaymentsLoading extends StatelessWidget {
  const _PaymentsLoading();

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 120),
      itemCount: 4,
      separatorBuilder: (context, index) => const SizedBox(height: 12),
      itemBuilder: (context, index) => Container(
        height: index == 0 ? 82 : 64,
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(16),
        ),
      ),
    );
  }
}

class _PaymentsError extends StatelessWidget {
  final VoidCallback onRetry;

  const _PaymentsError({required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 80, 20, 120),
      children: [
        const Icon(
          Icons.wifi_off_rounded,
          color: AppColors.textTertiary,
          size: 42,
        ),
        const SizedBox(height: 12),
        const Text(
          'Nao conseguimos carregar suas OS para pagamento.',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 8),
        const Text(
          'Verifique sua conexao ou tente novamente em instantes.',
          textAlign: TextAlign.center,
          style: TextStyle(color: AppColors.textSecondary),
        ),
        const SizedBox(height: 18),
        OutlinedButton(
          onPressed: onRetry,
          child: const Text('Tentar novamente'),
        ),
      ],
    );
  }
}

class _EmptyPaymentsDashboard extends StatelessWidget {
  const _EmptyPaymentsDashboard();

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 80, 20, 120),
      children: const [
        Icon(
          Icons.receipt_long_outlined,
          color: AppColors.textTertiary,
          size: 44,
        ),
        SizedBox(height: 12),
        Text(
          'Nenhuma OS aguardando pagamento.',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
        ),
        SizedBox(height: 8),
        Text(
          'Quando um servico for concluido ou liberado para pagamento, ele aparecera aqui.',
          textAlign: TextAlign.center,
          style: TextStyle(color: AppColors.textSecondary),
        ),
      ],
    );
  }
}

class _SummaryLine extends StatelessWidget {
  final String label;
  final String value;

  const _SummaryLine({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: Colors.white60, fontSize: 13),
          ),
        ),
        const SizedBox(width: 12),
        Text(
          value,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 13,
            fontWeight: FontWeight.w800,
          ),
        ),
      ],
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String text;

  const _SectionTitle(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900),
    );
  }
}

class _PaymentOptionData {
  final IconData icon;
  final String title;
  final String subtitle;
  final String? badge;
  final bool hasPicker;

  const _PaymentOptionData({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.badge,
    this.hasPicker = false,
  });
}

double _workinFee(OrderModel order) => order.valorFinal * 0.05;

double _paymentTotal(OrderModel order) => order.valorFinal + _workinFee(order);

String _providerInitials(OrderModel order) {
  final name = order.prestadorNome?.trim();
  if (name == null || name.isEmpty) return 'OS';
  final parts = name.split(RegExp(r'\s+'));
  final first = parts.first.isNotEmpty ? parts.first[0] : '';
  final second = parts.length > 1 && parts[1].isNotEmpty ? parts[1][0] : '';
  return '$first$second'.toUpperCase();
}
