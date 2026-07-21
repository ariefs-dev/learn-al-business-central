namespace DefaultPublisher.CustomerRewards;

using System.Environment.Configuration;
using System.Media;

codeunit 50102 "Customer Rewards Install"
{
    Subtype = Install;
    // Install code runs before any permission set is assigned, so it needs its own
    // entitlements. Matches Microsoft's own install codeunits, e.g. codeunit 1809
    // "Assisted Setup Installation".
    InherentEntitlements = X;
    InherentPermissions = X;

    trigger OnInstallAppPerCompany()
    begin
        RegisterAssistedSetup();
    end;

    /// <summary>
    /// Puts the wizard in the Assisted Setup list so an administrator can find it.
    /// </summary>
    local procedure RegisterAssistedSetup()
    var
        GuidedExperience: Codeunit "Guided Experience";
    begin
        GuidedExperience.InsertAssistedSetup(
            AssistedSetupTitleTxt,
            AssistedSetupShortTitleTxt,
            AssistedSetupDescriptionTxt,
            5,
            ObjectType::Page,
            Page::"Customer Rewards Wizard",
            "Assisted Setup Group"::Extensions,
            '',
            "Video Category"::Uncategorized,
            '');
    end;

    var
        AssistedSetupTitleTxt: Label 'Set up Customer Rewards';
        AssistedSetupShortTitleTxt: Label 'Customer Rewards';
        AssistedSetupDescriptionTxt: Label 'Accept the terms and enter an activation code so customers start accruing reward points for their sales orders.';
}
