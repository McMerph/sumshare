# SumShare

Follow `CODING_STANDARDS.md` when writing or reviewing code.

## Platforms

Every feature must work on Android, iOS, macOS, and Windows in current Chrome, Edge, Safari, and Firefox wherever those browsers are available. Pick packages that support all four platforms and browsers.

## Verifying

From the repository root, run `pnpm check`, `pnpm test`, `pnpm build`, and `pnpm test:e2e` before calling a change done. See the [README](README.md#run-it-from-source) for setup. Rebuild after changing the app because Playwright serves the files in `apps/web/build/`.

Every push runs the same checks. Vitest runs TypeScript tests in Node.js and component tests in Chromium. Playwright tests the same production build in Chromium and Firefox on Ubuntu and WebKit on macOS. Keep retries off.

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
