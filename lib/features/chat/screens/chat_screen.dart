import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:web_socket_channel/io.dart';
import 'package:web_socket_channel/web_socket_channel.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/network/api_client.dart';
import '../../../core/storage/secure_storage.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/midia_url.dart';
import '../../../core/widgets/app_avatar.dart';
import '../../../core/widgets/voice_input_button.dart';
import '../models/chat_model.dart';
import '../providers/chat_contato_provider.dart';
import 'chats_list_screen.dart';

final chatMessagesProvider = FutureProvider.autoDispose
    .family<List<MessageModel>, String>((ref, chatId) async {
      final idUsuario = await SecureStorage.getUserId() ?? '';
      final resposta = await ApiClient.dio.get(
        '/chats/$chatId/messages',
        queryParameters: {'limit': 50},
      );
      return mensagensDaResposta(resposta.data, idUsuario);
    });

final chatDetailsProvider = FutureProvider.autoDispose
    .family<ChatModel, String>((ref, chatId) async {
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
final chatContatoProvider = FutureProvider.autoDispose
    .family<ChatContato, ({String chatId, bool? souPrestador})>((
      ref,
      chave,
    ) async {
      final chat = await ref.watch(chatDetailsProvider(chave.chatId).future);
      final contatoDoChat = ChatContato(
        nome: chat.outroNome,
        foto: chat.outraFoto,
        prestadorId: chat.prestadorId,
      );

      try {
        final daOrdem = await ref.watch(
          contatoDaOrdemProvider((
            ordemServicoId: chat.ordemServicoId,
            souPrestador: chave.souPrestador,
          )).future,
        );
        // Os dados do chat descrevem o prestador; não servem para o contratante.
        return daOrdem.ehContratante
            ? daOrdem
            : daOrdem.completarCom(contatoDoChat);
      } catch (_) {
        return chave.souPrestador == true ? const ChatContato() : contatoDoChat;
      }
    });

/// Junta o histórico da API com as mensagens recebidas ou enviadas nesta
/// sessão, em ordem cronológica. Uma mensagem pendente (`local-`) some quando
/// a versão confirmada pelo servidor, com o mesmo texto, já está na lista.
List<MessageModel> combinarMensagens(
  List<MessageModel> historico,
  List<MessageModel> locais,
) {
  final porId = <String, MessageModel>{
    for (final mensagem in historico) mensagem.id: mensagem,
    for (final mensagem in locais) mensagem.id: mensagem,
  };
  final textosConfirmados = <String>{
    for (final mensagem in porId.values)
      if (mensagem.isMe && !mensagem.id.startsWith('local-')) mensagem.mensagem,
  };
  final mensagens = <MessageModel>[
    for (final mensagem in porId.values)
      if (!mensagem.id.startsWith('local-') ||
          !textosConfirmados.contains(mensagem.mensagem))
        mensagem,
  ]..sort((a, b) => a.criadoEm.compareTo(b.criadoEm));
  return List<MessageModel>.unmodifiable(mensagens);
}

class ChatScreen extends ConsumerStatefulWidget {
  final String chatId;
  final String otherName;
  final String? otherPhoto;
  final String codigoOs;

  /// Lado de quem abriu a conversa; `null` quando a origem não informa.
  final bool? souPrestador;

  const ChatScreen({
    super.key,
    required this.chatId,
    required this.otherName,
    this.otherPhoto,
    required this.codigoOs,
    this.souPrestador,
  });

  @override
  ConsumerState<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends ConsumerState<ChatScreen> {
  final _controladorMensagem = TextEditingController();
  final _controladorRolagem = ScrollController();
  final _mensagensLocais = ValueNotifier<List<MessageModel>>(
    const <MessageModel>[],
  );
  WebSocketChannel? _canal;
  StreamSubscription<dynamic>? _assinaturaCanal;
  String _idUsuario = '';
  late final _chaveContato = (
    chatId: widget.chatId,
    souPrestador: widget.souPrestador,
  );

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
    );

    try {
      // Token no cabeçalho: na URL ele ficaria gravado nos logs do servidor.
      final canal = IOWebSocketChannel.connect(
        uriWebSocket,
        headers: {'Authorization': 'Bearer $token'},
      );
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
    final atuais = _mensagensLocais.value;
    if (atuais.any((item) => item.id == mensagem.id)) return;

    final proximas = [...atuais];
    final indicePendente = mensagem.isMe
        ? proximas.indexWhere(
            (item) =>
                item.id.startsWith('local-') &&
                item.mensagem == mensagem.mensagem,
          )
        : -1;
    if (indicePendente >= 0) {
      proximas[indicePendente] = mensagem;
    } else {
      proximas.add(mensagem);
    }
    _mensagensLocais.value = List<MessageModel>.unmodifiable(proximas);
    _rolarParaFim();
  }

  void _removerUltimaMensagemPendente() {
    final proximas = [..._mensagensLocais.value];
    final indice = proximas.lastIndexWhere(
      (item) => item.id.startsWith('local-'),
    );
    if (indice < 0) return;
    proximas.removeAt(indice);
    _mensagensLocais.value = List<MessageModel>.unmodifiable(proximas);
  }

  void _rolarParaFim() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_controladorRolagem.hasClients) return;
      _controladorRolagem.animateTo(
        0,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      );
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

    _mensagensLocais.value = List<MessageModel>.unmodifiable([
      ..._mensagensLocais.value,
      mensagemTemporaria,
    ]);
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
      _mensagensLocais.value = List<MessageModel>.unmodifiable(
        _mensagensLocais.value.where(
          (item) => !identical(item, mensagemTemporaria),
        ),
      );
      _controladorMensagem.text = texto;
      _mostrarErro('Não foi possível enviar a mensagem. Tente novamente.');
    }
  }

  Future<void> _abrirPerfil(ChatContato? contato) async {
    var resolvido = contato;
    final temDestino =
        resolvido != null &&
        (resolvido.ehContratante ||
            (resolvido.prestadorId?.isNotEmpty ?? false));
    if (!temDestino) {
      try {
        resolvido = await ref.read(chatContatoProvider(_chaveContato).future);
      } catch (_) {
        resolvido = null;
      }
    }

    if (!mounted) return;
    final clienteId = resolvido?.clienteId;
    if (resolvido != null && resolvido.ehContratante && clienteId != null) {
      context.push(
        '/clients/${Uri.encodeComponent(clienteId)}',
        extra: {'nome': resolvido.nome, 'foto': resolvido.foto},
      );
      return;
    }

    final prestadorId = resolvido?.prestadorId;
    if (prestadorId == null || prestadorId.isEmpty) {
      _mostrarErro('Não foi possível abrir este perfil.');
      return;
    }
    context.push('/providers/${Uri.encodeComponent(prestadorId)}');
  }

  void _mostrarErro(String mensagem) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(mensagem), backgroundColor: AppColors.error),
    );
  }

  @override
  void dispose() {
    _assinaturaCanal?.cancel();
    _canal?.sink.close();
    _controladorMensagem.dispose();
    _controladorRolagem.dispose();
    _mensagensLocais.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: _ChatAppBar(
        chaveContato: _chaveContato,
        nomeInicial: widget.otherName,
        fotoInicial: resolverUrlMidia(widget.otherPhoto),
        aoVoltar: context.pop,
        aoAbrirPerfil: _abrirPerfil,
      ),
      body: Column(
        children: [
          Expanded(
            child: _ListaMensagens(
              chatId: widget.chatId,
              mensagensLocais: _mensagensLocais,
              controladorRolagem: _controladorRolagem,
            ),
          ),
          _InputBar(controlador: _controladorMensagem, aoEnviar: _enviar),
        ],
      ),
    );
  }
}

// ── Lista de mensagens ────────────────────────────────────────────────────
class _ListaMensagens extends ConsumerStatefulWidget {
  const _ListaMensagens({
    required this.chatId,
    required this.mensagensLocais,
    required this.controladorRolagem,
  });

  final String chatId;
  final ValueListenable<List<MessageModel>> mensagensLocais;
  final ScrollController controladorRolagem;

  @override
  ConsumerState<_ListaMensagens> createState() => _ListaMensagensState();
}

class _ListaMensagensState extends ConsumerState<_ListaMensagens> {
  List<MessageModel>? _historicoUsado;
  List<MessageModel>? _locaisUsados;
  List<MessageModel> _combinadas = const <MessageModel>[];

  List<MessageModel> _combinar(
    List<MessageModel> historico,
    List<MessageModel> locais,
  ) {
    if (identical(historico, _historicoUsado) &&
        identical(locais, _locaisUsados)) {
      return _combinadas;
    }
    _historicoUsado = historico;
    _locaisUsados = locais;
    return _combinadas = combinarMensagens(historico, locais);
  }

  @override
  Widget build(BuildContext context) {
    final historyAsync = ref.watch(chatMessagesProvider(widget.chatId));

    return ValueListenableBuilder<List<MessageModel>>(
      valueListenable: widget.mensagensLocais,
      builder: (context, locais, _) {
        final mensagens = _combinar(
          historyAsync.valueOrNull ?? const <MessageModel>[],
          locais,
        );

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

        return ListView.builder(
          controller: widget.controladorRolagem,
          reverse: true,
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
          itemCount: mensagens.length,
          itemBuilder: (_, indiceInvertido) {
            final indice = mensagens.length - 1 - indiceInvertido;
            final mensagem = mensagens[indice];
            final anterior = indice > 0 ? mensagens[indice - 1] : null;
            final proxima = indice < mensagens.length - 1
                ? mensagens[indice + 1]
                : null;
            final mostrarData =
                anterior == null ||
                !_mesmoDia(mensagem.criadoEm, anterior.criadoEm);
            final inicioGrupo =
                anterior == null ||
                mostrarData ||
                !_mesmoGrupo(mensagem, anterior);
            final fimGrupo =
                proxima == null ||
                !_mesmoDia(mensagem.criadoEm, proxima.criadoEm) ||
                !_mesmoGrupo(mensagem, proxima);
            return Column(
              key: ValueKey(mensagem.id),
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
      },
    );
  }
}

bool _mesmoDia(DateTime primeira, DateTime segunda) {
  return primeira.year == segunda.year &&
      primeira.month == segunda.month &&
      primeira.day == segunda.day;
}

bool _mesmoGrupo(MessageModel atual, MessageModel vizinha) {
  return atual.isMe == vizinha.isMe &&
      atual.criadoEm.difference(vizinha.criadoEm).inMinutes.abs() < 8 &&
      _mesmoDia(atual.criadoEm, vizinha.criadoEm);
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
class _ChatAppBar extends ConsumerWidget implements PreferredSizeWidget {
  final ({String chatId, bool? souPrestador}) chaveContato;
  final String nomeInicial;
  final String? fotoInicial;
  final VoidCallback aoVoltar;
  final ValueChanged<ChatContato?> aoAbrirPerfil;

  const _ChatAppBar({
    required this.chaveContato,
    required this.nomeInicial,
    this.fotoInicial,
    required this.aoVoltar,
    required this.aoAbrirPerfil,
  });

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final contato = ref.watch(chatContatoProvider(chaveContato)).valueOrNull;
    final nome = contato?.nome ?? nomeInicial;
    final foto = contato?.foto ?? fotoInicial;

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
                  tooltip: contato?.ehContratante ?? false
                      ? 'Ver perfil do contratante'
                      : 'Ver perfil do profissional',
                  onPressed: () => aoAbrirPerfil(contato),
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
  static const _raioCheio = Radius.circular(20);
  static const _raioCauda = Radius.circular(6);
  static const _textoMeu = TextStyle(
    fontSize: 15,
    height: 1.35,
    color: Colors.white,
  );
  static const _textoOutro = TextStyle(
    fontSize: 15,
    height: 1.35,
    color: AppColors.textPrimary,
  );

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
                    topLeft: _raioCheio,
                    topRight: _raioCheio,
                    bottomLeft: minha || !fimGrupo ? _raioCheio : _raioCauda,
                    bottomRight: minha && fimGrupo ? _raioCauda : _raioCheio,
                  ),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 9,
                  ),
                  child: Text(
                    mensagem.mensagem,
                    style: minha ? _textoMeu : _textoOutro,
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
class _InputBar extends StatelessWidget {
  static final _borda = OutlineInputBorder(
    borderRadius: BorderRadius.circular(20),
    borderSide: const BorderSide(color: AppColors.border),
  );
  static final _bordaFoco = OutlineInputBorder(
    borderRadius: BorderRadius.circular(20),
    borderSide: const BorderSide(color: AppColors.primary),
  );

  final TextEditingController controlador;
  final VoidCallback aoEnviar;

  const _InputBar({required this.controlador, required this.aoEnviar});

  @override
  Widget build(BuildContext context) {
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
            child: VoiceInputCorner(
              controller: controlador,
              maxLength: 1000,
              tooltip: 'Ditar mensagem',
              child: TextField(
                controller: controlador,
                minLines: 1,
                maxLines: 4,
                maxLength: 1000,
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
                  contentPadding: const EdgeInsets.fromLTRB(14, 8, 48, 8),
                  border: _borda,
                  enabledBorder: _borda,
                  focusedBorder: _bordaFoco,
                  counterText: '',
                ),
              ),
            ),
          ),
          const SizedBox(width: 4),
          ValueListenableBuilder<TextEditingValue>(
            valueListenable: controlador,
            builder: (context, valor, _) {
              final podeEnviar = valor.text.trim().isNotEmpty;
              return IconButton(
                tooltip: 'Enviar mensagem',
                onPressed: podeEnviar ? aoEnviar : null,
                visualDensity: VisualDensity.compact,
                icon: const Icon(Icons.send_rounded, size: 22),
                color: podeEnviar ? AppColors.primary : AppColors.textTertiary,
              );
            },
          ),
        ],
      ),
    );
  }
}
