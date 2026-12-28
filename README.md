# SumShare

**Split expenses with anyone, even offline.**

SumShare is a local-first expense-sharing app for mobile and desktop. Keep track of who paid, how much each person owes, and how to settle up after a trip, a shared meal, or a month of household bills.

> **Project status** — SumShare is in early development. There’s no installable build yet, but you can [run it from source](#run-it-from-source).

## How it works

Imagine three friends on a road trip. Alex pays $90 for a hotel and Sam pays $30 for fuel. They split both expenses equally with Jo.

Each person’s share is $40. To settle up, Sam pays Alex $10 and Jo pays Alex $40.

You’ll be able to enter both expenses and see those balances offline. Each group uses one currency. You can add people by name even if they never install the app.

You’ll choose who shares each expense. Say Jo skips dinner. Alex pays $20 of the $30 bill, Sam pays $10, and only the two of them split it. Each share is $15, so Sam owes Alex $5.

### How amounts are written

Amounts follow the country in your device’s language and region settings, not the language of the app or where you are. The same amount in US dollars looks like this:

| Country | Amount |
| --- | --- |
| United States | `$1,234.50` |
| Germany | `1.234,50 $` |

When you type an amount, SumShare is less strict. `12.50` and `12,50` both mean twelve and a half in every country, because two digits after the separator can only be cents. Three digits could be thousands, so there the country decides: type `1,200` in the United States and `1.200` in Germany.

If your language and region settings name different countries, SumShare may use the one from the language. For example, with “English (United States)” you may see `$1,234.50` even if your region is Germany.

If your currency isn’t in the list, you can type your own name or symbol for it, such as `XYZ`. It has no minor units, such as cents, so its amounts are always whole numbers, like `XYZ 1,050`.

## Free app and optional cloud sync

The **free, open-source app** will let you create groups, record expenses, split costs, and track repayments on your device. You won’t need an account or a subscription to use it offline.

**Paid cloud sync** will come after the first version and will be optional. One person will be able to sponsor sync for a whole group. Everyone they invite will be able to view and edit it with a free account.

## Technical direction

- **Local storage** — The app will read and write expenses in SQLite so everyday actions can happen without waiting for a network request.
- **Cloud sync** — The first version will work entirely on your device. Sync will come later.
- **Performance** — We’ll target smooth scrolling on high-refresh-rate displays.

## Run it from source

Install [Flutter](https://docs.flutter.dev/install) and the [tools for your platform](docs/adr/0001-flutter-for-all-four-platforms.md#what-each-platform-needs). `flutter doctor` tells you if something is missing.

| Platform | Commands |
| --- | --- |
| Android | `flutter emulators --launch <emulator id>`, then `flutter run -d emulator` |
| iOS, on a Mac | `xcrun simctl boot "iPhone 18 Pro"` and `open -a DeviceHub`, then `flutter run -d iphone` |
| macOS, on a Mac | `flutter run -d macos` |
| Windows, on Windows | `flutter run -d windows` |

`flutter emulators` lists the Android emulator ids, and `xcrun simctl list devices` lists the iPhones. While the app is running, press `r` to load code changes, `R` to restart the app, and `q` to quit.

## Get involved

If you’ve run into a tricky expense split, open a GitHub issue with a worked example. Include who paid, who shared the cost, and what you’d expect each person to owe. Please use fictional names and amounts.

## License

SumShare is released under the [MIT License](LICENSE). You can use, change, and share it, and even sell your own version, as long as you keep the copyright and license notice.

The currency data in [`lib/currencies/currency_data.dart`](lib/currencies/currency_data.dart) comes from Unicode CLDR and keeps its own [Unicode License](https://www.unicode.org/license.txt).
