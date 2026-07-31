List<Map<String, dynamic>> parseReviewList(Object? responseData, String key) {
  final data = responseData is Map
      ? responseData['data'] ?? responseData
      : responseData;
  final list = data is Map ? data[key] ?? data['data'] : data;
  if (list is! List) {
    throw const FormatException('Lista de avaliacoes invalida.');
  }
  return list
      .whereType<Map>()
      .map((item) => Map<String, dynamic>.from(item))
      .toList(growable: false);
}
