namespace DefaultPublisher.CustomerRewards;

using System.Environment.Configuration;
using System.Media;

codeunit 50102 "Customer Rewards Install"
{
    Subtype = Install;
    // Install code runs before any permission set is assigned, so it needs its own
    // entitlements to write the seed data below. Matches Microsoft's own install
    // codeunits, e.g. codeunit 1809 "Assisted Setup Installation".
    InherentEntitlements = X;
    InherentPermissions = X;

    trigger OnInstallAppPerCompany()
    begin
        SeedActivationCodes();
        RegisterAssistedSetup();
    end;

    /// <summary>
    /// Seeds the activation codes the setup wizard accepts. Without these there would be
    /// no way to activate the extension.
    /// </summary>
    local procedure SeedActivationCodes()
    begin
        InsertActivationCode(DemoCodeTok, CalcDate('<+1Y>', Today()));
        InsertActivationCode(TrialCodeTok, CalcDate('<+30D>', Today()));
        // Deliberately already expired, so the "invalid code" path is testable.
        InsertActivationCode(ExpiredCodeTok, CalcDate('<-1D>', Today()));
    end;

    local procedure InsertActivationCode(ActivationCode: Code[50]; ExpirationDate: Date)
    var
        ActivationCodeInformation: Record "Activation Code Information";
    begin
        if ActivationCodeInformation.Get(ActivationCode) then
            exit;

        ActivationCodeInformation.Init();
        ActivationCodeInformation."Activation Code" := ActivationCode;
        ActivationCodeInformation."Expiration Date" := ExpirationDate;
        ActivationCodeInformation.Insert();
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
        DemoCodeTok: Label 'REWARDS-DEMO', Locked = true;
        TrialCodeTok: Label 'REWARDS-TRIAL', Locked = true;
        ExpiredCodeTok: Label 'REWARDS-EXPIRED', Locked = true;
        AssistedSetupTitleTxt: Label 'Set up Customer Rewards';
        AssistedSetupShortTitleTxt: Label 'Customer Rewards';
        AssistedSetupDescriptionTxt: Label 'Accept the terms and enter an activation code so customers start accruing reward points for their sales orders.';
}
