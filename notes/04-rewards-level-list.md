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

---

## From the tutorial: the anatomy of a page

The structure of a page is hierarchical and breaks down into **three sections**.

### 1. Metadata section

The first block contains metadata for the overall page — the page type, the source table it
shows data from, its number and name, and several properties. For example:

```al
page 50101 "Rewards Level List"
{
    PageType = List;
    SourceTable = "Reward Level";
    SourceTableView = sorting("Minimum Reward Points") order(ascending);
    ApplicationArea = All;
    UsageCategory = Lists;
```

### 2. Layout section

The second section describes the page layout — the **visual parts** on the page.

```al
layout
{
    area(content)
    {
        repeater(Group)
        {
            field(Level; Level)
            {
                ApplicationArea = All;
                Tooltip = 'Specifies the level of reward that the customer has at this point.';
            }

            field("Minimum Reward Points"; "Minimum Reward Points")
            {
                ApplicationArea = All;
                Tooltip = 'Specifies the number of points that customers must have to reach this level.';
            }
        }
    }
}
```

**Control tooltips.** Per the user-assistance model for Business Central, apps are expected to
apply tooltips to controls on pages. In the client, tooltips appear when you point to the
caption of the control. The default is an empty string, meaning no tooltip is offered. In the
example, the `Tooltip` property is set for the fields.

**Application areas.** The `ApplicationArea` property sets the application areas that apply to
the control. Application areas represent a feature in the system that lets developers,
administrators, and users define differentiated user experiences — areas are mapped to controls
to show or hide them on page objects, enabling more or fewer business scenarios. The tag has the
format *name*, where *name* is the application area, any combination of letters (Aa–Zz) and
numbers (0–9) without spaces. For example, to specify the Basic and Fixed Assets areas, set the
property to `Basic, FixedAssets`. Set it to `All` and the control always appears. If one or more
application areas are enabled in a session, any control **not** tagged with an application area
won't appear.

**Discoverable pages or reports.** The `UsageCategory` property is a required setting used
together with `ApplicationArea`. It enables a page or report to be discoverable through the
**Tell Me** feature. If `UsageCategory` is `None` or not specified:

- The page or report won't show up in search.
- Users can't bookmark a link to it from the user interface.

### 3. Published actions section

The third section details the actions published on the page. In the Rewards Level List page, no
custom actions are defined.

---

### How this maps to our actual object

Our compiled `page 50101` currently does **not** set `ApplicationArea` or `UsageCategory` at the
page level (only `ApplicationArea = All` on each field). Consequence: per the rule above, the
page is **not yet discoverable via Tell Me** and can't be bookmarked. To make it discoverable,
add to the metadata section:

```al
ApplicationArea = All;
UsageCategory = Lists;
```

(The tutorial's layout example also uses the bare-name field form `field(Level; Level)`; our
object uses `field(Level; Rec.Level)` because the current compiler requires the `Rec.` prefix —
see the gotcha above.)
