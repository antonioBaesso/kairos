# Servidor do Kairos

```bash
PORT=8080 dart run bin/server.dart
```

Com Docker: `docker build -t kairos-servidor .`. O passo a passo está em
[`docs/COMO_RODAR.md`](../docs/COMO_RODAR.md).

O contrato está em [`docs/API.md`](../docs/API.md).

| Variável | Para quê |
|---|---|
| `PORT` | porta; padrão 8080 |
| `DEMO` | `true` troca as fontes reais por lugares fictícios |
| `TICKETMASTER_API_KEY` | liga os eventos; sem ela, só há lugares do OpenStreetMap |
| `DATABASE_URL` | Postgres dos comentários; sem ele, não há comentários |
| `SEGREDO_DA_MODERACAO` | liga a moderação dos comentários |
| `FIREBASE_PROJECT_ID` | com `SEGREDO_DE_CONTA`, aceita comentários de quem entrou numa conta |
| `SEGREDO_DE_CONTA` | 32 caracteres ou mais; faz o pseudônimo das contas. Trocá-lo separa as contas dos comentários delas |
| `GROQ_API_KEY` | liga a IA do app; sem ela, o app responde no modo básico |
| `GROQ_MODEL` | modelo da Groq; padrão `openai/gpt-oss-120b` |
