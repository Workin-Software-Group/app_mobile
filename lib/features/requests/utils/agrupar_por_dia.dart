/// Agrupa itens por dia (hora local) para listas no estilo "Dom, 12/10/2026".

const _diasDaSemana = ['Seg', 'Ter', 'Qua', 'Qui', 'Sex', 'Sáb', 'Dom'];

String _doisDigitos(int n) => n.toString().padLeft(2, '0');

/// Ex.: `Dom, 11/10/2026`.
String rotuloDoDia(DateTime data) =>
    '${_diasDaSemana[data.weekday - 1]}, '
    '${_doisDigitos(data.day)}/${_doisDigitos(data.month)}/${data.year}';

class GrupoDoDia<T> {
  const GrupoDoDia(this.rotulo, this.itens);

  final String rotulo;
  final List<T> itens;
}

/// Grupos do dia mais novo para o mais antigo; dentro do dia, mais recente
/// primeiro. Itens sem data vão para um grupo "Sem data" no fim.
List<GrupoDoDia<T>> agruparPorDia<T>(
  List<T> itens,
  DateTime? Function(T item) dataDe,
) {
  final comData = <(DateTime, T)>[];
  final semData = <T>[];
  for (final item in itens) {
    final data = dataDe(item);
    if (data == null) {
      semData.add(item);
    } else {
      comData.add((data.toLocal(), item));
    }
  }
  comData.sort((a, b) => b.$1.compareTo(a.$1));

  final grupos = <GrupoDoDia<T>>[];
  DateTime? diaAtual;
  for (final (data, item) in comData) {
    final dia = DateTime(data.year, data.month, data.day);
    if (dia != diaAtual) {
      diaAtual = dia;
      grupos.add(GrupoDoDia(rotuloDoDia(dia), <T>[]));
    }
    grupos.last.itens.add(item);
  }
  if (semData.isNotEmpty) grupos.add(GrupoDoDia('Sem data', semData));
  return grupos;
}
