import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';

/// Lê largura, altura e tipo de cor do cabeçalho IHDR de um PNG.
({int w, int h, int tipo}) _png(String path) {
  final b = File(path).readAsBytesSync();
  final d = ByteData.sublistView(b);
  expect(b.sublist(1, 4), 'PNG'.codeUnits, reason: path);
  return (w: d.getUint32(16), h: d.getUint32(20), tipo: b[25]);
}

void main() {
  test('logo do login e do splash: 512x512 com transparência', () {
    for (final p in [
      'assets/images/logo_simbolo.png',
      'assets/images/logo_simbolo_branco.png',
    ]) {
      final i = _png(p);
      expect((i.w, i.h), (512, 512), reason: p);
      expect(i.tipo, 6, reason: '$p deve ser RGBA'); // 6 = truecolor + alpha
    }
  });

  test('ícone do app: 1024x1024 sem transparência (iOS exige)', () {
    final i = _png('assets/icon/app_icon.png');
    expect((i.w, i.h), (1024, 1024));
    expect(i.tipo, 2); // 2 = truecolor, sem alpha
  });

  test('foreground adaptativo: 1024x1024 com transparência', () {
    final i = _png('assets/icon/app_icon_foreground.png');
    expect((i.w, i.h), (1024, 1024));
    expect(i.tipo, 6);
  });

  testWidgets('foreground: símbolo dentro do círculo seguro de 66dp', (
    tester,
  ) async {
    // Ícone adaptativo: tela de 108dp, área segura = círculo de 66dp de
    // diâmetro (raio 33dp). O flutter_launcher_icons ainda aplica um inset
    // (lido do ic_launcher.xml) em volta do foreground.
    final xml = File(
      'android/app/src/main/res/mipmap-anydpi-v26/ic_launcher.xml',
    ).readAsStringSync();
    final inset =
        int.parse(
          RegExp(r'android:inset="(\d+)%"').firstMatch(xml)!.group(1)!,
        ) /
        100;

    final bytes = File('assets/icon/app_icon_foreground.png').readAsBytesSync();
    final raioMax = await tester.runAsync(() async {
      final codec = await ui.instantiateImageCodec(bytes);
      final img = (await codec.getNextFrame()).image;
      final rgba = (await img.toByteData(format: ui.ImageByteFormat.rawRgba))!;
      final w = img.width, h = img.height;
      var maior = 0.0;
      for (var y = 0; y < h; y++) {
        for (var x = 0; x < w; x++) {
          if (rgba.getUint8((y * w + x) * 4 + 3) > 16) {
            final r = math.sqrt(
              math.pow(x + 0.5 - w / 2, 2) + math.pow(y + 0.5 - h / 2, 2),
            );
            if (r > maior) maior = r;
          }
        }
      }
      return maior / w; // fração do lado do foreground
    });

    final raioDp = raioMax! * (1 - 2 * inset) * 108;
    expect(raioDp, lessThanOrEqualTo(33), reason: 'passa da área segura');
    expect(raioDp, greaterThanOrEqualTo(27), reason: 'símbolo pequeno demais');
  });
}
