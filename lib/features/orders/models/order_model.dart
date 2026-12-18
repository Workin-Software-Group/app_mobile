import '../../../core/utils/data_api.dart';

class OrderModel {
  final String id;
  final String codigoOs;
  final String status;
  final double valorFinal;
  final DateTime? dataAgendada;
  final DateTime? dataAtendimento;
  final String? horaAtendimento;
  final DateTime? inicioAtendimento;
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
  final int? duracaoMinutos;

  /// Quando a OS foi criada (agrupa a lista por dia).
  final DateTime? criadoEm;

  const OrderModel({
    required this.id,
    required this.codigoOs,
    required this.status,
    required this.valorFinal,
    this.dataAgendada,
    this.dataAtendimento,
    this.horaAtendimento,
    this.inicioAtendimento,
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
    this.duracaoMinutos,
    this.criadoEm,
  });

  factory OrderModel.fromJson(Map<String, dynamic> json) {
    final endereco = _asStringMap(json['endereco']);
    final cliente = _asStringMap(json['cliente']);
    final prestador = _asStringMap(json['prestador']);
    final proposta = _asStringMap(json['proposta']);
    return OrderModel(
      id: _asString(json['id'] ?? json['ordem_servico_id'] ?? json['ordem_id']),
      codigoOs: _asString(json['codigo_os']),
      status: _asString(json['status']),
      valorFinal: _asDouble(json['valor_final']),
      dataAgendada: _asDateTime(
        json['data_agendada'] ??
            json['data_agendamento'] ??
            json['agendado_em'],
      ),
      dataInicio: _asDateTime(json['data_inicio']),
      dataAtendimento: DateTime.tryParse(_asString(json['data_atendimento'])),
      horaAtendimento: _asNullableString(json['hora_atendimento']),
      inicioAtendimento: _asDateTime(json['inicio_atendimento']),
      dataFim: _asDateTime(json['data_fim']),
      duracaoMinutos: _asDuracaoMinutos(json),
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
      criadoEm: dataDaApi(json['criado_em']),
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

  OrderModel comStatus(String novoStatus) => OrderModel(
    id: id,
    codigoOs: codigoOs,
    status: novoStatus,
    valorFinal: valorFinal,
    dataAgendada: dataAgendada,
    dataAtendimento: dataAtendimento,
    horaAtendimento: horaAtendimento,
    inicioAtendimento: inicioAtendimento,
    dataInicio: dataInicio,
    dataFim: dataFim,
    clienteNome: clienteNome,
    clienteFoto: clienteFoto,
    prestadorNome: prestadorNome,
    prestadorFoto: prestadorFoto,
    prestadorId: prestadorId,
    chatId: chatId,
    enderecoRua: enderecoRua,
    enderecoNumero: enderecoNumero,
    enderecoBairro: enderecoBairro,
    enderecoCidade: enderecoCidade,
    enderecoEstado: enderecoEstado,
    enderecoLat: enderecoLat,
    enderecoLng: enderecoLng,
    servicoTitulo: servicoTitulo,
    propostaId: propostaId,
    clienteAprovou: clienteAprovou,
    duracaoMinutos: duracaoMinutos,
    criadoEm: criadoEm,
  );

  bool get isActive => [
    'PAGAMENTO_CONFIRMADO',
    'AGENDADO',
    'EM_ANDAMENTO',
    'CONCLUIDO',
  ].contains(status);
  bool get isFinalizado => status == 'FINALIZADO';
  bool get isCancelado => status == 'CANCELADO';

  int? get minutosDuracaoEfetivos {
    if (duracaoMinutos != null && duracaoMinutos! > 0) return duracaoMinutos;
    final inicio = dataInicio ?? (dataFim != null ? dataAgendada : null);
    if (inicio == null) return null;
    final fim = dataFim ?? (dataInicio != null ? DateTime.now() : null);
    if (fim == null) return null;
    final minutos = fim.difference(inicio).inMinutes;
    return minutos > 0 ? minutos : null;
  }

  String get duracaoLabel {
    final minutos = minutosDuracaoEfetivos;
    if (minutos == null) return '—';
    if (minutos < 60) return '${minutos}min';
    final horas = minutos ~/ 60;
    final resto = minutos % 60;
    if (resto == 0) return '${horas}h';
    return '${horas}h ${resto}min';
  }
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

DateTime? _asDateTime(Object? value) {
  if (value is DateTime) return value;
  // O backend manda datas em UTC sem fuso; dataDaApi trata isso.
  if (value is String) return dataDaApi(value);
  if (value is num) {
    final epoch = value.toInt();
    if (epoch >= 1000000000000) {
      return DateTime.fromMillisecondsSinceEpoch(epoch, isUtc: true);
    }
    if (epoch >= 1000000000) {
      return DateTime.fromMillisecondsSinceEpoch(epoch * 1000, isUtc: true);
    }
  }
  return null;
}

int? _asDuracaoMinutos(Map<String, dynamic> json) {
  final bruto = json['duracao_minutos'] ?? json['duracao'];
  final minutos = switch (bruto) {
    num numero => numero.round(),
    String texto => int.tryParse(texto.trim()),
    _ => null,
  };
  return minutos != null && minutos > 0 ? minutos : null;
}

bool _asBool(Object? value) => switch (value) {
  bool boolean => boolean,
  num number => number != 0,
  String text when text.toLowerCase() == 'true' || text == '1' => true,
  _ => false,
};
