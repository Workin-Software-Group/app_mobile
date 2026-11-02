# Ícones Workin no app mobile — design

**Data:** 2026-10-11
**Branch:** `feature/workin-icons` (a partir de `develop`)
**Status:** aguardando revisão

> **Atualização (2026-10-11):** a pedido do usuário, o app usa os ícones **só com o traço**: a mancha lilás foi retirada (o gerador a descarta e o `WorkinIcon` não tem mais `accentColor`). A landing page continua com a mancha. As menções à mancha abaixo valem para o site; no app, "ilustrados" e "linha" diferem apenas na espessura do traço (3 e 3,5). Ícones com recorte: agenda, anotacao, documentoVerificado, emailNovo, prancheta.

## Objetivo

Substituir todos os ícones Material (`Icons.*`) do app por um conjunto próprio da Workin, no mesmo estilo dos ícones já usados na landing page (appworkin.com.br): traço com pontas arredondadas e, nos ícones de conteúdo, uma "mancha" de cor deslocada atrás do desenho. O objetivo é deixar o app mais humano, menos genérico e visualmente coerente com o site.

**Situação atual:** 431 usos de `Icons.*` em 58 arquivos, com ~150 variações (contando `_outlined`/`_rounded`), que se reduzem a ~100 ícones distintos após consolidar duplicatas.

**Sucesso significa:**
- Nenhum `Icons.` restante em `lib/` (exceto as exceções listadas abaixo).
- Todos os ícones vêm de um único widget, `WorkinIcon`.
- Os ícones de serviço e de recursos são idênticos aos do site.
- `flutter analyze` e `flutter test` limpos, e as telas de cada fase conferidas no emulador.

## Decisões

| Decisão | Escolha | Motivo |
|---|---|---|
| Estilo | Dois níveis: **ilustrado** (traço + mancha) para conteúdo; **linha** (só traço) para controles | A mancha em ícones de 16–24px (setas, X, olho) vira ruído e prejudica a leitura |
| Formato | Arquivos `.svg` + `flutter_svg` (já é dependência, `^2.0.16`) | Fácil de editar, compartilhável com o site, cor controlada pelo tema |
| Entrega | 4 fases por área do app, um PR por fase | PRs pequenos, revisão de desenho por lote |
| Nomes | Português, `snake_case` no arquivo e `camelCase` no enum | Segue a convenção do domínio (ver CLAUDE.md do workspace) |
| Tema escuro | Não suportado (o app só tem tema claro hoje) | YAGNI; `accentColor` cobre os cards escuros |

## Arquitetura

### Arquivos

```
tool/icones/
  gerar_icones.py         # gera todos os SVGs (fonte da verdade dos desenhos)
assets/icons/
  ilustrados/<nome>.svg   # traço (currentColor) + mancha (cor fixa de acento)
  linha/<nome>.svg        # só traço (currentColor)
lib/core/widgets/
  workin_icon.dart        # enum WorkinIcons + widget WorkinIcon
lib/core/debug/
  icon_gallery_screen.dart  # galeria de revisão (só em debug)
test/core/widgets/
  workin_icon_test.dart
```

`pubspec.yaml` ganha `assets/icons/ilustrados/` e `assets/icons/linha/` na lista de assets (subpastas não são incluídas automaticamente por `assets/icons/`).

### SVGs

- `viewBox="0 0 48 48"`, `fill="none"`, `stroke="currentColor"`, `stroke-linecap="round"`, `stroke-linejoin="round"`, o mesmo frame dos ícones do site (`components/service-icons.tsx` na landing page).
- **Espessura do traço:** `stroke-width="3"` nos ilustrados e `"3.5"` nos de linha. O site usa 2 porque mostra os ícones a 48–56px; no app eles aparecem a 18–24px, e com 2 o traço ficava com ~1px (validado em protótipo).
- **Fonte dos desenhos:** `tool/icones/gerar_icones.py` gera todos os SVGs. Ele converte os 24 ícones do site (lendo os `.tsx` da landing page) e contém os desenhos novos. Para criar ou ajustar um ícone, edite o script e rode de novo; não edite os `.svg` à mão.
- **Mancha:** elemento(s) com `fill="#D98CF0"` e `stroke="none"`, desenhados antes do traço. É um lilás médio derivado do `AppColors.primary` (`#8A05BE`), com contraste suficiente sobre `AppColors.background` (`#F6F6F4`) e sobre `surface` branco. O valor final é validado na galeria.
- **Máscaras** (como o relógio sobre o calendário): `fill="#FFFFFE"`, que vira branco por padrão. Sobre superfícies escuras, passe `maskColor` com a cor do fundo; o widget troca essa cor via `ColorMapper`.
- Os ícones do nível linha não têm mancha nem máscara.

### Widget `WorkinIcon`

```dart
enum WorkinIcons {
  // ilustrados
  eletricista('ilustrados/eletricista'),
  // ...
  // linha
  chevronDireita('linha/chevron_direita', isLinha: true),
  // ...
  ;
  const WorkinIcons(this.path, {this.isLinha = false});
  final String path;
  final bool isLinha;
  String get asset => 'assets/icons/$path.svg';
}

class WorkinIcon extends StatelessWidget {
  const WorkinIcon(this.icon, {super.key, this.size, this.color, this.accentColor, this.semanticLabel});
  final WorkinIcons icon;
  final double? size;          // padrão: IconTheme.of(context).size ?? 24
  final Color? color;          // traço; padrão: IconTheme.of(context).color
  final Color? accentColor;    // mancha; padrão: a cor do arquivo
  final Color? maskColor;      // recorte (#FFFFFE); padrão: branco
  final String? semanticLabel; // acessibilidade; null = decorativo
}
```

- O tamanho e a cor padrão vêm do `IconTheme`, como o `Icon` do Flutter. Como no `Icon`, o desenho fica numa caixa do tamanho pedido e centralizado, então não estica quando o pai força uma caixa maior (por exemplo, `prefixIcon`). Assim o widget funciona sem ajuste dentro de `IconButton`, `ListTile`, `NavigationBar`, `InputDecoration.prefixIcon` etc.
- O traço é aplicado via `SvgTheme(currentColor: color)`.
- O `accentColor` troca a mancha via `ColorMapper` do `flutter_svg` 2.x, mapeando `#D98CF0` para a cor pedida. É usado em cards escuros e em estados de sucesso (mancha verde).
- Com `semanticLabel` nulo, o widget é envolvido em `ExcludeSemantics`. Com label, recebe `Semantics(label: ...)`.
- Opacidade: respeita `IconTheme.of(context).opacity` quando presente, no traço e na mancha.

### Pontos que hoje dependem de `IconData`

- **Funções que devolvem `IconData`** (como `_iconForCategory` em `client_home_screen.dart` e `create_request_screen.dart`, e mapas de status em `orders_list_screen.dart`) passam a devolver `WorkinIcons`.
- **Componentes de `core/widgets` que recebem `IconData` como parâmetro** passam a receber `WorkinIcons`, com os chamadores atualizados na mesma fase.
- **APIs do Flutter que exigem `IconData`** (raros, como `NavigationDestination`, que aceita `Widget`): usar o parâmetro `Widget`. Se algum só aceitar `IconData`, documentar como exceção.

## Mapeamento Material → Workin

**Nível:** I = ilustrado, L = linha. Variações `_outlined`/`_rounded`/`_sharp` seguem o ícone base.

### Já desenhados (vêm do site)

| Material | WorkinIcons | Nível |
|---|---|---|
| electrical_services | eletricista | I |
| plumbing | encanador | I |
| format_paint | pintor | I |
| construction | pedreiro | I |
| carpenter | marceneiro | I |
| ac_unit | arCondicionado | I |
| grass, yard | jardineiro | I |
| cleaning_services | limpeza | I |
| notifications | sino | I |
| calendar_today, today | agenda | I |
| lock, lock_outline | cadeado | I |
| badge | documentoVerificado | I |
| chat_bubble, chat_bubble_outline | chat | I |
| star (destaque, não nota) | estrela | I |
| gavel | balanca | I |
| list_alt | prancheta | I |
| inbox | propostas | I |
| bolt, flash_on | raio | I |
| verified_user, shield | escudo | I |
| check_circle, task_alt | check | I |

Os ícones `mecanico`, `mudancas`, `conversa` e `carteira` também entram no enum, por serem do site, mesmo sem uso atual no app.

### Novos ilustrados

| Material | WorkinIcons |
|---|---|
| handyman, home_repair_service | reparos |
| pest_control | dedetizacao |
| key | chaveiro |
| chair | montador |
| computer | informatica |
| category | categoria |
| location_on, pin_drop | localizacao |
| add_location_alt | adicionarLocal |
| location_off | semLocalizacao |
| location_city, apartment, domain | predio |
| map | mapa |
| signpost | endereco |
| schedule, timer | relogio |
| hourglass_top, hourglass_empty | ampulheta |
| event_available | agendaConfirmada |
| receipt_long, receipt | recibo |
| description | documento |
| edit_note | anotacao |
| attach_money, payments | dinheiro |
| credit_card | cartao |
| account_balance | banco |
| handshake | acordo |
| emoji_events | trofeu |
| workspace_premium | premio |
| verified | seloVerificado |
| auto_awesome | ia |
| wifi_off | semConexao |
| search_off | semResultados |
| error_outline | erro |
| cancel | cancelado |
| block | bloqueado |
| gpp_bad | escudoAlerta |
| help_outline | ajuda |
| info_outline | info |
| person, person_outline, account_circle, face | usuario |
| person_off | usuarioBloqueado |
| home | casa |
| email, mail_outline | email |
| mark_email_read | emailLido |
| mark_email_unread | emailNovo |
| lock_reset | redefinirSenha |
| phone | telefone |
| smartphone | celular |
| tablet | tablet |
| public | globo |
| label_outline, tag | etiqueta |
| numbers, pin | codigo |
| notifications_off | semNotificacoes |
| work_outline | trabalho |
| flag | denunciar |
| thumb_down | negativo |
| image | imagem |
| broken_image | imagemQuebrada |
| photo_camera, camera_alt | camera |
| photo_library | galeria |
| add_photo_alternate | adicionarFoto |

### Linha (controles)

| Material | WorkinIcons |
|---|---|
| add | mais |
| add_circle_outline | maisCirculo |
| remove_circle_outline | remover |
| arrow_back, arrow_back_ios_new | voltar |
| arrow_forward | avancar |
| arrow_upward | setaCima |
| arrow_downward | setaBaixo |
| chevron_left | chevronEsquerda |
| chevron_right | chevronDireita |
| keyboard_arrow_down | chevronBaixo |
| close | fechar |
| check | confirmar |
| done | enviado |
| done_all | lido |
| delete_outline | excluir |
| edit | editar |
| search | buscar |
| tune | filtros |
| refresh | atualizar |
| more_horiz | maisOpcoes |
| send | enviar |
| visibility, remove_red_eye | mostrar |
| visibility_off | ocultar |
| mic | microfone |
| logout | sair |
| upload | upload |
| my_location | minhaLocalizacao |
| circle | ponto |
| radio_button_unchecked | radioVazio |
| star (nota/avaliação) | estrelaCheia |
| star_outline (nota) | estrelaVazia |
| star_half | estrelaMeia |

Para `star`/`star_outline`: em linhas de nota (1–5 estrelas) usar os ícones de linha; quando a estrela é ilustração de destaque (por exemplo, a CTA "avalie o serviço"), usar `estrela` ilustrada. A decisão é tomada por uso, durante a troca.

As estrelas de nota preenchidas usam `fill="currentColor"` no próprio SVG, para que a cor aplicada hoje pelo `StarRating` (`AppColors.primary` nas cheias, `AppColors.border` nas vazias) continue funcionando.

### Exceções (ficam fora deste projeto)

| Material | Motivo |
|---|---|
| g_mobiledata | Representa o "Entrar com Google". Deve ser o logo oficial do Google, com as regras de marca deles, e não um ícone desenhado. Fica como está; a troca pelo logo oficial é uma tarefa separada. |
| pix | O logo do Pix tem manual de marca do Banco Central. Fica como está; a troca pelo logo oficial é uma tarefa separada. |

## Fases

Cada fase desenha os ícones que ainda faltam para as suas áreas, mostra os desenhos na galeria para aprovação, troca os usos e abre um PR para `develop`.

| Fase | Áreas (`lib/`) | Inclui |
|---|---|---|
| 1 | `core/widgets`, `core/router`, `features/home`, `features/auth` | Widget, enum, galeria, teste, todos os ícones de **linha**, os 24 do site e os ilustrados usados nessas áreas |
| 2 | `features/orders`, `features/proposals`, `features/requests`, `features/schedule` | Ilustrados restantes dessas áreas |
| 3 | `features/chat`, `features/notifications`, `features/reviews`, `features/providers`, `features/discovery` | Idem |
| 4 | `features/profile`, `features/wallet`, `features/disputes` | Idem, mais uma varredura final: `grep -rn "Icons\." lib` deve listar só as exceções |

## Testes

- **`test/core/widgets/workin_icon_test.dart`:**
  - para cada valor de `WorkinIcons`, o arquivo `asset` existe no disco;
  - cada SVG ilustrado contém a cor de acento e cada SVG de linha não contém;
  - o widget renderiza com o tamanho e a cor herdados do `IconTheme`.
- **Galeria:** a tela `IconGalleryScreen` mostra todos os ícones em 24px e 48px, em fundo claro e escuro. Fica acessível só em `kDebugMode`, por uma rota de debug, e é usada para aprovar os desenhos de cada fase.
- **Em toda fase:** `flutter analyze` e `flutter test`, mais execução no emulador para conferir visualmente as telas da fase.

## Fora de escopo

- Logos de marca de terceiros (Google, Pix).
- Ícone do app (launcher) e splash screen.
- Animações de ícone.
- Tema escuro.
- Alterações no site. Se um ícone do app for melhorado, levar a mudança para o site é uma tarefa separada.
