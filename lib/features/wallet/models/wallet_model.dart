class WalletModel {
  final double saldo;
  final double saldoBloqueado;
  final double saqueMinimo;
  final int saquePrazoDiasUteis;

  const WalletModel({
    required this.saldo,
    required this.saldoBloqueado,
    this.saqueMinimo = 20,
    this.saquePrazoDiasUteis = 3,
  });

  factory WalletModel.fromJson(Map<String, dynamic> json) => WalletModel(
    saldo: _asDouble(json['saldo']),
    saldoBloqueado: _asDouble(json['saldo_bloqueado']),
    saqueMinimo: _asDouble(json['saque_minimo'], fallback: 20),
    saquePrazoDiasUteis: _asInt(json['saque_prazo_dias_uteis'], fallback: 3),
  );

  double get saldoTotal => saldo + saldoBloqueado;
}

int _asInt(Object? value, {required int fallback}) => switch (value) {
  num number => number.toInt(),
  String text => int.tryParse(text.trim()) ?? fallback,
  _ => fallback,
};

double _asDouble(Object? value, {double fallback = 0}) => switch (value) {
  num number => number.toDouble(),
  String text => double.tryParse(text.trim()) ?? fallback,
  _ => fallback,
};

class TransactionModel {
  final String id;
  final String tipo;
  final double valor;
  final String status;
  final String? descricao;
  final DateTime? criadoEm;
  final String? osId;
  final String? codigoOs;

  const TransactionModel({
    required this.id,
    required this.tipo,
    required this.valor,
    required this.status,
    this.descricao,
    this.criadoEm,
    this.osId,
    this.codigoOs,
  });

  factory TransactionModel.fromJson(Map<String, dynamic> json) {
    final os = _asStringMap(json['ordem_servico']);
    final codigoNaDescricao = _codigoOsDaDescricao(
      _asNullableString(json['descricao']),
    );
    return TransactionModel(
      id: _asString(json['id']),
      tipo: _asString(json['tipo']),
      valor: _asDouble(json['valor_total'] ?? json['valor']),
      status: _asString(json['status'] ?? ''),
      descricao: _asNullableString(json['descricao']),
      criadoEm: _asDateTime(json['criado_em']),
      osId: _asNullableString(os?['id']),
      codigoOs: _asNullableString(os?['codigo_os']) ?? codigoNaDescricao,
    );
  }

  double get valorAbsoluto => valor.abs();

  /// Valor que entrou na carteira com serviços concluídos / liberados.
  double get valorGanho => contaComoGanho ? valorAbsoluto : 0;

  bool get contaComoGanho =>
      tipo == 'LIBERACAO_ESCROW' ||
      tipo == 'CASHBACK' ||
      (valor > 0 && tipo == 'PAGAMENTO');

  bool get isCredito => valor > 0;

  bool get isDebito => valor < 0 || tipo == 'SAQUE';

  String get tipoLabel => switch (tipo) {
    'LIBERACAO_ESCROW' => 'Serviço concluído',
    'PAGAMENTO' => 'Pagamento',
    'REEMBOLSO' => 'Reembolso',
    'SAQUE' => 'Saque via Pix',
    'TAXA_PLATAFORMA' => 'Taxa Workin',
    'CASHBACK' => 'Cashback',
    'ESTORNO_SAQUE' => 'Estorno de saque',
    'ESTORNO' => 'Estorno',
    _ => descricao?.trim().isNotEmpty == true ? descricao!.trim() : tipo,
  };
}

String? _codigoOsDaDescricao(String? descricao) {
  if (descricao == null) return null;
  final match = RegExp(r'OS[- ]?\d{4}-\d+', caseSensitive: false).firstMatch(
    descricao,
  );
  return match?.group(0)?.replaceAll(' ', '-').toUpperCase();
}

Map<String, dynamic>? _asStringMap(Object? value) => value is Map
    ? value.map((key, value) => MapEntry(key.toString(), value))
    : null;

String _asString(Object? value) => value?.toString().trim() ?? '';

String? _asNullableString(Object? value) {
  final text = value?.toString().trim();
  return text == null || text.isEmpty ? null : text;
}

DateTime? _asDateTime(Object? value) => value is DateTime
    ? value
    : value is String
    ? DateTime.tryParse(value)
    : null;
