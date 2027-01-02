<div align="center">

# Kairos

**What is worth doing near me, right now?**

A living map of the places around you, and an assistant that turns a few words into an itinerary that really works.

![Flutter](https://img.shields.io/badge/Flutter-3.50-2D6B98?logo=flutter&logoColor=white)
![Dart](https://img.shields.io/badge/Dart-app_and_server-2D6B98?logo=dart&logoColor=white)
![Tests](https://img.shields.io/badge/automated_tests-1209-2D6B98)
![Architecture](https://img.shields.io/badge/Clean_Architecture-enforced_by_script-262C37)

Groq powers the AI inside the app. Claude Code was the development tool used to build it, under my direction — it is not a runtime dependency. [See my part in it](#how-it-was-built-and-my-part-in-it).

**[LinkedIn](https://www.linkedin.com/in/antonio-lorival-baesso/)** · [Leia em português](README.pt-BR.md)

<img src="docs/media/kairos.webp" width="300" alt="Screen recording: floating bubbles on the map, a theatre going to favorites and its bubble gaining a heart, the bubbles following the map on zoom and drag, and the AI planning dinner and a bar from one sentence">

<sub>Recorded on an Android emulator in downtown São Paulo, with real places. No mock-ups.<br>
The itinerary comes from the live AI, running on the hosted server. The wait for the answer, about 20 seconds, is shortened.</sub>

</div>

## Where the idea came from

I was travelling in São Paulo and wanted a simpler way to find out what to do and where, without a separate Google search for every question. Kairos brings it together: what is nearby, what is open and how to get there.

## What it does

- **Living bubbles.** Real bars, restaurants, cinemas, nightclubs and attractions float around you. The closer the place, the bigger the bubble. They follow the map as you zoom and drag, then glide into place. They stop moving when the phone asks for reduced motion.
- **Facts only.** Opening hours, address, website and photos come from open data. When something is unknown, the app says so instead of guessing.
- **Search by intention.** "bars open now" works, in English and in Portuguese.
- **Itineraries from a sentence.** "I want to do something different today" becomes stops with times, travel between them and the way back.
- **Suggestions that fit you.** A bar on the map suggests a place each time you open the app or change city, based on what you told the assistant and the places you usually pick. If you like theatre, it looks for theatres, better-known ones first. One tap brings another.
- **Favorites.** Tap the heart on a place: its bubble gets a heart too, and you find it again from the search bar, even offline.
- **Scheduled itineraries.** Pick another day for an itinerary: Kairos checks that day's opening hours, swaps what will be closed and keeps it in the app's calendar. Before planning, it asks whether to use your favorites. Each stop can also go to the phone's calendar.
- **Reminders.** A notification a day and two hours before each scheduled itinerary; tapping it opens the itinerary. The phone makes them itself, with no server involved, and a switch in the settings turns them off.
- **Surprise me.** Two places outside your usual: no favorites, no places saved in trips or already visited, and none of the kinds you choose most. Add "no restaurants" and it keeps them out for the rest of the conversation. It says why in plain facts.
- **Visited places.** Tap "I've been here" on a place and it goes to your history, in Explore. The app never guesses it from your location, and the history stays on the phone.
- **Transport by city.** Choose another city and the assistant asks how you get around there, then remembers it. A switch in the settings turns this off.
- **Clear the chat.** One tap starts over, and also forgets the tastes, refusals and itinerary choices from that conversation.
- **Comments.** Read what others say about a place and leave yours, with just a nickname. Edit or delete it whenever you like, report someone else's, and reread the last ones offline.
- **Optional account.** Everything works without one: the app invites you to sign in when it opens, and you can turn that off. With an email and password, your comments follow you to any phone, and you can bring the ones you wrote before. Deleting the account deletes them too.
- **Home screen widget (Android).** Your next itinerary at a glance, or shortcuts to the map and favorites. It uses no network and needs no permission. The iOS version is written but not built or tested yet.
- **Search by voice.** Tap the microphone and say what you want. The phone's own voice service turns it into text; Kairos never keeps the audio. In the assistant, the same microphone fills in the message, and you check it before sending.
- **Trips.** Explore another city and save places. Everything stays on the phone.
- **English and Portuguese.** The app follows the phone's language, and so does the assistant.

| Map, with a favorite | Place and favorite | Search |
|:---:|:---:|:---:|
| <img src="docs/media/map.webp" width="200" alt="Map with place bubbles, one of them with the favorite heart, and a suggestion bar"> | <img src="docs/media/place.webp" width="200" alt="Details of a theatre saved as a favorite"> | <img src="docs/media/search.webp" width="200" alt="Search results for cinema, with the favorites filter and the microphone"> |

| Itinerary | Scheduled for another day | Comments (demo) |
|:---:|:---:|:---:|
| <img src="docs/media/itinerary.webp" width="200" alt="Itinerary with a restaurant and a bar"> | <img src="docs/media/scheduled.webp" width="200" alt="Itinerary scheduled for the next day, with one stop swapped"> | <img src="docs/media/comments.webp" width="200" alt="Comment on a fictional place in the demo"> |

| Reminder | Dark theme | Android widget |
|:---:|:---:|:---:|
| <img src="docs/media/reminder.webp" width="200" alt="Android notification about an itinerary scheduled for the next day"> | <img src="docs/media/map-dark.webp" width="200" alt="Map in the dark theme"> | <img src="docs/media/widget.webp" width="200" alt="Widget showing the next itinerary"> |

<sub>Real places, except in the comments image: it comes from the demo, with a fictional cinema and a sample comment, both labelled. In the scheduled itinerary, the bar was swapped for another one when the new day was checked.</sub>

## An AI that can't invent a place

Language models are good at understanding people and bad at knowing whether a bar is open. So each side does only what it is good at:

```mermaid
flowchart LR
    U["'Something different tonight'"] --> M1["Model understands<br>the request"]
    M1 --> C["Code searches<br>real places"]
    C --> H1{{"Hook: remove closed<br>and adult places"}}
    H1 --> M2["Model picks among<br>the real options"]
    M2 --> H2{{"Hook: discard anything<br>not on the list"}}
    H2 --> P["Code adds times,<br>travel and way back"]
    M1 -.-> S{{"Hook: sensitive taste?<br>Ask before saving"}}
    S -.-> D[("Memory, only<br>on the phone")]
```

- The model answers in a strict JSON schema and can only choose from the IDs it receives. Times and travel are calculated by code.
- **Memory belongs to the person.** Tastes are stored on the phone and can be deleted one by one. The suggestion on the map is worked out there too, by rules, without AI. Sensitive ones, such as religion, health or sexual orientation, are saved only after a yes.
- **The exact location never reaches the model.** Transport services get it rounded to about 100 m.
- **It degrades gracefully.** With no key, no quota or no AI, the app answers with its own rules and says so on screen.

## Architecture

A monorepo with a Flutter app and a Dart server. Both follow Clean Architecture, organised by feature in the app.

```mermaid
flowchart TB
    subgraph App["Flutter app (Android and iOS)"]
        P["presentation<br>screens, widgets, view models"] --> A["application<br>use cases"]
        A --> DO["domain<br>pure rules and contracts"]
        DA["data<br>HTTP, storage, sensors"] --> DO
    end
    subgraph Server["Dart server (shelf)"]
        HT["http<br>validation, limits, live updates"] --> SA["application"]
        SA --> SD["domain"]
        SDA["data<br>one adapter per source"] --> SD
    end
    DA <-->|"JSON and server-sent events"| HT
    SDA --> OSM["OpenStreetMap<br>Wikimedia Commons<br>Wikidata · Wikipedia"]
    SDA --> TR["Transitous<br>TomTom"]
    SDA --> AI["Groq<br>open-weight model"]
    SDA --> PG[("Postgres<br>comments only")]
```

| Decision | Why |
|---|---|
| Layer rules checked by a script | An import in the wrong direction fails the build, so the architecture doesn't erode |
| Keys only on the server | Nothing secret can be extracted from the app |
| Server-sent events with fallback to polling | The map updates by itself, even on poor networks |
| Sources behind a contract | Swapping OpenStreetMap or the AI provider doesn't touch any screen |
| Expected failures are values (`Result`) | Every error has a screen and a test, and exceptions mean bugs |
| Clock, location and network are injected | Tests don't use the internet or wait for real time |

**Stack:** Flutter, Riverpod, go_router, flutter_map, shelf, Postgres, Docker and GitHub Actions.

## Accounts and sign-in

The account is optional: it only makes your comments follow you to another phone. The password never goes through the Kairos server.

| Invitation | Create account | Sign in |
|:---:|:---:|:---:|
| <img src="docs/media/sign-in.webp" width="200" alt="Invitation to create an account or sign in, with the options not now and do not show again"> | <img src="docs/media/create-account.webp" width="200" alt="Create account screen, with email, password and password confirmation"> | <img src="docs/media/login.webp" width="200" alt="Sign in screen, with email, password and the forgot password option"> |

<sub>The installed app blocks screenshots on password screens. These came from a temporary build with that protection turned off.</sub>

```mermaid
sequenceDiagram
    actor P as Person
    participant A as Kairos app
    participant F as Firebase Auth (Google)
    participant S as Kairos server
    participant B as Postgres
    P->>A: email and password
    A->>F: create account or sign in
    F-->>A: session and signed ID token
    F-->>P: confirmation email
    P->>F: opens the link
    A->>S: comment + ID token
    S->>F: fetch Google's public keys (cached)
    S->>S: check signature, project and expiry
    S->>B: comment + pseudonym
    Note over S,B: No password, email or Firebase ID is stored
```

- **Who does what.** Firebase keeps the email and password and sends the emails. The server only checks the token, by itself, and turns the account ID into a pseudonym with HMAC-SHA256 and a secret key.
- **Behind a contract.** The `conta` feature knows only the `Autenticacao` interface. Firebase is one adapter; the demo and the tests use another, in memory, and both pass the same contract tests.
- **Confirmed email to comment.** Without it, you can read but not publish from the account.
- **No hints when signing in.** A wrong password and an unknown email get the same message, and password recovery answers the same either way. Only creating an account says that an email is already taken.
- **Sensitive actions ask again.** Deleting the account requires the password, and the server accepts it only within 5 minutes of signing in.

## Security and privacy

- Keys live in server environment variables. A commit hook looks for secrets before anything is recorded.
- Limits per person, request size limits and strict validation of every input.
- Text from outside sources is treated as data, never as instructions to the model.
- The microphone is on only while you speak and stops if you leave the app. The phone's voice service may send the audio to its provider, and the app says so before asking for permission.
- Comments need no account: the server keeps only a hash of each device's secret, and never an IP address or location.
- With an account, the email and password go straight from the phone to Firebase, by Google. The Kairos server never receives the password or stores the email: it keeps a pseudonym. Favorites, trips, itineraries, visited places and memory are never sent because you signed in.
- On Android, password screens are hidden from screenshots and recordings.
- Coordinates never go to the logs and are not stored on the server.
- Photo fetching from websites is protected against access to internal networks.

## Quality

- **1,242 automated tests:** 940 in the app and 302 in the server.
- At least 80% coverage of business rules, required by the build.
- Each business rule of the new features is [linked to the test that proves it](docs/CONFERENCIA.md).
- Accessibility tested: text at 200% on a small screen, screen reader labels, contrast and reduced motion.
- One command, `./scripts/verify.sh full`, checks format, analysis, architecture, tests and coverage, builds the APK, walks through the app on the emulator and starts the server.

## How it was built, and my part in it

I built Kairos as a proof of concept, working with [Claude Code](https://claude.com/claude-code) as an AI pair programmer. The code was mostly written by the AI, under my direction. I say so openly because directing it well was the point.

**My contributions**

- The product: the idea, the bubble map, the features and what stayed out
- The original design in Figma, and later the colours and the icon
- The working rules for the AI: specification, architecture limits, hooks that block unsafe actions and separate review agents ([`.claude`](.claude), [`CLAUDE.md`](CLAUDE.md))
- The decisions: real open data instead of invented content, a free AI provider, personal memory on the device, hosting
- Testing on the emulator, finding what felt wrong and asking for changes until it was right

**What this project shows about how I work**

- I can take an idea from a sketch to a tested app with its own server.
- I treat AI as a tool that needs boundaries, tests and review, both when building and inside the product.
- I write decisions down: [more than two hundred](docs/DECISOES.md), each with its reason.

## Run it

You need [Flutter](https://docs.flutter.dev/get-started/install) 3.50 or newer.

**Demo, no server and no keys** (fictional places, labelled as such):

```bash
cd apps/mobile
flutter pub get
flutter run
```

**With real places**, still without keys:

```bash
# terminal 1
cd server
dart pub get
dart run bin/server.dart

# terminal 2, Android emulator
cd apps/mobile
flutter run --dart-define=DEMO=false --dart-define=API_URL=http://10.0.2.2:8080
```

**With AI:** create a free key at [console.groq.com](https://console.groq.com/) and set `GROQ_API_KEY` on the server. [`.env.example`](.env.example) lists every option.

**With comments:** set `DATABASE_URL` to a Postgres database on the server. Without it, the app says comments are unavailable and everything else works. `SEGREDO_DA_MODERACAO` turns on moderation.

**With accounts:** create a free Firebase project (Spark plan, no payment method) and pass its four public values to the app, plus `FIREBASE_PROJECT_ID` and `SEGREDO_DE_CONTA` to the server. See the [step by step](docs/COMO_RODAR.md#accounts-for-free).

**Online:** [`render.yaml`](render.yaml) describes a free deployment on Render.

Detailed guides: [how to run](docs/COMO_RODAR.md), [API](docs/API.md), [architecture](docs/english/ARCHITECTURE.md), [specification](docs/english/SPEC.md), [rules the AI follows](docs/english/AI_RULES.md), [requirements and their tests](docs/CONFERENCIA.md).

## Honest limits

- iOS shares the same code but hasn't been run on an iPhone yet: development was on Linux.
- Android may deliver a reminder late, by up to about an hour, because Kairos doesn't ask for the exact alarm permission.
- Voice search was tested on the emulator only up to the start of the recording, not with real speech. Sending a stop to Google Calendar still needs a check on a phone with an account.
- Comments and accounts were tested on the hosted server, with a real database and Firebase project, but not yet between two phones.
- Opening hours and photos depend on what volunteers added to OpenStreetMap, so many places have neither.
- It relies on free services with quotas. It is a proof of concept, not ready for a large audience.
- Code identifiers and comments are in Portuguese, the language the project started in. The docs are in English.

## License and credits

The code is under the [MIT License](LICENSE). The [demo photos](apps/mobile/assets/exemplos/LICENSE.md) are CC0 or made for this project, and the Inter font uses the [SIL Open Font License](apps/mobile/assets/fontes/LICENSE.txt).

Map and places © [OpenStreetMap contributors](https://www.openstreetmap.org/copyright). Queries by the public Overpass servers of FOSSGIS and [Private.coffee](https://overpass.private.coffee/). Public transport by [Transitous](https://transitous.org/sources). Driving times by [TomTom](https://developer.tomtom.com/).

Photos in the images above, from Wikimedia Commons: [Theatro Municipal](https://commons.wikimedia.org/wiki/File:Teatro_Municipal_de_S%C3%A3o_Paulo_8.jpg) and [Sé Cathedral](https://commons.wikimedia.org/wiki/File:Catedral_da_S%C3%A9,_S%C3%A3o_Paulo.jpg) by Wilfredo Rodríguez (CC0), [Teatro Augusta](https://commons.wikimedia.org/wiki/File:S%C3%A3o_Paulo_Teatro_Augusta-20110503-RM-121939.jpg) by Ermell (CC BY-SA 4.0), [Shopping Light](https://commons.wikimedia.org/wiki/File:Edif%C3%ADcio_Alexandre_Mackenzie_34.jpg) by Felixrm (CC BY-SA 4.0), [Mirante do Vale](https://commons.wikimedia.org/wiki/File:Mirante_do_vale_Building(by_felipe_mostarda).JPG) by Felipe Mostarda (CC BY 3.0), [Espaço Itaú](https://commons.wikimedia.org/wiki/File:Espa%C3%A7o_Ita%C3%BA_Augusta_-_Decora%C3%A7%C3%A3o_do_teto.jpg) by Ajmcbarreto (CC BY-SA 4.0), [Sé Cathedral, another view](https://commons.wikimedia.org/wiki/File:Catedral_da_S%C3%A9_13.Nov.2022.jpg) by Geovana li malike (CC BY-SA 4.0), [Museu Judaico](https://commons.wikimedia.org/wiki/File:Museu_Judaico.jpg) by Lucas Landin (CC BY-SA 4.0), [Reserva Cultural](https://commons.wikimedia.org/wiki/File:Entrada_do_Reserva_Cultural_(3389172409).jpg) by CPFL Cultura (CC BY 2.0), [SESC 24 de Maio](https://commons.wikimedia.org/wiki/File:Inaugura%C3%A7%C3%A3o_do_Sesc_(35905520983).jpg) by Governo do Estado de São Paulo (CC BY 2.0), [Teatro Brasileiro de Comédia](https://commons.wikimedia.org/wiki/File:Teatro_Brasileiro_de_Com%C3%A9dia_01.jpg) by Guilherme Afarelli Venaglia (CC BY-SA 4.0), [Conservatório Dramático](https://commons.wikimedia.org/wiki/File:Conservat%C3%B3rio_Dram%C3%A1tico_e_Musical_de_S%C3%A3o_Paulo_01.jpg) by Giulia Gamba (CC BY-SA 4.0), [Teatro Cultura Artística](https://commons.wikimedia.org/wiki/File:Teatro_Cultura_Art%C3%ADstica_01.jpg) by Marilane Borges (CC BY 2.0), [Teatro Maria Della Costa](https://commons.wikimedia.org/wiki/File:S%C3%A3o_Paulo_-_Teatro_Maria_della_Costa_02.jpg) by Sintegrity (CC BY-SA 4.0), [Theatro São Pedro](https://commons.wikimedia.org/wiki/File:Teatro_S%C3%A3o_Pedro,_SP,_01.jpg) by Dornicke (public domain), [Paribar](https://commons.wikimedia.org/wiki/File:Paribar_and_S%C3%A3o_Paulo_city_downtown_area_10.jpg) (public domain). Also in the presentation videos: [Cinesystem Botafogo](https://commons.wikimedia.org/wiki/File:Cine_Unibanco_Arteplex.jpg) by Boaventuravinicius (CC BY-SA 4.0) and [Kinoplex Rio Sul](https://commons.wikimedia.org/wiki/File:Kinoplex_Rio_Sul_05_Captura_de_tela_2026-07-28_161459.png) by Canal Cris e Panda (CC BY 4.0). Cropped into circles by the app. These photos keep their own licenses; the MIT License doesn't cover them.

---

<div align="center">

**Hiring, or curious about how it was made?** Let's talk.

[LinkedIn](https://www.linkedin.com/in/antonio-lorival-baesso/) · [GitHub](https://github.com/antonioBaesso)

</div>
