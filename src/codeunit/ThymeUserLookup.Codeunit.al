/// <summary>
/// Resolves a user security ID (SystemCreatedBy / SystemModifiedBy) to the user's name and email,
/// for the read-only sales record APIs (opportunities, salesQuotes, customers, contacts). Each user
/// is looked up once per instance, so a page that keeps one instance for a request reads the User
/// table once per person, not once per row.
///
/// Email is the user's Authentication Email (their Microsoft Entra sign-in), or their Contact Email
/// when that is blank. A blank ID (records from before the system fields, or created by an upgrade)
/// and an ID with no user give blanks. Callers who can't read the User table get blanks rather than
/// an error; the IDs are still returned by the pages.
/// </summary>
codeunit 50110 "Thyme User Lookup"
{
    procedure GetProjectManager(ManagerId: Code[50]; var FullName: Text[80]; var Email: Text[250])
    var
        Manager: Record User;
        UserName: Text[50];
    begin
        Clear(FullName);
        Clear(Email);
        if (ManagerId = '') or not Manager.ReadPermission() then
            exit;
        Manager.SetRange("User Name", ManagerId);
        if Manager.FindFirst() then
            GetUser(Manager."User Security ID", UserName, FullName, Email);
    end;

    procedure GetUser(UserSecurityId: Guid; var UserName: Text[50]; var FullName: Text[80]; var Email: Text[250])
    var
        User: Record User;
    begin
        UserName := '';
        FullName := '';
        Email := '';
        if IsNullGuid(UserSecurityId) then
            exit;
        if UserNames.ContainsKey(UserSecurityId) then begin
            UserName := CopyStr(UserNames.Get(UserSecurityId), 1, MaxStrLen(UserName));
            FullName := CopyStr(FullNames.Get(UserSecurityId), 1, MaxStrLen(FullName));
            Email := CopyStr(Emails.Get(UserSecurityId), 1, MaxStrLen(Email));
            exit;
        end;
        if User.ReadPermission() then begin
            User.SetLoadFields("User Name", "Full Name", "Authentication Email", "Contact Email");
            if User.Get(UserSecurityId) then begin
                UserName := CopyStr(User."User Name", 1, MaxStrLen(UserName));
                FullName := CopyStr(User."Full Name", 1, MaxStrLen(FullName));
                if User."Authentication Email" <> '' then
                    Email := CopyStr(User."Authentication Email", 1, MaxStrLen(Email))
                else
                    Email := CopyStr(User."Contact Email", 1, MaxStrLen(Email));
            end;
        end;
        UserNames.Add(UserSecurityId, UserName);
        FullNames.Add(UserSecurityId, FullName);
        Emails.Add(UserSecurityId, Email);
    end;

    var
        UserNames: Dictionary of [Guid, Text];
        FullNames: Dictionary of [Guid, Text];
        Emails: Dictionary of [Guid, Text];
}
