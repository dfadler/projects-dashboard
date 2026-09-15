# projects-dashboard

A small, DIY status dashboard: real GitHub repo data (open PRs, latest CI
run, recent issue activity) combined with live Claude Code session status,
rendered as one static HTML page.

Originally built inside [dfadler/agent-config](https://github.com/dfadler/agent-config)
as two independent prototypes — [`dfadler/agent-config#173`](https://github.com/dfadler/agent-config/issues/173)
(the GitHub dashboard) and [`dfadler/agent-config#172`](https://github.com/dfadler/agent-config/issues/172)
(the session-status receiver) — then combined into one view in
[`dfadler/agent-config#240`](https://github.com/dfadler/agent-config/issues/240),
which is what made this its own tool rather than agent-config material. See
[`dfadler/agent-config#170`](https://github.com/dfadler/agent-config/issues/170)
for the original research this grew out of.

## What's here

- **`diy-dashboard-prototype.sh`** — pulls open PR count, latest CI
  conclusion, and recent issue activity for a list of `owner/repo` args via
  the `gh` CLI, and renders a static HTML dashboard. When a
  session-status-hook-receiver instance is reachable, each repo's card also
  shows live Claude Code sessions correlated to it. See the script's own
  `--help` and header comment for the full behavior.
- **`session-status-hook-receiver/`** — a standard-library-only Python HTTP
  server that tracks live Claude Code session status (blocked/needs-input,
  done, ended) from `Notification`/`Stop`/`SessionEnd` hooks, served at
  `GET /status` as JSON. See `session-status-hook-receiver/README.md` for
  full setup, validation notes, and the hooks/tailing comparison.

## Quick start

```bash
# Terminal 1: the session-status receiver (optional — the dashboard degrades
# gracefully if this isn't running)
python3 session-status-hook-receiver/receiver.py --port 8787

# Terminal 2: render the dashboard
./diy-dashboard-prototype.sh -o /tmp/dashboard.html dfadler/agent-config
open /tmp/dashboard.html
```

## Development

```bash
make venv   # build .venv from requirements-dev.txt
make check  # everything CI runs: lint, typecheck, test, coverage-py
```

Requires `shellcheck`, `shfmt`, and `bats-core` for the shell side
(`brew install shellcheck shfmt bats-core`).

## License

MIT — see [LICENSE](LICENSE).
