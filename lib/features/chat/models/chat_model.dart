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
    id: json['id'] ?? '',
    ordemServicoId: json['ordem_servico_id'] ?? '',
    codigoOs: json['codigo_os'] ?? '',
    ultimaMensagem: json['ultima_mensagem'],
    unreadCount: json['unread_count'] ?? 0,
    ultimaMensagemEm: json['ultima_mensagem_em'] != null
        ? DateTime.tryParse(json['ultima_mensagem_em'])
        : null,
    outroNome: json['outro_nome'],
    outraFoto: json['outra_foto'],
  );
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

  factory MessageModel.fromJson(Map<String, dynamic> json, String currentUserId) => MessageModel(
    id: json['id'] ?? '',
    remetenteId: json['remetente_id'] ?? '',
    mensagem: json['mensagem'] ?? '',
    visualizada: json['visualizada'] ?? false,
    criadoEm: DateTime.tryParse(json['criado_em'] ?? '') ?? DateTime.now(),
    isMe: json['remetente_id'] == currentUserId,
  );
}
