# Customer Card page extension (`pageextension 50100 "Customer Card" extends "Customer Card"`)

Object 6. Adds `Reward Level` and `Reward Points` to the Customer Card, after the `Name` field.

```al
pageextension 50100 "Customer Card" extends "Customer Card"
{
    layout
    {
        addafter(Name)
        {
            field(RewardLevel; RewardLevel)      // bound to a page variable (Text)
            {
                ApplicationArea = All;
                Caption = 'Reward Level';
                ToolTip = '...';
                Editable = false;
            }
            field(RewardPoints; Rec.RewardPoints) // bound to the table-extension field
            {
                ApplicationArea = All;
                Caption = 'Reward Points';
                ToolTip = '...';
                Editable = false;
            }
        }
    }

    // Restored once the codeunit exists (name to be reconciled -- see naming clash below):
    // trigger OnAfterGetRecord()
    // var
    //     CustomerRewardsMgtExt: Codeunit "Customer Rewards Ext Mgt";
    // begin
    //     RewardLevel := CustomerRewardsMgtExt.GetRewardLevel(Rec.RewardPoints);
    // end;

    var
        RewardLevel: Text;
}
```

## From the tutorial: creating a page extension

Entering the **`tpageext`** shortcut creates the basic layout for a page extension object when
you're using the AL Language extension in Visual Studio Code.

Whether you're creating a new page or extending an existing page, you add a new `.al` file to
your project and describe the page object in code. The basic difference: for a **new** page you
define the entire page, whereas when **modifying** an existing page you only add the extra
functionality or modify the existing page.

You can use keywords in the **layout** section of a page extension to place and move fields and
groups on the page. Similarly, in the **actions** section, you can use keywords to place actions
in the ribbon.

In this example, the keyword **`addafter(Name)`** indicates that you want to add the fields after
the `Name` field, which is already present on the Customer Card page.

## Layout positioning keywords

- `addfirst`, `addlast`, `addbefore(control)`, `addafter(control)` — insert new controls
  relative to existing ones.
- `movefirst`, `movelast`, `movebefore`, `moveafter` — relocate existing controls.
- Anchoring against a Microsoft control (`Name`) means the extension depends on that control
  existing; anchor to stable, prominent fields.

## Two fields, two different bindings

- **`RewardPoints` -> `Rec.RewardPoints`** — bound to the actual column added to `Customer` in
  object 5. Stored data. Needs the `Rec.` prefix.
- **`RewardLevel` -> `RewardLevel`** — bound to a **page variable** (`RewardLevel: Text`), not a
  table field. No `Rec.` prefix because it is not on the record. A **computed, display-only**
  value, recalculated each time the card loads and never stored.
- Both are `Editable = false` — read-only; the system owns them.

## Derived vs stored level (design difference from master)

The tutorial computes the level on the card via `OnAfterGetRecord` (fires once per record as the
page loads) and does **not** store it:

| | Derived (this branch/tutorial) | Stored (master) |
|---|---|---|
| Correctness | Always fresh from current points | Must recalc + persist on change |
| Storage | None | A `Reward Level` field on Customer |
| Filter/report by level | No (exists only on this page) | Yes |
| Extra logic needed | None | `RecalculateAllCustomers` |

Neither is wrong; the tutorial picks the simpler, non-persisted approach.

## Forward references / open issues

- **`GetRewardLevel(points): Text`** — returns the level name for a points value. Parked with
  the `OnAfterGetRecord` trigger until the codeunit exists.
- **Codeunit name clash across snippets:**
  - This page references `Codeunit "Customer Rewards Ext Mgt"` (no periods).
  - The Rewards Level List page references `Codeunit "Customer Rewards Ext. Mgt."` (with periods).
  - These are different object names. When the codeunit is built, pick one canonical name and
    fix the other reference. One of the two tutorial snippets has a typo.
