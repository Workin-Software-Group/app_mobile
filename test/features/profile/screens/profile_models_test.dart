import 'package:flutter_test/flutter_test.dart';
import 'package:workin/features/profile/screens/addresses_screen.dart';
import 'package:workin/features/profile/screens/security_screen.dart';

void main() {
  test('AddressModel normaliza numeros, booleanos e campos opcionais', () {
    final address = AddressModel.fromJson({
      'id': 10,
      'label': 'Casa',
      'rua': 123,
      'numero': 45,
      'complemento': '  ',
      'bairro': 'Centro',
      'cidade': 'Sao Paulo',
      'estado': 'SP',
      'cep': 12345678,
      'principal': 1,
    });

    expect(address.id, '10');
    expect(address.logradouro, '123');
    expect(address.numero, '45');
    expect(address.complemento, isNull);
    expect(address.cep, '12345678');
    expect(address.isPrincipal, isTrue);
  });

  test('SessionModel normaliza identificador e estado atual', () {
    final session = SessionModel.fromJson({
      'id': 22,
      'device': 'Chrome',
      'location': 'Sao Paulo',
      'time_ago': 'Agora',
      'atual': 'true',
      'device_type': 'desktop',
    });

    expect(session.id, '22');
    expect(session.isCurrent, isTrue);
    expect(session.deviceType, 'desktop');
  });
}
