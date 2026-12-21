/// The Project Manager field on Job refers to User Setup, not a resource or a CRM contact.
page 50131 "Thyme Project Managers API"
{
    APIGroup = 'thyme';
    APIPublisher = 'knowall';
    APIVersion = 'v1.0';
    EntityName = 'projectManager';
    EntitySetName = 'projectManagers';
    PageType = API;
    SourceTable = "User Setup";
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
                field(id; Rec.SystemId) { Caption = 'Id'; }
                field(userId; Rec."User ID") { Caption = 'User ID'; }
                field(displayName; ManagerName) { Caption = 'Name'; }
                field(email; ManagerEmail) { Caption = 'Email'; }
            }
        }
    }

    var
        Lookup: Codeunit "Thyme User Lookup";
        ManagerName: Text[80];
        ManagerEmail: Text[250];
        AdminOnlyErr: Label 'Only a Thyme administrator can choose project managers.';

    trigger OnOpenPage()
    var
        Security: Codeunit "Thyme Record Security";
    begin
        if not Security.IsThymeAdmin() then
            Error(AdminOnlyErr);
    end;

    trigger OnAfterGetRecord()
    begin
        Lookup.GetProjectManager(Rec."User ID", ManagerName, ManagerEmail);
    end;
}
