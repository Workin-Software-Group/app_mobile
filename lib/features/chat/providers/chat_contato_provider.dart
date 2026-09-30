import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../../core/storage/secure_storage.dart';
import '../../../core/utils/midia_url.dart';

/// Dados do outro participante de uma conversa.
class ChatContato {
  const ChatContato({this.nome, this.foto, this.prestadorId});

  final String? nome;
  final String? foto;
  final String? prestadorId;

  ChatContato completarCom(ChatContato outro) => ChatContato(
    nome: nome ?? outro.nome,
    foto: foto ?? outro.foto,
    prestadorId: prestadorId ?? outro.prestadorId,
  );
}

/// O endpoint de chats nem sempre traz nome, foto e prestador do outro lado.
/// A ordem de serviço vinculada à conversa é a fonte completa desses dados.
final contatoDaOrdemProvider = FutureProvider.family<ChatContato, String>((
  ref,
  ordemServicoId,
) async {
  if (ordemServicoId.isEmpty) return const ChatContato();

  final idUsuario = await SecureStorage.getUserId() ?? '';
  final resposta = await ApiClient.dio.get(
    '/orders/${Uri.encodeComponent(ordemServicoId)}',
  );
  final ordem = _ordemDaResposta(resposta.data);
  if (ordem == null) return const ChatContato();

  final prestador = _mapa(ordem['prestador']);
  final cliente = _mapa(ordem['cliente']);
  final idPrestador = _texto(prestador?['id'] ?? ordem['prestador_id']);
  final souPrestador =
      idPrestador != null && idUsuario.isNotEmpty && idPrestador == idUsuario;
  final outro = souPrestador ? cliente : prestador;

  return ChatContato(
    nome: _texto(outro?['nome'] ?? outro?['nome_completo']),
    foto: resolverUrlMidia(
      _texto(outro?['foto_perfil'] ?? outro?['foto'] ?? outro?['avatar']),
    ),
    prestadorId: souPrestador ? null : idPrestador,
  );
});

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
