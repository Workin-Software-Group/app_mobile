# Perfil redesenhado e confirmação de saída — Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Redesenhar a tela de Perfil no padrão de lista das referências (cabeçalho, card de próximo passo, lista de opções e rodapé com versão) e trocar a confirmação de saída por uma folha inferior reutilizável.

**Architecture:**
- Três peças testáveis isoladamente:
  1. uma função pura que calcula o próximo passo do perfil (`proximo_passo.dart`);
  2. widgets visuais públicos do Perfil (`perfil_widgets.dart`);
  3. a folha de confirmação genérica (`confirmacao_sheet.dart`).
- A `profile_screen.dart` mantém os mesmos providers e rotas e só troca o layout para usar essas peças.

**Tech Stack:** Flutter 3.38, Riverpod, go_router, `package_info_plus` (novo), `flutter_test`.

**Spec:** `docs/superpowers/specs/2026-10-11-perfil-navegacao-logo-design.md` (seções 3 e 4)

## Global Constraints

- Worktree: `C:\Projetos\Workin\frontend\app_mobile\.claude\worktrees\workin-icons`, branch `feature/perfil-redesign`, criada a partir do commit da spec `439eac6` (sobre `origin/develop` `e50383b`). Não depende do PR de logo e navegação.
- Todas as opções e rotas atuais do Perfil continuam: `/profile/edit`, `/profile/addresses`, `/profile/security`, `/provider/professional-profile`, `/onboarding/kyc`, `/client/requests`, `/client/schedule`, `/profile/reviews`, `/profile/platform-settings`, `/notifications` e o perfil público do prestador.
- Ícones só do conjunto Workin (`WorkinIcon`). Nenhum `Icons.*` novo em `profile_screen.dart`.
- Textos em português, como na spec.
- Falha e aviso pré-existentes: `test/register_screen_test.dart` › "formulário rejeita dados pessoais inseguros ou inválidos"; aviso em `lib/features/discovery/screens/provider_profile_screen.dart:619`.
- Commits terminam com `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>`.

## Review Focus

- **Perfil incompleto em mais de um ponto** (sem telefone **e** sem endereço): o card mostra o primeiro passo na ordem dados → endereço → KYC, com o percentual correto. Coberto na Task 2.
- **Prestador com tudo preenchido, mas KYC não aprovado:** o card continua aparecendo e leva ao KYC. Coberto na Task 2 (o `isVerificado` entra no percentual do prestador).
- **Fechar a folha de saída arrastando para baixo ou tocando fora:** não pode sair da conta. Coberto na Task 1 (fechar sem escolher → `false`).
- **Nome muito longo no cabeçalho ou subtítulo longo num item:** não pode estourar o layout. Coberto na Task 3 (`maxLines` + ellipsis, com teste de nome longo).
- **Versão indisponível** (`PackageInfo` falha): o rodapé some em vez de quebrar a tela. Coberto na Task 4.

---

### Task 1: Folha de confirmação reutilizável

**Files:**
- Create: `lib/core/widgets/confirmacao_sheet.dart`
- Test: `test/core/widgets/confirmacao_sheet_test.dart`

**Interfaces:**
- Produces: `Future<bool> mostrarConfirmacao(BuildContext context, {required String titulo, required String mensagem, String confirmar = 'Confirmar', String cancelar = 'Cancelar'})`

- [ ] **Step 1: Escrever o teste**

```dart
// test/core/widgets/confirmacao_sheet_test.dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:workin/core/widgets/confirmacao_sheet.dart';
import 'package:workin/core/widgets/workin_icon.dart';

Future<bool?> _abrir(WidgetTester tester) async {
  bool? resultado;
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: Builder(
          builder: (context) => TextButton(
            onPressed: () async {
              resultado = await mostrarConfirmacao(
                context,
                titulo: 'Tem certeza que deseja sair?',
                mensagem: 'Você vai precisar entrar novamente.',
              );
            },
            child: const Text('abrir'),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('abrir'));
  await tester.pumpAndSettle();
  return resultado;
}

void main() {
  testWidgets('mostra título, mensagem, X, Confirmar e Cancelar', (
    tester,
  ) async {
    await _abrir(tester);
    expect(find.text('Tem certeza que deseja sair?'), findsOneWidget);
    expect(find.text('Você vai precisar entrar novamente.'), findsOneWidget);
    expect(find.text('Confirmar'), findsOneWidget);
    expect(find.text('Cancelar'), findsOneWidget);
    expect(
      find.byWidgetPredicate(
        (w) => w is WorkinIcon && w.icon == WorkinIcons.fechar,
      ),
      findsOneWidget,
    );
  });

  Future<bool?> escolher(WidgetTester tester, Finder alvo) async {
    bool? resultado;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () async => resultado = await mostrarConfirmacao(
                context,
                titulo: 'T',
                mensagem: 'M',
              ),
              child: const Text('abrir'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('abrir'));
    await tester.pumpAndSettle();
    await tester.tap(alvo);
    await tester.pumpAndSettle();
    return resultado;
  }

  testWidgets('Confirmar retorna true', (tester) async {
    expect(await escolher(tester, find.text('Confirmar')), isTrue);
  });

  testWidgets('Cancelar retorna false', (tester) async {
    expect(await escolher(tester, find.text('Cancelar')), isFalse);
  });

  testWidgets('X retorna false', (tester) async {
    expect(await escolher(tester, find.byTooltip('Fechar')), isFalse);
  });

  testWidgets('tocar fora da folha retorna false', (tester) async {
    expect(await escolher(tester, find.byType(ModalBarrier).last), isFalse);
  });
}
```

- [ ] **Step 2: Rodar e ver falhar**

Run: `flutter test test/core/widgets/confirmacao_sheet_test.dart`
Expected: FAIL na compilação (arquivo não existe).

- [ ] **Step 3: Implementar**

```dart
// lib/core/widgets/confirmacao_sheet.dart
import 'package:flutter/material.dart';

import '../constants/app_colors.dart';
import 'workin_icon.dart';

/// Folha inferior de confirmação (padrão do app). Retorna `true` só quando o
/// usuário toca em [confirmar]; X, [cancelar], arrastar ou tocar fora → `false`.
Future<bool> mostrarConfirmacao(
  BuildContext context, {
  required String titulo,
  required String mensagem,
  String confirmar = 'Confirmar',
  String cancelar = 'Cancelar',
}) async {
  final resultado = await showModalBottomSheet<bool>(
    context: context,
    backgroundColor: Colors.white,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) => SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 12, 24, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            IconButton(
              tooltip: 'Fechar',
              padding: EdgeInsets.zero,
              alignment: Alignment.centerLeft,
              onPressed: () => Navigator.of(ctx).pop(false),
              icon: const WorkinIcon(
                WorkinIcons.fechar,
                size: 26,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 20),
            Text(
              titulo,
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
                height: 1.25,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              mensagem,
              style: const TextStyle(
                fontSize: 16,
                color: AppColors.textSecondary,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 28),
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton(
                onPressed: () => Navigator.of(ctx).pop(true),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  textStyle: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                child: Text(confirmar),
              ),
            ),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: TextButton(
                onPressed: () => Navigator.of(ctx).pop(false),
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.primary,
                  textStyle: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                child: Text(cancelar),
              ),
            ),
          ],
        ),
      ),
    ),
  );
  return resultado ?? false;
}
```

- [ ] **Step 4: Rodar e ver passar**

Run: `flutter test test/core/widgets/confirmacao_sheet_test.dart`
Expected: PASS (5 testes). Se "tocar fora" não achar a barreira certa, tocar em `const Offset(10, 10)` com `tester.tapAt` (topo da tela, fora da folha) e registrar no ledger.

- [ ] **Step 5: Commit**

```bash
git add lib/core/widgets/confirmacao_sheet.dart test/core/widgets/confirmacao_sheet_test.dart
git commit -m "feat(ui): folha de confirmação reutilizável

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>"
```

---

### Task 2: Próximo passo do perfil (função pura)

**Files:**
- Create: `lib/features/profile/utils/proximo_passo.dart`
- Test: `test/features/profile/proximo_passo_test.dart`

**Interfaces:**
- Produces:
  - `class ProximoPasso { final int percentual; final String texto; final String rota; final WorkinIcons icone; }`
  - `ProximoPasso? proximoPassoDoPerfil(UserModel user, {required bool isProvider, int? addressesCount})`

A regra de percentual é a mesma de `_UserCard._completion` (20 pontos cada: nome, e-mail, telefone, foto; e endereço (cliente) ou `isVerificado` (prestador)). A ordem do passo também vem de `_UserCard._nextRoute`. Ruling registrado: a spec previa um parâmetro `KycStatus`, mas a regra atual usa `user.isVerificado`, que já encerra o card do prestador só quando a verificação é concluída. O parâmetro foi dispensado.

- [ ] **Step 1: Escrever o teste**

```dart
// test/features/profile/proximo_passo_test.dart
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

  test('endereços ainda carregando (null) conta como sem endereço', () {
    final p = proximoPassoDoPerfil(_user(), isProvider: false)!;
    expect(p.rota, '/profile/addresses');
  });

  test('prestador não verificado → verificar identidade', () {
    final p = proximoPassoDoPerfil(
      _user(tipo: 'PRESTADOR'),
      isProvider: true,
    )!;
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
```

- [ ] **Step 2: Rodar e ver falhar**

Run: `flutter test test/features/profile/proximo_passo_test.dart`
Expected: FAIL na compilação (arquivo não existe).

- [ ] **Step 3: Implementar**

```dart
// lib/features/profile/utils/proximo_passo.dart
import '../../../core/widgets/workin_icon.dart';
import '../../auth/models/user_model.dart';

/// O que falta para o perfil ficar completo (card "próximo passo" do Perfil).
class ProximoPasso {
  const ProximoPasso({
    required this.percentual,
    required this.texto,
    required this.rota,
    required this.icone,
  });

  final int percentual;
  final String texto;
  final String rota;
  final WorkinIcons icone;
}

bool _vazio(String? s) => (s ?? '').trim().isEmpty;

/// Percentual: 20 pontos para nome, e-mail, telefone, foto e endereço
/// (cliente) ou verificação (prestador). `null` quando está tudo completo.
ProximoPasso? proximoPassoDoPerfil(
  UserModel user, {
  required bool isProvider,
  int? addressesCount,
}) {
  final temEndereco = (addressesCount ?? 0) > 0;
  var pontos = 0;
  if (!_vazio(user.nome)) pontos += 20;
  if (!_vazio(user.email)) pontos += 20;
  if (!_vazio(user.telefone)) pontos += 20;
  if (!_vazio(user.fotoPerfil)) pontos += 20;
  if (isProvider ? user.isVerificado : temEndereco) pontos += 20;
  if (pontos >= 100) return null;

  final semTelefone = _vazio(user.telefone);
  final semFoto = _vazio(user.fotoPerfil);
  if (semTelefone || semFoto) {
    return ProximoPasso(
      percentual: pontos,
      texto: semTelefone && semFoto
          ? 'Adicione seu telefone e foto'
          : semTelefone
          ? 'Adicione seu telefone'
          : 'Adicione sua foto',
      rota: '/profile/edit',
      icone: WorkinIcons.usuario,
    );
  }
  if (!isProvider && !temEndereco) {
    return ProximoPasso(
      percentual: pontos,
      texto: 'Cadastre um endereço',
      rota: '/profile/addresses',
      icone: WorkinIcons.localizacao,
    );
  }
  if (isProvider && !user.isVerificado) {
    return ProximoPasso(
      percentual: pontos,
      texto: 'Verifique sua identidade',
      rota: '/onboarding/kyc',
      icone: WorkinIcons.documentoVerificado,
    );
  }
  return ProximoPasso(
    percentual: pontos,
    texto: 'Complete seus dados',
    rota: '/profile/edit',
    icone: WorkinIcons.usuario,
  );
}
```

- [ ] **Step 4: Rodar e ver passar**

Run: `flutter test test/features/profile/proximo_passo_test.dart`
Expected: PASS (8 testes).

- [ ] **Step 5: Commit**

```bash
git add lib/features/profile/utils/proximo_passo.dart test/features/profile/proximo_passo_test.dart
git commit -m "feat(perfil): cálculo do próximo passo do perfil

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>"
```

---

### Task 3: Widgets visuais do Perfil

**Files:**
- Create: `lib/features/profile/widgets/perfil_widgets.dart`
- Test: `test/features/profile/perfil_widgets_test.dart`

**Interfaces:**
- Consumes: `ProximoPasso` (Task 2).
- Produces (públicos):
  - `CabecalhoPerfil({required String nome, required String tipoConta, String? fotoUrl, VoidCallback? onTap})`
  - `ProximoPassoCard({required ProximoPasso passo, required VoidCallback onTap})`
  - `RotuloSecao(String texto)`
  - `LinhaPerfil({required WorkinIcons icone, required String titulo, String? subtitulo, Widget? selo, Widget? trailing, bool mostrarSeta = true, VoidCallback? onTap})`
  - `SeloPerfil({required String texto, required Color cor})`

- [ ] **Step 1: Escrever o teste**

```dart
// test/features/profile/perfil_widgets_test.dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:workin/core/widgets/workin_icon.dart';
import 'package:workin/features/profile/utils/proximo_passo.dart';
import 'package:workin/features/profile/widgets/perfil_widgets.dart';

Widget _app(Widget w) => MaterialApp(
  home: Scaffold(body: SizedBox(width: 390, child: w)),
);

bool _temIcone(WidgetTester t, WorkinIcons i) => t
    .widgetList<WorkinIcon>(find.byType(WorkinIcon))
    .any((w) => w.icon == i);

void main() {
  testWidgets('cabeçalho mostra nome e tipo de conta e é tocável', (
    tester,
  ) async {
    var tocou = false;
    await tester.pumpWidget(
      _app(
        CabecalhoPerfil(
          nome: 'Fabricio Henrique Trova',
          tipoConta: 'Cliente',
          onTap: () => tocou = true,
        ),
      ),
    );
    expect(find.text('Fabricio Henrique Trova'), findsOneWidget);
    expect(find.text('Cliente'), findsOneWidget);
    await tester.tap(find.text('Cliente'));
    expect(tocou, isTrue);
  });

  testWidgets('nome muito longo não estoura o layout', (tester) async {
    await tester.pumpWidget(
      _app(
        CabecalhoPerfil(
          nome: 'Maria ' * 20,
          tipoConta: 'Prestador',
        ),
      ),
    );
    expect(tester.takeException(), isNull);
    final texto = tester.widget<Text>(find.textContaining('Maria'));
    expect(texto.maxLines, 2);
    expect(texto.overflow, TextOverflow.ellipsis);
  });

  testWidgets('card de próximo passo: percentual, texto, ação e progresso', (
    tester,
  ) async {
    var tocou = false;
    await tester.pumpWidget(
      _app(
        ProximoPassoCard(
          passo: const ProximoPasso(
            percentual: 60,
            texto: 'Cadastre um endereço',
            rota: '/profile/addresses',
            icone: WorkinIcons.localizacao,
          ),
          onTap: () => tocou = true,
        ),
      ),
    );
    expect(find.text('Perfil 60% completo'), findsOneWidget);
    expect(find.text('Cadastre um endereço'), findsOneWidget);
    expect(find.text('Completar'), findsOneWidget);
    expect(_temIcone(tester, WorkinIcons.localizacao), isTrue);
    final barra = tester.widget<LinearProgressIndicator>(
      find.byType(LinearProgressIndicator),
    );
    expect(barra.value, closeTo(0.6, 0.001));
    await tester.tap(find.text('Completar'));
    expect(tocou, isTrue);
  });

  testWidgets('linha: ícone, título, subtítulo, selo e seta', (tester) async {
    await tester.pumpWidget(
      _app(
        LinhaPerfil(
          icone: WorkinIcons.cadeado,
          titulo: 'Segurança & senha',
          subtitulo: 'Senha nunca foi alterada',
          selo: const SeloPerfil(texto: 'Verificado', cor: Colors.green),
          onTap: () {},
        ),
      ),
    );
    expect(find.text('Segurança & senha'), findsOneWidget);
    expect(find.text('Senha nunca foi alterada'), findsOneWidget);
    expect(find.text('Verificado'), findsOneWidget);
    expect(_temIcone(tester, WorkinIcons.cadeado), isTrue);
    expect(_temIcone(tester, WorkinIcons.chevronDireita), isTrue);
  });

  testWidgets('linha sem seta (Sair) e com trailing (interruptor)', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(
        Column(
          children: [
            LinhaPerfil(
              icone: WorkinIcons.sair,
              titulo: 'Sair',
              mostrarSeta: false,
              onTap: () {},
            ),
            LinhaPerfil(
              icone: WorkinIcons.sino,
              titulo: 'Notificações',
              trailing: Switch(value: true, onChanged: (_) {}),
            ),
          ],
        ),
      ),
    );
    expect(_temIcone(tester, WorkinIcons.chevronDireita), isFalse);
    expect(find.byType(Switch), findsOneWidget);
  });

  testWidgets('subtítulo longo fica em no máximo 2 linhas', (tester) async {
    await tester.pumpWidget(
      _app(
        LinhaPerfil(
          icone: WorkinIcons.agenda,
          titulo: 'Agenda',
          subtitulo: 'texto ' * 60,
          onTap: () {},
        ),
      ),
    );
    expect(tester.takeException(), isNull);
    final sub = tester.widget<Text>(find.textContaining('texto'));
    expect(sub.maxLines, 2);
  });
}
```

- [ ] **Step 2: Rodar e ver falhar**

Run: `flutter test test/features/profile/perfil_widgets_test.dart`
Expected: FAIL na compilação (arquivo não existe).

- [ ] **Step 3: Implementar**

```dart
// lib/features/profile/widgets/perfil_widgets.dart
import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/widgets/app_avatar.dart';
import '../../../core/widgets/workin_icon.dart';
import '../utils/proximo_passo.dart';

/// Foto, nome e tipo de conta no topo do Perfil.
class CabecalhoPerfil extends StatelessWidget {
  const CabecalhoPerfil({
    super.key,
    required this.nome,
    required this.tipoConta,
    this.fotoUrl,
    this.onTap,
  });

  final String nome;
  final String tipoConta;
  final String? fotoUrl;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(2),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.border),
              ),
              child: AppAvatar(name: nome, imageUrl: fotoUrl, radius: 36),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    nome,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                      height: 1.2,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    tipoConta,
                    style: const TextStyle(
                      fontSize: 14,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Card "Perfil N% completo" com o próximo passo e barra de progresso.
class ProximoPassoCard extends StatelessWidget {
  const ProximoPassoCard({super.key, required this.passo, required this.onTap});

  final ProximoPasso passo;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: AppColors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              Row(
                children: [
                  Container(
                    width: 56,
                    height: 56,
                    decoration: BoxDecoration(
                      color: AppColors.primaryLight,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Center(
                      child: WorkinIcon(
                        passo.icone,
                        size: 32,
                        color: AppColors.primary,
                        maskColor: AppColors.primaryLight,
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Perfil ${passo.percentual}% completo',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          passo.texto,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 14,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  const Text(
                    'Completar',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: AppColors.primary,
                    ),
                  ),
                  const WorkinIcon(
                    WorkinIcons.chevronDireita,
                    size: 16,
                    color: AppColors.primary,
                  ),
                ],
              ),
              const SizedBox(height: 14),
              ClipRRect(
                borderRadius: BorderRadius.circular(2),
                child: LinearProgressIndicator(
                  value: passo.percentual / 100,
                  minHeight: 4,
                  backgroundColor: AppColors.divider,
                  color: AppColors.primary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Rótulo discreto de seção ("Conta", "Preferências"...).
class RotuloSecao extends StatelessWidget {
  const RotuloSecao(this.texto, {super.key});

  final String texto;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 4),
      child: Text(
        texto,
        style: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: AppColors.textTertiary,
          letterSpacing: 0.2,
        ),
      ),
    );
  }
}

/// Pílula de status (ex.: "Verificado", "Pendente").
class SeloPerfil extends StatelessWidget {
  const SeloPerfil({super.key, required this.texto, required this.cor});

  final String texto;
  final Color cor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: cor.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        texto,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: cor,
        ),
      ),
    );
  }
}

/// Item de lista do Perfil: ícone, título, subtítulo, selo e seta (ou trailing).
class LinhaPerfil extends StatelessWidget {
  const LinhaPerfil({
    super.key,
    required this.icone,
    required this.titulo,
    this.subtitulo,
    this.selo,
    this.trailing,
    this.mostrarSeta = true,
    this.onTap,
  });

  final WorkinIcons icone;
  final String titulo;
  final String? subtitulo;
  final Widget? selo;
  final Widget? trailing;
  final bool mostrarSeta;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(minHeight: 72),
        margin: const EdgeInsets.symmetric(horizontal: 20),
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: const BoxDecoration(
          border: Border(bottom: BorderSide(color: AppColors.divider)),
        ),
        child: Row(
          children: [
            WorkinIcon(icone, size: 26, color: AppColors.textPrimary),
            const SizedBox(width: 18),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    titulo,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  if (subtitulo != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      subtitulo!,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 14,
                        color: AppColors.textSecondary,
                        height: 1.3,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            if (selo != null) ...[const SizedBox(width: 8), selo!],
            if (trailing != null)
              trailing!
            else if (mostrarSeta) ...[
              const SizedBox(width: 8),
              const WorkinIcon(
                WorkinIcons.chevronDireita,
                size: 18,
                color: AppColors.textTertiary,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
```

- [ ] **Step 4: Rodar e ver passar**

Run: `flutter test test/features/profile/perfil_widgets_test.dart`
Expected: PASS (6 testes).

- [ ] **Step 5: Commit**

```bash
git add lib/features/profile/widgets/perfil_widgets.dart test/features/profile/perfil_widgets_test.dart
git commit -m "feat(perfil): componentes visuais do novo Perfil

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>"
```

---

### Task 4: Nova tela de Perfil

**Files:**
- Modify: `pubspec.yaml` (dependência `package_info_plus`)
- Modify: `lib/features/profile/screens/profile_screen.dart` (layout do `build`, remoção de `_UserCard`, `_Section`, `_Item`, `_MenuRow`, `_ToggleItem`, `_NavItem`, `_KycBadge`, `_LogoutButton`)
- Test: `test/features/profile/profile_screen_test.dart`

**Interfaces:**
- Consumes: `mostrarConfirmacao` (Task 1), `proximoPassoDoPerfil` (Task 2), widgets da Task 3.

- [ ] **Step 1: Adicionar a dependência**

Run: `flutter pub add package_info_plus`
Expected: `pubspec.yaml` e `pubspec.lock` atualizados.

- [ ] **Step 2: Escrever o teste da tela**

```dart
// test/features/profile/profile_screen_test.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:workin/core/providers/kyc_status_provider.dart';
import 'package:workin/features/auth/models/user_model.dart';
import 'package:workin/features/auth/providers/auth_provider.dart';
import 'package:workin/features/notifications/widgets/notification_bell_icon.dart';
import 'package:workin/features/profile/screens/addresses_screen.dart';
import 'package:workin/features/profile/screens/profile_screen.dart';
import 'package:workin/features/requests/screens/requests_list_screen.dart';
import 'package:workin/features/reviews/screens/sent_reviews_screen.dart';

const _completo = UserModel(
  id: '1',
  nome: 'Ana Souza',
  email: 'ana@x.com',
  telefone: '11999999999',
  fotoPerfil: 'https://x/foto.jpg',
  tipoUsuario: 'CLIENTE',
);

Future<void> _montar(
  WidgetTester tester, {
  UserModel user = _completo,
  int enderecos = 1,
}) async {
  tester.view.physicalSize = const Size(390, 2400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  PackageInfo.setMockInitialValues(
    appName: 'workin',
    packageName: 'br.com.workin',
    version: '1.2.3',
    buildNumber: '45',
    buildSignature: '',
  );
  final router = GoRouter(
    initialLocation: '/profile',
    routes: [
      GoRoute(path: '/profile', builder: (_, _) => const ProfileScreen()),
      GoRoute(
        path: '/profile/addresses',
        builder: (_, _) => const Text('tela-enderecos'),
      ),
    ],
  );
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        currentUserProvider.overrideWithValue(user),
        kycStatusProvider.overrideWith((ref) async => KycStatus.pendente),
        addressesProvider.overrideWith(
          (ref) async => List.generate(enderecos, (_) => _endereco()),
        ),
        sentReviewsProvider.overrideWith((ref) async => []),
        unreadNotificationsProvider.overrideWith((ref) async => 0),
        clientRequestsProvider.overrideWith((ref) async => []),
      ],
      child: MaterialApp.router(routerConfig: router),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('cabeçalho, lista e versão; sem card quando completo', (
    tester,
  ) async {
    await _montar(tester);
    expect(find.text('Perfil'), findsOneWidget);
    expect(find.text('Ana Souza'), findsOneWidget);
    expect(find.text('Cliente'), findsOneWidget);
    expect(find.text('Dados pessoais'), findsOneWidget);
    expect(find.text('Meus endereços'), findsOneWidget);
    expect(find.text('Verificação KYC'), findsOneWidget);
    expect(find.text('Pendente'), findsOneWidget);
    expect(find.text('Sair'), findsOneWidget);
    expect(find.text('Versão 1.2.3 (45)'), findsOneWidget);
    expect(find.textContaining('% completo'), findsNothing);
  });

  testWidgets('card de próximo passo leva ao endereço', (tester) async {
    await _montar(tester, enderecos: 0);
    expect(find.text('Perfil 80% completo'), findsOneWidget);
    expect(find.text('Cadastre um endereço'), findsOneWidget);
    await tester.tap(find.text('Completar'));
    await tester.pumpAndSettle();
    expect(find.text('tela-enderecos'), findsOneWidget);
  });

  testWidgets('Sair abre a folha de confirmação; Cancelar não sai', (
    tester,
  ) async {
    await _montar(tester);
    await tester.tap(find.text('Sair'));
    await tester.pumpAndSettle();
    expect(find.text('Tem certeza que deseja sair?'), findsOneWidget);
    await tester.tap(find.text('Cancelar'));
    await tester.pumpAndSettle();
    expect(find.text('Tem certeza que deseja sair?'), findsNothing);
    expect(find.text('Ana Souza'), findsOneWidget);
  });
}

AddressModel _endereco() => const AddressModel(
  id: 'e1',
  apelido: 'Casa',
  logradouro: 'Rua A',
  numero: '10',
  bairro: 'Centro',
  cidade: 'Araras',
  estado: 'SP',
  cep: '13600-000',
);
```

`AddressModel` está em `addresses_screen.dart` (campos obrigatórios: `id`, `apelido`, `logradouro`, `numero`, `bairro`, `cidade`, `estado`, `cep`). O `NotificationBellIcon` lê `unreadNotificationsProvider`, que também recebe override.

- [ ] **Step 3: Rodar e ver falhar**

Run: `flutter test test/features/profile/profile_screen_test.dart`
Expected: FAIL. `find.text('Perfil')` não é encontrado (o título atual é "Minha conta"), e também não há "Versão 1.2.3 (45)" nem a folha de confirmação.

- [ ] **Step 4: Reescrever o layout da tela**

Em `profile_screen.dart`, manter todo o início do `build` (leitura dos providers, `user == null` → loading) e o `RefreshIndicator`/`SingleChildScrollView`. Substituir os filhos do `Column` principal por:

```dart
              SizedBox(height: topPad),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 12, 12),
                child: Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Perfil',
                        style: TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Notificações',
                      onPressed: () => context.push('/notifications'),
                      icon: const NotificationBellIcon(
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ],
                ),
              ),
              CabecalhoPerfil(
                nome: user.nome,
                tipoConta: widget.isProvider ? 'Prestador' : 'Cliente',
                fotoUrl: user.fotoPerfil,
                onTap: () => context.push('/profile/edit'),
              ),
              if (proximoPasso != null)
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                  child: ProximoPassoCard(
                    passo: proximoPasso,
                    onTap: () => context.push(proximoPasso.rota),
                  ),
                ),

              const RotuloSecao('Conta'),
              LinhaPerfil(
                icone: WorkinIcons.usuario,
                titulo: 'Dados pessoais',
                subtitulo: 'Nome, telefone, foto',
                onTap: () => context.push('/profile/edit'),
              ),
              LinhaPerfil(
                icone: WorkinIcons.localizacao,
                titulo: 'Meus endereços',
                subtitulo: addressesCount == null
                    ? 'Carregando...'
                    : '$addressesCount cadastrado${addressesCount == 1 ? '' : 's'}',
                onTap: () => context.push('/profile/addresses'),
              ),
              LinhaPerfil(
                icone: WorkinIcons.cadeado,
                titulo: 'Segurança & senha',
                subtitulo: user.senhaAlteradaEm != null
                    ? 'Última alteração ${AppFormatters.relativeLong(user.senhaAlteradaEm!)}'
                    : 'Senha nunca foi alterada',
                onTap: () => context.push('/profile/security'),
              ),

              if (widget.isProvider) ...[
                const RotuloSecao('Atuação profissional'),
                LinhaPerfil(
                  icone: WorkinIcons.reparos,
                  titulo: 'Perfil profissional',
                  subtitulo: 'Bio, especialidades, área',
                  onTap: () => context.push('/provider/professional-profile'),
                ),
                if (providerId != null && providerId.isNotEmpty)
                  LinhaPerfil(
                    icone: WorkinIcons.mostrar,
                    titulo: 'Ver perfil público',
                    subtitulo: 'Como os clientes veem você',
                    onTap: () => _openPublicProfile(providerId!),
                  ),
                LinhaPerfil(
                  icone: WorkinIcons.documentoVerificado,
                  titulo: 'Verificação KYC',
                  subtitulo: 'Identidade e documentos',
                  selo: _seloKyc(kycStatus),
                  onTap: () => context.push('/onboarding/kyc'),
                ),
              ] else ...[
                const RotuloSecao('Minhas contratações'),
                LinhaPerfil(
                  icone: WorkinIcons.prancheta,
                  titulo: 'Minhas solicitações',
                  subtitulo: requestsSummary?.label ?? 'Carregando...',
                  onTap: () => context.push('/client/requests'),
                ),
                LinhaPerfil(
                  icone: WorkinIcons.documentoVerificado,
                  titulo: 'Verificação KYC',
                  subtitulo: 'Identidade e documentos',
                  selo: _seloKyc(kycStatus),
                  onTap: () => context.push('/onboarding/kyc'),
                ),
                LinhaPerfil(
                  icone: WorkinIcons.agenda,
                  titulo: 'Agenda',
                  subtitulo: 'Marque e acompanhe serviços agendados',
                  onTap: () => context.push('/client/schedule'),
                ),
                LinhaPerfil(
                  icone: WorkinIcons.estrela,
                  titulo: 'Avaliações que enviei',
                  subtitulo: switch (sentReviewsCount) {
                    null => 'Carregando...',
                    -1 => 'Veja os prestadores que você avaliou',
                    0 => 'Nenhuma avaliação enviada',
                    1 => '1 prestador avaliado',
                    final n => '$n prestadores avaliados',
                  },
                  onTap: () => context.push('/profile/reviews'),
                ),
              ],

              const RotuloSecao('Preferências'),
              ValueListenableBuilder<bool>(
                valueListenable: _notifEnabled,
                builder: (context, habilitado, _) => LinhaPerfil(
                  icone: WorkinIcons.sino,
                  titulo: 'Notificações',
                  subtitulo: 'Avisos de OS, mensagens e promoções',
                  trailing: Switch(
                    value: habilitado,
                    onChanged: (v) => _notifEnabled.value = v,
                    activeTrackColor: AppColors.primary,
                    activeThumbColor: Colors.white,
                    inactiveThumbColor: Colors.white,
                    inactiveTrackColor: const Color(0xFFDDDDDD),
                    trackOutlineColor: _trilhoSemBorda,
                  ),
                ),
              ),
              LinhaPerfil(
                icone: WorkinIcons.filtros,
                titulo: 'Configurações da plataforma',
                onTap: () => context.push('/profile/platform-settings'),
              ),
              LinhaPerfil(
                icone: WorkinIcons.sair,
                titulo: 'Sair',
                mostrarSeta: false,
                onTap: _sair,
              ),
              const _Versao(),
```

Antes do `return Scaffold(`, calcular:

```dart
    final proximoPasso = proximoPassoDoPerfil(
      user,
      isProvider: widget.isProvider,
      addressesCount: addressesCount,
    );
```

Copiar do `_ToggleItem` atual os argumentos reais do `Switch` (`activeThumbColor`/`thumbColor` etc.) para manter o mesmo visual do interruptor, ajustando os nomes acima se forem diferentes.

Na classe `_ProfileScreenState`, adicionar:

```dart
  Future<void> _sair() async {
    final confirmou = await mostrarConfirmacao(
      context,
      titulo: 'Tem certeza que deseja sair?',
      mensagem: 'Você vai precisar entrar com seu e-mail e senha novamente.',
    );
    if (!confirmou) return;
    await ref.read(authProvider.notifier).logout();
    if (mounted) context.go('/login');
  }

  Widget? _seloKyc(KycStatus? status) => switch (status) {
    KycStatus.aprovado => const SeloPerfil(
      texto: 'Verificado',
      cor: AppColors.success,
    ),
    KycStatus.pendente => const SeloPerfil(
      texto: 'Pendente',
      cor: AppColors.warning,
    ),
    KycStatus.recusado => const SeloPerfil(
      texto: 'Recusado',
      cor: AppColors.error,
    ),
    KycStatus.naoEnviado => const SeloPerfil(
      texto: 'Não enviado',
      cor: AppColors.textSecondary,
    ),
    null => null,
  };
```

No fim do arquivo, adicionar o rodapé:

```dart
class _Versao extends StatelessWidget {
  const _Versao();

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<PackageInfo>(
      future: PackageInfo.fromPlatform(),
      builder: (context, snap) {
        final info = snap.data;
        if (info == null) return const SizedBox(height: 24);
        return Padding(
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
          child: Text(
            'Versão ${info.version} (${info.buildNumber})',
            style: const TextStyle(fontSize: 13, color: AppColors.textTertiary),
          ),
        );
      },
    );
  }
}
```

Remover as classes que ficaram sem uso: `_UserCard`, `_Section`, `_Item`, `_MenuRow`, `_ToggleItem`, `_NavItem`, `_KycBadge` e `_LogoutButton`. Atualizar os imports: adicionar `package_info_plus`, `../../../core/widgets/confirmacao_sheet.dart`, `../../../core/widgets/workin_icon.dart`, `../utils/proximo_passo.dart` e `../widgets/perfil_widgets.dart`; remover o que o analisador apontar como não usado.

Nota: "Ver perfil público", que era um link no título da seção, vira uma linha da lista, para seguir o padrão visual (registrar no ledger).

- [ ] **Step 5: Rodar e ver passar**

Run: `flutter test test/features/profile/profile_screen_test.dart`
Expected: PASS (3 testes).

- [ ] **Step 6: Conferir que não sobrou ícone Material na tela**

Run: `grep -n "Icons\." lib/features/profile/screens/profile_screen.dart | grep -v "WorkinIcons\."`
Expected: nenhuma linha.

- [ ] **Step 7: Análise e suíte**

Run: `dart format lib/features/profile lib/core/widgets/confirmacao_sheet.dart test/features/profile test/core/widgets/confirmacao_sheet_test.dart && flutter analyze && flutter test`
Expected: só o aviso e a falha pré-existentes.

- [ ] **Step 8: Commit**

```bash
git add pubspec.yaml pubspec.lock lib/features/profile test/features/profile
git commit -m "feat(perfil): novo layout do Perfil em lista, card de próximo passo e saída em folha

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>"
```

---

### Task 5: Conferência visual e PR

- [ ] **Step 1: Renderizar**

Com um teste temporário **não commitado** (fonte `C:/Windows/Fonts/segoeui.ttf` via `FontLoader`, `GoogleFonts.config.allowRuntimeFetching = false`, `matchesGoldenFile` + `--update-goldens`, overrides iguais aos da Task 4), renderizar em 390×844:
- cliente com perfil incompleto (card visível): topo e rolagem até o fim;
- cliente completo;
- prestador com KYC pendente;
- folha de saída aberta.

- [ ] **Step 2: Mostrar ao usuário e aguardar o ok**

Enviar as imagens. Ajustes pedidos viram commits `fix(...)`, sempre seguidos de `flutter analyze && flutter test`.

- [ ] **Step 3: Push e PR (com o ok)**

`git push -u origin feature/perfil-redesign`. Entregar o link `https://github.com/Workin-Software-Group/app_mobile/pull/new/feature/perfil-redesign` (base `develop`) e a descrição do PR pronta, terminando com `🤖 Generated with [Claude Code](https://claude.com/claude-code)`.
