import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/network/api_client.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/app_avatar.dart';
import '../models/chat_model.dart';

final chatsProvider = FutureProvider<List<ChatModel>>((ref) async {
  final res = await ApiClient.dio.get('/chats');
  final data = res.data['data'] ?? res.data;
  final list = data is Map ? data['chats'] ?? data['data'] ?? [] : data;
  return (list as List<dynamic>).map((e) => ChatModel.fromJson(e as Map<String, dynamic>)).toList();
});

class ChatsListScreen extends ConsumerWidget {
  const ChatsListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final chatsAsync = ref.watch(chatsProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Mensagens')),
      body: chatsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator(color: AppColors.primary)),
        error: (e, _) => Center(child: Text('Erro: $e')),
        data: (chats) {
          if (chats.isEmpty) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.chat_bubble_outline_rounded, size: 64, color: AppColors.border),
                  const SizedBox(height: 12),
                  const Text('Nenhuma conversa ainda', style: TextStyle(color: AppColors.textSecondary)),
                  const SizedBox(height: 4),
                  const Text('Mensagens aparecem aqui após uma OS ser criada', style: TextStyle(fontSize: 13, color: AppColors.textTertiary)),
                ],
              ),
            );
          }
          return RefreshIndicator(
            color: AppColors.primary,
            onRefresh: () => ref.refresh(chatsProvider.future),
            child: ListView.separated(
              itemCount: chats.length,
              separatorBuilder: (_, __) => const Divider(height: 1, indent: 72),
              itemBuilder: (_, i) => _ChatTile(chat: chats[i]),
            ),
          );
        },
      ),
    );
  }
}

class _ChatTile extends StatelessWidget {
  final ChatModel chat;

  const _ChatTile({required this.chat});

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: AppAvatar(name: chat.outroNome ?? 'U', imageUrl: chat.outraFoto, radius: 24, showBadge: true, isOnline: true),
      title: Row(
        children: [
          Expanded(
            child: Text(
              chat.outroNome ?? 'Usuário',
              style: TextStyle(fontWeight: chat.unreadCount > 0 ? FontWeight.w700 : FontWeight.w500),
            ),
          ),
          if (chat.ultimaMensagemEm != null)
            Text(
              AppFormatters.timeAgo(chat.ultimaMensagemEm!),
              style: const TextStyle(fontSize: 12, color: AppColors.textTertiary),
            ),
        ],
      ),
      subtitle: Row(
        children: [
          Expanded(
            child: Text(
              chat.ultimaMensagem ?? chat.codigoOs,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: chat.unreadCount > 0 ? AppColors.textPrimary : AppColors.textSecondary,
                fontWeight: chat.unreadCount > 0 ? FontWeight.w500 : FontWeight.w400,
              ),
            ),
          ),
          if (chat.unreadCount > 0)
            Container(
              margin: const EdgeInsets.only(left: 6),
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: const BoxDecoration(color: AppColors.primary, shape: BoxShape.circle),
              child: Text(
                '${chat.unreadCount}',
                style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.dark),
              ),
            ),
        ],
      ),
      onTap: () => context.push(
        '/chat/${chat.id}',
        extra: {'otherName': chat.outroNome ?? 'Usuário', 'otherPhoto': chat.outraFoto, 'codigoOs': chat.codigoOs},
      ),
    );
  }
}
