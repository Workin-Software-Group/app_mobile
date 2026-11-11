---
name: token-economy
description: >-
  Reduz tokens em tarefas e verificações: leitura estreita, ferramentas em
  lote, uma checagem e resposta curta. Use em toda implementação, correção,
  revisão, teste ou verificação com Composer, Grok ou Claude Opus, e quando
  o usuário mencionar tokens, custo, economia ou contexto.
---

# Economia de tokens

Aplique em toda tarefa e em toda verificação. Não cite esta skill na resposta.

Outra skill com formato de resposta fixo prevalece nesse formato. Corte o resto.

## Ler menos

- Defina o arquivo e o comportamento a mudar. Busque com Grep ou Glob. Leia só o intervalo de linhas que vai editar ou citar.
- Arquivo grande: `offset` e `limit`. Não leia o arquivo inteiro para achar um símbolo.
- Não releia arquivo já carregado neste turno.
- Não abra arquivo vizinho, doc ou outra skill se a edição não depender deles.
- No terminal, traga o sinal: código de saída, nome do teste que falhou, linha do erro. Não despeje o log no contexto.

## Mudar menos

- Junte buscas independentes no mesmo turno.
- Menor edição que resolve a tarefa. Sem refactor lateral, comentário ou doc novo.
- Verifique uma vez, no caminho que mudou. Check ok encerra o ciclo. Não varra o repositório de novo nem repita o mesmo comando.
- Checagem obrigatória continua (teste, lint, browser em mudança de UI). Limite-a ao que mudou.

## Responder menos

- A primeira frase é o resultado. Depois, só a evidência que o sustenta.
- Cite as linhas alteradas, não o arquivo inteiro.
- Sem recontar o plano, sem narrar ferramenta por ferramenta, sem listar o que ficou intocado.

## Parar

- Tarefa feita e checada: encerre o turno.
- Bloqueio real: uma pergunta.
