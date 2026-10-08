import 'package:flutter_test/flutter_test.dart';
import 'package:workin/features/chat/providers/chat_contato_provider.dart';

const _ordem = {
  'cliente_id': 'usuario-cliente',
  'prestador_id': 'cadastro-prestador',
  'cliente': {'id': 'usuario-cliente', 'nome': 'Carla Cliente'},
  'prestador': {
    'id': 'cadastro-prestador',
    'usuario_id': 'usuario-prestador',
    'nome': 'Paulo Prestador',
  },
};

void main() {
  test('prestador logado vê o contratante', () {
    final contato = contatoDaOrdem(_ordem, 'usuario-prestador');

    expect(contato.nome, 'Carla Cliente');
    expect(contato.clienteId, 'usuario-cliente');
    expect(contato.prestadorId, isNull);
    expect(contato.ehContratante, isTrue);
  });

  test('área do prestador mostra o contratante, mesmo na mesma conta', () {
    final contato = contatoDaOrdem(
      _ordem,
      'usuario-cliente',
      souPrestador: true,
    );

    expect(contato.nome, 'Carla Cliente');
    expect(contato.ehContratante, isTrue);
  });

  test('área do contratante mostra o prestador, mesmo na mesma conta', () {
    final contato = contatoDaOrdem(
      _ordem,
      'usuario-prestador',
      souPrestador: false,
    );

    expect(contato.nome, 'Paulo Prestador');
    expect(contato.prestadorId, 'cadastro-prestador');
  });

  test('foto salva como caminho do celular não vira URL quebrada', () {
    final contato = contatoDaOrdem(
      {
        ..._ordem,
        'cliente': {
          'id': 'usuario-cliente',
          'nome': 'Carla Cliente',
          'foto_perfil': '/data/user/0/app/files/profile_1.jpg',
        },
      },
      'usuario-prestador',
      souPrestador: true,
    );

    expect(contato.foto, isNull);
  });

  test('foto enviada ao servidor vira URL da API', () {
    final contato = contatoDaOrdem(
      {
        ..._ordem,
        'cliente': {
          'id': 'usuario-cliente',
          'nome': 'Carla Cliente',
          'foto_perfil': '/uploads/usuario-cliente/foto.jpg',
        },
      },
      'usuario-prestador',
      souPrestador: true,
    );

    expect(contato.foto, endsWith('/uploads/usuario-cliente/foto.jpg'));
    expect(contato.foto, startsWith('http'));
  });

  test('cliente logado vê o prestador', () {
    final contato = contatoDaOrdem(_ordem, 'usuario-cliente');

    expect(contato.nome, 'Paulo Prestador');
    expect(contato.prestadorId, 'cadastro-prestador');
    expect(contato.ehContratante, isFalse);
  });
}
