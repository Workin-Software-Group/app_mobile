# Logo novo e barra de navegação — Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Trocar o logo antigo pelo novo (ícone do app, splash, login) e deixar a barra de navegação só com ícones em negrito, sem texto, mantendo a acessibilidade.

**Architecture:**
- Um script Python (`tool/logo/gerar_logo.py`, com Pillow) gera, a partir do arquivo do símbolo enviado pelo usuário, os PNGs transparentes do logo e os ícones do app. Os ícones nativos de Android e iOS são gerados pelo `flutter_launcher_icons`, que o projeto já tem.
- Os ícones em negrito saem do gerador de ícones existente, numa pasta `negrito/` com traço 4.
- A barra (`app_shell.dart`) deixa de desenhar o rótulo e ganha `Tooltip` e `Semantics`.

**Tech Stack:** Flutter 3.38, `flutter_svg`, `flutter_launcher_icons` ^0.14.3, Python 3 + Pillow.

**Spec:** `docs/superpowers/specs/2026-10-11-perfil-navegacao-logo-design.md` (seções 1 e 2)

## Global Constraints

- Worktree: `C:\Projetos\Workin\frontend\app_mobile\.claude\worktrees\workin-icons`, branch `feature/logo-e-navegacao` (já contém o commit da spec, `439eac6`, sobre `origin/develop` `e50383b`).
- Arquivo de origem do símbolo (enviado pelo usuário): `C:\Users\fabri\AppData\Local\Temp\claude\C--Projetos-Workin-LandingPage--claude-worktrees-landing-page-redesign-9ce1d1\eeec4148-32aa-4fc6-ae87-891a4d5bb930\images\14.jpg` (símbolo preto em fundo branco). É copiado para `tool/logo/origem/simbolo.jpg` e versionado.
- Nomes em português. Não editar SVG ou PNG gerados à mão; editar os scripts e regenerar.
- Falha e aviso pré-existentes: `test/register_screen_test.dart` › "formulário rejeita dados pessoais inseguros ou inválidos"; aviso do analisador em `lib/features/discovery/screens/provider_profile_screen.dart:619`.
- Commits terminam com `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>`.

## Review Focus

- **Ícone adaptativo do Android cortado** (launchers com máscara circular): o símbolo precisa caber na área segura de 66%. Coberto na Task 1: o teste mede a caixa do conteúdo do foreground (no máximo 66% do lado).
- **Logo branco no splash escuro e logo preto no login claro:** se trocados, o logo some no fundo. Coberto na Task 2: testes procuram o `AssetImage` exato em cada tela.
- **Leitor de tela na barra sem texto:** cada aba precisa ser anunciada com nome e estado. Coberto na Task 4 (`bySemanticsLabel` e `selected`).
- **Toque longo na aba** mostra o nome (tooltip). Coberto na Task 4 (`find.byTooltip`).
- **Referência esquecida ao logo antigo** (asset removido → erro em tempo de execução): coberto na Task 2, com a varredura de `lib/`, e no teste de assets.

---

### Task 1: Assets do logo e script gerador

**Files:**
- Create: `tool/logo/origem/simbolo.jpg` (cópia do arquivo do usuário)
- Create: `tool/logo/gerar_logo.py`
- Create (gerados): `assets/images/logo_simbolo.png`, `assets/images/logo_simbolo_branco.png`, `assets/icon/app_icon_foreground.png`
- Modify (gerado): `assets/icon/app_icon.png`
- Test: `test/core/logo_assets_test.dart`

**Interfaces:**
- Produces: os 4 PNGs acima, usados pelas Tasks 2 (telas e launcher icons).

- [ ] **Step 1: Escrever o teste**

```dart
// test/core/logo_assets_test.dart
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';

/// Lê largura, altura e tipo de cor do cabeçalho IHDR de um PNG.
({int w, int h, int tipo}) _png(String path) {
  final b = File(path).readAsBytesSync();
  final d = ByteData.sublistView(b);
  expect(b.sublist(1, 4), 'PNG'.codeUnits, reason: path);
  return (w: d.getUint32(16), h: d.getUint32(20), tipo: b[25]);
}

void main() {
  test('logo do login e do splash: 512x512 com transparência', () {
    for (final p in [
      'assets/images/logo_simbolo.png',
      'assets/images/logo_simbolo_branco.png',
    ]) {
      final i = _png(p);
      expect((i.w, i.h), (512, 512), reason: p);
      expect(i.tipo, 6, reason: '$p deve ser RGBA'); // 6 = truecolor + alpha
    }
  });

  test('ícone do app: 1024x1024 sem transparência (iOS exige)', () {
    final i = _png('assets/icon/app_icon.png');
    expect((i.w, i.h), (1024, 1024));
    expect(i.tipo, 2); // 2 = truecolor, sem alpha
  });

  test('foreground adaptativo: 1024x1024 com transparência', () {
    final i = _png('assets/icon/app_icon_foreground.png');
    expect((i.w, i.h), (1024, 1024));
    expect(i.tipo, 6);
  });

  test('foreground cabe na área segura de 66% do ícone adaptativo', () {
    final r = Process.runSync('python', [
      '-I',
      '-c',
      "from PIL import Image;"
          "b=Image.open('assets/icon/app_icon_foreground.png').getchannel('A').getbbox();"
          "print(max(b[2]-b[0], b[3]-b[1]))",
    ]);
    expect(r.exitCode, 0, reason: '${r.stderr}');
    final lado = int.parse((r.stdout as String).trim());
    expect(lado, lessThanOrEqualTo((1024 * 0.66).floor()));
  });
}
```

- [ ] **Step 2: Rodar e ver falhar**

Run: `flutter test test/core/logo_assets_test.dart`
Expected: FAIL com `PathNotFoundException` em `assets/images/logo_simbolo.png`.

- [ ] **Step 3: Copiar a origem e criar o script**

```bash
mkdir -p tool/logo/origem
cp "C:/Users/fabri/AppData/Local/Temp/claude/C--Projetos-Workin-LandingPage--claude-worktrees-landing-page-redesign-9ce1d1/eeec4148-32aa-4fc6-ae87-891a4d5bb930/images/14.jpg" tool/logo/origem/simbolo.jpg
```

```python
# tool/logo/gerar_logo.py
"""Gera os PNGs do logo Workin a partir do símbolo (traço preto em fundo branco).

Uso (na raiz do app): python -I tool/logo/gerar_logo.py
Saídas:
  assets/images/logo_simbolo.png         símbolo preto, transparente, 512px (login)
  assets/images/logo_simbolo_branco.png  símbolo branco, transparente, 512px (splash)
  assets/icon/app_icon.png               símbolo em fundo branco, 1024px, sem alpha (iOS/legado)
  assets/icon/app_icon_foreground.png    símbolo transparente na área segura (Android adaptativo)
Depois: dart run flutter_launcher_icons
"""
from pathlib import Path

from PIL import Image, ImageOps

ORIGEM = Path("tool/logo/origem/simbolo.jpg")
PRETO = (17, 17, 17)
BRANCO = (255, 255, 255)


def mascara(origem: Path) -> Image.Image:
    """Alpha a partir da luminância (traço escuro = opaco), recortado e quadrado."""
    cinza = Image.open(origem).convert("L")
    alpha = ImageOps.invert(cinza).point(
        lambda v: 0 if v < 40 else min(255, int((v - 40) * 255 / 180))
    )
    alpha = alpha.crop(alpha.getbbox())
    w, h = alpha.size
    lado = max(w, h)
    quadrado = Image.new("L", (lado, lado), 0)
    quadrado.paste(alpha, ((lado - w) // 2, (lado - h) // 2))
    return quadrado


def pintar(alpha: Image.Image, cor: tuple, lado: int, margem: float = 0.0) -> Image.Image:
    """Símbolo na cor dada, centralizado em lado×lado transparente, com margem (fração)."""
    interno = round(lado * (1 - 2 * margem))
    camada = Image.new("RGBA", (interno, interno), cor + (255,))
    camada.putalpha(alpha.resize((interno, interno), Image.LANCZOS))
    imagem = Image.new("RGBA", (lado, lado), cor + (0,))
    deslocamento = (lado - interno) // 2
    imagem.alpha_composite(camada, (deslocamento, deslocamento))
    return imagem


def main() -> None:
    alpha = mascara(ORIGEM)
    pintar(alpha, PRETO, 512, 0.04).save("assets/images/logo_simbolo.png", optimize=True)
    pintar(alpha, BRANCO, 512, 0.04).save("assets/images/logo_simbolo_branco.png", optimize=True)

    icone = Image.new("RGBA", (1024, 1024), BRANCO + (255,))
    icone.alpha_composite(pintar(alpha, PRETO, 1024, 0.22))
    icone.convert("RGB").save("assets/icon/app_icon.png", optimize=True)

    # 0.19 de margem → conteúdo em 62% do lado, dentro da área segura de 66%.
    pintar(alpha, PRETO, 1024, 0.19).save("assets/icon/app_icon_foreground.png", optimize=True)
    print("logo gerado")


if __name__ == "__main__":
    main()
```

- [ ] **Step 4: Gerar**

Run: `python -I tool/logo/gerar_logo.py`
Expected: `logo gerado`

- [ ] **Step 5: Rodar e ver passar**

Run: `flutter test test/core/logo_assets_test.dart`
Expected: PASS (4 testes).

- [ ] **Step 6: Conferir visualmente**

Abrir os 4 PNGs com a ferramenta de leitura de imagem. O símbolo deve estar inteiro, sem borda cinza do JPG e centralizado; o branco deve ser branco puro.

- [ ] **Step 7: Commit**

```bash
git add tool/logo assets/images/logo_simbolo.png assets/images/logo_simbolo_branco.png assets/icon test/core/logo_assets_test.dart
git commit -m "feat(logo): assets do logo novo e script gerador

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>"
```

---

### Task 2: Logo nas telas, ícone nativo do app e remoção do logo antigo

**Files:**
- Modify: `lib/features/auth/screens/splash_screen.dart:85-89`, `lib/features/auth/screens/login_screen.dart:137-141`
- Modify: `pubspec.yaml` (seção `flutter_launcher_icons`)
- Modify (gerados): `android/app/src/main/res/mipmap-*/*`, `android/app/src/main/res/values/colors.xml` (se o gerador criar), `ios/Runner/Assets.xcassets/AppIcon.appiconset/*`
- Delete: `assets/images/workin_logo.png`, `assets/images/Workin_logo22.png`
- Test: `test/features/auth/logo_telas_test.dart`

**Interfaces:**
- Consumes: `assets/images/logo_simbolo*.png`, `assets/icon/app_icon*.png` (Task 1).

- [ ] **Step 1: Escrever o teste**

```dart
// test/features/auth/logo_telas_test.dart
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

String _ler(String p) => File(p).readAsStringSync();

void main() {
  test('splash (fundo escuro) usa o símbolo branco', () {
    expect(
      _ler('lib/features/auth/screens/splash_screen.dart'),
      contains("'assets/images/logo_simbolo_branco.png'"),
    );
  });

  test('login (fundo claro) usa o símbolo preto', () {
    final s = _ler('lib/features/auth/screens/login_screen.dart');
    expect(s, contains("'assets/images/logo_simbolo.png'"));
    expect(s, isNot(contains('logo_simbolo_branco')));
  });

  test('nenhuma referência ao logo antigo em lib/', () {
    final antigos = Directory('lib')
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('.dart'))
        .where((f) {
          final s = f.readAsStringSync();
          return s.contains('workin_logo') || s.contains('Workin_logo22');
        })
        .map((f) => f.path)
        .toList();
    expect(antigos, isEmpty);
  });

  test('arquivos do logo antigo foram removidos', () {
    expect(File('assets/images/workin_logo.png').existsSync(), isFalse);
    expect(File('assets/images/Workin_logo22.png').existsSync(), isFalse);
  });
}
```

Nota: a varredura de `lib/` é o teste que importa para o usuário (asset removido = erro em tempo de execução). Os dois primeiros testes leem o fonte porque o splash navega depois de 1,2s e o login depende de providers; montar as telas só para achar o `AssetImage` seria frágil.

- [ ] **Step 2: Rodar e ver falhar**

Run: `flutter test test/features/auth/logo_telas_test.dart`
Expected: FAIL nos 4 testes.

- [ ] **Step 3: Trocar nas telas**

Em `splash_screen.dart`, trocar `'assets/images/workin_logo.png',` (dentro do `Image.asset`) por `'assets/images/logo_simbolo_branco.png',`.
Em `login_screen.dart`, trocar `'assets/images/workin_logo.png',` por `'assets/images/logo_simbolo.png',`.

- [ ] **Step 4: Remover os arquivos antigos**

```bash
git rm assets/images/workin_logo.png assets/images/Workin_logo22.png
```

- [ ] **Step 5: Rodar e ver passar**

Run: `flutter test test/features/auth/logo_telas_test.dart`
Expected: PASS (4 testes).

- [ ] **Step 6: Configurar e gerar os ícones nativos**

Em `pubspec.yaml`, a seção fica:

```yaml
flutter_launcher_icons:
  android: true
  ios: true
  image_path: "assets/icon/app_icon.png"
  adaptive_icon_background: "#FFFFFF"
  adaptive_icon_foreground: "assets/icon/app_icon_foreground.png"
  min_sdk_android: 21
  remove_alpha_ios: true
```

Run: `dart run flutter_launcher_icons`
Expected: termina sem erro. `git status` mostra arquivos alterados ou novos em `android/app/src/main/res/mipmap-*` (incluindo `mipmap-anydpi-v26/ic_launcher.xml`) e em `ios/Runner/Assets.xcassets/AppIcon.appiconset/`.

- [ ] **Step 7: Conferir um ícone gerado**

Abrir `android/app/src/main/res/mipmap-xxxhdpi/ic_launcher.png` e `ios/Runner/Assets.xcassets/AppIcon.appiconset/Icon-App-1024x1024@1x.png` com a ferramenta de leitura de imagem. Os dois devem ter o símbolo novo em fundo branco.

- [ ] **Step 8: Analisar, testar e commitar**

Run: `flutter analyze && flutter test test/features/auth test/core`
Expected: só o aviso pré-existente; testes PASS.

```bash
git add -A lib/features/auth pubspec.yaml android/app/src/main/res ios/Runner/Assets.xcassets test/features/auth/logo_telas_test.dart
git commit -m "feat(logo): logo novo no splash, login e ícone do app

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>"
```

---

### Task 3: Ícones em negrito para a barra

**Files:**
- Modify: `tool/icones/gerar_icones.py`
- Create (gerados): `assets/icons/negrito/{casa,prancheta,recibo,chat,usuario}.svg`
- Modify: `pubspec.yaml` (assets), `lib/core/widgets/workin_icon.dart` (enum), `test/core/widgets/workin_icon_assets_test.dart`

**Interfaces:**
- Produces: `WorkinIcons.casaNegrito`, `.pranchetaNegrito`, `.reciboNegrito`, `.chatNegrito`, `.usuarioNegrito` (paths `negrito/<nome>`).

- [ ] **Step 1: Escrever o teste**

No fim de `main()` em `test/core/widgets/workin_icon_assets_test.dart`:

```dart
  test('negrito: os 5 ícones da barra com traço 4', () {
    final nomes = svgs('negrito').map((f) => f.uri.pathSegments.last).toSet();
    expect(nomes, {
      'casa.svg',
      'prancheta.svg',
      'recibo.svg',
      'chat.svg',
      'usuario.svg',
    });
    for (final f in svgs('negrito')) {
      final s = f.readAsStringSync();
      expect(s, contains('stroke-width="4"'), reason: f.path);
      expect(s, isNot(contains('#D98CF0')), reason: f.path);
    }
  });
```

- [ ] **Step 2: Rodar e ver falhar**

Run: `flutter test test/core/widgets/workin_icon_assets_test.dart`
Expected: FAIL com `PathNotFoundException` em `assets/icons/negrito`.

- [ ] **Step 3: Gerar as variantes no script**

Em `tool/icones/gerar_icones.py`, logo abaixo de `STROKE_LINHA = 3.5`:

```python
STROKE_NEGRITO = 4
NEGRITO = ["casa", "prancheta", "recibo", "chat", "usuario"]  # barra de navegação
```

Em `main()`, depois do laço que escreve os ilustrados (`ilustrados` já está calculado), adicionar:

```python
    (dest / "negrito").mkdir(parents=True, exist_ok=True)
    for name in NEGRITO:
        (dest / "negrito" / f"{name}.svg").write_text(
            svg(sem_mancha(ilustrados[name]), STROKE_NEGRITO), encoding="utf-8"
        )
```

e trocar o `print` final por `print(f"{len(ilustrados)} ilustrados, {len(LINHA)} linha, {len(NEGRITO)} negrito")`.

Run: `python -I tool/icones/gerar_icones.py "C:/Projetos/Workin/LandingPage/.claude/worktrees/landing-page-redesign-9ce1d1/components" assets/icons`
Expected: `64 ilustrados, 32 linha, 5 negrito`, e `git status` sem mudança em `ilustrados/` nem `linha/`.

- [ ] **Step 4: Assets e enum**

Em `pubspec.yaml`, depois de `- assets/icons/linha/`, adicionar `    - assets/icons/negrito/`.

Em `enum WorkinIcons`, antes do `;` final (depois de `voltar('linha/voltar')`, trocando o `;` dele por `,`):

```dart

  // ── Negrito (só barra de navegação) ───────────────────────────────────────
  casaNegrito('negrito/casa'),
  chatNegrito('negrito/chat'),
  pranchetaNegrito('negrito/prancheta'),
  reciboNegrito('negrito/recibo'),
  usuarioNegrito('negrito/usuario');
```

- [ ] **Step 5: Rodar e ver passar**

Run: `flutter test test/core/widgets test/core/debug`
Expected: PASS, incluindo "todo ícone do enum tem asset empacotado" e a galeria, agora com 101 ícones.

- [ ] **Step 6: Commit**

```bash
git add tool/icones/gerar_icones.py assets/icons/negrito pubspec.yaml lib/core/widgets/workin_icon.dart test/core/widgets/workin_icon_assets_test.dart
git commit -m "feat(icones): variantes em negrito para a barra de navegação

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>"
```

---

### Task 4: Barra de navegação só com ícones

**Files:**
- Modify: `lib/core/widgets/app_shell.dart` (`_clientItems`, `_providerItems`, `_NavButtonState.build`)
- Test: `test/core/widgets/app_shell_test.dart`

**Interfaces:**
- Consumes: `WorkinIcons.*Negrito` (Task 3).

- [ ] **Step 1: Escrever o teste**

```dart
// test/core/widgets/app_shell_test.dart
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
        tooltip: 'Home',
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
        tooltip: 'Chat',
      ),
    );
    handle.dispose();
  });

  testWidgets('ícones em negrito; ativo roxo e inativos cinza', (
    tester,
  ) async {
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
}
```

Nota: se `matchesSemantics` falhar só por flags extras (por exemplo `hasEnabledState` ou `isFocusable`, que o `InkWell` adiciona), incluir essas flags no matcher com o valor observado e registrar no ledger. O que importa é `label`, `isSelected` e `tooltip`.

- [ ] **Step 2: Rodar e ver falhar**

Run: `flutter test test/core/widgets/app_shell_test.dart`
Expected: FAIL. `find.text('Home')` encontra 1 widget, não há tooltip e os ícones não são as variantes em negrito.

- [ ] **Step 3: Implementar**

Em `app_shell.dart`, nos dois mapas de itens, trocar `WorkinIcons.casa` → `WorkinIcons.casaNegrito`, `prancheta` → `pranchetaNegrito`, `recibo` → `reciboNegrito`, `chat` → `chatNegrito` e `usuario` → `usuarioNegrito`.

Em `_NavButtonState.build`, trocar a cor do inativo:

```dart
    final color = widget.selected ? AppColors.primary : AppColors.textSecondary;
```

Envolver o `Padding` que o `build` retorna:

```dart
    return Semantics(
      label: widget.item.label,
      button: true,
      selected: widget.selected,
      excludeSemantics: true,
      onTap: widget.onTap,
      child: Tooltip(
        message: widget.item.label,
        child: Padding(
          // ... (conteúdo atual do Padding, sem mudanças além do Column abaixo)
        ),
      ),
    );
```

Trocar o `Column` que hoje tem o `AnimatedSwitcher`, o `SizedBox(height: 2)` e o `AnimatedDefaultTextStyle` por um `Center` só com o ícone:

```dart
            child: Center(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 180),
                child: WorkinIcon(
                  widget.item.icon,
                  key: ValueKey(widget.selected),
                  size: 26,
                  color: color,
                ),
              ),
            ),
```

Como a semântica fica no `Semantics` externo com `excludeSemantics: true`, o tooltip precisa estar declarado nele. Se o teste acusar `tooltip` ausente, adicionar `tooltip: widget.item.label` ao `Semantics`.

- [ ] **Step 4: Rodar e ver passar**

Run: `flutter test test/core/widgets/app_shell_test.dart`
Expected: PASS (4 testes).

- [ ] **Step 5: Análise e suíte**

Run: `flutter analyze && flutter test`
Expected: só o aviso e a falha pré-existentes.

- [ ] **Step 6: Commit**

```bash
git add lib/core/widgets/app_shell.dart test/core/widgets/app_shell_test.dart
git commit -m "feat(navegacao): barra só com ícones em negrito, com tooltip e semântica

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>"
```

---

### Task 5: Conferência visual e PR

- [ ] **Step 1: Renderizar**

Com um teste temporário **não commitado** (padrão das fases anteriores: fonte `C:/Windows/Fonts/segoeui.ttf` via `FontLoader`, `matchesGoldenFile` + `--update-goldens`), renderizar em 390×844:
- splash;
- login;
- shell do cliente (estado vazio);
- shell do prestador.

Também juntar os PNGs do logo e do ícone do app numa imagem.

- [ ] **Step 2: Mostrar ao usuário e aguardar o ok**

Enviar as imagens. Ajustes pedidos viram commits `fix(...)`, sempre seguidos de `flutter analyze && flutter test`.

- [ ] **Step 3: Push e PR (com o ok)**

`git push -u origin feature/logo-e-navegacao`. Entregar o link `https://github.com/Workin-Software-Group/app_mobile/pull/new/feature/logo-e-navegacao` (base `develop`) e a descrição do PR pronta, terminando com `🤖 Generated with [Claude Code](https://claude.com/claude-code)`.
