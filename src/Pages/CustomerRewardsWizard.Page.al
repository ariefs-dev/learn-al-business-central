namespace DefaultPublisher.CustomerRewards;

page 50101 "Customer Rewards Wizard"
{
    Caption = 'Set up Customer Rewards';
    PageType = NavigatePage;
    ApplicationArea = All;
    UsageCategory = Administration;

    layout
    {
        area(Content)
        {
            group(WelcomeStep)
            {
                Caption = 'Welcome to Customer Rewards';
                Visible = WelcomeStepVisible;

                group(WelcomeIntro)
                {
                    Caption = '';
                    InstructionalText = 'Customer Rewards gives each customer one reward point for every sales order they place. You decide how many reward levels there are and how many points each level requires. A customer is always assigned the highest level they qualify for.';
                }
                group(TermsGroup)
                {
                    Caption = '';
                    InstructionalText = 'To continue, read and accept the extension terms of use.';

                    field(TermsAccepted; TermsAccepted)
                    {
                        ApplicationArea = All;
                        Caption = 'I accept the extension terms of use';
                        ToolTip = 'Specifies that you accept the terms of use for the Customer Rewards extension.';

                        trigger OnValidate()
                        begin
                            EnableControls();
                        end;
                    }
                }
            }

            group(ActivateStep)
            {
                Caption = 'Activate Customer Rewards';
                Visible = ActivateStepVisible;

                group(ActivateIntro)
                {
                    Caption = '';
                    InstructionalText = 'Enter your activation code. Reward points do not accrue until the extension is activated.';

                    field(ActivationCode; ActivationCode)
                    {
                        ApplicationArea = All;
                        Caption = 'Activation Code';
                        ShowMandatory = true;
                        ToolTip = 'Specifies the activation code that enables the Customer Rewards extension.';

                        trigger OnValidate()
                        begin
                            EnableControls();
                        end;
                    }
                }
            }

            group(FinishStep)
            {
                Caption = 'That''s it!';
                Visible = FinishStepVisible;

                group(FinishIntro)
                {
                    Caption = '';
                    InstructionalText = 'Choose Finish to activate Customer Rewards. Customers will start accruing reward points on their next sales order. Until you set up reward levels, every customer stays at level NONE.';
                }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(ActionBack)
            {
                ApplicationArea = All;
                Caption = 'Back';
                Enabled = BackActionEnabled;
                Image = PreviousRecord;
                InFooterBar = true;

                trigger OnAction()
                begin
                    MoveStep(-1);
                end;
            }
            action(ActionNext)
            {
                ApplicationArea = All;
                Caption = 'Next';
                Enabled = NextActionEnabled;
                Image = NextRecord;
                InFooterBar = true;

                trigger OnAction()
                begin
                    MoveStep(1);
                end;
            }
            action(ActionFinish)
            {
                ApplicationArea = All;
                Caption = 'Finish';
                Enabled = FinishActionEnabled;
                Image = Approve;
                InFooterBar = true;

                trigger OnAction()
                var
                    CustomerRewardsMgt: Codeunit "Customer Rewards Mgt.";
                begin
                    // Activate re-validates the code and errors out if it is invalid or
                    // expired, so an invalid code can never complete the wizard.
                    CustomerRewardsMgt.Activate(ActivationCode, TermsAccepted);
                    CurrPage.Close();
                end;
            }
        }
    }

    trigger OnOpenPage()
    var
        CustomerRewardsMgt: Codeunit "Customer Rewards Mgt.";
        CustomerRewardsMgtSetup: Record "Customer Rewards Mgt. Setup";
    begin
        CustomerRewardsMgt.GetSetup(CustomerRewardsMgtSetup);
        TermsAccepted := CustomerRewardsMgtSetup."Terms of Use Accepted";
        ActivationCode := CustomerRewardsMgtSetup."Activation Code";

        Step := Step::Welcome;
        EnableControls();
    end;

    local procedure MoveStep(Delta: Integer)
    begin
        Step := Step + Delta;
        EnableControls();
    end;

    local procedure EnableControls()
    var
        CustomerRewardsMgt: Codeunit "Customer Rewards Mgt.";
    begin
        WelcomeStepVisible := Step = Step::Welcome;
        ActivateStepVisible := Step = Step::Activate;
        FinishStepVisible := Step = Step::Finish;

        BackActionEnabled := Step <> Step::Welcome;
        FinishActionEnabled := Step = Step::Finish;

        // The terms gate leaving the welcome step; a non-empty code gates leaving activation.
        case Step of
            Step::Welcome:
                NextActionEnabled := TermsAccepted;
            Step::Activate:
                NextActionEnabled := ActivationCode <> '';
            Step::Finish:
                NextActionEnabled := false;
        end;

        FinishActionEnabled :=
            FinishActionEnabled and TermsAccepted and CustomerRewardsMgt.ValidateActivationCode(ActivationCode);

        CurrPage.Update(false);
    end;

    var
        Step: Option Welcome,Activate,Finish;
        TermsAccepted: Boolean;
        ActivationCode: Code[50];
        WelcomeStepVisible: Boolean;
        ActivateStepVisible: Boolean;
        FinishStepVisible: Boolean;
        BackActionEnabled: Boolean;
        NextActionEnabled: Boolean;
        FinishActionEnabled: Boolean;
}
