#!/usr/bin/env bash
# Watch what the agent is doing — READ ONLY. It never touches the agent.
# Ctrl-C stops watching; the agent keeps running.
#
# Because the agent's whole state is plain files, anyone (or another AI
# assistant with shell access) can see exactly what it is doing just by
# reading memory/ and var/. This is that, on a loop.
cd "$(dirname "${BASH_SOURCE[0]}")/.." || exit 1

while true; do
  clear
  echo "================ AGENT MONITOR — $(date -u '+%Y-%m-%d %H:%M:%SZ') ================"
  echo
  # NOTE: we match "bin/run.sh" — never a pattern that appears in this script's
  # own command line, or pgrep would find itself.
  if pgrep -f "bin/run.sh" >/dev/null 2>&1; then
    echo "STATUS:  ● running (supervisor up)"
  else
    echo "STATUS:  ○ not running"
  fi
  echo
  echo "----- goal (GOAL.md) -----"
  grep -v '^\s*$' GOAL.md 2>/dev/null | sed -n '1,4p' || echo "(none)"
  echo
  echo "----- current state (memory/snapshot.md) -----"
  sed -n '1,22p' memory/snapshot.md 2>/dev/null || echo "(none yet)"
  echo
  echo "----- last journal entries (memory/wake-log.md) -----"
  tail -n 8 memory/wake-log.md 2>/dev/null || echo "(none yet)"
  echo
  echo "----- latest raw output (var/wake-stdout.log) -----"
  tail -n 5 var/wake-stdout.log 2>/dev/null || echo "(none yet)"
  echo
  echo "(refreshes every 10s · Ctrl-C to stop watching — the agent keeps running)"
  sleep 10
done
