# Fork notes

Fork of [jkeskikangas/pi-claude-subscription](https://github.com/jkeskikangas/pi-claude-subscription).

## What differs from upstream

- At load the extension registers every chat model of the running pi's built-in Anthropic catalog
  (`getBuiltinModels("anthropic")` from `@earendil-works/pi-ai/providers/all`), instead of the
  snapshot in `src/catalog.ts`. A new Claude model appears in `claude-sdk/*` as soon as pi ships it,
  including in `enabledModels` and the scoped `/model` list, which pi resolves before
  `session_start`. The snapshot remains the fallback when the catalog cannot be read.
- At load the extension sets `process.report.excludeNetwork` (`src/report.ts`). On Linux the Agent
  SDK calls `process.report.getReport()` to detect musl whenever it starts Claude Code, and that
  report resolves the host name of every open socket with blocking DNS lookups. With MCP servers
  connecting, the first prompt of a session froze pi for 78 seconds on WSL: their requests timed
  out after 60 seconds and pi closed them, so `tool_search` found none of their tools.
- `package-lock.json` tracks the newest Claude Agent SDK within the declared range, through a
  `fork: bump Claude Agent SDK` commit that `scripts/sync-upstream.sh` recreates on each run.

Tests for the fork live in `test/fork.test.ts`:
`node --experimental-strip-types --test test/fork.test.ts`.

## Staying current

`scripts/sync-upstream.sh` rebases the fork onto upstream `main`, bumps the Agent SDK, runs
typecheck and all tests, and force-pushes `main` with a lease. It stops without pushing on a
rebase conflict or failing checks. It runs daily from `~/.local/bin/pi-auto-update`, before
`pi update --all`, which then installs the new `main` into pi.
