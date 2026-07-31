class WalletModel {
  final double saldo;
  final double saldoBloqueado;

  const WalletModel({required this.saldo, required this.saldoBloqueado});

  factory WalletModel.fromJson(Map<String, dynamic> json) => WalletModel(
    saldo: _asDouble(json['saldo']),
    saldoBloqueado: _asDouble(json['saldo_bloqueado']),
  );

  double get saldoTotal => saldo + saldoBloqueado;
}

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
    return TransactionModel(
      id: _asString(json['id']),
      tipo: _asString(json['tipo']),
      valor: _asDouble(json['valor_total'] ?? json['valor']),
      status: _asString(json['status']),
      descricao: _asNullableString(json['descricao']),
      criadoEm: _asDateTime(json['criado_em']),
      osId: _asNullableString(os?['id']),
      codigoOs: _asNullableString(os?['codigo_os']),
    );
  }

  bool get isCredito => ['PAGAMENTO', 'CASHBACK'].contains(tipo);
  bool get isDebito => ['SAQUE', 'TAXA_PLATAFORMA'].contains(tipo);

  String get tipoLabel => switch (tipo) {
    'PAGAMENTO' => 'Pagamento',
    'REEMBOLSO' => 'Reembolso',
    'SAQUE' => 'Saque',
    'TAXA_PLATAFORMA' => 'Taxa Workin',
    'CASHBACK' => 'Cashback',
    _ => tipo,
  };
}

Map<String, dynamic>? _asStringMap(Object? value) => value is Map
    ? value.map((key, value) => MapEntry(key.toString(), value))
    : null;

String _asString(Object? value) => value?.toString().trim() ?? '';

String? _asNullableString(Object? value) {
  final text = value?.toString().trim();
  return text == null || text.isEmpty ? null : text;
}

double _asDouble(Object? value) => switch (value) {
  num number => number.toDouble(),
  String text => double.tryParse(text.trim()) ?? 0,
  _ => 0,
};

DateTime? _asDateTime(Object? value) => value is DateTime
    ? value
    : value is String
    ? DateTime.tryParse(value)
    : null;
