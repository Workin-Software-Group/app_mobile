class NotificationModel {
  final String id;
  final String titulo;
  final String corpo;
  final String tipo;
  final bool lida;

  /// Destino no app, ex.: `ordem_cliente`, `chat_prestador`, `verificacao`.
  final String? entidade;
  final String? entidadeId;
  final DateTime? criadoEm;

  const NotificationModel({
    required this.id,
    required this.titulo,
    required this.corpo,
    required this.tipo,
    required this.lida,
    this.entidade,
    this.entidadeId,
    this.criadoEm,
  });

  factory NotificationModel.fromJson(Map<String, dynamic> json) =>
      NotificationModel(
        id: _asString(json['id']),
        titulo: _asString(json['titulo']),
        corpo: _asString(json['corpo']),
        tipo: _asString(json['tipo']),
        lida: _asBool(json['lida']),
        entidade: _asNullableString(json['entidade']),
        entidadeId: _asNullableString(json['entidade_id']),
        criadoEm: _asDateTime(json['criado_em']),
      );
}

String _asString(Object? value) => value?.toString().trim() ?? '';

String? _asNullableString(Object? value) {
  final text = value?.toString().trim();
  return text == null || text.isEmpty ? null : text;
}

bool _asBool(Object? value) => switch (value) {
  bool boolean => boolean,
  num number => number != 0,
  String text when text.toLowerCase() == 'true' || text == '1' => true,
  _ => false,
};

DateTime? _asDateTime(Object? value) => value is DateTime
    ? value
    : value is String
    ? DateTime.tryParse(value)
    : null;
