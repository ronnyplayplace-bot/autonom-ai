#!/usr/bin/env bash
# Supervisor. Runs the agent in repeated "wakes" for N minutes.
#   ./bin/run.sh 120   -> two hours, split into wakes.
set -uo pipefail
AGENT_HOME="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$AGENT_HOME" || exit 1

SESSION_MIN="${1:-120}"
END_TS=$(( $(date +%s) + SESSION_MIN * 60 ))
N=0; STOP=0
trap 'STOP=1; echo ""; echo ">> Stop requested — finishing after this wake."' INT TERM

echo ">> Session: ${SESSION_MIN} min | model ${MODEL:-<CLI default>} | ends $(date -d "@$END_TS" '+%H:%M' 2>/dev/null || echo "in ${SESSION_MIN}m")"

while [ "$(date +%s)" -lt "$END_TS" ] && [ "$STOP" -eq 0 ]; do
  N=$((N + 1))
  REM=$(( (END_TS - $(date +%s)) / 60 ))
  [ "$REM" -lt 2 ] && break
  echo ""
  echo ">> [$(date '+%H:%M:%S')] Wake $N  (${REM} min left)"
  WAKE_TIMEOUT="${REM}m" bin/wake.sh
  echo ">> Wake $N finished (rc=$?)"
  [ "$STOP" -eq 1 ] && break
done

echo ""
echo ">> Done after $N wake(s). Current snapshot:"
echo "----------------------------------------"
cat memory/snapshot.md 2>/dev/null || echo "(no snapshot yet)"
