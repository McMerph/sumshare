# SumShare

**Split expenses with anyone, even offline.**

SumShare is a local-first expense-sharing app for mobile and desktop. Keep track of who paid, how much each person owes, and how to settle up after a trip, a shared meal, or a month of household bills.

> **Project status** — SumShare is in planning. There’s no installable build yet.

## How it works

Imagine three friends on a road trip. Alex pays $90 for a hotel and Sam pays $30 for fuel. They split both expenses equally with Jo.

Each person’s share is $40. To settle up, Sam pays Alex $10 and Jo pays Alex $40.

You’ll be able to enter both expenses and see those balances even when you’re offline.

## Free app and optional cloud sync

The **free, open-source app** will let you create groups, record expenses, split costs, and track repayments on your device. You won’t need an account or a subscription to use it offline.

**Paid cloud sync** will be optional. It will keep shared expenses up to date across devices and group members. You’ll be able to keep working offline and sync when you reconnect.

## Technical direction

- **Local storage** — The app will read and write expenses in SQLite so everyday actions can happen without waiting for a network request.
- **Cloud sync** — A separate sync layer will connect the local database to Firebase for subscribers. Expense calculations will stay independent of Firebase.
- **Performance** — We’ll target smooth scrolling on high-refresh-rate displays and measure sync latency across regions.

## Get involved

We’re using GitHub Issues to plan SumShare. If you’ve run into a tricky expense split, open an issue with a worked example. Include who paid, who shared the cost, and what you’d expect each person to owe. Please use fictional names and amounts.

## License

We plan to release the app under an open-source license. We haven’t chosen the license yet.
