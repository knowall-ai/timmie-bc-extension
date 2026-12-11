/// <summary>
/// A project's Notes: Business Central's own (Record Links of type Note on the Job), read
/// added and corrected for the projectNotes API. Anyone who can read the project can read and
/// add its notes, as on the Project card in Business Central; only a note's author can change it.
/// </summary>
codeunit 50108 "Thyme Project Notes"
{
    Permissions = tabledata "Record Link" = rim;

    /// <summary>Every note on the project, newest first, into the temporary NoteBuffer.</summary>
    procedure LoadNotes(JobNo: Code[20]; var NoteBuffer: Record "Thyme Project Note" temporary)
    var
        Job: Record Job;
        RecordLink: Record "Record Link";
    begin
        NoteBuffer.Reset();
        NoteBuffer.DeleteAll();
        if (JobNo = '') or not Job.Get(JobNo) then
            exit;
        RecordLink.SetRange("Record ID", Job.RecordId);
        RecordLink.SetRange(Type, RecordLink.Type::Note);
        RecordLink.SetRange(Company, CompanyName);
        if RecordLink.FindSet() then
            repeat
                AddToBuffer(Job."No.", RecordLink, NoteBuffer);
            until RecordLink.Next() = 0;
        NoteBuffer.SetCurrentKey("Sort Key");
    end;

    /// <summary>The one project note with this Link ID, into the temporary NoteBuffer (empty if none).</summary>
    procedure LoadNote(LinkId: Integer; var NoteBuffer: Record "Thyme Project Note" temporary)
    var
        Job: Record Job;
        RecordLink: Record "Record Link";
    begin
        NoteBuffer.Reset();
        NoteBuffer.DeleteAll();
        if not FindProjectNote(LinkId, RecordLink, Job) then
            exit;
        AddToBuffer(Job."No.", RecordLink, NoteBuffer);
    end;

    /// <summary>Replaces a note's text, e.g. to fix a typo. Only its author can; it keeps its date.</summary>
    procedure UpdateNote(LinkId: Integer; NoteText: Text; var NoteBuffer: Record "Thyme Project Note" temporary)
    var
        Job: Record Job;
        RecordLink: Record "Record Link";
        RecordLinkManagement: Codeunit "Record Link Management";
    begin
        if DelChr(NoteText, '<>', ' ') = '' then
            Error(EmptyNoteErr);
        if not FindProjectNote(LinkId, RecordLink, Job) then
            Error(NoteNotFoundErr);
        if not IsMine(RecordLink) then
            Error(NotYourNoteErr);
        // The API returns notes cut to the buffer's length: an edit of a longer one would
        // overwrite its end, so those are changed in Business Central instead
        RecordLink.CalcFields(Note);
        if StrLen(RecordLinkManagement.ReadNote(RecordLink)) > MaxStrLen(NoteBuffer.Note) then
            Error(NoteTooLongErr, MaxStrLen(NoteBuffer.Note));
        RecordLinkManagement.WriteNote(RecordLink, NoteText);
        RecordLink.Modify(true);
        NoteBuffer.Reset();
        NoteBuffer.DeleteAll();
        AddToBuffer(Job."No.", RecordLink, NoteBuffer);
    end;

    // A Note on a project in this company: not a link, and not a note on anything else
    local procedure FindProjectNote(LinkId: Integer; var RecordLink: Record "Record Link"; var Job: Record Job): Boolean
    var
        RecRef: RecordRef;
    begin
        if (LinkId = 0) or not RecordLink.Get(LinkId) then
            exit(false);
        if (RecordLink.Type <> RecordLink.Type::Note) or (RecordLink.Company <> CompanyName) then
            exit(false);
        if RecordLink."Record ID".TableNo <> Database::Job then
            exit(false);
        if not RecRef.Get(RecordLink."Record ID") then
            exit(false);
        RecRef.SetTable(Job);
        exit(true);
    end;

    local procedure IsMine(RecordLink: Record "Record Link"): Boolean
    begin
        exit((RecordLink."User ID" <> '') and (UpperCase(RecordLink."User ID") = UpperCase(UserId())));
    end;

    /// <summary>Adds a note to the project, written by the current user, and returns it.</summary>
    procedure AddNote(JobNo: Code[20]; NoteText: Text; var NoteBuffer: Record "Thyme Project Note" temporary)
    var
        Job: Record Job;
        RecordLink: Record "Record Link";
        RecordLinkManagement: Codeunit "Record Link Management";
    begin
        if DelChr(NoteText, '<>', ' ') = '' then
            Error(EmptyNoteErr);
        Job.Get(JobNo);
        RecordLink.Init();
        RecordLink."Record ID" := Job.RecordId;
        RecordLink.Type := RecordLink.Type::Note;
        RecordLink.Description := CopyStr(Job.Description, 1, MaxStrLen(RecordLink.Description));
        RecordLink.Created := CurrentDateTime;
        RecordLink."User ID" := CopyStr(UserId, 1, MaxStrLen(RecordLink."User ID"));
        RecordLink.Company := CopyStr(CompanyName, 1, MaxStrLen(RecordLink.Company));
        RecordLinkManagement.WriteNote(RecordLink, NoteText);
        RecordLink.Insert(true);
        AddToBuffer(Job."No.", RecordLink, NoteBuffer);
    end;

    local procedure AddToBuffer(JobNo: Code[20]; RecordLink: Record "Record Link"; var NoteBuffer: Record "Thyme Project Note" temporary)
    var
        User: Record User;
        RecordLinkManagement: Codeunit "Record Link Management";
    begin
        NoteBuffer.Init();
        NoteBuffer."Link ID" := RecordLink."Link ID";
        NoteBuffer."Job No." := JobNo;
        // The note is a Blob: not read with the record, so load it first
        RecordLink.CalcFields(Note);
        NoteBuffer.Note := CopyStr(RecordLinkManagement.ReadNote(RecordLink), 1, MaxStrLen(NoteBuffer.Note));
        NoteBuffer."Created At" := RecordLink.Created;
        NoteBuffer."Created By" := CopyStr(RecordLink."User ID", 1, MaxStrLen(NoteBuffer."Created By"));
        User.SetRange("User Name", RecordLink."User ID");
        if User.FindFirst() and (User."Full Name" <> '') then
            NoteBuffer."Created By Name" := CopyStr(User."Full Name", 1, MaxStrLen(NoteBuffer."Created By Name"))
        else
            NoteBuffer."Created By Name" := CopyStr(RecordLink."User ID", 1, MaxStrLen(NoteBuffer."Created By Name"));
        NoteBuffer."Is Mine" := IsMine(RecordLink);
        // Newest first: the later the note, the smaller the key (milliseconds until the
        // end of 9999); one without a date goes last
        if RecordLink.Created = 0DT then
            NoteBuffer."Sort Key" := 9223372036854775807L
        else
            NoteBuffer."Sort Key" := CreateDateTime(DMY2Date(31, 12, 9999), 0T) - RecordLink.Created;
        NoteBuffer.Insert();
    end;

    var
        EmptyNoteErr: Label 'A note needs some text.';
        NoteNotFoundErr: Label 'That project note doesn''t exist.';
        NotYourNoteErr: Label 'Only the person who wrote a note can change it.';
        NoteTooLongErr: Label 'This note is longer than %1 characters, so change it in Business Central.', Comment = '%1 = the longest note the API can edit';
}
