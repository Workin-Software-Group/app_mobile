import '../models/wallet_model.dart';

enum PeriodoGanhos { dia, mes, ano }

class BarraGanho {
  final String rotulo;
  final double valor;

  /// Texto completo do intervalo, usado na dica ao tocar na barra.
  final String descricao;

  const BarraGanho({
    required this.rotulo,
    required this.valor,
    required this.descricao,
  });
}

class ResumoGanhos {
  final double total;
  final List<BarraGanho> barras;
  final String rotuloPeriodo;
  final double? variacaoPercentual;
  final String? rotuloVariacao;

  const ResumoGanhos({
    required this.total,
    required this.barras,
    required this.rotuloPeriodo,
    this.variacaoPercentual,
    this.rotuloVariacao,
  });
}

ResumoGanhos calcularResumoGanhos(
  List<TransactionModel> movimentos,
  PeriodoGanhos periodo, [
  DateTime? referencia,
  int quantidadeDias = 7,
]) {
  final agora = (referencia ?? DateTime.now()).toLocal();
  final ganhos = movimentos.where((m) => m.contaComoGanho).toList();
  final dias = quantidadeDias.clamp(3, 31);

  return switch (periodo) {
    PeriodoGanhos.dia => _resumoUltimosDias(ganhos, agora, dias),
    PeriodoGanhos.mes => _resumoMes(ganhos, agora),
    PeriodoGanhos.ano => _resumoAno(ganhos, agora),
  };
}

ResumoGanhos _resumoUltimosDias(
  List<TransactionModel> ganhos,
  DateTime agora,
  int dias,
) {
  final inicioJanela =
      DateTime(agora.year, agora.month, agora.day).subtract(Duration(days: dias - 1));

  final inicioAnterior = inicioJanela.subtract(Duration(days: dias));
  final fimAnterior = inicioJanela.subtract(const Duration(seconds: 1));

  final barras = <BarraGanho>[];
  var total = 0.0;

  for (var i = 0; i < dias; i++) {
    final dia = inicioJanela.add(Duration(days: i));
    final proximo = dia.add(const Duration(days: 1));
    final valor = _somaNoIntervalo(ganhos, dia, proximo);
    total += valor;
    barras.add(
      BarraGanho(
        rotulo: _rotuloDia(dia, agora),
        valor: valor,
        descricao: _dataCompleta(dia, agora),
      ),
    );
  }

  final totalAnterior =
      _somaNoIntervalo(ganhos, inicioAnterior, fimAnterior);

  return ResumoGanhos(
    total: total,
    barras: barras,
    rotuloPeriodo: 'ÚLTIMOS $dias DIAS',
    variacaoPercentual: _variacao(total, totalAnterior),
    rotuloVariacao: 'vs $dias dias anteriores',
  );
}

ResumoGanhos _resumoMes(List<TransactionModel> ganhos, DateTime agora) {
  final inicio = DateTime(agora.year, agora.month);
  final fim = DateTime(agora.year, agora.month + 1);
  final inicioAnterior = DateTime(agora.year, agora.month - 1);
  final fimAnterior = inicio;

  final total = _somaNoIntervalo(ganhos, inicio, fim);
  final totalAnterior = _somaNoIntervalo(ganhos, inicioAnterior, fimAnterior);

  final diasNoMes = DateTime(agora.year, agora.month + 1, 0).day;
  final barras = <BarraGanho>[];
  const faixas = 7;
  final diasPorFaixa = (diasNoMes / faixas).ceil();

  for (var faixa = 0; faixa < faixas; faixa++) {
    final diaInicio = faixa * diasPorFaixa + 1;
    if (diaInicio > diasNoMes) break;
    final diaFim = (diaInicio + diasPorFaixa - 1).clamp(1, diasNoMes);
    final intervaloInicio = DateTime(agora.year, agora.month, diaInicio);
    final intervaloFim =
        DateTime(agora.year, agora.month, diaFim).add(const Duration(days: 1));
    barras.add(
      BarraGanho(
        rotulo: '$diaInicio',
        valor: _somaNoIntervalo(ganhos, intervaloInicio, intervaloFim),
        descricao: diaInicio == diaFim
            ? 'Dia $diaInicio'
            : 'Dias $diaInicio a $diaFim',
      ),
    );
  }

  final mesAnterior = DateTime(agora.year, agora.month - 1);
  return ResumoGanhos(
    total: total,
    barras: barras,
    rotuloPeriodo:
        '${_mesMaiusculo(agora)} · ${agora.year}',
    variacaoPercentual: _variacao(total, totalAnterior),
    rotuloVariacao: 'vs ${_mesMaiusculo(mesAnterior).toLowerCase()}',
  );
}

ResumoGanhos _resumoAno(List<TransactionModel> ganhos, DateTime agora) {
  final inicio = DateTime(agora.year);
  final fim = DateTime(agora.year + 1);
  final inicioAnterior = DateTime(agora.year - 1);
  final fimAnterior = inicio;

  final total = _somaNoIntervalo(ganhos, inicio, fim);
  final totalAnterior = _somaNoIntervalo(ganhos, inicioAnterior, fimAnterior);

  final barras = <BarraGanho>[];
  for (var mes = 1; mes <= 12; mes++) {
    final inicioMes = DateTime(agora.year, mes);
    final fimMes = DateTime(agora.year, mes + 1);
    barras.add(
      BarraGanho(
        rotulo: _abrevMes(mes),
        valor: _somaNoIntervalo(ganhos, inicioMes, fimMes),
        descricao:
            '${_mesMaiusculo(inicioMes).toLowerCase()} de ${agora.year}',
      ),
    );
  }

  return ResumoGanhos(
    total: total,
    barras: barras,
    rotuloPeriodo: '${agora.year}',
    variacaoPercentual: _variacao(total, totalAnterior),
    rotuloVariacao: 'vs ${agora.year - 1}',
  );
}

double _somaNoIntervalo(
  List<TransactionModel> ganhos,
  DateTime inicio,
  DateTime fimExclusive,
) {
  var soma = 0.0;
  for (final mov in ganhos) {
    final quando = mov.criadoEm?.toLocal();
    if (quando == null) continue;
    if (!quando.isBefore(inicio) && quando.isBefore(fimExclusive)) {
      soma += mov.valorGanho;
    }
  }
  return soma;
}

double? _variacao(double atual, double anterior) {
  if (anterior == 0) return atual > 0 ? 100 : null;
  return ((atual - anterior) / anterior) * 100;
}

String _dataCompleta(DateTime data, DateTime hoje) {
  final dia = data.day.toString().padLeft(2, '0');
  final mes = data.month.toString().padLeft(2, '0');
  final mesmoDia = data.year == hoje.year &&
      data.month == hoje.month &&
      data.day == hoje.day;
  return mesmoDia ? 'Hoje, $dia/$mes' : '$dia/$mes';
}

String _rotuloDia(DateTime data, DateTime hoje) {
  final mesmoDia = data.year == hoje.year &&
      data.month == hoje.month &&
      data.day == hoje.day;
  if (mesmoDia) return 'Hoje';
  if (data.month == hoje.month) return data.day.toString();
  return '${data.day}/${data.month}';
}

String _mesMaiusculo(DateTime data) {
  const meses = [
    'JANEIRO',
    'FEVEREIRO',
    'MARÇO',
    'ABRIL',
    'MAIO',
    'JUNHO',
    'JULHO',
    'AGOSTO',
    'SETEMBRO',
    'OUTUBRO',
    'NOVEMBRO',
    'DEZEMBRO',
  ];
  return meses[data.month - 1];
}

String _abrevMes(int mes) {
  const nomes = [
    'Jan',
    'Fev',
    'Mar',
    'Abr',
    'Mai',
    'Jun',
    'Jul',
    'Ago',
    'Set',
    'Out',
    'Nov',
    'Dez',
  ];
  return nomes[mes - 1];
}