import 'package:flutter_test/flutter_test.dart';
import 'package:workin/features/requests/utils/agrupar_por_dia.dart';

void main() {
  test('rótulo do dia: abreviação em português e data dd/MM/aaaa', () {
    expect(rotuloDoDia(DateTime(2026, 10, 11)), 'Dom, 11/10/2026');
    expect(rotuloDoDia(DateTime(2026, 10, 12)), 'Seg, 12/10/2026');
    expect(rotuloDoDia(DateTime(2026, 10, 17)), 'Sáb, 17/10/2026');
    expect(rotuloDoDia(DateTime(2026, 1, 5)), 'Seg, 05/01/2026');
  });

  test('agrupa por dia (hora local), do mais novo para o mais antigo', () {
    final itens = [
      ('a', DateTime(2026, 10, 9, 8)),
      ('b', DateTime(2026, 10, 11, 22)),
      ('c', DateTime(2026, 10, 11, 7)),
      ('d', DateTime(2026, 10, 10, 12)),
    ];
    final grupos = agruparPorDia(itens, (i) => i.$2);
    expect(grupos.map((g) => g.rotulo), [
      'Dom, 11/10/2026',
      'Sáb, 10/10/2026',
      'Sex, 09/10/2026',
    ]);
    // Dentro do dia, mais recente primeiro.
    expect(grupos.first.itens.map((i) => i.$1), ['b', 'c']);
  });

  test('itens sem data ficam num grupo "Sem data" no fim', () {
    final itens = [('a', null), ('b', DateTime(2026, 10, 11))];
    final grupos = agruparPorDia(itens, (i) => i.$2);
    expect(grupos.map((g) => g.rotulo), ['Dom, 11/10/2026', 'Sem data']);
    expect(grupos.last.itens.single.$1, 'a');
  });

  test('datas em UTC são agrupadas pelo dia local', () {
    final utc = DateTime.utc(2026, 10, 11, 12);
    final grupos = agruparPorDia([utc], (d) => d);
    expect(grupos.single.rotulo, rotuloDoDia(utc.toLocal()));
  });

  test('lista vazia → nenhum grupo', () {
    expect(agruparPorDia(<DateTime>[], (d) => d), isEmpty);
  });
}
