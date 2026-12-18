import '../../schedule/models/schedule_event.dart';

const kLembreteAgendaDesligado = -1;

const opcoesAntecedenciaAgenda = <int>[-1, 0, 15, 30, 60, 120, 1440];

class NotificacaoPrefs {
  final bool habilitadas;

  const NotificacaoPrefs({this.habilitadas = true});

  NotificacaoPrefs copyWith({bool? habilitadas}) =>
      NotificacaoPrefs(habilitadas: habilitadas ?? this.habilitadas);
}

String rotuloAntecedenciaAgenda(int minutos) => switch (minutos) {
  kLembreteAgendaDesligado => 'Desligado',
  0 => 'No horário do compromisso',
  15 => '15 minutos antes',
  30 => '30 minutos antes',
  60 => '1 hora antes',
  120 => '2 horas antes',
  1440 => '1 dia antes',
  _ => '$minutos minutos antes',
};

String textoQuandoLembrete(int minutos) => switch (minutos) {
  0 => 'começando agora',
  15 => 'em 15 minutos',
  30 => 'em 30 minutos',
  60 => 'em 1 hora',
  120 => 'em 2 horas',
  1440 => 'em 1 dia',
  _ => 'em breve',
};

class LembreteAgenda {
  final int id;
  final String titulo;
  final String corpo;
  final DateTime quando;
  final String payload;

  const LembreteAgenda({
    required this.id,
    required this.titulo,
    required this.corpo,
    required this.quando,
    required this.payload,
  });
}

List<LembreteAgenda> montarLembretesAgenda({
  required Iterable<ScheduleEvent> eventos,
  required Map<String, int> minutosPorEvento,
  required DateTime agora,
  required bool isProvider,
  int limite = 30,
}) {
  final saida = <LembreteAgenda>[];
  for (final evento in eventos) {
    if (evento.isBlock) continue;
    final minutosAntes = minutosPorEvento[evento.id];
    if (minutosAntes == null || minutosAntes < 0) continue;
    final quando = evento.inicio.subtract(Duration(minutes: minutosAntes));
    if (!quando.isAfter(agora)) continue;
    saida.add(
      LembreteAgenda(
        id: evento.id.hashCode & 0x7fffffff,
        titulo: 'Lembrete da agenda',
        corpo: corpoLembreteAgenda(evento, minutosAntes),
        quando: quando,
        payload: isProvider ? 'provider' : 'client',
      ),
    );
  }
  saida.sort((a, b) => a.quando.compareTo(b.quando));
  if (saida.length <= limite) return saida;
  return saida.sublist(0, limite);
}

String corpoLembreteAgenda(ScheduleEvent evento, int minutosAntes) {
  final quando = textoQuandoLembrete(minutosAntes);
  final titulo = evento.titulo;
  if (evento.isPersonal) return 'Compromisso $quando: $titulo';
  if (evento.isRequest) return 'Solicitação $quando: $titulo';
  final cliente = evento.clienteNome;
  if (cliente != null && cliente.isNotEmpty) {
    return 'Serviço $quando: $titulo · $cliente';
  }
  return 'Serviço $quando: $titulo';
}
