namespace DefaultPublisher.CustomerRewards;

page 50100 "Reward Level List"
{
    Caption = 'Reward Levels';
    PageType = List;
    ApplicationArea = All;
    UsageCategory = Lists;
    SourceTable = "Reward Level";
    SourceTableView = sorting("Minimum Reward Points");

    layout
    {
        area(Content)
        {
            repeater(Levels)
            {
                field("Reward ID"; Rec."Reward ID")
                {
                    ApplicationArea = All;
                    ToolTip = 'Specifies the unique identifier of the reward level, for example GOLD.';
                }
                field(Description; Rec.Description)
                {
                    ApplicationArea = All;
                    ToolTip = 'Specifies a description of the reward level.';
                }
                field("Minimum Reward Points"; Rec."Minimum Reward Points")
                {
                    ApplicationArea = All;
                    ToolTip = 'Specifies the fewest reward points a customer must have to reach this level.';
                }
                field("Last Modified Date"; Rec."Last Modified Date")
                {
                    ApplicationArea = All;
                    ToolTip = 'Specifies when this reward level was last changed.';
                }
            }
        }
    }
}
