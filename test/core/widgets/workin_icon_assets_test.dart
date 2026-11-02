import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  List<File> svgs(String pasta) => Directory(
    'assets/icons/$pasta',
  ).listSync().whereType<File>().where((f) => f.path.endsWith('.svg')).toList();

  test('existem 64 ilustrados e 32 de linha', () {
    expect(svgs('ilustrados'), hasLength(64));
    expect(svgs('linha'), hasLength(32));
  });

  test('ilustrados têm traço 3 e não têm a mancha (app só usa traço)', () {
    for (final f in svgs('ilustrados')) {
      final s = f.readAsStringSync();
      expect(s, contains('viewBox="0 0 48 48"'), reason: f.path);
      expect(s, contains('stroke="currentColor"'), reason: f.path);
      expect(s, contains('stroke-width="3"'), reason: f.path);
      expect(s, isNot(contains('#D98CF0')), reason: f.path);
      // recorte usa #FFFFFE (trocável por WorkinIcon.maskColor), nunca branco puro
      expect(s, isNot(contains('#FFFFFF')), reason: f.path);
    }
  });

  test('linha tem traço 3.5 e não tem mancha nem máscara', () {
    for (final f in svgs('linha')) {
      final s = f.readAsStringSync();
      expect(s, contains('stroke-width="3.5"'), reason: f.path);
      expect(s, isNot(contains('#D98CF0')), reason: f.path);
      expect(s, isNot(contains('#FFFFFE')), reason: f.path);
    }
  });

  test('negrito: os 5 ícones da barra com traço 4', () {
    final nomes = svgs('negrito').map((f) => f.uri.pathSegments.last).toSet();
    expect(nomes, {
      'casa.svg',
      'prancheta.svg',
      'recibo.svg',
      'chat.svg',
      'usuario.svg',
    });
    for (final f in svgs('negrito')) {
      final s = f.readAsStringSync();
      expect(s, contains('stroke-width="4"'), reason: f.path);
      expect(s, isNot(contains('#D98CF0')), reason: f.path);
    }
  });
}
