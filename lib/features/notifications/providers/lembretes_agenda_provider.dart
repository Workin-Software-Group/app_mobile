import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../home/services/home_response_parser.dart';

const _kMap = 'agenda_lembretes_por_evento';

String? idDeRecursoNaResposta(Object? payload) {
  final data = homeDataFromPayload(payload);
  if (data is! Map) return null;
  final id = data['id'] ?? data['evento_id'] ?? data['event_id'];
  final texto = id?.toString().trim();
  return texto == null || texto.isEmpty ? null : texto;
}

class LembretesAgendaNotifier extends StateNotifier<Map<String, int>> {
  LembretesAgendaNotifier() : super(const {}) {
    _pronto = _carregar();
  }

  Future<void>? _pronto;

  Future<void> garantir() => _pronto ?? Future.value();

  Future<void> _carregar() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_kMap);
      if (!mounted || raw == null || raw.isEmpty) return;
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return;
      state = {
        for (final entry in decoded.entries)
          if (entry.value is num)
            entry.key.toString(): (entry.value as num).toInt(),
      };
    } catch (_) {}
  }

  Future<int?> minutosDe(String id) async {
    await garantir();
    return state[id];
  }

  Future<void> definir(String id, int minutos) async {
    await garantir();
    if (!mounted) return;
    final next = Map<String, int>.from(state);
    if (minutos < 0) {
      next.remove(id);
    } else {
      next[id] = minutos;
    }
    state = next;
    await _salvar();
  }

  Future<void> remover(String id) async {
    await definir(id, -1);
  }

  Future<void> _salvar() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_kMap, jsonEncode(state));
    } catch (_) {}
  }
}

final lembretesAgendaProvider =
    StateNotifierProvider<LembretesAgendaNotifier, Map<String, int>>(
      (ref) => LembretesAgendaNotifier(),
    );
