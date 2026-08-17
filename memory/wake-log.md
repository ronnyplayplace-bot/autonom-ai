# Wake log

Append-only journal. The agent adds one line per work block and a closing entry
per session — the LAST LINE of each closing entry is the plan for the next
session. It starts empty; the agent fills it as it runs.
