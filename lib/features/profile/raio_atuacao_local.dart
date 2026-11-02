import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../core/storage/secure_storage.dart';

class RaioGuardado {
  final int km;
  final bool confirmado;

  const RaioGuardado({required this.km, required this.confirmado});
}

int raioAtuacaoDe(Object? valor) {
  final numero = switch (valor) {
    num item => item.round(),
    String texto => int.tryParse(texto.trim()) ?? 10,
    _ => 10,
  };
  if (numero < 1) return 1;
  if (numero > 100) return 100;
  return numero;
}

class RaiosAtuacaoLocal {
  static const _chave = 'raios_atuacao_v1';

  static Future<Map<String, RaioGuardado>> ler() async {
    final prefs = await SharedPreferences.getInstance();
    final bruto = prefs.getString(await _chaveDoUsuario());
    if (bruto == null || bruto.isEmpty) return {};
    final json = jsonDecode(bruto);
    if (json is! Map) return {};
    final saida = <String, RaioGuardado>{};
    for (final entry in json.entries) {
      final valor = entry.value;
      if (valor is! Map) continue;
      saida[entry.key.toString()] = RaioGuardado(
        km: raioAtuacaoDe(valor['km']),
        confirmado: valor['confirmado'] == true,
      );
    }
    return saida;
  }

  static Future<void> gravar(
    String enderecoId,
    int km, {
    bool confirmado = false,
  }) async {
    final id = enderecoId.trim();
    if (id.isEmpty) return;
    final todos = await ler();
    todos[id] = RaioGuardado(km: raioAtuacaoDe(km), confirmado: confirmado);
    await _salvar(todos);
  }

  static Future<void> remover(String enderecoId) async {
    final id = enderecoId.trim();
    if (id.isEmpty) return;
    final todos = await ler();
    if (todos.remove(id) == null) return;
    await _salvar(todos);
  }

  static int escolher({
    required String id,
    required Map<String, dynamic> json,
    required Map<String, RaioGuardado> locais,
    required int padrao,
  }) {
    final guardado = locais[id];
    final temApi =
        json.containsKey('raio_atuacao_km') && json['raio_atuacao_km'] != null;
    if (guardado != null && !guardado.confirmado) return guardado.km;
    if (temApi) return raioAtuacaoDe(json['raio_atuacao_km']);
    return guardado?.km ?? padrao;
  }

  static bool respostaConfirmou(Object? data, int km) {
    final corpo = data is Map ? (data['data'] ?? data) : null;
    if (corpo is! Map) return false;
    final valor = corpo['raio_atuacao_km'];
    return valor is num && valor.round() == km;
  }

  static Future<String> _chaveDoUsuario() async {
    final userId = await SecureStorage.getUserId();
    return '${_chave}_${userId ?? ''}';
  }

  static Future<void> _salvar(Map<String, RaioGuardado> todos) async {
    final prefs = await SharedPreferences.getInstance();
    final json = {
      for (final entry in todos.entries)
        entry.key: {'km': entry.value.km, 'confirmado': entry.value.confirmado},
    };
    await prefs.setString(await _chaveDoUsuario(), jsonEncode(json));
  }
}
