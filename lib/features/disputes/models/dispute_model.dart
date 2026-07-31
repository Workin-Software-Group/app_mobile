class DisputeModel {
  final String id;
  final String codigoDisputa;
  final String ordemServicoId;
  final String codigoOs;
  final String status; // ABERTA | EM_ANALISE | FINALIZADA
  final String motivo;
  final String clienteNome;
  final String? clienteFoto;
  final String prestadorNome;
  final String? prestadorFoto;
  final double valorEmRetencao;
  final String? resolucao; // FAVOR_CLIENTE | FAVOR_PRESTADOR | DIVIDIDO
  final DateTime? criadoEm;
  final DateTime? resolvidoEm;
  final List<DisputeEvent> timeline;

  const DisputeModel({
    required this.id,
    required this.codigoDisputa,
    required this.ordemServicoId,
    required this.codigoOs,
    required this.status,
    required this.motivo,
    required this.clienteNome,
    this.clienteFoto,
    required this.prestadorNome,
    this.prestadorFoto,
    required this.valorEmRetencao,
    this.resolucao,
    this.criadoEm,
    this.resolvidoEm,
    this.timeline = const [],
  });

  factory DisputeModel.fromJson(Map<String, dynamic> json) {
    final cliente = _asStringMap(json['cliente']);
    final prestador = _asStringMap(json['prestador']);
    final ordemServico = _asStringMap(json['ordem_servico']);
    final id = _asString(json['id']);

    return DisputeModel(
      id: id,
      codigoDisputa: _asString(
        json['codigo_disputa'],
        fallback: 'DSP-${_codigoCurto(id)}',
      ),
      ordemServicoId: _asString(
        json['ordem_servico_id'] ?? ordemServico?['id'],
      ),
      codigoOs: _asString(ordemServico?['codigo_os'] ?? json['codigo_os']),
      status: _asString(json['status'], fallback: 'ABERTA'),
      motivo: _asString(json['motivo']),
      clienteNome: _asString(cliente?['nome'], fallback: 'Cliente'),
      clienteFoto: _asNullableString(cliente?['foto_perfil']),
      prestadorNome: _asString(prestador?['nome'], fallback: 'Prestador'),
      prestadorFoto: _asNullableString(prestador?['foto_perfil']),
      valorEmRetencao: _asDouble(json['valor_em_retencao'] ?? json['valor']),
      resolucao: _asNullableString(json['resolucao']),
      criadoEm: _asDateTime(json['criado_em']),
      resolvidoEm: _asDateTime(json['resolvido_em']),
      timeline: _asEventList(json['timeline']),
    );
  }

  DisputeModel comTimeline(List<DisputeEvent> eventos) => DisputeModel(
    id: id,
    codigoDisputa: codigoDisputa,
    ordemServicoId: ordemServicoId,
    codigoOs: codigoOs,
    status: status,
    motivo: motivo,
    clienteNome: clienteNome,
    clienteFoto: clienteFoto,
    prestadorNome: prestadorNome,
    prestadorFoto: prestadorFoto,
    valorEmRetencao: valorEmRetencao,
    resolucao: resolucao,
    criadoEm: criadoEm,
    resolvidoEm: resolvidoEm,
    timeline: List.unmodifiable(eventos),
  );

  String get statusLabel => switch (status) {
    'EM_ANALISE' => 'Em análise',
    'FINALIZADA' => 'Finalizada',
    _ => 'Aberta',
  };

  static String _codigoCurto(String id) {
    if (id.isEmpty) return '0000';
    return id.substring(0, id.length.clamp(0, 8));
  }

  static List<DisputeEvent> _asEventList(Object? value) => value is List
      ? value
            .whereType<Map>()
            .map((item) => Map<String, dynamic>.from(item))
            .map(DisputeEvent.fromJson)
            .toList(growable: false)
      : const [];
}

class DisputeEvent {
  final String titulo;
  final String descricao;
  final String tipo; // ABERTA | EVIDENCIA | MEDIACAO | DECISAO
  final DateTime? criadoEm;
  final bool concluido;

  const DisputeEvent({
    required this.titulo,
    required this.descricao,
    required this.tipo,
    this.criadoEm,
    required this.concluido,
  });

  factory DisputeEvent.fromJson(Map<String, dynamic> json) => DisputeEvent(
    titulo: _asString(json['titulo']),
    descricao: _asString(json['descricao']),
    tipo: _asString(json['tipo']),
    criadoEm: _asDateTime(json['criado_em']),
    concluido: _asBool(json['concluido']),
  );
}

Map<String, dynamic>? _asStringMap(Object? value) => value is Map
    ? value.map((key, value) => MapEntry(key.toString(), value))
    : null;

String _asString(Object? value, {String fallback = ''}) {
  final texto = value?.toString().trim();
  return texto == null || texto.isEmpty ? fallback : texto;
}

String? _asNullableString(Object? value) {
  final texto = value?.toString().trim();
  return texto == null || texto.isEmpty ? null : texto;
}

double _asDouble(Object? value) => switch (value) {
  num numero => numero.toDouble(),
  String texto => double.tryParse(texto.trim()) ?? 0,
  _ => 0,
};

DateTime? _asDateTime(Object? value) => value is DateTime
    ? value
    : value is String
    ? DateTime.tryParse(value)
    : null;

bool _asBool(Object? value) => switch (value) {
  bool booleano => booleano,
  num numero => numero != 0,
  String texto when texto.toLowerCase() == 'true' || texto == '1' => true,
  _ => false,
};
