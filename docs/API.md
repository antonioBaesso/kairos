# API do servidor

Respostas em JSON (UTF-8). Erros têm o formato `{"erro": "mensagem"}`.
A exceção é o pedido HTTP malformado, recusado antes de chegar à API com 400 em texto puro.

| Status | Quando |
|---|---|
| 400 | parâmetro ausente ou inválido; a mensagem diz qual |
| 404 | endereço não existe |
| 429 | mais de 60 pedidos por minuto do mesmo IP em `/v1`; `Retry-After` diz quantos segundos esperar |
| 500 | defeito no servidor, sem detalhes na resposta |
| 503 | a fonte de lugares está fora do ar |

## `GET /health`

`200 {"status":"ok"}`. Não conta no limite de pedidos.

## `GET /v1/pontos`

| Parâmetro | Obrigatório | Valor |
|---|---|---|
| `lat` | sim | -90 a 90 |
| `lng` | sim | -180 a 180 |
| `raio` | não | metros, inteiro de 100 a 20000; padrão 3000 |
| `categorias` | não | lista separada por vírgula: `balada`, `bar`, `restaurante`, `cinema`, `turismo`; padrão: todas |

```json
{
  "atualizadoEm": "2026-12-27T23:30:00.000Z",
  "demonstracao": true,
  "atribuicoes": [],
  "pontos": [
    {
      "id": "demo-bar-do-patio",
      "nome": "Bar do Pátio",
      "categoria": "bar",
      "lat": -23.5601,
      "lng": -46.6565,
      "endereco": "Al. Santos · Bela Vista, São Paulo",
      "foto": "demo:bar",
      "horario": {
        "fusoMinutos": -180,
        "periodos": [{ "dia": 1, "abre": "17:00", "fecha": "00:00" }]
      },
      "programacao": [
        {
          "titulo": "Jazz no pátio",
          "descricao": "Trio ao vivo no pátio, com mesas ao ar livre e bons drinques.",
          "inicio": "2026-12-27T23:00:00.000Z",
          "fim": "2026-12-28T01:00:00.000Z"
        }
      ]
    }
  ]
}
```

- Os lugares vêm do mais perto ao mais longe.
- `endereco`, `foto` e `horario` podem ser `null`: a fonte não informou. O app não deve deduzir o valor.
- `foto` é um endereço web ou `demo:<nome>`, uma imagem de exemplo que já vem no app.
- `horario.dia` vai de 1 (segunda) a 7 (domingo), na hora local do lugar. Se `fecha` não for maior que `abre`, o
  período termina no dia seguinte.
- `demonstracao` verdadeiro indica lugares fictícios: o app precisa mostrar o selo "Demonstração".
- `atribuicoes` traz os créditos que o app precisa mostrar.
- `atualizadoEm`, `inicio` e `fim` estão em UTC.

## Privacidade

O log guarda rota, status e duração. A consulta, onde vai a coordenada, nunca é registrada; pedidos fora das rotas
acima aparecem só como `(rota desconhecida)`.
