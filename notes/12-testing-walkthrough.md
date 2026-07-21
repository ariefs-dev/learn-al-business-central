# Testing walkthrough — the rewards flow end to end

How to verify the whole extension after a **fresh install** on a Business Central sandbox.
Describes the `dev` branch (tutorial design) behavior. Each step lists what to **Do** and what to
**Expect**, plus the quirks worth seeing.

> Publish note: this must be a **fresh install** (uninstall + unpublish any prior version first),
> or the install codeunit's seeding won't run and activation/levels won't appear. See
> `05-customer-tableextension.md` for the schema-upgrade block that makes this necessary.

## What a fresh install already did (object 11)

On `OnInstallAppPerCompany`, the install codeunit:

- **Seeded the setup pointer** — wrote this app's management codeunit id into
  `Customer Rewards Mgt. Setup`, so `CanHandle` returns true and activation uses the real handler.
- **Inserted default levels** — Bronze 10, Silver 20, Gold 30, Platinum 40.
- **Back-filled points** — +1 per existing *released* sales order, per sell-to customer.

The steps below verify all of it.

---

## Step 1 — Activate the extension

Exercises the wizard (obj 9), the activation engine + mock (obj 8), the assisted-setup
registration (obj 10), and the seeded setup pointer (obj 11).

**Do:**
1. `Alt+Q` -> **Assisted Setup**.
2. Open **Customer Rewards assisted setup guide** (its presence proves obj 10 registered it).
3. **Welcome:** tick **"I understand and accept these terms"** -> **Next** enables -> click Next.
4. **Activation:** enter any **14-character** code, e.g. `REWARDS1234567` -> click **Activate**.
5. **Finish:** click **Finish**.

**Expect:** the wizard closes and the **Reward Levels** list opens automatically.

**Under the hood:** `Activate` -> raises the event -> subscriber checks `CanHandle` (true because
obj 11 seeded the pointer) -> mock returns success -> an activation record is written. Success here
confirms the seeding worked; otherwise you'd see *"Activation failed."*

**Validation to see once:** enter a 5-character code -> *"Activation code must have 14 digits."*
The mock approves any non-blank 14-char code; the only real rule is the length.

---

## Step 2 — Confirm the default levels seeded

Exercises the install seeding (obj 11) and the list page (obj 4).

**Do:** `Alt+Q` -> **Reward Levels** (or the **Reward Levels** ribbon button on the Customer List,
obj 7).

**Expect** four rows:

| Level | Minimum Reward Points |
|---|---|
| Bronze | 10 |
| Silver | 20 |
| Gold | 30 |
| Platinum | 40 |

Before activation this page refuses to open with *"Customer Rewards is not activated"* (the
`OnOpenPage` guard, obj 4). After activation it opens.

---

## Step 3 — Look at a customer

Exercises the Customer Card display (obj 6).

**Do:** `Alt+Q` -> **Customers** -> open one (e.g. **Adatum Corporation / 10000**).

**Expect:** a **Rewards** area with **Reward Points** and **Reward Level**. Points may already be
> 0 from the install back-fill. The level is computed live from points (`NONE` until 10).

---

## Step 4 — Earn a point

Exercises the accrual subscriber (obj 8). Points accrue when a sales order is **released**.

**Do:**
1. `Alt+Q` -> **Sales Orders** -> **New**.
2. **Customer:** the same customer as Step 3 (e.g. `10000`).
3. Add a line: **Type** = Item, **No.** = any item (e.g. `1896-S`), **Quantity** = `1`.
4. **Release** the order: **Home** ribbon -> **Release** -> **Release** (not Post).
5. Reopen that customer's card.

**Expect:** **Reward Points** increased by exactly **1**.

**Quirks worth confirming (documented behavior of this branch):**
- **No activation guard on accrual** — points accrue on release even without activation. Activation
  only gates the *pages*, not the earning.
- **No idempotency** — Reopen + Release the same order again -> another point. `master` prevents
  this with a flag field.

---

## Step 5 — Watch a level get assigned

Exercises `GetRewardLevel` (obj 8). Reaching Bronze needs 10 points; a quick proof instead:

**Do:**
1. `Alt+Q` -> **Reward Levels**.
2. Change **Bronze**'s *Minimum Reward Points* from `10` to `1`.
3. Reopen the test customer's card.

**Expect:** if the customer has >= 1 point, **Reward Level** now shows **Bronze**. Cross 20 and it
reads Silver, etc. — always the highest level qualified for.

Set Bronze back to `10` afterward for realistic thresholds.

---

## Pass criteria

- [ ] Assisted Setup lists the Customer Rewards wizard.
- [ ] Wizard: Next gated on terms; Activate gated on a 14-char code; Finish opens Reward Levels.
- [ ] Reward Levels shows Bronze/Silver/Gold/Platinum (10/20/30/40).
- [ ] Customer Card shows Reward Points and a computed Reward Level.
- [ ] Releasing a sales order increments that customer's Reward Points by 1.
- [ ] Reward Level reflects the highest threshold the points meet (`NONE` below the lowest).

If every box is ticked, all 11 objects are working together.
