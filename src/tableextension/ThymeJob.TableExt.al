tableextension 50101 "Thyme Job" extends Job
{
    fields
    {
        field(50100; "Thyme Purple Policy"; Enum "Thyme Purple Policy")
        {
            Caption = 'Purple Team';
            DataClassification = CustomerContent;
            InitValue = Off;

            trigger OnValidate()
            var
                Security: Codeunit "Thyme Record Security";
            begin
                if not Security.IsThymeAdmin() then
                    Error('Only a Thyme administrator can change the Purple Team policy.');
            end;
        }
    }
}
