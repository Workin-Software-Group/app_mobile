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
import '../../../core/utils/midia_url.dart';
import '../../../core/widgets/app_avatar.dart';
import '../models/chat_model.dart';
import '../providers/chat_contato_provider.dart';
import 'chats_list_screen.dart';

final chatMessagesProvider = FutureProvider.family<List<MessageModel>, String>((
  ref,
  chatId,
) async {
  final idUsuario = await SecureStorage.getUserId() ?? '';
  final resposta = await ApiClient.dio.get(
    '/chats/$chatId/messages',
    queryParameters: {'limit': 50},
  );
  return mensagensDaResposta(resposta.data, idUsuario);
});

final chatDetailsProvider = FutureProvider.family<ChatModel, String>((
  ref,
  chatId,
) async {
  try {
    final resposta = await ApiClient.dio.get<Map<String, dynamic>>(
      '/chats/${Uri.encodeComponent(chatId)}',
    );
    final corpo = resposta.data;
    final dados = corpo?['data'] ?? corpo;
    if (dados is Map) {
      final chat = ChatModel.fromJson(Map<String, dynamic>.from(dados));
      if (chat.id.isNotEmpty) return chat;
    }
  } catch (_) {
    // Sem o endpoint de detalhe, a conversa é localizada na listagem.
  }

  final chats = await ref.read(chatsProvider.future);
  return chats.firstWhere(
    (chat) => chat.id == chatId,
    orElse: () => throw const FormatException('Chat inválido'),
  );
});

/// Dados do outro participante, completados pela ordem de serviço quando o
/// chat não traz nome, foto ou o identificador do prestador.
final chatContatoProvider = FutureProvider.family<ChatContato, String>((
  ref,
  chatId,
) async {
  final chat = await ref.watch(chatDetailsProvider(chatId).future);
  final contatoDoChat = ChatContato(
    nome: chat.outroNome,
    foto: chat.outraFoto,
    prestadorId: chat.prestadorId,
  );

  try {
    final daOrdem = await ref.watch(
      contatoDaOrdemProvider(chat.ordemServicoId).future,
    );
    return daOrdem.completarCom(contatoDoChat);
  } catch (_) {
    return contatoDoChat;
  }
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
  int _ultimaContagemRolada = -1;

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
      final resposta = await ApiClient.dio.post(
        '/chats/${widget.chatId}/messages',
        data: {'mensagem': texto, 'texto': texto},
      );
      if (!mounted) return;
      final confirmada = mensagemDaResposta(resposta.data, _idUsuario);
      if (confirmada != null) {
        _adicionarOuConfirmarMensagem(confirmada);
      }
      ref.invalidate(chatsProvider);
    } catch (_) {
      if (!mounted) return;
      _mensagensLocais.remove(mensagemTemporaria);
      setState(() {});
      _controladorMensagem.text = texto;
      _mostrarErro('Não foi possível enviar a mensagem. Tente novamente.');
    }
  }

  Future<void> _abrirPerfil(ChatContato? contato) async {
    var prestadorId = contato?.prestadorId;
    if (prestadorId == null || prestadorId.isEmpty) {
      try {
        final resolvido = await ref.read(
          chatContatoProvider(widget.chatId).future,
        );
        prestadorId = resolvido.prestadorId;
      } catch (_) {
        prestadorId = null;
      }
    }

    if (!mounted) return;
    if (prestadorId == null || prestadorId.isEmpty) {
      _mostrarErro('Não foi possível abrir o perfil deste profissional.');
      return;
    }
    context.push('/providers/${Uri.encodeComponent(prestadorId)}');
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
    final mensagens = mensagensPorId.values.toList(growable: true);
    mensagens.sort((a, b) => a.criadoEm.compareTo(b.criadoEm));
    mensagens.removeWhere(
      (mensagem) =>
          mensagem.id.startsWith('local-') &&
          mensagens.any(
            (outra) =>
                !outra.id.startsWith('local-') &&
                outra.isMe &&
                outra.mensagem == mensagem.mensagem,
          ),
    );
    return mensagens;
  }

  bool _mesmoGrupo(MessageModel atual, MessageModel vizinha) {
    return atual.isMe == vizinha.isMe &&
        atual.criadoEm.difference(vizinha.criadoEm).inMinutes.abs() < 8 &&
        _mesmoDia(atual.criadoEm, vizinha.criadoEm);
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
    final contato = ref.watch(chatContatoProvider(widget.chatId)).valueOrNull;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: _ChatAppBar(
        nome: contato?.nome ?? widget.otherName,
        foto: contato?.foto ?? resolverUrlMidia(widget.otherPhoto),
        aoVoltar: context.pop,
        aoAbrirPerfil: () => _abrirPerfil(contato),
      ),
      body: Column(
        children: [
          Expanded(child: _corpo(historyAsync)),
          _InputBar(controlador: _controladorMensagem, aoEnviar: _enviar),
        ],
      ),
    );
  }

  Widget _corpo(AsyncValue<List<MessageModel>> historyAsync) {
    final mensagens = _combinarMensagens(historyAsync.valueOrNull ?? const []);

    if (mensagens.isEmpty) {
      if (historyAsync.isLoading) return const _CarregandoConversa();
      if (historyAsync.hasError) {
        return _ErroMensagens(
          aoTentarNovamente: () =>
              ref.invalidate(chatMessagesProvider(widget.chatId)),
        );
      }
      return const _ConversaVazia();
    }

    if (mensagens.length != _ultimaContagemRolada) {
      _ultimaContagemRolada = mensagens.length;
      _rolarParaFim();
    }

    return ListView.builder(
      controller: _controladorRolagem,
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
      itemCount: mensagens.length,
      itemBuilder: (_, indice) {
        final mensagem = mensagens[indice];
        final anterior = indice > 0 ? mensagens[indice - 1] : null;
        final proxima = indice < mensagens.length - 1
            ? mensagens[indice + 1]
            : null;
        final mostrarData =
            anterior == null ||
            !_mesmoDia(mensagem.criadoEm, anterior.criadoEm);
        final inicioGrupo =
            anterior == null || mostrarData || !_mesmoGrupo(mensagem, anterior);
        final fimGrupo =
            proxima == null ||
            !_mesmoDia(mensagem.criadoEm, proxima.criadoEm) ||
            !_mesmoGrupo(mensagem, proxima);
        return Column(
          children: [
            if (mostrarData) _DateDivider(dataHora: mensagem.criadoEm),
            _MessageBubble(
              mensagem: mensagem,
              inicioGrupo: inicioGrupo,
              fimGrupo: fimGrupo,
            ),
          ],
        );
      },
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
  final VoidCallback aoAbrirPerfil;

  const _ChatAppBar({
    required this.nome,
    this.foto,
    required this.aoVoltar,
    required this.aoAbrirPerfil,
  });

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      child: SafeArea(
        bottom: false,
        child: DecoratedBox(
          decoration: const BoxDecoration(
            border: Border(bottom: BorderSide(color: AppColors.border)),
          ),
          child: SizedBox(
            height: kToolbarHeight,
            child: Row(
              children: [
                IconButton(
                  tooltip: 'Voltar para mensagens',
                  onPressed: aoVoltar,
                  icon: const Icon(Icons.chevron_left_rounded, size: 30),
                  color: AppColors.primary,
                ),
                AppAvatar(name: nome, imageUrl: foto, radius: 17),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    nome,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Ver perfil do profissional',
                  onPressed: aoAbrirPerfil,
                  icon: const Icon(Icons.account_circle_outlined, size: 26),
                  color: AppColors.primary,
                ),
                const SizedBox(width: 4),
              ],
            ),
          ),
        ),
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
      rotulo = AppFormatters.date(dataHora);
    }

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 14),
      child: Center(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppColors.border),
          ),
          child: Text(
            rotulo,
            style: const TextStyle(
              fontSize: 11,
              color: AppColors.textSecondary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }
}

// ── Bolha de mensagem ─────────────────────────────────────────────────────
class _MessageBubble extends StatelessWidget {
  final MessageModel mensagem;
  final bool inicioGrupo;
  final bool fimGrupo;

  const _MessageBubble({
    required this.mensagem,
    required this.inicioGrupo,
    required this.fimGrupo,
  });

  @override
  Widget build(BuildContext context) {
    final enviando = mensagem.id.startsWith('local-');
    final minha = mensagem.isMe;
    final raioCheio = const Radius.circular(20);
    final raioCauda = const Radius.circular(6);

    return Align(
      alignment: minha ? Alignment.centerRight : Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.sizeOf(context).width * 0.78,
        ),
        child: Padding(
          padding: EdgeInsets.only(
            top: inicioGrupo ? 8 : 2,
            bottom: fimGrupo ? 2 : 0,
          ),
          child: Column(
            crossAxisAlignment: minha
                ? CrossAxisAlignment.end
                : CrossAxisAlignment.start,
            children: [
              DecoratedBox(
                decoration: BoxDecoration(
                  color: minha ? AppColors.primary : const Color(0xFFECECEA),
                  borderRadius: BorderRadius.only(
                    topLeft: raioCheio,
                    topRight: raioCheio,
                    bottomLeft: minha
                        ? raioCheio
                        : (fimGrupo ? raioCauda : raioCheio),
                    bottomRight: minha
                        ? (fimGrupo ? raioCauda : raioCheio)
                        : raioCheio,
                  ),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 9,
                  ),
                  child: Text(
                    mensagem.mensagem,
                    style: TextStyle(
                      fontSize: 15,
                      height: 1.35,
                      color: minha ? Colors.white : AppColors.textPrimary,
                    ),
                  ),
                ),
              ),
              if (fimGrupo) ...[
                const SizedBox(height: 4),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      AppFormatters.time(mensagem.criadoEm),
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.textTertiary,
                      ),
                    ),
                    if (minha) ...[
                      const SizedBox(width: 4),
                      Icon(
                        enviando
                            ? Icons.schedule_rounded
                            : mensagem.visualizada
                            ? Icons.done_all_rounded
                            : Icons.done_rounded,
                        size: 13,
                        color: mensagem.visualizada && !enviando
                            ? AppColors.primary
                            : AppColors.textTertiary,
                      ),
                    ],
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _ConversaVazia extends StatelessWidget {
  const _ConversaVazia();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.chat_bubble_outline_rounded,
              size: 42,
              color: AppColors.textTertiary,
            ),
            SizedBox(height: 12),
            Text(
              'Nenhuma mensagem ainda',
              style: TextStyle(
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            SizedBox(height: 4),
            Text(
              'Escreva abaixo para começar a conversa sobre este serviço.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
            ),
          ],
        ),
      ),
    );
  }
}

class _CarregandoConversa extends StatelessWidget {
  const _CarregandoConversa();

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(12, 16, 12, 12),
      physics: const NeverScrollableScrollPhysics(),
      children: const [
        _EsqueletoBolha(largura: 180, alinhadoADireita: false),
        _EsqueletoBolha(largura: 230, alinhadoADireita: true),
        _EsqueletoBolha(largura: 150, alinhadoADireita: true),
        _EsqueletoBolha(largura: 210, alinhadoADireita: false),
      ],
    );
  }
}

class _EsqueletoBolha extends StatelessWidget {
  const _EsqueletoBolha({
    required this.largura,
    required this.alinhadoADireita,
  });

  final double largura;
  final bool alinhadoADireita;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: alinhadoADireita
          ? Alignment.centerRight
          : Alignment.centerLeft,
      child: Container(
        width: largura,
        height: 42,
        margin: const EdgeInsets.only(bottom: 10),
        decoration: BoxDecoration(
          color: AppColors.surfaceVariant,
          borderRadius: BorderRadius.circular(18),
        ),
      ),
    );
  }
}

// ── Barra de input ────────────────────────────────────────────────────────
class _InputBar extends StatefulWidget {
  final TextEditingController controlador;
  final VoidCallback aoEnviar;

  const _InputBar({required this.controlador, required this.aoEnviar});

  @override
  State<_InputBar> createState() => _InputBarState();
}

class _InputBarState extends State<_InputBar> {
  @override
  void initState() {
    super.initState();
    widget.controlador.addListener(_atualizar);
  }

  @override
  void didUpdateWidget(covariant _InputBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controlador != widget.controlador) {
      oldWidget.controlador.removeListener(_atualizar);
      widget.controlador.addListener(_atualizar);
    }
  }

  @override
  void dispose() {
    widget.controlador.removeListener(_atualizar);
    super.dispose();
  }

  void _atualizar() => setState(() {});

  @override
  Widget build(BuildContext context) {
    final podeEnviar = widget.controlador.text.trim().isNotEmpty;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        10,
        6,
        10,
        MediaQuery.paddingOf(context).bottom + 8,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: TextField(
              controller: widget.controlador,
              minLines: 1,
              maxLines: 4,
              style: const TextStyle(fontSize: 15, height: 1.2),
              textCapitalization: TextCapitalization.sentences,
              textInputAction: TextInputAction.newline,
              decoration: InputDecoration(
                hintText: 'Mensagem',
                hintStyle: const TextStyle(
                  fontSize: 15,
                  color: AppColors.textTertiary,
                ),
                filled: true,
                fillColor: AppColors.surface,
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 8,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(20),
                  borderSide: const BorderSide(color: AppColors.border),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(20),
                  borderSide: const BorderSide(color: AppColors.border),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(20),
                  borderSide: const BorderSide(color: AppColors.primary),
                ),
              ),
            ),
          ),
          const SizedBox(width: 4),
          IconButton(
            tooltip: 'Enviar mensagem',
            onPressed: podeEnviar ? widget.aoEnviar : null,
            visualDensity: VisualDensity.compact,
            icon: const Icon(Icons.send_rounded, size: 22),
            color: podeEnviar ? AppColors.primary : AppColors.textTertiary,
          ),
        ],
      ),
    );
  }
}
