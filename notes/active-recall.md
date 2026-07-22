# Active recall — Business Central / AL

Test yourself. **Answer out loud (or write it) before expanding.** Retrieving from memory is what
builds it — reading the answer first doesn't. Come back in a day, then a week; the ones you miss are
the ones worth repeating.

> How to use: read the question, answer fully from memory, *then* click to check. Mark the ones you
> missed and redo just those tomorrow.

---

## 1 · AL fundamentals & objects

<details><summary>Q1. Name the AL object types you used and what each is for.</summary>

- **table** — stores data (rows + typed fields).
- **page** — the UI a user sees/edits a table through (List, Card, NavigatePage…).
- **codeunit** — a container for logic (business rules, events).
- **tableextension** — adds fields to *Microsoft's* tables without editing them.
- **pageextension** — adds fields/actions to *Microsoft's* pages.
- **permissionset** — grants access to objects (not built on the tutorial branch).
</details>

<details><summary>Q2. Why can't you edit the standard Customer table directly, and what do you use instead?</summary>
It's part of the base application (Microsoft's code) — you can't modify it. You create a
**tableextension** that adds your fields; BC merges them into the table at runtime.
</details>

<details><summary>Q3. Object IDs must be unique per ___ , not globally. Give an example.</summary>
Per **object type**. `table 50100` and `page 50100` and `tableextension 50100` can all coexist —
they're different types. (That's why the project reused 50100 across a table, a page, and extensions.)
</details>

<details><summary>Q4. Where is your allowed object ID range declared, and what happens if you go outside it?</summary>
In **`app.json`** under `idRanges` (here `50100–50149`). Objects outside it fail to **compile**;
extension **fields** outside it may compile but get **rejected at publish** by the server.
</details>

<details><summary>Q5. What are the three rules about table extensions?</summary>
- Only tables with `Extensible = true` can be extended.
- System/virtual tables (IDs ≥ 2,000,000,000) can't be extended.
- One tableextension per table **per app** (but many apps can each extend the same table).
</details>

---

## 2 · Tables & fields

<details><summary>Q6. What is the singleton table pattern and how do you implement it?</summary>
A table meant to hold exactly one row (config/setup). Implement with a blank **`Code[10]
"Primary Key"`** field that's always left empty — every `Get('')` returns the same single row.
</details>

<details><summary>Q7. Difference between the Text and Code field types?</summary>
**`Code`** auto-uppercases and trims — used for identifiers/keys (item no., customer no.).
**`Text`** stores input verbatim (case preserved). Keying on `Text` makes `gold` and `GOLD` distinct.
</details>

<details><summary>Q8. What does DataClassification do? CustomerContent vs SystemMetadata?</summary>
It's mandatory GDPR metadata on every field/table. **`CustomerContent`** = data the tenant's users
authored (reward tiers). **`SystemMetadata`** = system/config/licensing state tied to no person
(activation code + dates). It drives the personal-data export/erasure tooling.
</details>

<details><summary>Q9. When does a field's OnValidate trigger fire — and what bypasses it?</summary>
It fires when the field is **`Validate`'d** — via UI entry or an explicit `Validate()` call. A direct
assignment (`Rec.Field := x`) **bypasses** it. That's why table triggers often call `Validate`.
</details>

<details><summary>Q10. Why does the Reward Level table have a second key on Minimum Reward Points?</summary>
To support the level lookup: filter by points and grab the highest qualifying threshold efficiently.
Without the key the query still works but scans/sorts; with it, it's an index seek. It's also the
sort the list page and wizard rely on.
</details>

---

## 3 · Pages & UI

<details><summary>Q11. On a page, how must you reference a source-table field on the current compiler? What breaks if you don't?</summary>
With the **`Rec.` prefix**: `field(Level; Rec.Level)`. The old bare-name form
`field(Level; Level)` fails with "The name 'Level' does not exist" — the #1 way older AL tutorials
break today.
</details>

<details><summary>Q12. What two properties make a page discoverable in "Tell Me" / searchable?</summary>
**`ApplicationArea`** and **`UsageCategory`**. Without `UsageCategory`, the page won't appear in
search and can't be bookmarked.
</details>

<details><summary>Q13. Why won't a page field render if it has no ApplicationArea?</summary>
BC gates every control by application area. A control with no `ApplicationArea` tag is hidden in the
UI (and the compiler warns). `All` = always visible.
</details>

<details><summary>Q14. How do you add fields to the Customer Card after the Name field without editing it?</summary>
A **pageextension** with a `layout` section using **`addafter(Name)`**. (Positioning keywords:
`addfirst`, `addlast`, `addbefore`, `addafter`, plus the `move*` variants.)
</details>

<details><summary>Q15. "Derived vs stored" — Reward Level was derived on the card. What's the tradeoff?</summary>
**Derived** (computed in `OnAfterGetRecord`): always fresh, no storage, no recalculation logic — but
it exists only on that page, so you can't filter/report on it, and on a *list* it runs a query per
row. **Stored** (a real field): filterable/reportable and cheap to display, but you must recalculate
and persist it whenever points/levels change.
</details>

<details><summary>Q16. What page type is a wizard, and how are its "steps" actually implemented?</summary>
**`NavigatePage`**. There's no real paging — each step is a **group** whose `Visible` is toggled by a
boolean, driven by an `Option Step` variable. Even spacing is a field bound to an empty string.
</details>

<details><summary>Q17. What does InFooterBar = true do on a wizard action?</summary>
Places the action at the **bottom** of the page (the wizard button row: Back / Next / Finish) instead
of the top ribbon.
</details>

---

## 4 · Codeunits & events

<details><summary>Q18. Why put logic in codeunits instead of on pages or tables?</summary>
Clean design, **reuse**, and **security** — you can grant a user permission to *run* a codeunit that
touches a sensitive table without giving them direct table access. Centralizing logic also prevents
the same calculation drifting across many triggers.
</details>

<details><summary>Q19. Difference between an event publisher and a subscriber?</summary>
A **publisher** marks a point where an event is raised (often an empty-bodied method with an
`[IntegrationEvent]` / `[BusinessEvent]` attribute). A **subscriber** (`[EventSubscriber(...)]`)
listens and runs code when that event fires.
</details>

<details><summary>Q20. How do you add a reward point when a sales order is released — without touching the base app?</summary>
Subscribe to the base **`Release Sales Document`** codeunit's **`OnAfterReleaseSalesDoc`** event, and
in the subscriber increment the sell-to customer's Reward Points. Events are how you hook into core
processes without modifying Microsoft's code.
</details>

<details><summary>Q21. What does the "CanHandle" + codeunit-pointer pattern achieve?</summary>
The setup singleton stores *which codeunit* handles activation. `CanHandle()` returns true only if
that pointer equals the current codeunit's ID. This lets the real handler be swapped for a **mock**
(e.g. in tests) without changing any caller — indirection via a codeunit ID stored as data.
</details>

<details><summary>Q22. What is EventSubscriberInstance = StaticAutomatic?</summary>
It controls how a codeunit's subscribers bind to events. `StaticAutomatic` (the default) means
subscribers are statically bound and the system manages the codeunit instances — they fire
automatically when the event is raised.
</details>

<details><summary>Q23. GetRewardLevel returns the level for a given points value. What's the rule, and the NONE cases?</summary>
Return the **highest** level whose `Minimum Reward Points ≤ the customer's points`. Return **NONE**
when there are no levels at all **or** the points are below every threshold.
</details>

---

## 5 · Install & deployment

<details><summary>Q24. What makes a codeunit an install codeunit, and when does OnInstallAppPerCompany run?</summary>
`Subtype = Install`. `OnInstallAppPerCompany` runs (per company) on **first install** or on
**reinstall of the same version** — automatically; you never call it.
</details>

<details><summary>Q25. How do you tell a fresh install from a reinstall inside the install codeunit?</summary>
Check **`ModuleInfo.DataVersion`** (via `NavApp.GetCurrentModuleInfo`). A fresh install has
`DataVersion = Version.Create(0,0,0,0)` (no archived data yet); a reinstall carries the prior version.
</details>

<details><summary>Q26. Why did the install codeunit have to seed the setup table for activation to work?</summary>
Activation routes through `CanHandle()`, which needs the setup row's codeunit-pointer set to the
management codeunit. Until the install codeunit wrote that value, `CanHandle` returned false and
activation fell through to the mock/no-op — so activation silently failed.
</details>

<details><summary>Q27. Install code runs only on ___ , not on ___ . Why does that matter for testing?</summary>
Only on **fresh install**, not on **upgrade**. A `ForceSync` republish over an existing install is
still an upgrade, so `OnInstallAppPerCompany` wouldn't fire and the seeding wouldn't run — which is
why uninstall + unpublish (a true fresh install) was the right move.
</details>

---

## 6 · Publishing gotchas (learned the hard way)

<details><summary>Q28. Give a concrete example of "it compiles but it won't publish."</summary>
An extension **field ID outside the app's range** (e.g. `10001` when the range is `50100–50149`).
The compiler accepts it silently; the server rejects it at publish.
</details>

<details><summary>Q29. First publish of the dev branch failed with "removing fields is not allowed." What actually happened?</summary>
The sandbox already had another branch installed. All branches share the **same app ID**, so BC
treated the new publish as an **upgrade** — and it refuses to drop/rename published fields or change
keys, to protect existing data. The tables had a different shape, so every changed field tripped it.
</details>

<details><summary>Q30. How do you resolve a schema-incompatible upgrade in a dev sandbox — and why not just ForceSync?</summary>
**Uninstall + unpublish** the old version, then publish fresh (no prior schema to compare). Prefer
this over `ForceSync` because ForceSync is still an upgrade, so the **install codeunit wouldn't run**
and your seeding would be skipped.
</details>

<details><summary>Q31. Why can only one of your three branches be installed on the sandbox at a time?</summary>
They share one **app ID (GUID)**, so BC sees them as the *same app*. To install two side by side,
one would need a different app ID in `app.json`.
</details>

---

## 7 · Method & mindset

<details><summary>Q32. What build order did you follow, and why?</summary>
**Bottom-up:** data (tables) → screens (pages) → logic (codeunits) → wiring (events/install). You
can't show or calculate what doesn't exist yet, and compiling after each object keeps errors tiny.
</details>

<details><summary>Q33. What does it mean to "park" a forward reference?</summary>
When object A needs object B that isn't built yet, **comment out** the reference (with a restore
note), keep compiling, and **restore** it once B exists. It keeps the project green throughout a
bottom-up build.
</details>

<details><summary>Q34. A missing codeunit made unrelated field references look broken. What's the lesson?</summary>
Compiler errors **cascade and mislead**. The first plausible explanation is often wrong — change one
thing and **recompile** to confirm the real cause rather than trusting the hypothesis.
</details>

<details><summary>Q35. Two behaviors of the release-time accrual you'd tighten for production?</summary>
- **No activation guard** — points accrue even before the extension is activated.
- **No idempotency** — reopen + re-release the same order counts another point. (Fix: a flag field
  so each order accrues once.)
</details>

---

## 8 · Scenarios — apply it

These have no single line to memorize — reason through them. Say your decision **and your
justification** before checking. Several have more than one defensible answer; the reasoning matters
more than the verdict.

<details><summary>S1. A manager wants a report that lists every customer with their reward tier, filtered to Gold and above. On this branch, Reward Level is computed on the card, not stored. Can you build that report as-is? What would you change?</summary>

**No — not cleanly.** The level is a *derived page variable*, so it doesn't exist in the database;
you can't filter or report on a value that was never stored. Options:

1. **Store the level** — add a `Reward Level` field to the Customer table and populate it whenever
   points change (this is the `master` design). Now you can filter/report normally.
2. Compute in the report's dataitem trigger per row — works, but you can't push the filter to SQL,
   so "Gold and above" means fetching everyone and filtering in code (slow at scale).

The report requirement is exactly the case where **stored beats derived**. Derived was fine for a
single card; reporting/filtering flips the tradeoff.
</details>

<details><summary>S2. You need to store a company-wide "reward points expiry policy" (one value for the whole company). New table or something else — and how do you shape it?</summary>

A **singleton setup table**: a `Code[10] "Primary Key"` left blank, one row, read with `Get('')`.
That's the idiomatic BC config pattern (like `Sales & Receivables Setup`). Don't invent a
one-row-with-a-real-key table or store it on every customer — a singleton makes "there is exactly
one policy" explicit and easy to fetch.
</details>

<details><summary>S3. Marketing wants points to accrue when an order is *posted*, not when it's released. What do you change, and what do you watch out for?</summary>

Change the **event you subscribe to** — instead of `OnAfterReleaseSalesDoc`, subscribe to a posting
event on the sales-post codeunit (e.g. an `OnAfter...Post` event that gives you the posted document /
customer). Watch out for:

- **Posting releases first** — make sure you're not now double-counting (release accrual + post
  accrual). Pick one moment.
- **Idempotency** — posting can produce multiple documents (invoice, shipment); accrue once per order,
  not once per posted artifact.
- The subscriber signature must match the chosen event exactly.
</details>

<details><summary>S4. QA reports a customer got 3 points from a single order. How did that happen on this branch, and how would you prevent it?</summary>

The accrual subscriber has **no idempotency**: each `OnAfterReleaseSalesDoc` adds a point, and an
order can be **reopened and re-released** repeatedly. Three release cycles → three points. Prevent it
with a **flag on the sales header** (a `Boolean "Reward Point Accrued"` via a tableextension) set on
first accrual and checked before accruing again — accrue only when the flag is false, then set it.
(That's the `master` approach.)
</details>

<details><summary>S5. You add a new field to the Customer table extension, publish, and it's rejected. Give two *different* reasons this could happen and how you'd tell them apart.</summary>

1. **Field ID out of range** — the field number isn't in `app.json`'s `idRanges`. The publish error
   names the field/range. Fix: renumber into range.
2. **Schema-incompatible upgrade** — you *renamed/removed* a previously published field, or changed a
   key; BC blocks it ("removing fields is not allowed") to protect data. Fix: keep old fields, or
   uninstall + unpublish for a fresh install in dev.

Tell them apart by **reading the error**: "not within the range" = #1; "cannot be located / removing
fields not allowed / changing key" = #2.
</details>

<details><summary>S6. You want both the tutorial-design and the production-design extensions installed on the same sandbox at once to compare them live. What has to change?</summary>

They currently share one **app ID**, so BC treats them as the same app (only one installs). Give one
of them a **different `id` (GUID)** in `app.json` — then they're two distinct apps and can coexist.
(You'd likely also want distinct object IDs if the ranges overlap and both extend the same base
objects, to avoid collisions.)
</details>

<details><summary>S7. Your list page shows a computed Reward Level column and users say the customer list is slow. Diagnose and fix.</summary>

The column is computed in **`OnAfterGetRecord`**, which runs `GetRewardLevel` — a DB query — **for
every visible row on every refresh**. On thousands of rows that's a query storm. Fixes, best first:

1. **Store the level** as a real field and bind the column to it (no per-row query).
2. If it must stay derived, make it a **FlowField/CalcFormula** or otherwise push work to SQL rather
   than per-row AL.
3. At minimum, don't show the derived column in the default view.

Same derived-vs-stored tradeoff — this time the cost lands on a *list*.
</details>

<details><summary>S8. A teammate's install codeunit works when they debug it but the seed data never appears after a normal deploy to a sandbox that already had the app. Why?</summary>

Install code (`OnInstallAppPerCompany`) runs on **fresh install**, not on **upgrade**. Republishing
over an already-installed app is an upgrade, so the install trigger doesn't fire. Either uninstall +
unpublish first (true fresh install), or move the "must run on new versions too" logic into an
**upgrade codeunit** (`OnUpgradePerCompany`) with upgrade tags.
</details>

<details><summary>S9. You must call an external API to validate activation codes, but you want the build to be testable offline. How would you structure it?</summary>

**Route the external call through an event** and provide a **mock**. Raise an event ("get status from
server") and have a subscriber do the real HTTP call — gated by a `CanHandle()` check that reads a
setup pointer. In tests, point the setup at a mock codeunit (or let the default no-op/mock respond)
so no real network call happens. This is exactly the activation pattern on this branch: the seam is
the event, and the setup's codeunit-ID field chooses real vs mock.
</details>

<details><summary>S10. Compile fails with "The name 'Amount' does not exist in the current context" on a page field, but the field clearly exists on the source table. Most likely cause?</summary>

Missing **`Rec.` prefix**. The current compiler requires `field(Amount; Rec.Amount)`; the bare
`field(Amount; Amount)` produces exactly this misleading error. (Classic when copying older tutorial
code.)
</details>

<details><summary>S11. You want the Reward Points column on the customer list, but it's not showing after you publish. Walk through what you check.</summary>

1. **Did it publish?** Confirm VS Code said "successfully published."
2. **Which view?** The default **tile/brick** view shows only a fixed field set — added fields don't
   appear there. Switch to the **grid/list** view, or **Personalize → + Field** and drag it in.
3. **Is it in the Personalize field list?** If yes → it published; you just need to place it. If no →
   it didn't publish; redeploy.

The field existing ≠ the field being visible in every view.
</details>

<details><summary>S12. A stakeholder asks you to "just quickly hide the Blocked field on the Customer Card for our users." How, without touching Microsoft's page?</summary>

A **pageextension** on `Customer Card`. You can't delete a base control, but you can set its
`Visible` (or `Enabled`) to `false` in a `modify(Blocked)` block, or bind it to a boolean you control.
Same principle as adding fields — you extend and adjust, never edit the base object.
</details>

---

### Suggested spaced-recall schedule
- **Day 0** (today): answer all; note the misses.
- **Day 1**: redo only the ones you missed.
- **Day 3** and **Day 7**: full pass again.
- Anything you miss twice → turn into its own flashcard or re-read that object's note.
- **Scenarios**: revisit after the recall questions feel easy — they're the real test of transfer.
