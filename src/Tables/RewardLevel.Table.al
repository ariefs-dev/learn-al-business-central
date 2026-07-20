namespace DefaultPublisher.CustomerRewards;

table 50100 "Reward Level"
{
    Caption = 'Reward Level';
    DataClassification = CustomerContent;
    LookupPageId = "Reward Level List";
    DrillDownPageId = "Reward Level List";

    fields
    {
        field(1; "Reward ID"; Code[20])
        {
            Caption = 'Reward ID';
            DataClassification = CustomerContent;
            NotBlank = true;
        }
        field(2; Description; Text[100])
        {
            Caption = 'Description';
            DataClassification = CustomerContent;
        }
        field(3; "Minimum Reward Points"; Integer)
        {
            Caption = 'Minimum Reward Points';
            DataClassification = CustomerContent;
            MinValue = 0;

            trigger OnValidate()
            var
                RewardLevel: Record "Reward Level";
            begin
                RewardLevel.SetFilter("Reward ID", '<>%1', Rec."Reward ID");
                RewardLevel.SetRange("Minimum Reward Points", Rec."Minimum Reward Points");
                if not RewardLevel.IsEmpty() then
                    Error(DuplicateThresholdErr, Rec."Minimum Reward Points");
            end;
        }
        field(4; "Last Modified Date"; Date)
        {
            Caption = 'Last Modified Date';
            DataClassification = CustomerContent;
            Editable = false;
        }
    }

    keys
    {
        key(PK; "Reward ID")
        {
            Clustered = true;
        }
        key(Threshold; "Minimum Reward Points")
        {
        }
    }

    fieldgroups
    {
        fieldgroup(DropDown; "Reward ID", Description, "Minimum Reward Points")
        {
        }
    }

    trigger OnInsert()
    begin
        Rec."Last Modified Date" := Today();
    end;

    trigger OnModify()
    begin
        Rec."Last Modified Date" := Today();
    end;

    var
        DuplicateThresholdErr: Label 'Another reward level already requires %1 reward points. Each level must have a unique threshold.', Comment = '%1 = the minimum reward points value';
}
