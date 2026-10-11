import 'dart:io';
import 'dart:typed_data';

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

  test('foreground: tamanho visível entre 55% e 66% (área segura)', () {
    final r = Process.runSync('python', [
      '-I',
      '-c',
      "from PIL import Image;"
          "b=Image.open('assets/icon/app_icon_foreground.png').getchannel('A').getbbox();"
          "print(max(b[2]-b[0], b[3]-b[1]))",
    ]);
    expect(r.exitCode, 0, reason: '${r.stderr}');
    final lado = int.parse((r.stdout as String).trim());
    // O flutter_launcher_icons aplica inset de 16% (ic_launcher.xml), então o
    // tamanho visível é lado * 0.68. Deve caber na área segura (66%) sem
    // ficar pequeno demais (>= 55%).
    final efetivo = lado * 0.68;
    expect(efetivo, lessThanOrEqualTo(1024 * 0.66));
    expect(efetivo, greaterThanOrEqualTo(1024 * 0.55));
  });
}
