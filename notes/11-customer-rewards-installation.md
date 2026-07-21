# Customer Rewards Installation codeunit (`codeunit 50100 "Customer Rewards Installation"`)

Object 11. An **install codeunit** that seeds default data on first install. Closes gap #2 (the
setup singleton is finally seeded with the management codeunit's ID).

## From the tutorial: install code

Initializing data when installing an extension automates steps you'd otherwise do manually. When
installing, you might want operations outside the extension code: populating empty records,
service callbacks and telemetry, version checks, messages to users. You write **install code** for
these. Install code runs when:

- An extension is installed for the first time.
- An uninstalled version is installed again.

This lets you write different code for initial installation vs. reinstallation.

An **install codeunit** is a codeunit with `Subtype = Install`. It provides triggers that run when
the extension is installed for the first time or the same version is reinstalled. For Customer
Rewards, we set the default event-handling codeunit automatically at install.

Each extension version has properties: `AppVersion`, `DataVersion`, `Dependencies`, `ID`, `Name`,
`Publisher`. These are encapsulated in a **`ModuleInfo`** data type, accessed via
`NavApp.GetCurrentModuleInfo` and `NavApp.GetModuleInfo`. The `DataVersion` tells you which version
of data you're dealing with. If `DataVersion = Version.Create(0,0,0,0)`, it's the first install
(no data in the archive).

The codeunit runs three procedures on fresh install:

- **`SetDefaultCustomerRewardsExtMgtCodeunit`** — sets the default Customer Rewards Ext. Mgt.
  codeunit for handling events.
- **`InsertDefaultRewardLevels`** — inserts default reward levels into the Reward Level table.
- **`InitializeRewardsForExistingCustomers`** — loops released sales orders and assigns reward
  points to customers.

## How it works

### `Subtype = Install`

Makes this an install codeunit; BC runs it automatically at install time. You never call it.

### `OnInstallAppPerCompany` + the DataVersion trick

```al
NavApp.GetCurrentModuleInfo(myAppInfo);
if myAppInfo.DataVersion = Version.Create(0, 0, 0, 0) then HandleFreshInstall() else HandleReinstall();
```

- `OnInstallAppPerCompany` fires once per company on first install or reinstall of the same
  version. (`OnInstallAppPerDatabase` exists for tenant-wide, once-only work.)
- A fresh install has no archived data, so `DataVersion = 0.0.0.0`; a reinstall carries the prior
  version. That comparison distinguishes "first ever install" from "reinstall." Idiomatic pattern.

### The three fresh-install jobs

**1. `SetDefaultCustomerRewardsExtMgtCodeunit` — closes gap #2**

```al
CustomerRewardsMgtSetup.DeleteAll();
CustomerRewardsMgtSetup.Init();
CustomerRewardsMgtSetup."Cust. Rew. Ext. Mgt. Cod. ID" := Codeunit::"Customer Rewards Ext Mgt";
CustomerRewardsMgtSetup.Insert();
```

Writes the setup singleton with the management codeunit's ID. Now `CanHandle()` (object 8) returns
true, so the activation event subscriber handles activation for real instead of the mock. The
`CanHandle` / codeunit-pointer mechanism from objects 3 and 8 finally works end-to-end because this
line populates the pointer.

**2. `InsertDefaultRewardLevels`** — Bronze 10 / Silver 20 / Gold 30 / Platinum 40, guarded by
`if RewardLevels.IsEmpty` so it won't duplicate on reinstall.

**3. `InitializeRewardsForExistingCustomers`** — back-fills points by looping **released** sales
orders and awarding +1 per order. The install-time counterpart to the `OnAfterReleaseSalesDoc`
subscriber; together they mean "one point per released order," historically and going forward.

## Issues worth flagging

### Bug: the back-fill loop exits instead of skipping

```al
if not Customer.Get(SalesHeader."Sell-to Customer No.") then
    exit;   // exits the WHOLE procedure, not just this iteration
```

If any released order points at a missing customer, this abandons the entire initialization; all
remaining orders go unprocessed. It should skip and continue. Not a compile error — a logic bug.
Harmless on a clean Cronus database, fragile in general.

### Missing hardening: inherent permissions

Install code runs before permission sets are assigned, yet this writes to three tables. On master
the install codeunit declares `InherentEntitlements = X; InherentPermissions = X;` for exactly this
reason. As admin in a sandbox it likely works without them, but that is the correct hardening.

### Minor

- `RewardLevels.IsEmpty` is called without parentheses; works and compiles clean, though modern
  style is `IsEmpty()`.
- `Clear(RewardLevels)` before `IsEmpty` resets filters so the check covers the whole table.

## Install-time caveat for testing

`OnInstallAppPerCompany` runs on **install**, not on upgrade. If the app is already published to
the environment, republishing may be treated as an upgrade and the install trigger won't fire. To
see the seeding run, uninstall + unpublish first, or publish into a clean environment.

## Gap scoreboard

- **Closes gap #2:** setup singleton seeded -> activation works through the real handler.
- **Gap #3** (assisted setup registration): already closed (object 10).
- **Gap #1** (field ID 10001 out of range): still open -- the last blocker to a clean publish.
