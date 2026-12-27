#!/usr/bin/env bash
# Única definição de "está funcionando". Uso: verify.sh quick|full
set -uo pipefail
cd "$(dirname "$0")/.." || exit 1
MODO=${1:-quick}
LOG=$(mktemp)
SRV=""
fim() { [ -n "$SRV" ] && kill "$SRV" 2>/dev/null; rm -f "$LOG"; }
trap fim EXIT

passo() { # nome, pasta, comando...
  local nome=$1 pasta=$2; shift 2
  if (cd "$pasta" && "$@") >"$LOG" 2>&1; then echo "ok    $nome"
  else echo "FALHA $nome"; tail -n 60 "$LOG"; exit 1; fi
}

passo "arquitetura" . python3 scripts/check_arch.py
if [ -f apps/mobile/pubspec.yaml ]; then
  passo "app: dependências" apps/mobile flutter pub get
  passo "app: formato" apps/mobile dart format --output=none --set-exit-if-changed lib test
  passo "app: análise" apps/mobile flutter analyze --fatal-infos
  if [ "$MODO" = full ]; then
    passo "app: testes" apps/mobile flutter test --coverage
    if [ -s apps/mobile/coverage/lcov.info ]; then
      passo "app: cobertura" . python3 scripts/check_cobertura.py apps/mobile/coverage/lcov.info
    fi
  else passo "app: testes" apps/mobile flutter test; fi
fi
if [ -f server/pubspec.yaml ]; then
  passo "servidor: dependências" server dart pub get
  passo "servidor: formato" server dart format --output=none --set-exit-if-changed .
  passo "servidor: análise" server dart analyze --fatal-infos
  passo "servidor: testes" server dart test
fi
[ "$MODO" = full ] || exit 0

if [ -f apps/mobile/pubspec.yaml ]; then
  passo "app: APK de demonstração" apps/mobile flutter build apk --debug --dart-define=DEMO=true
  EMU=$(command -v adb >/dev/null && adb devices | awk '/^emulator-[0-9]+\tdevice/{print $1; exit}')
  if [ -n "${EMU:-}" ] && [ -d apps/mobile/integration_test ]; then
    passo "app: fluxo no emulador" apps/mobile flutter test integration_test -d "$EMU"
  else echo "--    app: fluxo no emulador não executado (sem emulador aberto ou sem integration_test)"; fi
fi
if [ -f server/bin/server.dart ] && grep -rqs '/health' server/lib server/bin; then
  mkdir -p .harness/run
  passo "servidor: compila" server dart compile exe bin/server.dart -o ../.harness/run/server
  PORTA=$(python3 -c 'import socket;s=socket.socket();s.bind(("127.0.0.1",0));print(s.getsockname()[1])')
  PORT=$PORTA DEMO=true .harness/run/server >"$LOG" 2>&1 & SRV=$!
  for _ in $(seq 20); do
    if python3 -c "import urllib.request as u;assert u.urlopen('http://127.0.0.1:$PORTA/health',timeout=2).status==200" 2>/dev/null; then
      echo "ok    servidor: no ar"; exit 0; fi
    sleep 0.5
  done
  echo "FALHA servidor: /health não respondeu"; tail -n 40 "$LOG"; exit 1
fi
