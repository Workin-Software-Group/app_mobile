import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:workin/core/network/api_client.dart';
import 'package:workin/core/widgets/app_avatar.dart';

void main() {
  testWidgets('foto enviada ao servidor carrega pela URL da API', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: AppAvatar(name: 'Carla', imageUrl: '/uploads/u1/foto.jpg'),
      ),
    );

    final imagem = tester.widget<CachedNetworkImage>(
      find.byType(CachedNetworkImage),
    );
    final base = Uri.parse(ApiClient.baseUrl);
    expect(imagem.imageUrl, startsWith('${base.scheme}://${base.host}'));
    expect(imagem.imageUrl, endsWith('/uploads/u1/foto.jpg'));
  });
}
