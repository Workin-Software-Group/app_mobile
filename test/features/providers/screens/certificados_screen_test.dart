import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:workin/core/network/api_client.dart';
import 'package:workin/features/auth/models/user_model.dart';
import 'package:workin/features/auth/providers/auth_provider.dart';
import 'package:workin/features/providers/providers/provider_profile_provider.dart';
import 'package:workin/features/providers/screens/certificados_screen.dart';

const _usuario = UserModel(
  id: 'prestador-a',
  nome: 'Ana',
  email: 'ana@example.com',
  tipoUsuario: 'PRESTADOR',
);

const _perfil = {
  'minhas_categorias': [
    {'id': 'categoria', 'nome': 'Eletricista'},
  ],
};

const _aprovado = {'categoria_id': 'categoria', 'status': 'APROVADO'};
const _recusado = {
  'categoria_id': 'categoria',
  'status': 'RECUSADO',
  'motivo_recusa': 'O documento está ilegível.',
};

void _simularApi(InterceptorSendCallback interceptar) {
  ApiClient.reset();
  final interceptors = ApiClient.dio.interceptors;
  interceptors.clear();
  interceptors.add(InterceptorsWrapper(onRequest: interceptar));
  addTearDown(ApiClient.reset);
}

void _responder(
  RequestOptions options,
  RequestInterceptorHandler handler,
  Object dados,
) => handler.resolve(Response(requestOptions: options, data: {'data': dados}));

void main() {
  test('certificados e perfil acompanham a troca de conta', () async {
    final sessao = StateProvider<UserModel?>((_) => _usuario);
    final container = ProviderContainer(
      overrides: [currentUserProvider.overrideWith((ref) => ref.watch(sessao))],
    );
    addTearDown(container.dispose);
    var consultas = 0;
    _simularApi((options, handler) {
      consultas++;
      final id = container.read(currentUserProvider)!.id;
      _responder(
        options,
        handler,
        options.path == '/providers/me'
            ? {'id': id}
            : [
                {'id': id},
              ],
      );
    });

    final listaA = professionalCertificatesProvider(_usuario.id);
    final assinatura = container.listen(listaA, (_, _) {});
    addTearDown(assinatura.close);
    expect(await container.read(listaA.future), [
      {'id': 'prestador-a'},
    ]);
    expect(await container.read(providerProfileProvider.future), {
      'id': 'prestador-a',
    });

    container.read(sessao.notifier).state = null;
    expect(await container.read(listaA.future), isEmpty);
    expect(await container.read(providerProfileProvider.future), isEmpty);
    expect(consultas, 2);

    container.read(sessao.notifier).state = const UserModel(
      id: 'prestador-b',
      nome: 'Bruno',
      email: 'bruno@example.com',
      tipoUsuario: 'PRESTADOR',
    );
    final listaB = professionalCertificatesProvider('prestador-b');
    expect(container.read(listaB).hasValue, isFalse);
    expect(await container.read(listaA.future), isEmpty);
    expect(await container.read(listaB.future), [
      {'id': 'prestador-b'},
    ]);
    expect(await container.read(providerProfileProvider.future), {
      'id': 'prestador-b',
    });
    expect(consultas, 4);
  });

  testWidgets('exibe a recusa do reenvio e informa que o selo segue visível', (
    tester,
  ) async {
    _simularApi((options, handler) {
      _responder(options, handler, [_recusado, _aprovado]);
    });

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          currentUserProvider.overrideWith((_) => _usuario),
          providerProfileProvider.overrideWith((_) async => _perfil),
        ],
        child: const MaterialApp(home: CertificadosScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Recusado'), findsOneWidget);
    expect(find.text('O documento está ilegível.'), findsOneWidget);
    expect(
      find.text('O selo do certificado anterior continua visível.'),
      findsOneWidget,
    );
    expect(
      tester
          .widget<TextButton>(find.widgetWithText(TextButton, 'Reenviar'))
          .onPressed,
      isNotNull,
    );
  });

  testWidgets('atualiza a lista quando o envio termina após fechar a tela', (
    tester,
  ) async {
    RequestOptions? envio;
    RequestInterceptorHandler? resposta;
    var certificados = <Map<String, String>>[];
    _simularApi((options, handler) {
      if (options.method == 'POST') {
        envio = options;
        resposta = handler;
        return;
      }
      _responder(options, handler, certificados);
    });
    FilePicker.platform = _SeletorDeTeste();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          currentUserProvider.overrideWith((_) => _usuario),
          providerProfileProvider.overrideWith((_) async => _perfil),
        ],
        child: MaterialApp(
          home: Consumer(
            builder: (context, ref, _) {
              final lista = ref.watch(
                professionalCertificatesProvider(_usuario.id),
              );
              return Scaffold(
                body: TextButton(
                  onPressed: () => Navigator.of(context).push<void>(
                    MaterialPageRoute(
                      builder: (_) => const CertificadosScreen(),
                    ),
                  ),
                  child: Text(
                    'Certificados na lista: ${lista.valueOrNull?.length ?? 0}',
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Certificados na lista: 0'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Enviar'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(envio?.path, '/certificados');
    final formulario = envio!.data as FormData;
    expect(formulario.fields.single.value, 'categoria');
    expect(formulario.files.single.value.filename, 'certificado.pdf');

    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.byType(CertificadosScreen), findsNothing);

    certificados = [
      {'categoria_id': 'categoria', 'status': 'PENDENTE'},
    ];
    _responder(envio!, resposta!, certificados.single);
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pumpAndSettle();

    expect(find.text('Certificados na lista: 1'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

class _SeletorDeTeste extends FilePicker {
  @override
  Future<FilePickerResult?> pickFiles({
    String? dialogTitle,
    String? initialDirectory,
    FileType type = FileType.any,
    List<String>? allowedExtensions,
    Function(FilePickerStatus)? onFileLoading,
    bool allowCompression = false,
    int compressionQuality = 0,
    bool allowMultiple = false,
    bool withData = false,
    bool withReadStream = false,
    bool lockParentWindow = false,
    bool readSequential = false,
  }) async => FilePickerResult([
    PlatformFile(name: 'certificado.pdf', size: 1, bytes: Uint8List(1)),
  ]);
}
