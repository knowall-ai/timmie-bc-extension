/// GET/PATCH projectContacts({jobSystemId}). Only the three role fields are writable.
/// Contact details and people are managed through Business Central's standard contacts API.
page 50130 "Thyme Project Contacts API"
{
    APIGroup = 'thyme';
    APIPublisher = 'knowall';
    APIVersion = 'v1.0';
    EntityName = 'projectContact';
    EntitySetName = 'projectContacts';
    PageType = API;
    SourceTable = Job;
    DelayedInsert = true;
    ODataKeyFields = SystemId;
    Extensible = false;
    InsertAllowed = false;
    DeleteAllowed = false;

    layout
    {
        area(Content)
        {
            repeater(Group)
            {
                field(id; Rec.SystemId) { Caption = 'Id'; Editable = false; }
                field(sellToCustomerNo; Rec."Sell-to Customer No.") { Caption = 'Client No.'; Editable = false; }
                field(billToCustomerNo; Rec."Bill-to Customer No.") { Caption = 'Billing Customer No.'; Editable = false; }
                field(sellToCompanyNo; SellToCompanyNo) { Caption = 'Client Company Contact'; Editable = false; }
                field(billToCompanyNo; BillToCompanyNo) { Caption = 'Billing Company Contact'; Editable = false; }
                field(sellToContactName; Rec."Sell-to Contact") { Caption = 'Client Contact'; Editable = false; }
                field(billToContactName; Rec."Bill-to Contact") { Caption = 'Billing Contact'; Editable = false; }
                field(sellToContactNo; Rec."Sell-to Contact No.")
                {
                    Caption = 'Client Contact No.';

                    trigger OnValidate()
                    begin
                        AssigningClient := true;
                    end;
                }
                field(billToContactNo; Rec."Bill-to Contact No.")
                {
                    Caption = 'Billing Contact No.';

                    trigger OnValidate()
                    begin
                        AssigningBilling := true;
                    end;
                }
                field(projectManager; Rec."Project Manager") { Caption = 'Project Manager'; }
                field(managerName; ManagerName) { Caption = 'Project Manager Name'; Editable = false; }
                field(managerEmail; ManagerEmail) { Caption = 'Project Manager Email'; Editable = false; }
                field(canEditContacts; CanEditContacts) { Caption = 'Can Edit Contacts'; Editable = false; }
                field(canEditManager; CanEditManager) { Caption = 'Can Edit Manager'; Editable = false; }
            }
        }
    }

    var
        Security: Codeunit "Thyme Record Security";
        Lookup: Codeunit "Thyme User Lookup";
        SellToCompanyNo: Code[20];
        BillToCompanyNo: Code[20];
        ManagerName: Text[80];
        ManagerEmail: Text[250];
        CanEditContacts: Boolean;
        CanEditManager: Boolean;
        IsAdmin: Boolean;
        AssigningClient: Boolean;
        AssigningBilling: Boolean;
        ManagerErr: Label 'Only a Thyme administrator can change the project manager.';
        ContactErr: Label 'Only a Thyme administrator or project manager can assign project contacts.';
        CompanyErr: Label 'Choose a person linked to the customer for this role.';
        CustomerChangeErr: Label 'A contact assignment cannot change the customer.';

    trigger OnOpenPage()
    begin
        IsAdmin := Security.IsThymeAdmin();
    end;

    trigger OnAfterGetRecord()
    var
        UserSetup: Record "User Setup";
        Person: Record Contact;
        Relation: Record "Contact Business Relation";
    begin
        AssigningClient := false;
        AssigningBilling := false;
        SellToCompanyNo := CompanyContact(Rec."Sell-to Customer No.");
        BillToCompanyNo := CompanyContact(Rec."Bill-to Customer No.");
        Lookup.GetProjectManager(Rec."Project Manager", ManagerName, ManagerEmail);
        CanEditContacts := Rec.WritePermission() and Person.ReadPermission() and Relation.ReadPermission() and
                           Security.CanEditProjectSourceLinks(Rec, IsAdmin);
        CanEditManager := Rec.WritePermission() and IsAdmin and UserSetup.ReadPermission();
    end;

    trigger OnModifyRecord(): Boolean
    var
        Original: Record Job;
        UserSetup: Record "User Setup";
    begin
        // Authorise against the saved record. Being the manager grants additional rights.
        Original.Get(Rec."No.");
        if (Rec."Sell-to Customer No." <> Original."Sell-to Customer No.") or
           (Rec."Bill-to Customer No." <> Original."Bill-to Customer No.") then
            Error(CustomerChangeErr);
        if Rec."Project Manager" <> Original."Project Manager" then begin
            if not IsAdmin then
                Error(ManagerErr);
            if Rec."Project Manager" <> '' then
                UserSetup.Get(Rec."Project Manager");
        end;
        if not Security.CanEditProjectSourceLinks(Original, IsAdmin) then
            Error(ContactErr);
        // Standard validation can copy the client contact into billing for the same
        // customer. Preserve both fields of the role the caller left out of the PATCH.
        if AssigningClient and not AssigningBilling then begin
            Rec."Bill-to Contact No." := Original."Bill-to Contact No.";
            Rec."Bill-to Contact" := Original."Bill-to Contact";
        end;
        if AssigningBilling and not AssigningClient then begin
            Rec."Sell-to Contact No." := Original."Sell-to Contact No.";
            Rec."Sell-to Contact" := Original."Sell-to Contact";
        end;
        if Rec."Sell-to Contact No." <> Original."Sell-to Contact No." then
            CheckPerson(Rec."Sell-to Contact No.", Original."Sell-to Customer No.");
        if Rec."Bill-to Contact No." <> Original."Bill-to Contact No." then
            CheckPerson(Rec."Bill-to Contact No.", Original."Bill-to Customer No.");
        exit(true);
    end;

    local procedure CheckPerson(ContactNo: Code[20]; CustomerNo: Code[20])
    var
        Person: Record Contact;
    begin
        if ContactNo = '' then
            exit;
        Person.Get(ContactNo);
        if (Person.Type <> Person.Type::Person) or Person."Privacy Blocked" or
           (Person."Company No." = '') or (Person."Company No." <> CompanyContact(CustomerNo)) then
            Error(CompanyErr);
    end;

    local procedure CompanyContact(CustomerNo: Code[20]): Code[20]
    var
        Relation: Record "Contact Business Relation";
    begin
        if (CustomerNo = '') or not Relation.ReadPermission() then
            exit('');
        if Relation.FindByRelation(Relation."Link to Table"::Customer, CustomerNo) then
            exit(Relation."Contact No.");
        exit('');
    end;
}
