class WalletModel {
  final double saldo;
  final double saldoBloqueado;

  const WalletModel({required this.saldo, required this.saldoBloqueado});

  factory WalletModel.fromJson(Map<String, dynamic> json) => WalletModel(
    saldo: (json['saldo'] ?? 0).toDouble(),
    saldoBloqueado: (json['saldo_bloqueado'] ?? 0).toDouble(),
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
    final os = json['ordem_servico'] as Map<String, dynamic>?;
    return TransactionModel(
      id: json['id'] ?? '',
      tipo: json['tipo'] ?? '',
      valor: (json['valor_total'] ?? json['valor'] ?? 0).toDouble(),
      status: json['status'] ?? '',
      descricao: json['descricao'],
      criadoEm: json['criado_em'] != null ? DateTime.tryParse(json['criado_em']) : null,
      osId: os?['id'],
      codigoOs: os?['codigo_os'],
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
