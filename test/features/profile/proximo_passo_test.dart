import 'package:flutter_test/flutter_test.dart';
import 'package:workin/core/widgets/workin_icon.dart';
import 'package:workin/features/auth/models/user_model.dart';
import 'package:workin/features/profile/utils/proximo_passo.dart';

UserModel _user({
  String? telefone = '11999999999',
  String? foto = 'https://x/foto.jpg',
  bool verificado = false,
  String tipo = 'CLIENTE',
}) => UserModel(
  id: '1',
  nome: 'Ana',
  email: 'ana@x.com',
  telefone: telefone,
  fotoPerfil: foto,
  isVerificado: verificado,
  tipoUsuario: tipo,
);

void main() {
  test('cliente completo → sem próximo passo', () {
    expect(
      proximoPassoDoPerfil(_user(), isProvider: false, addressesCount: 1),
      isNull,
    );
  });

  test('sem telefone e sem foto → dados pessoais primeiro', () {
    final p = proximoPassoDoPerfil(
      _user(telefone: null, foto: null),
      isProvider: false,
      addressesCount: 0,
    )!;
    expect(p.percentual, 40);
    expect(p.texto, 'Adicione seu telefone e foto');
    expect(p.rota, '/profile/edit');
    expect(p.icone, WorkinIcons.usuario);
  });

  test('só sem foto → texto específico', () {
    final p = proximoPassoDoPerfil(
      _user(foto: ''),
      isProvider: false,
      addressesCount: 1,
    )!;
    expect(p.percentual, 80);
    expect(p.texto, 'Adicione sua foto');
  });

  test('só sem telefone → texto específico', () {
    final p = proximoPassoDoPerfil(
      _user(telefone: ' '),
      isProvider: false,
      addressesCount: 1,
    )!;
    expect(p.texto, 'Adicione seu telefone');
  });

  test('cliente sem endereço → cadastrar endereço', () {
    final p = proximoPassoDoPerfil(
      _user(),
      isProvider: false,
      addressesCount: 0,
    )!;
    expect(p.percentual, 80);
    expect(p.texto, 'Cadastre um endereço');
    expect(p.rota, '/profile/addresses');
    expect(p.icone, WorkinIcons.localizacao);
  });

  test('cliente com endereços carregando ou com erro (null) → sem card', () {
    // Evita mostrar "Cadastre um endereço" para quem já tem, enquanto carrega.
    expect(proximoPassoDoPerfil(_user(), isProvider: false), isNull);
    expect(
      proximoPassoDoPerfil(_user(telefone: null), isProvider: false),
      isNull,
    );
  });

  test('prestador não verificado → verificar identidade', () {
    final p = proximoPassoDoPerfil(_user(tipo: 'PRESTADOR'), isProvider: true)!;
    expect(p.percentual, 80);
    expect(p.texto, 'Verifique sua identidade');
    expect(p.rota, '/onboarding/kyc');
    expect(p.icone, WorkinIcons.documentoVerificado);
  });

  test('prestador verificado e completo → sem próximo passo', () {
    expect(
      proximoPassoDoPerfil(
        _user(tipo: 'PRESTADOR', verificado: true),
        isProvider: true,
      ),
      isNull,
    );
  });
}
