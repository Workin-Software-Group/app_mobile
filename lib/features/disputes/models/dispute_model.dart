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
    final cliente = json['cliente'] as Map<String, dynamic>?;
    final prestador = json['prestador'] as Map<String, dynamic>?;
    final os = json['ordem_servico'] as Map<String, dynamic>?;

    return DisputeModel(
      id: json['id'] ?? '',
      codigoDisputa: json['codigo_disputa'] ?? 'DSP-${json['id']?.substring(0, 8) ?? '0000'}',
      ordemServicoId: json['ordem_servico_id'] ?? os?['id'] ?? '',
      codigoOs: os?['codigo_os'] ?? json['codigo_os'] ?? '',
      status: json['status'] ?? 'ABERTA',
      motivo: json['motivo'] ?? '',
      clienteNome: cliente?['nome'] ?? 'Cliente',
      clienteFoto: cliente?['foto_perfil'],
      prestadorNome: prestador?['nome'] ?? 'Prestador',
      prestadorFoto: prestador?['foto_perfil'],
      valorEmRetencao: (json['valor_em_retencao'] ?? json['valor'] ?? 0).toDouble(),
      resolucao: json['resolucao'],
      criadoEm: json['criado_em'] != null ? DateTime.tryParse(json['criado_em']) : null,
      resolvidoEm: json['resolvido_em'] != null ? DateTime.tryParse(json['resolvido_em']) : null,
      timeline: (json['timeline'] as List<dynamic>? ?? [])
          .map((e) => DisputeEvent.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }

  String get statusLabel => switch (status) {
    'EM_ANALISE' => 'Em análise',
    'FINALIZADA' => 'Finalizada',
    _ => 'Aberta',
  };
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
    titulo: json['titulo'] ?? '',
    descricao: json['descricao'] ?? '',
    tipo: json['tipo'] ?? '',
    criadoEm: json['criado_em'] != null ? DateTime.tryParse(json['criado_em']) : null,
    concluido: json['concluido'] ?? false,
  );
}
