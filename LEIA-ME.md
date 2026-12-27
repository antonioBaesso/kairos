# Bolhas: kit para rodar a noite toda no Claude CLI

## Antes de dormir

Precisa de Linux com Flutter, Android SDK (`flutter doctor` sem erro em Android), Git, Python 3 e Claude Code atualizado.

```bash
tar xzf bolhas-kit.tar.gz && cd bolhas
claude                              # faça login, aceite confiar na pasta e saia com /exit
./scripts/comecar.sh --so-preparar  # cria o projeto e testa tudo, inclusive um APK
./scripts/comecar.sh                # começa; pode ir dormir
```

Só vá dormir depois de ver a linha `T01 ... tentativa 1 de 3`. Deixe o computador na tomada.
A hora de parar, o identificador do app e o link do Figma ficam em `.harness/config.env`.

## De manhã

- `.harness/run/RELATORIO.md`: o que ficou pronto, o que travou e por quê
- `.harness/run/entrega/bolhas-demonstracao.apk`: última versão aprovada
- `git log --first-parent develop`: um merge por tarefa. `main` só muda quando você fizer o merge
- `docs/DECISOES.md`: o que foi decidido sem você

Parou no meio? `./scripts/comecar.sh` continua de onde estava.

## Como funciona

Para cada uma das 12 tarefas de `.harness/tasks.json`:

1. Uma sessão nova do Claude implementa, numa branch própria.
2. O executor, fora do controle do Claude, confere os commits e roda `verify.sh full`.
3. Outra sessão, o subagent `pr-reviewer`, lê o diff e aprova ou reprova critério por critério.
4. Aprovada, entra em `develop`. Reprovada, volta com os motivos, até 3 tentativas.

| Proteção | Onde |
|---|---|
| Bloqueia push, merge, `.env`, segredos e mudança no próprio harness | hook `PreToolUse` |
| Formata e confere a arquitetura a cada arquivo salvo | hook `PostToolUse` |
| Não deixa encerrar com teste quebrado ou mudança sem commit | hook `Stop` |
| Mensagem, segredos e tamanho dos commits | `.githooks/` e executor |
| Conferência do que roda, dos commits, das telas e do PR | `.claude/agents/` |

Se o limite de uso acabar, o executor espera 15 minutos e tenta de novo.

## Figma (opcional)

```bash
claude mcp add --transport http figma https://mcp.figma.com/mcp
claude     # digite /mcp, escolha figma e autorize
```

Depois preencha `FIGMA_URL`. Sem isso, a interface segue `docs/DESIGN.md`.

## GitHub com PRs (opcional)

Sem isto, as branches, os merges e as descrições de PR ficam só no seu computador.

```bash
gh auth login && gh auth refresh -s workflow
gh repo create bolhas --private --source=.   # depois do --so-preparar
./scripts/comecar.sh --github
```

Os PRs das tarefas entram sozinhos em `develop`. O PR para `main` fica aberto para você.

## iOS

Linux não compila iOS. O código é criado para as duas plataformas, e o GitHub Actions compila o iOS num Mac
(sem assinatura) quando você usa `--github`. Instalar num iPhone exige um Mac com Xcode ou assinatura na nuvem.

## Testar o fluxo na tela

Abra um emulador Android antes de começar. Sem ele, os testes de tela rodam, mas o percurso completo não.
