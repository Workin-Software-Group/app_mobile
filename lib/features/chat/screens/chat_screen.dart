import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:web_socket_channel/web_socket_channel.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/network/api_client.dart';
import '../../../core/storage/secure_storage.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/app_avatar.dart';
import '../models/chat_model.dart';
import 'chats_list_screen.dart';

final chatMessagesProvider = FutureProvider.family<List<MessageModel>, String>((
  ref,
  chatId,
) async {
  final idUsuario = await SecureStorage.getUserId() ?? '';
  final resposta = await ApiClient.dio.get<Map<String, dynamic>>(
    '/chats/$chatId/messages',
    queryParameters: {'limit': 50},
  );
  final corpo = resposta.data;
  final dados = corpo?['data'] ?? corpo;
  final itens = dados is Map ? dados['messages'] ?? dados['data'] : dados;

  if (itens is! List) return const [];
  return itens
      .whereType<Map>()
      .map(
        (item) =>
            MessageModel.fromJson(Map<String, dynamic>.from(item), idUsuario),
      )
      .where((mensagem) => mensagem.id.isNotEmpty)
      .toList(growable: false);
});

final chatDetailsProvider = FutureProvider.family<ChatModel, String>((
  ref,
  chatId,
) async {
  final resposta = await ApiClient.dio.get<Map<String, dynamic>>(
    '/chats/${Uri.encodeComponent(chatId)}',
  );
  final corpo = resposta.data;
  final dados = corpo?['data'] ?? corpo;
  if (dados is! Map) throw const FormatException('Chat inválido');
  return ChatModel.fromJson(Map<String, dynamic>.from(dados));
});

class ChatScreen extends ConsumerStatefulWidget {
  final String chatId;
  final String otherName;
  final String? otherPhoto;
  final String codigoOs;

  const ChatScreen({
    super.key,
    required this.chatId,
    required this.otherName,
    this.otherPhoto,
    required this.codigoOs,
  });

  @override
  ConsumerState<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends ConsumerState<ChatScreen> {
  final _controladorMensagem = TextEditingController();
  final _controladorRolagem = ScrollController();
  WebSocketChannel? _canal;
  StreamSubscription<dynamic>? _assinaturaCanal;
  final List<MessageModel> _mensagensLocais = [];
  String _idUsuario = '';

  @override
  void initState() {
    super.initState();
    _inicializar();
  }

  Future<void> _inicializar() async {
    _idUsuario = await SecureStorage.getUserId() ?? '';
    final token = await SecureStorage.getAccessToken();
    if (!mounted) return;

    if (token != null && token.isNotEmpty) {
      unawaited(_conectarWebSocket(token));
    }

    try {
      await ApiClient.dio.patch('/chats/${widget.chatId}/read');
      ref.invalidate(chatsProvider);
    } catch (_) {
      // A falha ao marcar leitura não impede o uso da conversa.
    }
  }

  Future<void> _conectarWebSocket(String token) async {
    final base = Uri.parse(ApiClient.baseUrl);
    final uriWebSocket = base.replace(
      scheme: base.scheme == 'https' ? 'wss' : 'ws',
      pathSegments: [
        ...base.pathSegments.where((segmento) => segmento.isNotEmpty),
        'ws',
        'chats',
        widget.chatId,
      ],
      queryParameters: {'token': token},
    );

    try {
      final canal = WebSocketChannel.connect(uriWebSocket);
      await canal.ready;
      if (!mounted) {
        await canal.sink.close();
        return;
      }
      _canal = canal;
      _assinaturaCanal = canal.stream.listen(
        _processarEventoWebSocket,
        onError: (_) => _desconectarWebSocket(),
        onDone: _desconectarWebSocket,
        cancelOnError: true,
      );
    } catch (_) {
      _desconectarWebSocket();
    }
  }

  void _processarEventoWebSocket(dynamic evento) {
    if (!mounted) return;

    try {
      final decodificado = jsonDecode(evento.toString());
      if (decodificado is! Map) return;
      final dados = Map<String, dynamic>.from(decodificado);
      final erro = dados['error'];
      if (erro != null) {
        _removerUltimaMensagemPendente();
        _mostrarErro('A mensagem não pôde ser enviada.');
        return;
      }

      final mensagem = MessageModel.fromJson(dados, _idUsuario);
      if (mensagem.id.isEmpty || mensagem.mensagem.isEmpty) return;
      _adicionarOuConfirmarMensagem(mensagem);
    } on FormatException {
      // Eventos que não sejam JSON válido são ignorados.
    }
  }

  void _desconectarWebSocket() {
    _canal = null;
  }

  void _adicionarOuConfirmarMensagem(MessageModel mensagem) {
    setState(() {
      final indiceExistente = _mensagensLocais.indexWhere(
        (item) => item.id == mensagem.id,
      );
      if (indiceExistente >= 0) return;

      if (mensagem.isMe) {
        final indicePendente = _mensagensLocais.indexWhere(
          (item) =>
              item.id.startsWith('local-') &&
              item.mensagem == mensagem.mensagem,
        );
        if (indicePendente >= 0) {
          _mensagensLocais[indicePendente] = mensagem;
          return;
        }
      }
      _mensagensLocais.add(mensagem);
    });
    _rolarParaFim();
  }

  void _removerUltimaMensagemPendente() {
    setState(() {
      final indice = _mensagensLocais.lastIndexWhere(
        (item) => item.id.startsWith('local-'),
      );
      if (indice >= 0) _mensagensLocais.removeAt(indice);
    });
  }

  void _rolarParaFim() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_controladorRolagem.hasClients) {
        _controladorRolagem.animateTo(
          _controladorRolagem.position.maxScrollExtent,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _enviar() async {
    final texto = _controladorMensagem.text.trim();
    if (texto.isEmpty) return;
    _controladorMensagem.clear();

    final mensagemTemporaria = MessageModel(
      id: 'local-${DateTime.now().microsecondsSinceEpoch}',
      remetenteId: _idUsuario,
      mensagem: texto,
      visualizada: false,
      criadoEm: DateTime.now(),
      isMe: true,
    );

    setState(() => _mensagensLocais.add(mensagemTemporaria));
    _rolarParaFim();

    try {
      final resposta = await ApiClient.dio.post<Map<String, dynamic>>(
        '/chats/${widget.chatId}/messages',
        data: {'mensagem': texto},
      );
      final corpo = resposta.data;
      final dados = corpo?['data'] ?? corpo;
      if (dados is! Map) throw const FormatException();
      if (!mounted) return;
      _adicionarOuConfirmarMensagem(
        MessageModel.fromJson(Map<String, dynamic>.from(dados), _idUsuario),
      );
      ref.invalidate(chatsProvider);
      ref.invalidate(chatDetailsProvider(widget.chatId));
    } catch (_) {
      if (!mounted) return;
      _mensagensLocais.remove(mensagemTemporaria);
      setState(() {});
      _controladorMensagem.text = texto;
      _mostrarErro('Não foi possível enviar a mensagem. Tente novamente.');
    }
  }

  void _mostrarErro(String mensagem) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(mensagem), backgroundColor: AppColors.error),
    );
  }

  List<MessageModel> _combinarMensagens(List<MessageModel> historico) {
    final mensagensPorId = <String, MessageModel>{};
    for (final mensagem in [...historico, ..._mensagensLocais]) {
      mensagensPorId[mensagem.id] = mensagem;
    }
    final mensagens = mensagensPorId.values.toList(growable: false);
    mensagens.sort((a, b) => a.criadoEm.compareTo(b.criadoEm));
    return mensagens;
  }

  @override
  void dispose() {
    _assinaturaCanal?.cancel();
    _canal?.sink.close();
    _controladorMensagem.dispose();
    _controladorRolagem.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final historyAsync = ref.watch(chatMessagesProvider(widget.chatId));
    final chatDetails = ref.watch(chatDetailsProvider(widget.chatId)).asData?.value;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: _ChatAppBar(
        nome: chatDetails?.outroNome ?? widget.otherName,
        foto: chatDetails?.outraFoto ?? widget.otherPhoto,
        aoVoltar: context.pop,
      ),
      body: Column(
        children: [
          // ── Banner da OS ──────────────────────────────
          _OsBanner(codigoOs: chatDetails?.codigoOs ?? widget.codigoOs),

          // ── Mensagens ─────────────────────────────────
          Expanded(
            child: historyAsync.when(
              loading: () => const Center(
                child: CircularProgressIndicator(color: AppColors.primary),
              ),
              error: (_, _) => _ErroMensagens(
                aoTentarNovamente: () =>
                    ref.invalidate(chatMessagesProvider(widget.chatId)),
              ),
              data: (historico) {
                final mensagens = _combinarMensagens(historico);
                _rolarParaFim();
                return ListView.builder(
                  controller: _controladorRolagem,
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                  itemCount: mensagens.length,
                  itemBuilder: (_, indice) {
                    final mostrarData =
                        indice == 0 ||
                        !_mesmoDia(
                          mensagens[indice].criadoEm,
                          mensagens[indice - 1].criadoEm,
                        );
                    return Column(
                      children: [
                        if (mostrarData)
                          _DateDivider(dataHora: mensagens[indice].criadoEm),
                        _MessageBubble(mensagem: mensagens[indice]),
                      ],
                    );
                  },
                );
              },
            ),
          ),

          // ── Input ─────────────────────────────────────
          _InputBar(controlador: _controladorMensagem, aoEnviar: _enviar),
        ],
      ),
    );
  }

  bool _mesmoDia(DateTime primeira, DateTime segunda) {
    return primeira.year == segunda.year &&
        primeira.month == segunda.month &&
        primeira.day == segunda.day;
  }
}

class _ErroMensagens extends StatelessWidget {
  const _ErroMensagens({required this.aoTentarNovamente});

  final VoidCallback aoTentarNovamente;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text('Não foi possível carregar as mensagens.'),
          TextButton(
            onPressed: aoTentarNovamente,
            child: const Text('Tentar novamente'),
          ),
        ],
      ),
    );
  }
}

// ── AppBar personalizado ──────────────────────────────────────────────────
class _ChatAppBar extends StatelessWidget implements PreferredSizeWidget {
  final String nome;
  final String? foto;
  final VoidCallback aoVoltar;

  const _ChatAppBar({required this.nome, this.foto, required this.aoVoltar});

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    return AppBar(
      backgroundColor: AppColors.surface,
      leading: BackButton(onPressed: aoVoltar),
      titleSpacing: 0,
      title: Row(
        children: [
          AppAvatar(name: nome, imageUrl: foto, radius: 18),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  nome,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      bottom: const PreferredSize(
        preferredSize: Size.fromHeight(1),
        child: Divider(height: 1),
      ),
    );
  }
}

// ── Banner da OS ──────────────────────────────────────────────────────────
class _OsBanner extends StatelessWidget {
  final String codigoOs;

  const _OsBanner({required this.codigoOs});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(12, 10, 12, 4),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.dark,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          const Icon(Icons.receipt_long_outlined, color: AppColors.primary),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'Ordem de serviço',
                  style: TextStyle(color: Colors.white60, fontSize: 10),
                ),
                Text(
                  codigoOs.isEmpty ? 'Detalhes indisponíveis' : codigoOs,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          const Icon(
            Icons.expand_more_rounded,
            color: Colors.white38,
            size: 18,
          ),
        ],
      ),
    );
  }
}

// ── Divisor de data ───────────────────────────────────────────────────────
class _DateDivider extends StatelessWidget {
  final DateTime dataHora;

  const _DateDivider({required this.dataHora});

  @override
  Widget build(BuildContext context) {
    final hoje = DateUtils.dateOnly(DateTime.now());
    final data = DateUtils.dateOnly(dataHora);
    final String rotulo;
    if (data == hoje) {
      rotulo = 'Hoje';
    } else if (data == hoje.subtract(const Duration(days: 1))) {
      rotulo = 'Ontem';
    } else {
      rotulo = AppFormatters.date(dataHora).toUpperCase();
    }

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 14),
      child: Row(
        children: [
          const Expanded(child: Divider()),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: Text(
              rotulo,
              style: const TextStyle(
                fontSize: 11,
                color: AppColors.textTertiary,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.5,
              ),
            ),
          ),
          const Expanded(child: Divider()),
        ],
      ),
    );
  }
}

// ── Bolha de mensagem ─────────────────────────────────────────────────────
class _MessageBubble extends StatelessWidget {
  final MessageModel mensagem;

  const _MessageBubble({required this.mensagem});

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: mensagem.isMe ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: EdgeInsets.only(
          bottom: 6,
          left: mensagem.isMe ? 60 : 0,
          right: mensagem.isMe ? 0 : 60,
        ),
        child: Column(
          crossAxisAlignment: mensagem.isMe
              ? CrossAxisAlignment.end
              : CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: mensagem.isMe ? AppColors.primary : AppColors.surface,
                borderRadius: BorderRadius.only(
                  topLeft: const Radius.circular(18),
                  topRight: const Radius.circular(18),
                  bottomLeft: mensagem.isMe
                      ? const Radius.circular(18)
                      : const Radius.circular(4),
                  bottomRight: mensagem.isMe
                      ? const Radius.circular(4)
                      : const Radius.circular(18),
                ),
                border: mensagem.isMe
                    ? null
                    : Border.all(color: AppColors.border),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.05),
                    blurRadius: 4,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Text(
                mensagem.mensagem,
                style: TextStyle(
                  fontSize: 14,
                  height: 1.4,
                  color: mensagem.isMe ? AppColors.dark : AppColors.textPrimary,
                ),
              ),
            ),
            const SizedBox(height: 3),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  AppFormatters.time(mensagem.criadoEm),
                  style: const TextStyle(
                    fontSize: 10,
                    color: AppColors.textTertiary,
                  ),
                ),
                if (mensagem.isMe) ...[
                  const SizedBox(width: 4),
                  Icon(
                    mensagem.visualizada
                        ? Icons.done_all_rounded
                        : Icons.done_rounded,
                    size: 12,
                    color: mensagem.visualizada
                        ? AppColors.info
                        : AppColors.textTertiary,
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// ── Barra de input ────────────────────────────────────────────────────────
class _InputBar extends StatelessWidget {
  final TextEditingController controlador;
  final VoidCallback aoEnviar;

  const _InputBar({required this.controlador, required this.aoEnviar});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.fromLTRB(
        16,
        10,
        16,
        MediaQuery.of(context).padding.bottom + 10,
      ),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: controlador,
              maxLines: null,
              textInputAction: TextInputAction.send,
              onSubmitted: (_) => aoEnviar(),
              decoration: InputDecoration(
                hintText: 'Digite uma mensagem...',
                hintStyle: const TextStyle(
                  fontSize: 14,
                  color: AppColors.textTertiary,
                ),
                filled: true,
                fillColor: AppColors.background,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 10,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(24),
                  borderSide: BorderSide.none,
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(24),
                  borderSide: BorderSide.none,
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(24),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          IconButton.filled(
            tooltip: 'Enviar mensagem',
            onPressed: aoEnviar,
            style: IconButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
            ),
            icon: const Icon(Icons.send_rounded, size: 20),
          ),
        ],
      ),
    );
  }
}
