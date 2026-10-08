import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/network/api_client.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/app_avatar.dart';
import '../../../core/widgets/skeleton.dart';
import '../models/chat_model.dart';
import '../providers/chat_contato_provider.dart';

final chatsProvider = FutureProvider<List<ChatModel>>((ref) async {
  final resposta = await ApiClient.dio.get<Map<String, dynamic>>('/chats');
  final corpo = resposta.data;
  final dados = corpo?['data'] ?? corpo;
  final itens = dados is Map ? dados['chats'] ?? dados['data'] : dados;

  if (itens is! List) return const [];
  return itens
      .whereType<Map>()
      .map((item) => ChatModel.fromJson(Map<String, dynamic>.from(item)))
      .where((chat) => chat.id.isNotEmpty)
      .toList(growable: false);
});

class ChatsListScreen extends ConsumerWidget {
  const ChatsListScreen({super.key, this.souPrestador = false});

  /// Área do prestador mostra o contratante; a do contratante, o prestador.
  final bool souPrestador;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final chatsAsync = ref.watch(chatsProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Mensagens')),
      body: chatsAsync.when(
        loading: () => const _ChatsLoadingSkeleton(),
        error: (_, _) => _ErroAoCarregar(
          onTentarNovamente: () => ref.invalidate(chatsProvider),
        ),
        data: (chats) {
          if (chats.isEmpty) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.chat_bubble_outline_rounded,
                    size: 64,
                    color: AppColors.border,
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Nenhuma conversa ainda',
                    style: TextStyle(color: AppColors.textSecondary),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Mensagens aparecem aqui após uma OS ser criada',
                    style: TextStyle(
                      fontSize: 13,
                      color: AppColors.textTertiary,
                    ),
                  ),
                ],
              ),
            );
          }
          return RefreshIndicator(
            color: AppColors.primary,
            onRefresh: () => ref.refresh(chatsProvider.future),
            child: ListView.separated(
              itemCount: chats.length,
              separatorBuilder: (_, _) => const Divider(height: 1, indent: 72),
              itemBuilder: (_, i) => _ChatTile(
                key: ValueKey(chats[i].id),
                chat: chats[i],
                souPrestador: souPrestador,
              ),
            ),
          );
        },
      ),
    );
  }
}

class _ChatsLoadingSkeleton extends StatelessWidget {
  const _ChatsLoadingSkeleton();

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      physics: const NeverScrollableScrollPhysics(),
      itemCount: 6,
      separatorBuilder: (_, _) => const Divider(height: 1, indent: 72),
      itemBuilder: (_, _) => const _ChatTileSkeleton(),
    );
  }
}

class _ChatTileSkeleton extends StatelessWidget {
  const _ChatTileSkeleton();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          SkeletonBox(width: 48, height: 48, borderRadius: 24),
          SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    SkeletonBox(width: 130, height: 14),
                    Spacer(),
                    SkeletonBox(width: 36, height: 11),
                  ],
                ),
                SizedBox(height: 8),
                SkeletonBox(width: 190, height: 12),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ErroAoCarregar extends StatelessWidget {
  const _ErroAoCarregar({required this.onTentarNovamente});

  final VoidCallback onTentarNovamente;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.error_outline, size: 48, color: AppColors.error),
          const SizedBox(height: 12),
          const Text('Não foi possível carregar as conversas.'),
          const SizedBox(height: 8),
          TextButton(
            onPressed: onTentarNovamente,
            child: const Text('Tentar novamente'),
          ),
        ],
      ),
    );
  }
}

class _ChatTile extends ConsumerWidget {
  final ChatModel chat;
  final bool souPrestador;

  const _ChatTile({super.key, required this.chat, required this.souPrestador});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final contato = ref
        .watch(
          contatoDaOrdemProvider((
            ordemServicoId: chat.ordemServicoId,
            souPrestador: souPrestador,
          )),
        )
        .valueOrNull;
    final nome =
        contato?.nome ??
        (souPrestador ? null : chat.outroNome) ??
        (souPrestador ? 'Contratante' : 'Usuário');
    final foto = contato?.foto ?? (souPrestador ? null : chat.outraFoto);

    return ListTile(
      leading: AppAvatar(
        name: nome,
        imageUrl: foto,
        radius: 24,
        showBadge: true,
        isOnline: true,
      ),
      title: Row(
        children: [
          Expanded(
            child: Text(
              nome,
              style: TextStyle(
                fontWeight: chat.unreadCount > 0
                    ? FontWeight.w700
                    : FontWeight.w500,
              ),
            ),
          ),
          if (chat.ultimaMensagemEm != null)
            Text(
              AppFormatters.timeAgo(chat.ultimaMensagemEm!),
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.textTertiary,
              ),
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
                color: chat.unreadCount > 0
                    ? AppColors.textPrimary
                    : AppColors.textSecondary,
                fontWeight: chat.unreadCount > 0
                    ? FontWeight.w500
                    : FontWeight.w400,
              ),
            ),
          ),
          if (chat.unreadCount > 0)
            Container(
              margin: const EdgeInsets.only(left: 6),
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: const BoxDecoration(
                color: AppColors.primary,
                shape: BoxShape.circle,
              ),
              child: Text(
                '${chat.unreadCount}',
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: AppColors.dark,
                ),
              ),
            ),
        ],
      ),
      onTap: () => context.push(
        '/chat/${chat.id}',
        extra: {
          'otherName': nome,
          'otherPhoto': foto,
          'codigoOs': chat.codigoOs,
          'souPrestador': souPrestador,
        },
      ),
    );
  }
}
