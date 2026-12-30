# Use Flutter for all four platforms

Date: 2026-12-23

Superseded on 2026-12-29 by [Run SumShare in the browser](0002-run-sumshare-in-the-browser.md).

SumShare uses one Flutter codebase for Android, iOS, macOS, and Windows, with SQLite for storage. Every feature must work on all four platforms before it is considered done.

We chose Flutter over .NET MAUI, which also covers all four platforms. The first version works offline and doesn't use Firebase, so Flutter's one known gap, described below, doesn't affect it.

## What each platform needs

| Platform | Build on | Tools |
| --- | --- | --- |
| Android | Mac, Windows, or Linux | Android Studio |
| iOS | Mac | Xcode |
| macOS | Mac | Xcode |
| Windows | Windows | Visual Studio with C++ tools |

Emulators and simulators are enough for daily work. Before a release, test on a real Android phone and a real iPhone. Apple's [review guidelines](https://developer.apple.com/app-store/review/guidelines/) ask for testing on a device before submission.

## Sync on Windows, later

Google provides ready-made Firebase plugins for Flutter. [Its documentation](https://firebase.google.com/docs/flutter/setup#available-plugins) says that Firebase on Windows is "not intended for production use cases, only local development workflows". We therefore can't rely on those plugins in a released Windows app.

Firebase also accepts ordinary HTTPS requests, through what it calls its REST API. An app can use it on any platform without the plugins. When we design sync, test this approach first, and consider using it on all four platforms so they share the same code.
