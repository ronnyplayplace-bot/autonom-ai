#!/usr/bin/env bash
# One-command start. Give it a goal and let the agent run.
#   ./start.sh "build a terminal snake game in python"        # runs 120 min
#   ./start.sh "build a terminal snake game in python" 240    # runs 240 min
#   ./start.sh                                                # uses existing GOAL.md
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")"

GOAL="${1:-}"
MINUTES="${2:-120}"

if [ -n "$GOAL" ]; then
  printf '# Goal\n\n%s\n' "$GOAL" > GOAL.md
  echo ">> Goal set in GOAL.md:  $GOAL"
fi

if [ ! -s GOAL.md ] || grep -q 'Replace this text with your goal' GOAL.md; then
  echo "!! No goal set yet."
  echo "   Run:  ./start.sh \"your goal here\"    (or edit GOAL.md, then ./start.sh)"
  exit 1
fi

if ! command -v claude >/dev/null 2>&1; then
  echo "!! The 'claude' CLI (Claude Code) was not found on PATH."
  echo "   Install it and log in first:  https://docs.claude.com/en/docs/claude-code"
  exit 1
fi

echo ">> Running the agent for ${MINUTES} minutes."
echo ">> In another terminal, watch it live:   ./bin/watch.sh"
echo
exec bash bin/run.sh "$MINUTES"
