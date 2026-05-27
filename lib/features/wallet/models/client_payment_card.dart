import 'package:flutter/foundation.dart';

class ClientPaymentCard {
  final String id;
  final String holder;
  final String last4;
  final String brand;
  final String type;
  final String expiration;
  final bool isVirtual;

  const ClientPaymentCard({
    required this.id,
    required this.holder,
    required this.last4,
    required this.brand,
    required this.type,
    required this.expiration,
    required this.isVirtual,
  });
}

class ClientCardsStore extends ChangeNotifier {
  ClientCardsStore._();

  static final ClientCardsStore instance = ClientCardsStore._();

  final List<ClientPaymentCard> _cards = [
    const ClientPaymentCard(
      id: 'card_physical_9827',
      holder: 'Gabriela M Lima',
      last4: '9827',
      brand: 'Mastercard',
      type: 'Cartao fisico',
      expiration: '10/29',
      isVirtual: false,
    ),
    const ClientPaymentCard(
      id: 'card_virtual_3108',
      holder: 'Gabriela M Lima',
      last4: '3108',
      brand: 'Mastercard',
      type: 'Cartao virtual',
      expiration: '10/21',
      isVirtual: true,
    ),
  ];

  List<ClientPaymentCard> get cards => List.unmodifiable(_cards);

  void addCard({
    required String holder,
    required String last4,
    required String expiration,
    String brand = 'Mastercard',
    bool isVirtual = false,
  }) {
    final safeLast4 = last4
        .padLeft(4, '0')
        .substring(last4.length > 4 ? last4.length - 4 : 0);
    _cards.add(
      ClientPaymentCard(
        id: 'card_${DateTime.now().microsecondsSinceEpoch}',
        holder: holder.trim().isEmpty ? 'Cartao sem nome' : holder.trim(),
        last4: safeLast4,
        brand: brand,
        type: isVirtual ? 'Cartao virtual' : 'Cartao fisico',
        expiration: expiration.trim().isEmpty ? '10/29' : expiration.trim(),
        isVirtual: isVirtual,
      ),
    );
    notifyListeners();
  }
}
