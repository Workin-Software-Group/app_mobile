class ChatModel {
  final String id;
  final String ordemServicoId;
  final String codigoOs;
  final String? ultimaMensagem;
  final int unreadCount;
  final DateTime? ultimaMensagemEm;
  final String? outroNome;
  final String? outraFoto;

  const ChatModel({
    required this.id,
    required this.ordemServicoId,
    required this.codigoOs,
    this.ultimaMensagem,
    this.unreadCount = 0,
    this.ultimaMensagemEm,
    this.outroNome,
    this.outraFoto,
  });

  factory ChatModel.fromJson(Map<String, dynamic> json) => ChatModel(
    id: json['id']?.toString() ?? '',
    ordemServicoId: json['ordem_servico_id']?.toString() ?? '',
    codigoOs: json['codigo_os']?.toString() ?? '',
    ultimaMensagem: json['ultima_mensagem']?.toString(),
    unreadCount: _lerContagem(json['unread_count']),
    ultimaMensagemEm: _lerData(json['ultima_mensagem_em']),
    outroNome: json['outro_nome']?.toString(),
    outraFoto: json['outra_foto']?.toString(),
  );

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
    final remetenteId = json['remetente_id']?.toString() ?? '';
    return MessageModel(
      id: json['id']?.toString() ?? '',
      remetenteId: remetenteId,
      mensagem: json['mensagem']?.toString() ?? '',
      visualizada: json['visualizada'] == true,
      criadoEm: _lerData(json['criado_em']) ?? DateTime.now(),
      isMe: remetenteId == currentUserId,
    );
  }
}

DateTime? _lerData(Object? valor) {
  return valor is String ? DateTime.tryParse(valor) : null;
}
