/// <summary>
/// Company-wide Thyme settings (a single record with a blank primary key).
/// Holds the default billable target used for resources that have no target of their own.
///
/// Read and modified by Thyme through the thymeSetup API; edited in BC on the Thyme Setup page.
/// </summary>
table 50103 "Thyme Setup"
{
    Caption = 'Thyme Setup';
    DataClassification = CustomerContent;
    DrillDownPageId = "Thyme Setup";
    LookupPageId = "Thyme Setup";

    fields
    {
        field(1; "Primary Key"; Code[10])
        {
            Caption = 'Primary Key';
            AllowInCustomizations = Never;
        }
        field(2; "Default Billable Target %"; Decimal)
        {
            Caption = 'Default Billable Target %';
            DecimalPlaces = 0 : 2;
            MinValue = 0;
            MaxValue = 100;
            InitValue = 75;
        }
        field(3; "Purple Team Enabled"; Boolean)
        {
            Caption = 'Purple Team Enabled';
            InitValue = false;

            trigger OnValidate()
            var
                Security: Codeunit "Thyme Record Security";
            begin
                if not Security.IsThymeAdmin() then
                    Error('Only a Thyme administrator can change the Purple Team integration.');
            end;
        }
        field(4; "Purple Team URL"; Text[250])
        {
            Caption = 'Purple Team URL';

            trigger OnValidate()
            var
                Security: Codeunit "Thyme Record Security";
                Host: Text;
            begin
                if not Security.IsThymeAdmin() then
                    Error('Only a Thyme administrator can change the Purple Team connection.');
                if "Purple Team URL" = '' then
                    exit;
                Host := CopyStr("Purple Team URL", 9);
                if (CopyStr("Purple Team URL", 1, 8) <> 'https://') or (Host = '') or
                   (DelChr(Host, '=', 'abcdefghijklmnopqrstuvwxyz0123456789.-') <> '') or
                   (StrPos(Host, '..') > 0) or (CopyStr(Host, 1, 1) = '.') or (Host.EndsWith('.')) then
                    Error('Use an HTTPS host without a path, port or credentials.');
            end;
        }
    }

    keys
    {
        key(PK; "Primary Key")
        {
            Clustered = true;
        }
    }

    /// <summary>
    /// Creates the setup record with its default values if it doesn't exist yet.
    /// </summary>
    procedure InsertIfNotExists()
    begin
        Rec.Reset();
        if not Rec.Get() then begin
            Rec.Init();
            Rec.Insert(true);
        end;
    end;
}
