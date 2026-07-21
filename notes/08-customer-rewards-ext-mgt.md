# Customer Rewards Ext Mgt codeunit (`codeunit 50101 "Customer Rewards Ext Mgt"`)

Object 8. The management codeunit — most of the extension's business logic. Un-parks the
forward references from objects 4, 6, and (partly) 7.

## From the tutorial: why codeunits, triggers, and events

Learning how to add business logic is a crucial step toward building the extension. A
**codeunit** is a container for AL code you can use across many application objects. Typically you
implement business logic in codeunits and call them from the object that needs the logic. The
`tcodeunit` shortcut scaffolds a codeunit in VS Code.

Generally you write code **in codeunits** instead of on the object it operates on. This promotes
clean design, reuse, and security. For example, users typically don't have direct access to
sensitive tables (like `General Ledger Entry`) or permission to modify objects. If you put the
code that operates on the general ledger in a codeunit, grant the codeunit access to the table,
and grant the user permission to run the codeunit, you don't compromise the table's security and
the user can still act through the codeunit.

If you must put code on an object instead, put it as close as possible to the object it operates
on (for example, code that modifies records goes in the triggers of the table fields).
Centralizing code avoids inconsistencies from repeating the same calculation in many places.

**Triggers** exist for: tables and table extensions, table fields, pages and page extensions,
reports, data items, XMLports, queries, and codeunits.

**Events** are a proven way to ease upgrades and reduce (or eliminate) code modifications when the
platform changes. They let you separate customized functionality from application business logic:

- Code modifications to customized functionality can be made without modifying the original app.
- Changes to the original app can be made with minimal impact on customizations.
- Events can generate notifications, distribute information, and integrate with external systems.

This codeunit encapsulates most of the logic for Customer Rewards and shows how to use events to
react to actions. The extension needs to call an external service/API to validate activation
codes. Rather than defining procedures that call the API directly, it uses **events in AL** to
allow the behavior to be mocked.

## Step by step

### `EventSubscriberInstance = StaticAutomatic`

Specifies how event subscriber methods in a codeunit bind to the codeunit instance and the events
they subscribe to. `StaticAutomatic` (the default) means subscribers are statically bound to
events and the system controls the codeunit instances.

### Event publisher + subscriber (activation)

```al
[IntegrationEvent(false, false)]
procedure OnGetActivationCodeStatusFromServer(ActivationCode: Text) begin end;

[EventSubscriber(ObjectType::Codeunit, Codeunit::"Customer Rewards Ext Mgt", 'OnGetActivationCodeStatusFromServer', '', false, false)]
local procedure OnGetActivationCodeStatusFromServerSubscriber(ActivationCode: Text) ...
```

- The **publisher** (`OnGetActivationCodeStatusFromServer`) has an empty body — publishers just
  mark a point where an event is raised. `[IntegrationEvent(false, false)]` declares it an
  integration event (the two `false`s: no `IncludeSender`, no `GlobalVarAccess`).
- The **subscriber** listens for that event and does the real work. Because
  `EventSubscriberInstance` is `StaticAutomatic`, the subscriber is called automatically when the
  event is raised.

### `ActivateCustomerRewards`

```al
OnGetActivationCodeStatusFromServer(ActivationCode);      // raise event
exit(ActivationCodeInformation.Get(ActivationCode));       // did a record get created?
```

Raises the event (the subscriber may insert an activation record), then returns whether a record
for that code now exists.

### `CanHandle` — and why object 3 exists

```al
local procedure CanHandle(): Boolean;
var
    CustomerRewardsMgtSetup: Record "Customer Rewards Mgt. Setup";
begin
    if CustomerRewardsMgtSetup.Get() then
        exit(CustomerRewardsMgtSetup."Cust. Rew. Ext. Mgt. Cod. ID" = CODEUNIT::"Customer Rewards Ext Mgt");
    exit(false);
end;
```

The subscriber first checks `CanHandle()`. This reads the **setup singleton** (object 3) and
returns true only if its codeunit-pointer field equals *this* codeunit's ID. So object 3's
`"Cust. Rew. Ext. Mgt. Cod. ID"` field is the switch that decides whether this codeunit is the
real activation handler or whether a mock takes over. This is the payoff of storing a codeunit ID
as data — the handler can be swapped without touching callers.

> **Gap:** nothing seeds that setup row yet. `Get('')` on an empty table returns false ->
> `CanHandle` false -> subscriber bails to the mock -> no activation record inserted ->
> `ActivateCustomerRewards` returns false. Something (the wizard or an install codeunit, a later
> object) must insert the setup record with `Cust. Rew. Ext. Mgt. Cod. ID = 50101`.

### `GetHttpResponse` — the mock

Would normally make an HTTP call to validate the code; the sample just returns a dummy success
JSON (`DummySuccessResponseTxt`). By routing validation through an event + mock, the external call
can be simulated in tests.

### `IsCustomerRewardsActivated`

```al
if not ActivationCodeInformation.FindFirst() then exit(false);
if (... "Date Activated" <= Today) and (Today <= ... "Expiration Date") then exit(true);
exit(false);
```

Finds the single activation record and checks whether `Today` falls within
`[Date Activated, Expiration Date]`. Uses `Today` consistently with `ActivateCustomerRewards`
(which stamps `Date Activated := Today`). Referenced by the Rewards Level List page and the
Customer List page extension.

### `OpenCustomerRewardsWizard` — parked

```al
// CustomerRewardsWizard: Page "Customer Rewards Wizard"; ... RunModal();
```

Page `"Customer Rewards Wizard"` is a later object, so this won't compile yet. Commented out (per
the tutorial); restore when the wizard page exists. This is also why the Customer List page
extension's `OnAction` stays parked — it calls this method.

### `OpenRewardsLevelPage`

Runs the `Rewards Level List` page. Referenced by the Customer List page extension and (later) the
Customer Rewards Wizard page.

### `GetRewardLevel` — correct, but verbose

Returns the level with the **highest threshold <= the customer's points**, else `NONE`. The
tutorial uses two queries and a redundant check:

```al
RewardLevel.SetRange("Minimum Reward Points", 0, RewardPoints);
RewardLevel.FindFirst();                            // lowest qualifying level
MinRewardLevelPoints := RewardLevel."Minimum Reward Points";
if RewardPoints >= MinRewardLevelPoints then begin  // always true here
    ...SetRange(MinRewardLevelPoints, RewardPoints); FindLast();  // highest qualifying
    RewardLevelTxt := RewardLevel.Level;
end;
```

`SetRange(0, RewardPoints)` already guarantees `min <= points`, so the first `FindFirst` and the
`if` are redundant. It collapses to what `master` does in one step:

```al
RewardLevel.SetRange("Minimum Reward Points", 0, RewardPoints);
if RewardLevel.FindLast() then RewardLevelTxt := RewardLevel.Level;
```

Left as the tutorial wrote it. Referenced by the Customer Card page extension.

### `OnAfterReleaseSalesDocSubscriber` — point accrual

```al
[EventSubscriber(ObjectType::Codeunit, Codeunit::"Release Sales Document", 'OnAfterReleaseSalesDoc', '', false, false)]
local procedure OnAfterReleaseSalesDocSubscriber(var SalesHeader: Record "Sales Header"; ...)
begin
    if SalesHeader.Status <> SalesHeader.Status::Released then exit;
    Customer.Get(SalesHeader."Sell-to Customer No.");
    Customer.RewardPoints += 1;
    Customer.Modify();
end;
```

Subscribes to the base `Release Sales Document` codeunit's `OnAfterReleaseSalesDoc` event, so it
runs whenever a sales document is released, adding one reward point to the sell-to customer.

Behavioral notes worth knowing:

- **Accrues on release, not creation or posting** — despite the "posted sales order" comment.
  (`master` accrues on order creation; this is a different, arguably more meaningful moment.)
- **No activation guard** — it does not check `IsCustomerRewardsActivated`, so points accrue even
  before the extension is activated.
- **No idempotency** — release -> reopen -> release again adds another point each time. `master`
  used a flag field to keep it to one point per order.
- `Customer.Get(...)` is unchecked; a missing customer would raise a runtime error.

## Tutorial-vs-project fixes applied

- `OpenCustomerRewardsWizard` commented out (wizard page is a later object).
- `CanHandle` referenced `"Customer Rewards Mgt Setup"` (no period) -> corrected to our table
  `"Customer Rewards Mgt. Setup"`.
- Codeunit name is `"Customer Rewards Ext Mgt"` (no periods); the Rewards Level List page's guard
  was reconciled to this spelling when restored.

## Restored after this object

- Rewards Level List `OnOpenPage` activation guard (object 4).
- Customer Card `OnAfterGetRecord` level computation (object 6).

## Still parked / carry forward

- Customer List `OnAction` (object 7) — calls `OpenCustomerRewardsWizard`, itself parked.
- `OpenCustomerRewardsWizard` — restore when the wizard page exists.
- Setup singleton must be seeded with `Cust. Rew. Ext. Mgt. Cod. ID = 50101` for activation to
  work through this codeunit rather than the mock.
- Field ID `10001` on the Customer table extension is still out of the app's id range.
