/// <summary>
/// Codeunit providing time sheet approval workflow actions for the Thyme API.
/// Wraps BC's built-in Time Sheet Approval Management functionality.
/// </summary>
codeunit 50100 "Thyme Time Sheet Actions"
{
    // Read whether an approved line's time is posted, before reopening it
    Permissions = tabledata "Time Sheet Posting Entry" = r;

    var
        DailyLimitErr: Label 'Time on %1 must total less than 24 hours across all entries.', Comment = '%1 = date';
        TimeSheetOverlapErr: Label 'A time sheet already exists for resource %1 covering %2. Overlapping time sheets are not allowed.', Comment = '%1 = resource number, %2 = starting date';
        NotAllowedToCreateErr: Label 'You are not allowed to create a time sheet for resource %1. Only the resource''s time sheet owner or approver, or a time sheet administrator, can create one.', Comment = '%1 = resource number';
        NotAllowedToReopenApprovedErr: Label 'Only the approver recorded on the approved lines of time sheet %1, or a time sheet administrator, can reopen them.', Comment = '%1 = time sheet number';
        PostedLinesErr: Label 'Time sheet %1 has approved time that is already posted (to a project, or as an absence), so it can''t be reopened. Correct posted time in Business Central with a journal.', Comment = '%1 = time sheet number';

    /// <summary>
    /// Prepares a new Time Sheet Header created through the API so that it matches
    /// what BC's "Create Time Sheets" batch job would have produced.
    ///
    /// A plain API insert leaves "No." blank (the number series is only applied by the
    /// batch job) and "Ending Date" as 0D, which produces an unusable header. This fills
    /// in the number, the week end date and the owner/approver from the resource card.
    /// </summary>
    procedure InitTimeSheetFromApi(var TimeSheetHeader: Record "Time Sheet Header")
    var
        Resource: Record Resource;
        ResourcesSetup: Record "Resources Setup";
        ExistingTimeSheet: Record "Time Sheet Header";
        NoSeries: Codeunit "No. Series";
    begin
        TimeSheetHeader.TestField("Resource No.");
        TimeSheetHeader.TestField("Starting Date");

        Resource.Get(TimeSheetHeader."Resource No.");
        Resource.TestField("Use Time Sheet");
        CheckMayCreateTimeSheet(Resource);

        // Always a one week period, as the batch job produces. Any endingDate supplied by
        // the caller is overwritten rather than honoured, so the period cannot drift away
        // from the contract and undermine the overlap check below.
        TimeSheetHeader."Ending Date" := TimeSheetHeader."Starting Date" + 6;

        // Reject a period that overlaps an existing sheet. This catches both a duplicate
        // week and a starting date that is not aligned to the resource's week boundary.
        // Lock first so concurrent POSTs for the same period cannot both pass the check.
        ExistingTimeSheet.LockTable();
        ExistingTimeSheet.SetRange("Resource No.", TimeSheetHeader."Resource No.");
        ExistingTimeSheet.SetFilter("Ending Date", '>=%1', TimeSheetHeader."Starting Date");
        ExistingTimeSheet.SetFilter("Starting Date", '<=%1', TimeSheetHeader."Ending Date");
        if ExistingTimeSheet.FindFirst() then
            Error(TimeSheetOverlapErr, TimeSheetHeader."Resource No.", TimeSheetHeader."Starting Date");

        if TimeSheetHeader."No." = '' then begin
            ResourcesSetup.Get();
            ResourcesSetup.TestField("Time Sheet Nos.");
            TimeSheetHeader."No." := NoSeries.GetNextNo(ResourcesSetup."Time Sheet Nos.", TimeSheetHeader."Starting Date");
        end;

        if TimeSheetHeader."Owner User ID" = '' then
            TimeSheetHeader."Owner User ID" := Resource."Time Sheet Owner User ID";
        if TimeSheetHeader."Approver User ID" = '' then
            TimeSheetHeader."Approver User ID" := Resource."Time Sheet Approver User ID";

        TimeSheetHeader.TestField("Owner User ID");
        TimeSheetHeader.TestField("Approver User ID");
    end;

    /// <summary>
    /// Mirrors who BC lets create time sheets: the resource's own time sheet owner, its
    /// approver, or a time sheet administrator (User Setup). Without this, any user with
    /// API access could create time sheets for any resource.
    /// </summary>
    local procedure CheckMayCreateTimeSheet(Resource: Record Resource)
    var
        RecordSecurity: Codeunit "Thyme Record Security";
    begin
        if (Resource."Time Sheet Owner User ID" <> '') and (UpperCase(Resource."Time Sheet Owner User ID") = UpperCase(UserId())) then
            exit;
        if (Resource."Time Sheet Approver User ID" <> '') and (UpperCase(Resource."Time Sheet Approver User ID") = UpperCase(UserId())) then
            exit;
        if RecordSecurity.IsTimeSheetAdmin() then
            exit;
        Error(NotAllowedToCreateErr, Resource."No.");
    end;

    // Serialize writers on the same sheet, including the first entries on an empty day.
    // Take the lock before reading the line's allocations for the week.
    procedure CheckDailyHours(SheetNo: Code[20]; LineNo: Integer; EntryDate: Date; NewHours: Decimal)
    var
        Header: Record "Time Sheet Header";
        Detail: Record "Time Sheet Detail";
        PreviousHours: Decimal;
        OtherHours: Decimal;
    begin
        Header.LockTable();
        Header.Get(SheetNo);
        Detail.SetRange("Time Sheet No.", SheetNo);
        Detail.SetRange(Date, EntryDate);
        Detail.SetFilter(Quantity, '>0');
        if Detail.FindSet() then
            repeat
                if Detail."Time Sheet Line No." = LineNo then
                    PreviousHours := Detail.Quantity
                else
                    OtherHours += Detail.Quantity;
            until Detail.Next() = 0;

        // Allow reductions so an existing over-limit day can be fixed in stages.
        if (NewHours > PreviousHours) and (OtherHours + NewHours >= 24) then
            Error(DailyLimitErr, EntryDate);
    end;

    local procedure CheckDaysBeforeSubmission(SheetNo: Code[20])
    var
        Header: Record "Time Sheet Header";
        Detail: Record "Time Sheet Detail";
        Totals: Dictionary of [Date, Decimal];
        Hours: Decimal;
    begin
        Header.LockTable();
        Header.Get(SheetNo);
        Detail.SetRange("Time Sheet No.", SheetNo);
        Detail.SetFilter(Quantity, '>0');
        if Detail.FindSet() then
            repeat
                if not Totals.Get(Detail.Date, Hours) then
                    Hours := 0;
                Hours += Detail.Quantity;
                if Hours >= 24 then
                    Error(DailyLimitErr, Detail.Date);
                Totals.Set(Detail.Date, Hours);
            until Detail.Next() = 0;
    end;

    /// <summary>
    /// Submits a time sheet for approval by submitting all open lines.
    /// </summary>
    procedure SubmitTimeSheet(var TimeSheetHeader: Record "Time Sheet Header")
    var
        TimeSheetLine: Record "Time Sheet Line";
        TimeSheetApprovalMgt: Codeunit "Time Sheet Approval Management";
    begin
        CheckDaysBeforeSubmission(TimeSheetHeader."No.");
        TimeSheetLine.SetRange("Time Sheet No.", TimeSheetHeader."No.");
        TimeSheetLine.SetRange(Status, TimeSheetLine.Status::Open);
        if TimeSheetLine.FindSet() then
            repeat
                TimeSheetApprovalMgt.Submit(TimeSheetLine);
            until TimeSheetLine.Next() = 0;
    end;

    /// <summary>
    /// Approves a submitted time sheet by approving all submitted lines.
    /// </summary>
    procedure ApproveTimeSheet(var TimeSheetHeader: Record "Time Sheet Header")
    var
        TimeSheetLine: Record "Time Sheet Line";
        TimeSheetApprovalMgt: Codeunit "Time Sheet Approval Management";
    begin
        TimeSheetLine.SetRange("Time Sheet No.", TimeSheetHeader."No.");
        TimeSheetLine.SetRange(Status, TimeSheetLine.Status::Submitted);
        if TimeSheetLine.FindSet() then
            repeat
                TimeSheetApprovalMgt.Approve(TimeSheetLine);
            until TimeSheetLine.Next() = 0;
    end;

    /// <summary>
    /// Rejects a submitted time sheet by rejecting all submitted lines.
    /// </summary>
    procedure RejectTimeSheet(var TimeSheetHeader: Record "Time Sheet Header")
    var
        TimeSheetLine: Record "Time Sheet Line";
        TimeSheetApprovalMgt: Codeunit "Time Sheet Approval Management";
    begin
        TimeSheetLine.SetRange("Time Sheet No.", TimeSheetHeader."No.");
        TimeSheetLine.SetRange(Status, TimeSheetLine.Status::Submitted);
        if TimeSheetLine.FindSet() then
            repeat
                TimeSheetApprovalMgt.Reject(TimeSheetLine);
            until TimeSheetLine.Next() = 0;
    end;

    /// <summary>
    /// Reopens a time sheet's submitted, rejected and approved lines, putting them back to Open.
    /// Anyone who could before reopens submitted and rejected lines. An approved line is
    /// reopened only for its approver or a time sheet administrator, and only if none of its
    /// time is posted; the corrected time sheet is then submitted and approved again. Approved
    /// lines the user may not reopen are left approved (an owner reopening a partly rejected
    /// time sheet), unless there's nothing else to reopen.
    /// </summary>
    procedure ReopenTimeSheet(var TimeSheetHeader: Record "Time Sheet Header")
    var
        TimeSheetLine: Record "Time Sheet Line";
        LineToReopen: Record "Time Sheet Line";
        ReopenedCount: Integer;
        SkippedApproved: Boolean;
    begin
        // Approved lines this user may reopen must have no posted time: check all of them
        // first, so a refusal leaves the time sheet exactly as it was
        TimeSheetLine.SetRange("Time Sheet No.", TimeSheetHeader."No.");
        TimeSheetLine.SetRange(Status, TimeSheetLine.Status::Approved);
        if TimeSheetLine.FindSet() then
            repeat
                if CanReopenApprovedLine(TimeSheetLine) and HasPostedTime(TimeSheetLine) then
                    Error(PostedLinesErr, TimeSheetHeader."No.");
            until TimeSheetLine.Next() = 0;

        TimeSheetLine.SetFilter(Status, '%1|%2|%3',
            TimeSheetLine.Status::Submitted,
            TimeSheetLine.Status::Rejected,
            TimeSheetLine.Status::Approved);
        if TimeSheetLine.FindSet() then
            repeat
                if (TimeSheetLine.Status <> TimeSheetLine.Status::Approved) or CanReopenApprovedLine(TimeSheetLine) then begin
                    // Status is filtered on, so change a copy rather than the loop record
                    LineToReopen.Get(TimeSheetLine."Time Sheet No.", TimeSheetLine."Line No.");
                    ReopenLine(LineToReopen);
                    ReopenedCount += 1;
                end else
                    SkippedApproved := true;
            until TimeSheetLine.Next() = 0;

        // Only approved time this user may not reopen: say why nothing happened
        if (ReopenedCount = 0) and SkippedApproved then
            Error(NotAllowedToReopenApprovedErr, TimeSheetHeader."No.");
    end;

    /// <summary>
    /// Whether the current user may approve this time sheet, and so reopen its approved time:
    /// a time sheet administrator, its approver, or the approver of any of its lines (lines
    /// take their approver when submitted, e.g. a project's person responsible).
    /// </summary>
    procedure CanApprove(TimeSheetHeader: Record "Time Sheet Header"): Boolean
    var
        RecordSecurity: Codeunit "Thyme Record Security";
    begin
        exit(CanApprove(TimeSheetHeader, RecordSecurity.IsTimeSheetAdmin()));
    end;

    /// <summary>
    /// As CanApprove, with whether the user is a time sheet administrator already known
    /// (so a list of time sheets reads User Setup once).
    /// </summary>
    procedure CanApprove(TimeSheetHeader: Record "Time Sheet Header"; IsAdmin: Boolean): Boolean
    var
        TimeSheetLine: Record "Time Sheet Line";
    begin
        if IsAdmin then
            exit(true);
        if IsCurrentUser(TimeSheetHeader."Approver User ID") then
            exit(true);
        TimeSheetLine.SetRange("Time Sheet No.", TimeSheetHeader."No.");
        TimeSheetLine.SetRange("Approver ID", CopyStr(UserId(), 1, MaxStrLen(TimeSheetLine."Approver ID")));
        exit(not TimeSheetLine.IsEmpty());
    end;

    // The line's own approver (set when it was submitted) decides, as in BC's own check. BC
    // refuses a line with no approver to all but an administrator, whoever the time sheet's
    // approver is, so allowing it here would fail the whole reopen
    local procedure CanReopenApprovedLine(TimeSheetLine: Record "Time Sheet Line"): Boolean
    var
        RecordSecurity: Codeunit "Thyme Record Security";
    begin
        if RecordSecurity.IsTimeSheetAdmin() then
            exit(true);
        exit(IsCurrentUser(TimeSheetLine."Approver ID"));
    end;

    local procedure IsCurrentUser(UserName: Text): Boolean
    begin
        exit((UserName <> '') and (UpperCase(UserName) = UpperCase(UserId())));
    end;

    // Any of the line's time posted: the whole line (Posted), or some of its days
    // (a posting entry exists), including absence, which BC posts on approval
    local procedure HasPostedTime(TimeSheetLine: Record "Time Sheet Line"): Boolean
    var
        TimeSheetPostingEntry: Record "Time Sheet Posting Entry";
    begin
        if TimeSheetLine.Posted then
            exit(true);
        TimeSheetPostingEntry.SetRange("Time Sheet No.", TimeSheetLine."Time Sheet No.");
        TimeSheetPostingEntry.SetRange("Time Sheet Line No.", TimeSheetLine."Line No.");
        exit(not TimeSheetPostingEntry.IsEmpty());
    end;

    // An approved line goes back to Submitted (BC's ReopenApproved), then to Open
    local procedure ReopenLine(var TimeSheetLine: Record "Time Sheet Line")
    var
        TimeSheetApprovalMgt: Codeunit "Time Sheet Approval Management";
    begin
        if TimeSheetLine.Status = TimeSheetLine.Status::Approved then
            TimeSheetApprovalMgt.ReopenApproved(TimeSheetLine);
        if TimeSheetLine.Status in [TimeSheetLine.Status::Submitted, TimeSheetLine.Status::Rejected] then
            TimeSheetApprovalMgt.ReopenSubmitted(TimeSheetLine);
    end;

    /// <summary>
    /// Approves a specific time sheet line.
    /// </summary>
    procedure ApproveTimeSheetLine(var TimeSheetLine: Record "Time Sheet Line")
    var
        TimeSheetApprovalMgt: Codeunit "Time Sheet Approval Management";
    begin
        TimeSheetApprovalMgt.Approve(TimeSheetLine);
    end;

    /// <summary>
    /// Rejects a specific time sheet line.
    /// </summary>
    procedure RejectTimeSheetLine(var TimeSheetLine: Record "Time Sheet Line")
    var
        TimeSheetApprovalMgt: Codeunit "Time Sheet Approval Management";
    begin
        TimeSheetApprovalMgt.Reject(TimeSheetLine);
    end;

    /// <summary>
    /// Reopens a specific time sheet line for editing.
    /// </summary>
    procedure ReopenTimeSheetLine(var TimeSheetLine: Record "Time Sheet Line")
    begin
        if TimeSheetLine.Status = TimeSheetLine.Status::Approved then begin
            if not CanReopenApprovedLine(TimeSheetLine) then
                Error(NotAllowedToReopenApprovedErr, TimeSheetLine."Time Sheet No.");
            if HasPostedTime(TimeSheetLine) then
                Error(PostedLinesErr, TimeSheetLine."Time Sheet No.");
        end;
        ReopenLine(TimeSheetLine);
    end;
}
