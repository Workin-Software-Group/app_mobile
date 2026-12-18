import '../../../core/utils/data_api.dart';

class RequestModel {
  final String id;
  final String titulo;
  final String descricao;
  final String categoriaId;
  final String? categoriaNome;
  final String enderecoId;
  final String? enderecoLabel;
  final String? enderecoBairro;
  final String? enderecoCidade;
  final String? enderecoEstado;
  final String urgencia;
  final String status;
  final String clienteId;
  final String? clienteNome;
  final String? clienteFoto;
  final DateTime? criadoEm;
  final DateTime? dataAtendimento;
  final String? horaAtendimento;
  final int? totalPropostas;
  final String? minhaPropostaId;
  final List<String> fotos;

  const RequestModel({
    required this.id,
    required this.titulo,
    required this.descricao,
    required this.categoriaId,
    this.categoriaNome,
    required this.enderecoId,
    this.enderecoLabel,
    this.enderecoBairro,
    this.enderecoCidade,
    this.enderecoEstado,
    required this.urgencia,
    required this.status,
    required this.clienteId,
    this.clienteNome,
    this.clienteFoto,
    this.criadoEm,
    this.dataAtendimento,
    this.horaAtendimento,
    this.totalPropostas,
    this.minhaPropostaId,
    this.fotos = const [],
  });

  factory RequestModel.fromJson(Map<String, dynamic> json) {
    final categoria = _asStringMap(json['categoria']);
    final endereco = _asStringMap(json['endereco']);
    final cliente = _asStringMap(json['cliente']);
    final minhaProposta = _asStringMap(json['minha_proposta']);
    return RequestModel(
      id: _asString(json['id']),
      titulo: _asString(json['titulo']),
      descricao: _asString(json['descricao']),
      categoriaId: _asString(categoria?['id'] ?? json['categoria_id']),
      categoriaNome: _asNullableString(categoria?['nome']),
      enderecoId: _asString(endereco?['id'] ?? json['endereco_id']),
      enderecoLabel: endereco != null
          ? '${endereco['rua'] ?? ''}, ${endereco['numero'] ?? ''}'
          : null,
      enderecoBairro: _asNullableString(endereco?['bairro']),
      enderecoCidade: _asNullableString(endereco?['cidade']),
      enderecoEstado: _asNullableString(endereco?['estado']),
      urgencia: _asString(json['urgencia'], fallback: 'MEDIA'),
      status: _asString(json['status'], fallback: 'ABERTA'),
      clienteId: _asString(cliente?['id'] ?? json['cliente_id']),
      clienteNome: _asNullableString(cliente?['nome']),
      clienteFoto: _asNullableString(cliente?['foto_perfil']),
      criadoEm: _asDateTime(json['criado_em']),
      dataAtendimento: DateTime.tryParse(_asString(json['data_atendimento'])),
      horaAtendimento: _asNullableString(json['hora_atendimento']),
      totalPropostas: _asNullableInt(json['total_propostas']),
      minhaPropostaId: _asNullableString(minhaProposta?['id']),
      fotos: [
        if (json['fotos'] is List)
          for (final f in json['fotos'] as List)
            if (f != null && f.toString().isNotEmpty) f.toString(),
      ],
    );
  }

  String? get localResumo {
    final partes = <String>[
      if (enderecoBairro != null && enderecoBairro!.trim().isNotEmpty)
        enderecoBairro!.trim(),
      if (enderecoCidade != null && enderecoCidade!.trim().isNotEmpty)
        enderecoCidade!.trim(),
      if (enderecoEstado != null && enderecoEstado!.trim().isNotEmpty)
        enderecoEstado!.trim(),
    ];
    if (partes.isEmpty) return null;
    return partes.join(' · ');
  }

  String get normalizedStatus {
    final value = status.trim().toUpperCase();
    return switch (value) {
      '' => 'ABERTA',
      'ABERTO' => 'ABERTA',
      'ATIVA' => 'ABERTA',
      'ATIVO' => 'ABERTA',
      'PUBLICADA' => 'ABERTA',
      'PUBLICADO' => 'ABERTA',
      'NEGOCIACAO' => 'EM_NEGOCIACAO',
      'EM NEGOCIACAO' => 'EM_NEGOCIACAO',
      'FINALIZADA' => 'FECHADA',
      'FINALIZADO' => 'FECHADA',
      'CONCLUIDA' => 'FECHADA',
      'CONCLUIDO' => 'FECHADA',
      'CANCELADO' => 'CANCELADA',
      _ => value,
    };
  }
}

Map<String, dynamic>? _asStringMap(Object? value) => value is Map
    ? value.map((key, value) => MapEntry(key.toString(), value))
    : null;

String _asString(Object? value, {String fallback = ''}) {
  final text = value?.toString().trim();
  return text == null || text.isEmpty ? fallback : text;
}

String? _asNullableString(Object? value) {
  final text = value?.toString().trim();
  return text == null || text.isEmpty ? null : text;
}

int? _asNullableInt(Object? value) => switch (value) {
  int number => number,
  num number => number.toInt(),
  String text => num.tryParse(text.trim())?.toInt(),
  _ => null,
};

DateTime? _asDateTime(Object? value) => dataDaApi(value);
