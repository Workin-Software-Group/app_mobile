import '../../../core/utils/data_api.dart';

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
  final DateTime? dataAtendimento;
  final String? horaAtendimento;
  final String? clienteNome;
  final String? clienteFoto;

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
    this.dataAtendimento,
    this.horaAtendimento,
    this.clienteNome,
    this.clienteFoto,
  });

  factory ProposalModel.fromJson(Map<String, dynamic> json) {
    final prestador = _asStringMap(json['prestador']);
    final solicitacao = _asStringMap(json['solicitacao']);
    final cliente = _asStringMap(solicitacao?['cliente']);
    return ProposalModel(
      id: _asString(json['id']),
      solicitacaoId: _asString(json['solicitacao_id']),
      prestadorId: _asString(prestador?['id'] ?? json['prestador_id']),
      prestadorNome: _asNullableString(prestador?['nome']),
      prestadorFoto: _asNullableString(prestador?['foto_perfil']),
      prestadorNota: _asNullableDouble(prestador?['avaliacao']),
      valor: _asNullableDouble(json['valor']) ?? 0,
      prazoDias: _asInt(json['prazo_dias']),
      mensagem: _asString(json['mensagem']),
      status: _asString(json['status']),
      rodadaNegociacao: _asInt(json['rodada_negociacao'], fallback: 1),
      propostaPaiId: _asNullableString(json['proposta_pai_id']),
      criadoEm: _asDateTime(json['criado_em']),
      solicitacaoTitulo: _asNullableString(solicitacao?['titulo']),
      solicitacaoStatus: _asNullableString(solicitacao?['status']),
      solicitacaoUrgencia: _asNullableString(solicitacao?['urgencia']),
      dataAtendimento: DateTime.tryParse(
        _asString(solicitacao?['data_atendimento']),
      ),
      horaAtendimento: _asNullableString(solicitacao?['hora_atendimento']),
      clienteNome: _asNullableString(
        cliente?['nome'] ?? solicitacao?['cliente_nome'],
      ),
      clienteFoto: _asNullableString(
        cliente?['foto_perfil'] ?? solicitacao?['cliente_foto'],
      ),
    );
  }

  String get prazoLabel {
    if (prazoDias == 0) return 'hoje';
    if (prazoDias == 1) return 'amanhã';
    return 'em $prazoDias dias';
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

double? _asNullableDouble(Object? value) => switch (value) {
  num number => number.toDouble(),
  String text => double.tryParse(text.trim()),
  _ => null,
};

int _asInt(Object? value, {int fallback = 0}) => switch (value) {
  int number => number,
  num number => number.toInt(),
  String text => num.tryParse(text.trim())?.toInt() ?? fallback,
  _ => fallback,
};

DateTime? _asDateTime(Object? value) => dataDaApi(value);
