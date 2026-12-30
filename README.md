# SumShare

SumShare is a web app for splitting expenses. Track who paid, how much each person owes, and how to settle up after a trip, a shared meal, or a month of household bills.

**Project status** — You can [run the app locally](#run-it-from-source). It opens on an empty Groups screen and follows your device’s light or dark theme. Use the gear to choose English or Russian, or leave “Default” selected to follow your browser’s language. Creating groups, sharing costs, and working offline are still in development.

SumShare supports Chrome and Edge 132, Firefox 147, Safari 18, iOS 18, and newer versions.

## How it works

Imagine three friends on a road trip. Alex pays $90 for a hotel and Sam pays $30 for fuel. They split both expenses equally with Jo.

Each person’s share is $40. To settle up, Sam pays Alex $10 and Jo pays Alex $40.

You’ll be able to enter both expenses and see those balances offline. Each group uses one currency. You can add people by name even if they never install the app.

You’ll choose who shares each expense. Say Jo skips dinner. Alex pays $20 of the $30 bill, Sam pays $10, and only the two of them split it. Each share is $15, so Sam owes Alex $5.

### How amounts are written

Amounts will follow your browser’s language. For example, with English (United States) you’ll see `$1,234.50` even if your device’s region is Germany. With German (Germany) the same amount looks like `1.234,50 $`. Changing the app’s language won’t change how amounts look.

Every group has a currency. If you’re counting points, you’ll be able to type your own unit, such as `pts`.

## Free app and optional cloud sync

The **free, open-source app** will let you create groups, record expenses, split costs, and track repayments on your device. You won’t need an account or a subscription to use it offline.

**Paid cloud sync** will come after the first version and will be optional. One person will be able to sponsor sync for a whole group. Everyone they invite will be able to view and edit it with a free account.

## Run it from source

Install the [Node.js](https://nodejs.org/) version in [`.nvmrc`](.nvmrc). From the repository root, enable the pnpm version pinned in [`package.json`](package.json), install dependencies, and start the development server.

```sh
corepack enable pnpm
pnpm install --frozen-lockfile
pnpm dev
```

Open the local address printed by Vite. Stop the server with Ctrl+C.

To try the production build, run `pnpm build`, then `pnpm preview`. Open [localhost:4173](http://localhost:4173). The server serves the static files in `apps/web/build/` and returns `index.html` for app addresses such as `/groups/road-trip`. Stop it before running Playwright.

### Run the checks

Install the test browsers once and again after updating Playwright. On Linux, add `--with-deps` after `install` to install system libraries too.

```sh
pnpm --filter web exec playwright install chromium firefox webkit
pnpm verify
```

`pnpm verify` runs these steps in order. You can also run them individually.

1. `pnpm check` runs Prettier, checks for missing or empty translations, and runs ESLint and svelte-check. ESLint also reports many functions that the oldest supported browsers don’t have.
2. `pnpm test` runs Vitest in Node.js and Chromium, including Guidepup’s virtual screen reader.
3. `pnpm build` creates a fresh production build.
4. `pnpm test:e2e` runs Playwright against the last build in Chromium, Firefox, and WebKit, including accessibility checks with axe-core.

## Get involved

If you’ve run into a tricky expense split, open a GitHub issue with a worked example. Include who paid, who shared the cost, and what you’d expect each person to owe. Please use fictional names and amounts.

## License

SumShare is released under the [MIT License](LICENSE). You can use, change, and share it, and even sell your own version, as long as you keep the copyright and license notice.

Currency data will come from Unicode CLDR under the [Unicode License](https://www.unicode.org/license.txt).
