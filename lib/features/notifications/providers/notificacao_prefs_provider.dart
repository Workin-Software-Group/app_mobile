import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/notificacao_prefs.dart';

const _kNotif = 'notificacoes_habilitadas';

class NotificacaoPrefsNotifier extends StateNotifier<NotificacaoPrefs> {
  NotificacaoPrefsNotifier() : super(const NotificacaoPrefs()) {
    _carregar();
  }

  Future<void> _carregar() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (!mounted) return;
      state = NotificacaoPrefs(habilitadas: prefs.getBool(_kNotif) ?? true);
    } catch (_) {}
  }

  Future<void> setHabilitadas(bool habilitadas) async {
    state = state.copyWith(habilitadas: habilitadas);
    await _salvar();
  }

  Future<void> _salvar() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_kNotif, state.habilitadas);
    } catch (_) {}
  }
}

final notificacaoPrefsProvider =
    StateNotifierProvider<NotificacaoPrefsNotifier, NotificacaoPrefs>(
      (ref) => NotificacaoPrefsNotifier(),
    );
