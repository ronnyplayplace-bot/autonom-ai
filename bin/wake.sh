#!/usr/bin/env bash
# One session. A fresh `claude -p` process — it carries NO context from the
# previous wake. Its only inheritance is the files in memory/.
set -uo pipefail
AGENT_HOME="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$AGENT_HOME" || exit 1

WAKE_TIMEOUT="${WAKE_TIMEOUT:-120m}"
MAX_TURNS="${MAX_TURNS:-400}"
LOG="var/wake-stdout.log"
mkdir -p var

# MODEL and EFFORT are optional. Set them in the environment to override the
# CLI defaults, e.g.  MODEL=claude-sonnet-4-5 EFFORT=high ./start.sh "..."
MODEL_ARG=();  [ -n "${MODEL:-}"  ] && MODEL_ARG=(--model "$MODEL")
EFFORT_ARG=(); [ -n "${EFFORT:-}" ] && EFFORT_ARG=(--effort "$EFFORT")

{
  echo ""
  echo "=== SESSION START $(date -u +%Y-%m-%dT%H:%M:%SZ)  model=${MODEL:-default}  timeout=$WAKE_TIMEOUT ==="
} >> "$LOG"

# The protocol IS the prompt. The agent reads IDENTITY.md / GOAL.md / memory/
# itself as its first actions.
# GNU timeout: "timeout" on Linux; "gtimeout" from Homebrew coreutils on macOS.
TIMEOUT_BIN="$(command -v gtimeout || command -v timeout)"
"$TIMEOUT_BIN" --signal=TERM "$WAKE_TIMEOUT" \
  claude -p "$(cat protocol.md)" \
    ${MODEL_ARG[@]+"${MODEL_ARG[@]}"} ${EFFORT_ARG[@]+"${EFFORT_ARG[@]}"} \
    --allowedTools "Read,Edit,Write,Bash,WebFetch,WebSearch" \
    --max-turns "$MAX_TURNS" \
    --output-format json \
  >> "$LOG" 2>&1 </dev/null
RC=$?

echo "SESSION END rc=$RC $(date -u +%Y-%m-%dT%H:%M:%SZ)" >> "$LOG"
# Propagate the real exit code so the supervisor can see a failed wake.
exit "$RC"
