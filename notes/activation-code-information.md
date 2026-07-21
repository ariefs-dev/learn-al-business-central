# Activation Code Information table (`table 50101 "Activation Code Information"`)

Object 2. The tutorial's **single-activation-record** model: one row that records *which*
code activated the extension, *when*, and *when it lapses*. (Contrast `master`, where this
table is a catalog of many acceptable codes. On `dev` we follow the tutorial.)

```al
table 50101 "Activation Code Information"
{
    Caption = 'Activation Code Information';
    DataClassification = SystemMetadata;
    fields
    {
        field(1; ActivationCode; Text[14])
        {
            Caption = 'Activation Code';
            DataClassification = SystemMetadata;
            Description = 'Activation code used to activate Customer Rewards';
        }
        field(2; "Date Activated"; Date)
        {
            Caption = 'Date Activated';
            DataClassification = SystemMetadata;
            Description = 'Date Customer Rewards was activated';
        }
        field(3; "Expiration Date"; Date)
        {
            Caption = 'Expiration Date';
            DataClassification = SystemMetadata;
            Description = 'Date Customer Rewards activation expires';
        }
    }
    keys
    {
        key(PK; ActivationCode) { Clustered = true; }
    }
}
```

## Role in the activation architecture

The tutorial splits activation across **two** tables:

| Table | Responsibility |
|---|---|
| `Customer Rewards Mgt. Setup` (not built yet) | The **runtime switch** — a singleton with `Extension Activated`, `Terms Accepted`. What `IsActivated()` reads on every accrual. |
| `Activation Code Information` (this one) | The **record** of the activation event — which code, when activated, when it expires. |

This table is **not on the hot path**. Accrual won't query it per order; it reads the setup
singleton's boolean. This table records what happened and backs an **expiry** decision.

## Why `Text[14]` — and its consequences

A fixed width of 14 signals a **fixed-format token** (the module validates entered codes
against a specific expected value/shape). Because it is `Text`, not `Code`:

1. **Case sensitive.** `Text` stores exactly what is typed. A later `if EnteredCode =
   ExpectedCode` is case-sensitive. If you want case-insensitive activation, use `Code[14]`
   or `UpperCase()` before comparing.
2. **No trimming.** Trailing spaces are preserved (`Code` trims). Another source of surprise
   validation failures.

The field is sized to the token rather than padded to `Text[50]` — field length is schema,
so this signals precise intent.

## `DataClassification = SystemMetadata`

Every field declares `SystemMetadata`, not `CustomerContent`:

- **`CustomerContent`** — data the tenant's users authored (reward tiers). Subject to the
  customer's data governance / personal-data flows.
- **`SystemMetadata`** — system/config/licensing state, tied to no data subject.

An activation code and its dates describe the extension's **licensing state**, so
`SystemMetadata` is correct: it keeps these fields out of personal-data reports and off the
classification-review checklist. (Compare `Reward Level` = `CustomerContent`, because the
tenant defines what `GOLD` means.)

## The `Date` fields and `0D` semantics

Both are unconstrained and set programmatically. The nuance is the blank-date sentinel `0D`:

- An unpopulated `Date` reads as `0D`, and `0D < any real date`. A naive
  `if "Expiration Date" < Today()` treats a **blank** expiry as already expired — the opposite
  of "never expires." Expiry logic must handle `0D` explicitly.
- **`Today()` vs `WorkDate()`**: `Today()` is the machine's calendar date; `WorkDate()` is the
  user's work/posting date, which in demo databases (Cronus) is often a fixed date months from
  `Today()`. Mixing the two can make an activation read as expired the moment it is created.
  Pick one clock and use it consistently. The tutorial tends to use `Today()`.
- No trigger enforces `Expiration Date >= Date Activated`. The codeunit owns that invariant.

## The key — singleton by convention, not by constraint

```al
key(PK; ActivationCode) { Clustered = true; }
```

Keying on the code means the table **can hold many rows** (one per distinct code). The tutorial
writes it once and treats it as "the activation," but nothing enforces that:

- To read "the" activation, use `FindFirst()` (accept whatever single row exists) rather than
  `Get(x)` (needs the exact code). If a second code is ever inserted, `FindFirst` becomes
  order-dependent.
- A true singleton would key on a blank `Code[10] "Primary Key"` field so `Get('')` always
  hits the same row (the pattern `master`'s setup table uses). The tutorial does not.

"One activation record" is an **application invariant this schema does not guarantee.**

## What will touch this table later

- The wizard's Finish action / a codeunit `Activate` procedure — `Init`, set the three
  fields, `Insert`.
- An expiry check feeding `IsActivated()`.
- The **permission set** — needs `tabledata "Activation Code Information" = RIMD` (or at least
  RI), or activation writes fail for non-super users. Easy to forget.

## Divergences worth remembering

- **No `IsValid()` on the table.** Tutorial keeps validity in the codeunit; `master` puts it
  on the table so page + codeunit + wizard cannot disagree. On `dev` the validity rule lives
  in exactly one place (the codeunit) and everything must route through it.
- **`Description` on every field** — design-time documentation only, never rendered in the
  client. Distinct from `Caption` (user-facing, localized) and from page-field tooltips
  (which live on page fields, not table fields). Zero runtime cost.

## Net assessment

Correct and idiomatic as pure storage for the tutorial's design. Three things to carry into
the codeunit: **`Text` = case-sensitive/untrimmed validation**, **`0D` and `Today` vs
`WorkDate` for expiry**, and **singleton-by-convention** (use `FindFirst`, don't assume
exactly one row). Nothing to change in the table now — those are decisions the codeunit makes.
