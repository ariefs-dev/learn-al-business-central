# Reward Level table (`table 50100 "Reward Level"`)

Object 1. The foundational data object: stores each configurable reward level as a
`Level` name and a `Minimum Reward Points` threshold. Everything else (list page,
customer level assignment, calculation logic) depends on this existing first.

```al
table 50100 "Reward Level"
{
    Caption = 'Reward Level';
    DataClassification = CustomerContent;

    fields
    {
        field(1; Level; Text[20]) { Caption = 'Level'; DataClassification = CustomerContent; }

        field(2; "Minimum Reward Points"; Integer)
        {
            Caption = 'Minimum Reward Points';
            DataClassification = CustomerContent;
            MinValue = 0;
            NotBlank = true;

            trigger OnValidate()
            var
                RewardLevel: Record "Reward Level";
                tempPoints: Integer;
            begin
                tempPoints := "Minimum Reward Points";
                RewardLevel.SetRange("Minimum Reward Points", tempPoints);
                if not RewardLevel.IsEmpty() then
                    Error('Minimum Reward Points must be unique');
            end;
        }
    }

    keys
    {
        key(PK; Level) { Clustered = true; }
        key("Minimum Reward Points"; "Minimum Reward Points") { }
    }

    trigger OnInsert() begin Validate("Minimum Reward Points"); end;
    trigger OnModify() begin Validate("Minimum Reward Points"); end;
}
```

## Object header

- **ID 50100** must fall inside the `idRanges` in `app.json` (50100–50149). Out-of-range IDs
  are a compile error.
- **`Caption`** is the localizable display name; the object name (`"Reward Level"`) is the
  immutable identifier used in code and metadata.
- **`TableType`** was omitted — it defaults to `Normal` (a SQL-backed table). A redundant
  `TableType = Normal` gets stripped by the linter.
- **`DataClassification`** is mandatory GDPR metadata. Set at table scope, it becomes the
  default for fields that don't override it.

## Fields

### `field(1; Level; Text[20])`

- The field **number** is the persistent identity in the SQL schema — never renumber or
  repurpose a shipped field number; data is keyed to it, not the name.
- **`Text[20]` vs `Code[20]`:** `Text` preserves input verbatim. `Code` upper-cases, trims,
  and is the conventional type for identifiers/keys in BC. Because the primary key is a `Text`
  field here, `gold` and `GOLD` are **distinct** primary keys — a `Code` field would have
  collapsed them. A divergence from BC convention, but faithful to the tutorial.

### `field(2; "Minimum Reward Points"; Integer)`

- **`MinValue = 0`** and **`NotBlank = true`** are declarative constraints enforced by the
  platform — no trigger code needed.
- Note `NotBlank` on an `Integer`: blank for a numeric field means `0`, so this forbids `0`.
  Combined with `MinValue = 0`, the only rejected value is literally `0`; anything ≥ 1 passes.

## `OnValidate` — the uniqueness check

- Field-level `OnValidate` fires when the field is **`Validate`'d** — via UI entry or an
  explicit `Validate()` call. Direct assignment (`Rec."Minimum Reward Points" := 5`)
  **bypasses it**. That is exactly why the table triggers call `Validate` explicitly.
- `RewardLevel` is a **separate record variable** — its own cursor over the same table,
  independent of `Rec`. `SetRange` applies a filter; `IsEmpty()` issues an existence check
  (`SELECT TOP 1`, fetches no data — cheaper than `FindFirst`/`Count`).
- The `tempPoints` local is unnecessary — `SetRange("Minimum Reward Points",
  "Minimum Reward Points")` reads `Rec`'s value directly. Harmless tutorial verbosity.
- **`Error`** raises a runtime error that **rolls back the enclosing write transaction** in
  BC's implicit-commit model. A string literal instead of a `Label` works but is not
  translatable and trips text-constant analyzer rules.

### The real defect — self-inclusion

The filtered set is not scoped to *other* records. On `OnModify` → `Validate`, the record
already persists in SQL with this value, so `IsEmpty()` returns false against the row itself
and **any no-op re-save of an existing level throws**. Insert is fine (row not yet committed).
Fix is to exclude self:

```al
RewardLevel.SetFilter(Level, '<>%1', Level);
RewardLevel.SetRange("Minimum Reward Points", "Minimum Reward Points");
```

Left as the tutorial has it unless we decide to fold in the fix.

## Keys

- **PK** on `Level`, clustered — physical row order and the uniqueness constraint. One
  clustered key per table.
- The **secondary key** on `Minimum Reward Points` is a non-clustered index. It exists to
  support the level-lookup query later:
  `SetCurrentKey("Minimum Reward Points")` + `SetFilter('<=%1')` + `FindLast()` to get the
  highest qualifying threshold. Without the key that query works but scans/sorts; with it,
  it's an index seek.

## Table triggers

- `OnInsert` / `OnModify` run on the actual DB write (`Insert(true)` / `Modify(true)` — the
  `true` runs triggers). They force the field-level `OnValidate` to execute even when the
  value arrived by assignment rather than UI validation, closing the bypass gap above. This is
  also what surfaces the self-inclusion bug on modify.

## Things to carry forward

- Later objects reference the key field by its tutorial name **`Level`** (an earlier draft
  called it `Reward ID`).
- The secondary key on `Minimum Reward Points` is deliberately there for the calculation
  codeunit.
- The self-inclusion bug in `OnValidate` is latent; adding new levels works, editing an
  existing one without changing its points does not.
