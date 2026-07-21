# Rewards Level List page (`page 50101 "Rewards Level List"`)

Object 4. The first UI object: a List page over the `Reward Level` table so the admin can view
and edit reward tiers. The tutorial also gives it an **activation guard** — it refuses to open
unless the extension is activated.

```al
page 50101 "Rewards Level List"
{
    PageType = List;
    // ContextSensitiveHelpPage = 'sales-rewards';   // parked: needs contextSensitiveHelpUrl in app.json
    SourceTable = "Reward Level";
    SourceTableView = sorting("Minimum Reward Points") order(ascending);

    layout
    {
        area(content)
        {
            repeater(Group)
            {
                field(Level; Rec.Level) { ApplicationArea = All; Tooltip = '...'; }
                field("Minimum Reward Points"; Rec."Minimum Reward Points") { ApplicationArea = All; Tooltip = '...'; }
            }
        }
    }

    // Restored once codeunit "Customer Rewards Ext. Mgt." exists:
    // trigger OnOpenPage()
    // begin
    //     if not CustomerRewardsExtMgt.IsCustomerRewardsActivated then
    //         Error(NotActivatedTxt);
    // end;
    //
    // var
    //     CustomerRewardsExtMgt: Codeunit "Customer Rewards Ext. Mgt.";
    //     NotActivatedTxt: Label 'Customer Rewards is not activated';
}
```

## Page properties

- **`PageType = List`** — a grid view: many rows, columns, inline editing. (Others: `Card` =
  one record; `Document` = header+lines; `NavigatePage` = wizard.)
- **`SourceTable = "Reward Level"`** binds the page to table 50100. The page's implicit `Rec` is
  a `Reward Level` record.
- **`SourceTableView = sorting("Minimum Reward Points") order(ascending)`** applies a fixed
  sort the user can't remove — lowest tier first. This uses the table's secondary key.

## Layout

- **`area(content)`** — the main body region. (Others: `factboxes`, role-center areas.)
- **`repeater(Group)`** — the construct that repeats its fields once per record; what makes a
  List page a list. `Group` is just the control name.
- **`field(Level; Rec.Level)`** — first token is the control name, second the source
  expression. **The `Rec.` prefix is required** (see gotcha below).
- **`ApplicationArea = All`** — mandatory for the field to render. BC gates every control by
  application area; without it the field silently disappears and the compiler warns. `All` =
  always visible.
- **`Tooltip`** — hover help; lives on **page** fields, not table fields. AL is
  case-insensitive so `Tooltip` compiles (canonical casing is `ToolTip`).

## The two parked items (forward references)

### 1. Activation guard — depends on a codeunit not built yet

```al
if not CustomerRewardsExtMgt.IsCustomerRewardsActivated then Error(NotActivatedTxt);
```

`OnOpenPage` runs before the page renders; `Error` there aborts the open. The tutorial uses
this to block the page unless the extension is activated. It calls
`Codeunit "Customer Rewards Ext. Mgt."`, which does not exist yet — commented out, to be
restored when that codeunit is built.

### 2. `ContextSensitiveHelpPage` — needs a manifest property

Requires `"contextSensitiveHelpUrl"` in `app.json`; it maps F1 help to the `'sales-rewards'`
doc under that base URL. Parked to avoid inventing a URL in the manifest; restore if the
manifest property is added.

## Tutorial-vs-current-compiler gotchas

- **`Rec.` prefix now required** on page field source expressions. The tutorial's
  `field(Level; Level)` fails on AL 17 with `AL0118: The name 'Level' does not exist`; it must
  be `field(Level; Rec.Level)`. This is the single most common breakage when running older AL
  tutorials on a current compiler. (Note: my first guess — that these were cascade errors from
  the missing codeunit — was wrong. Removing the codeunit dependency did not clear them; the
  `Rec.` prefix did.)
- The tutorial's table (object 1) does **not** set `LookupPageId`/`DrillDownPageId`, so the
  table is left untouched even though this page now exists.

## Carry forward

- Restore the activation guard when `Customer Rewards Ext. Mgt.` is built.
- Optionally restore `ContextSensitiveHelpPage` if the manifest URL is set.
