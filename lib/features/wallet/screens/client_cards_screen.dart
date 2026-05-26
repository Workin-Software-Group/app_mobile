import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';
import '../models/client_payment_card.dart';

class ClientCardsScreen extends StatefulWidget {
  const ClientCardsScreen({super.key});

  @override
  State<ClientCardsScreen> createState() => _ClientCardsScreenState();
}

class _ClientCardsScreenState extends State<ClientCardsScreen> {
  final ClientCardsStore _cardsStore = ClientCardsStore.instance;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        centerTitle: false,
        leading: IconButton(
          icon: const Icon(Icons.close_rounded),
          onPressed: () => Navigator.of(context).maybePop(),
        ),
        title: const Text(
          'Meus cartoes',
          style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 120),
        children: [
          const _StripeNotice(),
          const SizedBox(height: 22),
          AnimatedBuilder(
            animation: _cardsStore,
            builder: (context, _) {
              final physicalCards = _cardsStore.cards
                  .where((card) => !card.isVirtual)
                  .toList();
              final virtualCards = _cardsStore.cards
                  .where((card) => card.isVirtual)
                  .toList();

              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _CardSection(
                    title: 'Cartao fisico',
                    cards: physicalCards,
                    onCardTap: _showCardDetails,
                  ),
                  const SizedBox(height: 22),
                  _CardSection(
                    title: 'Cartao virtual',
                    cards: virtualCards,
                    onCardTap: _showCardDetails,
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 18),
          OutlinedButton.icon(
            onPressed: _showAddCardSheet,
            icon: const Icon(Icons.add_card_rounded),
            label: const Text('Cadastrar novo cartao'),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.primary,
              side: const BorderSide(color: AppColors.primary),
              minimumSize: const Size.fromHeight(52),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showCardDetails(ClientPaymentCard card) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.background,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) => _CardDetailsSheet(card: card),
    );
  }

  void _showAddCardSheet() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.background,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) => _AddCardSheet(cardsStore: _cardsStore),
    );
  }
}

class _CardSection extends StatelessWidget {
  final String title;
  final List<ClientPaymentCard> cards;
  final ValueChanged<ClientPaymentCard> onCardTap;

  const _CardSection({
    required this.title,
    required this.cards,
    required this.onCardTap,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            color: AppColors.textSecondary,
            fontSize: 13,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 8),
        ...cards.map(
          (card) => _CardListTile(card: card, onTap: () => onCardTap(card)),
        ),
      ],
    );
  }
}

class _CardListTile extends StatelessWidget {
  final ClientPaymentCard card;
  final VoidCallback onTap;

  const _CardListTile({required this.card, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Row(
            children: [
              Icon(
                card.isVirtual
                    ? Icons.phone_iphone_rounded
                    : Icons.credit_card_rounded,
                size: 22,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            card.holder,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        if (card.isVirtual) ...[
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.surfaceVariant,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: const Text(
                              'Virtual',
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '**** ${card.last4}',
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded),
            ],
          ),
        ),
      ),
    );
  }
}

class _CardDetailsSheet extends StatelessWidget {
  final ClientPaymentCard card;

  const _CardDetailsSheet({required this.card});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                IconButton(
                  icon: const Icon(Icons.close_rounded),
                  onPressed: () => Navigator.pop(context),
                ),
                Expanded(
                  child: Text(
                    card.type,
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.help_outline_rounded),
                  onPressed: () {},
                ),
              ],
            ),
            const SizedBox(height: 12),
            _PurpleCardPreview(card: card),
            const SizedBox(height: 20),
            _DetailRow(label: 'Numero', value: '5062 9876 1672 ${card.last4}'),
            _DetailRow(label: 'Nome', value: card.holder),
            _DetailRow(label: 'Validade', value: card.expiration),
            const _DetailRow(label: 'CVV', value: '084'),
            const _DetailRow(label: 'Funcao', value: 'Debito e credito'),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: _RoundAction(
                    icon: Icons.lock_outline_rounded,
                    label: 'Bloquear',
                    onTap: () {},
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: _RoundAction(
                    icon: Icons.settings_outlined,
                    label: 'Configurar',
                    onTap: () {},
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _AddCardSheet extends StatefulWidget {
  final ClientCardsStore cardsStore;

  const _AddCardSheet({required this.cardsStore});

  @override
  State<_AddCardSheet> createState() => _AddCardSheetState();
}

class _AddCardSheetState extends State<_AddCardSheet> {
  bool _saveCard = true;
  final TextEditingController _numberController = TextEditingController();
  final TextEditingController _holderController = TextEditingController();
  final TextEditingController _expirationController = TextEditingController();
  final TextEditingController _cvvController = TextEditingController();

  @override
  void dispose() {
    _numberController.dispose();
    _holderController.dispose();
    _expirationController.dispose();
    _cvvController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          18,
          20,
          MediaQuery.of(context).viewInsets.bottom + 24,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Cadastrar cartao',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 6),
            const Text(
              'No fluxo real, esses dados serao coletados pelo Stripe. O app salva apenas identificadores seguros.',
              style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
            ),
            const SizedBox(height: 18),
            _CardField(
              label: 'Numero do cartao',
              icon: Icons.credit_card,
              controller: _numberController,
            ),
            const SizedBox(height: 12),
            _CardField(
              label: 'Nome impresso no cartao',
              icon: Icons.person,
              controller: _holderController,
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _CardField(
                    label: 'Validade',
                    icon: Icons.date_range,
                    controller: _expirationController,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _CardField(
                    label: 'CVV',
                    icon: Icons.lock,
                    controller: _cvvController,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            SwitchListTile.adaptive(
              contentPadding: EdgeInsets.zero,
              value: _saveCard,
              onChanged: (value) => setState(() => _saveCard = value),
              activeThumbColor: AppColors.primary,
              title: const Text(
                'Salvar em meus cartoes',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
              subtitle: const Text('Usar em futuras contratacoes'),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _addCard,
                icon: const Icon(Icons.add_card_rounded),
                label: const Text('Adicionar cartao'),
                style: ElevatedButton.styleFrom(
                  minimumSize: const Size.fromHeight(52),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _addCard() {
    final digits = _numberController.text.replaceAll(RegExp(r'\D'), '');
    widget.cardsStore.addCard(
      holder: _holderController.text,
      last4: digits.length >= 4 ? digits.substring(digits.length - 4) : digits,
      expiration: _expirationController.text,
      isVirtual: !_saveCard,
    );
    Navigator.pop(context);
  }
}

class _PurpleCardPreview extends StatelessWidget {
  final ClientPaymentCard card;

  const _PurpleCardPreview({required this.card});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 170,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF10182A), Color(0xFF25184A), AppColors.primaryDark],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF10182A).withValues(alpha: 0.26),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Stack(
        children: [
          Positioned(
            right: 72,
            top: -42,
            bottom: -42,
            child: Transform.rotate(
              angle: 0.42,
              child: Container(
                width: 58,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.05),
                  borderRadius: BorderRadius.circular(28),
                ),
              ),
            ),
          ),
          Positioned(
            right: 12,
            top: -38,
            bottom: -44,
            child: Transform.rotate(
              angle: 0.42,
              child: Container(
                width: 58,
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.26),
                  borderRadius: BorderRadius.circular(28),
                ),
              ),
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Text(
                    'workin',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 24,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    card.isVirtual ? 'virtual' : 'card',
                    style: const TextStyle(color: Colors.white70, fontSize: 12),
                  ),
                  const Spacer(),
                  Text(
                    card.brand,
                    style: const TextStyle(color: Colors.white, fontSize: 12),
                  ),
                ],
              ),
              const Spacer(),
              const Text(
                '****',
                style: TextStyle(color: Colors.white70, letterSpacing: 2),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Text(
                    '**** ${card.last4}',
                    style: const TextStyle(color: Colors.white, fontSize: 14),
                  ),
                  const Spacer(),
                  const _MastercardMark(),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _StripeNotice extends StatelessWidget {
  const _StripeNotice();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.primaryLight,
        borderRadius: BorderRadius.circular(14),
      ),
      child: const Row(
        children: [
          Icon(Icons.verified_user_outlined, color: AppColors.primary),
          SizedBox(width: 10),
          Expanded(
            child: Text(
              'Conta Stripe em teste. A tela ja esta preparada para trocar estes dados mockados por cartoes salvos via Stripe.',
              style: TextStyle(fontSize: 12, color: AppColors.primaryDark),
            ),
          ),
        ],
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  final String label;
  final String value;

  const _DetailRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
          Text(value, style: const TextStyle(color: AppColors.textSecondary)),
        ],
      ),
    );
  }
}

class _RoundAction extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _RoundAction({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        child: Column(
          children: [
            CircleAvatar(
              radius: 28,
              backgroundColor: AppColors.surfaceVariant,
              child: Icon(icon, color: AppColors.textPrimary),
            ),
            const SizedBox(height: 8),
            Text(label, style: const TextStyle(fontSize: 12)),
          ],
        ),
      ),
    );
  }
}

class _CardField extends StatelessWidget {
  final String label;
  final IconData icon;
  final TextEditingController controller;

  const _CardField({
    required this.label,
    required this.icon,
    required this.controller,
  });

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon),
        filled: true,
        fillColor: AppColors.surface,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.border),
        ),
      ),
    );
  }
}

class _MastercardMark extends StatelessWidget {
  const _MastercardMark();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 42,
      height: 26,
      child: Stack(
        children: [
          Positioned(
            left: 5,
            top: 3,
            child: Container(
              width: 21,
              height: 21,
              decoration: const BoxDecoration(
                color: Color(0xFFFF5F00),
                shape: BoxShape.circle,
              ),
            ),
          ),
          Positioned(
            right: 5,
            top: 3,
            child: Container(
              width: 21,
              height: 21,
              decoration: const BoxDecoration(
                color: Color(0xFFFFC000),
                shape: BoxShape.circle,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
