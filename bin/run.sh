#!/usr/bin/env bash
# Supervisor. Runs the agent in repeated "wakes" for N minutes.
#   ./bin/run.sh 120   -> two hours, split into wakes.
set -uo pipefail
AGENT_HOME="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$AGENT_HOME" || exit 1

SESSION_MIN="${1:-120}"
END_TS=$(( $(date +%s) + SESSION_MIN * 60 ))
N=0; STOP=0
FAILS=0; MAX_FAILS="${MAX_FAILS:-10}"
trap 'STOP=1; echo ""; echo ">> Stop requested — finishing after this wake."' INT TERM

echo ">> Session: ${SESSION_MIN} min | model ${MODEL:-<CLI default>} | ends $(date -d "@$END_TS" '+%H:%M' 2>/dev/null || echo "in ${SESSION_MIN}m")"

while [ "$(date +%s)" -lt "$END_TS" ] && [ "$STOP" -eq 0 ]; do
  N=$((N + 1))
  REM=$(( (END_TS - $(date +%s)) / 60 ))
  [ "$REM" -lt 2 ] && break
  echo ""
  echo ">> [$(date '+%H:%M:%S')] Wake $N  (${REM} min left)"
  T0=$(date +%s)
  WAKE_TIMEOUT="${REM}m" bin/wake.sh
  RC=$?
  ELAPSED=$(( $(date +%s) - T0 ))
  echo ">> Wake $N finished (rc=$RC, ${ELAPSED}s)"
  [ "$STOP" -eq 1 ] && break

  # A wake that returns in under a minute cannot have done real work: the API
  # refused it (usage limit, auth, outage). Without a backoff the loop burns
  # thousands of no-op wakes against a limit that only clears on a timer.
  if [ "$ELAPSED" -lt 60 ]; then
    FAILS=$((FAILS + 1))
    if [ "$FAILS" -ge "$MAX_FAILS" ]; then
      echo "!! $FAILS wakes in a row did no work — stopping. Cause is in var/wake-stdout.log."
      break
    fi
    BACKOFF=$(( 30 * (1 << (FAILS - 1)) ))
    [ "$BACKOFF" -gt 600 ] && BACKOFF=600
    LEFT=$(( END_TS - $(date +%s) ))
    [ "$BACKOFF" -gt "$LEFT" ] && BACKOFF=$LEFT
    [ "$BACKOFF" -lt 1 ] && break
    echo ">> No work done (${FAILS}/${MAX_FAILS}). Backing off ${BACKOFF}s."
    sleep "$BACKOFF"
  else
    FAILS=0
  fi
done

echo ""
echo ">> Done after $N wake(s). Current snapshot:"
echo "----------------------------------------"
cat memory/snapshot.md 2>/dev/null || echo "(no snapshot yet)"
