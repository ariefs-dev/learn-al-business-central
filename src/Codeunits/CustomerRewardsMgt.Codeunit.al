namespace DefaultPublisher.CustomerRewards;

using Microsoft.Sales.Customer;

codeunit 50100 "Customer Rewards Mgt."
{
    /// <summary>
    /// Reads the setup singleton, creating it on first use.
    /// </summary>
    procedure GetSetup(var CustomerRewardsMgtSetup: Record "Customer Rewards Mgt. Setup")
    begin
        if not CustomerRewardsMgtSetup.Get() then begin
            CustomerRewardsMgtSetup.Init();
            CustomerRewardsMgtSetup.Insert();
        end;
    end;

    /// <summary>
    /// No reward points accrue until the extension has been activated through the wizard.
    /// </summary>
    procedure IsActivated(): Boolean
    var
        CustomerRewardsMgtSetup: Record "Customer Rewards Mgt. Setup";
    begin
        if not CustomerRewardsMgtSetup.Get() then
            exit(false);

        exit(CustomerRewardsMgtSetup."Extension Activated");
    end;

    /// <summary>
    /// A code is valid when it is known and has not expired.
    /// </summary>
    procedure ValidateActivationCode(ActivationCode: Code[50]): Boolean
    var
        ActivationCodeInformation: Record "Activation Code Information";
    begin
        if ActivationCode = '' then
            exit(false);

        if not ActivationCodeInformation.Get(ActivationCode) then
            exit(false);

        exit(ActivationCodeInformation."Expiration Date" >= Today());
    end;

    /// <summary>
    /// Activates the extension. Fails unless the terms are accepted and the code is valid.
    /// </summary>
    procedure Activate(ActivationCode: Code[50]; TermsAccepted: Boolean)
    var
        CustomerRewardsMgtSetup: Record "Customer Rewards Mgt. Setup";
    begin
        if not TermsAccepted then
            Error(TermsNotAcceptedErr);

        if not ValidateActivationCode(ActivationCode) then
            Error(InvalidActivationCodeErr);

        GetSetup(CustomerRewardsMgtSetup);
        CustomerRewardsMgtSetup."Terms of Use Accepted" := TermsAccepted;
        CustomerRewardsMgtSetup."Activation Code" := ActivationCode;
        CustomerRewardsMgtSetup."Extension Activated" := true;
        CustomerRewardsMgtSetup.Modify();
    end;

    /// <summary>
    /// Adds one reward point to the customer and re-evaluates their reward level.
    /// </summary>
    procedure AccruePoint(CustomerNo: Code[20])
    var
        Customer: Record Customer;
    begin
        if CustomerNo = '' then
            exit;

        if not Customer.Get(CustomerNo) then
            exit;

        Customer."Reward Points" += 1;
        Customer."Reward Level" := CalculateRewardLevel(Customer."Reward Points");
        Customer.Modify();
    end;

    /// <summary>
    /// The highest reward level the points qualify for. Returns NONE when no reward levels
    /// are set up at all, and when the points fall below every configured threshold.
    /// </summary>
    procedure CalculateRewardLevel(RewardPoints: Integer): Code[20]
    var
        RewardLevel: Record "Reward Level";
    begin
        RewardLevel.SetCurrentKey("Minimum Reward Points");
        RewardLevel.SetFilter("Minimum Reward Points", '<=%1', RewardPoints);
        if RewardLevel.FindLast() then
            exit(RewardLevel."Reward ID");

        exit(NoneLevelTok);
    end;

    /// <summary>
    /// Re-evaluates every customer. Called whenever the set of reward levels changes,
    /// so existing customers do not keep a level that no longer applies to them.
    /// </summary>
    procedure RecalculateAllCustomers()
    var
        Customer: Record Customer;
        NewRewardLevel: Code[20];
    begin
        if not Customer.FindSet(true) then
            exit;

        repeat
            NewRewardLevel := CalculateRewardLevel(Customer."Reward Points");
            if Customer."Reward Level" <> NewRewardLevel then begin
                Customer."Reward Level" := NewRewardLevel;
                Customer.Modify();
            end;
        until Customer.Next() = 0;
    end;

    procedure NoneLevel(): Code[20]
    begin
        exit(NoneLevelTok);
    end;

    var
        NoneLevelTok: Label 'NONE', Locked = true;
        TermsNotAcceptedErr: Label 'You must accept the extension terms of use before you can activate Customer Rewards.';
        InvalidActivationCodeErr: Label 'That activation code is not valid or has expired. Enter a valid activation code to continue.';
}
