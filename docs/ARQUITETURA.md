# Arquitetura

Clean Architecture por funcionalidade, com MVVM na apresentação. `scripts/check_arch.py` reprova import fora da regra.

```
apps/mobile/lib/
  main.dart
  app/                    composição: rotas, tema, injeção (único lugar que conhece tudo)
  core/                   Result, erros, relógio, log, widgets genéricos
  features/<nome>/
    domain/               entidades, regras puras, contratos de repositório
    application/          casos de uso e orquestração
    data/                 DTOs, HTTP, banco local, implementação dos contratos
    presentation/         telas, widgets e ViewModels
server/
  bin/server.dart
  lib/{domain,application,data,http}/
```

| Camada | Pode importar | Não pode |
|---|---|---|
| `domain` | `domain`, `core`, Dart puro | Flutter, HTTP, banco, outras camadas |
| `application` | `domain`, `core` | `data`, `presentation`, Flutter |
| `data` | `domain`, `core`, pacotes de IO | `application`, `presentation` |
| `presentation` | `application`, `domain`, `core`, Flutter | `data` |
| `core` | `core` | qualquer funcionalidade, `app` |

Entre funcionalidades, só se importa o `domain` da outra. No servidor vale o mesmo, com `http` no lugar de `presentation`.
`bin/server.dart` é a composição do servidor.

## Escolhas fixas
- Estado e injeção: Riverpod. ViewModel = `Notifier`/`AsyncNotifier`, sem `BuildContext`.
- Rotas: go_router. Mapa: flutter_map, com `TILE_URL` configurável e atribuição visível.
- Servidor: shelf. Tempo real: SSE com reconexão exponencial e volta para consulta periódica.
- Armazenamento local das viagens: atrás de contrato do `domain`.
- Erros esperados voltam como `Result`; exceção só para defeito.
- Relógio, localização, aleatoriedade e rede entram por injeção. Teste não acessa internet nem espera tempo real.
- Fontes de lugares: contrato `FontePontos` com adaptadores (demonstração, OpenStreetMap, eventos). Trocar fonte não toca na tela.

## Limites
Arquivo Dart até 400 linhas. Sem `print`. Sem `// ignore`. Cobertura de `domain` + `application` de pelo menos 80%.
