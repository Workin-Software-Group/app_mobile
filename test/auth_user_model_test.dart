import 'package:flutter_test/flutter_test.dart';
import 'package:workin/features/auth/models/user_model.dart';

void main() {
  group('UserModel', () {
    test('interpreta dados válidos e ignora datas com tipo inesperado', () {
      final usuario = UserModel.fromJson({
        'id': 42,
        'nome': 'Ana Silva',
        'email': 'ana@example.com',
        'tipo_usuario': 'AMBOS',
        'is_verificado': true,
        'ultimo_login': '2026-07-28T10:30:00Z',
        'criado_em': 123,
      });

      expect(usuario.id, '42');
      expect(usuario.isAmbos, isTrue);
      expect(usuario.isVerificado, isTrue);
      expect(usuario.ultimoLogin, DateTime.utc(2026, 7, 28, 10, 30));
      expect(usuario.criadoEm, isNull);
    });

    test('gera iniciais sem falhar com espaços ou nome vazio', () {
      expect(_usuarioComNome('  Maria   Souza  ').initials, 'MS');
      expect(_usuarioComNome('João').initials, 'JO');
      expect(_usuarioComNome('   ').initials, isEmpty);
    });
  });
}

UserModel _usuarioComNome(String nome) {
  return UserModel(
    id: '1',
    nome: nome,
    email: 'usuario@example.com',
    tipoUsuario: 'CLIENTE',
  );
}
