import 'package:flutter_test/flutter_test.dart';
import 'package:workin/core/utils/texto.dart';

void main() {
  test('semAcento troca acentos de minúsculas e maiúsculas', () {
    expect(semAcento('Belão Ação ÉÍÓÚ ç Ç ü'), 'Belao Acao EIOU c C u');
    expect(semAcento('sem acento 123'), 'sem acento 123');
  });
}
