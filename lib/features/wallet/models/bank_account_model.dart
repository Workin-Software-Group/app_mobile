class BankAccountModel {
  final String id;
  final String tipoConta;
  final String? tipoChave;
  final String? chavePix;
  final String? chaveMascarada;
  final String titular;
  final String cpfCnpj;
  final bool isPrincipal;
  final bool isVerificada;
  final bool isBloqueada;
  final DateTime? liberadaEm;

  const BankAccountModel({
    required this.id,
    required this.tipoConta,
    this.tipoChave,
    this.chavePix,
    this.chaveMascarada,
    required this.titular,
    required this.cpfCnpj,
    this.isPrincipal = true,
    this.isVerificada = false,
    this.isBloqueada = false,
    this.liberadaEm,
  });

  factory BankAccountModel.fromJson(Map<String, dynamic> json) => BankAccountModel(
    id: json['id']?.toString() ?? '',
    tipoConta: json['tipo_conta']?.toString() ?? 'PIX',
    tipoChave: json['tipo_chave']?.toString(),
    chavePix: json['chave_pix']?.toString(),
    chaveMascarada: json['chave_mascarada']?.toString(),
    titular: json['titular']?.toString() ?? '',
    cpfCnpj: json['cpf_cnpj']?.toString() ?? '',
    isPrincipal: json['is_principal'] == true,
    isVerificada: json['is_verificada'] == true,
    isBloqueada: json['is_bloqueada'] == true,
    liberadaEm: _lerData(json['liberada_em']),
  );

  String get exibicaoChave =>
      chaveMascarada ?? chavePix ?? 'Chave não cadastrada';

  bool get saqueLiberado {
    if (liberadaEm == null) return true;
    return !DateTime.now().isBefore(liberadaEm!.toLocal());
  }

  static DateTime? _lerData(Object? valor) {
    if (valor is! String || valor.isEmpty) return null;
    return DateTime.tryParse(valor);
  }
}