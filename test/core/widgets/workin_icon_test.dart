import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:workin/core/widgets/workin_icon.dart';

SvgAssetLoader _loader(WidgetTester tester) =>
    tester.widget<SvgPicture>(find.byType(SvgPicture)).bytesLoader
        as SvgAssetLoader;

Widget _app(Widget child) => MaterialApp(home: Scaffold(body: Center(child: child)));

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('todo ícone do enum tem asset empacotado', () async {
    for (final icon in WorkinIcons.values) {
      final svg = await rootBundle.loadString(icon.asset);
      expect(svg, contains('<svg'), reason: icon.name);
      expect(svg.contains('#D98CF0'), !icon.isLinha, reason: icon.name);
    }
  });

  testWidgets('herda tamanho e cor do IconTheme', (tester) async {
    await tester.pumpWidget(_app(
      const IconTheme(
        data: IconThemeData(size: 30, color: Colors.teal),
        child: WorkinIcon(WorkinIcons.sino),
      ),
    ));
    final picture = tester.widget<SvgPicture>(find.byType(SvgPicture));
    expect(picture.width, 30);
    expect(picture.height, 30);
    expect(_loader(tester).theme?.currentColor, Colors.teal);
    expect(_loader(tester).assetName, 'assets/icons/ilustrados/sino.svg');
  });

  testWidgets('IconButton desabilitado deixa o ícone com a cor de desabilitado',
      (tester) async {
    await tester.pumpWidget(_app(
      const IconButton(onPressed: null, icon: WorkinIcon(WorkinIcons.fechar)),
    ));
    final esperado = IconTheme.of(
      tester.element(find.byType(WorkinIcon)),
    ).color;
    expect(_loader(tester).theme?.currentColor, esperado);
  });

  testWidgets('size e color explícitos vencem o IconTheme', (tester) async {
    await tester.pumpWidget(_app(
      const IconTheme(
        data: IconThemeData(size: 30, color: Colors.teal),
        child: WorkinIcon(WorkinIcons.sino, size: 18, color: Colors.red),
      ),
    ));
    final picture = tester.widget<SvgPicture>(find.byType(SvgPicture));
    expect(picture.width, 18);
    expect(_loader(tester).theme?.currentColor, Colors.red);
  });

  testWidgets('sem IconTheme usa 24px', (tester) async {
    await tester.pumpWidget(const Directionality(
      textDirection: TextDirection.ltr,
      child: Center(child: WorkinIcon(WorkinIcons.sino)),
    ));
    expect(tester.widget<SvgPicture>(find.byType(SvgPicture)).width, 24);
  });

  testWidgets('accentColor troca a mancha via ColorMapper', (tester) async {
    await tester.pumpWidget(_app(
      const WorkinIcon(WorkinIcons.sino, accentColor: Colors.green),
    ));
    final mapper = _loader(tester).colorMapper!;
    expect(
      mapper.substitute(null, 'path', 'fill', kWorkinIconAccent),
      Colors.green,
    );
    expect(
      mapper.substitute(null, 'path', 'fill', const Color(0xFFFFFFFF)),
      const Color(0xFFFFFFFF),
    );
  });

  testWidgets('sem accentColor não instala ColorMapper', (tester) async {
    await tester.pumpWidget(_app(const WorkinIcon(WorkinIcons.sino)));
    expect(_loader(tester).colorMapper, isNull);
  });

  test('mappers com mesma cor são iguais; cores diferentes não', () {
    expect(workinAccentMapper(Colors.green), workinAccentMapper(Colors.green));
    expect(
      workinAccentMapper(Colors.green).hashCode,
      workinAccentMapper(Colors.green).hashCode,
    );
    expect(
      workinAccentMapper(Colors.green),
      isNot(workinAccentMapper(Colors.blue)),
    );
  });

  testWidgets('semântica: decorativo some, com label é anunciado',
      (tester) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(_app(const Column(children: [
      WorkinIcon(WorkinIcons.sino),
      WorkinIcon(WorkinIcons.cadeado, semanticLabel: 'Senha'),
    ])));
    expect(find.bySemanticsLabel('Senha'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(WorkinIcon).first,
        matching: find.byType(ExcludeSemantics),
      ),
      findsOneWidget,
    );
    handle.dispose();
  });
}
