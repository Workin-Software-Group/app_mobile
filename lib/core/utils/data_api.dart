// O backend grava datas em UTC sem fuso ("2026-10-11T01:30:00"). O Dart leria
// isso como horário local, então tratamos a ausência de fuso como UTC.

final _temFuso = RegExp(r'(Z|[+-]\d{2}:?\d{2})$', caseSensitive: false);

/// Converte uma data da API para horário local. Strings sem fuso são UTC.
DateTime? dataDaApi(Object? valor) {
  if (valor is DateTime) return valor;
  if (valor is! String) return null;
  final texto = valor.trim();
  if (texto.isEmpty) return null;
  final comFuso = _temFuso.hasMatch(texto) || !texto.contains('T')
      ? texto
      : '${texto}Z';
  return DateTime.tryParse(comFuso)?.toLocal();
}
