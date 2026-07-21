# Customer Rewards Mgt. Setup table (`table 50102 "Customer Rewards Mgt. Setup"`)

Object 3. A **singleton** configuration table. In the tutorial's design it stores a pointer
to the codeunit that implements reward management, using an indirection (plug-in) pattern.

> Note: this differs from `master`, where the setup singleton instead holds
> `Terms of Use Accepted` / `Activation Code` / `Extension Activated` booleans. On `dev` we
> follow the tutorial's codeunit-pointer version.

```al
table 50102 "Customer Rewards Mgt. Setup"
{
    Caption = 'Customer Rewards Mgt. Setup';
    DataClassification = CustomerContent;

    fields
    {
        field(1; "Primary Key"; Code[10])
        {
            Caption = 'Primary Key';
            DataClassification = CustomerContent;
        }
        field(2; "Cust. Rew. Ext. Mgt. Cod. ID"; Integer)
        {
            Caption = 'Customer Rewards Ext. Mgt. Codeunit ID';
            DataClassification = CustomerContent;
            TableRelation = "CodeUnit Metadata".ID;
        }
    }

    keys
    {
        key(PK; "Primary Key") { Clustered = true; }
    }
}
```

## `field(1; "Primary Key"; Code[10])` — the singleton pattern

- Exists only to be a key, and is always left **blank** (`''`). Because every row shares the
  same blank key, the table can physically hold **exactly one row** — `Get('')` always returns
  it. This is the idiomatic BC setup/config table shape (mirrors `General Ledger Setup`,
  `Sales & Receivables Setup`).
- This is a **real** singleton enforced by the schema — unlike `Activation Code Information`,
  whose single-row nature was only a convention (`FindFirst`).

## `field(2; "Cust. Rew. Ext. Mgt. Cod. ID"; Integer)` — a codeunit pointer

Stores a **codeunit ID as data** — a pointer to which codeunit implements the reward logic.

- **`"CodeUnit Metadata"`** is a system **virtual table**. BC exposes every object's metadata
  as read-only virtual tables (`CodeUnit Metadata`, `Page Metadata`, `Table Metadata`, …),
  one row per object, keyed by `ID`.
- **`TableRelation = "CodeUnit Metadata".ID`** makes field 2 a validated foreign key into that
  catalog: the value must be the ID of a codeunit that actually exists. Gives a lookup
  (drop-down of codeunits) and referential validation for free.
- **Name vs caption:** AL identifiers cap at **30 characters**, so the object name is
  abbreviated to `"Cust. Rew. Ext. Mgt. Cod. ID"` while `Caption` spells out the readable
  *"Customer Rewards Ext. Mgt. Codeunit ID"*. Common pattern: cryptic short name, clear caption.

## Why store a codeunit ID — the indirection pattern

This is **indirection for extensibility**. Rather than calling the reward logic directly,
the setup *names* the codeunit to call, and callers invoke it dynamically:

```al
Codeunit.Run(Setup."Cust. Rew. Ext. Mgt. Cod. ID", SomeRec);
```

Payoff: another extension could point this field at *its own* codeunit and swap the
reward-calculation behavior without modifying this app — a lightweight strategy/plug-in
pattern.

### Tradeoff (honest assessment)

- More machinery than a rewards app strictly needs. `master` calls the management codeunit
  directly — simpler and type-checked at compile time.
- Dynamic dispatch trades **compile-time safety for runtime swappability**. A typo'd or unset
  ID here becomes a **runtime** error, not a compile error.
- The tutorial teaches it because the pattern is worth knowing, not because the app demands it.

## Carry forward

- Something must **seed** this row (blank `Primary Key`, the management codeunit's ID) —
  typically an install codeunit or a `GetSetup`-style getter that inserts on first read.
- The referenced management codeunit does not exist yet; the field is a pointer waiting for
  its target.
