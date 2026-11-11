import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';

import '../../../core/network/api_client.dart';
import '../../auth/models/user_model.dart';

/// Envia a foto ao servidor e devolve a URL a gravar em `foto_perfil`.
Future<String> enviarFotoPerfil(Uint8List bytes, String nomeArquivo) async {
  FormData arquivo() => FormData.fromMap({
    'file': MultipartFile.fromBytes(bytes, filename: nomeArquivo),
  });

  Response<dynamic> resposta;
  try {
    resposta = await ApiClient.dio.post('/users/me/foto', data: arquivo());
  } on DioException catch (e) {
    // API ainda sem a rota nova: o upload antigo só aceita prestador.
    if (e.response?.statusCode != 404) rethrow;
    resposta = await ApiClient.dio.post('/upload', data: arquivo());
  }
  final corpo = resposta.data;
  final dados = corpo is Map ? corpo['data'] ?? corpo : null;
  final url = dados is Map ? dados['url']?.toString() : null;
  if (url == null || url.isEmpty) {
    throw const FormatException('Upload sem URL.');
  }
  return url;
}

/// Versões antigas gravavam em `foto_perfil` o caminho da foto no aparelho,
/// que ninguém mais consegue abrir. Se o arquivo ainda existe aqui, ele é
/// enviado ao servidor e o perfil passa a apontar para a URL pública.
Future<UserModel?> migrarFotoPerfilLocal(UserModel usuario) async {
  final foto = usuario.fotoPerfil?.trim();
  if (foto == null || !ehCaminhoDoAparelho(foto)) return null;

  final arquivo = File(foto);
  if (!await arquivo.exists()) return null;

  final url = await enviarFotoPerfil(
    await arquivo.readAsBytes(),
    arquivo.uri.pathSegments.last,
  );
  final resposta = await ApiClient.dio.put(
    '/users/me',
    data: {'foto_perfil': url},
  );
  final corpo = resposta.data;
  final dados = corpo is Map ? corpo['data'] ?? corpo : null;
  if (dados is! Map) return null;
  return UserModel.fromJson(Map<String, dynamic>.from(dados));
}

bool ehCaminhoDoAparelho(String foto) {
  if (foto.isEmpty) return false;
  final uri = Uri.tryParse(foto);
  if (uri != null && (uri.scheme == 'http' || uri.scheme == 'https')) {
    return false;
  }
  final caminho = foto.startsWith('/') ? foto : '/$foto';
  return !caminho.startsWith('/uploads/');
}
