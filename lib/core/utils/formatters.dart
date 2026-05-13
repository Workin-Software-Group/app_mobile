import 'package:intl/intl.dart';

class AppFormatters {
  static final _currencyFormat = NumberFormat.currency(locale: 'pt_BR', symbol: 'R\$');
  static final _dateFormat = DateFormat('dd/MM/yyyy', 'pt_BR');
  static final _dateTimeFormat = DateFormat('dd/MM/yyyy HH:mm', 'pt_BR');
  static final _timeFormat = DateFormat('HH:mm', 'pt_BR');
  static final _monthYearFormat = DateFormat('MMMM yyyy', 'pt_BR');

  static String currency(double value) => _currencyFormat.format(value);
  static String date(DateTime dt) => _dateFormat.format(dt);
  static String dateTime(DateTime dt) => _dateTimeFormat.format(dt);
  static String time(DateTime dt) => _timeFormat.format(dt);
  static String monthYear(DateTime dt) => _monthYearFormat.format(dt);

  static String timeAgo(DateTime dt) {
    final now = DateTime.now();
    final diff = now.difference(dt);
    if (diff.inMinutes < 1) return 'agora';
    if (diff.inMinutes < 60) return '${diff.inMinutes}min atrás';
    if (diff.inHours < 24) return '${diff.inHours}h atrás';
    if (diff.inDays < 7) return '${diff.inDays}d atrás';
    return date(dt);
  }

  static String statusLabel(String status) {
    const map = {
      'AGUARDANDO_PAGAMENTO': 'Aguardando pagamento',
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
    return map[status] ?? status;
  }

  static String urgencyLabel(String urgency) {
    const map = {
      'BAIXA': 'Baixa',
      'MEDIA': 'Média',
      'ALTA': 'Alta',
    };
    return map[urgency] ?? urgency;
  }

  static String phoneFormat(String phone) {
    final digits = phone.replaceAll(RegExp(r'\D'), '');
    if (digits.length == 11) {
      return '(${digits.substring(0, 2)}) ${digits.substring(2, 7)}-${digits.substring(7)}';
    }
    if (digits.length == 10) {
      return '(${digits.substring(0, 2)}) ${digits.substring(2, 6)}-${digits.substring(6)}';
    }
    return phone;
  }
}
