namespace DefaultPublisher.CustomerRewards;

using Microsoft.Sales.Customer;

tableextension 50100 "Customer Rewards Ext" extends Customer
{
    fields
    {
        field(50100; "Reward Points"; Integer)
        {
            Caption = 'Reward Points';
            DataClassification = CustomerContent;
            Editable = false;
            MinValue = 0;
        }
        field(50101; "Reward Level"; Code[20])
        {
            Caption = 'Reward Level';
            DataClassification = CustomerContent;
            Editable = false;
            TableRelation = "Reward Level"."Reward ID";
            // NONE is a sentinel, not a Reward Level record, so the relation is not enforced.
            ValidateTableRelation = false;
        }
    }
}
