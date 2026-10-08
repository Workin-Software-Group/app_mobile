import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/network/api_client.dart';
import '../../../core/utils/midia_url.dart';
import '../../../core/utils/navegacao.dart';
import '../../../core/widgets/app_avatar.dart';
import '../../../core/widgets/skeleton.dart';

class ClientePublico {
  const ClientePublico({required this.nome, this.foto});

  factory ClientePublico.fromJson(Map<String, dynamic> json) => ClientePublico(
    nome: json['nome']?.toString().trim().isNotEmpty == true
        ? json['nome'].toString().trim()
        : 'Contratante',
    foto: resolverUrlMidia(json['foto_perfil']?.toString()),
  );

  final String nome;
  final String? foto;
}

final clientePublicoProvider = FutureProvider.autoDispose
    .family<ClientePublico, String>((ref, id) async {
      final resposta = await ApiClient.dio.get(
        '/users/${Uri.encodeComponent(id)}/public',
      );
      final corpo = resposta.data;
      final dados = corpo is Map ? corpo['data'] ?? corpo : corpo;
      if (dados is! Map) {
        throw const FormatException('Perfil do contratante inválido.');
      }
      return ClientePublico.fromJson(Map<String, dynamic>.from(dados));
    });

/// Perfil do contratante visto pelo prestador, aberto a partir do chat.
class ClientPublicProfileScreen extends ConsumerWidget {
  const ClientPublicProfileScreen({
    super.key,
    required this.clienteId,
    this.nomeInicial,
    this.fotoInicial,
  });

  final String clienteId;
  final String? nomeInicial;
  final String? fotoInicial;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(clientePublicoProvider(clienteId));
    final cliente = async.valueOrNull;
    final nome = cliente?.nome ?? nomeInicial;
    final foto = cliente?.foto ?? fotoInicial;

    return Scaffold(
      backgroundColor: Colors.white,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _Cabecalho(nome: nome, foto: foto),
          Expanded(
            child: async.hasError && nomeInicial == null
                ? _Erro(
                    aoTentarNovamente: () =>
                        ref.invalidate(clientePublicoProvider(clienteId)),
                  )
                : const _Informacoes(),
          ),
        ],
      ),
    );
  }
}

class _Cabecalho extends StatelessWidget {
  const _Cabecalho({required this.nome, this.foto});

  final String? nome;
  final String? foto;

  @override
  Widget build(BuildContext context) {
    final nome = this.nome;
    return Container(
      color: const Color(0xFF260035),
      padding: EdgeInsets.fromLTRB(
        20,
        MediaQuery.paddingOf(context).top + 8,
        20,
        24,
      ),
      child: Column(
        children: [
          Row(
            children: [
              IconButton.filledTonal(
                tooltip: 'Voltar',
                onPressed: () => voltar(context, fallback: '/provider'),
                icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 18),
                style: IconButton.styleFrom(
                  backgroundColor: Colors.white.withValues(alpha: 0.14),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
              const Expanded(
                child: Text(
                  'Perfil do contratante',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: 48),
            ],
          ),
          const SizedBox(height: 22),
          Row(
            children: [
              if (nome == null)
                const SkeletonBox(width: 76, height: 76, borderRadius: 38)
              else
                DecoratedBox(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: AppColors.primary, width: 2),
                  ),
                  child: AppAvatar(name: nome, imageUrl: foto, radius: 36),
                ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (nome == null)
                      const SkeletonBox(width: 150, height: 16)
                    else
                      Text(
                        nome,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: const Text(
                        'CONTRATANTE',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.6,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Informacoes extends StatelessWidget {
  const _Informacoes();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.all(16),
      child: Align(
        alignment: Alignment.topCenter,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: AppColors.background,
            borderRadius: BorderRadius.all(Radius.circular(14)),
            border: Border.fromBorderSide(BorderSide(color: AppColors.border)),
          ),
          child: Padding(
            padding: EdgeInsets.all(14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.info_outline_rounded,
                  size: 20,
                  color: AppColors.textSecondary,
                ),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Este é o cliente que contratou o serviço. Use o chat '
                    'para combinar horário, local e detalhes do atendimento.',
                    style: TextStyle(
                      fontSize: 13,
                      height: 1.4,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Erro extends StatelessWidget {
  const _Erro({required this.aoTentarNovamente});

  final VoidCallback aoTentarNovamente;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text('Não foi possível carregar o perfil.'),
          TextButton(
            onPressed: aoTentarNovamente,
            child: const Text('Tentar novamente'),
          ),
        ],
      ),
    );
  }
}
