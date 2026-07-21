# Cust Rewards Assisted Setup codeunit (`codeunit 50102 "Cust Rewards Assisted Setup"`)

Object 10. Registers the wizard into the **Assisted Setup** list by subscribing to a Guided
Experience event. Closes the "assisted setup never registered" gap.

```al
codeunit 50102 "Cust Rewards Assisted Setup"
{
    trigger OnRun() begin end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Guided Experience", 'OnRegisterAssistedSetup', '', false, false)]
    local procedure AddExtensionAssistedSetup_OnRegisterAssistedSetup();
    var
        GuidedExperience: Codeunit "Guided Experience";
        CurrentGlobalLanguage: Integer;
        myAppInfo: ModuleInfo;
        WizardTxt: Label 'Customer Rewards assisted setup guide';
        GuidedExperienceType: Enum "Guided Experience Type";
        VideoCategory: Enum "Video Category";
    begin
        NavApp.GetCurrentModuleInfo(myAppInfo);
        CurrentGlobalLanguage := GlobalLanguage();
        GuidedExperience.InsertAssistedSetup(WizardTxt, WizardTxt, WizardTxt, 5, ObjectType::Page, page::"Customer Rewards Wizard", "Assisted Setup Group"::Extensions, '', VideoCategory::Uncategorized, '');
        GLOBALLANGUAGE(1033);
        GuidedExperience.AddTranslationForSetupObjectTitle(GuidedExperienceType::"Assisted Setup", ObjectType::Page, Page::"Customer Rewards Wizard", CurrentGlobalLanguage, WizardTxt);
    end;
}
```

## From the tutorial: assisted setup

Assisted setup provides step-by-step guidance that simplifies setting up complex features. The
Assisted Setup module provides capabilities for:

- Adding an assisted setup guide for a given extension, page ID, an optional video link that
  explains the feature, and a help link.
- Adding a translation for the name of the setup record (useful for multi-language extensions).
- Checking whether a user has already completed the steps in a guide.
- Completing a guide directly from the guide, when the user selects **Finish**.
- Running a guide page that takes the user through the setup steps.

The Base Application adds several guides by subscribing to the **OnRegister** event. Here the
Customer Rewards Wizard page is added to the Assisted Setup through the module's API, and the
English (United States) translation for the name is added.

After adding this codeunit and publishing, go to the **Assisted Setup** page — an entry has been
added for the Customer Rewards Wizard. Selecting it runs the wizard; after the wizard completes
successfully, the **Completed** field is set to true.

## How it works

### Pure event-subscriber codeunit

No callable logic — its whole job is to react to a system event. `OnRun()` is empty boilerplate.

### `OnRegisterAssistedSetup`

An event the **Guided Experience** system codeunit raises whenever BC builds the Assisted Setup
list. The base app subscribes to add Microsoft's guides; we subscribe to add ours. You never edit
the list directly — you answer when it asks who wants in.

### `InsertAssistedSetup` (10-argument overload)

```
Title, ShortTitle, Description, ExpectedDuration(5 min),
ObjectType::Page, page "Customer Rewards Wizard",
"Assisted Setup Group"::Extensions, HelpUrl '',
VideoCategory::Uncategorized, VideoUrl ''
```

Adds the wizard as an entry under the **Extensions** group. `5` is the "about 5 minutes" hint.

### Translation dance — with a side effect

```al
CurrentGlobalLanguage := GlobalLanguage();   // save
GLOBALLANGUAGE(1033);                         // switch session to en-US
GuidedExperience.AddTranslationForSetupObjectTitle(..., CurrentGlobalLanguage, WizardTxt);
```

- `GlobalLanguage()` reads the current session language; `GLOBALLANGUAGE(1033)` sets it (1033 =
  English US) so label text resolves in en-US for the translation.
- **It never restores the language.** No `GLOBALLANGUAGE(CurrentGlobalLanguage)` at the end, so
  the session is left in en-US. Many versions of this snippet restore it; this one doesn't.
  Harmless in a single-language sandbox, a latent bug in a multi-language tenant.

### Dead code

- `OnRun()` empty (event-only codeunit doesn't need it).
- `myAppInfo` fetched but never used (leftover from the registration pattern).

## Compiler note

The enum references (`"Guided Experience Type"`, `"Video Category"`, `"Assisted Setup Group"`)
resolve with **no `using` statement**, because this file declares no namespace and the compiler
does a global lookup. On master the same `"Video Category"` needed `using System.Media;` precisely
because that file had a namespace declaration.

## Gap status

- **Closes:** assisted-setup registration — the wizard now appears in the Assisted Setup list.
- **Still open (gap #2): setup seeding.** This codeunit does not touch `Customer Rewards Mgt.
  Setup`. `CanHandle` still returns false, so activation still falls through to the mock/no-op
  path. Registration and activation-handler selection are separate concerns; this did only the
  former.
- **Still open (gap #1): field ID 10001** on the Customer table extension is outside the app's id
  range.
