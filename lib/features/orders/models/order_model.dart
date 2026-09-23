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
    final endereco = _asStringMap(json['endereco']);
    final cliente = _asStringMap(json['cliente']);
    final prestador = _asStringMap(json['prestador']);
    final proposta = _asStringMap(json['proposta']);
    return OrderModel(
      id: _asString(json['id']),
      codigoOs: _asString(json['codigo_os']),
      status: _asString(json['status']),
      valorFinal: _asDouble(json['valor_final']),
      dataAgendada: _asDateTime(json['data_agendada']),
      dataInicio: _asDateTime(json['data_inicio']),
      dataFim: _asDateTime(json['data_fim']),
      clienteNome: _asNullableString(cliente?['nome']),
      clienteFoto: _asNullableString(cliente?['foto_perfil']),
      prestadorNome: _asNullableString(prestador?['nome']),
      prestadorFoto: _asNullableString(prestador?['foto_perfil']),
      prestadorId: _asNullableString(prestador?['id']),
      chatId: _asNullableString(json['chat_id']),
      enderecoRua: _asNullableString(endereco?['rua']),
      enderecoNumero: _asNullableString(endereco?['numero']),
      enderecoBairro: _asNullableString(endereco?['bairro']),
      enderecoCidade: _asNullableString(endereco?['cidade']),
      enderecoEstado: _asNullableString(endereco?['estado']),
      enderecoLat: _asNullableDouble(endereco?['latitude']),
      enderecoLng: _asNullableDouble(endereco?['longitude']),
      servicoTitulo: _asNullableString(
        json['servico_titulo'] ?? proposta?['mensagem'],
      ),
      propostaId: _asNullableString(json['proposta_id']),
      clienteAprovou: _asBool(json['cliente_aprovou']),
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

  bool get isActive => [
    'PAGAMENTO_CONFIRMADO',
    'AGENDADO',
    'EM_ANDAMENTO',
    'CONCLUIDO',
  ].contains(status);
  bool get isFinalizado => status == 'FINALIZADO';
  bool get isCancelado => status == 'CANCELADO';
}

Map<String, dynamic>? _asStringMap(Object? value) => value is Map
    ? value.map((key, value) => MapEntry(key.toString(), value))
    : null;

String _asString(Object? value) => value?.toString().trim() ?? '';

String? _asNullableString(Object? value) {
  final text = value?.toString().trim();
  return text == null || text.isEmpty ? null : text;
}

double _asDouble(Object? value) => _asNullableDouble(value) ?? 0;

double? _asNullableDouble(Object? value) => switch (value) {
  num number => number.toDouble(),
  String text => double.tryParse(text.trim()),
  _ => null,
};

DateTime? _asDateTime(Object? value) => value is DateTime
    ? value
    : value is String
    ? DateTime.tryParse(value)
    : null;

bool _asBool(Object? value) => switch (value) {
  bool boolean => boolean,
  num number => number != 0,
  String text when text.toLowerCase() == 'true' || text == '1' => true,
  _ => false,
};
