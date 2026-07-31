List<Map<String, dynamic>> parseNotificationList(Object? responseData) {
  final data = responseData is Map
      ? responseData['data'] ?? responseData
      : responseData;
  final list = data is Map ? data['notifications'] ?? data : data;

  if (list is! List) {
    throw const FormatException('Lista de notificacoes invalida.');
  }
  return list
      .whereType<Map>()
      .map((item) => Map<String, dynamic>.from(item))
      .toList(growable: false);
}
