# Project rules for the AI

English copy of [../../CLAUDE.md](../../CLAUDE.md), the file the AI pair programmer reads. If the two differ, the
original in Portuguese is the one that counts. "Bolhas" (bubbles) was the project's first name.

A Flutter app (Android and iOS) with a Dart server. The user sees a map with themselves at the centre and, around them,
bubbles with photos of nearby places. Read in this order before coding: `docs/SPEC.md`, `docs/ARQUITETURA.md`,
`docs/DESIGN.md`. The spec rules; if it conflicts with your hunch, the spec wins.

## How you work here
- You get ONE task per session, already on a `feat/Txx-...` branch. Do only that.
- Start with the tests that prove the acceptance criteria. Then implement. Then refactor.
- Make small commits (Conventional Commits, subject in Portuguese). E.g. `feat(mapa): centraliza no usuário`.
- Before finishing: `./scripts/verify.sh quick` green, everything committed, `git status` clean.
- Call the `qa-runtime` and `commit-validator` subagents before finishing and fix what they point out.
- You are alone: nobody answers questions. Choose the simplest option that meets the spec and record it in
  `docs/DECISOES.md` (one line: date, task, decision, reason).

## Who does what
- The runner (`scripts/noite.py`), not you, pushes, opens PRs, merges and marks tasks as done.
- A reviewer in a separate session reads the diff. If it is rejected, you get the reasons and fix them.

## Forbidden (the hooks block it)
- Editing the harness: `.claude/`, `.githooks/`, `.github/`, `.harness/`, `scripts/`, `CLAUDE.md`, `docs/SPEC.md`,
  `docs/ARQUITETURA.md`, `analysis_options.yaml`. If something there is wrong, write it in `docs/DECISOES.md`.
- `git push`, merge, rebase, `reset --hard`, `--no-verify`, `sudo`, reading or writing `.env`.
- Passing a test without meeting it: `skip:`, `// ignore:`, a test with no assertion, deleting a test, a fixed value
  just for the test.
- Inventing data presented as real. Sample data only with `DEMO=true` and with the "Demonstração" (Demo) badge on screen.

## Commands
- `./scripts/verify.sh quick`: format, analysis, architecture, tests
- `./scripts/verify.sh full`: the above + coverage, debug APK, server up and responding
- New dependency: `flutter pub add <package>` inside `apps/mobile` (don't write versions from memory).
  Check the package's API in the code downloaded to `~/.pub-cache` before using it.
