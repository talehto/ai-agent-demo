#!/usr/bin/env bash
# Ajaa rajapinta- ja/tai UI-testit omaa testiympäristöä vasten ja muodostaa
# tulokset (specs/testing-standards.md luvut 4.5, 5.5 ja 6).
#
# Käyttö (Git Bash, projektin juuressa):  scripts/run-tests.sh [api|ui|all]
# Paluukoodi: 0 = PASSED, 1 = FAILED (testejä hylätty), 2 = ERROR (ympäristö)
set -u
cd "$(dirname "$0")/.."

SUITES="${1:-all}"
case "$SUITES" in api|ui|all) ;; *) echo "Käyttö: $0 [api|ui|all]"; exit 2 ;; esac

PY=.venv/Scripts/python.exe
export PYTHONIOENCODING=utf-8
BACKEND_PORT=8001
UI_PORT=5174
PIDS=()

log() { echo "[run-tests] $*"; }

start_bg() {  # käynnistää taustaprosessin ja tallentaa sen Windows-PID:n siivousta varten
  "$@" >/dev/null 2>&1 &
  local pid=$!
  PIDS+=("$(cat /proc/$pid/winpid 2>/dev/null || echo "$pid")")
}

listener_pid() { netstat -ano | grep -E "(127\.0\.0\.1|0\.0\.0\.0|\[::1\]):$1 .*LISTENING" | awk '{print $NF}' | head -1; }

STARTED_PORTS=()
cleanup() {
  # Portit olivat vapaina ennen ajoa, joten niissä kuuntelevat prosessit ovat tämän skriptin käynnistämiä.
  for port in "${STARTED_PORTS[@]}"; do
    pid=$(listener_pid "$port"); [ -n "$pid" ] && taskkill //F //T //PID "$pid" >/dev/null 2>&1
  done
  for pid in "${PIDS[@]}"; do taskkill //F //T //PID "$pid" >/dev/null 2>&1; done
  rm -f playwright-log.txt
}
trap cleanup EXIT

port_in_use() { netstat -ano | grep -qE "127\.0\.0\.1:$1 .*LISTENING|0\.0\.0\.0:$1 .*LISTENING|\[::1\]:$1 .*LISTENING"; }

wait_for() {  # wait_for <url> <sekunnit>
  for _ in $(seq 1 "$2"); do curl -s -o /dev/null "$1" && return 0; sleep 1; done
  return 1
}

for port in $BACKEND_PORT $UI_PORT; do
  if port_in_use "$port"; then
    log "ERROR: portti $port on varattu. Pysäytä aiempi testipalvelin ja aja uudelleen."; exit 2
  fi
done

log "Pidetään WSL hereillä ajon ajan"
start_bg wsl.exe -d Ubuntu -- sleep 3000
sleep 2

log "Tarkistetaan tietokanta"
if ! timeout 60 .venv/Scripts/alembic.exe current 2>/dev/null | grep -q "(head)"; then
  log "ERROR: tietokanta ei vastaa tai ei ole migraatioiden tasalla (alembic current)."; exit 2
fi

log "Käynnistetään testibackend portissa $BACKEND_PORT"
start_bg "$PY" -m uvicorn app.main:app --port $BACKEND_PORT
STARTED_PORTS+=("$BACKEND_PORT")
wait_for "http://127.0.0.1:$BACKEND_PORT/health" 30 || { log "ERROR: backend ei käynnistynyt."; exit 2; }

if [ "$SUITES" != "api" ]; then
  log "Käynnistetään testifrontend portissa $UI_PORT"
  ( cd frontend && API_PROXY_TARGET=http://127.0.0.1:$BACKEND_PORT exec npx vite --port $UI_PORT --strictPort ) >/dev/null 2>&1 &
  PIDS+=("$(cat /proc/$!/winpid 2>/dev/null || echo $!)")
  STARTED_PORTS+=("$UI_PORT")
  wait_for "http://127.0.0.1:$UI_PORT/" 60 || { log "ERROR: Vite ei käynnistynyt."; exit 2; }
fi

STATUS=0
run_suite() {  # run_suite <api|ui>
  local name=$1 upper; upper=$(echo "$1" | tr a-z A-Z)
  rm -rf "test-results/$name"
  log "Ajetaan $upper-testit"
  local extra=()
  [ "$name" = api ] && extra=(--variable "BASE_URL:http://127.0.0.1:$BACKEND_PORT")
  .venv/Scripts/robot.exe --outputdir "test-results/$name" --name "$upper" --xunit xunit.xml \
    --console dotted "${extra[@]}" "tests/$name"
  local rc=$?
  [ $rc -ge 252 ] && { log "ERROR: Robot ei käynnistynyt ($rc)."; exit 2; }
  [ $rc -ne 0 ] && STATUS=1
  "$PY" scripts/test_summary.py "test-results/$name" "$upper-testien yhteenveto" >/dev/null
}

[ "$SUITES" != "ui" ] && run_suite api
[ "$SUITES" != "api" ] && run_suite ui

log "Muodostetaan yhdistetty raportti"
INPUTS=()
for name in api ui; do [ -f "test-results/$name/output.xml" ] && INPUTS+=("test-results/$name/output.xml"); done
rm -rf test-results/combined
.venv/Scripts/rebot.exe --name "Asiakasrekisteri" --outputdir test-results/combined --output output.xml \
  --xunit xunit.xml "${INPUTS[@]}" >/dev/null
"$PY" scripts/test_summary.py test-results/combined "Asiakasrekisteri - yhdistetty yhteenveto (${INPUTS[*]})"

log "Tarkistetaan, ettei testidataa jäänyt"
LEFT=$("$PY" -c "
from sqlalchemy import func, or_, select
from app.database import SessionLocal
from app.models import Person
with SessionLocal() as s:
    print(s.scalar(select(func.count()).select_from(Person).where(or_(*[func.lower(c).like('rftest%') for c in (Person.first_name, Person.last_name, Person.city)]))))
" 2>/dev/null || echo "?")
log "Testihenkilöitä jäljellä: $LEFT"

[ $STATUS -eq 0 ] && log "Tulos: PASSED" || log "Tulos: FAILED"
exit $STATUS
