class RequestModel {
  final String id;
  final String titulo;
  final String descricao;
  final String categoriaId;
  final String? categoriaNome;
  final String enderecoId;
  final String? enderecoLabel;
  final String? enderecoBairro;
  final String? enderecoCidade;
  final String urgencia;
  final String status;
  final String clienteId;
  final String? clienteNome;
  final String? clienteFoto;
  final DateTime? criadoEm;
  final int? totalPropostas;
  final String? minhaPropostaId;

  const RequestModel({
    required this.id,
    required this.titulo,
    required this.descricao,
    required this.categoriaId,
    this.categoriaNome,
    required this.enderecoId,
    this.enderecoLabel,
    this.enderecoBairro,
    this.enderecoCidade,
    required this.urgencia,
    required this.status,
    required this.clienteId,
    this.clienteNome,
    this.clienteFoto,
    this.criadoEm,
    this.totalPropostas,
    this.minhaPropostaId,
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
      enderecoBairro: endereco?['bairro'],
      enderecoCidade: endereco?['cidade'],
      urgencia: json['urgencia'] ?? 'MEDIA',
      status: json['status'] ?? 'ABERTA',
      clienteId: cliente?['id'] ?? json['cliente_id'] ?? '',
      clienteNome: cliente?['nome'],
      clienteFoto: cliente?['foto_perfil'],
      criadoEm: json['criado_em'] != null
          ? DateTime.tryParse(json['criado_em'])
          : null,
      totalPropostas: json['total_propostas'],
      minhaPropostaId: (json['minha_proposta'] as Map<String, dynamic>?)?['id']
          ?.toString(),
    );
  }

  String get normalizedStatus {
    final value = status.trim().toUpperCase();
    return switch (value) {
      '' => 'ABERTA',
      'ABERTO' => 'ABERTA',
      'ATIVA' => 'ABERTA',
      'ATIVO' => 'ABERTA',
      'PUBLICADA' => 'ABERTA',
      'PUBLICADO' => 'ABERTA',
      'NEGOCIACAO' => 'EM_NEGOCIACAO',
      'EM NEGOCIACAO' => 'EM_NEGOCIACAO',
      'FINALIZADA' => 'FECHADA',
      'FINALIZADO' => 'FECHADA',
      'CONCLUIDA' => 'FECHADA',
      'CONCLUIDO' => 'FECHADA',
      'CANCELADO' => 'CANCELADA',
      _ => value,
    };
  }
}
