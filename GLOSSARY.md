# SumShare

The words SumShare uses for sharing costs. Use them in the app, the code, and the docs.

## Language

**Group**

People who track shared costs together in one currency, whether for a single event or over time.

**Participant**

A person represented in a **group**, identified by a name unique within that group. Someone can add a participant by name even if that person has no **account** or never installs SumShare.
_Avoid_: Member, user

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

An **expense**, **repayment**, or **write-off** kept in a **group**.

**Minor unit**

The smallest unit of a currency, such as a cent. $10.00 is 1000 minor units.

**Balance**

A **participant**'s running total within one **group**, including **contributions**, **shares**, **repayments**, and **write-offs**. A positive balance means the group owes that participant money. A negative balance means the participant owes the group money.

**Summary**

One **participant**'s total paid, total **share**, and **balance** within a **group**.

**Archived participant**

A **participant** who can no longer be selected on new expenses or repayments, whose past records stay and whose **balance** a **write-off** holds at zero.
_Avoid_: Removed participant, deleted participant

**Write-off**

A record that spreads an **archived participant**'s remaining **balance** equally among the participants who were not archived when it was created.
_Avoid_: Forgiveness, debt cancellation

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
