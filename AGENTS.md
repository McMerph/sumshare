# SumShare

Follow `CODING_STANDARDS.md` when writing or reviewing code.

## Platforms

Every feature must work on Android, iOS, macOS, and Windows before it is done. Pick only packages that support all four.

## Verifying

Run `dart format lib test integration_test tool`, `flutter analyze`, and `flutter test` before calling a change done.

Each push runs the same checks on GitHub, and `integration_test` on all four platforms. On a phone, `flutter test integration_test` uninstalls the app afterwards and deletes its groups. Run it in a copy with another application ID. On Android, run `flutter build apk --debug` in the copy first, or Flutter uninstalls the original app.

## Agent skills

Keep planning, research, and handoffs in `.scratch/`, which is not tracked by git. Tracked files are public, so keep them self-contained. Leave staging, commits, and pushes to the developer.

End each pull request description with every tool that wrote its commits, such as "Generated with Claude Code and Codex". The `Co-Authored-By` lines of the commits name them.

### Issue tracker

For specs, tickets, and Wayfinder, read `docs/agents/issue-tracker.md`.

### Triage labels

For incoming reports, use the five local statuses in `docs/agents/triage-labels.md`.

### Domain docs

Before exploring SumShare, read `docs/agents/domain.md` for the single glossary and architecture decisions.
