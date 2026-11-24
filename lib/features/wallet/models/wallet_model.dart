import '../../../core/utils/data_api.dart';

class WalletModel {
  final double saldo;
  final double saldoBloqueado;
  final double saqueMinimo;
  final int saquePrazoDiasUteis;

  const WalletModel({
    required this.saldo,
    required this.saldoBloqueado,
    this.saqueMinimo = 20,
    this.saquePrazoDiasUteis = 2,
  });

  factory WalletModel.fromJson(Map<String, dynamic> json) => WalletModel(
    saldo: _asDouble(json['saldo']),
    saldoBloqueado: _asDouble(json['saldo_bloqueado']),
    saqueMinimo: json['saque_minimo'] == null
        ? 20
        : _asDouble(json['saque_minimo']),
    saquePrazoDiasUteis: json['saque_prazo_dias_uteis'] is num
        ? (json['saque_prazo_dias_uteis'] as num).toInt()
        : 2,
  );

  double get saldoTotal => saldo + saldoBloqueado;
}

/// Lançamento do extrato da carteira. Débitos vêm com valor negativo.
class MovementModel {
  final String id;
  final String tipo;
  final double valor;
  final String? descricao;
  final DateTime? criadoEm;

  const MovementModel({
    required this.id,
    required this.tipo,
    required this.valor,
    this.descricao,
    this.criadoEm,
  });

  factory MovementModel.fromJson(Map<String, dynamic> json) => MovementModel(
    id: _asString(json['id']),
    tipo: _asString(json['tipo']),
    valor: _asDouble(json['valor']),
    descricao: _asNullableString(json['descricao']),
    criadoEm: dataDaApi(json['criado_em']),
  );

  bool get isCredito => valor >= 0;

  double get valorAbsoluto => valor.abs();

  /// Valor que entrou na carteira com serviços concluídos / liberados.
  double get valorGanho => contaComoGanho ? valorAbsoluto : 0;

  bool get contaComoGanho =>
      tipo == 'LIBERACAO_ESCROW' ||
      tipo == 'CASHBACK' ||
      (valor > 0 && tipo == 'PAGAMENTO');

  String get titulo => switch (tipo) {
    'LIBERACAO_ESCROW' => 'Pagamento liberado',
    'SAQUE' => 'Saque',
    'ESTORNO_SAQUE' => 'Saque devolvido',
    'REEMBOLSO' => 'Reembolso',
    _ when tipo.startsWith('AJUSTE_ADMIN') => 'Ajuste da Workin',
    _ => 'Movimentação',
  };
}

/// Tipos de chave aceitos: valor enviado à API e nome exibido.
const tiposChavePix = <(String, String)>[
  ('CPF', 'CPF'),
  ('CNPJ', 'CNPJ'),
  ('EMAIL', 'E-mail'),
  ('CELULAR', 'Celular'),
  ('ALEATORIA', 'Aleatória'),
];

class PixKeyModel {
  final String id;
  final String tipoChave;
  final String chaveMascarada;
  final String titular;

  /// Até quando a chave não aceita saque, por ter sido trocada há pouco.
  final DateTime? liberadaEm;

  const PixKeyModel({
    required this.id,
    required this.tipoChave,
    required this.chaveMascarada,
    required this.titular,
    this.liberadaEm,
  });

  factory PixKeyModel.fromJson(Map<String, dynamic> json) => PixKeyModel(
    id: _asString(json['id']),
    tipoChave: _asString(json['tipo_chave']),
    chaveMascarada: _asString(json['chave_mascarada']),
    titular: _asString(json['titular']),
    liberadaEm: dataDaApi(json['liberada_em']),
  );

  String get tipoLabel => tiposChavePix
      .firstWhere((tipo) => tipo.$1 == tipoChave, orElse: () => ('', 'Chave'))
      .$2;

  bool emCarencia(DateTime agora) =>
      liberadaEm != null && liberadaEm!.isAfter(agora);
}

class WithdrawalModel {
  final String id;
  final double valor;
  final String status;
  final String? destino;
  final String? motivoFalha;
  final DateTime? solicitadoEm;
  final DateTime? processadoEm;

  const WithdrawalModel({
    required this.id,
    required this.valor,
    required this.status,
    this.destino,
    this.motivoFalha,
    this.solicitadoEm,
    this.processadoEm,
  });

  factory WithdrawalModel.fromJson(Map<String, dynamic> json) =>
      WithdrawalModel(
        id: _asString(json['id']),
        valor: _asDouble(json['valor']),
        status: _asString(json['status']),
        destino: _asNullableString(json['destino']),
        motivoFalha: _asNullableString(json['motivo_falha']),
        solicitadoEm: dataDaApi(json['solicitado_em']),
        processadoEm: dataDaApi(json['processado_em']),
      );

  bool get emAndamento =>
      status == 'SOLICITADO' || status == 'EM_PROCESSAMENTO';
  bool get concluido => status == 'CONCLUIDO';
  bool get falhou => status == 'FALHOU' || status == 'CANCELADO';

  String get statusLabel => switch (status) {
    'SOLICITADO' => 'Solicitado',
    'EM_PROCESSAMENTO' => 'Em processamento',
    'CONCLUIDO' => 'Concluído',
    'FALHOU' || 'CANCELADO' => 'Não concluído',
    _ => status,
  };
}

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
