import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/order_model.dart';

class OrdensPagasLocalmente extends Notifier<Set<String>> {
  static const _chave = 'ordens_pagas_localmente';

  @override
  Set<String> build() {
    _carregar();
    return {};
  }

  Future<void> _carregar() async {
    final prefs = await SharedPreferences.getInstance();
    final ids = prefs.getStringList(_chave) ?? const <String>[];
    if (ids.isEmpty) return;
    state = {...state, ...ids};
  }

  Future<void> marcar(String id) async {
    final limpo = id.trim();
    if (limpo.isEmpty || state.contains(limpo)) return;
    state = {...state, limpo};
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_chave, state.toList());
  }
}

final ordensPagasLocalmenteProvider =
    NotifierProvider<OrdensPagasLocalmente, Set<String>>(
      OrdensPagasLocalmente.new,
    );

OrderModel statusAposPagamentoLocal(
  OrderModel order,
  Set<String> pagas, {
  String routeId = '',
  bool isProvider = false,
}) {
  if (isProvider) return order;
  final paga =
      pagas.contains(order.id) ||
      (routeId.isNotEmpty && pagas.contains(routeId));
  if (paga && order.status == 'AGUARDANDO_PAGAMENTO') {
    return order.comStatus('PAGAMENTO_CONFIRMADO');
  }
  return order;
}
