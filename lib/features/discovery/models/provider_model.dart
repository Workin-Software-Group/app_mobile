import 'package:latlong2/latlong.dart';

import '../areas_publicas.dart';

class AreaAtendimento {
  final String? apelido;
  final String? bairro;
  final String? cidade;
  final String? estado;
  final bool principal;
  final int? raioKm;

  const AreaAtendimento({
    this.apelido,
    this.bairro,
    this.cidade,
    this.estado,
    this.principal = false,
    this.raioKm,
  });

  factory AreaAtendimento.fromJson(Map<String, dynamic> json) {
    final raio = json['raio_atuacao_km'];
    return AreaAtendimento(
      apelido: ProviderModel._asNullableString(json['apelido']),
      bairro: ProviderModel._asNullableString(json['bairro']),
      cidade: ProviderModel._asNullableString(json['cidade']),
      estado: ProviderModel._asNullableString(json['estado']),
      principal: ProviderModel._asBool(json['is_principal']),
      raioKm: raio == null ? null : ProviderModel._asInt(raio),
    );
  }

  String? get cidadeEstado {
    final texto = [
      ProviderModel._limpo(cidade),
      ProviderModel._limpo(estado),
    ].whereType<String>().join('-');
    return texto.isEmpty ? null : texto;
  }

  String? get rotulo {
    final local = cidadeEstado;
    final texto = [
      ProviderModel._limpo(bairro),
      ?local,
    ].whereType<String>().join(' · ');
    return texto.isEmpty ? null : texto;
  }

  /// Uma entrada por cidade e estado. A repetida fica de fora e o raio
  /// exibido é o da área principal daquela cidade.
  static List<AreaAtendimento> porCidadeEstado(List<AreaAtendimento> areas) {
    final porLocal = <String, AreaAtendimento>{};
    for (final area in areas) {
      if (area.cidadeEstado == null) continue;
      final chave = '${_chave(area.cidade)}|${_chave(area.estado)}';
      final atual = porLocal[chave];
      if (atual == null) {
        porLocal[chave] = AreaAtendimento(
          cidade: area.cidade,
          estado: area.estado,
          principal: area.principal,
          raioKm: area.raioKm,
        );
        continue;
      }
      final base = area.principal ? area : atual;
      porLocal[chave] = AreaAtendimento(
        cidade: base.cidade,
        estado: base.estado,
        principal: atual.principal || area.principal,
        raioKm: area.principal
            ? area.raioKm ?? atual.raioKm
            : atual.raioKm ?? area.raioKm,
      );
    }
    return List<AreaAtendimento>.unmodifiable(porLocal.values);
  }

  static String _chave(String? valor) {
    return (valor ?? '').trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');
  }
}

class ProviderModel {
  final String id;
  final String userId;
  final String nome;
  final String? fotoPerfil;
  final String? fotoCapa;
  final String? descricao;
  final double avaliacao;
  final int totalAvaliacoes;
  final int totalServicos;
  final double taxaCancelamento;
  final int tempoRespostaMinutos;
  final bool isAtivo;
  final String? bairro;
  final String? cidade;
  final String? estado;
  final double? distanciaKm;
  final double? precoFrom;
  final LatLng? location;
  final bool isVerificado;
  final bool isPremium;
  final List<String> categorias;
  final List<String> certificados;
  final List<AreaAtendimento> areas;

  const ProviderModel({
    required this.id,
    required this.userId,
    required this.nome,
    this.fotoPerfil,
    this.fotoCapa,
    this.descricao,
    this.avaliacao = 0,
    this.totalAvaliacoes = 0,
    this.totalServicos = 0,
    this.taxaCancelamento = 0,
    this.tempoRespostaMinutos = 0,
    this.isAtivo = true,
    this.bairro,
    this.cidade,
    this.estado,
    this.distanciaKm,
    this.precoFrom,
    this.location,
    this.isVerificado = false,
    this.isPremium = false,
    this.categorias = const [],
    this.certificados = const [],
    this.areas = const [],
  });

  factory ProviderModel.fromJson(Map<String, dynamic> json) {
    final usuario = _asStringMap(json['usuario']);
    final publicadas = lerAreasPublicas(json['descricao']?.toString());
    return ProviderModel(
      id: _asString(json['id']),
      userId: _asString(
        usuario?['id'] ?? json['usuario_id'] ?? json['user_id'],
      ),
      nome: _asString(usuario?['nome'] ?? json['nome'], fallback: 'Prestador'),
      fotoPerfil: _asNullableString(
        usuario?['foto_perfil'] ?? json['foto_perfil'],
      ),
      fotoCapa: _asNullableString(json['foto_capa']),
      descricao: _asNullableString(publicadas.bio),
      avaliacao: _asDouble(json['avaliacao']),
      totalAvaliacoes: _asInt(json['total_avaliacoes']),
      totalServicos: _asInt(json['total_servicos']),
      taxaCancelamento: _asDouble(json['taxa_cancelamento']),
      tempoRespostaMinutos: _asInt(json['tempo_resposta_minutos']),
      isAtivo: _asBool(json['is_ativo'], fallback: true),
      bairro: _asNullableString(json['bairro']),
      cidade: _asNullableString(json['cidade']),
      estado: _asNullableString(json['estado']),
      distanciaKm: _asNullableDouble(json['distancia_km']),
      precoFrom: _asNullableDouble(json['preco_from']),
      location: _parseLocation(json),
      isVerificado: _asBool(usuario?['is_verificado'] ?? json['is_verificado']),
      isPremium: _asBool(usuario?['is_premium'] ?? json['is_premium']),
      categorias: _categoriasAtuacao(json),
      certificados: _certificadosAprovados(json['certificados']),
      areas: _areasAtendimento(json, publicadas.areas),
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

  static List<String> _certificadosAprovados(Object? value) {
    if (value is! List) return const [];
    final nomes = <String>[];
    for (final item in value) {
      final nome = item is Map
          ? _asNullableString(item['categoria'] ?? item['nome'])
          : _asNullableString(item);
      if (nome == null) continue;
      final repetido = nomes.any(
        (atual) => atual.toLowerCase() == nome.toLowerCase(),
      );
      if (!repetido) nomes.add(nome);
    }
    return List<String>.unmodifiable(nomes);
  }

  static List<String> _categoriasAtuacao(Map<String, dynamic> json) {
    final nomes = <String>[];
    void adicionar(Object? valor) {
      final texto = _asNullableString(valor);
      if (texto == null) return;
      final repetida = nomes.any(
        (item) => item.toLowerCase() == texto.toLowerCase(),
      );
      if (!repetida) nomes.add(texto);
    }

    final minhas = json['minhas_categorias'];
    if (minhas is List) {
      for (final item in minhas) {
        adicionar(item is Map ? item['nome'] : item);
      }
    }
    for (final nome in _asStringList(json['categorias'])) {
      adicionar(nome);
    }
    return List<String>.unmodifiable(nomes);
  }

  static List<AreaAtendimento> _areasAtendimento(
    Map<String, dynamic> json,
    List<Map<String, dynamic>> publicadas,
  ) {
    final lista = json['areas'];
    final origem = lista is List && lista.isNotEmpty ? lista : publicadas;
    if (origem.isNotEmpty) {
      final areas = origem
          .whereType<Map>()
          .map(
            (item) => AreaAtendimento.fromJson(
              item.map((key, value) => MapEntry(key.toString(), value)),
            ),
          )
          .where((area) => area.rotulo != null)
          .toList(growable: false);
      if (areas.isNotEmpty) return List<AreaAtendimento>.unmodifiable(areas);
    }
    final unica = AreaAtendimento(
      bairro: _asNullableString(json['bairro']),
      cidade: _asNullableString(json['cidade']),
      estado: _asNullableString(json['estado']),
      principal: true,
    );
    return unica.rotulo == null
        ? const []
        : List<AreaAtendimento>.unmodifiable([unica]);
  }

  String? get localAtendimento {
    final cidadeEstado = [
      _limpo(cidade),
      _limpo(estado),
    ].whereType<String>().join('-');
    final texto = [
      _limpo(bairro),
      if (cidadeEstado.isNotEmpty) cidadeEstado,
    ].whereType<String>().join(' · ');
    return texto.isEmpty ? null : texto;
  }

  static String? _limpo(String? valor) {
    final texto = valor?.trim();
    if (texto == null || texto.isEmpty) return null;
    return texto;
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
