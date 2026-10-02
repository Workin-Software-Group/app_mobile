import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:workin/core/utils/formatters.dart';

void main() {
  setUpAll(() => initializeDateFormatting('pt_BR'));

  group('AppFormatters', () {
    test('formata datas e horários no padrão brasileiro', () {
      final dataHora = DateTime(2026, 7, 28, 14, 5);

      expect(AppFormatters.date(dataHora), '28/07/2026');
      expect(AppFormatters.dateTime(dataHora), '28/07/2026 14:05');
      expect(AppFormatters.dateTimeCompact(dataHora), '28/07 14:05');
      expect(AppFormatters.time(dataHora), '14:05');
      expect(AppFormatters.monthYear(dataHora), 'julho 2026');
    });

    test('mantém códigos desconhecidos ao traduzir rótulos', () {
      expect(AppFormatters.statusLabel('EM_ANDAMENTO'), 'Em andamento');
      expect(AppFormatters.statusLabel('DESCONHECIDO'), 'DESCONHECIDO');
      expect(AppFormatters.urgencyLabel('MEDIA'), 'Média');
      expect(AppFormatters.urgencyLabel('DESCONHECIDA'), 'DESCONHECIDA');
    });

    test(
      'formata telefones fixos e celulares sem alterar entradas inválidas',
      () {
        expect(AppFormatters.phoneFormat('11987654321'), '(11) 98765-4321');
        expect(AppFormatters.phoneFormat('1134567890'), '(11) 3456-7890');
        expect(AppFormatters.phoneFormat('123'), '123');
      },
    );

    test('envia data da agenda em UTC e volta ao mesmo horário local', () {
      final local = DateTime(2026, 9, 30, 9, 0);
      final enviado = AppFormatters.toApiDateTime(local);

      expect(enviado, local.toUtc().toIso8601String());
      expect(enviado.endsWith('Z'), isTrue);

      final recebido = DateTime.parse(enviado).toLocal();
      expect(recebido, local);
      expect(AppFormatters.time(recebido), '09:00');
    });

    test('não descreve datas futuras como ocorridas agora', () {
      final dataFutura = DateTime.now().add(const Duration(days: 2));

      expect(AppFormatters.timeAgo(dataFutura), AppFormatters.date(dataFutura));
    });
  });
}
