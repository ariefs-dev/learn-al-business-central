namespace DefaultPublisher.CustomerRewards;

table 50102 "Customer Rewards Mgt. Setup"
{
    Caption = 'Customer Rewards Mgt. Setup';
    DataClassification = CustomerContent;

    fields
    {
        field(1; "Primary Key"; Code[10])
        {
            Caption = 'Primary Key';
            DataClassification = CustomerContent;
        }
        field(2; "Terms of Use Accepted"; Boolean)
        {
            Caption = 'Terms of Use Accepted';
            DataClassification = CustomerContent;
        }
        field(3; "Activation Code"; Code[50])
        {
            Caption = 'Activation Code';
            DataClassification = CustomerContent;
        }
        field(4; "Extension Activated"; Boolean)
        {
            Caption = 'Extension Activated';
            DataClassification = CustomerContent;
        }
    }

    keys
    {
        key(PK; "Primary Key")
        {
            Clustered = true;
        }
    }
}
