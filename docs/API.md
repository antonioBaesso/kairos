# Server API

Responses in JSON (UTF-8). Errors have the format `{"erro": "message"}`.
The exception is a malformed HTTP request, refused before reaching the API with a 400 in plain text.

Paths, field names and codes are in Portuguese, the language the project started in. They are part of the contract between
app and server, so they are kept as they are here.

| Status | When |
|---|---|
| 400 | missing or invalid parameter; the message says which |
| 401 | the identity or the moderation secret isn't valid |
| 403 | the comment belongs to someone else |
| 404 | address or comment doesn't exist |
| 409 | the person has already commented on the place, or the `Idempotency-Key` was already used with other content |
| 429 | more than 60 requests per minute from the same IP on `/v1`, or 10 on `/v1/assistente` and `/v1/roteiro` combined; comments have their own limits, below; `Retry-After` says how many seconds to wait |
| 500 | defect on the server, with no details in the response |
| 503 | the place source is down, there are too many open streams, the assistant didn't answer, or comments are off or have no database |

**Language.** Texts meant for the person (questions, reasons, credits, bus lines) follow the
`Accept-Language` header: Portuguese for `pt`, English for everything else and when it is missing. Field names, codes and
error messages don't change.

## `GET /health`

`200 {"status":"ok"}`. Doesn't count towards the request limit.

## `GET /v1/pontos`

| Parameter | Required | Value |
|---|---|---|
| `lat` | yes | -90 to 90 |
| `lng` | yes | -180 to 180 |
| `raio` | no | radius in metres, integer from 100 to 20000; default 3000 |
| `alemDe` | no | metres, integer from 0 to less than `raio`; default 0. Only returns places farther than this. Not valid on `/v1/pontos/stream` |
| `categorias` | no | comma-separated list: `balada` (nightclub), `bar`, `restaurante`, `cinema`, `turismo` (attraction); default: all |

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

- Places come from the closest to the farthest, up to 40 of each category.
- `aberto` (open) is the status at `atualizadoEm` (updated at); `null` if the source doesn't give opening hours. The app
  recalculates it with `horario` while offline.
- `programacao` (events) only has what hasn't ended yet. `fim` (end) is `null` if the source doesn't say; in that case, the
  event leaves the list when it starts. `descricao` may be empty.
- `fusoMinutos` is the place's offset from UTC; `null` if unknown.
- `endereco` (address), `foto` (photo) and `horario` (opening hours) may be `null`: the source didn't say. The app must not
  guess the value.
- `foto` is a web address or `demo:<name>`, a sample image that ships with the app.
- `creditoFoto` has `autor`, `licenca` and `pagina` (web address) when the photo's licence asks for credit; the app must
  show them next to the photo. `autor` is only `null` for public domain photos.
- `horario.dia` goes from 1 (Monday) to 7 (Sunday), in the place's local time. If `fecha` (closes) isn't later than `abre`
  (opens), the period ends on the next day.
- `temas` says what the place is about, in more detail than the category: `teatro`, `museu`, `arte`, `mirante`, `atracao` or
  the cuisine in OpenStreetMap's vocabulary, such as `japanese`. Up to 6; empty if the source doesn't say.
- `fama` (fame) goes from 0 to 5: 1 if the place has a Wikipedia article and 1 more per language in which OpenStreetMap has
  its name. It isn't a rating.
- `detalhes` helps decide on the visit; what no source provides comes as `null` or empty:
  - `telefone` as the source writes it, and `instagram`, only the profile name;
  - `comodidades` (amenities), with the codes `gratis`, `acessivel`, `ar_livre`, `wifi`, `vegetariano`, `vegano`, `reserva`,
    `para_viagem` and `entrega`. A missing code doesn't mean the place lacks it;
  - `resumo` (summary), with the `texto` from the start of the Wikipedia article in the request's language and its `pagina`.
    The text is CC BY-SA 4.0: the app must show the source with the link.
- Phone, Instagram and website come from OpenStreetMap and, for what is missing, from Wikidata, for the 100 closest places
  with an item there. The summary is looked up for up to 40 of them per language. If Wikimedia fails, places come without it.
- `adulto` true marks a place with sexual content, which comes without a photo: the app only shows it to those who turn this
  option on.
- `demonstracao` true marks fictional places: the app must show the "Demo" badge.
- `atribuicoes` has the credits the app must show, one per connected source.
- `site` is the web address of the place itself (`http` or `https`), or `null`.
- Photos come from Wikimedia Commons: the one OpenStreetMap points to or, without it, the one of the place with the same name
  within 200 m on Wikidata. They are looked up for up to 200
  places per region. If Wikimedia fails, places come without a photo.
- A place without a free photo but with a website gets the image the website itself publishes for sharing, with `licenca`
  "Site oficial" (official website), the domain in `autor` and the website in `pagina`. It is looked up after the response: it
  comes in the next query or in the `mudanca` event. It only counts if the page mentions the place's name and the image has the
  format, size and proportions of a photo. Only with `FOTOS_DOS_SITES=true`.
- Places come from OpenStreetMap and stay in memory for up to 1 hour (24 hours, if it goes down). With
  `TICKETMASTER_API_KEY`, the events of the next 24 hours are added to the place where they happen. One source failing doesn't
  hide the other. Each place's status is always calculated at response time.
- `atualizadoEm`, `inicio` (start) and `fim` are in UTC.

## `GET /v1/pontos/stream`

Same parameters and errors as `/v1/pontos`. Responds in `text/event-stream` and stays open:

- `event: completo` (full), once, on connecting: the same body as `/v1/pontos`.
- `event: mudanca` (change), only when something changes: a place opens or closes, an event comes in or ends, a field is
  changed, a place appears or disappears.
- `: sem mudanças`, a comment every 15 seconds in which nothing changed. It shows that the connection is alive and that the
  list is still up to date. After 45 seconds of silence, the app considers the connection lost.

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

`alterados` (changed) has the whole places, new or modified; `removidos` has the removed ids. If the source goes down, the
server ends the stream; listeners reconnect, waiting longer each time.

## `POST /v1/assistente`

Suggests what to do. The request:

```json
{
  "mensagem": "O que fazer hoje à noite?",
  "lat": -23.5614,
  "lng": -46.6559,
  "hora": "2026-12-27T20:30:00-03:00",
  "ids": ["demo-bar-do-patio", "demo-cine-aurora"]
}
```

- `mensagem` (message): 1 to 500 characters. Each question is independent of the previous ones.
- `lat` and `lng`: the centre of the map.
- `hora`: the device's time, with its offset.
- `ids`: up to 200 places loaded in the app. The server gets their data from the source itself and ignores those it doesn't
  know; names or descriptions sent by the app aren't accepted.

A response with AI would have this format:

```json
{
  "modo": "ia",
  "texto": "Tem música ao vivo pertinho de você.",
  "sugestoes": [
    { "id": "demo-bar-do-patio", "motivo": "Jazz no pátio até as 22:00." }
  ]
}
```

`sugestoes` (suggestions) only has ids from the request, without repeats, 4 at most. It may be empty.

Today no AI answers here, and the response is always `{"modo": "basico"}`: the app uses its own local rules and
identifies itself as basic mode. The AI, from Groq, answers on `/v1/roteiro`; the app only gets here when it has no key or
no quota.

## Comments

Public texts about a place, with no rating, likes, replies or photos. They require `DATABASE_URL`; without it, with the
database down or with `DEMO=true`, everything here answers 503. The exception is moderation, which answers 404 when comments
are off.

The place is `<source>/<id>`: the id from `/v1/pontos`, `osm-n123`, becomes `osm/n123`, and `tm-abc` becomes `tm/abc`. Demo
places are refused with 400. The server checks the format, not whether the place exists.

| Request | Identity | Response |
|---|---|---|
| `POST /v1/aparelhos` | no | 201 `{"credencial": "…"}` |
| `GET /v1/aparelhos/eu` | yes, device | 200 `{"comentarios": 2}`, those not deleted |
| `POST /v1/conta/aparelhos` | yes, account | 200 `{"comentarios": 2}`, those moved to the account; the same when repeated |
| `DELETE /v1/conta` | yes, account | 204, also when repeated |
| `GET /v1/lugares/<source>/<id>/comentarios` | optional | 200, one page |
| `POST /v1/lugares/<source>/<id>/comentarios` | yes | 201, the comment; 200 if the submission is a repeat |
| `PUT /v1/comentarios/<id>` | yes, the author's | 200, the comment |
| `DELETE /v1/comentarios/<id>` | yes, the author's | 204, also when repeated |
| `POST /v1/comentarios/<id>/denuncias` | yes, someone else's | 204, also when repeated |
| `GET /v1/moderacao/comentarios` | moderation secret | 200, the newest hidden ones, up to 50 |
| `POST /v1/moderacao/comentarios/<id>` | moderation secret | 204 |

**Identity.** Goes in `Authorization: Bearer <credential>`. The credential is drawn at random for the device, appears only in
that response and can't be recovered: the server keeps only the hash of the secret.

**Account.** The same header carries, instead of the credential, the token of whoever signed in to a Firebase account. The
server checks signature, project, issuer and validity with Google's public keys, kept in memory for the period they
state. It stores only a pseudonym of the account, made with `SEGREDO_DE_CONTA`: no email, no name, no Firebase id.
The rules are the same as for devices, with these extra responses:

| Situation | Response |
|---|---|
| Account with the device's credential in `x-aparelho` | counts as the same person, if the device isn't linked to any account |
| Token invalid, expired or from another project, also when reading | 401: renew the token and, if it happens again, sign in again |
| Email not confirmed, when writing or reporting | 403 with `"codigo": "email_nao_confirmado"`; reading is free |
| Server without `FIREBASE_PROJECT_ID` and `SEGREDO_DE_CONTA` | 503; devices work as usual |
| Google's keys unavailable and none stored | 503 |

**Bringing the device's comments to the account.** `POST /v1/conta/aparelhos` with `{"credencial": "…"}`, the device's, and
the account token in the header. The comments don't change: text, nickname, state and dates stay, and the account now manages
them on any phone. The credential stops working on its own (401). If the account already had a comment on the same place,
both remain. It can't be undone. An unknown credential answers 404; one from another account, 409; a device in place of the
account, 403.

**Deleting the account.** `DELETE /v1/conta` deletes, as in "delete comment", everything the account and its devices
wrote, along with the devices and the links. Its reports remain valid, without saying whose they are. A token that hasn't
expired yet starts answering 401, with `"codigo": "conta_excluida"`, everywhere except when repeating this request, which
doesn't count towards the hourly limit. It requires the password to have been typed less than 5 minutes ago:
otherwise, 403 with `"codigo": "senha_necessaria"`. It doesn't require a confirmed email. The login, in Firebase, is then
deleted by the app. The server remembers for 30 days, only by the pseudonym, that the account was deleted.

**Reading.** `limite` from 1 to 50, default 20; `depois` (after) takes the `proximo` (next) of the previous page.

```json
{
  "total": 1,
  "comentarios": [
    {
      "id": "3f…", "apelido": "Ana", "texto": "Ótimo para ir a dois.",
      "criadoEm": "2027-01-01T12:00:00.000Z", "editadoEm": null, "meu": false, "oculto": false
    }
  ],
  "proximo": null,
  "meu": null,
  "meus": []
}
```

- From newest to oldest. `total` and `comentarios` don't count the hidden ones.
- `meus` (mine) are the requester's comments, even outside the page or hidden; `meu` is the newest of them or `null`, for old
  apps. With a device credential that isn't valid, there are none.

**Publishing and editing.** `{"apelido": "Ana", "texto": "…"}`: nickname of 2 to 30 characters, text of 1 to 500. HTML and
internet addresses are refused; invisible characters are removed. Publishing requires an `Idempotency-Key`, of 16 to 64
letters, numbers, `_` or `-`: repeating the submission with the same key returns the comment already created. Each person has
one comment per place; once it is deleted, they can publish another.

**Reporting.** `{"motivo": "spam"}`: `ofensivo` (offensive), `spam`, `falso` (false), `privacidade` (privacy) or `outro`
(other). One counts per person, with the account and its devices being a single one, and three different people hide the
comment.

**Moderating.** `{"acao": "ocultar"}` (hide), `restaurar` (restore) or `apagar` (delete). Restoring closes the reports
received: only three new people hide it again, or the same ones, if the text changes. Without `SEGREDO_DA_MODERACAO`, of at
least 32 characters, these routes answer 404.

**Limits.** 20 writes per minute per IP, 30 per hour per device or account and 20 new identities per day per IP. Beyond that,
429, with `Retry-After`. On IPv6, the /64 network counts. The count is kept in memory and restarts with the server.

The database keeps nickname, text, place, times and reports; never coordinates or IP. Deleting clears the nickname and text.

## Privacy

The log keeps route, status and duration. The query string, where the coordinate goes, is never logged; requests outside the
routes above appear only as `(rota desconhecida)` (unknown route). The question to the assistant isn't logged either.
For comments, the log doesn't include the place, the text, the nickname, the identity or anything from the account; for a
database failure, only the code.

What goes to the AI is described under `/v1/roteiro`.

## `POST /v1/roteiro`

A conversation that builds an itinerary for the person. The request:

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

- `mensagem`, `lat`, `lng` and `hora`: as in `/v1/assistente`.
- `gostos` (tastes): up to 30 texts of 80 characters, from oldest to newest, with what the person likes or doesn't. The last
  one may say what they usually choose in the app. The server stores nothing: the memory stays on the device.
- `transporte`: `publico` (public), `carro` (car), `a_pe` (on foot) or `null`. Without it, and if the person doesn't say, the
  response is a question.
- `conversa`: up to 8 previous messages, of up to 600 characters.
- `temRoteiro`: there is an itinerary in `conversa` that the request may adjust.
- `adultos`: the person turned adult places on in the settings.
- `favoritos`: optional. `ids` has up to 200 places, without those the person hid. `usar` (use) is what they answered for this
  itinerary, or `null`; `antes` (before), what applied to the itinerary in `conversa`. The server doesn't store them or tell
  the AI which places are favorites.

The response:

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

- `modo` (mode): `roteiro` (itinerary); `pergunta` (question), with `opcoes` (options) to tap; `conversa` (chat), with only
  `texto`; or `basico` (basic), with nothing else, when the server has no key, the free quota has run out or the same IP has
  already made 20 requests in 24 h.
- `paradas` (stops): `lugar` (place) follows the format of `/v1/pontos`. There are only places that exist in the source.
- `trajeto` (travel): how to get there from the previous stop. `estimado` means calculated from the distance, without
  timetables or traffic.
- `volta` (way back): the travel to the starting point; `null` when it wasn't found.
- `aprendido` (learned): new tastes. The app only saves those with `sensivel` (sensitive) true after the person says yes.
- `transporte`: what the person said now, for the app to save.
- `favoritos`: in an itinerary, `usados` (used: there is at least one) or `fora` (left out: the person didn't want them).
  Without stops, `perguntar` (ask): there is one that fits, and the app asks and repeats the request with `usar`; or `nenhum`
  (none): they wanted to use them, and `texto` says why none fit. `null` when they made no difference.

Groq receives the message, the conversation, the tastes, the time and the possible places with their distance. The coordinate
isn't sent. Transitous and TomTom receive the coordinate with 3 decimal places, about 100 metres. None of this is logged.
