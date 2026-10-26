import 'package:latlong2/latlong.dart';

class ProviderModel {
  final String id;
  final String userId;
  final String nome;
  final String? fotoPerfil;
  final String? descricao;
  final double avaliacao;
  final int totalAvaliacoes;
  final int totalServicos;
  final double taxaCancelamento;
  final int tempoRespostaMinutos;
  final bool isAtivo;
  final String? cidade;
  final String? estado;
  final double? distanciaKm;
  final double? precoFrom;
  final LatLng? location;
  final bool isVerificado;
  final List<String> categorias;

  const ProviderModel({
    required this.id,
    required this.userId,
    required this.nome,
    this.fotoPerfil,
    this.descricao,
    this.avaliacao = 0,
    this.totalAvaliacoes = 0,
    this.totalServicos = 0,
    this.taxaCancelamento = 0,
    this.tempoRespostaMinutos = 0,
    this.isAtivo = true,
    this.cidade,
    this.estado,
    this.distanciaKm,
    this.precoFrom,
    this.location,
    this.isVerificado = false,
    this.categorias = const [],
  });

  factory ProviderModel.fromJson(Map<String, dynamic> json) {
    final usuario = _asStringMap(json['usuario']);
    return ProviderModel(
      id: _asString(json['id']),
      userId: _asString(
        usuario?['id'] ?? json['usuario_id'] ?? json['user_id'],
      ),
      nome: _asString(usuario?['nome'] ?? json['nome'], fallback: 'Prestador'),
      fotoPerfil: _asNullableString(
        usuario?['foto_perfil'] ?? json['foto_perfil'],
      ),
      descricao: _asNullableString(json['descricao']),
      avaliacao: _asDouble(json['avaliacao']),
      totalAvaliacoes: _asInt(json['total_avaliacoes']),
      totalServicos: _asInt(json['total_servicos']),
      taxaCancelamento: _asDouble(json['taxa_cancelamento']),
      tempoRespostaMinutos: _asInt(json['tempo_resposta_minutos']),
      isAtivo: _asBool(json['is_ativo'], fallback: true),
      cidade: _asNullableString(json['cidade']),
      estado: _asNullableString(json['estado']),
      distanciaKm: _asNullableDouble(json['distancia_km']),
      precoFrom: _asNullableDouble(json['preco_from']),
      location: _parseLocation(json),
      isVerificado: _asBool(usuario?['is_verificado'] ?? json['is_verificado']),
      categorias: _asStringList(json['categorias']),
    );
  }

  static LatLng? _parseLocation(Map<String, dynamic> json) {
    final latitude = json['latitude'] ?? json['lat'];
    final longitude = json['longitude'] ?? json['lng'] ?? json['lon'];
    if (latitude == null || longitude == null) return null;
    final lat = latitude is num
        ? latitude.toDouble()
        : double.tryParse(latitude.toString());
    final lng = longitude is num
        ? longitude.toDouble()
        : double.tryParse(longitude.toString());
    if (lat == null || lng == null) return null;
    return LatLng(lat, lng);
  }

  static Map<String, dynamic>? _asStringMap(Object? value) => value is Map
      ? value.map((key, value) => MapEntry(key.toString(), value))
      : null;

  static String _asString(Object? value, {String fallback = ''}) {
    final text = value?.toString().trim();
    return text == null || text.isEmpty ? fallback : text;
  }

  static String? _asNullableString(Object? value) {
    final text = value?.toString().trim();
    return text == null || text.isEmpty ? null : text;
  }

  static double _asDouble(Object? value) => _asNullableDouble(value) ?? 0;

  static double? _asNullableDouble(Object? value) => switch (value) {
    num number => number.toDouble(),
    String text => double.tryParse(text.trim()),
    _ => null,
  };

  static int _asInt(Object? value) => switch (value) {
    int number => number,
    num number => number.toInt(),
    String text => num.tryParse(text.trim())?.toInt() ?? 0,
    _ => 0,
  };

  static bool _asBool(Object? value, {bool fallback = false}) =>
      switch (value) {
        bool boolean => boolean,
        num number => number != 0,
        String text when text.toLowerCase() == 'true' || text == '1' => true,
        String text when text.toLowerCase() == 'false' || text == '0' => false,
        _ => fallback,
      };

  static List<String> _asStringList(Object? value) => value is List
      ? value.map(_asNullableString).whereType<String>().toList(growable: false)
      : const [];

  String get tempoRespostaLabel {
    if (tempoRespostaMinutos < 60) return '${tempoRespostaMinutos}min';
    return '${(tempoRespostaMinutos / 60).round()}h';
  }

  String get distanciaLabel {
    if (distanciaKm == null) return '';
    if (distanciaKm! < 1) return '${(distanciaKm! * 1000).round()}m';
    return '${distanciaKm!.toStringAsFixed(1)}km';
  }
}
