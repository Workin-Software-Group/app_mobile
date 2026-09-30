import 'package:flutter_test/flutter_test.dart';
import 'package:workin/core/network/api_client.dart';
import 'package:workin/core/utils/midia_url.dart';

void main() {
  test('extrai URL absoluta e relativa do item de portfolio', () {
    expect(
      urlMidiaPortfolio({'url': 'https://cdn.example.com/foto.jpg'}),
      'https://cdn.example.com/foto.jpg',
    );
    expect(
      urlMidiaPortfolio({
        'arquivo': {'url': '/uploads/foto.jpg'},
      }),
      startsWith('http'),
    );
    expect(urlMidiaPortfolio({'imagem': '   '}), isNull);
  });

  test('resolve caminho relativo contra o host da API', () {
    final base = Uri.parse(ApiClient.baseUrl);
    final resolvida = resolverUrlMidia('/uploads/foto.jpg');
    expect(
      resolvida,
      '${base.scheme}://${base.host}${base.hasPort ? ':${base.port}' : ''}/uploads/foto.jpg',
    );
  });
}
