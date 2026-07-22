# Customer List page extension (`pageextension 50101 CustomerList extends "Customer List"`)

Object 7. Adds a **Reward Levels** action to the Customer List's `&Customer` menu, promoted to
the ribbon.

```al
pageextension 50101 CustomerList extends "Customer List"
{
    actions
    {
        addfirst("&Customer")
        {
            action("Reward Levels")
            {
                ApplicationArea = All;
                Image = CustomerRating;
                Promoted = true;
                PromotedCategory = Process;
                PromotedIsBig = true;
                ToolTip = 'Open the list of reward levels.';

                // Restored once codeunit "Customer Rewards Ext Mgt" exists (name to be reconciled):
                // trigger OnAction()
                // var
                //     CustomerRewardsExtMgt: Codeunit "Customer Rewards Ext Mgt";
                // begin
                //     if CustomerRewardsExtMgt.IsCustomerRewardsActivated then
                //         CustomerRewardsExtMgt.OpenRewardsLevelPage
                //     else
                //         CustomerRewardsExtMgt.OpenCustomerRewardsWizard;
                // end;
            }
        }
    }
}
```

## From the tutorial: actions

In Business Central, **actions** are displayed at the top of each page — the **action bar**. Each
page has a different set of actions depending on the page type and the processes it supports. To
build the right set of actions, understand your customer's business processes.

### `Image`

The `Image` property specifies the icon associated with an action, from the Business Central
**Action Icon Library**. Default size is 16x16 px; promoted actions can display larger 32x32
images. You provide the *name* of a library image — not your own file.

### `Promoted`

Indicates whether the action is promoted — elevated to a promoted category in the action bar and
in the group where it's defined. It makes a copy of the action and places it on the action bar
where it's easier to find. Promoted actions are set up on the Actions, Navigate, or Report menus,
but also configured to display on the Home tab; you can hide them on the menus and only show them
on the Home tab.

### `PromotedCategory`

Sets a category for a promoted action, grouping similar actions under a common caption. There are
**20 categories**: `New` (New menu), `Process` (Process menu), `Report` (Report menu), and
`Category4`–`Category20` (generic Category N menus). By default the category names are used as the
ribbon captions; you'll usually want to re-caption `Category4`–`Category10` and beyond.

### `PromotedIsBig`

Displays the action before other actions in the action bar regardless of its position in the AL
definition. If more than one action sets `PromotedIsBig = true`, they appear before other actions
in the order they're defined in AL.

### `OnAction`

Runs when a user selects the action:

```al
if CustomerRewardsExtMgt.IsCustomerRewardsActivated then
    CustomerRewardsExtMgt.OpenRewardsLevelPage
else
    CustomerRewardsExtMgt.OpenCustomerRewardsWizard;
```

The code checks whether the extension is activated. If so, it opens the Rewards Level page. If
not, it runs the customer rewards wizard page (created in a later module).

## Anatomy notes

- **`actions { }`** is the action counterpart to `layout { }`; the same positioning keywords
  (`addfirst`, `addlast`, `addafter`, ...) target **menu groups** rather than fields.
- **`addfirst("&Customer")`** inserts the action first inside the existing `&Customer` group; the
  `&` marks the keyboard accelerator (`Alt+C`).

## Modern vs inline promoted syntax

- This uses the **classic inline** `Promoted` / `PromotedCategory` / `PromotedIsBig` properties.
- Modern BC prefers a separate `area(Promoted)` block with `actionref`s, decoupling where an
  action is defined from how it's promoted.
- The inline form still compiles with **zero warnings** on this compiler (AL 17), so it is fine
  for the tutorial; newer code uses the `actionref` style.

## Forward references / open issues

- Two more codeunit methods owed: **`OpenRewardsLevelPage`** and **`OpenCustomerRewardsWizard`**
  (plus `IsCustomerRewardsActivated`, already owed). The wizard *page* is a later object.
- **Codeunit name clash** persists: this page and the Customer Card use
  `"Customer Rewards Ext Mgt"` (no periods); the Rewards Level List uses
  `"Customer Rewards Ext. Mgt."` (with periods). Reconcile when the codeunit is built.

## Added later: Reward Points / Reward Level columns

Beyond the tutorial. A `layout` section was added (`addafter(Name)`) to also show the two values
on the customer **list**, not just the card:

- **Reward Points** binds to `Rec.RewardPoints` (a stored field) directly.
- **Reward Level** is not stored, so it's computed per row via a page variable in
  `OnAfterGetRecord` calling `GetRewardLevel(Rec.RewardPoints)` — the same derived approach as the
  Customer Card.

**Client tip:** added fields don't appear in the customer list's default **tile/brick** view.
Switch to the grid/list view, or **Personalize -> + Field** and drag them in.

**Performance tradeoff:** `OnAfterGetRecord` runs `GetRewardLevel` (a DB query) for *every visible
row*, on every refresh. Invisible on Cronus (5 customers); on a list of thousands this per-row
query is a real cost. A **stored** level field (as on `master`) would render with no per-row query.
Same derived-vs-stored tradeoff as object 6, now visible on a list instead of a single card.
