# Coding standards

These rules apply when writing or reviewing code, including tests. Use Prettier, ESLint with `eslint-plugin-svelte`, `svelte-check`, and `@effect/tsgo` for code that uses Effect.

## Code layout

- Keep expense rules in ordinary TypeScript functions in `apps/web/src/lib/domain/`. They never import a UI framework, storage, or network code. From Effect, they import only `Result` and `Schema`.
- Storage and screens build on the domain. They never calculate shares, balances, or suggested repayments themselves.
- Use the terms from `GLOSSARY.md` in names, tests, and messages.
- Use full words in names, even in loops and one-line functions: `contribution`, not `c`.
- Name a map after its values and keys, such as `shareByParticipantId`, unless the code around it makes them obvious. End the name of an id with `Id`, such as `payerId`.

## SvelteKit

Follow [SvelteKit's project structure](https://svelte.dev/docs/kit/project-structure) inside `apps/web/`.

- Put pages and layouts in `src/routes/`. Keep components used by a single route beside that route.
- Put reusable code in `src/lib/`. SumShare uses the subdirectory `domain/` for expense rules.
- Use `<script lang="ts">` in components that need a script. Outside components, use [`.svelte.ts` modules](https://svelte.dev/docs/svelte/svelte-js-files) for runes and ordinary `.ts` files for everything else.

### Effect

- Use Effect for work that touches the world outside our code and can wait or fail, such as saving a group. Use ordinary functions for calculations, such as splitting an expense.
- Return a `Result` from a rule that can refuse a change, so that a caller can't forget the refusal. Don't throw for it.
- Describe saved data once with `Schema` in the domain, and take its TypeScript type from there. Give each kind of id its own type.
- Pass new ids and today's date into the expense rules.
- Keep Effect behind the storage interface, and run it in one place there. Screens receive plain TypeScript results, never run an Effect, and show success only after a write succeeds.

### Components

- Keep local state in the component that owns it. For shared state, use a class with `$state` fields in a `.svelte.ts` file. Create the instance in a common parent and share it through props or typed [`createContext`](https://svelte.dev/docs/svelte/context). Avoid mutable module globals and Svelte stores.
- Derive live previews by calling the domain rules.
- Save an expense only when the form is submitted. Editing the draft must leave the saved expense unchanged.
- Resizing a window must preserve the draft and focus.

## Generated files

- Never edit a file marked "Generated file" or SvelteKit's `.svelte-kit/` output. Change the source and regenerate it.

## Comments

- Write a comment only for something the code can't show, such as a hidden trap, a limit set by an outside tool, or the reason for a surprising choice. If a reader would understand the code correctly without the comment, delete it.
- Before writing a comment, try a clearer name or type.
- In a review, list every comment the change adds, with the mistake someone would make without it. Delete the ones that have no such mistake.

## Screens

- Keep a screen's local state and layout together. Give each part with its own job, such as a list, a row, or a large field, its own component. A small snippet can stay in the file that uses it.
- Names can be very long, or one long word without spaces. Every screen must stay usable with them on small phones, in wide windows, and with large text. Cover new screens in component tests.

## Money

- Store and calculate amounts as whole minor units, such as cents. Use `number` and never give it a fraction.
- Keep a conversion rate as a fraction of two whole numbers, such as 115 / 100 for 1.15. Calculate conversions with `bigint`.

## Tests

- Write tests in English and run the app in English by default. Test each behavior in one language only. Switch languages only when testing language selection itself. Don't test translations.
- Use test-driven development (TDD): write a failing test, then the code that makes it pass.
- Name a test after what should happen.
- Order tests as arrange, act, assert (AAA). A journey can repeat the act and assert steps. Put a blank line before checks and don't label the parts with comments.
- Test behavior through public interfaces.
- Test plain TypeScript with Vitest in Node.js. Test Svelte components in Vitest Browser Mode through the controls people use. Use Playwright for journeys through the production build.
- Test input variations where the rule lives. On a screen, test only that the rule is connected.
- Write expected amounts as plain numbers, such as `334`, that you worked out yourself. Don't calculate them in the test. A test that repeats the code's formula also repeats its mistakes.

## Branches and commits

Name branches as [Conventional Branch](https://conventional-branch.github.io) describes, such as `feature/record-repayments` or `chore/test-on-all-platforms`.

Write commit messages as [Conventional Commits](https://www.conventionalcommits.org), following the default rules of [`@commitlint/config-conventional`](https://github.com/conventional-changelog/commitlint/tree/master/%40commitlint/config-conventional).
