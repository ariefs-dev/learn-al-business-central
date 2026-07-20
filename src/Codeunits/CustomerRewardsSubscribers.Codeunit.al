namespace DefaultPublisher.CustomerRewards;

using Microsoft.Sales.Document;

codeunit 50101 "Customer Rewards Subscribers"
{
    // -- Accrual ---------------------------------------------------------------------
    // A sales order header is inserted before the sell-to customer is known, so insert
    // alone is not enough to catch every order. Both events funnel into AccrueForOrder,
    // which is idempotent per order via the "Reward Point Accrued" flag.

    [EventSubscriber(ObjectType::Table, Database::"Sales Header", 'OnAfterInsertEvent', '', false, false)]
    local procedure SalesHeaderOnAfterInsert(var Rec: Record "Sales Header"; RunTrigger: Boolean)
    begin
        if AccrueForOrder(Rec) then
            Rec.Modify();
    end;

    [EventSubscriber(ObjectType::Table, Database::"Sales Header", 'OnAfterValidateEvent', 'Sell-to Customer No.', false, false)]
    local procedure SalesHeaderOnAfterValidateSellToCustomerNo(var Rec: Record "Sales Header")
    begin
        // The caller persists Rec, so the flag is saved without an explicit Modify here.
        AccrueForOrder(Rec);
    end;

    /// <summary>
    /// Accrues the single reward point for a sales order. Returns true when a point was
    /// accrued, so the caller knows whether the flag needs persisting.
    /// </summary>
    local procedure AccrueForOrder(var SalesHeader: Record "Sales Header"): Boolean
    var
        CustomerRewardsMgt: Codeunit "Customer Rewards Mgt.";
    begin
        if SalesHeader.IsTemporary() then
            exit(false);

        if SalesHeader."Document Type" <> SalesHeader."Document Type"::Order then
            exit(false);

        if SalesHeader."Reward Point Accrued" then
            exit(false);

        if SalesHeader."Sell-to Customer No." = '' then
            exit(false);

        if not CustomerRewardsMgt.IsActivated() then
            exit(false);

        CustomerRewardsMgt.AccruePoint(SalesHeader."Sell-to Customer No.");
        SalesHeader."Reward Point Accrued" := true;
        exit(true);
    end;

    // -- Reward level changes --------------------------------------------------------
    // Changing the set of levels changes which level existing customers qualify for, so
    // every customer is re-evaluated.

    [EventSubscriber(ObjectType::Table, Database::"Reward Level", 'OnAfterInsertEvent', '', false, false)]
    local procedure RewardLevelOnAfterInsert(var Rec: Record "Reward Level"; RunTrigger: Boolean)
    begin
        RecalculateCustomers(Rec);
    end;

    [EventSubscriber(ObjectType::Table, Database::"Reward Level", 'OnAfterModifyEvent', '', false, false)]
    local procedure RewardLevelOnAfterModify(var Rec: Record "Reward Level"; var xRec: Record "Reward Level"; RunTrigger: Boolean)
    begin
        RecalculateCustomers(Rec);
    end;

    [EventSubscriber(ObjectType::Table, Database::"Reward Level", 'OnAfterDeleteEvent', '', false, false)]
    local procedure RewardLevelOnAfterDelete(var Rec: Record "Reward Level"; RunTrigger: Boolean)
    begin
        RecalculateCustomers(Rec);
    end;

    local procedure RecalculateCustomers(var RewardLevel: Record "Reward Level")
    var
        CustomerRewardsMgt: Codeunit "Customer Rewards Mgt.";
    begin
        if RewardLevel.IsTemporary() then
            exit;

        CustomerRewardsMgt.RecalculateAllCustomers();
    end;
}
