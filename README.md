# Workin (app mobile)

App Flutter do marketplace Workin — clientes e prestadores de servicos.

## Pre-requisitos

- Flutter 3.10+
- [api_backend](https://github.com) rodando em `http://localhost:8000`
- [searchIA](../searchIA/searchIA) acessivel pelo api_backend (busca inteligente)

## Configuracao de rede

O app usa `dart-define` para apontar somente para o backend:

| Variavel | Padrao (emulador Android) | Descricao |
|----------|---------------------------|-----------|
| `API_BASE_URL` | `https://api.appworkin.com.br/api/v1` | API principal e proxy da IA |

**Emulador Android:** use `10.0.2.2` para acessar o localhost do PC.

**Celular fisico:** use o IP da maquina na mesma rede Wi-Fi.

```powershell
flutter run `
  --dart-define=API_BASE_URL=http://192.168.0.101:8000/api/v1
```

## Funcionalidades de IA

A IA roda no microservico **searchIA** (Groq GPT-OSS 20B). O app envia as solicitacoes ao api_backend, que atua como proxy autenticado.

```text
App Flutter  ->  api_backend (:8000)  ->  searchIA (:8001)  ->  Groq API
                       ^                    |
                       +--------------------+
                         contexto e historico
```

| Tela | Endpoint no api_backend | Comportamento |
|------|-------------------|---------------|
| Home (cliente) | `POST /assistant/search/providers` | Texto + prestadores sugeridos |
| Busca | `POST /assistant/search/providers` | Lista REST + extras sugeridos pela IA |
| Nova solicitacao | `POST /assistant/request-drafts` | Preenche titulo, descricao, urgencia e categoria |

Sessoes de busca sao persistentes por usuario (`user-{id}-search` / `user-{id}-home`).

## Executar

```powershell
flutter pub get
flutter run
```

## Testes

```powershell
flutter test
```
