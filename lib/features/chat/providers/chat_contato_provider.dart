import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../../core/storage/secure_storage.dart';
import '../../../core/utils/midia_url.dart';
import '../../profile/services/foto_perfil_service.dart';

/// Dados do outro participante de uma conversa.
///
/// [prestadorId] vem preenchido quando o outro lado é o prestador e
/// [clienteId] quando o outro lado é o contratante.
class ChatContato {
  const ChatContato({this.nome, this.foto, this.prestadorId, this.clienteId});

  final String? nome;
  final String? foto;
  final String? prestadorId;
  final String? clienteId;

  bool get ehContratante => clienteId != null && clienteId!.isNotEmpty;

  ChatContato completarCom(ChatContato outro) => ChatContato(
    nome: nome ?? outro.nome,
    foto: foto ?? outro.foto,
    prestadorId: ehContratante ? null : prestadorId ?? outro.prestadorId,
    clienteId: clienteId ?? outro.clienteId,
  );
}

/// Conversa vista de um dos lados: `souPrestador` é `true` na área do
/// prestador, `false` na do contratante e `null` quando a tela não sabe
/// (ex.: notificação), caso em que o usuário logado decide.
typedef ChaveContato = ({String ordemServicoId, bool? souPrestador});

final _ordemDoChatProvider =
    FutureProvider.family<Map<String, dynamic>?, String>((
      ref,
      ordemServicoId,
    ) async {
      final resposta = await ApiClient.dio.get(
        '/orders/${Uri.encodeComponent(ordemServicoId)}',
      );
      return _ordemDaResposta(resposta.data);
    });

/// O endpoint de chats nem sempre traz nome, foto e prestador do outro lado.
/// A ordem de serviço vinculada à conversa é a fonte completa desses dados.
final contatoDaOrdemProvider = FutureProvider.family<ChatContato, ChaveContato>(
  (ref, chave) async {
    if (chave.ordemServicoId.isEmpty) return const ChatContato();

    final ordem = await ref.watch(
      _ordemDoChatProvider(chave.ordemServicoId).future,
    );
    if (ordem == null) return const ChatContato();
    final idUsuario = await SecureStorage.getUserId() ?? '';
    return contatoDaOrdem(ordem, idUsuario, souPrestador: chave.souPrestador);
  },
);

/// Escolhe o outro participante da OS: na área do prestador mostra o
/// contratante; na do contratante, o prestador.
///
/// Sem [souPrestador], compara com o usuário logado. `prestador.id` é o id do
/// cadastro de prestador; quem identifica o usuário é `prestador.usuario_id`.
ChatContato contatoDaOrdem(
  Map<String, dynamic> ordem,
  String idUsuario, {
  bool? souPrestador,
}) {
  final prestador = _mapa(ordem['prestador']);
  final cliente = _mapa(ordem['cliente']);
  final idPrestador = _texto(prestador?['id'] ?? ordem['prestador_id']);
  final idUsuarioPrestador = _texto(prestador?['usuario_id']);
  final idCliente = _texto(cliente?['id'] ?? ordem['cliente_id']);

  final ladoPrestador =
      souPrestador ??
      (idUsuario.isNotEmpty &&
          idCliente != idUsuario &&
          idUsuarioPrestador == idUsuario);

  if (ladoPrestador) {
    return ChatContato(
      nome: _texto(cliente?['nome'] ?? cliente?['nome_completo']),
      foto: _foto(cliente),
      clienteId: idCliente,
    );
  }
  return ChatContato(
    nome: _texto(prestador?['nome'] ?? prestador?['nome_completo']),
    foto: _foto(prestador),
    prestadorId: idPrestador,
  );
}

String? _foto(Map<String, dynamic>? pessoa) {
  final foto = _texto(
    pessoa?['foto_perfil'] ?? pessoa?['foto'] ?? pessoa?['avatar'],
  );
  if (foto == null || ehCaminhoDoAparelho(foto)) return null;
  return resolverUrlMidia(foto);
}

Map<String, dynamic>? _mapa(Object? valor) {
  if (valor is Map<String, dynamic>) return valor;
  if (valor is Map) return Map<String, dynamic>.from(valor);
  return null;
}

Map<String, dynamic>? _ordemDaResposta(Object? corpo) {
  final raiz = _mapa(corpo);
  if (raiz == null) return null;
  final dados = _mapa(raiz['data']) ?? raiz;
  return _mapa(dados['ordem_servico']) ?? _mapa(dados['order']) ?? dados;
}

String? _texto(Object? valor) {
  if (valor is Map || valor is List) return null;
  final texto = valor?.toString().trim();
  return texto == null || texto.isEmpty ? null : texto;
}
