# Perfil, navegação e logo — design

**Data:** 2026-10-11
**Status:** aguardando revisão
**Relacionado:** `docs/superpowers/specs/2026-10-11-workin-icons-design.md` (ícones Workin; a Fase 3 segue aquele documento)

## Objetivo

Deixar o app com cara mais profissional e mais próxima das referências do usuário (tela de Perfil em lista do iFood), em quatro frentes:

1. **Logo novo** em todo o app: ícone do aplicativo, splash e login.
2. **Barra de navegação** só com ícones, em negrito, com a aba ativa em roxo.
3. **Tela de Perfil** redesenhada no padrão de lista das referências, com um card de próximo passo.
4. **Confirmação de saída** em folha inferior (bottom sheet), no padrão das referências.

A Fase 3 dos ícones (Chat, Notificações, Avaliações, Prestadores, Busca) segue a spec de ícones e tem plano próprio.

**Sucesso significa:**
- Nenhuma referência aos logos antigos (`workin_logo.png`, `Workin_logo22.png`).
- O ícone do app no Android e no iOS é o novo.
- A barra de navegação não mostra texto, mas continua acessível (leitor de tela e tooltip).
- O Perfil mantém todas as opções que existem hoje, no novo visual.
- `flutter analyze` sem avisos novos e `flutter test` sem falhas novas. Telas conferidas em renderização, e no aparelho pelo usuário.

## Decisões

| Decisão | Escolha | Motivo |
|---|---|---|
| Entrega | 3 PRs: (a) logo + navegação, (b) Perfil + saída, (c) Fase 3 dos ícones | Revisão mais fácil; (a) e (b) não dependem um do outro |
| Spec | Commit de documentação na base das três branches | Cada PR leva a spec junto |
| Card de destaque no Perfil | "Próximo passo", reaproveitando a lógica de completude que já existe (`_UserCard._completion` / `_nextRoute`) | Pedido do usuário; evita lógica nova |
| Ícones em negrito na barra | Variantes `negrito/` geradas pelo `gerar_icones.py` (traço 4) só para os 5 ícones da barra | Espessura vem do SVG; não dá para engrossar em tempo de execução |
| Versão no rodapé do Perfil | Dependência `package_info_plus` | Lê a versão real do build em vez de valor fixo |
| Cor do botão "Confirmar" na saída | `AppColors.primary` (roxo) | Segue a referência (cor da marca) e a identidade do app |

## 1. Logo

**Arquivos de origem** (enviados pelo usuário):
- **Ícone do app:** símbolo com fundo branco e quadrado arredondado.
- **Símbolo em fundo branco:** traço preto.
- **Símbolo em fundo preto:** traço branco.

**Assets gerados** (por script Python com Pillow, guardado em `tool/logo/gerar_logo.py`):

| Arquivo | Uso | Como |
|---|---|---|
| `assets/images/logo_simbolo.png` | Login (fundo claro) | Símbolo preto, fundo transparente, recortado e centralizado em 512×512 |
| `assets/images/logo_simbolo_branco.png` | Splash (fundo escuro) | Mesmo símbolo em branco, transparente |
| `assets/icon/app_icon.png` | Ícone do app (iOS e Android legado) | Símbolo preto centralizado em fundo branco 1024×1024, com ~22% de margem (o sistema aplica a máscara arredondada) |
| `assets/icon/app_icon_foreground.png` | Ícone adaptativo do Android | Símbolo preto em 1024×1024 transparente, dentro da área segura (círculo de 66dp numa tela de 108dp, considerando o inset de 16% do plugin) |

`pubspec.yaml` → `flutter_launcher_icons`: adicionar `adaptive_icon_background: "#FFFFFF"` e `adaptive_icon_foreground: "assets/icon/app_icon_foreground.png"`. Os ícones nativos (`android/app/src/main/res/mipmap-*`, `ios/Runner/Assets.xcassets/AppIcon.appiconset`) são gerados com `dart run flutter_launcher_icons` e commitados.

O fundo transparente se obtém a partir da luminância da imagem: traço escuro = opaco. É o mesmo método usado na landing page (`public/logo-mark.png`).

**Telas:**
- **Splash** (`splash_screen.dart`): `logo_simbolo_branco.png` no lugar de `workin_logo.png`.
- **Login** (`login_screen.dart`): `logo_simbolo.png`.
- Os tamanhos e o texto "workin." ao lado continuam como estão.

**Limpeza:** remover `assets/images/workin_logo.png` e `assets/images/Workin_logo22.png` quando não houver mais referência.

## 2. Barra de navegação (`lib/core/widgets/app_shell.dart`)

- **Sem texto:** some o `AnimatedDefaultTextStyle` com o rótulo, e o botão fica só com o ícone, centralizado verticalmente.
- **Ícones em negrito:** `_NavItem.icon` passa a usar os novos valores `WorkinIcons.casaNegrito`, `pranchetaNegrito`, `reciboNegrito`, `chatNegrito` e `usuarioNegrito`, gerados em `assets/icons/negrito/` a partir dos mesmos desenhos com `stroke-width="4"`. Tamanho do ícone: 26.
- **Cores:** ativo em `AppColors.primary`; inativo em `AppColors.textSecondary` (`#6B6B6B`), mais escuro que o `textTertiary` atual para compensar a falta do texto.
- **Acessibilidade:** cada botão ganha `Tooltip(message: label)` e `Semantics(label: label, selected: selected, button: true)` — sem `tooltip:` na semântica, para o leitor de tela não repetir o nome. O `_NavItem.label` continua existindo, só não é desenhado.
- **Altura:** a altura e o formato flutuante da barra continuam como estão.

**Testes:**
- a barra não mostra os rótulos como `Text`;
- cada botão tem a semântica com o rótulo e o estado selecionado;
- o ícone ativo usa a cor primária.

## 3. Tela de Perfil (`lib/features/profile/screens/profile_screen.dart`)

**Estrutura, de cima para baixo:**

1. **Título** "Perfil" (28, w700) alinhado à esquerda, abaixo da área segura. O título "Minha conta" atual sai.
2. **Cabeçalho:**
   - avatar circular de 72 (`AppAvatar` existente) com borda `AppColors.border`;
   - à direita, nome (22, w700) e, abaixo, "Cliente" ou "Prestador" (14, `textSecondary`);
   - toque no cabeçalho → `/profile/edit`.
3. **Card de próximo passo** (widget novo `_ProximoPassoCard`):
   - Borda de 1px `AppColors.border`, raio 16, padding 16.
   - À esquerda, ícone ilustrado de 48 dentro de um quadrado `AppColors.primaryLight` com raio 12:
     - `usuario` para dados pessoais;
     - `localizacao` para endereço;
     - `documentoVerificado` para KYC.
   - No meio: título "Perfil {n}% completo" e o texto do passo:
     - "Adicione seu telefone e foto";
     - "Cadastre um endereço";
     - "Verifique sua identidade".
   - À direita, "Completar ›" em `AppColors.primary` (w600).
   - Embaixo, `LinearProgressIndicator` (altura 4, raio 2) com o valor `n/100`.
   - Leva para a rota do `_nextRoute` atual.
   - **Visibilidade:** some quando a completude é 100 e, no caso do prestador, o KYC está `aprovado`.
   - A lógica de completude sai de `_UserCard` para uma função pura testável: `ProximoPasso? proximoPassoDoPerfil(UserModel user, {required bool isProvider, int? addressesCount, KycStatus? kyc})` em `lib/features/profile/utils/proximo_passo.dart`.
4. **Lista de opções:**
   - Todas as seções e itens atuais, na mesma ordem.
   - O nome da seção vira um rótulo discreto (13, w600, `textTertiary`, com espaço acima).
   - Cada item (novo `_LinhaPerfil`) tem:
     - altura mínima de 72 e padding horizontal de 20;
     - ícone de traço de 26 à esquerda, na cor `textPrimary`;
     - título (16, w600) e subtítulo (14, `textSecondary`, até 2 linhas);
     - à direita, selo opcional (`_Selo`, texto 12 em pílula: verde para "Verificado", amarelo para "Pendente", cinza para o resto) e o ícone de linha `chevronDireita` de 18 em `textTertiary`;
     - linha divisória de 1px `AppColors.divider`, recuada 20 dos dois lados.
   - Itens com interruptor (`_ToggleItem`) mantêm o interruptor no lugar da seta.
5. **Sair:** linha no mesmo padrão, com o ícone de linha `sair`, título "Sair" e sem subtítulo nem seta. Abre a confirmação (seção 4).
6. **Rodapé:** "Versão {version} ({buildNumber})" em 13, `textTertiary`, lido com `package_info_plus`.

O que sai: o cartão roxo em degradê (`_UserCard`) e o visual em cards das seções (`_Section` / `_MenuRow`). A lógica de completude do `_UserCard` é preservada na função da etapa 3.

**Testes:**
- `proximoPassoDoPerfil`: os casos de completude e rota (telefone ou foto faltando, sem endereço no cliente, KYC no prestador, tudo completo → `null`);
- widget: o Perfil mostra o card quando há próximo passo e esconde quando não há;
- "Sair" abre a folha de confirmação.

## 4. Confirmação de saída

Widget novo e reutilizável: `lib/core/widgets/confirmacao_sheet.dart`, com `Future<bool> mostrarConfirmacao(BuildContext, {required String titulo, required String mensagem, String confirmar = 'Confirmar', String cancelar = 'Cancelar'})`.

- **Folha:** `showModalBottomSheet` com fundo branco, cantos superiores de raio 24 e padding de 24 (mais a área segura inferior).
- **Conteúdo:**
  - `IconButton` com `WorkinIcons.fechar` no topo à esquerda;
  - título (22, w700);
  - mensagem (16, `textSecondary`);
  - `ElevatedButton` "Confirmar" na largura toda, altura 52, `AppColors.primary`, raio 12;
  - `TextButton` "Cancelar" em `AppColors.primary`.
- **Retorno:** `true` ao confirmar; `false` ao cancelar, tocar no X ou fechar arrastando.
- **No Perfil:**
  - título "Tem certeza que deseja sair?";
  - mensagem "Você vai precisar entrar com seu e-mail e senha novamente.";
  - ao confirmar, mantém o fluxo atual (`authProvider.notifier.logout()` e a navegação que já existe).

**Testes:**
- confirmar retorna `true`;
- cancelar retorna `false`;
- o X retorna `false`.

## 5. Fase 3 dos ícones

Segue a spec de ícones, com plano próprio:
- **Áreas:** `lib/features/chat`, `notifications`, `reviews`, `providers`, `discovery` (105 usos).
- **Novos ilustrados:** `adicionarFoto`, `trabalho`, `etiqueta`, `semResultados`, `semNotificacoes`, `denunciar`.
- **Equivalências do script que dependem do contexto:** antes de rodar o script, revisar as entradas `key`, `inbox`, `home`, `computer` e `chair` do `tool/icones/trocar_icones.py`.

## Fora de escopo

- O splash nativo do Android/iOS (antes do Flutter iniciar).
- Telas do Perfil além da principal (editar dados, endereços, segurança): não mudam.
- Ícones das Fases 4 (perfil interno, carteira, disputas).
- Modo escuro.
