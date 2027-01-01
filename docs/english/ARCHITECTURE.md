# Architecture

English copy of [../ARQUITETURA.md](../ARQUITETURA.md). If the two differ, the original in Portuguese is the one that counts.

Clean Architecture by feature, with MVVM in the presentation layer. `scripts/check_arch.py` fails any import that breaks the rules.

```
apps/mobile/lib/
  main.dart
  app/                    composition: routes, theme, injection (the only place that knows everything)
  core/                   Result, errors, clock, log, generic widgets
  features/<name>/
    domain/               entities, pure rules, repository contracts
    application/          use cases and orchestration
    data/                 DTOs, HTTP, local storage, implementation of the contracts
    presentation/         screens, widgets and ViewModels
server/
  bin/server.dart
  lib/{domain,application,data,http}/
```

| Layer | May import | May not import |
|---|---|---|
| `domain` | `domain`, `core`, pure Dart | Flutter, HTTP, database, other layers |
| `application` | `domain`, `core` | `data`, `presentation`, Flutter |
| `data` | `domain`, `core`, IO packages | `application`, `presentation` |
| `presentation` | `application`, `domain`, `core`, Flutter | `data` |
| `core` | `core` | any feature, `app` |

Between features, only the other's `domain` may be imported. The same applies on the server, with `http` in place of
`presentation`. `bin/server.dart` is the server's composition.

## Fixed choices
- State and injection: Riverpod. ViewModel = `Notifier`/`AsyncNotifier`, without `BuildContext`.
- Routes: go_router. Map: flutter_map, with a configurable `TILE_URL` and visible attribution.
- Server: shelf. Real time: SSE with exponential reconnection and fallback to polling.
- Local storage of trips: behind a `domain` contract.
- Expected errors come back as `Result`; exceptions are for defects only.
- Clock, location, randomness and network are injected. Tests don't use the internet or wait for real time.
- Place sources: the `FontePontos` contract with adapters (demo, OpenStreetMap, events). Swapping a source doesn't touch the screen.

## Limits
Dart files up to 400 lines. No `print`. No `// ignore`. Coverage of `domain` + `application` of at least 80%.
