namespace DefaultPublisher.CustomerRewards;

table 50101 "Activation Code Information"
{
    Caption = 'Activation Code Information';
    DataClassification = CustomerContent;

    fields
    {
        field(1; "Activation Code"; Code[50])
        {
            Caption = 'Activation Code';
            DataClassification = CustomerContent;
            NotBlank = true;
        }
        field(2; "Date Activated"; Date)
        {
            Caption = 'Date Activated';
            DataClassification = CustomerContent;
            Editable = false;
        }
        field(3; "Expiration Date"; Date)
        {
            Caption = 'Expiration Date';
            DataClassification = CustomerContent;
            Editable = false;
        }
    }

    keys
    {
        key(PK; "Activation Code")
        {
            Clustered = true;
        }
    }

    /// <summary>
    /// Whether this activation is still in effect, i.e. has not passed its expiration date.
    /// </summary>
    procedure IsValid(): Boolean
    begin
        exit(("Expiration Date" = 0D) or ("Expiration Date" >= Today()));
    end;
}
