import 'dart:convert';

class AreasPublicas {
  final String bio;
  final List<Map<String, dynamic>> areas;

  const AreasPublicas({required this.bio, required this.areas});
}

const _marcaInicio = '[[areas:';
const _marcaFim = ']]';

AreasPublicas lerAreasPublicas(String? texto) {
  final bruto = texto?.trim() ?? '';
  final inicio = bruto.lastIndexOf(_marcaInicio);
  if (inicio < 0 || !bruto.endsWith(_marcaFim)) {
    return AreasPublicas(bio: bruto, areas: const []);
  }
  final codigo = bruto.substring(inicio + _marcaInicio.length, bruto.length - _marcaFim.length);
  try {
    final json = jsonDecode(utf8.decode(base64Decode(codigo)));
    if (json is! List) return AreasPublicas(bio: bruto, areas: const []);
    final areas = json
        .whereType<Map>()
        .map((item) => item.map((key, value) => MapEntry(key.toString(), value)))
        .toList(growable: false);
    return AreasPublicas(
      bio: bruto.substring(0, inicio).trim(),
      areas: areas,
    );
  } catch (_) {
    return AreasPublicas(bio: bruto, areas: const []);
  }
}

String bioComAreas(String? bio, List<Map<String, dynamic>> areas) {
  final limpa = lerAreasPublicas(bio).bio;
  if (areas.isEmpty) return limpa;
  final codigo = base64Encode(utf8.encode(jsonEncode(areas)));
  return limpa.isEmpty ? '$_marcaInicio$codigo$_marcaFim' : '$limpa\n$_marcaInicio$codigo$_marcaFim';
}
