# Customer Rewards Wizard page (`page 50100 "Customer Rewards Wizard"`)

Object 9. A `NavigatePage` assisted-setup wizard: accept terms -> enter a 14-char activation
code -> finish. Un-parks the last forward references (`OpenCustomerRewardsWizard`, Customer List
`OnAction`).

## From the tutorial: building a wizard page

This page lets the user accept the terms and activate the extension. It has three steps:

- **Welcome** — a check box for the Terms of Use that must be enabled.
- **Activation** — a text box where the activation code is entered for validation. A valid code
  for this sample is any 14-character alphanumeric code.
- **Finish** — finishes processing on the page.

A **`NavigatePage`** page type creates a wizard that leads the user through a sequence of steps.

### The five steps to create a wizard page

1. **Create a new page** — a `.al` file; the page uses `PageType = NavigatePage`.
2. **Add steps** — a `layout` with one group per step (`FirstPage`, `SecondPage`, `FinalPage`),
   plus a first group for the header image. Keep it to three or four steps. Boolean variables
   determine each group's visibility; as the user navigates, the appropriate groups are shown or
   hidden.
3. **Add navigation** — `Next`, `Back`, and `Finish` actions. The `Enabled`/`Visible` properties
   are bound to boolean variables; the `OnAction` triggers call `NextStep(true)`,
   `NextStep(false)`, and `FinishAndEnableCustomerRewards`, defined at the bottom of the page.
4. **Add image headers** — the banner group is the first group in the layout; when the page
   opens, the image is retrieved from the database.
5. **Test the page** — deploy with `Ctrl+F5`. Most wizard pages share this structure and differ
   only in the number of steps and the source table; creating custom snippets speeds development.

`InstructionalText` sets the instruction text shown in the UI (default empty). Per the BC user
assistance model, setup guides are expected to apply instructional text.

`InFooterBar` sets whether an action is an exit action in the lower part of the page; on a wizard
it's `true` so the buttons appear at the bottom.

## How the wizard actually works

### `PageType = NavigatePage`

A modal, chrome-free dialog with no standard record navigation — the shape BC uses for wizards
and assisted setup. Everything is driven through footer actions.

### Three "steps" via visibility, not real paging

There is no page-flipping in AL. Four groups coexist; only one body group is `Visible` at a time:

- `MediaStandard` (banner) -> `TopBannerVisible`
- `FirstPage` (Welcome + Terms) -> `FirstPageVisible`
- `SecondPage` (Activation) -> `SecondPageVisible`
- `FinalPage` (Done) -> `FinalPageVisible`

An `Option Step` (First/Second/Finish) tracks position; `ShowFirstPage`/`ShowSecondPage`/
`ShowFinalPage` flip the booleans; `EnableControls` reads `Step` and calls the right one. That is
the whole "navigation."

### `field(Spacer1; '')`

A field bound to a **literal empty string** — pure vertical whitespace. There is no spacer
control in AL, so this is the idiom; `MultiLine` gives it height.

### Navigation actions

- `InFooterBar = true` places actions at the bottom (the wizard button row), not the top ribbon.
- Each action's `Enabled`/`Visible` is a boolean, so buttons appear only on the relevant step
  (`Back` hidden on step 1, `Activate` only on step 2, `Finish` only at the end).
- `NextStep` does `Step := Step + 1` / `Step - 1` — arithmetic straight on the Option (options
  are integers underneath).

### `ActionActivate` — the front door to the activation machine

```al
if Text.StrLen(ActivationCode) <> 14 then Error('...must have 14 digits.');
if CustomerRewardsExtMgt.ActivateCustomerRewards(ActivationCode) then NextStep(false) else Error(...);
```

Calls object 8's `ActivateCustomerRewards`, which raises the event -> subscriber -> `CanHandle`
-> mock -> inserts the activation record. The wizard is the UI entry point for the event-based
activation studied in the codeunit note.

### `FinishAndEnableCustomerRewards`

```al
NavApp.GetCurrentModuleInfo(Info);
GuidedExperience.CompleteAssistedSetup(ObjectType::Page, PAGE::"Customer Rewards Wizard");
CurrPage.Close();
CustomerRewardsExtMgt.OpenRewardsLevelPage();
```

- `Guided Experience` is the system codeunit behind the **Assisted Setup** list.
  `CompleteAssistedSetup` marks this wizard done (green check).
- `NavApp.GetCurrentModuleInfo(Info)` fetches this app's own metadata; here it is fetched but not
  actually used (leftover from the registration pattern).

### Banner from system media tables

```al
MediaRepositoryStandard.GET('AssistedSetup-NoText-400px.png', FORMAT(CURRENTCLIENTTYPE));
MediaResourcesStandard.GET(MediaRepositoryStandard."Media Resources Ref");
TopBannerVisible := MediaResourcesStandard."Media Reference".HASVALUE;
```

Pulls a Microsoft-provided assisted-setup banner from the `Media Repository` / `Media Resources`
system tables, per client type. The page field binds to `MediaResourcesStandard."Media Reference"`
— a field on a record *variable*, so no `Rec.` prefix is needed (already qualified).

## Gaps / carry forward

- **Assisted setup is never registered.** The page calls `CompleteAssistedSetup` but nothing calls
  `GuidedExperience.InsertAssistedSetup(...)` to add the wizard to the Assisted Setup list. That
  registration belongs in an install codeunit (master has one; this branch does not yet). Without
  it, the wizard completes an entry that may not exist and won't appear in the setup list.
- **Setup singleton still unseeded** (from object 8): `CanHandle` needs the setup record's
  `Cust. Rew. Ext. Mgt. Cod. ID = 50101`, or activation falls through to the mock. Nothing seeds
  it yet.
- **`FinishEnabled`** is assigned in several procedures but never read (the Finish action binds to
  `FinalPageVisible`). Harmless dead variable.
- Field ID `10001` on the Customer table extension is still out of the app's id range.

## Restored after this object

- `OpenCustomerRewardsWizard` in the management codeunit.
- Customer List `Reward Levels` action `OnAction` (opens the rewards page when activated, else
  launches this wizard).
