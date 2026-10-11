# Ícones Workin — Fase 2 Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Trocar todos os `Icons.*` de `lib/features/orders`, `proposals`, `requests` e `schedule` por ícones Workin, desenhando os 10 ícones que faltam.

**Architecture:** Reaproveita a base da Fase 1 (já em `develop`): `WorkinIcon`/`WorkinIcons` em `lib/core/widgets/workin_icon.dart`, o gerador `tool/icones/gerar_icones.py` e `iconeDaCategoria()` em `lib/core/utils/categoria_icone.dart`. As trocas são feitas por um script versionado (`tool/icones/trocar_icones.py`), com ajustes manuais nos pontos listados.

**Tech Stack:** Flutter 3.38, `flutter_svg` 2.3.0, `flutter_test`, Python 3 (gerador e script de troca).

**Spec:** `docs/superpowers/specs/2026-10-11-workin-icons-design.md`

## Global Constraints

- SVG: `viewBox="0 0 48 48"`, `stroke="currentColor"`, `stroke-width="3"` nos ilustrados, mancha `fill="#D98CF0" stroke="none"`, recorte `fill="#FFFFFE"`.
- Não editar `.svg` à mão: editar `tool/icones/gerar_icones.py` e regenerar.
- Nomes em português: arquivo `snake_case`, enum `camelCase`.
- `Icons.pix*` fica como está (exceção de marca, ver spec).
- `WorkinIcon` em fundo escuro com ícone que tem recorte (`agenda`, `documentoVerificado`, `emailNovo`, `prancheta`) precisa de `maskColor` com a cor do fundo.
- Worktree: `C:\Projetos\Workin\frontend\app_mobile\.claude\worktrees\workin-icons`, branch `feature/workin-icons-fase-2`, base `origin/develop` (`1b2ceb9`, já com a Fase 1).
- Commits terminam com `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>`.
- Falha pré-existente conhecida: `test/register_screen_test.dart` › "formulário rejeita dados pessoais inseguros ou inválidos". Aviso pré-existente do analisador: `lib/features/discovery/screens/provider_profile_screen.dart:619`. Nenhum dos dois é desta fase.

## Review Focus

- **Categoria com acento** ("Elétrica", "Hidráulica", "Mecânica"): deve cair no ícone certo, não no padrão. Coberto na Task 2 (`'Elétrica'` no teste).
- **Cartão de pagamento selecionado** (fundo `AppColors.dark`): o ícone do Pix continua o logo Material, cartão e boleto viram Workin, e todos herdam o tamanho 20 e a cor de selecionado/não selecionado. Tratado na Task 3, Step 3 (`_PayMethodCard` passa a receber `Widget` dentro de um `IconTheme`); sem teste automatizado, porque o card é privado e a tela depende de dados da ordem. Conferido na renderização da Task 6.
- **Ícone de recorte em fundo escuro** (ex.: `agenda` sobre card escuro da agenda): o recorte não pode aparecer como disco branco. Coberto na Task 5, Step 2 (verificação de `maskColor` nas superfícies escuras).
- **Status de ordem desconhecido** (string nova vinda da API): deve cair em `recibo`, como hoje. Coberto na Task 3 (o `_` do `switch` é mantido).
- **Ícone pequeno dentro de botão/chip** (14–18px): deve continuar no tamanho pedido. Já garantido pelo `WorkinIcon` (Fase 1, teste "fica no tamanho pedido").

---

### Task 1: 10 ícones novos (SVG + enum)

**Files:**
- Modify: `tool/icones/gerar_icones.py` (já contém os 10 desenhos; commitado junto com este plano)
- Create: `assets/icons/ilustrados/{relogio,bloqueado,dinheiro,anotacao,categoria,acordo,info,cartao,telefone,adicionar_local}.svg` (gerados)
- Modify: `lib/core/widgets/workin_icon.dart` (enum)
- Modify: `test/core/widgets/workin_icon_assets_test.dart`

**Interfaces:**
- Produces: `WorkinIcons.relogio`, `.bloqueado`, `.dinheiro`, `.anotacao`, `.categoria`, `.acordo`, `.info`, `.cartao`, `.telefone`, `.adicionarLocal`.

- [ ] **Step 1: Atualizar a contagem no teste de contrato**

Em `test/core/widgets/workin_icon_assets_test.dart`, trocar:

```dart
  test('existem 54 ilustrados e 32 de linha', () {
    expect(svgs('ilustrados'), hasLength(54));
```

por:

```dart
  test('existem 64 ilustrados e 32 de linha', () {
    expect(svgs('ilustrados'), hasLength(64));
```

- [ ] **Step 2: Rodar e ver falhar**

Run: `flutter test test/core/widgets/workin_icon_assets_test.dart`
Expected: FAIL: `Expected: an object with length of <64> Actual: ... length of <54>`

- [ ] **Step 3: Gerar os SVGs**

Run:
```bash
python -I tool/icones/gerar_icones.py "C:/Projetos/Workin/LandingPage/.claude/worktrees/landing-page-redesign-9ce1d1/components" assets/icons
```
Expected: `64 ilustrados, 32 linha`

- [ ] **Step 4: Rodar e ver passar**

Run: `flutter test test/core/widgets/workin_icon_assets_test.dart`
Expected: PASS (3 testes).

- [ ] **Step 5: Adicionar os valores ao enum**

Em `lib/core/widgets/workin_icon.dart`, dentro de `enum WorkinIcons`, nas posições alfabéticas da seção "Ilustrados":

```dart
  acordo('ilustrados/acordo'),
  adicionarLocal('ilustrados/adicionar_local'),
```
(antes de `agenda`)

```dart
  anotacao('ilustrados/anotacao'),
```
(depois de `ampulheta`)

```dart
  bloqueado('ilustrados/bloqueado'),
```
(depois de `balanca`)

```dart
  cartao('ilustrados/cartao'),
```
(antes de `carteira`)

```dart
  categoria('ilustrados/categoria'),
```
(depois de `casa`)

```dart
  dinheiro('ilustrados/dinheiro'),
```
(depois de `dedetizacao`)

```dart
  info('ilustrados/info'),
```
(depois de `imagemQuebrada`; antes de `informatica`)

```dart
  relogio('ilustrados/relogio'),
```
(depois de `redefinirSenha`)

```dart
  telefone('ilustrados/telefone'),
```
(depois de `sino`; antes de `trofeu`)

- [ ] **Step 6: Testar o enum e a galeria**

Run: `flutter test test/core/widgets test/core/debug`
Expected: PASS. O teste "todo ícone do enum tem asset empacotado" agora cobre os 10 novos, e a galeria mostra 96 ícones.

- [ ] **Step 7: Commit**

```bash
git add assets/icons test/core/widgets/workin_icon_assets_test.dart lib/core/widgets/workin_icon.dart
git commit -m "feat(icones): 10 ícones novos para a Fase 2

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>"
```

---

### Task 2: Categorias com acento e reaproveitamento na criação de solicitação

**Files:**
- Modify: `lib/core/utils/categoria_icone.dart`
- Modify: `test/core/utils/categoria_icone_test.dart`
- Modify: `lib/features/requests/screens/create_request_screen.dart:815-825` (remove `_iconForCat`)

**Interfaces:**
- Consumes: `iconeDaCategoria(String) → WorkinIcons` (Fase 1).
- Produces: a mesma função, agora reconhecendo nomes acentuados.

- [ ] **Step 1: Adicionar os casos acentuados ao teste**

Em `test/core/utils/categoria_icone_test.dart`, dentro do mapa `casos`, adicionar:

```dart
      'Elétrica': WorkinIcons.eletricista,
      'Instalações elétricas': WorkinIcons.eletricista,
      'Mecânica': WorkinIcons.mecanico,
      'Jardinagem e paisagismo': WorkinIcons.jardineiro,
```

- [ ] **Step 2: Rodar e ver falhar**

Run: `flutter test test/core/utils/categoria_icone_test.dart`
Expected: FAIL com `reason: Elétrica`, `Expected: WorkinIcons.eletricista, Actual: WorkinIcons.reparos`.

- [ ] **Step 3: Normalizar acentos na função**

Em `lib/core/utils/categoria_icone.dart`, trocar a primeira linha do corpo:

```dart
  final n = nome.toLowerCase();
```

por:

```dart
  final n = _semAcento(nome.toLowerCase());
```

e trocar `if (n.contains('mecan') || n.contains('mecân')) return WorkinIcons.mecanico;` por `if (n.contains('mecan')) return WorkinIcons.mecanico;`.

No fim do arquivo, adicionar:

```dart
String _semAcento(String s) {
  const de = 'áàâãäéèêëíìîïóòôõöúùûüç';
  const para = 'aaaaaeeeeiiiiooooouuuuc';
  final b = StringBuffer();
  for (final c in s.split('')) {
    final i = de.indexOf(c);
    b.write(i < 0 ? c : para[i]);
  }
  return b.toString();
}
```

- [ ] **Step 4: Rodar e ver passar**

Run: `flutter test test/core/utils/categoria_icone_test.dart`
Expected: PASS.

- [ ] **Step 5: Usar a função na criação de solicitação**

Em `create_request_screen.dart`, apagar o método `IconData _iconForCat(String name) { ... }` (linhas ~815–825) e trocar cada chamada `_iconForCat(` por `iconeDaCategoria(`. O `Icon(...)` que envolve a chamada vira `WorkinIcon(...)`. Importar `../../../core/utils/categoria_icone.dart` e `../../../core/widgets/workin_icon.dart`.

Mudança de comportamento aceita (unificação com a Home): "Reforma" passa de `home_repair_service` para `pedreiro`, e categorias desconhecidas passam de `construction` (pedreiro) para `reparos`. Registrar no ledger como Ruling.

- [ ] **Step 6: Analisar e commitar**

Run: `flutter analyze lib/core lib/features/requests/screens/create_request_screen.dart`
Expected: sem erros novos. A tela ainda pode ter outros `Icons.*`, que são trocados na Task 4.

```bash
git add lib/core/utils/categoria_icone.dart test/core/utils/categoria_icone_test.dart lib/features/requests/screens/create_request_screen.dart
git commit -m "fix(icones): categorias com acento e mapeamento único na criação de solicitação

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>"
```

---

### Task 3: Script de troca versionado + `lib/features/orders`

**Files:**
- Create: `tool/icones/trocar_icones.py`
- Modify: `lib/features/orders/**` (`orders_list_screen.dart`, `order_detail_screen.dart`, `payment_screen.dart` e o que mais aparecer na tabela)

**Interfaces:**
- Consumes: `WorkinIcons` (Task 1).
- Produces: `python -I tool/icones/trocar_icones.py <arquivos>`, usado nas Tasks 4–5 e nas próximas fases.

- [ ] **Step 1: Criar o script de troca**

```python
# tool/icones/trocar_icones.py
"""Troca Icons.* → WorkinIcons.* e Icon( → WorkinIcon( nos arquivos dados.

Uso: python -I tool/icones/trocar_icones.py <arquivo.dart>...
Ícones fora do MAP (ex.: pix, g_mobiledata) ficam intocados, e as linhas que
os usam mantêm Icon(. Confira sempre com `flutter analyze` e revise o diff:
o script troca TODO IconData do arquivo por WorkinIcons.
"""
import re
import sys
from pathlib import Path

MAP = {
    "photo_library": "galeria", "photo_camera": "camera", "camera_alt": "camera",
    "badge": "documentoVerificado", "face": "usuario", "hourglass_top": "ampulheta",
    "hourglass_empty": "ampulheta", "verified_user": "escudo", "shield": "escudo",
    "error_outline": "erro", "refresh": "atualizar", "gpp_bad": "escudoAlerta",
    "upload": "upload", "home": "casa", "list_alt": "prancheta", "receipt_long": "recibo",
    "receipt": "recibo", "chat_bubble": "chat", "chat_bubble_outline": "chat",
    "person": "usuario", "person_outline": "usuario", "visibility": "mostrar",
    "visibility_off": "ocultar", "search": "buscar", "inbox": "propostas",
    "notifications": "sino", "description": "documento", "smartphone": "celular",
    "close": "fechar", "bolt": "raio", "flash_on": "raio", "chevron_right": "chevronDireita",
    "chevron_left": "chevronEsquerda", "image": "imagem", "broken_image": "imagemQuebrada",
    "emoji_events": "trofeu", "tune": "filtros", "star": "estrelaCheia",
    "star_half": "estrelaMeia", "star_outline": "estrelaVazia",
    "arrow_back_ios_new": "voltar", "arrow_back": "voltar", "check": "confirmar",
    "mic": "microfone", "location_on": "localizacao", "keyboard_arrow_down": "chevronBaixo",
    "event_available": "agendaConfirmada", "mark_email_unread": "emailNovo",
    "auto_awesome": "ia", "arrow_forward": "avancar", "electrical_services": "eletricista",
    "plumbing": "encanador", "cleaning_services": "limpeza", "format_paint": "pintor",
    "chair": "montador", "grass": "jardineiro", "yard": "jardineiro",
    "ac_unit": "arCondicionado", "key": "chaveiro", "computer": "informatica",
    "pest_control": "dedetizacao", "handyman": "reparos", "home_repair_service": "reparos",
    "carpenter": "marceneiro", "construction": "pedreiro", "workspace_premium": "premio",
    "my_location": "minhaLocalizacao", "wifi_off": "semConexao", "mail_outline": "email",
    "email": "email", "lock_outline": "cadeado", "lock": "cadeado", "pin": "codigo",
    "lock_reset": "redefinirSenha", "verified": "seloVerificado", "cancel": "cancelado",
    "mark_email_read": "emailLido", "check_circle": "check", "task_alt": "check",
    "calendar_today": "agenda", "today": "agenda", "gavel": "balanca", "add": "mais",
    "send": "enviar", "delete_outline": "excluir", "more_horiz": "maisOpcoes",
    "schedule": "relogio", "timer": "relogio", "block": "bloqueado",
    "payments": "dinheiro", "attach_money": "dinheiro", "edit_note": "anotacao",
    "category": "categoria", "handshake": "acordo", "info_outline": "info",
    "credit_card": "cartao", "phone": "telefone", "add_location_alt": "adicionarLocal",
}

ICON_RE = re.compile(r"(?<!Workin)Icons\.([a-z0-9_]+)")


def _novo(m: re.Match) -> str:
    base = re.sub(r"_(outlined|rounded|sharp)$", "", m.group(1))
    return f"WorkinIcons.{MAP[base]}" if base in MAP else m.group(0)


def _import(path: Path) -> str:
    rel = path.as_posix().split("lib/", 1)[1]
    return f"import '{'../' * rel.count('/')}core/widgets/workin_icon.dart';"


def processar(path: Path) -> None:
    src = path.read_text(encoding="utf-8")
    out = ICON_RE.sub(_novo, src)
    linhas = []
    for linha in out.split("\n"):
        if not ICON_RE.search(linha):
            linha = re.sub(r"(?<![\w.])Icon\(", "WorkinIcon(", linha)
        linhas.append(linha)
    out = "\n".join(linhas)
    out = re.sub(r"\bIconData\b", "WorkinIcons", out)
    if out != src and "workin_icon.dart" not in out:
        partes = out.split("\n")
        ultimo = max(i for i, l in enumerate(partes) if l.startswith("import "))
        partes.insert(ultimo + 1, _import(path))
        out = "\n".join(partes)
    if out != src:
        path.write_text(out, encoding="utf-8", newline="")
        mantidos = [m.group(0) for m in ICON_RE.finditer(out)]
        print(f"{path}: ok" + (f" (mantidos: {mantidos})" if mantidos else ""))


if __name__ == "__main__":
    for arg in sys.argv[1:]:
        processar(Path(arg))
```

- [ ] **Step 2: Aplicar em `orders`**

Run: `python -I tool/icones/trocar_icones.py $(grep -rlE "Icons\.|IconData" lib/features/orders)`
Expected: um `ok` por arquivo; `payment_screen.dart` lista `mantidos: ['Icons.pix_rounded']`.

- [ ] **Step 3: Ajuste manual: `_PayMethodCard` em `payment_screen.dart`**

O script trocou `final IconData icon;` por `final WorkinIcons icon;`, o que quebra o Pix. Fazer o card receber um `Widget`:

```dart
  final Widget icon;
```

No `build` do card, trocar o filho do `Container` 40×40 por:

```dart
              child: IconTheme(
                data: IconThemeData(
                  size: 20,
                  color: sel ? AppColors.primary : AppColors.textSecondary,
                ),
                child: icon,
              ),
```

E nos chamadores:

```dart
                    icon: const Icon(Icons.pix_rounded),
```
```dart
                    icon: const WorkinIcon(WorkinIcons.cartao),
```
```dart
                    icon: const WorkinIcon(WorkinIcons.recibo),
```

- [ ] **Step 4: Conferir o mapa de status em `orders_list_screen.dart`**

`_statusIcon` deve ter ficado assim; ajustar se o script gerou algo diferente:

```dart
  WorkinIcons _statusIcon(String status) => switch (status) {
    'AGUARDANDO_PAGAMENTO' => WorkinIcons.dinheiro,
    'PAGAMENTO_CONFIRMADO' => WorkinIcons.seloVerificado,
    'AGENDADO' => WorkinIcons.agendaConfirmada,
    'EM_ANDAMENTO' => WorkinIcons.reparos,
    'CONCLUIDO' || 'FINALIZADO' => WorkinIcons.check,
    'CANCELADO' => WorkinIcons.cancelado,
    'EM_DISPUTA' => WorkinIcons.balanca,
    _ => WorkinIcons.recibo,
  };
```

- [ ] **Step 5: Varredura, análise e testes**

Run: `grep -rn "Icons\." lib/features/orders | grep -v "WorkinIcons\." ; flutter analyze lib/features/orders && flutter test test/features/orders`
Expected: o grep lista só `Icons.pix_rounded` (`payment_screen.dart`); análise sem erros; testes PASS. Se algum teste usar `find.byIcon(Icons.x)`, trocar por `find.byWidgetPredicate((w) => w is WorkinIcon && w.icon == WorkinIcons.y)` com o mapeamento da tabela.

- [ ] **Step 6: Commit**

```bash
git add tool/icones/trocar_icones.py lib/features/orders test/features/orders
git commit -m "feat(icones): ícones Workin em Pedidos e Pagamento; script de troca

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>"
```

---

### Task 4: `lib/features/requests`

**Files:**
- Modify: `lib/features/requests/**`, conforme a tabela.

**Interfaces:**
- Consumes: `WorkinIcons` (Task 1), `iconeDaCategoria` (Task 2), `trocar_icones.py` (Task 3).

- [ ] **Step 1: Aplicar**

Run: `python -I tool/icones/trocar_icones.py $(grep -rlE "(^|[^n])Icons\.|IconData" lib/features/requests)`
Expected: `ok` por arquivo, sem `mantidos`.

- [ ] **Step 2: Conferir superfícies escuras**

Run: `grep -n "AppColors.dark" -A8 $(git diff --name-only lib/features/requests) | grep -E "WorkinIcons\.(agenda|documentoVerificado|emailNovo|prancheta)\b"`
Expected: nenhuma linha. Se houver, adicionar `maskColor: AppColors.dark` naquele `WorkinIcon`.

- [ ] **Step 3: Varredura, análise e testes**

Run: `grep -rn "Icons\." lib/features/requests | grep -v "WorkinIcons\." ; flutter analyze lib/features/requests && flutter test test/features/requests`
Expected: grep vazio; análise sem erros; testes PASS (ajustar `find.byIcon` como na Task 3, Step 5, se houver).

- [ ] **Step 4: Commit**

```bash
git add lib/features/requests test/features/requests
git commit -m "feat(icones): ícones Workin em Solicitações

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>"
```

---

### Task 5: `lib/features/proposals` e `lib/features/schedule`

**Files:**
- Modify: `lib/features/proposals/**`, `lib/features/schedule/**` (inclui o restante de `widgets/agenda_home_card.dart`).

**Interfaces:**
- Consumes: `WorkinIcons` (Task 1), `trocar_icones.py` (Task 3).

- [ ] **Step 1: Aplicar**

Run: `python -I tool/icones/trocar_icones.py $(grep -rlE "(^|[^n])Icons\.|IconData" lib/features/proposals lib/features/schedule)`
Expected: `ok` por arquivo, sem `mantidos`.

- [ ] **Step 2: Conferir superfícies escuras**

Run: `grep -n "AppColors.dark" -A8 $(git diff --name-only lib/features/proposals lib/features/schedule) | grep -E "WorkinIcons\.(agenda|documentoVerificado|emailNovo|prancheta)\b"`
Expected: nenhuma linha. Se houver, adicionar `maskColor: AppColors.dark`.

- [ ] **Step 3: Varredura, análise e testes**

Run: `grep -rn "Icons\." lib/features/proposals lib/features/schedule | grep -v "WorkinIcons\." ; flutter analyze lib/features/proposals lib/features/schedule && flutter test test/features/proposals`
Expected: grep vazio; análise sem erros; testes PASS.

- [ ] **Step 4: Commit**

```bash
git add lib/features/proposals lib/features/schedule test/features/proposals
git commit -m "feat(icones): ícones Workin em Propostas e Agenda

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>"
```

---

### Task 6: Verificação final da Fase 2 e PR

- [ ] **Step 1: Varredura das áreas da fase**

Run: `grep -rn "Icons\." lib/features/orders lib/features/proposals lib/features/requests lib/features/schedule | grep -v "WorkinIcons\."`
Expected: só `Icons.pix_rounded` em `payment_screen.dart`.

- [ ] **Step 2: Suite completa**

Run: `flutter analyze && flutter test`
Expected: só o aviso e a falha pré-existentes listados em Global Constraints.

- [ ] **Step 3: Conferência visual**

Sem emulador: renderizar em PNG, com um teste temporário **não commitado** (fonte `C:/Windows/Fonts/segoeui.ttf` via `FontLoader`, `matchesGoldenFile` + `--update-goldens`), as telas da fase que montam sem backend. Mostrar ao usuário junto com a lista do que não pôde ser renderizado (telas que dependem de dados da API), para conferir no aparelho.

- [ ] **Step 4: Aprovação do usuário, push e PR**

Com o ok do usuário: `git push -u origin feature/workin-icons-fase-2`; entregar o link `https://github.com/Workin-Software-Group/app_mobile/pull/new/feature/workin-icons-fase-2` (base `develop`) e a descrição do PR pronta, terminando com `🤖 Generated with [Claude Code](https://claude.com/claude-code)`.

---

## Trocas da Fase 2

Gerada a partir de `grep` em `origin/develop` (`1b2ceb9`). Os números de linha são do momento do planejamento.

| Local | Antes | Depois |
|---|---|---|
| `lib/features/orders/screens/order_detail_screen.dart:158` | `Icons.gavel_rounded` | `WorkinIcons.balanca` |
| `lib/features/orders/screens/order_detail_screen.dart:176` | `Icons.cancel_outlined` | `WorkinIcons.cancelado` |
| `lib/features/orders/screens/order_detail_screen.dart:188` | `Icons.more_horiz_rounded` | `WorkinIcons.maisOpcoes` |
| `lib/features/orders/screens/order_detail_screen.dart:430` | `Icons.chat_bubble_outline_rounded` | `WorkinIcons.chat` |
| `lib/features/orders/screens/order_detail_screen.dart:445` | `Icons.phone_rounded` | `WorkinIcons.telefone` |
| `lib/features/orders/screens/order_detail_screen.dart:602` | `Icons.check_rounded` | `WorkinIcons.confirmar` |
| `lib/features/orders/screens/order_detail_screen.dart:688` | `Icons.location_on_rounded` | `WorkinIcons.localizacao` |
| `lib/features/orders/screens/orders_list_screen.dart:530` | `Icons.hourglass_top_rounded` | `WorkinIcons.ampulheta` |
| `lib/features/orders/screens/orders_list_screen.dart:579` | `Icons.edit_note_rounded` | `WorkinIcons.anotacao` |
| `lib/features/orders/screens/orders_list_screen.dart:616` | `Icons.list_alt_rounded` | `WorkinIcons.prancheta` |
| `lib/features/orders/screens/orders_list_screen.dart:736` | `Icons.chevron_right_rounded` | `WorkinIcons.chevronDireita` |
| `lib/features/orders/screens/orders_list_screen.dart:805` | `Icons.schedule_rounded` | `WorkinIcons.relogio` |
| `lib/features/orders/screens/orders_list_screen.dart:815` | `Icons.location_on_outlined` | `WorkinIcons.localizacao` |
| `lib/features/orders/screens/orders_list_screen.dart:852` | `Icons.payments_outlined` | `WorkinIcons.dinheiro` |
| `lib/features/orders/screens/orders_list_screen.dart:853` | `Icons.verified_outlined` | `WorkinIcons.seloVerificado` |
| `lib/features/orders/screens/orders_list_screen.dart:854` | `Icons.event_available_outlined` | `WorkinIcons.agendaConfirmada` |
| `lib/features/orders/screens/orders_list_screen.dart:855` | `Icons.handyman_outlined` | `WorkinIcons.reparos` |
| `lib/features/orders/screens/orders_list_screen.dart:856` | `Icons.task_alt_rounded` | `WorkinIcons.check` |
| `lib/features/orders/screens/orders_list_screen.dart:857` | `Icons.cancel_outlined` | `WorkinIcons.cancelado` |
| `lib/features/orders/screens/orders_list_screen.dart:858` | `Icons.gavel_outlined` | `WorkinIcons.balanca` |
| `lib/features/orders/screens/orders_list_screen.dart:859` | `Icons.receipt_long_outlined` | `WorkinIcons.recibo` |
| `lib/features/orders/screens/payment_screen.dart:156` | `Icons.pix_rounded` | `(exceção — manter)` |
| `lib/features/orders/screens/payment_screen.dart:167` | `Icons.credit_card_rounded` | `WorkinIcons.cartao` |
| `lib/features/orders/screens/payment_screen.dart:176` | `Icons.receipt_outlined` | `WorkinIcons.recibo` |
| `lib/features/orders/screens/payment_screen.dart:197` | `Icons.lock_rounded` | `WorkinIcons.cadeado` |
| `lib/features/orders/screens/payment_screen.dart:551` | `Icons.check_rounded` | `WorkinIcons.confirmar` |
| `lib/features/proposals/screens/negotiation_screen.dart:432` | `Icons.bolt_rounded` | `WorkinIcons.raio` |
| `lib/features/proposals/screens/negotiation_screen.dart:532` | `Icons.check_circle_rounded` | `WorkinIcons.check` |
| `lib/features/proposals/screens/negotiation_screen.dart:767` | `Icons.close_rounded` | `WorkinIcons.fechar` |
| `lib/features/requests/screens/create_request_screen.dart:394` | `Icons.close_rounded` | `WorkinIcons.fechar` |
| `lib/features/requests/screens/create_request_screen.dart:436` | `Icons.verified_user_outlined` | `WorkinIcons.escudo` |
| `lib/features/requests/screens/create_request_screen.dart:689` | `Icons.location_on_rounded` | `WorkinIcons.localizacao` |
| `lib/features/requests/screens/create_request_screen.dart:721` | `Icons.chevron_right_rounded` | `WorkinIcons.chevronDireita` |
| `lib/features/requests/screens/create_request_screen.dart:789` | `Icons.auto_awesome_rounded` | `WorkinIcons.ia` |
| `lib/features/requests/screens/create_request_screen.dart:817` | `Icons.bolt_rounded` | `WorkinIcons.raio` |
| `lib/features/requests/screens/create_request_screen.dart:818` | `Icons.plumbing_rounded` | `WorkinIcons.encanador` |
| `lib/features/requests/screens/create_request_screen.dart:819` | `Icons.home_repair_service_rounded` | `WorkinIcons.reparos` |
| `lib/features/requests/screens/create_request_screen.dart:820` | `Icons.cleaning_services_rounded` | `WorkinIcons.limpeza` |
| `lib/features/requests/screens/create_request_screen.dart:821` | `Icons.format_paint_rounded` | `WorkinIcons.pintor` |
| `lib/features/requests/screens/create_request_screen.dart:822` | `Icons.yard_rounded` | `WorkinIcons.jardineiro` |
| `lib/features/requests/screens/create_request_screen.dart:823` | `Icons.carpenter_rounded` | `WorkinIcons.marceneiro` |
| `lib/features/requests/screens/create_request_screen.dart:824` | `Icons.construction_rounded` | `WorkinIcons.pedreiro` |
| `lib/features/requests/screens/create_request_screen.dart:848` | `Icons.person_rounded` | `WorkinIcons.usuario` |
| `lib/features/requests/screens/create_request_screen.dart:1166` | `Icons.auto_awesome_rounded` | `WorkinIcons.ia` |
| `lib/features/requests/screens/create_request_screen.dart:1245` | `Icons.send_rounded` | `WorkinIcons.enviar` |
| `lib/features/requests/screens/create_request_screen.dart:1285` | `Icons.edit_note_rounded` | `WorkinIcons.anotacao` |
| `lib/features/requests/screens/create_request_screen.dart:1285` | `Icons.auto_awesome_rounded` | `WorkinIcons.ia` |
| `lib/features/requests/screens/create_request_screen.dart:1367` | `Icons.error_outline_rounded` | `WorkinIcons.erro` |
| `lib/features/requests/screens/create_request_screen.dart:1477` | `Icons.add_location_alt_outlined` | `WorkinIcons.adicionarLocal` |
| `lib/features/requests/screens/provider_request_detail_screen.dart:61` | `Icons.error_outline_rounded` | `WorkinIcons.erro` |
| `lib/features/requests/screens/provider_request_detail_screen.dart:155` | `Icons.category_outlined` | `WorkinIcons.categoria` |
| `lib/features/requests/screens/provider_request_detail_screen.dart:161` | `Icons.location_on_outlined` | `WorkinIcons.localizacao` |
| `lib/features/requests/screens/provider_request_detail_screen.dart:169` | `Icons.schedule_outlined` | `WorkinIcons.relogio` |
| `lib/features/requests/screens/provider_request_detail_screen.dart:193` | `Icons.info_outline_rounded` | `WorkinIcons.info` |
| `lib/features/requests/screens/provider_request_detail_screen.dart:237` | `Icons.visibility_rounded` | `WorkinIcons.mostrar` |
| `lib/features/requests/screens/provider_request_detail_screen.dart:254` | `Icons.send_rounded` | `WorkinIcons.enviar` |
| `lib/features/requests/screens/provider_request_detail_screen.dart:505` | `Icons.payments_outlined` | `WorkinIcons.dinheiro` |
| `lib/features/requests/screens/provider_request_detail_screen.dart:524` | `Icons.calendar_today_outlined` | `WorkinIcons.agenda` |
| `lib/features/requests/screens/provider_requests_screen.dart:428` | `Icons.chevron_right_rounded` | `WorkinIcons.chevronDireita` |
| `lib/features/requests/screens/provider_requests_screen.dart:468` | `Icons.location_on_outlined` | `WorkinIcons.localizacao` |
| `lib/features/requests/screens/provider_requests_screen.dart:560` | `Icons.chevron_right_rounded` | `WorkinIcons.chevronDireita` |
| `lib/features/requests/screens/request_detail_screen.dart:174` | `Icons.category_outlined` | `WorkinIcons.categoria` |
| `lib/features/requests/screens/request_detail_screen.dart:179` | `Icons.location_on_outlined` | `WorkinIcons.localizacao` |
| `lib/features/requests/screens/request_detail_screen.dart:185` | `Icons.schedule_outlined` | `WorkinIcons.relogio` |
| `lib/features/requests/screens/request_detail_screen.dart:276` | `Icons.edit_note_rounded` | `WorkinIcons.anotacao` |
| `lib/features/requests/screens/request_detail_screen.dart:277` | `Icons.handshake_outlined` | `WorkinIcons.acordo` |
| `lib/features/requests/screens/request_detail_screen.dart:278` | `Icons.receipt_long_rounded` | `WorkinIcons.recibo` |
| `lib/features/requests/screens/request_detail_screen.dart:365` | `Icons.handshake_outlined` | `WorkinIcons.acordo` |
| `lib/features/requests/screens/request_detail_screen.dart:370` | `Icons.receipt_long_rounded` | `WorkinIcons.recibo` |
| `lib/features/requests/screens/request_detail_screen.dart:375` | `Icons.cancel_outlined` | `WorkinIcons.cancelado` |
| `lib/features/requests/screens/request_detail_screen.dart:380` | `Icons.hourglass_top_rounded` | `WorkinIcons.ampulheta` |
| `lib/features/requests/screens/request_detail_screen.dart:451` | `Icons.refresh_rounded` | `WorkinIcons.atualizar` |
| `lib/features/requests/screens/request_detail_screen.dart:460` | `Icons.wifi_off_rounded` | `WorkinIcons.semConexao` |
| `lib/features/requests/screens/request_detail_screen.dart:467` | `Icons.inbox_outlined` | `WorkinIcons.propostas` |
| `lib/features/requests/screens/request_detail_screen.dart:540` | `Icons.payments_outlined` | `WorkinIcons.dinheiro` |
| `lib/features/requests/screens/request_detail_screen.dart:546` | `Icons.event_available_outlined` | `WorkinIcons.agendaConfirmada` |
| `lib/features/requests/screens/request_detail_screen.dart:576` | `Icons.arrow_forward_rounded` | `WorkinIcons.avancar` |
| `lib/features/requests/screens/request_detail_screen.dart:798` | `Icons.error_outline_rounded` | `WorkinIcons.erro` |
| `lib/features/requests/screens/requests_list_screen.dart:331` | `Icons.add_rounded` | `WorkinIcons.mais` |
| `lib/features/requests/screens/requests_list_screen.dart:594` | `Icons.chevron_right_rounded` | `WorkinIcons.chevronDireita` |
| `lib/features/requests/screens/requests_list_screen.dart:632` | `Icons.category_outlined` | `WorkinIcons.categoria` |
| `lib/features/requests/screens/requests_list_screen.dart:653` | `Icons.schedule_rounded` | `WorkinIcons.relogio` |
| `lib/features/schedule/screens/schedule_screen.dart:101` | `Icons.chevron_left_rounded` | `WorkinIcons.chevronEsquerda` |
| `lib/features/schedule/screens/schedule_screen.dart:106` | `Icons.chevron_right_rounded` | `WorkinIcons.chevronDireita` |
| `lib/features/schedule/screens/schedule_screen.dart:112` | `Icons.today_outlined` | `WorkinIcons.agenda` |
| `lib/features/schedule/screens/schedule_screen.dart:134` | `Icons.add_rounded` | `WorkinIcons.mais` |
| `lib/features/schedule/screens/schedule_screen.dart:228` | `Icons.event_available_outlined` | `WorkinIcons.agendaConfirmada` |
| `lib/features/schedule/screens/schedule_screen.dart:233` | `Icons.description_outlined` | `WorkinIcons.documento` |
| `lib/features/schedule/screens/schedule_screen.dart:238` | `Icons.block_outlined` | `WorkinIcons.bloqueado` |
| `lib/features/schedule/screens/schedule_screen.dart:644` | `Icons.chevron_left_rounded` | `WorkinIcons.chevronEsquerda` |
| `lib/features/schedule/screens/schedule_screen.dart:656` | `Icons.chevron_right_rounded` | `WorkinIcons.chevronDireita` |
| `lib/features/schedule/screens/schedule_screen.dart:686` | `Icons.calendar_today_outlined` | `WorkinIcons.agenda` |
| `lib/features/schedule/screens/schedule_screen.dart:747` | `Icons.chevron_left_rounded` | `WorkinIcons.chevronEsquerda` |
| `lib/features/schedule/screens/schedule_screen.dart:762` | `Icons.chevron_right_rounded` | `WorkinIcons.chevronDireita` |
| `lib/features/schedule/screens/schedule_screen.dart:936` | `Icons.close_rounded` | `WorkinIcons.fechar` |
| `lib/features/schedule/screens/schedule_screen.dart:943` | `Icons.calendar_today_outlined` | `WorkinIcons.agenda` |
| `lib/features/schedule/screens/schedule_screen.dart:953` | `Icons.schedule_outlined` | `WorkinIcons.relogio` |
| `lib/features/schedule/screens/schedule_screen.dart:962` | `Icons.schedule_outlined` | `WorkinIcons.relogio` |
| `lib/features/schedule/screens/schedule_screen.dart:978` | `Icons.block_rounded` | `WorkinIcons.bloqueado` |
| `lib/features/schedule/screens/schedule_screen.dart:1135` | `Icons.block_outlined` | `WorkinIcons.bloqueado` |
| `lib/features/schedule/screens/schedule_screen.dart:1173` | `Icons.block_rounded` | `WorkinIcons.bloqueado` |
| `lib/features/schedule/screens/schedule_screen.dart:1202` | `Icons.delete_outline_rounded` | `WorkinIcons.excluir` |
| `lib/features/schedule/widgets/agenda_home_card.dart:80` | `Icons.chevron_left_rounded` | `WorkinIcons.chevronEsquerda` |
| `lib/features/schedule/widgets/agenda_home_card.dart:97` | `Icons.chevron_right_rounded` | `WorkinIcons.chevronDireita` |
| `lib/features/schedule/widgets/agenda_home_card.dart:251` | `Icons.add_rounded` | `WorkinIcons.mais` |
| `lib/features/schedule/widgets/agendar_servico_sheet.dart:67` | `Icons.close_rounded` | `WorkinIcons.fechar` |
| `lib/features/schedule/widgets/agendar_servico_sheet.dart:144` | `Icons.calendar_today_outlined` | `WorkinIcons.agenda` |
| `lib/features/schedule/widgets/agendar_servico_sheet.dart:151` | `Icons.schedule_outlined` | `WorkinIcons.relogio` |
| `lib/features/schedule/widgets/schedule_event_tile.dart:118` | `Icons.chevron_right_rounded` | `WorkinIcons.chevronDireita` |
