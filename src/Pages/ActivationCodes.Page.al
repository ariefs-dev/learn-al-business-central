namespace DefaultPublisher.CustomerRewards;

page 50102 "Activation Codes"
{
    Caption = 'Activation Codes';
    PageType = List;
    ApplicationArea = All;
    UsageCategory = Administration;
    SourceTable = "Activation Code Information";
    SourceTableView = sorting("Activation Code");

    layout
    {
        area(Content)
        {
            repeater(Codes)
            {
                field("Activation Code"; Rec."Activation Code")
                {
                    ApplicationArea = All;
                    StyleExpr = StatusStyle;
                    ToolTip = 'Specifies a code that can be entered in the Customer Rewards setup wizard to activate the extension.';
                }
                field("Expiration Date"; Rec."Expiration Date")
                {
                    ApplicationArea = All;
                    StyleExpr = StatusStyle;
                    ToolTip = 'Specifies the last day this code can be used. A code stops working the day after this date.';
                }
                field(StatusText; StatusText)
                {
                    ApplicationArea = All;
                    Caption = 'Status';
                    Editable = false;
                    StyleExpr = StatusStyle;
                    ToolTip = 'Specifies whether this code can currently be used to activate the extension.';
                }
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        if Rec.IsValid() then begin
            StatusText := ValidTxt;
            StatusStyle := FavorableTok;
        end else begin
            StatusText := ExpiredTxt;
            StatusStyle := UnfavorableTok;
        end;
    end;

    var
        StatusText: Text[30];
        StatusStyle: Text[30];
        ValidTxt: Label 'Valid';
        ExpiredTxt: Label 'Expired';
        FavorableTok: Label 'Favorable', Locked = true;
        UnfavorableTok: Label 'Unfavorable', Locked = true;
}
