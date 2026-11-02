import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/network/api_client.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/app_avatar.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/option_filter_sheet.dart';
import '../../../core/widgets/skeleton.dart';
import '../../requests/widgets/solicitacoes_widgets.dart';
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

class ChatsListScreen extends ConsumerStatefulWidget {
  const ChatsListScreen({super.key, this.souPrestador = false});

  /// Área do prestador mostra o contratante; a do contratante, o prestador.
  final bool souPrestador;

  @override
  ConsumerState<ChatsListScreen> createState() => _ChatsListScreenState();
}

class _ChatsListScreenState extends ConsumerState<ChatsListScreen> {
  static const _ordenacoes = <(String, String)>[
    ('recentes', 'Mais recentes'),
    ('nao_lidas', 'Não lidas primeiro'),
  ];

  final _buscaCtrl = TextEditingController();
  bool _somenteNaoLidas = false;
  String _ordenacao = 'recentes';
  String _busca = '';

  @override
  void dispose() {
    _buscaCtrl.dispose();
    super.dispose();
  }

  Future<void> _abrirFiltros() async {
    final escolhida = await showOptionFilterSheet(
      context: context,
      sectionLabel: 'ORDENAR',
      selected: _ordenacao,
      options: _ordenacoes,
    );
    if (!mounted || escolhida == null) return;
    setState(() => _ordenacao = escolhida);
  }

  String _nomeDe(ChatModel chat) {
    final contato = ref
        .watch(
          contatoDaOrdemProvider((
            ordemServicoId: chat.ordemServicoId,
            souPrestador: widget.souPrestador,
          )),
        )
        .valueOrNull;
    return contato?.nome ??
        (widget.souPrestador ? null : chat.outroNome) ??
        (widget.souPrestador ? 'Contratante' : 'Usuário');
  }

  List<ChatModel> _filtrar(List<ChatModel> chats) {
    final termo = _busca.trim().toLowerCase();
    final lista = chats.where((chat) {
      if (_somenteNaoLidas && chat.unreadCount == 0) return false;
      if (termo.isEmpty) return true;
      return _nomeDe(chat).toLowerCase().contains(termo) ||
          chat.codigoOs.toLowerCase().contains(termo) ||
          (chat.ultimaMensagem ?? '').toLowerCase().contains(termo);
    }).toList();
    if (_ordenacao == 'nao_lidas') {
      lista.sort((a, b) {
        if ((a.unreadCount > 0) != (b.unreadCount > 0)) {
          return a.unreadCount > 0 ? -1 : 1;
        }
        return 0;
      });
    }
    return lista;
  }

  @override
  Widget build(BuildContext context) {
    final chatsAsync = ref.watch(chatsProvider);

    return Scaffold(
      backgroundColor: AppColors.surface,
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 12, 12),
              child: Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Mensagens',
                      style: TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                  BotaoFiltroRedondo(
                    ativo: _ordenacao != 'recentes',
                    tooltip: 'Filtrar conversas',
                    onPressed: _abrirFiltros,
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
              child: TextField(
                controller: _buscaCtrl,
                onChanged: (v) => setState(() => _busca = v),
                textInputAction: TextInputAction.search,
                decoration: InputDecoration(
                  hintText: 'Buscar conversa',
                  hintStyle: const TextStyle(
                    fontSize: 14,
                    color: AppColors.textTertiary,
                  ),
                  prefixIcon: const Icon(
                    Icons.search_rounded,
                    color: AppColors.textSecondary,
                  ),
                  suffixIcon: _busca.isEmpty
                      ? null
                      : IconButton(
                          icon: const Icon(Icons.close_rounded, size: 18),
                          onPressed: () {
                            _buscaCtrl.clear();
                            setState(() => _busca = '');
                          },
                        ),
                  filled: true,
                  fillColor: AppColors.surfaceVariant,
                  contentPadding: const EdgeInsets.symmetric(vertical: 12),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide.none,
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide.none,
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 4),
              child: Align(
                alignment: Alignment.centerLeft,
                child: PilulasFiltro<bool>(
                  opcoes: const [(false, 'Todas'), (true, 'Não lidas')],
                  selecionada: _somenteNaoLidas,
                  onSelecionar: (v) => setState(() => _somenteNaoLidas = v),
                ),
              ),
            ),
            Expanded(
              child: chatsAsync.when(
                loading: () => const _ChatsLoadingSkeleton(),
                error: (_, _) => _ErroAoCarregar(
                  onTentarNovamente: () => ref.invalidate(chatsProvider),
                ),
                data: (chats) {
                  if (chats.isEmpty) {
                    return const EmptyState(
                      type: EmptyStateType.chat,
                      title: 'Nenhuma conversa ainda',
                      subtitle:
                          'Mensagens aparecem aqui após uma OS ser criada.',
                    );
                  }
                  final visiveis = _filtrar(chats);
                  if (visiveis.isEmpty) {
                    return EmptyState(
                      type: EmptyStateType.search,
                      title: 'Nenhuma conversa encontrada',
                      subtitle: _busca.trim().isNotEmpty
                          ? 'Nada corresponde a "${_busca.trim()}".'
                          : 'Você não tem conversas não lidas.',
                    );
                  }
                  return RefreshIndicator(
                    color: AppColors.dark,
                    onRefresh: () => ref.refresh(chatsProvider.future),
                    child: ListView.separated(
                      itemCount: visiveis.length,
                      separatorBuilder: (_, _) =>
                          const Divider(height: 1, indent: 72),
                      itemBuilder: (_, i) => _ChatTile(
                        key: ValueKey(visiveis[i].id),
                        chat: visiveis[i],
                        souPrestador: widget.souPrestador,
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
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
                color: AppColors.dark,
                shape: BoxShape.circle,
              ),
              child: Text(
                '${chat.unreadCount}',
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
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
