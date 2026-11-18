import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

void voltar(BuildContext context, {String fallback = '/client'}) {
  if (context.canPop()) {
    context.pop();
    return;
  }
  context.go(fallback);
}

String rotaNovaSolicitacao({
  String? prestadorId,
  String? prestadorNome,
  String? servicoTitulo,
  List<String> categoriasNomes = const [],
}) {
  return Uri(
    path: '/create-request',
    queryParameters: {
      if (categoriasNomes.isNotEmpty) 'categoriaNome': categoriasNomes,
      if (prestadorId != null && prestadorId.isNotEmpty)
        'prestadorId': prestadorId,
      if (prestadorNome != null && prestadorNome.isNotEmpty)
        'prestadorNome': prestadorNome,
      if (servicoTitulo != null && servicoTitulo.isNotEmpty)
        'servicoTitulo': servicoTitulo,
    },
  ).toString();
}
