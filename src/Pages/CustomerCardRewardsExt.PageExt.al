namespace DefaultPublisher.CustomerRewards;

using Microsoft.Sales.Customer;

pageextension 50100 "Customer Card Rewards Ext" extends "Customer Card"
{
    layout
    {
        addlast(content)
        {
            group(Rewards)
            {
                Caption = 'Rewards';

                field("Reward Points"; Rec."Reward Points")
                {
                    ApplicationArea = All;
                    Editable = false;
                    ToolTip = 'Specifies how many reward points this customer has accrued, one for each sales order.';
                }
                field("Reward Level"; Rec."Reward Level")
                {
                    ApplicationArea = All;
                    Editable = false;
                    ToolTip = 'Specifies the reward level this customer has reached. NONE means no reward level applies.';
                }
            }
        }
    }

    actions
    {
        addlast(navigation)
        {
            action(RewardLevels)
            {
                ApplicationArea = All;
                Caption = 'Reward Levels';
                Image = List;
                RunObject = page "Reward Level List";
                ToolTip = 'Set up the reward levels and the reward points each one requires.';
            }
        }
    }
}
