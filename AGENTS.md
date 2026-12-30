# SumShare

Follow `CODING_STANDARDS.md` when writing or reviewing code.

## Platforms

Every feature must work on Android, iOS, macOS, and Windows in Chrome, Edge, Safari, and Firefox wherever those browsers are available. Support the versions under `browserslist` in `apps/web/package.json` and newer. Pick packages that support all four platforms and browsers.

## Verifying

Run `pnpm verify` from the repository root before calling a change done. See the [README](README.md#run-it-from-source) for setup. Keep retries off.

## Agent skills

Keep planning, research, and handoffs in `.scratch/`, which is not tracked by git. Tracked files are public, so keep them self-contained. Leave staging, commits, and pushes to the developer.

End each pull request description with every tool that wrote its commits, such as "Generated with Claude Code and Codex". The `Co-Authored-By` lines of the commits name them.

### Svelte

When writing or reviewing Svelte code, use the [svelte-core-bestpractices](https://github.com/sveltejs/ai-tools/blob/main/tools/skills/svelte-core-bestpractices/SKILL.md) skill. If it isn't installed, read it at the linked address.

### Issue tracker

For specs, tickets, and Wayfinder, read `docs/agents/issue-tracker.md`.

### Triage labels

For incoming reports, use the five local statuses in `docs/agents/triage-labels.md`.

### Domain docs

Before exploring SumShare, read `docs/agents/domain.md` for the single glossary and architecture decisions.
