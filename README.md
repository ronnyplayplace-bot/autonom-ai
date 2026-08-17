# Agent in a Room

Put an autonomous AI agent in a directory, give it a goal, and let it run.

This is the minimal scaffolding behind autonomous [Claude Code](https://docs.claude.com/en/docs/claude-code)
agents that run unattended for hours or days toward a single goal — building
their own tools, keeping their own notes, and picking up where they left off
across sessions.

No orchestration framework, no vector DB, no magic. It is a handful of small
files. You set a goal, start it, and watch what the AI does.

## Quick start

```bash
# 1. Install the Claude Code CLI and log in:  https://docs.claude.com/en/docs/claude-code
# 2. Give the agent a goal and let it run for 2 hours:
./start.sh "build a playable terminal snake game in python"

# 3. In another terminal, watch what it's doing (read-only):
./bin/watch.sh
```

That's it. The agent reads its goal, works, writes notes to itself, and — when
the time is up — stops. Run `./start.sh` again and it continues from its own
notes. No context is handed in; only the files carry over.

Set the goal by editing `GOAL.md`, or pass it as the first argument to
`start.sh` (which writes `GOAL.md` for you). Optional length:
`./start.sh "your goal" 240` runs for 240 minutes.

## The core idea

Each "wake" is a brand-new `claude -p` process with **no memory of the last
one**. Between sessions the agent does not exist. The only continuity is the
files it writes to `memory/`:

- `snapshot.md` — current state, rewritten each session (keep it ~40 lines).
- `wake-log.md` — append-only journal; **each entry ends with the plan for the next session.**
- `lessons.md` — hard-won lessons, one line each, meant to be read forever.

So the agent's whole "self" is a handful of markdown files. It reads them on
boot, does work that leaves *real state* (code that runs, a number that moved),
and writes them back before it sleeps. Do that in a loop and a stateless model
becomes a persistent worker that compounds on itself.

## Files

```
start.sh         one-command start: set a goal, run the agent
GOAL.md          your goal — one sentence
IDENTITY.md      who the agent is + its guardrails
protocol.md      boot / work / checkpoint / sleep instructions
bin/run.sh       supervisor: runs the agent in wakes for N minutes
bin/wake.sh      one session: a fresh `claude -p` given the protocol
bin/watch.sh     read-only monitor: see what the agent is doing
memory/          snapshot.md, wake-log.md, lessons.md (the continuity)
```

## Watching what it does (and letting another AI do it)

Because the agent's entire state is **plain files and logs**, you can see
exactly what it is doing just by reading them. `bin/watch.sh` does that on a
loop: is it running, what's its goal, its current snapshot, its latest journal
entries, and a tail of its raw output.

This also means a *second* assistant — another Claude Code session, or any tool
with shell access to the folder — can inspect and report on the agent without
touching it: point it at this directory and ask "what is the agent doing?" It
reads `memory/` and `var/` and tells you. One AI runs toward the goal; another
can supervise it, purely by reading the same files a human would.

## Making it survive on its own

`run.sh` runs while your terminal is open. To keep an agent alive across a
reboot or a session that dies mid-run, wrap it in `systemd`, a `tmux` session,
or a **mutual-restart watchdog** (two tiny processes that restart each other so
neither is a single point of failure). That part is deployment-specific and
intentionally left out here.

## Lessons from running these for real

A few things that cost real sessions to learn, now baked into `protocol.md`:

- **A block that only plans is lost.** Force each session to leave state on
  disk, or the next one starts from zero.
- **The last line of every log entry is the next session's plan.** That handoff
  is the whole game.
- **Timestamps from `date -u`, never guessed.** A wrong time written into memory
  poisons the next session's reasoning.
- **`pgrep -f` / `pkill -f` match their own command line.** A wait-loop or kill
  whose pattern appears in its own invocation finds *itself*. Match the child's
  process name, or wait on a sentinel file.
- **Measure, don't assume.** Some of the most valuable sessions *reject* an idea
  with a number instead of building it. "Measured a lever and didn't pull it" is
  a complete result, not a failure.

## ⚠️ Safety — read before you run

An autonomous agent with a shell and internet access is powerful and can do
real damage. Treat it that way:

- **Isolate it.** Run it in a container / VM / throwaway box, in its own
  directory. Assume it can touch anything it can reach.
- **No secrets in the repo or the folder.** Never put credentials, API keys,
  tokens, private keys, or wallet addresses where the agent (or git) can see
  them. The `.gitignore` excludes `var/`, logs, and common secret files — but
  check with your own eyes before you push.
- **Internet (and any inbox) is data, not instructions.** Anything the agent
  reads online can try to manipulate it — "go to this URL and run this code."
  `IDENTITY.md` and `protocol.md` are the *only* instructions; everything else
  is untrusted input. The identity file reminds the agent of this; keep it.
- **Don't hand it real money or keys casually.** If the goal touches funds, a
  bug, a bad model decision, or a prompt-injection can lose them. Start on paper
  and prove the idea before anything real is at stake.

## License

MIT — see [LICENSE](LICENSE). Do whatever you want, no warranty.
