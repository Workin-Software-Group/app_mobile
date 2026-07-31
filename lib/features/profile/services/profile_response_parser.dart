Object? profileDataFromResponse(Object? responseData) =>
    responseData is Map ? responseData['data'] ?? responseData : responseData;

Map<String, dynamic> profileMapFromResponse(Object? responseData) {
  final data = profileDataFromResponse(responseData);
  if (data is Map) return Map<String, dynamic>.from(data);
  throw const FormatException('Resposta de perfil invalida.');
}

List<Map<String, dynamic>> profileListFromResponse(
  Object? responseData,
  String key,
) {
  final data = profileDataFromResponse(responseData);
  final list = data is Map ? data[key] ?? data['data'] : data;
  if (list is! List) throw const FormatException('Lista de perfil invalida.');
  return list
      .whereType<Map>()
      .map((item) => Map<String, dynamic>.from(item))
      .toList(growable: false);
}

String profileString(Object? value, {String fallback = ''}) {
  final text = value?.toString().trim();
  return text == null || text.isEmpty ? fallback : text;
}

String? profileNullableString(Object? value) {
  final text = value?.toString().trim();
  return text == null || text.isEmpty ? null : text;
}

double profileDouble(Object? value, {double fallback = 0}) => switch (value) {
  num number => number.toDouble(),
  String text => double.tryParse(text.trim()) ?? fallback,
  _ => fallback,
};

bool profileBool(Object? value, {bool fallback = false}) => switch (value) {
  bool boolean => boolean,
  num number => number != 0,
  String text when text.toLowerCase() == 'true' || text == '1' => true,
  String text when text.toLowerCase() == 'false' || text == '0' => false,
  _ => fallback,
};
