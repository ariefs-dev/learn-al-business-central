# Spec: Customer Rewards Extension

Status: **IMPLEMENTED.** All objects built and compiling clean against BC 28.3 symbols.
Published to sandbox `AriefsBCSandbox`; wizard and admin pages verified in the client.
Pending: the reward-accrual walkthrough (steps 5-8 of the acceptance table).

## Deviation from the MS Learn module

The MS Learn "customer rewards" module models **`Activation Code Information`** as a single
activation record — `Activation Code`, `Date Activated`, `Expiration Date` — with no list of
acceptable codes; the wizard validates the entered code by other means and writes one row
recording the activation.

This extension deliberately uses a different model, chosen 2026-07-21: `Activation Code
Information` is a **catalog of valid codes** (one row per code), seeded at install and validated
by lookup, with activation *state* held separately in `Customer Rewards Mgt. Setup`. This supports
multiple codes and a management page (`50102 "Activation Codes"`) at the cost of diverging from the
tutorial's table shape. It is not a security boundary — the codes ship inside the app.

## Objective

A Business Central per-tenant extension (PTE) that rewards customers for placing sales orders.

**Business rules**

1. A customer accrues **one reward point per sales order**.
2. The user can set up **any number of reward levels**, each with a **minimum reward points** threshold.
3. A customer's **reward level** is the highest level whose threshold their points meet or exceed.
4. If **no reward levels are set up**, every customer's reward level is `NONE` — even if they have points.
5. The extension only starts accruing points once it has been **activated**: the user must accept the
   extension terms *and* enter a **valid activation code** through an **Assisted Setup wizard**.

**Users**

- *Business user* — views a customer's points and level on the Customer Card.
- *Administrator* — runs the setup wizard, defines reward levels.

**Success looks like:** an administrator installs the extension, completes the wizard, defines two or
three levels, creates sales orders, and sees each customer's points increment and level recalculate.

## Tech Stack

| | |
|---|---|
| Language | AL |
| Platform | Dynamics 365 Business Central, application `28.0.0.0`, platform `1.0.0.0`, runtime `17.0` |
| Tooling | VS Code + AL Language extension |
| Object ID range | `50100–50149` |
| Publisher | *(to confirm — see Open Questions)* |
| Features | `NoImplicitWith` |

Matches the sibling `../hello` project so symbols and toolchain are already known-good.

## Commands

Run from the VS Code command palette (`Ctrl+Shift+P`) with the workspace open:

| Purpose | Command |
|---|---|
| Download symbols | `AL: Download Symbols` |
| Compile only | `AL: Package` — `Ctrl+Shift+B` |
| Compile + publish + launch client | `AL: Publish` — `F5` |
| Publish without debugging | `AL: Publish without debugging` — `Ctrl+F5` |
| Clear published app | `AL: Clear credentials cache` then republish |

Compile from the shell (CI or scripted check):

```powershell
# path varies by AL extension version; resolve once and reuse
& "$env:USERPROFILE\.vscode\extensions\ms-dynamics-smb.al-*\bin\win32\alc.exe" `
    /project:"." /packagecachepath:".alpackages" /out:"customer-rewards-extension.app"
```

## Project Structure

```
app.json                  → Extension manifest (id, ranges, dependencies)
.vscode/launch.json       → BC server / sandbox connection profile
.alpackages/              → Downloaded symbol packages (gitignored)
src/
  Tables/                 → Table and tableextension objects
  Pages/                  → Page and pageextension objects
  Codeunits/              → Business logic and event subscribers
  Permissions/            → Permission set
spec.md                   → This document
tasks/                    → plan.md, todo.md (created at planning phase)
```

One object per file. Filename mirrors the object name, suffixed by type:
`RewardLevel.Table.al`, `RewardLevelList.Page.al`, `CustomerRewardsMgt.Codeunit.al`.

## Objects

### Tables

**`50100 "Reward Level"`** — the configurable levels.

| Field | No. | Type | Notes |
|---|---|---|---|
| Reward ID | 1 | `Code[20]` | Primary key. `NotBlank`. |
| Description | 2 | `Text[100]` | |
| Minimum Reward Points | 3 | `Integer` | `MinValue = 0`. Must be unique across levels. |
| Last Modified Date | 4 | `Date` | Set in `OnInsert` / `OnModify`. |

**`50101 "Activation Code Information"`** — valid activation codes and their expiry.

| Field | No. | Type | Notes |
|---|---|---|---|
| Activation Code | 1 | `Code[50]` | Primary key. |
| Expiration Date | 2 | `Date` | A code is valid when it exists and `Expiration Date >= Today()`. |

Exposes `IsValid()` as a table procedure. The validity rule lives on the table rather than in the
codeunit so the wizard, `ValidateActivationCode`, and the Activation Codes page cannot drift apart.

**`50102 "Customer Rewards Mgt. Setup"`** — singleton holding activation state.

| Field | No. | Type | Notes |
|---|---|---|---|
| Primary Key | 1 | `Code[10]` | Always blank — singleton pattern. |
| Terms of Use Accepted | 2 | `Boolean` | |
| Activation Code | 3 | `Code[50]` | The code the user entered. |
| Extension Activated | 4 | `Boolean` | True only when terms accepted **and** code valid. |

**`50100 "Customer Rewards Ext"` (tableextension on `Customer`)**

| Field | No. | Type | Notes |
|---|---|---|---|
| Reward Points | 50100 | `Integer` | `Editable = false`. Incremented by the accrual subscriber. |
| Reward Level | 50101 | `Code[20]` | `Editable = false`. `TableRelation = "Reward Level"."Reward ID"` with `ValidateTableRelation = false`, because `NONE` is a sentinel rather than a real record. Recalculated whenever points change or levels change. |

**`50101 "Sales Header Rewards Ext"` (tableextension on `Sales Header`)**

| Field | No. | Type | Notes |
|---|---|---|---|
| Reward Point Accrued | 50100 | `Boolean` | `Editable = false`. Makes accrual idempotent per order. |

Added during implementation, beyond the original object list. Rationale: a sales order header is
inserted *before* the sell-to customer is filled in, so an insert-only subscriber sees a blank
customer and accrues nothing. Accrual therefore also hangs off validation of
`Sell-to Customer No.`, and this flag is what guarantees "**one** point per order" — no second
point when the user changes the customer on an existing order.

### Pages

- **`50100 "Reward Level List"`** — `PageType = List`, `SourceTable = "Reward Level"`, editable.
  Columns: Reward ID, Description, Minimum Reward Points, Last Modified Date.
  `UsageCategory = Lists`, `ApplicationArea = All` so it is searchable via Tell Me.
- **`50101 "Customer Rewards Wizard"`** — `PageType = NavigatePage`, the Assisted Setup wizard.
  Three steps, `Back` / `Next` / `Finish` actions with visibility bound to step state:
  1. **Welcome & Terms** — describes the extension, checkbox to accept terms. `Next` disabled until accepted.
  2. **Activation** — text field for the activation code. Validated against `Activation Code Information` on `Finish`; an invalid or expired code shows an error and blocks completion.
  3. **Finish** — confirmation. Writes `Customer Rewards Mgt. Setup` with `Extension Activated = true`.
- **`50102 "Activation Codes"`** — `PageType = List`, `SourceTable = "Activation Code Information"`,
  editable, `UsageCategory = Administration`. Lists the codes the wizard accepts and adds a computed
  **Status** column (Valid / Expired) styled Favorable / Unfavorable. Added after implementation:
  the install codeunit seeds codes into a table that had no UI, so there was no way to discover or
  manage a valid code short of reading the source.
- **`50100 "Customer Card Rewards Ext"` (pageextension on `Customer Card`)** — adds a **Rewards** group
  showing Reward Points and Reward Level, plus an action opening Reward Level List.

### Codeunits

- **`50100 "Customer Rewards Mgt."`** — all business logic, no UI:
  - `GetSetup()` — reads/inserts the singleton.
  - `IsActivated(): Boolean`
  - `ValidateActivationCode(Code): Boolean`
  - `AccruePoint(CustomerNo)` — +1 point, then recalculate level.
  - `CalculateRewardLevel(Points): Code[20]` — highest level whose minimum ≤ points; `'NONE'` when the
    Reward Level table is empty **or** points are below every threshold.
  - `RecalculateAllCustomers()` — called after reward levels change.
- **`50101 "Customer Rewards Subscribers"`** — event subscribers only:
  - `Sales Header :: OnAfterInsertEvent` **and** `OnAfterValidateEvent` of `Sell-to Customer No.`,
    both funnelling into one `AccrueForOrder` helper filtered to `"Document Type" = Order`,
    guarded by `IsActivated()` and by the `Reward Point Accrued` flag.
  - `Reward Level :: OnAfterInsert/Modify/DeleteEvent` → `RecalculateAllCustomers()`.
- **`50102 "Customer Rewards Install"`** — `Subtype = Install`. Seeds activation codes and
  registers the Assisted Setup entry via `Codeunit "Guided Experience".InsertAssistedSetup`.
  Registration lives here rather than in a subscriber — it only needs to happen once, at install.

  Seeded codes (`OnInstallAppPerCompany`, idempotent):

  | Code | Expiry | Purpose |
  |---|---|---|
  | `REWARDS-DEMO` | today + 1 year | The normal happy path |
  | `REWARDS-TRIAL` | today + 30 days | A second valid code |
  | `REWARDS-EXPIRED` | yesterday | Exercises the expired-code rejection path |

### Permissions

- **`50100 "Customer Rewards"`** — permission set granting RIMD on the three new tables and the
  Customer extension fields.

## Code Style

```al
namespace <Publisher>.CustomerRewards;

using Microsoft.Sales.Customer;

codeunit 50100 "Customer Rewards Mgt."
{
    procedure CalculateRewardLevel(RewardPoints: Integer): Code[20]
    var
        RewardLevel: Record "Reward Level";
    begin
        RewardLevel.SetCurrentKey("Minimum Reward Points");
        RewardLevel.SetFilter("Minimum Reward Points", '<=%1', RewardPoints);
        if RewardLevel.FindLast() then
            exit(RewardLevel."Reward ID");

        exit(NoneLevelTok);
    end;

    var
        NoneLevelTok: Label 'NONE', Locked = true;
}
```

Conventions:

- PascalCase for objects, fields, variables, procedures. Quote names containing spaces.
- Explicit `ApplicationArea` on every page field and action.
- All user-facing text in `Label` variables — never inline string literals. `Locked = true` for
  non-translatable tokens.
- One object per file; `namespace` on every file; `using` only what is referenced.
- No `with` (the `NoImplicitWith` feature is enabled).
- Business logic lives in codeunits, not in page or table triggers — triggers delegate.
- Event subscribers live only in the subscriber codeunit, and each one is a thin call into
  `Customer Rewards Mgt.`.

## Testing Strategy

**Assumption:** this is a learning project, so verification is compile + manual, not an automated
test suite. Flag it now if you want an AL test app instead — it changes the structure.

Every task is verified by:

1. **Compile** — `Ctrl+Shift+B` produces zero errors and zero warnings.
2. **Publish** — `F5` deploys to the target environment without a schema-sync failure.
3. **Manual check** — the specific UI or behavior assertion named in that task's `Verify` line.

End-to-end acceptance walkthrough, run once the whole extension is built:

| # | Step | Expected |
|---|---|---|
| 1 | Publish to a clean environment | Extension installs; Assisted Setup lists "Set up Customer Rewards" |
| 2 | Create a sales order before activating | Customer's Reward Points stays `0` |
| 3 | Run the wizard, enter `REWARDS-EXPIRED` | `Finish` stays disabled; setup not activated |
| 4 | Run the wizard, accept terms, enter `REWARDS-DEMO` | Wizard completes; setup shows activated |
| 5 | Create a sales order, no reward levels defined | Points = 1, Reward Level = `NONE` |
| 6 | Add level `BRONZE` @ 1 point | Customer recalculates to `BRONZE` |
| 7 | Add level `SILVER` @ 5 points, create 4 more orders | Points = 5, level = `SILVER` |
| 8 | Delete `SILVER` | Customer falls back to `BRONZE` |

## Boundaries

**Always**

- Compile before considering any task done.
- Keep every object inside the `50100–50149` range.
- Guard all accrual logic behind `IsActivated()`.
- Use `Label` variables for user-facing text.

**Ask first**

- Adding a dependency to `app.json`.
- Changing the object ID range or the `application` / `runtime` version.
- Any change to `.vscode/launch.json` (it holds environment credentials/config).
- Adding a table field after that table has been published — schema changes on published data need care.
- Deviating from the object list above (extra tables, pages, or codeunits).

**Never**

- Commit an activation code, password, or tenant credential.
- Modify base-application objects directly — extensions only.
- Delete or renumber a published field.
- Write business logic inline in page triggers.

## Success Criteria

- [ ] Extension compiles with zero errors and zero warnings.
- [ ] Extension publishes to the target environment and appears in Extension Management.
- [ ] "Set up Customer Rewards" appears in the Assisted Setup list.
- [ ] The wizard cannot be completed without accepting terms **and** entering a valid, unexpired code.
- [ ] No points accrue while the extension is unactivated.
- [ ] After activation, each new sales order increments that customer's Reward Points by exactly 1.
- [ ] Reward Level is `NONE` when no reward levels exist, regardless of points.
- [ ] Reward Level is always the highest level whose minimum threshold the customer meets.
- [ ] Adding, editing, or deleting a reward level recalculates existing customers.
- [ ] Reward Points and Reward Level are visible but read-only on the Customer Card.
- [ ] All 8 rows of the acceptance walkthrough pass.

## Resolved Decisions

1. **Publisher and app ID** — `Default Publisher`, app id `64ab3786-9e6c-4a85-bdd2-f4c983012578`
   (generated by `AL: Go!`). App `name` set to `Customer Rewards`.
2. **Deployment target** — **cloud sandbox** `AriefsBCSandbox`, per the existing `launch.json`.
   Symbols downloaded successfully: application/base/system app `28.3.52162.*`.
3. **Accrual trigger** — on **order creation**, not posting. Implemented as insert +
   `Sell-to Customer No.` validation with an idempotency flag; see
   `50101 "Sales Header Rewards Ext"` above.
5. **Activation codes** — seeded by the install codeunit; see the table above.
6. **Testing** — manual verification only.

## Open Questions

4. **Points on order deletion.** If a sales order is deleted, should the point be revoked?
   Still unspecified. **Currently: no** — points are permanent once earned. Revoking would mean a
   `Sales Header :: OnAfterDeleteEvent` subscriber that decrements when `Reward Point Accrued`.
7. **Version control.** The directory is still not a git repo. `.gitignore` is written and ready
   (`.alpackages/`, `.snapshots/`, `*.app`, `rad.json`), but nothing is committed.
