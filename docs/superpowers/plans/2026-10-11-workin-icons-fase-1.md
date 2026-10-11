# Ícones Workin — Fase 1 Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Criar o sistema de ícones Workin no app (SVGs, enum `WorkinIcons`, widget `WorkinIcon`, galeria de debug) e trocar todos os `Icons.*` de `lib/core`, `lib/features/home` e `lib/features/auth`.

**Architecture:** Os desenhos são gerados por um script Python (`tool/icones/gerar_icones.py`) em `assets/icons/{ilustrados,linha}/*.svg`. O widget `WorkinIcon` desenha esses SVGs com `flutter_svg`. Ele herda tamanho e cor do `IconTheme`, aplica a cor do traço via `SvgTheme.currentColor` e troca a cor da mancha via `ColorMapper`. As telas passam a usar `WorkinIcon(WorkinIcons.x)` no lugar de `Icon(Icons.y)`.

**Tech Stack:** Flutter 3.38, Dart, `flutter_svg` 2.3.0 (já no `pubspec.lock`), `flutter_test`, Python 3 (só para gerar os SVGs).

**Spec:** `docs/superpowers/specs/2026-10-11-workin-icons-design.md`

**Fases 2–4** (pedidos, chat, perfil etc.) terão planos próprios, escritos quando a Fase 1 for mesclada.

## Global Constraints

- SVG: `viewBox="0 0 48 48"`, `fill="none"`, `stroke="currentColor"`, `stroke-linecap="round"`, `stroke-linejoin="round"`.
- `stroke-width="3"` nos ilustrados; `"3.5"` nos de linha.
- Cor da mancha nos arquivos: `#D98CF0` (`fill="#D98CF0" stroke="none"`). Máscara: `fill="#FFFFFF"`.
- Ícones de linha não têm `#D98CF0` nem máscara.
- Nomes em português: arquivo `snake_case`, enum `camelCase`.
- `Icons.g_mobiledata*` (botão do Google) e `Icons.pix*` ficam como estão (exceções de marca).
- Não editar `.svg` à mão: editar `tool/icones/gerar_icones.py` e regenerar.
- Worktree: `C:\Projetos\Workin\frontend\app_mobile\.claude\worktrees\workin-icons`, branch `feature/workin-icons`, base `origin/develop`. Todos os comandos rodam nessa pasta.
- Commits terminam com `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>`.

## Review Focus

- **`WorkinIcon` dentro de `IconButton`/`ListTile`/`OutlinedButton.icon` sem `size`/`color` explícitos:** deve herdar do `IconTheme` como o `Icon` faria (incluindo a cor cinza de botão desabilitado). Coberto na Task 2 (`herda tamanho e cor do IconTheme`).
- **Dois `WorkinIcon` iguais com `accentColor` diferentes na mesma tela:** cada um precisa da sua cor. O `flutter_svg` faz cache pela chave do loader, então o `ColorMapper` precisa de `==`/`hashCode` por cor. Coberto na Task 2 (`mappers com mesma cor são iguais; cores diferentes não`).
- **Ícone no enum sem asset empacotado** (erro de digitação, pasta fora do `pubspec.yaml`): na tela vira um quadrado vazio, sem erro. Coberto na Task 2: cada asset é carregado pelo `rootBundle`, o que também valida o `pubspec`.
- **Leitor de tela:** ícones decorativos não podem ser anunciados, e os com `semanticLabel` sim. Coberto na Task 2 (`semântica`).
- **Nota fracionada no `StarRating`** (ex.: 3,5 e 4,2): deve mostrar a contagem correta de estrelas cheias, meias e vazias. Coberto na Task 4 (`StarRating usa ícones Workin`).

---

### Task 1: Assets SVG e gerador

**Files:**
- Create: `tool/icones/gerar_icones.py` (já copiado para a worktree durante o planejamento; conferir que existe)
- Create: `assets/icons/ilustrados/*.svg` (54 arquivos, gerados)
- Create: `assets/icons/linha/*.svg` (32 arquivos, gerados)
- Modify: `pubspec.yaml` (seção `flutter: assets:`)
- Test: `test/core/widgets/workin_icon_assets_test.dart`

**Interfaces:**
- Produces: os arquivos `assets/icons/ilustrados/<nome>.svg` e `assets/icons/linha/<nome>.svg` com os nomes listados no enum da Task 2.

- [ ] **Step 1: Escrever o teste de contrato dos SVGs**

```dart
// test/core/widgets/workin_icon_assets_test.dart
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  List<File> svgs(String pasta) =>
      Directory('assets/icons/$pasta')
          .listSync()
          .whereType<File>()
          .where((f) => f.path.endsWith('.svg'))
          .toList();

  test('existem 54 ilustrados e 32 de linha', () {
    expect(svgs('ilustrados'), hasLength(54));
    expect(svgs('linha'), hasLength(32));
  });

  test('ilustrados têm traço 3 e a mancha #D98CF0', () {
    for (final f in svgs('ilustrados')) {
      final s = f.readAsStringSync();
      expect(s, contains('viewBox="0 0 48 48"'), reason: f.path);
      expect(s, contains('stroke="currentColor"'), reason: f.path);
      expect(s, contains('stroke-width="3"'), reason: f.path);
      expect(s, contains('#D98CF0'), reason: f.path);
    }
  });

  test('linha tem traço 3.5 e não tem mancha nem máscara', () {
    for (final f in svgs('linha')) {
      final s = f.readAsStringSync();
      expect(s, contains('stroke-width="3.5"'), reason: f.path);
      expect(s, isNot(contains('#D98CF0')), reason: f.path);
      expect(s, isNot(contains('#FFFFFF')), reason: f.path);
    }
  });
}
```

- [ ] **Step 2: Rodar e ver falhar**

Run: `flutter test test/core/widgets/workin_icon_assets_test.dart`
Expected: FAIL com `PathNotFoundException` (a pasta `assets/icons/ilustrados` não existe).

- [ ] **Step 3: Gerar os SVGs**

O script precisa da pasta `components` da landing page na branch que tem `feature-icons.tsx` com o ícone `check` (`claude/feature-icons` ou `main` depois do merge).

Run:
```bash
python -I tool/icones/gerar_icones.py "C:/Projetos/Workin/LandingPage/.claude/worktrees/landing-page-redesign-9ce1d1/components" assets/icons
```
Expected: `54 ilustrados, 32 linha`

- [ ] **Step 4: Registrar as pastas no `pubspec.yaml`**

Subpastas não entram automaticamente via `assets/icons/`. Trocar:

```yaml
  assets:
    - assets/images/
    - assets/icons/
    - assets/icon/
```

por:

```yaml
  assets:
    - assets/images/
    - assets/icons/
    - assets/icons/ilustrados/
    - assets/icons/linha/
    - assets/icon/
```

- [ ] **Step 5: Rodar e ver passar**

Run: `flutter test test/core/widgets/workin_icon_assets_test.dart`
Expected: PASS (3 testes).

- [ ] **Step 6: Commit**

```bash
git add tool/icones/gerar_icones.py assets/icons pubspec.yaml test/core/widgets/workin_icon_assets_test.dart
git commit -m "feat(icones): SVGs Workin (54 ilustrados, 32 linha) e gerador

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>"
```

---

### Task 2: Enum `WorkinIcons` e widget `WorkinIcon`

**Files:**
- Create: `lib/core/widgets/workin_icon.dart`
- Test: `test/core/widgets/workin_icon_test.dart`

**Interfaces:**
- Consumes: os assets da Task 1.
- Produces:
  - `const Color kWorkinIconAccent = Color(0xFFD98CF0);`
  - `enum WorkinIcons { ... }` com `String get asset` e `bool get isLinha`
  - `class WorkinIcon extends StatelessWidget` com `const WorkinIcon(WorkinIcons icon, {Key? key, double? size, Color? color, Color? accentColor, String? semanticLabel})`

- [ ] **Step 1: Escrever os testes**

```dart
// test/core/widgets/workin_icon_test.dart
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
```

- [ ] **Step 2: Rodar e ver falhar**

Run: `flutter test test/core/widgets/workin_icon_test.dart`
Expected: FAIL na compilação: `Target of URI doesn't exist: 'package:workin/core/widgets/workin_icon.dart'`.

- [ ] **Step 3: Implementar**

```dart
// lib/core/widgets/workin_icon.dart
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// Cor da "mancha" gravada nos SVGs ilustrados (ver tool/icones/gerar_icones.py).
const Color kWorkinIconAccent = Color(0xFFD98CF0);

/// Ícones Workin. Ilustrados = traço + mancha; linha = só traço (controles).
/// Para criar um ícone: adicione-o em tool/icones/gerar_icones.py, rode o
/// script e inclua o valor aqui.
enum WorkinIcons {
  // ── Ilustrados ────────────────────────────────────────────────────────────
  agenda('ilustrados/agenda'),
  agendaConfirmada('ilustrados/agenda_confirmada'),
  ampulheta('ilustrados/ampulheta'),
  arCondicionado('ilustrados/ar_condicionado'),
  balanca('ilustrados/balanca'),
  cadeado('ilustrados/cadeado'),
  camera('ilustrados/camera'),
  cancelado('ilustrados/cancelado'),
  carteira('ilustrados/carteira'),
  casa('ilustrados/casa'),
  celular('ilustrados/celular'),
  chat('ilustrados/chat'),
  chaveiro('ilustrados/chaveiro'),
  check('ilustrados/check'),
  codigo('ilustrados/codigo'),
  conversa('ilustrados/conversa'),
  dedetizacao('ilustrados/dedetizacao'),
  documento('ilustrados/documento'),
  documentoVerificado('ilustrados/documento_verificado'),
  eletricista('ilustrados/eletricista'),
  email('ilustrados/email'),
  emailLido('ilustrados/email_lido'),
  emailNovo('ilustrados/email_novo'),
  encanador('ilustrados/encanador'),
  erro('ilustrados/erro'),
  escudo('ilustrados/escudo'),
  escudoAlerta('ilustrados/escudo_alerta'),
  estrela('ilustrados/estrela'),
  galeria('ilustrados/galeria'),
  ia('ilustrados/ia'),
  imagem('ilustrados/imagem'),
  imagemQuebrada('ilustrados/imagem_quebrada'),
  informatica('ilustrados/informatica'),
  jardineiro('ilustrados/jardineiro'),
  limpeza('ilustrados/limpeza'),
  localizacao('ilustrados/localizacao'),
  marceneiro('ilustrados/marceneiro'),
  mecanico('ilustrados/mecanico'),
  montador('ilustrados/montador'),
  mudancas('ilustrados/mudancas'),
  pedreiro('ilustrados/pedreiro'),
  pintor('ilustrados/pintor'),
  prancheta('ilustrados/prancheta'),
  premio('ilustrados/premio'),
  propostas('ilustrados/propostas'),
  raio('ilustrados/raio'),
  recibo('ilustrados/recibo'),
  redefinirSenha('ilustrados/redefinir_senha'),
  reparos('ilustrados/reparos'),
  seloVerificado('ilustrados/selo_verificado'),
  semConexao('ilustrados/sem_conexao'),
  sino('ilustrados/sino'),
  trofeu('ilustrados/trofeu'),
  usuario('ilustrados/usuario'),

  // ── Linha (controles) ─────────────────────────────────────────────────────
  atualizar('linha/atualizar'),
  avancar('linha/avancar'),
  buscar('linha/buscar'),
  chevronBaixo('linha/chevron_baixo'),
  chevronDireita('linha/chevron_direita'),
  chevronEsquerda('linha/chevron_esquerda'),
  confirmar('linha/confirmar'),
  editar('linha/editar'),
  enviado('linha/enviado'),
  enviar('linha/enviar'),
  estrelaCheia('linha/estrela_cheia'),
  estrelaMeia('linha/estrela_meia'),
  estrelaVazia('linha/estrela_vazia'),
  excluir('linha/excluir'),
  fechar('linha/fechar'),
  filtros('linha/filtros'),
  lido('linha/lido'),
  mais('linha/mais'),
  maisCirculo('linha/mais_circulo'),
  maisOpcoes('linha/mais_opcoes'),
  microfone('linha/microfone'),
  minhaLocalizacao('linha/minha_localizacao'),
  mostrar('linha/mostrar'),
  ocultar('linha/ocultar'),
  ponto('linha/ponto'),
  radioVazio('linha/radio_vazio'),
  remover('linha/remover'),
  sair('linha/sair'),
  setaBaixo('linha/seta_baixo'),
  setaCima('linha/seta_cima'),
  upload('linha/upload'),
  voltar('linha/voltar');

  const WorkinIcons(this.path);

  final String path;

  bool get isLinha => path.startsWith('linha/');

  String get asset => 'assets/icons/$path.svg';
}

/// Substitui a mancha ([kWorkinIconAccent]) por [accent]. Igualdade por cor,
/// porque o flutter_svg faz cache pelo loader (que inclui o mapper).
ColorMapper workinAccentMapper(Color accent) => _AccentMapper(accent);

class _AccentMapper extends ColorMapper {
  const _AccentMapper(this.accent);

  final Color accent;

  @override
  Color substitute(
    String? id,
    String elementName,
    String attributeName,
    Color color,
  ) =>
      color.toARGB32() == kWorkinIconAccent.toARGB32() ? accent : color;

  @override
  bool operator ==(Object other) =>
      other is _AccentMapper && other.accent.toARGB32() == accent.toARGB32();

  @override
  int get hashCode => accent.toARGB32().hashCode;
}

/// Equivalente ao [Icon] para os [WorkinIcons]: herda tamanho, cor e
/// opacidade do [IconTheme] quando não informados.
class WorkinIcon extends StatelessWidget {
  const WorkinIcon(
    this.icon, {
    super.key,
    this.size,
    this.color,
    this.accentColor,
    this.semanticLabel,
  });

  final WorkinIcons icon;

  /// Padrão: `IconTheme.of(context).size`, ou 24.
  final double? size;

  /// Cor do traço. Padrão: `IconTheme.of(context).color`.
  final Color? color;

  /// Cor da mancha (só nos ilustrados). Padrão: a do arquivo.
  /// Use `Colors.transparent` para esconder a mancha.
  final Color? accentColor;

  /// Texto para leitor de tela. Nulo = ícone decorativo.
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final theme = IconTheme.of(context);
    final tamanho = size ?? theme.size ?? 24;
    var cor = color ?? theme.color ?? const Color(0xFF1A1A1A);
    final opacidade = theme.opacity ?? 1.0;
    if (opacidade != 1.0) cor = cor.withValues(alpha: cor.a * opacidade);

    final picture = SvgPicture.asset(
      icon.asset,
      width: tamanho,
      height: tamanho,
      theme: SvgTheme(currentColor: cor),
      colorMapper: accentColor == null ? null : workinAccentMapper(accentColor!),
      excludeFromSemantics: true,
    );

    if (semanticLabel == null) return ExcludeSemantics(child: picture);
    return Semantics(label: semanticLabel, image: true, child: picture);
  }
}
```

- [ ] **Step 4: Rodar e ver passar**

Run: `flutter test test/core/widgets/workin_icon_test.dart`
Expected: PASS (9 testes). Se `IconButton desabilitado` falhar porque `IconTheme.of` dentro do `IconButton` retorna a cor já com a opacidade aplicada, ajustar o teste para comparar `toARGB32()` e manter a implementação.

- [ ] **Step 5: Analisar**

Run: `flutter analyze lib/core/widgets/workin_icon.dart test/core/widgets/workin_icon_test.dart`
Expected: `No issues found!`

- [ ] **Step 6: Commit**

```bash
git add lib/core/widgets/workin_icon.dart test/core/widgets/workin_icon_test.dart
git commit -m "feat(icones): enum WorkinIcons e widget WorkinIcon

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>"
```

---

### Task 3: Galeria de ícones (só debug) e aprovação dos desenhos

**Files:**
- Create: `lib/core/debug/icon_gallery_screen.dart`
- Modify: `lib/core/router/app_router.dart` (lista `routes:`, logo após `GoRoute(path: '/login', ...)`; import no topo)
- Test: `test/core/debug/icon_gallery_screen_test.dart`

**Interfaces:**
- Consumes: `WorkinIcons`, `WorkinIcon` (Task 2).
- Produces: `class IconGalleryScreen extends StatelessWidget` e a rota `/debug/icones`, que só existe em `kDebugMode`.

- [ ] **Step 1: Escrever o teste**

```dart
// test/core/debug/icon_gallery_screen_test.dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:workin/core/debug/icon_gallery_screen.dart';
import 'package:workin/core/widgets/workin_icon.dart';

void main() {
  testWidgets('mostra cada ícone em 24px e 48px, em fundo claro e escuro',
      (tester) async {
    tester.view.physicalSize = const Size(1200, 20000);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const MaterialApp(home: IconGalleryScreen()));
    await tester.pump();
    for (final icon in WorkinIcons.values) {
      expect(find.text(icon.name), findsOneWidget);
    }
    // 4 variações por ícone: 24 e 48 px × fundo claro e escuro
    expect(find.byType(WorkinIcon), findsNWidgets(WorkinIcons.values.length * 4));
  });
}
```

- [ ] **Step 2: Rodar e ver falhar**

Run: `flutter test test/core/debug/icon_gallery_screen_test.dart`
Expected: FAIL na compilação (arquivo não existe).

- [ ] **Step 3: Implementar a tela**

```dart
// lib/core/debug/icon_gallery_screen.dart
import 'package:flutter/material.dart';

import '../constants/app_colors.dart';
import '../widgets/workin_icon.dart';

/// Galeria para revisar os ícones Workin. Rota só registrada em debug.
class IconGalleryScreen extends StatelessWidget {
  const IconGalleryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Ícones Workin')),
      body: ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: WorkinIcons.values.length,
        separatorBuilder: (_, _) => const Divider(height: 1),
        itemBuilder: (_, i) {
          final icon = WorkinIcons.values[i];
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Row(
              children: [
                Expanded(child: Text(icon.name)),
                _Amostra(icon: icon, fundo: AppColors.surface, cor: AppColors.textPrimary),
                const SizedBox(width: 8),
                _Amostra(
                  icon: icon,
                  fundo: AppColors.dark,
                  cor: Colors.white,
                  accent: AppColors.primary,
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _Amostra extends StatelessWidget {
  const _Amostra({
    required this.icon,
    required this.fundo,
    required this.cor,
    this.accent,
  });

  final WorkinIcons icon;
  final Color fundo;
  final Color cor;
  final Color? accent;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: fundo,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          WorkinIcon(icon, size: 24, color: cor, accentColor: accent),
          const SizedBox(width: 8),
          WorkinIcon(icon, size: 48, color: cor, accentColor: accent),
        ],
      ),
    );
  }
}
```

- [ ] **Step 4: Registrar a rota só em debug**

Em `lib/core/router/app_router.dart`, adicionar o import junto aos outros de `core`:

```dart
import '../debug/icon_gallery_screen.dart';
```

E na lista `routes:`, logo depois de `GoRoute(path: '/login', builder: (_, _) => const LoginScreen()),`:

```dart
      if (kDebugMode)
        GoRoute(
          path: '/debug/icones',
          builder: (_, _) => const IconGalleryScreen(),
        ),
```

(`kDebugMode` já vem de `package:flutter/foundation.dart`, que o arquivo importa.)

- [ ] **Step 5: Rodar e ver passar**

Run: `flutter test test/core/debug/icon_gallery_screen_test.dart && flutter analyze lib/core`
Expected: PASS, e `No issues found!`

- [ ] **Step 6: Commit**

```bash
git add lib/core/debug/icon_gallery_screen.dart lib/core/router/app_router.dart test/core/debug/icon_gallery_screen_test.dart
git commit -m "feat(icones): galeria de ícones em /debug/icones (só debug)

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>"
```

- [ ] **Step 7: Gate de aprovação dos desenhos (usuário)**

Rodar o app no emulador (`flutter run`) e abrir `/debug/icones`. Para isso, navegar programaticamente ou, temporariamente, usar `context.push('/debug/icones')` num botão de debug **não commitado**. Tirar screenshots da galeria e mostrar ao usuário. **Não seguir para a Task 4 sem o "ok".** Ajustes pedidos: editar `tool/icones/gerar_icones.py`, regenerar (Task 1, Step 3), rodar os testes das Tasks 1–3 e commitar `fix(icones): ajusta desenhos após revisão`.

---

### Task 4: Trocar ícones em `lib/core` (widgets compartilhados e router)

**Files:**
- Modify: `lib/core/widgets/app_shell.dart`, `app_text_field.dart`, `empty_state.dart`, `error_state.dart`, `home_notice.dart`, `imagem_rede.dart`, `onboarding_progress.dart`, `option_filter_sheet.dart`, `skeleton.dart`, `star_rating.dart`, `success_animation.dart`, `voice_input_button.dart`
- Modify: `lib/core/router/_kyc_screen_placeholder.dart`
- Modify: `lib/features/schedule/widgets/agenda_home_card.dart:185` (chamador de `HomeNotice`, cuja API muda)
- Test: `test/core/widgets/star_rating_test.dart`, `test/core_widgets_test.dart` (existente, tem que continuar passando)

**Interfaces:**
- Consumes: `WorkinIcons`, `WorkinIcon` (Task 2).
- Produces:
  - `HomeNotice({required String label, required WorkinIcons icon, required VoidCallback onTap})`: o tipo de `icon` muda de `IconData` para `WorkinIcons`. As Tasks 5–6 e o `agenda_home_card.dart` dependem disso.

**Regra mecânica de troca** (vale para as Tasks 4–6):
- `Icon(Icons.x…, size: s, color: c)` → `WorkinIcon(WorkinIcons.y, size: s, color: c)`, mantendo `const` quando já havia.
- `Icon(Icons.x…, semanticLabel: 'L')` → `WorkinIcon(WorkinIcons.y, semanticLabel: 'L')`.
- Campo/parâmetro/getter `IconData` que só recebe ícones da tabela → `WorkinIcons`, e o `Icon(campo)` correspondente → `WorkinIcon(campo)`.
- Se não sobrar nenhum `Icons.` no arquivo e ele não usar mais nada do Material só por causa disso, não mexer nos imports do Material (ele ainda usa widgets Material).
- Adicionar `import '<caminho relativo>/core/widgets/workin_icon.dart';` em cada arquivo alterado, seguindo o estilo de import relativo que o arquivo já usa.

- [ ] **Step 1: Escrever o teste do `StarRating`**

```dart
// test/core/widgets/star_rating_test.dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:workin/core/widgets/star_rating.dart';
import 'package:workin/core/widgets/workin_icon.dart';

List<WorkinIcons> _estrelas(WidgetTester tester) => tester
    .widgetList<WorkinIcon>(find.byType(WorkinIcon))
    .map((w) => w.icon)
    .toList();

Future<void> _render(WidgetTester tester, double nota) => tester.pumpWidget(
  MaterialApp(home: Scaffold(body: StarRating(rating: nota))),
);

void main() {
  testWidgets('StarRating usa ícones Workin: 3,5 → 3 cheias, 1 meia, 1 vazia',
      (tester) async {
    await _render(tester, 3.5);
    expect(_estrelas(tester), [
      WorkinIcons.estrelaCheia,
      WorkinIcons.estrelaCheia,
      WorkinIcons.estrelaCheia,
      WorkinIcons.estrelaMeia,
      WorkinIcons.estrelaVazia,
    ]);
  });

  testWidgets('4,2 → 4 cheias e 1 vazia (abaixo de 0,25 não vira meia)',
      (tester) async {
    await _render(tester, 4.2);
    expect(_estrelas(tester), [
      ...List.filled(4, WorkinIcons.estrelaCheia),
      WorkinIcons.estrelaVazia,
    ]);
  });
}
```

- [ ] **Step 2: Rodar e ver falhar**

Run: `flutter test test/core/widgets/star_rating_test.dart`
Expected: FAIL: `Expected: [...] Actual: []` (ainda usa `Icon`).

- [ ] **Step 3: Aplicar as trocas de `lib/core`**

Use a tabela "Trocas da Fase 1" (no fim deste plano), linhas de `lib/core/...` e `agenda_home_card.dart`. Casos especiais:

1. **`app_shell.dart` (barra de navegação):** `_NavItem` passa a ter um ícone só; o estado ativo mostra a mancha e o inativo a esconde.

```dart
class _NavItem {
  final WorkinIcons icon;
  final String label;

  const _NavItem(this.icon, this.label);
}
```

```dart
  static const _clientItems = [
    _NavItem(WorkinIcons.casa, 'Home'),
    _NavItem(WorkinIcons.prancheta, 'Solicitação'),
    _NavItem(WorkinIcons.recibo, 'OS'),
    _NavItem(WorkinIcons.chat, 'Chat'),
    _NavItem(WorkinIcons.usuario, 'Perfil'),
  ];

  static const _providerItems = [
    _NavItem(WorkinIcons.casa, 'Home'),
    _NavItem(WorkinIcons.prancheta, 'Solicitações'),
    _NavItem(WorkinIcons.recibo, 'Minhas OS'),
    _NavItem(WorkinIcons.chat, 'Chat'),
    _NavItem(WorkinIcons.usuario, 'Perfil'),
  ];
```

E no `AnimatedSwitcher`:

```dart
                  child: WorkinIcon(
                    widget.item.icon,
                    key: ValueKey(widget.selected),
                    size: 22,
                    color: color,
                    accentColor: widget.selected ? null : Colors.transparent,
                  ),
```

2. **`app_text_field.dart`:** `_obscure ? WorkinIcons.ocultar : WorkinIcons.mostrar` dentro de `WorkinIcon(..., color: AppColors.textTertiary)`.

3. **`empty_state.dart`:** `IconData get _centerIcon` → `WorkinIcons get _centerIcon` (`search → propostas`, `chat → chat`, `notifications → sino`, `proposals → documento`, `_ → recibo`). O ícone central fica sobre um círculo `AppColors.primary`, então a mancha precisa contrastar:

```dart
            child: WorkinIcon(
              _centerIcon,
              size: 36,
              color: Colors.white,
              accentColor: Colors.white.withValues(alpha: 0.3),
            ),
```

4. **`home_notice.dart`:** `final WorkinIcons icon;`, `leading: WorkinIcon(icon)`, `trailing: const WorkinIcon(WorkinIcons.chevronDireita)`.

5. **`star_rating.dart`:** `Icons.star_rounded` → `WorkinIcons.estrelaCheia`, `Icons.star_half_rounded` → `WorkinIcons.estrelaMeia`, `Icons.star_outline_rounded` → `WorkinIcons.estrelaVazia`, mantendo `size` e `color`.

6. **`_kyc_screen_placeholder.dart`:** `IconData get _icone` (linha ~264) e os campos `final IconData icone;` (linhas ~331 e ~371) → `WorkinIcons`. Os usos `Icon(icone, ...)` → `WorkinIcon(icone, ...)`.

- [ ] **Step 4: Conferir que não sobrou nada em `lib/core`**

Run: `grep -rn "Icons\." lib/core`
Expected: nenhuma linha.

- [ ] **Step 5: Rodar testes e análise**

Run: `flutter test test/core/widgets test/core_widgets_test.dart && flutter analyze`
Expected: todos PASS. O `flutter analyze` ainda pode acusar erros de tipo em `lib/features/home` e `lib/features/auth` (chamadores de `HomeNotice` com `Icons.*`); eles são resolvidos na Task 5. Fora isso, nenhum erro novo. O `test/core_widgets_test.dart:56` usa `find.byIcon(Icons.star_rounded)`; trocar essa linha por:

```dart
    expect(
      find.byWidgetPredicate(
        (w) => w is WorkinIcon && w.icon == WorkinIcons.estrelaCheia,
      ),
      findsNWidgets(5),
    );
```

e adicionar `import 'package:workin/core/widgets/workin_icon.dart';` ao arquivo.

- [ ] **Step 6: Commit**

```bash
git add lib/core lib/features/schedule/widgets/agenda_home_card.dart test/core/widgets/star_rating_test.dart test/core_widgets_test.dart
git commit -m "feat(icones): ícones Workin nos widgets compartilhados e no KYC

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>"
```

---

### Task 5: Trocar ícones em `lib/features/home` (+ função de ícone por categoria)

**Files:**
- Create: `lib/core/utils/categoria_icone.dart`
- Modify: `lib/features/home/screens/client_home_screen.dart`, `map_screen.dart`, `provider_home_screen.dart`
- Test: `test/core/utils/categoria_icone_test.dart`

**Interfaces:**
- Consumes: `WorkinIcons`, `WorkinIcon` (Task 2); `HomeNotice(icon: WorkinIcons)` (Task 4).
- Produces: `WorkinIcons iconeDaCategoria(String nome)` em `lib/core/utils/categoria_icone.dart`. Ela substitui o `_CategoryTile._categoryIcon` privado de `client_home_screen.dart:1098` e será reaproveitada na Fase 2 pelo `create_request_screen.dart`, que tem um mapeamento parecido.

- [ ] **Step 1: Escrever o teste**

```dart
// test/core/utils/categoria_icone_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:workin/core/utils/categoria_icone.dart';
import 'package:workin/core/widgets/workin_icon.dart';

void main() {
  test('categorias usam os ícones de serviço Workin', () {
    const casos = {
      'Eletricista': WorkinIcons.eletricista,
      'Encanador': WorkinIcons.encanador,
      'Hidráulica': WorkinIcons.encanador,
      'Limpeza': WorkinIcons.limpeza,
      'Pintura': WorkinIcons.pintor,
      'Marcenaria': WorkinIcons.marceneiro,
      'Montagem de móveis': WorkinIcons.montador,
      'Jardinagem': WorkinIcons.jardineiro,
      'Ar-condicionado': WorkinIcons.arCondicionado,
      'Ar condicionado': WorkinIcons.arCondicionado,
      'Chaveiro': WorkinIcons.chaveiro,
      'Informática': WorkinIcons.informatica,
      'Dedetização': WorkinIcons.dedetizacao,
      'Reforma': WorkinIcons.pedreiro,
      'Obras': WorkinIcons.pedreiro,
      'Mecânico': WorkinIcons.mecanico,
      'Mudança': WorkinIcons.mudancas,
      'Outra coisa': WorkinIcons.reparos,
    };
    casos.forEach((nome, esperado) {
      expect(iconeDaCategoria(nome), esperado, reason: nome);
    });
  });
}
```

- [ ] **Step 2: Rodar e ver falhar**

Run: `flutter test test/core/utils/categoria_icone_test.dart`
Expected: FAIL na compilação (arquivo não existe).

- [ ] **Step 3: Implementar**

Mesmas regras do `_categoryIcon` atual (`contains` sobre o nome em minúsculas). As melhorias: `marcen` e `mont` separados (agora existe `marceneiro`), `reform`/`obra` → `pedreiro`, e `mecan`/`mudan` passam a ter ícone próprio.

```dart
// lib/core/utils/categoria_icone.dart
import '../widgets/workin_icon.dart';

/// Ícone Workin para o nome de uma categoria de serviço.
WorkinIcons iconeDaCategoria(String nome) {
  final n = nome.toLowerCase();
  if (n.contains('eletri')) return WorkinIcons.eletricista;
  if (n.contains('encan') || n.contains('hidr')) return WorkinIcons.encanador;
  if (n.contains('limp')) return WorkinIcons.limpeza;
  if (n.contains('pint')) return WorkinIcons.pintor;
  if (n.contains('marcen')) return WorkinIcons.marceneiro;
  if (n.contains('mont')) return WorkinIcons.montador;
  if (n.contains('jardin')) return WorkinIcons.jardineiro;
  if (n.contains('ar-cond') || n.contains('ar cond')) {
    return WorkinIcons.arCondicionado;
  }
  if (n.contains('chave')) return WorkinIcons.chaveiro;
  if (n.contains('inform')) return WorkinIcons.informatica;
  if (n.contains('dedet')) return WorkinIcons.dedetizacao;
  if (n.contains('reform') || n.contains('obra')) return WorkinIcons.pedreiro;
  if (n.contains('mecan') || n.contains('mecân')) return WorkinIcons.mecanico;
  if (n.contains('mudan')) return WorkinIcons.mudancas;
  return WorkinIcons.reparos;
}
```

Nota: a regra original usava `hidra`; `Hidráulica` em minúsculas é `hidráulica`, que **não** contém `hidra` (o `á` é outro caractere). Por isso a regra nova usa `hidr`, que cobre os dois casos. O teste com `'Hidráulica'` garante isso.

- [ ] **Step 4: Rodar e ver passar**

Run: `flutter test test/core/utils/categoria_icone_test.dart`
Expected: PASS.

- [ ] **Step 5: Aplicar as trocas na Home**

1. Em `client_home_screen.dart`, apagar `static IconData _categoryIcon(String name) { ... }` (linhas ~1098–1120) e, na linha ~1070, trocar `_categoryIcon(category.name)` por `iconeDaCategoria(category.name)`. O `Icon(...)` que envolve essa chamada vira `WorkinIcon(...)`, mantendo `size`/`color`. Importar `../../../core/utils/categoria_icone.dart`.
2. Demais linhas de `lib/features/home/...` na tabela "Trocas da Fase 1", com a regra mecânica da Task 4. As linhas 1100–1119 da tabela somem junto com a função apagada.

- [ ] **Step 6: Conferir, testar e analisar**

Run: `grep -rn "Icons\." lib/features/home ; flutter test test/core && flutter analyze lib/features/home lib/core`
Expected: o grep não lista nada; testes PASS; análise sem erros.

- [ ] **Step 7: Commit**

```bash
git add lib/core/utils/categoria_icone.dart lib/features/home test/core/utils/categoria_icone_test.dart
git commit -m "feat(icones): ícones Workin na Home, mapa e categorias

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>"
```

---

### Task 6: Trocar ícones em `lib/features/auth`

**Files:**
- Modify: `lib/features/auth/screens/forgot_password_screen.dart`, `login_screen.dart`, `register_screen.dart`, `role_selection_screen.dart`, `verify_email_screen.dart`
- Test: `test/register_screen_test.dart` (existente, tem que continuar passando)

**Interfaces:**
- Consumes: `WorkinIcons`, `WorkinIcon` (Task 2).
- Produces: nada usado por outras tasks.

- [ ] **Step 1: Aplicar as trocas**

Usar a tabela "Trocas da Fase 1", linhas de `lib/features/auth/...`, com a regra mecânica da Task 4. Casos especiais:

1. **`login_screen.dart`:** o `_SocialButton` (linha ~299, `final IconData icon;`) só é usado para o Google e continua com `Icons.g_mobiledata_rounded` (exceção de marca). **Não alterar** `_SocialButton` nem a linha 254. Trocar só `Icons.email_outlined` (linha ~181) → `WorkinIcons.email` e `Icons.lock_outline` (linha ~204) → `WorkinIcons.cadeado`, nos `prefixIcon`.
2. **Campos `IconData` em `forgot_password_screen.dart:750`, `register_screen.dart:517` e `role_selection_screen.dart:138`:** passam a `WorkinIcons`, com os chamadores atualizados conforme a tabela.

- [ ] **Step 2: Conferir**

Run: `grep -rn "Icons\." lib/features/auth`
Expected: só `login_screen.dart` com `Icons.g_mobiledata_rounded` (linha ~254).

- [ ] **Step 3: Testar e analisar**

Run: `flutter test && flutter analyze`
Expected: todos os testes PASS e `No issues found!`. (`test/register_screen_test.dart` não usa `find.byIcon`; se algum teste falhar por procurar ícone, aplicar o mesmo padrão `find.byWidgetPredicate` da Task 4, Step 5.)

- [ ] **Step 4: Commit**

```bash
git add lib/features/auth test/register_screen_test.dart
git commit -m "feat(icones): ícones Workin nas telas de login e cadastro

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>"
```

---

### Task 7: Verificação final da Fase 1 e PR

**Files:** nenhum novo.

- [ ] **Step 1: Varredura das áreas da fase**

Run: `grep -rn "Icons\." lib/core lib/features/home lib/features/auth`
Expected: apenas `lib/features/auth/screens/login_screen.dart` com `Icons.g_mobiledata_rounded`.

- [ ] **Step 2: Suite completa**

Run: `flutter analyze && flutter test`
Expected: `No issues found!` e todos os testes PASS.

- [ ] **Step 3: Conferência visual no emulador**

Run: `flutter run` (emulador Android). Percorrer e tirar screenshots de:
- splash → login (campos com ícones, olho da senha, botão Google intacto);
- esqueci a senha (os 3 passos);
- cadastro e escolha de perfil;
- home do cliente (aviso, categorias, CTA de IA, prêmio);
- mapa;
- home do prestador (sem conexão, KYC pendente);
- barra de navegação (ativo com mancha, inativo sem);
- estado vazio;
- tela de KYC.

Conferir: nenhum ícone vazio ou quadrado, alinhamento igual ao anterior, cores corretas em fundo escuro.

- [ ] **Step 4: Mostrar ao usuário e aguardar ok**

Enviar os screenshots ao usuário. Ajustes pedidos viram commits `fix(icones): ...`, sempre rodando o Step 2 de novo.

- [ ] **Step 5: Push e PR (só com ok do usuário)**

```bash
git push -u origin feature/workin-icons
```

PR para `develop` com o título "Ícones Workin — Fase 1 (base, Home e Auth)". Corpo: resumo, link da spec, lista de telas conferidas e checklist de testes, terminando com `🤖 Generated with [Claude Code](https://claude.com/claude-code)`. Sem `gh` instalado, entregar ao usuário o link `https://github.com/Workin-Software-Group/<repo>/pull/new/feature/workin-icons` (repo a partir de `git remote get-url origin`).

---

## Trocas da Fase 1

Gerada a partir de `grep` em `origin/develop` (`76272b2`). Os números de linha são do momento do planejamento; use o par arquivo + ícone antigo como referência se tiverem mudado.

| Local | Antes | Depois |
|---|---|---|
| `lib/core/router/_kyc_screen_placeholder.dart:52` | `Icons.photo_library_outlined` | `WorkinIcons.galeria` |
| `lib/core/router/_kyc_screen_placeholder.dart:60` | `Icons.photo_camera_outlined` | `WorkinIcons.camera` |
| `lib/core/router/_kyc_screen_placeholder.dart:186` | `Icons.badge_outlined` | `WorkinIcons.documentoVerificado` |
| `lib/core/router/_kyc_screen_placeholder.dart:195` | `Icons.face_outlined` | `WorkinIcons.usuario` |
| `lib/core/router/_kyc_screen_placeholder.dart:209` | `Icons.hourglass_top_rounded` | `WorkinIcons.ampulheta` |
| `lib/core/router/_kyc_screen_placeholder.dart:216` | `Icons.verified_user_rounded` | `WorkinIcons.escudo` |
| `lib/core/router/_kyc_screen_placeholder.dart:240` | `Icons.error_outline` | `WorkinIcons.erro` |
| `lib/core/router/_kyc_screen_placeholder.dart:245` | `Icons.refresh` | `WorkinIcons.atualizar` |
| `lib/core/router/_kyc_screen_placeholder.dart:265` | `Icons.verified_user_rounded` | `WorkinIcons.escudo` |
| `lib/core/router/_kyc_screen_placeholder.dart:266` | `Icons.hourglass_top_rounded` | `WorkinIcons.ampulheta` |
| `lib/core/router/_kyc_screen_placeholder.dart:267` | `Icons.gpp_bad_rounded` | `WorkinIcons.escudoAlerta` |
| `lib/core/router/_kyc_screen_placeholder.dart:268` | `Icons.shield_outlined` | `WorkinIcons.escudo` |
| `lib/core/router/_kyc_screen_placeholder.dart:439` | `Icons.check_circle_rounded` | `WorkinIcons.check` |
| `lib/core/router/_kyc_screen_placeholder.dart:439` | `Icons.upload_outlined` | `WorkinIcons.upload` |
| `lib/core/widgets/app_shell.dart:111` | `Icons.home_outlined` | `WorkinIcons.casa` |
| `lib/core/widgets/app_shell.dart:111` | `Icons.home_rounded` | `WorkinIcons.casa` |
| `lib/core/widgets/app_shell.dart:112` | `Icons.list_alt_outlined` | `WorkinIcons.prancheta` |
| `lib/core/widgets/app_shell.dart:112` | `Icons.list_alt_rounded` | `WorkinIcons.prancheta` |
| `lib/core/widgets/app_shell.dart:113` | `Icons.receipt_long_outlined` | `WorkinIcons.recibo` |
| `lib/core/widgets/app_shell.dart:113` | `Icons.receipt_long_rounded` | `WorkinIcons.recibo` |
| `lib/core/widgets/app_shell.dart:115` | `Icons.chat_bubble_outline_rounded` | `WorkinIcons.chat` |
| `lib/core/widgets/app_shell.dart:116` | `Icons.chat_bubble_rounded` | `WorkinIcons.chat` |
| `lib/core/widgets/app_shell.dart:119` | `Icons.person_outline_rounded` | `WorkinIcons.usuario` |
| `lib/core/widgets/app_shell.dart:119` | `Icons.person_rounded` | `WorkinIcons.usuario` |
| `lib/core/widgets/app_shell.dart:123` | `Icons.home_outlined` | `WorkinIcons.casa` |
| `lib/core/widgets/app_shell.dart:123` | `Icons.home_rounded` | `WorkinIcons.casa` |
| `lib/core/widgets/app_shell.dart:124` | `Icons.list_alt_outlined` | `WorkinIcons.prancheta` |
| `lib/core/widgets/app_shell.dart:124` | `Icons.list_alt_rounded` | `WorkinIcons.prancheta` |
| `lib/core/widgets/app_shell.dart:126` | `Icons.receipt_long_outlined` | `WorkinIcons.recibo` |
| `lib/core/widgets/app_shell.dart:127` | `Icons.receipt_long_rounded` | `WorkinIcons.recibo` |
| `lib/core/widgets/app_shell.dart:131` | `Icons.chat_bubble_outline_rounded` | `WorkinIcons.chat` |
| `lib/core/widgets/app_shell.dart:132` | `Icons.chat_bubble_rounded` | `WorkinIcons.chat` |
| `lib/core/widgets/app_shell.dart:135` | `Icons.person_outline_rounded` | `WorkinIcons.usuario` |
| `lib/core/widgets/app_shell.dart:135` | `Icons.person_rounded` | `WorkinIcons.usuario` |
| `lib/core/widgets/app_text_field.dart:136` | `Icons.visibility_off_outlined` | `WorkinIcons.ocultar` |
| `lib/core/widgets/app_text_field.dart:137` | `Icons.visibility_outlined` | `WorkinIcons.mostrar` |
| `lib/core/widgets/empty_state.dart:68` | `Icons.search_rounded` | `WorkinIcons.buscar` |
| `lib/core/widgets/empty_state.dart:105` | `Icons.inbox_rounded` | `WorkinIcons.propostas` |
| `lib/core/widgets/empty_state.dart:106` | `Icons.chat_bubble_rounded` | `WorkinIcons.chat` |
| `lib/core/widgets/empty_state.dart:107` | `Icons.notifications_rounded` | `WorkinIcons.sino` |
| `lib/core/widgets/empty_state.dart:108` | `Icons.description_rounded` | `WorkinIcons.documento` |
| `lib/core/widgets/empty_state.dart:109` | `Icons.receipt_long_rounded` | `WorkinIcons.recibo` |
| `lib/core/widgets/empty_state.dart:171` | `Icons.search_rounded` | `WorkinIcons.buscar` |
| `lib/core/widgets/error_state.dart:158` | `Icons.refresh_rounded` | `WorkinIcons.atualizar` |
| `lib/core/widgets/error_state.dart:219` | `Icons.smartphone_rounded` | `WorkinIcons.celular` |
| `lib/core/widgets/error_state.dart:238` | `Icons.close_rounded` | `WorkinIcons.fechar` |
| `lib/core/widgets/error_state.dart:252` | `Icons.bolt_rounded` | `WorkinIcons.raio` |
| `lib/core/widgets/error_state.dart:266` | `Icons.bolt_rounded` | `WorkinIcons.raio` |
| `lib/core/widgets/home_notice.dart:21` | `Icons.chevron_right_rounded` | `WorkinIcons.chevronDireita` |
| `lib/core/widgets/imagem_rede.dart:94` | `Icons.image_outlined` | `WorkinIcons.imagem` |
| `lib/core/widgets/imagem_rede.dart:109` | `Icons.broken_image_outlined` | `WorkinIcons.imagemQuebrada` |
| `lib/core/widgets/onboarding_progress.dart:32` | `Icons.emoji_events_outlined` | `WorkinIcons.trofeu` |
| `lib/core/widgets/option_filter_sheet.dart:24` | `Icons.tune_rounded` | `WorkinIcons.filtros` |
| `lib/core/widgets/skeleton.dart:114` | `Icons.search_rounded` | `WorkinIcons.buscar` |
| `lib/core/widgets/star_rating.dart:28` | `Icons.star_rounded` | `WorkinIcons.estrelaCheia` |
| `lib/core/widgets/star_rating.dart:34` | `Icons.star_half_rounded` | `WorkinIcons.estrelaMeia` |
| `lib/core/widgets/star_rating.dart:40` | `Icons.star_outline_rounded` | `WorkinIcons.estrelaVazia` |
| `lib/core/widgets/success_animation.dart:99` | `Icons.arrow_back_ios_new_rounded` | `WorkinIcons.voltar` |
| `lib/core/widgets/success_animation.dart:128` | `Icons.check_rounded` | `WorkinIcons.confirmar` |
| `lib/core/widgets/voice_input_button.dart:134` | `Icons.mic_rounded` | `WorkinIcons.microfone` |
| `lib/features/auth/screens/forgot_password_screen.dart:249` | `Icons.arrow_back_ios_new_rounded` | `WorkinIcons.voltar` |
| `lib/features/auth/screens/forgot_password_screen.dart:354` | `Icons.mail_outline_rounded` | `WorkinIcons.email` |
| `lib/features/auth/screens/forgot_password_screen.dart:395` | `Icons.mail_outline_rounded` | `WorkinIcons.email` |
| `lib/features/auth/screens/forgot_password_screen.dart:430` | `Icons.lock_outline_rounded` | `WorkinIcons.cadeado` |
| `lib/features/auth/screens/forgot_password_screen.dart:460` | `Icons.pin_outlined` | `WorkinIcons.codigo` |
| `lib/features/auth/screens/forgot_password_screen.dart:588` | `Icons.lock_reset_rounded` | `WorkinIcons.redefinirSenha` |
| `lib/features/auth/screens/forgot_password_screen.dart:630` | `Icons.lock_outline_rounded` | `WorkinIcons.cadeado` |
| `lib/features/auth/screens/forgot_password_screen.dart:638` | `Icons.visibility_off_outlined` | `WorkinIcons.ocultar` |
| `lib/features/auth/screens/forgot_password_screen.dart:639` | `Icons.visibility_outlined` | `WorkinIcons.mostrar` |
| `lib/features/auth/screens/forgot_password_screen.dart:687` | `Icons.lock_outline_rounded` | `WorkinIcons.cadeado` |
| `lib/features/auth/screens/forgot_password_screen.dart:696` | `Icons.visibility_off_outlined` | `WorkinIcons.ocultar` |
| `lib/features/auth/screens/forgot_password_screen.dart:697` | `Icons.visibility_outlined` | `WorkinIcons.mostrar` |
| `lib/features/auth/screens/login_screen.dart:181` | `Icons.email_outlined` | `WorkinIcons.email` |
| `lib/features/auth/screens/login_screen.dart:204` | `Icons.lock_outline` | `WorkinIcons.cadeado` |
| `lib/features/auth/screens/login_screen.dart:254` | `Icons.g_mobiledata_rounded` | `(exceção — manter)` |
| `lib/features/auth/screens/register_screen.dart:279` | `Icons.verified_rounded` | `WorkinIcons.seloVerificado` |
| `lib/features/auth/screens/register_screen.dart:459` | `Icons.check_circle_rounded` | `WorkinIcons.check` |
| `lib/features/auth/screens/register_screen.dart:459` | `Icons.cancel_rounded` | `WorkinIcons.cancelado` |
| `lib/features/auth/screens/register_screen.dart:494` | `Icons.search_rounded` | `WorkinIcons.buscar` |
| `lib/features/auth/screens/register_screen.dart:504` | `Icons.handyman_rounded` | `WorkinIcons.reparos` |
| `lib/features/auth/screens/role_selection_screen.dart:67` | `Icons.arrow_back_ios_new_rounded` | `WorkinIcons.voltar` |
| `lib/features/auth/screens/role_selection_screen.dart:108` | `Icons.search_rounded` | `WorkinIcons.buscar` |
| `lib/features/auth/screens/role_selection_screen.dart:119` | `Icons.handyman_rounded` | `WorkinIcons.reparos` |
| `lib/features/auth/screens/verify_email_screen.dart:154` | `Icons.arrow_back_ios_new_rounded` | `WorkinIcons.voltar` |
| `lib/features/auth/screens/verify_email_screen.dart:180` | `Icons.mark_email_read_outlined` | `WorkinIcons.emailLido` |
| `lib/features/home/screens/client_home_screen.dart:297` | `Icons.location_on_outlined` | `WorkinIcons.localizacao` |
| `lib/features/home/screens/client_home_screen.dart:317` | `Icons.keyboard_arrow_down_rounded` | `WorkinIcons.chevronBaixo` |
| `lib/features/home/screens/client_home_screen.dart:356` | `Icons.tune_rounded` | `WorkinIcons.filtros` |
| `lib/features/home/screens/client_home_screen.dart:396` | `Icons.event_available_outlined` | `WorkinIcons.agendaConfirmada` |
| `lib/features/home/screens/client_home_screen.dart:405` | `Icons.mark_email_unread_outlined` | `WorkinIcons.emailNovo` |
| `lib/features/home/screens/client_home_screen.dart:412` | `Icons.refresh` | `WorkinIcons.atualizar` |
| `lib/features/home/screens/client_home_screen.dart:452` | `Icons.refresh` | `WorkinIcons.atualizar` |
| `lib/features/home/screens/client_home_screen.dart:464` | `Icons.search` | `WorkinIcons.buscar` |
| `lib/features/home/screens/client_home_screen.dart:538` | `Icons.auto_awesome_rounded` | `WorkinIcons.ia` |
| `lib/features/home/screens/client_home_screen.dart:576` | `Icons.arrow_forward_rounded` | `WorkinIcons.avancar` |
| `lib/features/home/screens/client_home_screen.dart:636` | `Icons.auto_awesome_rounded` | `WorkinIcons.ia` |
| `lib/features/home/screens/client_home_screen.dart:653` | `Icons.close_rounded` | `WorkinIcons.fechar` |
| `lib/features/home/screens/client_home_screen.dart:838` | `Icons.arrow_forward_rounded` | `WorkinIcons.avancar` |
| `lib/features/home/screens/client_home_screen.dart:916` | `Icons.arrow_forward_rounded` | `WorkinIcons.avancar` |
| `lib/features/home/screens/client_home_screen.dart:1100` | `Icons.electrical_services_rounded` | `WorkinIcons.eletricista` |
| `lib/features/home/screens/client_home_screen.dart:1102` | `Icons.plumbing_rounded` | `WorkinIcons.encanador` |
| `lib/features/home/screens/client_home_screen.dart:1104` | `Icons.cleaning_services_rounded` | `WorkinIcons.limpeza` |
| `lib/features/home/screens/client_home_screen.dart:1105` | `Icons.format_paint_rounded` | `WorkinIcons.pintor` |
| `lib/features/home/screens/client_home_screen.dart:1107` | `Icons.chair_rounded` | `WorkinIcons.montador` |
| `lib/features/home/screens/client_home_screen.dart:1109` | `Icons.grass_rounded` | `WorkinIcons.jardineiro` |
| `lib/features/home/screens/client_home_screen.dart:1111` | `Icons.ac_unit_rounded` | `WorkinIcons.arCondicionado` |
| `lib/features/home/screens/client_home_screen.dart:1113` | `Icons.key_rounded` | `WorkinIcons.chaveiro` |
| `lib/features/home/screens/client_home_screen.dart:1114` | `Icons.computer_rounded` | `WorkinIcons.informatica` |
| `lib/features/home/screens/client_home_screen.dart:1115` | `Icons.pest_control_rounded` | `WorkinIcons.dedetizacao` |
| `lib/features/home/screens/client_home_screen.dart:1117` | `Icons.handyman_rounded` | `WorkinIcons.reparos` |
| `lib/features/home/screens/client_home_screen.dart:1119` | `Icons.home_repair_service_rounded` | `WorkinIcons.reparos` |
| `lib/features/home/screens/client_home_screen.dart:1140` | `Icons.workspace_premium_outlined` | `WorkinIcons.premio` |
| `lib/features/home/screens/client_home_screen.dart:1196` | `Icons.workspace_premium_outlined` | `WorkinIcons.premio` |
| `lib/features/home/screens/client_home_screen.dart:1224` | `Icons.arrow_forward_rounded` | `WorkinIcons.avancar` |
| `lib/features/home/screens/map_screen.dart:323` | `Icons.location_on` | `WorkinIcons.localizacao` |
| `lib/features/home/screens/map_screen.dart:363` | `Icons.my_location_rounded` | `WorkinIcons.minhaLocalizacao` |
| `lib/features/home/screens/provider_home_screen.dart:199` | `Icons.refresh_rounded` | `WorkinIcons.atualizar` |
| `lib/features/home/screens/provider_home_screen.dart:244` | `Icons.inbox_outlined` | `WorkinIcons.propostas` |
| `lib/features/home/screens/provider_home_screen.dart:463` | `Icons.location_on_outlined` | `WorkinIcons.localizacao` |
| `lib/features/home/screens/provider_home_screen.dart:464` | `Icons.person_outline_rounded` | `WorkinIcons.usuario` |
| `lib/features/home/screens/provider_home_screen.dart:517` | `Icons.wifi_off_rounded` | `WorkinIcons.semConexao` |
| `lib/features/home/screens/provider_home_screen.dart:596` | `Icons.hourglass_top_rounded` | `WorkinIcons.ampulheta` |
| `lib/features/home/screens/provider_home_screen.dart:597` | `Icons.verified_user_outlined` | `WorkinIcons.escudo` || `lib/features/schedule/widgets/agenda_home_card.dart:185` | `Icons.refresh_rounded` | `WorkinIcons.atualizar` |

