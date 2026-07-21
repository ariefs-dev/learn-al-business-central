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
                group(InvalidCodeWarning)
                {
                    Caption = '';
                    InstructionalText = 'That activation code is not valid or has expired. Check the code and enter it again.';
                    Visible = InvalidCodeWarningVisible;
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

        ActivationCodeIsValid := CustomerRewardsMgt.ValidateActivationCode(ActivationCode);

        // Explain the block rather than just disabling Next, so an invalid code is never a
        // dead end the user has to guess their way out of.
        InvalidCodeWarningVisible := (Step = Step::Activate) and (ActivationCode <> '') and not ActivationCodeIsValid;

        BackActionEnabled := Step <> Step::Welcome;

        // Each step gates its own exit: the terms gate the welcome step, and a *valid*
        // code gates activation -- checking only for a non-empty code would let an invalid
        // one reach the finish step, where Finish is disabled and nothing explains why.
        case Step of
            Step::Welcome:
                NextActionEnabled := TermsAccepted;
            Step::Activate:
                NextActionEnabled := ActivationCodeIsValid;
            Step::Finish:
                NextActionEnabled := false;
        end;

        FinishActionEnabled := (Step = Step::Finish) and TermsAccepted and ActivationCodeIsValid;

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
        ActivationCodeIsValid: Boolean;
        InvalidCodeWarningVisible: Boolean;
}
