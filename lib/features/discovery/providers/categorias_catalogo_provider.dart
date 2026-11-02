import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../../core/utils/texto.dart';

final categoriasCatalogoProvider = FutureProvider.autoDispose<List<String>>((
  ref,
) async {
  final res = await ApiClient.dio.get('/categories');
  final nomes = nomesDasCategorias(res.data);
  final link = ref.keepAlive();
  final timer = Timer(const Duration(minutes: 10), link.close);
  ref.onDispose(timer.cancel);
  return nomes;
});

String chaveDaCategoria(String nome) => semAcento(nome.trim().toLowerCase());

List<String> nomesDasCategorias(Object? payload) {
  final data = payload is Map ? payload['data'] ?? payload : payload;
  final list = data is Map
      ? data['categories'] ?? data['categorias'] ?? data['data']
      : data;
  if (list is! List) return const [];

  final nomes = <String>[];
  final vistos = <String>{};
  for (final item in list) {
    final nome = switch (item) {
      Map map => (map['nome'] ?? map['name'] ?? '').toString().trim(),
      String text => text.trim(),
      _ => '',
    };
    if (nome.isEmpty || nome.contains(',')) continue;
    if (!vistos.add(chaveDaCategoria(nome))) continue;
    nomes.add(nome);
  }
  return nomes;
}

List<String> categoriasForaDaSelecao(
  Iterable<String> todas,
  Iterable<String> selecionadas,
) {
  final ocupadas = selecionadas
      .where((nome) => nome.trim().isNotEmpty)
      .map(chaveDaCategoria)
      .toSet();
  return [
    for (final nome in todas)
      if (nome.trim().isNotEmpty &&
          !ocupadas.contains(chaveDaCategoria(nome)))
        nome.trim(),
  ];
}

/// Troca cada nome pelo nome do [catalogo] equivalente (sem diferenciar
/// maiúsculas e acentos), pois o backend não ignora acentos no filtro.
List<String> categoriasCanonicas(
  Iterable<String> nomes,
  Iterable<String> catalogo,
) {
  final porChave = {
    for (final nome in catalogo) chaveDaCategoria(nome): nome.trim(),
  };
  final vistos = <String>{};
  return [
    for (final nome in nomes)
      if (nome.trim().isNotEmpty && vistos.add(chaveDaCategoria(nome)))
        porChave[chaveDaCategoria(nome)] ?? nome.trim(),
  ];
}
