import 'package:flutter_test/flutter_test.dart';
import 'package:workin/features/discovery/providers/categorias_catalogo_provider.dart';

void main() {
  test('lê nomes do catálogo sem repetir', () {
    expect(
      nomesDasCategorias({
        'data': {
          'categories': [
            {'id': '1', 'nome': 'Pintura'},
            {'name': 'Mecânico'},
            'Pintura',
            {'nome': '  '},
            3,
          ],
        },
      }),
      ['Pintura', 'Mecânico'],
    );
  });

  test('omite da seleção as categorias já visíveis', () {
    expect(
      categoriasForaDaSelecao(
        const ['Eletricista', 'Pintura', 'Mecânico', 'Limpeza'],
        const ['eletricista', 'Limpeza'],
      ),
      ['Pintura', 'Mecânico'],
    );
  });

  test('compara categorias sem diferenciar acentos', () {
    expect(
      nomesDasCategorias([
        {'nome': 'Informática'},
        {'nome': 'informatica'},
        {'nome': 'Montagem, instalação'},
      ]),
      ['Informática'],
    );
    expect(
      categoriasForaDaSelecao(
        const ['Informática', 'Dedetização', 'Pintura'],
        const ['Informatica', 'DEDETIZACAO'],
      ),
      ['Pintura'],
    );
  });

  test('usa o nome do catálogo ao montar a busca', () {
    expect(
      categoriasCanonicas(
        const ['informatica', 'Informática', 'pintura', 'Sem catálogo'],
        const ['Informática', 'Pintura'],
      ),
      ['Informática', 'Pintura', 'Sem catálogo'],
    );
  });
}
