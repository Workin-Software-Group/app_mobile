Map<String, dynamic> homeMapFromPayload(Object? payload) {
  final data = homeDataFromPayload(payload);
  if (data is Map) return Map<String, dynamic>.from(data);
  throw const FormatException('Resposta da home invalida.');
}

List<Map<String, dynamic>> homeListFromPayload(Object? payload, String key) {
  final data = homeDataFromPayload(payload);
  final list = data is Map ? data[key] : data;
  if (list is! List) return const [];

  return list
      .whereType<Map>()
      .map((item) => Map<String, dynamic>.from(item))
      .toList(growable: false);
}

Object? homeDataFromPayload(Object? payload) =>
    payload is Map ? payload['data'] ?? payload : payload;

double homeDoubleFromValue(Object? value) => switch (value) {
  num number => number.toDouble(),
  String text => double.tryParse(text.trim()) ?? 0,
  _ => 0,
};

int homeIntFromValue(Object? value) => switch (value) {
  int number => number,
  num number => number.toInt(),
  String text => num.tryParse(text.trim())?.toInt() ?? 0,
  _ => 0,
};

bool homeBoolFromValue(Object? value, {bool fallback = false}) =>
    switch (value) {
      bool boolean => boolean,
      num number => number != 0,
      String text when text.toLowerCase() == 'true' || text == '1' => true,
      String text when text.toLowerCase() == 'false' || text == '0' => false,
      _ => fallback,
    };

String homeStringFromValue(Object? value, {String fallback = ''}) {
  final text = value?.toString().trim();
  return text == null || text.isEmpty ? fallback : text;
}
