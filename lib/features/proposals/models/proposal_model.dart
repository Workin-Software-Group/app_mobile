class ProposalModel {
  final String id;
  final String solicitacaoId;
  final String prestadorId;
  final String? prestadorNome;
  final String? prestadorFoto;
  final double? prestadorNota;
  final double valor;
  final int prazoDias;
  final String mensagem;
  final String status;
  final int rodadaNegociacao;
  final String? propostaPaiId;
  final DateTime? criadoEm;
  final String? solicitacaoTitulo;
  final String? solicitacaoStatus;
  final String? solicitacaoUrgencia;
  final String? clienteNome;

  const ProposalModel({
    required this.id,
    required this.solicitacaoId,
    required this.prestadorId,
    this.prestadorNome,
    this.prestadorFoto,
    this.prestadorNota,
    required this.valor,
    required this.prazoDias,
    required this.mensagem,
    required this.status,
    this.rodadaNegociacao = 1,
    this.propostaPaiId,
    this.criadoEm,
    this.solicitacaoTitulo,
    this.solicitacaoStatus,
    this.solicitacaoUrgencia,
    this.clienteNome,
  });

  factory ProposalModel.fromJson(Map<String, dynamic> json) {
    final prestador = json['prestador'] as Map<String, dynamic>?;
    final solicitacao = json['solicitacao'] as Map<String, dynamic>?;
    return ProposalModel(
      id: json['id']?.toString() ?? '',
      solicitacaoId: json['solicitacao_id']?.toString() ?? '',
      prestadorId: prestador?['id']?.toString() ?? json['prestador_id']?.toString() ?? '',
      prestadorNome: prestador?['nome'],
      prestadorFoto: prestador?['foto_perfil'],
      prestadorNota: prestador?['avaliacao']?.toDouble(),
      valor: (json['valor'] ?? 0).toDouble(),
      prazoDias: json['prazo_dias'] ?? 0,
      mensagem: json['mensagem'] ?? '',
      status: json['status'] ?? '',
      rodadaNegociacao: json['rodada_negociacao'] ?? 1,
      propostaPaiId: json['proposta_pai_id'],
      criadoEm: json['criado_em'] != null ? DateTime.tryParse(json['criado_em']) : null,
      solicitacaoTitulo: solicitacao?['titulo'],
      solicitacaoStatus: solicitacao?['status'],
      solicitacaoUrgencia: solicitacao?['urgencia'],
      clienteNome: solicitacao?['cliente_nome'],
    );
  }

  String get prazoLabel {
    if (prazoDias == 0) return 'hoje';
    if (prazoDias == 1) return 'amanhã';
    return 'em $prazoDias dias';
  }
}
