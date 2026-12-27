#!/usr/bin/env bash
# Confere a máquina, cria o projeto na primeira vez e começa a noite.
# Uso: comecar.sh [--so-preparar] [--github] [--ate HH:MM]
set -euo pipefail
cd "$(dirname "$0")/.."
SO=0; ARGS=()
for a in "$@"; do [ "$a" = --so-preparar ] && SO=1 || ARGS+=("$a"); done
erro() { echo "ERRO: $*" >&2; exit 1; }
ok() { echo "ok    $*"; }

echo "== 1. Máquina"
[ "$(id -u)" -ne 0 ] || [ "${HARNESS_TESTE:-}" = 1 ] || erro "não rode como root"
for c in git python3 flutter dart claude; do command -v "$c" >/dev/null || erro "'$c' não está no PATH"; done
ok "git, python3, flutter, dart e claude"
git config user.email >/dev/null || erro "configure git config --global user.name e user.email"
LIVRE=$(df -Pk . | awk 'NR==2{print int($4/1048576)}')
[ "$LIVRE" -ge 10 ] || erro "só ${LIVRE} GB livres; deixe pelo menos 10"
ok "${LIVRE} GB livres"
if [ -n "${ANTHROPIC_API_KEY:-}" ]; then
  echo "AVISO ANTHROPIC_API_KEY está definida: a noite pode ser cobrada na API, e não na sua assinatura."
  echo "      Para usar a assinatura: unset ANTHROPIC_API_KEY. Para limitar o gasto: MAX_USD em .harness/config.env."
  read -r -p "      Continuar mesmo assim? [s/N] " R; [[ "$R" =~ ^[sS]$ ]] || exit 1
fi

ORG=$(sed -n 's/^APP_ORG=//p' .harness/config.env)
if [ ! -d .git ]; then git init -q -b main; fi
git config core.hooksPath .githooks
# Assinatura de commit pediria senha no meio da noite; vale só para este repositório
git config commit.gpgsign false
git config tag.gpgsign false
if ! git rev-parse -q --verify develop >/dev/null; then
  echo "== 2. Criando o projeto"
  [ -d apps/mobile ] || flutter create --org "$ORG" --project-name kairos --platforms android,ios apps/mobile >/dev/null
  [ -d server ] || dart create -t console server >/dev/null
  cat > apps/mobile/analysis_options.yaml <<'Y'
include: package:flutter_lints/flutter.yaml
analyzer:
  language: { strict-casts: true, strict-inference: true, strict-raw-types: true }
  exclude: ["**/*.g.dart", "**/*.freezed.dart"]
linter:
  rules: [avoid_print, cancel_subscriptions, close_sinks, unawaited_futures, avoid_dynamic_calls]
Y
  cat > server/analysis_options.yaml <<'Y'
include: package:lints/recommended.yaml
analyzer:
  language: { strict-casts: true, strict-inference: true, strict-raw-types: true }
linter:
  rules: [avoid_print, cancel_subscriptions, close_sinks, unawaited_futures, avoid_dynamic_calls]
Y
  # O modelo usa print no main; avoid_print reprovaria o ponto de partida
  cat > server/bin/server.dart <<'D'
void main() {}
D
  dart format apps/mobile/lib apps/mobile/test server >/dev/null
  echo "== 3. Verificação completa do ponto de partida (o primeiro APK demora)"
  ./scripts/verify.sh full
  git add -A
  git commit -q -m "chore: ponto de partida do projeto e do harness"
  git branch develop
  git switch -q develop
  ok "projeto criado; branch develop pronta"
else
  ok "projeto já existe; continuo de onde parou"
fi

for a in "${ARGS[@]}"; do
  if [ "$a" = --github ]; then
    gh auth status >/dev/null 2>&1 || erro "--github precisa do gh instalado e autenticado (gh auth login)"
    git remote get-url origin >/dev/null 2>&1 || erro "falta o remoto. Rode: gh repo create bolhas --private --source=. e tente de novo"
    ok "GitHub pronto"
  fi
done

echo "== 4. Ensaio com o Claude (gasta um pouco do seu uso)"
mkdir -p .harness/run
ENSAIO=.harness/run/ensaio.txt
INICIO=$(date +%s)
claude -p "Responda apenas: pronto" --permission-mode auto --max-turns 1 --output-format json </dev/null >"$ENSAIO" 2>&1 || {
  cat "$ENSAIO"
  erro "o Claude não respondeu. Abra 'claude' nesta pasta, faça login, aceite confiar na pasta e rode de novo"; }
if grep -q "not been trusted" "$ENSAIO"; then
  erro "esta pasta ainda não é confiável para o Claude. Rode 'claude' aqui, aceite confiar na pasta, saia com /exit e rode de novo"
fi
HOOK=$(cut -d. -f1 .harness/run/hook-ativo 2>/dev/null || echo 0)
[ "${HOOK:-0}" -ge "$INICIO" ] || erro "os hooks não rodaram. Abra 'claude' nesta pasta e confira /hooks"
ok "Claude responde e os hooks estão ativos"
FIGMA=$(sed -n 's/^FIGMA_URL=//p' .harness/config.env)
if [ -n "$FIGMA" ]; then
  SAIDA=$(claude mcp get figma 2>/dev/null || true)
  [[ "$SAIDA" == *Connected* ]] || erro "FIGMA_URL preenchida, mas o Figma não está conectado (veja LEIA-ME.md, seção Figma)"
  ok "Figma conectado"
else echo "--    sem FIGMA_URL: a interface segue docs/DESIGN.md"; fi
[ "$SO" = 1 ] && { echo "Tudo pronto. Para começar: ./scripts/comecar.sh"; exit 0; }

echo "== 5. Começando. Acompanhe em outro terminal: tail -f .harness/run/noite.log"
if command -v systemd-inhibit >/dev/null && systemd-inhibit --what=sleep true 2>/dev/null; then
  exec systemd-inhibit --what=sleep:idle:handle-lid-switch --who=bolhas --why="Projeto rodando à noite" python3 scripts/noite.py "${ARGS[@]}"
fi
echo "AVISO não consegui impedir a suspensão; desligue-a nas configurações de energia."
exec python3 scripts/noite.py "${ARGS[@]}"
