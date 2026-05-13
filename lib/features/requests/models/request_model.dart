class RequestModel {
  final String id;
  final String titulo;
  final String descricao;
  final String categoriaId;
  final String? categoriaNome;
  final String enderecoId;
  final String? enderecoLabel;
  final String urgencia;
  final String status;
  final String clienteId;
  final String? clienteNome;
  final DateTime? criadoEm;
  final int? totalPropostas;

  const RequestModel({
    required this.id,
    required this.titulo,
    required this.descricao,
    required this.categoriaId,
    this.categoriaNome,
    required this.enderecoId,
    this.enderecoLabel,
    required this.urgencia,
    required this.status,
    required this.clienteId,
    this.clienteNome,
    this.criadoEm,
    this.totalPropostas,
  });

  factory RequestModel.fromJson(Map<String, dynamic> json) {
    final categoria = json['categoria'] as Map<String, dynamic>?;
    final endereco = json['endereco'] as Map<String, dynamic>?;
    final cliente = json['cliente'] as Map<String, dynamic>?;
    return RequestModel(
      id: json['id'] ?? '',
      titulo: json['titulo'] ?? '',
      descricao: json['descricao'] ?? '',
      categoriaId: categoria?['id'] ?? json['categoria_id'] ?? '',
      categoriaNome: categoria?['nome'],
      enderecoId: endereco?['id'] ?? json['endereco_id'] ?? '',
      enderecoLabel: endereco != null
          ? '${endereco['rua'] ?? ''}, ${endereco['numero'] ?? ''}'
          : null,
      urgencia: json['urgencia'] ?? 'MEDIA',
      status: json['status'] ?? 'ABERTA',
      clienteId: cliente?['id'] ?? json['cliente_id'] ?? '',
      clienteNome: cliente?['nome'],
      criadoEm: json['criado_em'] != null ? DateTime.tryParse(json['criado_em']) : null,
      totalPropostas: json['total_propostas'],
    );
  }
}
