import 'package:intl/intl.dart';

class AppFormatters {
  static const _rotulosStatus = <String, String>{
    'AGUARDANDO_AGENDAMENTO': 'Aguardando agendamento',
    'AGUARDANDO_PAGAMENTO': 'Aguardando pagamento',
    'PAGAMENTO_CONFIRMADO': 'Pago',
    'AGENDADO': 'Agendado',
    'EM_ANDAMENTO': 'Em andamento',
    'CONCLUIDO': 'Concluído',
    'FINALIZADO': 'Finalizado',
    'CANCELADO': 'Cancelado',
    'EM_DISPUTA': 'Em disputa',
    'ABERTA': 'Aberta',
    'EM_NEGOCIACAO': 'Em negociação',
    'FECHADA': 'Fechada',
    'ENVIADA': 'Enviada',
    'ACEITA': 'Aceita',
    'RECUSADA': 'Recusada',
    'CONTRAPROPOSTA': 'Contraproposta',
    'PENDENTE': 'Pendente',
    'APROVADO': 'Aprovado',
    'RECUSADO': 'Recusado',
    'NAO_ENVIADO': 'Não enviado',
  };

  static const _rotulosUrgencia = <String, String>{
    'BAIXA': 'Baixa',
    'MEDIA': 'Média',
    'ALTA': 'Alta',
  };

  static final _formatoMoeda = NumberFormat.currency(
    locale: 'pt_BR',
    symbol: 'R\$',
  );
  static final _formatoData = DateFormat('dd/MM/yyyy', 'pt_BR');
  static final _formatoDataHora = DateFormat('dd/MM/yyyy HH:mm', 'pt_BR');
  static final _formatoDataHoraCompacta = DateFormat('dd/MM HH:mm', 'pt_BR');
  static final _formatoHora = DateFormat('HH:mm', 'pt_BR');
  static final _formatoMesAno = DateFormat('MMMM yyyy', 'pt_BR');

  static String currency(double valor) => _formatoMoeda.format(valor);
  static String date(DateTime dataHora) => _formatoData.format(dataHora);
  static String dateTime(DateTime dataHora) =>
      _formatoDataHora.format(dataHora.toLocal());
  static String dateTimeCompact(DateTime dataHora) =>
      _formatoDataHoraCompacta.format(dataHora.toLocal());
  static String time(DateTime dataHora) =>
      _formatoHora.format(dataHora.toLocal());
  static String monthYear(DateTime dataHora) => _formatoMesAno.format(dataHora);

  /// A API devolve datas em UTC (`...Z`); enviar no mesmo formato mantém o
  /// horário igual na ida e na volta.
  static String toApiDateTime(DateTime dataHora) =>
      dataHora.toUtc().toIso8601String();

  static String timeAgo(DateTime dataHora) {
    final diferenca = DateTime.now().difference(dataHora);

    if (diferenca.isNegative) return date(dataHora);
    if (diferenca.inMinutes < 1) return 'agora';
    if (diferenca.inHours < 1) return '${diferenca.inMinutes}min atrás';
    if (diferenca.inDays < 1) return '${diferenca.inHours}h atrás';
    if (diferenca.inDays < 7) return '${diferenca.inDays}d atrás';

    return date(dataHora);
  }

  static String relativeLong(DateTime dataHora) {
    final diferenca = DateTime.now().difference(dataHora);

    if (diferenca.isNegative || diferenca.inDays < 1) return 'hoje';
    if (diferenca.inDays == 1) return 'há 1 dia';
    if (diferenca.inDays < 30) return 'há ${diferenca.inDays} dias';

    final meses = diferenca.inDays ~/ 30;
    if (meses < 12) return 'há $meses ${meses == 1 ? 'mês' : 'meses'}';

    final anos = diferenca.inDays ~/ 365;
    return 'há $anos ${anos == 1 ? 'ano' : 'anos'}';
  }

  static String statusLabel(String status) {
    return _rotulosStatus[status] ?? status;
  }

  static String urgencyLabel(String urgency) {
    return _rotulosUrgencia[urgency] ?? urgency;
  }

  static String phoneFormat(String phone) {
    final digitos = phone.replaceAll(RegExp(r'\D'), '');

    if (digitos.length == 11) {
      return '(${digitos.substring(0, 2)}) '
          '${digitos.substring(2, 7)}-${digitos.substring(7)}';
    }
    if (digitos.length == 10) {
      return '(${digitos.substring(0, 2)}) '
          '${digitos.substring(2, 6)}-${digitos.substring(6)}';
    }

    return phone;
  }
}
