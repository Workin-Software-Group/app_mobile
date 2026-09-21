# Workin (app mobile)

App Flutter do marketplace Workin — clientes e prestadores de servicos.

## Pre-requisitos

- Flutter 3.10+
- [api_backend](https://github.com) rodando em `http://localhost:8000`
- [searchIA](../searchIA/searchIA) rodando em `http://localhost:8001` (busca inteligente)

## Configuracao de rede

O app usa `dart-define` para apontar aos backends:

| Variavel | Padrao (emulador Android) | Descricao |
|----------|---------------------------|-----------|
| `API_BASE_URL` | `http://10.0.0.109:8000/api/v1` | API principal |
| `SEARCH_IA_BASE_URL` | `http://10.0.2.2:8001` | Microservico searchIA (sem `/api/v1`) |

**Emulador Android:** use `10.0.2.2` para acessar o localhost do PC.

**Celular fisico:** use o IP da maquina na mesma rede Wi-Fi.

```powershell
flutter run `
  --dart-define=API_BASE_URL=http://192.168.0.101:8000/api/v1 `
  --dart-define=SEARCH_IA_BASE_URL=http://192.168.0.101:8001
```

## Funcionalidades de IA

A IA roda no microservico **searchIA** (Groq Llama 3.1 8B). O app apenas envia prompts e renderiza respostas.

```text
App Flutter  ->  searchIA (:8001)  ->  api_backend (:8000)  ->  PostgreSQL
                      |
                      +-> Groq API
```

| Tela | Endpoint searchIA | Comportamento |
|------|-------------------|---------------|
| Home (cliente) | `POST /search/providers` | Texto + prestadores sugeridos |
| Busca | `POST /search/providers` | Lista REST + extras sugeridos pela IA |
| Nova solicitacao | `POST /chat/request-drafts` | Preenche titulo, descricao, urgencia e categoria |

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
