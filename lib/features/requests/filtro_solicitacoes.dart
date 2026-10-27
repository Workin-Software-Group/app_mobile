class FiltroSolicitacoes {
  final String urgencia;
  final String estado;
  final String cidade;

  const FiltroSolicitacoes({
    this.urgencia = '',
    required this.estado,
    this.cidade = '',
  });

  bool restringe(String estadoPadrao) =>
      urgencia.isNotEmpty || cidade.isNotEmpty || estado != estadoPadrao;

  @override
  bool operator ==(Object other) =>
      other is FiltroSolicitacoes &&
      other.urgencia == urgencia &&
      other.estado == estado &&
      other.cidade == cidade;

  @override
  int get hashCode => Object.hash(urgencia, estado, cidade);
}
