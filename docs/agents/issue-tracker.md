# Local Markdown issue tracker

Keep each feature in `.scratch/<feature>/`. Publish locally by writing the files there. Fetch a ticket by reading its path. Use titles when referring to tickets.

- Put the spec in `spec.md` and individual implementation tickets in `issues/NN-<slug>.md`, starting at 01.
- Record triage in a `Status:` line using [the local vocabulary](triage-labels.md). Mark implementation tickets resolved after the developer commits the work.
- Append discussion under `## Comments`. Record findings needed by later implementation tickets under `## Findings` in the spec. Date changes to agreed decisions in the affected document.

## Wayfinding operations

- Read `map.md` first. Use one decision per file in `issues/` under the same effort. Keep implementation tickets in a separate feature directory.
- Record `Type:` as research, grilling, prototype, or task. Start with `Status: open`. Use `Blocked by: 01, 02` for dependencies within the effort.
- Pick the first open ticket in filename order whose blockers are all resolved. Skip claimed and deferred tickets. Save `Status: claimed` before working.
- Save research under the effort's `research/` directory. Link findings from the relevant ticket.
- Append the outcome under `## Answer`, set `Status: resolved`, then link the ticket by title with a one-line summary under `## Decisions so far` in the map.
