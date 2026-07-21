pageextension 50101 CustomerList extends "Customer List"
{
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

                // Restored once codeunit "Customer Rewards Ext Mgt" exists (name to be reconciled
                // with the list page, which uses "Customer Rewards Ext. Mgt." with periods):
                // trigger OnAction()
                // var
                //     CustomerRewardsExtMgt: Codeunit "Customer Rewards Ext Mgt";
                // begin
                //     if CustomerRewardsExtMgt.IsCustomerRewardsActivated then
                //         CustomerRewardsExtMgt.OpenRewardsLevelPage
                //     else
                //         CustomerRewardsExtMgt.OpenCustomerRewardsWizard;
                // end;
            }
        }
    }
}
