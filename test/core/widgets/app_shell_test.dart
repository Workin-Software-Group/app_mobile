import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:workin/core/constants/app_colors.dart';
import 'package:workin/core/widgets/app_shell.dart';
import 'package:workin/core/widgets/workin_icon.dart';

const _rotas = [
  '/client',
  '/client/requests',
  '/client/orders',
  '/messages',
  '/profile',
];
const _rotulos = ['Home', 'Solicitação', 'OS', 'Chat', 'Perfil'];

Future<void> _montar(WidgetTester tester) async {
  final router = GoRouter(
    initialLocation: '/client',
    routes: [
      ShellRoute(
        builder: (_, _, child) => ClientShell(child: child),
        routes: [
          for (final r in _rotas)
            GoRoute(path: r, builder: (_, _) => const SizedBox()),
        ],
      ),
    ],
  );
  await tester.pumpWidget(MaterialApp.router(routerConfig: router));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('barra não mostra os rótulos como texto', (tester) async {
    await _montar(tester);
    for (final r in _rotulos) {
      expect(find.text(r), findsNothing, reason: r);
    }
  });

  testWidgets('cada aba tem tooltip com o nome', (tester) async {
    await _montar(tester);
    for (final r in _rotulos) {
      expect(find.byTooltip(r), findsOneWidget, reason: r);
    }
  });

  testWidgets('leitor de tela anuncia o nome e a aba selecionada', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await _montar(tester);
    expect(
      tester.getSemantics(find.bySemanticsLabel('Home').first),
      matchesSemantics(
        label: 'Home',
        isButton: true,
        isSelected: true,
        hasSelectedState: true,
        hasTapAction: true,
      ),
    );
    expect(
      tester.getSemantics(find.bySemanticsLabel('Chat').first),
      matchesSemantics(
        label: 'Chat',
        isButton: true,
        isSelected: false,
        hasSelectedState: true,
        hasTapAction: true,
      ),
    );
    handle.dispose();
  });

  testWidgets('ícones em negrito; ativo roxo e inativos cinza', (tester) async {
    await _montar(tester);
    final icones = tester
        .widgetList<WorkinIcon>(find.byType(WorkinIcon))
        .toList();
    expect(icones.map((i) => i.icon), [
      WorkinIcons.casaNegrito,
      WorkinIcons.pranchetaNegrito,
      WorkinIcons.reciboNegrito,
      WorkinIcons.chatNegrito,
      WorkinIcons.usuarioNegrito,
    ]);
    expect(icones.first.color, AppColors.primary);
    expect(icones.skip(1).map((i) => i.color).toSet(), {
      AppColors.textSecondary,
    });
    expect(icones.first.size, 26);
  });

  testWidgets('nome da aba é anunciado uma vez só (sem tooltip duplicado)', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await _montar(tester);
    final no = tester.getSemantics(find.bySemanticsLabel('Home').first);
    expect(no.label, 'Home');
    expect(no.tooltip, isEmpty);
    handle.dispose();
  });
}
