namespace DefaultPublisher.CustomerRewards;

using Microsoft.Sales.Document;

tableextension 50101 "Sales Header Rewards Ext" extends "Sales Header"
{
    fields
    {
        // Guarantees "one reward point per sales order": the point is accrued the first time
        // the order has a sell-to customer, and never again -- not when the customer is
        // changed, and not when the header is modified later.
        field(50100; "Reward Point Accrued"; Boolean)
        {
            Caption = 'Reward Point Accrued';
            DataClassification = CustomerContent;
            Editable = false;
        }
    }
}
