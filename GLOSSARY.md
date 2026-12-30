# SumShare

The words SumShare uses for sharing costs. Use them in the app, the code, and the docs.

## Language

**Group**

People who track shared costs together, whether for a single event or over time. Every group has one currency. People who count points type their own unit, such as `pts`. The currency can be changed later at a **conversion rate**.

**Participant**

A person represented in a **group**, identified by a name unique within that group. Someone can add a participant by name even if that person has no **account** or never installs SumShare.
_Avoid_: Member, user

**You**

The **participant** in a **group** who the person using this device picked as themselves. A group can have no "you".
_Avoid_: Me, owner

**Expense**

One cost divided equally among one or more selected **participants**. Its total is the sum of all **contributions** toward that expense.

**Payer**

A **participant** who covered some or all of an **expense**. A payer can have no **share** of that expense.

**Contribution**

The total a **payer** paid toward one **expense** across all payment methods. A contribution can be greater or less than the payer's **share**.

**Share**

The portion of an **expense** allocated to a selected **participant**. An excluded participant has no share of that expense.

**Leftover**

A **minor unit** that remains when an **expense** doesn't divide equally. **Participants** take turns paying leftovers, in the order they joined the **group**.
_Avoid_: Remainder, rounding difference

**Repayment**

A record of money one **participant** sent to another outside SumShare to settle up within a **group**. It stands on its own even if an **expense** is later changed or deleted.

**Suggested repayment**

An amount one **participant** could send another to settle all or part of their **balances**. A suggestion leaves both balances unchanged until someone records a **repayment**.

**Overpayment**

A **repayment** larger than the sender owes the **group** or larger than the group owes the recipient. It can still be recorded after a warning.

**Record**

An **expense** or **repayment** kept in a **group**.

**Note**

Optional text on an **expense** or **repayment** that helps people tell it apart from others. It can also say how someone paid, such as "Sam paid $20 cash, $10 by card".
_Avoid_: Comment

**Conversion rate**

How much one currency is worth in another when a **group** changes its currency, such as 1 USD = 150 JPY. The person making the change enters it.
_Avoid_: Exchange rate

**Minor unit**

The smallest unit of a currency, such as a cent. $10.00 is 1000 minor units.

**Balance**

A **participant**'s running total within one **group**, including their **starting balance**, **contributions**, **shares**, and **repayments**. A positive balance means the group owes that participant money. A negative balance means the participant owes the group money.

**Summary**

One **participant**'s total paid, total **share**, and **balance** within a **group**.

**Starting balance**

What a **participant** already owes or is owed when a **group** starts, brought from another app, from paper, or from an earlier group. The starting balances of a group add up to zero.
_Avoid_: Initial debt, opening balance

**Archived group**

A **group** kept as history. It can be read, unarchived, or deleted, but its **participants**, **records**, and **balances** can't be changed.
_Avoid_: Closed group, finished group

**Archive note**

The text at the top of an **archived group**. It starts as the date of archiving and can be changed, for example to "Sam moved out".
_Avoid_: Resolution, comment

## Sync language

These terms apply only to sync.

**Account**

An identity someone uses to open synced groups on their devices. Within one group it is linked to exactly one **participant**, and everyone linked to a group has the same rights.
_Avoid_: User, member, viewer

**Sponsor**

Someone who pays for sync for a **group**. A synced group can have several sponsors. Sponsoring gives no extra editing rights and is independent of who paid for an **expense**.

**Invitation**

A single-use offer from someone linked to a synced **group** that links whoever accepts it to one specific **participant**.
_Avoid_: Join link, invite code
