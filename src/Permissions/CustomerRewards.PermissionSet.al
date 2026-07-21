namespace DefaultPublisher.CustomerRewards;

permissionset 50100 "Customer Rewards"
{
    Caption = 'Customer Rewards';
    Assignable = true;

    Permissions =
        tabledata "Reward Level" = RIMD,
        tabledata "Activation Code Information" = RIMD,
        tabledata "Customer Rewards Mgt. Setup" = RIMD,
        table "Reward Level" = X,
        table "Activation Code Information" = X,
        table "Customer Rewards Mgt. Setup" = X,
        page "Reward Level List" = X,
        page "Customer Rewards Wizard" = X,
        page "Activation Codes" = X,
        codeunit "Customer Rewards Mgt." = X,
        codeunit "Customer Rewards Subscribers" = X,
        codeunit "Customer Rewards Install" = X;
}
