# Run SumShare in the browser

Date: 2026-12-29

Supersedes [Use Flutter for all four platforms](0001-flutter-for-all-four-platforms.md).

Publishing through app stores would keep us from reaching everyone on Android and iOS. A web address lets people open SumShare on Android, iOS, macOS, and Windows without installing anything. We support Chrome, Edge, Safari, and Firefox from the versions under `browserslist` in [package.json](../../apps/web/package.json).

## One static build

We use Svelte 5, SvelteKit, and TypeScript. SvelteKit builds static files that we can serve without an application server. The host serves `index.html` for app addresses because a group created in a browser has an id the build can't know. The browser chooses the screen. This means the first screen needs JavaScript.

We test plain TypeScript in Node.js and Svelte components in Chromium with Vitest. Playwright runs journeys in Chromium, Firefox, and WebKit against the same static files we intend to publish.

## Saving on one device

We will keep groups in the browser so people can record expenses offline without an account. A service worker will cache the app after the first visit. The expense rules stay in ordinary TypeScript functions so they can also run outside the browser. Effect will handle operations that can fail, such as reading and saving groups.

Browser storage has a size limit. Groups belong to one site address and browser profile on one device. Another browser or device starts empty. Clearing site data or the browser reclaiming space can erase the only copy. We accept that risk for the first version. Keeping storage separate from screens and expense rules lets us add sync later.
