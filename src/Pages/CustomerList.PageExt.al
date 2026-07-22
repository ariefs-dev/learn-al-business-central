pageextension 50101 CustomerList extends "Customer List"
{
    layout
    {
        addafter(Name)
        {
            field(RewardPoints; Rec.RewardPoints)
            {
                ApplicationArea = All;
                Caption = 'Reward Points';
                Editable = false;
                ToolTip = 'Specifies the total number of reward points the customer has accrued.';
            }
            field(RewardLevel; RewardLevel)
            {
                ApplicationArea = All;
                Caption = 'Reward Level';
                Editable = false;
                ToolTip = 'Specifies the reward level the customer has reached based on their points.';
            }
        }
    }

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

                trigger OnAction()
                var
                    CustomerRewardsExtMgt: Codeunit "Customer Rewards Ext Mgt";
                begin
                    if CustomerRewardsExtMgt.IsCustomerRewardsActivated then
                        CustomerRewardsExtMgt.OpenRewardsLevelPage
                    else
                        CustomerRewardsExtMgt.OpenCustomerRewardsWizard;
                end;
            }
        }
    }

    // Reward Level isn't a stored field -- it's computed per row from the customer's points,
    // the same derived approach the Customer Card uses. OnAfterGetRecord fires for each row.
    trigger OnAfterGetRecord()
    var
        CustomerRewardsExtMgt: Codeunit "Customer Rewards Ext Mgt";
    begin
        RewardLevel := CustomerRewardsExtMgt.GetRewardLevel(Rec.RewardPoints);
    end;

    var
        RewardLevel: Text;
}
