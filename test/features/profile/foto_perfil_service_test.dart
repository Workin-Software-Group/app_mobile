import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:workin/core/network/api_client.dart';
import 'package:workin/features/profile/services/foto_perfil_service.dart';

void main() {
  test('foto de perfil vai para o endpoint do usuário', () async {
    ApiClient.reset();
    addTearDown(ApiClient.reset);

    String? caminho;
    ApiClient.dio.interceptors
      ..clear()
      ..add(
        InterceptorsWrapper(
          onRequest: (options, handler) {
            caminho = options.path;
            handler.resolve(
              Response(
                requestOptions: options,
                statusCode: 200,
                data: {
                  'data': {'url': 'https://cdn.example/foto.jpg'},
                },
              ),
            );
          },
        ),
      );

    final url = await enviarFotoPerfil(
      Uint8List.fromList(const [1, 2, 3]),
      'foto.jpg',
    );

    expect(caminho, '/users/me/foto');
    expect(url, 'https://cdn.example/foto.jpg');
  });

  test('usa o upload antigo quando a API não tem a rota nova', () async {
    ApiClient.reset();
    addTearDown(ApiClient.reset);

    final caminhos = <String>[];
    ApiClient.dio.interceptors
      ..clear()
      ..add(
        InterceptorsWrapper(
          onRequest: (options, handler) {
            caminhos.add(options.path);
            if (options.path == '/users/me/foto') {
              handler.reject(
                DioException(
                  requestOptions: options,
                  response: Response(requestOptions: options, statusCode: 404),
                  type: DioExceptionType.badResponse,
                ),
              );
              return;
            }
            handler.resolve(
              Response(
                requestOptions: options,
                statusCode: 200,
                data: {
                  'data': {'url': 'https://cdn.example/antiga.jpg'},
                },
              ),
            );
          },
        ),
      );

    final url = await enviarFotoPerfil(
      Uint8List.fromList(const [1, 2, 3]),
      'foto.jpg',
    );

    expect(caminhos, ['/users/me/foto', '/upload']);
    expect(url, 'https://cdn.example/antiga.jpg');
  });
}
