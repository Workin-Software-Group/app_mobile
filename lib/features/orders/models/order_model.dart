class OrderModel {
  final String id;
  final String codigoOs;
  final String status;
  final double valorFinal;
  final DateTime? dataAgendada;
  final DateTime? dataInicio;
  final DateTime? dataFim;
  final String? clienteNome;
  final String? clienteFoto;
  final String? prestadorNome;
  final String? prestadorFoto;
  final String? prestadorId;
  final String? chatId;
  final String? enderecoRua;
  final String? enderecoNumero;
  final String? enderecoBairro;
  final String? enderecoCidade;
  final String? enderecoEstado;
  final double? enderecoLat;
  final double? enderecoLng;
  final String? servicoTitulo;
  final String? propostaId;
  final bool clienteAprovou;

  const OrderModel({
    required this.id,
    required this.codigoOs,
    required this.status,
    required this.valorFinal,
    this.dataAgendada,
    this.dataInicio,
    this.dataFim,
    this.clienteNome,
    this.clienteFoto,
    this.prestadorNome,
    this.prestadorFoto,
    this.prestadorId,
    this.chatId,
    this.enderecoRua,
    this.enderecoNumero,
    this.enderecoBairro,
    this.enderecoCidade,
    this.enderecoEstado,
    this.enderecoLat,
    this.enderecoLng,
    this.servicoTitulo,
    this.propostaId,
    this.clienteAprovou = false,
  });

  factory OrderModel.fromJson(Map<String, dynamic> json) {
    final endereco = json['endereco'] as Map<String, dynamic>?;
    final cliente = json['cliente'] as Map<String, dynamic>?;
    final prestador = json['prestador'] as Map<String, dynamic>?;
    return OrderModel(
      id: json['id'] ?? '',
      codigoOs: json['codigo_os'] ?? '',
      status: json['status'] ?? '',
      valorFinal: (json['valor_final'] ?? 0).toDouble(),
      dataAgendada: json['data_agendada'] != null ? DateTime.tryParse(json['data_agendada']) : null,
      dataInicio: json['data_inicio'] != null ? DateTime.tryParse(json['data_inicio']) : null,
      dataFim: json['data_fim'] != null ? DateTime.tryParse(json['data_fim']) : null,
      clienteNome: cliente?['nome'],
      clienteFoto: cliente?['foto_perfil'],
      prestadorNome: prestador?['nome'],
      prestadorFoto: prestador?['foto_perfil'],
      prestadorId: prestador?['id'],
      chatId: json['chat_id'],
      enderecoRua: endereco?['rua'],
      enderecoNumero: endereco?['numero'],
      enderecoBairro: endereco?['bairro'],
      enderecoCidade: endereco?['cidade'],
      enderecoEstado: endereco?['estado'],
      enderecoLat: endereco?['latitude']?.toDouble(),
      enderecoLng: endereco?['longitude']?.toDouble(),
      servicoTitulo: json['servico_titulo'] ?? json['proposta']?['mensagem'],
      propostaId: json['proposta_id'],
      clienteAprovou: json['cliente_aprovou'] ?? false,
    );
  }

  String get enderecoCompleto {
    final parts = <String>[];
    if (enderecoRua != null) parts.add(enderecoRua!);
    if (enderecoNumero != null) parts.add(enderecoNumero!);
    if (enderecoBairro != null) parts.add(enderecoBairro!);
    if (enderecoCidade != null) parts.add(enderecoCidade!);
    return parts.join(', ');
  }

  bool get isActive => ['AGENDADO', 'EM_ANDAMENTO', 'CONCLUIDO'].contains(status);
  bool get isFinalizado => status == 'FINALIZADO';
  bool get isCancelado => status == 'CANCELADO';
}
