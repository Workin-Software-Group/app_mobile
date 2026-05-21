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
    this.distanciaKm,
    this.precoFrom,
    this.location,
    this.isVerificado = false,
    this.categorias = const [],
  });

  factory ProviderModel.fromJson(Map<String, dynamic> json) {
    final usuario = json['usuario'] as Map<String, dynamic>?;
    return ProviderModel(
      id: json['id'] ?? '',
      userId: usuario?['id'] ?? json['usuario_id'] ?? json['user_id'] ?? '',
      nome: usuario?['nome'] ?? json['nome'] ?? 'Prestador',
      fotoPerfil: usuario?['foto_perfil'] ?? json['foto_perfil'],
      descricao: json['descricao'],
      avaliacao: (json['avaliacao'] ?? 0).toDouble(),
      totalAvaliacoes: json['total_avaliacoes'] ?? 0,
      totalServicos: json['total_servicos'] ?? 0,
      taxaCancelamento: (json['taxa_cancelamento'] ?? 0).toDouble(),
      tempoRespostaMinutos: json['tempo_resposta_minutos'] ?? 0,
      isAtivo: json['is_ativo'] ?? true,
      cidade: json['cidade'],
      distanciaKm: json['distancia_km']?.toDouble(),
      precoFrom: json['preco_from']?.toDouble(),
      location: _parseLocation(json),
      isVerificado: usuario?['is_verificado'] ?? json['is_verificado'] ?? false,
      categorias:
          (json['categorias'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          [],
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
