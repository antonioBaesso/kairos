# API do servidor

Respostas em JSON (UTF-8). Erros têm o formato `{"erro": "mensagem"}`.
A exceção é o pedido HTTP malformado, recusado antes de chegar à API com 400 em texto puro.

| Status | Quando |
|---|---|
| 400 | parâmetro ausente ou inválido; a mensagem diz qual |
| 404 | endereço não existe |
| 429 | mais de 60 pedidos por minuto do mesmo IP em `/v1`, ou de 10 em `/v1/assistente` e `/v1/roteiro` somados; `Retry-After` diz quantos segundos esperar |
| 500 | defeito no servidor, sem detalhes na resposta |
| 503 | a fonte de lugares está fora do ar, há transmissões demais abertas ou o assistente não respondeu |

**Língua.** Os textos feitos para a pessoa (perguntas, motivos, créditos, linhas de ônibus) seguem o cabeçalho
`Accept-Language`: português para `pt`, inglês para todo o resto e quando ele falta. Os nomes dos campos, os códigos e as
mensagens de erro não mudam.

## `GET /health`

`200 {"status":"ok"}`. Não conta no limite de pedidos.

## `GET /v1/pontos`

| Parâmetro | Obrigatório | Valor |
|---|---|---|
| `lat` | sim | -90 a 90 |
| `lng` | sim | -180 a 180 |
| `raio` | não | metros, inteiro de 100 a 20000; padrão 3000 |
| `alemDe` | não | metros, inteiro de 0 até menos que o `raio`; padrão 0. Só traz lugares mais longe que isso. Não vale em `/v1/pontos/stream` |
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
      "adulto": false,
      "temas": [], "fama": 0,
      "detalhes": { "telefone": null, "instagram": null, "comodidades": ["ar_livre", "wifi"], "resumo": null },
      "creditoFoto": null,
      "site": null,
      "aberto": true,
      "fusoMinutos": -180,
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

- Os lugares vêm do mais perto ao mais longe, até 40 de cada categoria.
- `aberto` é a situação em `atualizadoEm`; `null` se a fonte não informa o horário. O app recalcula com `horario`
  enquanto está sem conexão.
- `programacao` só traz o que ainda não terminou. `fim` é `null` se a fonte não informa; nesse caso, a programação sai
  da lista quando começa. `descricao` pode ser vazia.
- `fusoMinutos` é a diferença do lugar para UTC; `null` se não for conhecida.
- `endereco`, `foto` e `horario` podem ser `null`: a fonte não informou. O app não deve deduzir o valor.
- `foto` é um endereço web ou `demo:<nome>`, uma imagem de exemplo que já vem no app.
- `creditoFoto` traz `autor`, `licenca` e `pagina` (endereço web) quando a licença da foto pede crédito; o app precisa
  mostrá-los junto da foto. `autor` só é `null` em foto de domínio público.
- `horario.dia` vai de 1 (segunda) a 7 (domingo), na hora local do lugar. Se `fecha` não for maior que `abre`, o
  período termina no dia seguinte.
- `temas` diz do que o lugar trata, com mais detalhe que a categoria: `teatro`, `museu`, `arte`, `mirante`, `atracao` ou a
  cozinha no vocabulário do OpenStreetMap, como `japanese`. Até 6; vazio se a fonte não informa.
- `fama` vai de 0 a 5: 1 se o lugar tem artigo na Wikipédia e mais 1 por língua em que o OpenStreetMap traz o nome.
  Não é avaliação.
- `detalhes` ajuda a decidir a visita; o que nenhuma fonte informa vem `null` ou vazio:
  - `telefone` como a fonte o escreve, e `instagram`, só o nome do perfil;
  - `comodidades`, com os códigos `gratis`, `acessivel`, `ar_livre`, `wifi`, `vegetariano`, `vegano`, `reserva`,
    `para_viagem` e `entrega`. A falta de um código não quer dizer que o lugar não a tem;
  - `resumo`, com o `texto` do começo do artigo da Wikipédia na língua do pedido e a `pagina` dele. O texto é CC BY-SA
    4.0: o app precisa mostrar a origem com o link.
- Telefone, Instagram e site vêm do OpenStreetMap e, no que faltar, do Wikidata, para os 100 lugares mais próximos com
  item lá. O resumo é procurado para até 40 deles por língua. Se o Wikimedia falhar, os lugares vêm sem isso.
- `adulto` verdadeiro indica lugar de conteúdo sexual, que vem sem foto: o app só o mostra a quem ligar essa opção.
- `demonstracao` verdadeiro indica lugares fictícios: o app precisa mostrar o selo "Demonstração".
- `atribuicoes` traz os créditos que o app precisa mostrar, um por fonte ligada.
- `site` é o endereço web do próprio lugar (`http` ou `https`), ou `null`.
- As fotos vêm do Wikimedia Commons: a que o OpenStreetMap aponta ou, sem ela, a do lugar de mesmo nome a menos de
  200 m no Wikidata. São procuradas para até 200
  lugares por região. Se o Wikimedia falhar, os lugares vêm sem foto.
- Lugar sem foto livre e com site recebe a imagem que o próprio site publica para compartilhamento, com `licenca`
  "Site oficial", o domínio em `autor` e o site em `pagina`. Ela é procurada depois da resposta: vem na consulta seguinte
  ou no evento `mudanca`. Só vale se a página citar o nome do lugar e a imagem tiver formato, tamanho e proporção de
  foto. Só com `FOTOS_DOS_SITES=true`.
- Os lugares vêm do OpenStreetMap e ficam até 1 hora em memória (24 horas, se ele sair do ar). Com
  `TICKETMASTER_API_KEY`, os eventos das próximas 24 horas entram no lugar em que acontecem. A falha de uma fonte não
  esconde a outra. A situação de cada lugar é sempre calculada na hora da resposta.
- `atualizadoEm`, `inicio` e `fim` estão em UTC.

## `GET /v1/pontos/stream`

Os mesmos parâmetros e erros de `/v1/pontos`. Responde em `text/event-stream` e fica aberta:

- `event: completo`, uma vez, ao conectar: o mesmo corpo de `/v1/pontos`.
- `event: mudanca`, só quando algo muda: um lugar abre ou fecha, uma programação entra ou termina, um campo é
  alterado, um lugar aparece ou some.
- `: sem mudanças`, um comentário a cada 15 segundos em que nada mudou. Mostra que a conexão está viva e que a lista
  continua em dia. Depois de 45 segundos em silêncio, o app considera a conexão perdida.

```json
{
  "atualizadoEm": "2026-12-28T03:00:00.000Z",
  "alterados": [
    {
      "id": "demo-bar-do-patio",
      "nome": "Bar do Pátio",
      "categoria": "bar",
      "lat": -23.5601,
      "lng": -46.6565,
      "endereco": "Al. Santos · Bela Vista, São Paulo",
      "foto": "demo:bar",
      "adulto": false,
      "temas": [], "fama": 0,
      "detalhes": { "telefone": null, "instagram": null, "comodidades": ["ar_livre", "wifi"], "resumo": null },
      "creditoFoto": null,
      "site": null,
      "aberto": false,
      "fusoMinutos": -180,
      "horario": {
        "fusoMinutos": -180,
        "periodos": [{ "dia": 1, "abre": "17:00", "fecha": "00:00" }]
      },
      "programacao": []
    }
  ],
  "removidos": ["demo-subsolo"]
}
```

`alterados` traz os lugares inteiros, novos ou modificados. Se a fonte sair do ar, o servidor encerra a transmissão;
quem escuta reconecta, com espera crescente.

## `POST /v1/assistente`

Sugere o que fazer. O pedido:

```json
{
  "mensagem": "O que fazer hoje à noite?",
  "lat": -23.5614,
  "lng": -46.6559,
  "hora": "2026-12-27T20:30:00-03:00",
  "ids": ["demo-bar-do-patio", "demo-cine-aurora"]
}
```

- `mensagem`: de 1 a 500 caracteres. Cada pergunta é independente das anteriores.
- `lat` e `lng`: o centro do mapa.
- `hora`: a do aparelho, com o fuso.
- `ids`: até 200 lugares carregados no app. O servidor busca os dados deles na própria fonte e ignora os que não
  conhece; nome ou descrição mandados pelo app não são aceitos.

Uma resposta com IA teria este formato:

```json
{
  "modo": "ia",
  "texto": "Tem música ao vivo pertinho de você.",
  "sugestoes": [
    { "id": "demo-bar-do-patio", "motivo": "Jazz no pátio até as 22:00." }
  ]
}
```

`sugestoes` só traz ids do pedido, sem repetir, no máximo 4. Pode vir vazia.

Hoje nenhuma IA responde aqui, e a resposta é sempre `{"modo": "basico"}`: o app usa as regras locais dele e se
identifica como modo básico. A IA, da Groq, responde em `/v1/roteiro`; o app só chega aqui quando ela está sem chave ou
sem cota.

## Privacidade

O log guarda rota, status e duração. A consulta, onde vai a coordenada, nunca é registrada; pedidos fora das rotas
acima aparecem só como `(rota desconhecida)`. A pergunta ao assistente também não é registrada.

O que vai para a IA está em `/v1/roteiro`.

## `POST /v1/roteiro`

Conversa que monta um roteiro para a pessoa. O pedido:

```json
{
  "mensagem": "Hoje quero fazer algo diferente",
  "lat": -23.5614,
  "lng": -46.6559,
  "hora": "2026-12-27T13:00:00-03:00",
  "gostos": ["gosta de sushi"],
  "transporte": "publico",
  "conversa": [{ "de": "pessoa", "texto": "Oi" }, { "de": "assistente", "texto": "Oi! Bora sair?" }],
  "temRoteiro": false,
  "adultos": false,
  "favoritos": { "ids": ["osm-n123"], "usar": null, "antes": null }
}
```

- `mensagem`, `lat`, `lng` e `hora`: como em `/v1/assistente`.
- `gostos`: até 30 textos de 80 caracteres, do mais antigo ao mais novo, com o que a pessoa gosta ou não. O último
  pode dizer o que ela costuma escolher no app. O servidor não guarda nada: a memória fica no aparelho.
- `transporte`: `publico`, `carro`, `a_pe` ou `null`. Sem ele, e se a pessoa não disser, a resposta é uma pergunta.
- `conversa`: até 8 falas anteriores, de até 600 caracteres.
- `temRoteiro`: há um roteiro em `conversa` que o pedido pode ajustar.
- `adultos`: a pessoa ligou os lugares adultos nas configurações.
- `favoritos`: opcional. `ids` tem até 200 lugares, sem os que a pessoa escondeu. `usar` é o que ela respondeu para este
  roteiro, ou `null`; `antes`, o que valeu para o roteiro que `conversa` traz. O servidor não os guarda nem diz à IA
  quais lugares são favoritos.

A resposta:

```json
{
  "modo": "roteiro",
  "texto": "Um domingo de parque e sushi.",
  "opcoes": [],
  "paradas": [
    {
      "lugar": {
        "id": "osm-w1", "nome": "Parque Ibirapuera", "categoria": "turismo", "lat": -23.5874, "lng": -46.6576,
        "endereco": null, "foto": null, "site": null, "creditoFoto": null, "adulto": false, "temas": [], "fama": 0,
        "detalhes": { "telefone": null, "instagram": null, "comodidades": [], "resumo": null }, "aberto": null,
        "fusoMinutos": -180, "horario": null, "programacao": []
      },
      "chegada": "2026-12-27T18:00:00.000Z",
      "saida": "2026-12-27T20:00:00.000Z",
      "motivo": "Verde para começar o dia de um jeito diferente.",
      "trajeto": {
        "modo": "publico", "saida": "2026-12-27T17:11:00.000Z", "chegada": "2026-12-27T18:00:00.000Z",
        "linhas": ["Ônibus 6358-10"], "estimado": false
      }
    }
  ],
  "volta": null,
  "aprendido": [{ "texto": "gosta de sushi", "sensivel": false }],
  "transporte": null,
  "favoritos": null
}
```

- `modo`: `roteiro`; `pergunta`, com `opcoes` para tocar; `conversa`, só com `texto`; ou `basico`, sem mais nada,
  quando o servidor não tem a chave, a cota gratuita acabou ou o mesmo IP já fez 20 pedidos em 24 h.
- `lugar` segue o formato de `/v1/pontos`. Só há lugares que existem na fonte.
- `trajeto`: como chegar da parada anterior. `estimado` indica conta pela distância, sem horários nem trânsito.
- `volta`: o trajeto até o ponto de partida; `null` quando não foi encontrado.
- `aprendido`: gostos novos. O app só guarda os de `sensivel` verdadeiro depois do sim da pessoa.
- `transporte`: o que a pessoa disse agora, para o app guardar.
- `favoritos`: num roteiro, `usados` (há pelo menos um) ou `fora` (a pessoa não quis). Sem paradas, `perguntar`: há um
  que cabe, e o app pergunta e repete o pedido com `usar`; ou `nenhum`: ela quis usá-los, e `texto` diz por que nenhum
  coube. `null` quando não fizeram diferença.

Para a Groq vão a mensagem, a conversa, os gostos, a hora e os lugares possíveis com a distância. A coordenada não vai.
Para o Transitous e o TomTom vai a coordenada com 3 casas decimais, cerca de 100 metros. Nada disso é registrado.
