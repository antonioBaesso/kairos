# Bolhas — regras do projeto

App Flutter (Android e iOS) com um servidor Dart. O usuário vê um mapa com ele no centro e, ao redor,
bolhas com foto dos lugares próximos. Leia nesta ordem antes de codar: `docs/SPEC.md`,
`docs/ARQUITETURA.md`, `docs/DESIGN.md`. A spec manda; se ela conflitar com o seu palpite, vale a spec.

## Como você trabalha aqui
- Você recebe UMA tarefa por sessão, já numa branch `feat/Txx-...`. Faça só ela.
- Comece pelos testes que provam os critérios de aceite. Depois implemente. Depois refatore.
- Faça commits pequenos (Conventional Commits, assunto em português). Ex.: `feat(mapa): centraliza no usuário`.
- Antes de encerrar: `./scripts/verify.sh quick` verde, tudo commitado, `git status` limpo.
- Chame os subagents `qa-runtime` e `commit-validator` antes de encerrar e corrija o que apontarem.
- Você está sozinho: ninguém responde perguntas. Decida pela opção mais simples que cumpra a spec e registre em
  `docs/DECISOES.md` (uma linha: data, tarefa, decisão, motivo).

## Quem faz o quê
- O executor (`scripts/noite.py`), não você, faz push, abre PR, faz merge e marca tarefa como pronta.
- Um revisor em sessão separada lê o diff. Se reprovar, você recebe os motivos e corrige.

## Proibido (os hooks bloqueiam)
- Editar o harness: `.claude/`, `.githooks/`, `.github/`, `.harness/`, `scripts/`, `CLAUDE.md`, `docs/SPEC.md`,
  `docs/ARQUITETURA.md`, `analysis_options.yaml`. Se algo ali estiver errado, escreva em `docs/DECISOES.md`.
- `git push`, merge, rebase, `reset --hard`, `--no-verify`, `sudo`, ler ou gravar `.env`.
- Passar no teste sem cumprir: `skip:`, `// ignore:`, teste sem asserção, apagar teste, valor fixo só para o teste.
- Inventar dado apresentado como real. Dado de exemplo só com `DEMO=true` e com o selo "Demonstração" na tela.

## Comandos
- `./scripts/verify.sh quick` — formato, análise, arquitetura, testes
- `./scripts/verify.sh full` — o acima + cobertura, APK de debug, servidor no ar respondendo
- Dependência nova: `flutter pub add <pacote>` dentro de `apps/mobile` (não escreva versão de memória).
  Confira a API do pacote no código baixado em `~/.pub-cache` antes de usar.
