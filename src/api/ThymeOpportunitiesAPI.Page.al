/// <summary>
/// Custom API page for sales opportunities, with who created and last changed each one.
///
/// Read-only. Who created and last changed each record: systemCreatedBy / systemModifiedBy (the
/// user's security ID, as in the User table) with the user's name, full name and email
/// (Authentication Email, or Contact Email when that is blank), so activity can be counted per
/// person or agent. A Microsoft Entra application (an agent) is a user too, named after the app.
/// The names are blank for callers who can't read the User table, and for records with no
/// creator recorded (blank systemCreatedBy). Filter on the dates or the IDs, not the names:
///   GET .../opportunities?$filter=systemModifiedAt ge 2026-12-10T00:00:00Z
///   GET .../opportunities?$filter=systemCreatedBy eq 9a2c...
///
/// Who can see what: anyone who can read opportunities in Business Central.
///
/// Endpoint: /api/knowall/thyme/v1.0/companies({companyId})/opportunities
/// </summary>
page 50126 "Thyme Opportunities API"
{
    APIGroup = 'thyme';
    APIPublisher = 'knowall';
    APIVersion = 'v1.0';
    EntityName = 'opportunity';
    EntitySetName = 'opportunities';
    EntityCaption = 'Opportunity';
    EntitySetCaption = 'Opportunities';
    PageType = API;
    SourceTable = Opportunity;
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
                field(description; Rec.Description)
                {
                    Caption = 'Description';
                }
                field(contactNo; Rec."Contact No.")
                {
                    Caption = 'Contact No.';
                }
                field(contactCompanyNo; Rec."Contact Company No.")
                {
                    Caption = 'Contact Company No.';
                }
                field(salespersonCode; Rec."Salesperson Code")
                {
                    Caption = 'Salesperson Code';
                }
                field(status; Rec.Status)
                {
                    Caption = 'Status';
                }
                field(creationDate; Rec."Creation Date")
                {
                    Caption = 'Creation Date';
                }
                field(dateClosed; Rec."Date Closed")
                {
                    Caption = 'Date Closed';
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
