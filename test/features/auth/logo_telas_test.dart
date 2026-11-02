import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

String _ler(String p) => File(p).readAsStringSync();

void main() {
  test('splash (fundo escuro) usa o símbolo branco', () {
    expect(
      _ler('lib/features/auth/screens/splash_screen.dart'),
      contains("'assets/images/logo_simbolo_branco.png'"),
    );
  });

  test('login (fundo claro) usa o símbolo preto', () {
    final s = _ler('lib/features/auth/screens/login_screen.dart');
    expect(s, contains("'assets/images/logo_simbolo.png'"));
    expect(s, isNot(contains('logo_simbolo_branco')));
  });

  test('nenhuma referência ao logo antigo em lib/', () {
    final antigos = Directory('lib')
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('.dart'))
        .where((f) {
          final s = f.readAsStringSync();
          return s.contains('workin_logo') || s.contains('Workin_logo22');
        })
        .map((f) => f.path)
        .toList();
    expect(antigos, isEmpty);
  });

  test('arquivos do logo antigo foram removidos', () {
    expect(File('assets/images/workin_logo.png').existsSync(), isFalse);
    expect(File('assets/images/Workin_logo22.png').existsSync(), isFalse);
  });
}
