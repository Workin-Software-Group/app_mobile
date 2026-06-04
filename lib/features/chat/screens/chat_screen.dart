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

final chatMessagesProvider = FutureProvider.family<List<MessageModel>, String>((ref, chatId) async {
  final userId = await SecureStorage.getUserId() ?? '';
  final res = await ApiClient.dio.get('/chats/$chatId/messages', queryParameters: {'limit': 50});
  final data = res.data['data'] ?? res.data;
  final list = data is Map ? data['messages'] ?? data['data'] ?? [] : data;
  return (list as List<dynamic>)
      .map((e) => MessageModel.fromJson(e as Map<String, dynamic>, userId))
      .toList()
      .reversed
      .toList();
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
  final _msgCtrl = TextEditingController();
  final _scrollCtrl = ScrollController();
  WebSocketChannel? _channel;
  final List<MessageModel> _local = [];
  String _userId = '';
  bool _isTyping = false;

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    _userId = await SecureStorage.getUserId() ?? '';
    final token = await SecureStorage.getAccessToken();
    final wsUrl = ApiClient.baseUrl.replaceFirst('http', 'ws').replaceFirst('/api/v1', '');
    try {
      _channel = WebSocketChannel.connect(
        Uri.parse('$wsUrl/api/v1/ws/chats/${widget.chatId}?token=$token'),
      );
      _channel!.stream.listen((raw) {
        final msg = jsonDecode(raw.toString()) as Map<String, dynamic>;
        if (mounted) {
          setState(() => _local.add(MessageModel.fromJson(msg, _userId)));
          _scrollToBottom();
        }
      });
    } catch (_) {}
    await ApiClient.dio.patch('/chats/${widget.chatId}/read');
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollCtrl.hasClients) {
        _scrollCtrl.animateTo(
          _scrollCtrl.position.maxScrollExtent,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _send() async {
    final text = _msgCtrl.text.trim();
    if (text.isEmpty) return;
    _msgCtrl.clear();

    final tempMsg = MessageModel(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      remetenteId: _userId,
      mensagem: text,
      visualizada: false,
      criadoEm: DateTime.now(),
      isMe: true,
    );

    setState(() => _local.add(tempMsg));
    _scrollToBottom();

    try {
      if (_channel != null) {
        _channel!.sink.add(jsonEncode({'mensagem': text}));
      } else {
        await ApiClient.dio.post('/chats/${widget.chatId}/messages', data: {'mensagem': text});
      }
    } catch (_) {}
  }

  @override
  void dispose() {
    _channel?.sink.close();
    _msgCtrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final historyAsync = ref.watch(chatMessagesProvider(widget.chatId));

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: _ChatAppBar(
        name: widget.otherName,
        photo: widget.otherPhoto,
        onBack: () => context.pop(),
        onCall: () {},
      ),
      body: Column(
        children: [
          // ── Banner da OS ──────────────────────────────
          _OsBanner(codigoOs: widget.codigoOs),

          // ── Mensagens ─────────────────────────────────
          Expanded(
            child: historyAsync.when(
              loading: () => const Center(child: CircularProgressIndicator(color: AppColors.primary)),
              error: (_, __) => const Center(child: Text('Erro ao carregar mensagens')),
              data: (history) {
                final all = [...history, ..._local];
                _scrollToBottom();
                return ListView.builder(
                  controller: _scrollCtrl,
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                  itemCount: all.length,
                  itemBuilder: (_, i) {
                    final showDate = i == 0 ||
                        all[i].criadoEm.day != all[i - 1].criadoEm.day;
                    return Column(
                      children: [
                        if (showDate) _DateDivider(dt: all[i].criadoEm),
                        _MessageBubble(msg: all[i]),
                      ],
                    );
                  },
                );
              },
            ),
          ),

          // ── Input ─────────────────────────────────────
          _InputBar(
            ctrl: _msgCtrl,
            onSend: _send,
            onChanged: (v) => setState(() => _isTyping = v.isNotEmpty),
          ),
        ],
      ),
    );
  }
}

// ── AppBar personalizado ──────────────────────────────────────────────────
class _ChatAppBar extends StatelessWidget implements PreferredSizeWidget {
  final String name;
  final String? photo;
  final VoidCallback onBack, onCall;

  const _ChatAppBar({
    required this.name,
    this.photo,
    required this.onBack,
    required this.onCall,
  });

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    return AppBar(
      backgroundColor: AppColors.surface,
      leading: BackButton(onPressed: onBack),
      titleSpacing: 0,
      title: Row(
        children: [
          AppAvatar(name: name, imageUrl: photo, radius: 18, showBadge: true, isOnline: true),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                const Text(
                  '● online · digitando...',
                  style: TextStyle(fontSize: 11, color: AppColors.textTertiary),
                ),
              ],
            ),
          ),
        ],
      ),
      actions: [
        Padding(
          padding: const EdgeInsets.only(right: 16),
          child: GestureDetector(
            onTap: onCall,
            child: Container(
              width: 38,
              height: 38,
              decoration: const BoxDecoration(color: AppColors.primary, shape: BoxShape.circle),
              child: const Icon(Icons.phone_rounded, size: 20, color: Colors.white),
            ),
          ),
        ),
      ],
      bottom: const PreferredSize(preferredSize: Size.fromHeight(1), child: Divider(height: 1)),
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
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
            decoration: BoxDecoration(
              color: AppColors.statusEmAndamento,
              borderRadius: BorderRadius.circular(5),
            ),
            child: const Text('EM ANDAMENTO', style: TextStyle(fontSize: 9, color: Colors.white, fontWeight: FontWeight.w700, letterSpacing: 0.3)),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(codigoOs, style: const TextStyle(color: Colors.white60, fontSize: 10, fontWeight: FontWeight.w500)),
                const Text('Instalação chuveiro · R\$110', style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600)),
              ],
            ),
          ),
          const Icon(Icons.expand_more_rounded, color: Colors.white38, size: 18),
        ],
      ),
    );
  }
}

// ── Divisor de data ───────────────────────────────────────────────────────
class _DateDivider extends StatelessWidget {
  final DateTime dt;

  const _DateDivider({required this.dt});

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    String label;
    if (dt.day == now.day) {
      label = 'Hoje';
    } else if (dt.day == now.day - 1) label = 'Ontem';
    else label = AppFormatters.date(dt).toUpperCase();

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 14),
      child: Row(
        children: [
          const Expanded(child: Divider()),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: Text(
              label,
              style: const TextStyle(fontSize: 11, color: AppColors.textTertiary, fontWeight: FontWeight.w600, letterSpacing: 0.5),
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
  final MessageModel msg;

  const _MessageBubble({required this.msg});

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: msg.isMe ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: EdgeInsets.only(
          bottom: 6,
          left: msg.isMe ? 60 : 0,
          right: msg.isMe ? 0 : 60,
        ),
        child: Column(
          crossAxisAlignment: msg.isMe ? CrossAxisAlignment.end : CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: msg.isMe ? AppColors.primary : AppColors.surface,
                borderRadius: BorderRadius.only(
                  topLeft: const Radius.circular(18),
                  topRight: const Radius.circular(18),
                  bottomLeft: msg.isMe ? const Radius.circular(18) : const Radius.circular(4),
                  bottomRight: msg.isMe ? const Radius.circular(4) : const Radius.circular(18),
                ),
                border: msg.isMe ? null : Border.all(color: AppColors.border),
                boxShadow: [
                  BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 4, offset: const Offset(0, 2))
                ],
              ),
              child: Text(
                msg.mensagem,
                style: TextStyle(
                  fontSize: 14,
                  height: 1.4,
                  color: msg.isMe ? AppColors.dark : AppColors.textPrimary,
                ),
              ),
            ),
            const SizedBox(height: 3),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  AppFormatters.time(msg.criadoEm),
                  style: const TextStyle(fontSize: 10, color: AppColors.textTertiary),
                ),
                if (msg.isMe) ...[
                  const SizedBox(width: 4),
                  Icon(
                    msg.visualizada ? Icons.done_all_rounded : Icons.done_rounded,
                    size: 12,
                    color: msg.visualizada ? AppColors.info : AppColors.textTertiary,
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
  final TextEditingController ctrl;
  final VoidCallback onSend;
  final void Function(String) onChanged;

  const _InputBar({required this.ctrl, required this.onSend, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.fromLTRB(16, 10, 16, MediaQuery.of(context).padding.bottom + 10),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      child: Row(
        children: [
          // Mic
          const Icon(Icons.mic_none_rounded, color: AppColors.textTertiary, size: 22),
          const SizedBox(width: 10),
          // Input
          Expanded(
            child: TextField(
              controller: ctrl,
              onChanged: onChanged,
              maxLines: null,
              textInputAction: TextInputAction.send,
              onSubmitted: (_) => onSend(),
              decoration: InputDecoration(
                hintText: 'Mensagem para ${ctrl.text.isEmpty ? "..." : ""}...',
                hintStyle: const TextStyle(fontSize: 14, color: AppColors.textTertiary),
                filled: true,
                fillColor: AppColors.background,
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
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
          // Enviar
          GestureDetector(
            onTap: onSend,
            child: Container(
              width: 42,
              height: 42,
              decoration: const BoxDecoration(color: AppColors.primary, shape: BoxShape.circle),
              child: const Icon(Icons.send_rounded, color: Colors.white, size: 20),
            ),
          ),
        ],
      ),
    );
  }
}
