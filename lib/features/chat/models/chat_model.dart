import '../../../core/utils/midia_url.dart';

class ChatModel {
  final String id;
  final String ordemServicoId;
  final String codigoOs;
  final String? ultimaMensagem;
  final int unreadCount;
  final DateTime? ultimaMensagemEm;
  final String? outroNome;
  final String? outraFoto;
  final String? prestadorId;

  const ChatModel({
    required this.id,
    required this.ordemServicoId,
    required this.codigoOs,
    this.ultimaMensagem,
    this.unreadCount = 0,
    this.ultimaMensagemEm,
    this.outroNome,
    this.outraFoto,
    this.prestadorId,
  });

  factory ChatModel.fromJson(Map<String, dynamic> json) {
    final prestador = json['prestador'] is Map
        ? Map<String, dynamic>.from(json['prestador'] as Map)
        : null;
    final outro = json['outro'] is Map
        ? Map<String, dynamic>.from(json['outro'] as Map)
        : null;
    final ordem = json['ordem_servico'] is Map
        ? Map<String, dynamic>.from(json['ordem_servico'] as Map)
        : null;
    final prestadorDaOrdem = ordem?['prestador'] is Map
        ? Map<String, dynamic>.from(ordem!['prestador'] as Map)
        : null;

    return ChatModel(
      id: json['id']?.toString() ?? '',
      ordemServicoId:
          json['ordem_servico_id']?.toString() ??
          ordem?['id']?.toString() ??
          '',
      codigoOs:
          json['codigo_os']?.toString() ??
          ordem?['codigo_os']?.toString() ??
          '',
      ultimaMensagem: json['ultima_mensagem']?.toString(),
      unreadCount: _lerContagem(json['unread_count']),
      ultimaMensagemEm: _lerData(json['ultima_mensagem_em']),
      outroNome:
          json['outro_nome']?.toString() ??
          outro?['nome']?.toString() ??
          prestador?['nome']?.toString(),
      outraFoto: resolverUrlMidia(
        _lerTexto(
          json['outra_foto'] ??
              outro?['foto_perfil'] ??
              outro?['foto'] ??
              prestador?['foto_perfil'] ??
              prestador?['foto'],
        ),
      ),
      prestadorId: _lerTexto(
        json['prestador_id'] ??
            json['provider_id'] ??
            prestador?['id'] ??
            prestadorDaOrdem?['id'] ??
            outro?['prestador_id'],
      ),
    );
  }

  static String? _lerTexto(Object? valor) {
    final texto = valor?.toString().trim();
    if (texto == null || texto.isEmpty) return null;
    return texto;
  }

  static int _lerContagem(Object? valor) {
    final contagem = valor is num ? valor.toInt() : 0;
    return contagem < 0 ? 0 : contagem;
  }
}

class MessageModel {
  final String id;
  final String remetenteId;
  final String mensagem;
  final bool visualizada;
  final DateTime criadoEm;
  final bool isMe;

  const MessageModel({
    required this.id,
    required this.remetenteId,
    required this.mensagem,
    required this.visualizada,
    required this.criadoEm,
    required this.isMe,
  });

  factory MessageModel.fromJson(
    Map<String, dynamic> json,
    String currentUserId,
  ) {
    final aninhada = _mapa(json['mensagem'] ?? json['message'] ?? json['data']);
    final origem = aninhada ?? json;
    final remetente =
        origem['remetente'] ?? origem['sender'] ?? origem['usuario'];
    final remetenteId =
        _texto(
          origem['remetente_id'] ??
              origem['sender_id'] ??
              origem['usuario_id'] ??
              origem['user_id'] ??
              (remetente is Map ? remetente['id'] : remetente),
        ) ??
        '';
    final id =
        _texto(origem['id'] ?? origem['uuid'] ?? origem['mensagem_id']) ?? '';
    final texto =
        _texto(
          origem['mensagem'] ??
              origem['texto'] ??
              origem['conteudo'] ??
              origem['content'] ??
              origem['body'] ??
              origem['message'],
        ) ??
        '';
    return MessageModel(
      id: id,
      remetenteId: remetenteId,
      mensagem: texto,
      visualizada:
          origem['visualizada'] == true ||
          origem['lida'] == true ||
          origem['read'] == true,
      criadoEm:
          _lerData(
            origem['criado_em'] ?? origem['created_at'] ?? origem['enviado_em'],
          ) ??
          DateTime.now(),
      isMe: remetenteId.isNotEmpty && remetenteId == currentUserId,
    );
  }

  static Map<String, dynamic>? _mapa(Object? valor) {
    if (valor is Map<String, dynamic>) return valor;
    if (valor is Map) return Map<String, dynamic>.from(valor);
    return null;
  }

  static String? _texto(Object? valor) {
    if (valor is Map || valor is List) return null;
    final texto = valor?.toString().trim();
    if (texto == null || texto.isEmpty) return null;
    return texto;
  }
}

List<MessageModel> mensagensDaResposta(Object? corpo, String idUsuario) {
  final lista = _listaMensagens(corpo);
  return lista
      .map((item) => MessageModel.fromJson(item, idUsuario))
      .where(
        (mensagem) => mensagem.id.isNotEmpty && mensagem.mensagem.isNotEmpty,
      )
      .toList(growable: false);
}

MessageModel? mensagemDaResposta(Object? corpo, String idUsuario) {
  final lista = mensagensDaResposta(corpo, idUsuario);
  if (lista.length == 1) return lista.first;

  final mapa = corpo is Map ? Map<String, dynamic>.from(corpo) : null;
  if (mapa == null) return null;
  final mensagem = MessageModel.fromJson(mapa, idUsuario);
  if (mensagem.id.isEmpty || mensagem.mensagem.isEmpty) return null;
  return mensagem;
}

List<Map<String, dynamic>> _listaMensagens(Object? corpo) {
  if (corpo is List) {
    return corpo.whereType<Map>().map(Map<String, dynamic>.from).toList();
  }
  if (corpo is! Map) return const [];

  const chaves = [
    'messages',
    'mensagens',
    'data',
    'items',
    'results',
    'message',
    'mensagem',
  ];
  for (final chave in chaves) {
    final valor = corpo[chave];
    if (valor is List) {
      return valor.whereType<Map>().map(Map<String, dynamic>.from).toList();
    }
    if (valor is Map) {
      final interna = _listaMensagens(valor);
      if (interna.isNotEmpty) return interna;
    }
  }
  return const [];
}

DateTime? _lerData(Object? valor) {
  return valor is String ? DateTime.tryParse(valor) : null;
}
