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
        field(2; "Expiration Date"; Date)
        {
            Caption = 'Expiration Date';
            DataClassification = CustomerContent;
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
    /// Whether this code can currently activate the extension. The rule lives here so the
    /// wizard, the codeunit, and the Activation Codes page all agree on what "valid" means.
    /// </summary>
    procedure IsValid(): Boolean
    begin
        exit((Rec."Activation Code" <> '') and (Rec."Expiration Date" >= Today()));
    end;
}
