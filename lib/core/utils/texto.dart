/// Padroniza o nome da cidade para enviar ao backend ("são Paulo" -> "São Paulo").
String? capitalizarCidade(String? valor) {
  const conectores = {'de', 'da', 'do', 'das', 'dos', 'e'};
  final palavras = (valor ?? '')
      .trim()
      .split(RegExp(r'\s+'))
      .where((palavra) => palavra.isNotEmpty)
      .toList();
  if (palavras.isEmpty) return null;
  final partes = <String>[];
  for (var i = 0; i < palavras.length; i++) {
    final palavra = palavras[i];
    if (i > 0 && conectores.contains(palavra.toLowerCase())) {
      partes.add(palavra.toLowerCase());
      continue;
    }
    partes.add(palavra[0].toUpperCase() + palavra.substring(1));
  }
  return partes.join(' ');
}

/// Remove acentos comuns do português (para buscas e comparações).
String semAcento(String s) {
  const de = 'áàâãäéèêëíìîïóòôõöúùûüçÁÀÂÃÄÉÈÊËÍÌÎÏÓÒÔÕÖÚÙÛÜÇ';
  const para = 'aaaaaeeeeiiiiooooouuuucAAAAAEEEEIIIIOOOOOUUUUC';
  final b = StringBuffer();
  for (final c in s.split('')) {
    final i = de.indexOf(c);
    b.write(i < 0 ? c : para[i]);
  }
  return b.toString();
}
