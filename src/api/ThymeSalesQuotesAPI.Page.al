/// <summary>
/// Custom API page for sales quotes (Sales Header, Document Type = Quote), with who created and last
/// changed each one.
///
/// Read-only. Who created and last changed each record: systemCreatedBy / systemModifiedBy (the
/// user's security ID, as in the User table) with the user's name, full name and email
/// (Authentication Email, or Contact Email when that is blank), so activity can be counted per
/// person or agent. A Microsoft Entra application (an agent) is a user too, named after the app.
/// The names are blank for callers who can't read the User table, and for records with no
/// creator recorded (blank systemCreatedBy). Filter on the dates or the IDs, not the names:
///   GET .../salesQuotes?$filter=systemModifiedAt ge 2026-12-10T00:00:00Z
///   GET .../salesQuotes?$filter=systemCreatedBy eq 9a2c...
///
/// Who can see what: anyone who can read sales quotes in Business Central.
///
/// Endpoint: /api/knowall/thyme/v1.0/companies({companyId})/salesQuotes
/// </summary>
page 50127 "Thyme Sales Quotes API"
{
    APIGroup = 'thyme';
    APIPublisher = 'knowall';
    APIVersion = 'v1.0';
    EntityName = 'salesQuote';
    EntitySetName = 'salesQuotes';
    EntityCaption = 'Sales Quote';
    EntitySetCaption = 'Sales Quotes';
    PageType = API;
    SourceTable = "Sales Header";
    SourceTableView = where("Document Type" = const(Quote));
    DelayedInsert = true;
    ODataKeyFields = SystemId;
    Extensible = false;
    Editable = false;
    InsertAllowed = false;
    ModifyAllowed = false;
    DeleteAllowed = false;

    layout
    {
        area(Content)
        {
            repeater(Group)
            {
                field(id; Rec.SystemId)
                {
                    Caption = 'Id';
                }
                field(number; Rec."No.")
                {
                    Caption = 'Number';
                }
                field(sellToCustomerNo; Rec."Sell-to Customer No.")
                {
                    Caption = 'Sell-to Customer No.';
                }
                field(sellToCustomerName; Rec."Sell-to Customer Name")
                {
                    Caption = 'Sell-to Customer Name';
                }
                field(sellToContactNo; Rec."Sell-to Contact No.")
                {
                    Caption = 'Sell-to Contact No.';
                }
                field(opportunityNo; Rec."Opportunity No.")
                {
                    Caption = 'Opportunity No.';
                }
                field(salespersonCode; Rec."Salesperson Code")
                {
                    Caption = 'Salesperson Code';
                }
                field(documentDate; Rec."Document Date")
                {
                    Caption = 'Document Date';
                }
                field(status; Rec.Status)
                {
                    Caption = 'Status';
                }
                field(currencyCode; Rec."Currency Code")
                {
                    Caption = 'Currency Code';
                }
                // Who created and last changed the record, and when (Business Central's own system
                // fields). systemCreatedAt and systemModifiedAt can be filtered on.
                field(systemCreatedAt; Rec.SystemCreatedAt)
                {
                    Caption = 'Created At';
                }
                field(systemCreatedBy; Rec.SystemCreatedBy)
                {
                    Caption = 'Created By';
                }
                field(createdByUserName; CreatedByUserName)
                {
                    Caption = 'Created By User Name';
                }
                field(createdByFullName; CreatedByFullName)
                {
                    Caption = 'Created By Full Name';
                }
                field(createdByEmail; CreatedByEmail)
                {
                    Caption = 'Created By Email';
                }
                field(systemModifiedAt; Rec.SystemModifiedAt)
                {
                    Caption = 'Modified At';
                }
                field(systemModifiedBy; Rec.SystemModifiedBy)
                {
                    Caption = 'Modified By';
                }
                field(modifiedByUserName; ModifiedByUserName)
                {
                    Caption = 'Modified By User Name';
                }
                field(modifiedByFullName; ModifiedByFullName)
                {
                    Caption = 'Modified By Full Name';
                }
                field(modifiedByEmail; ModifiedByEmail)
                {
                    Caption = 'Modified By Email';
                }
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        UserLookup.GetUser(Rec.SystemCreatedBy, CreatedByUserName, CreatedByFullName, CreatedByEmail);
        UserLookup.GetUser(Rec.SystemModifiedBy, ModifiedByUserName, ModifiedByFullName, ModifiedByEmail);
    end;

    var
        UserLookup: Codeunit "Thyme User Lookup";
        CreatedByUserName: Text[50];
        CreatedByFullName: Text[80];
        CreatedByEmail: Text[250];
        ModifiedByUserName: Text[50];
        ModifiedByFullName: Text[80];
        ModifiedByEmail: Text[250];
}
