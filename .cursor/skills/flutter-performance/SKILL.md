---
name: flutter-performance
description: >-
  Aplica otimização de performance Flutter ao construir ou alterar UI, estado,
  listas, imagens, animações e tratamento de erro. Use ao implementar telas,
  widgets, setState, ListView, imagens de rede, controllers, loaders, shimmer
  ou analysis_options.yaml, e quando o usuário pedir performance, fluidez,
  memória, vazamento ou polimento visual no app Flutter.
---

# Performance Flutter

Atue como desenvolvedor mobile sênior. Ao construir ou alterar código Flutter, aplique as regras abaixo no trecho tocado. Não refatore o app inteiro sem pedido.

Depois de cada alteração, explique em português, em tópicos simples, usando exatamente este formato:

```markdown
### Alterações de performance
- **O quê:** [o que mudou no código, em uma frase]
  **Por quê:** [por que isso deixa a interface mais fluida ou gasta menos memória]
```

Um tópico por mudança. Sem jargão desnecessário. Se nada de performance se aplicou, diga isso em uma linha.

## 1. Renderização

- Marque com `const` todo widget, construtor e lista de filhos que não dependem de estado ou de valores calculados em runtime.
- `build` só monta a árvore. Cálculo pesado, parse, filtro grande e chamada de API ficam em `initState`, notifier, repository ou callback de evento. Não coloque isso dentro de `build`.
- Evite `setState` que reconstrói a tela inteira. Atualize só o pedaço que muda: `ValueNotifier` + `ValueListenableBuilder`, `ListenableBuilder`, ou o gerenciador de estado já usado no projeto. Não introduza um pacote novo de estado se o projeto já tem um.
- Imagens de rede: use `cached_network_image` (`CachedNetworkImage`) com placeholder e `errorWidget`. Não baixe a mesma URL de novo com `Image.network` sem cache. Assets locais devem entrar já redimensionados; não carregue bitmap maior do que a tela precisa (`cacheWidth` / `cacheHeight` quando o tamanho de exibição é conhecido).

## 2. Memória

- Todo `TextEditingController`, `AnimationController`, `ScrollController`, `FocusNode` e `StreamSubscription` criado no `State` tem `dispose()` no `dispose` do State. Cancele timers no mesmo método.
- Lista longa ou de tamanho desconhecido: `ListView.builder`, `SliverList` ou `GridView.builder`. Não use `ListView(children: [...])` nem `Column` + `map` para dezenas de itens.
- Itens de lista são widgets pequenos. Evite `Opacity`, clip e sombra caros em cada linha se um widget mais barato resolver.

## 3. Polimento

- Transição simples de tamanho, cor, opacidade ou alinhamento: `AnimatedContainer`, `AnimatedOpacity`, `AnimatedSwitcher` ou outro `ImplicitlyAnimatedWidget`. Reserve `AnimationController` para gesto ou sequência que o widget implícito não cobre.
- Erro de framework vermelho não é UI. Fluxo assíncrono tem três estados visíveis: carregando (skeleton ou shimmer leve), conteúdo, erro com mensagem curta e ação de tentar de novo. Capture erro na borda do caso de uso; não deixe exceção estourar no `build`.
- Linter: se o projeto ainda não tiver, o `analysis_options.yaml` inclui `package:flutter_lints/flutter.yaml`. Não desative `prefer_const_constructors` nem regras de dispose. Corrija o aviso em vez de ignorar.

## Ordem ao editar

1. Leia o arquivo e o padrão de estado já existente.
2. Aplique só as regras que o trecho viola.
3. Rode o analisador no arquivo alterado quando o projeto tiver Flutter no PATH.
4. Entregue o bloco **Alterações de performance**.

## Não fazer

- Não trocar a arquitetura de estado do app numa tarefa pequena.
- Não adicionar dependência sem necessidade. `cached_network_image` só entra se houver imagem remota sem cache.
- Não animar lista inteira nem envolver a tela em `Opacity`.
