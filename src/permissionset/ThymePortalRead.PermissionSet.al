/// <summary>
/// Company-scoped reader for the Portal's project budgets and recorded time.
/// Assign alone to a dedicated application. BC combines permissions across roles.
/// </summary>
permissionset 50103 "THYME PORTAL READ"
{
    Assignable = true;
    Caption = 'Thyme Portal Read';

    Permissions =
        table Job = X,
        table "Job Task" = X,
        table "Job Planning Line" = X,
        table Customer = X,
        table Resource = X,
        table "Res. Capacity Entry" = X,
        table "Resource Unit of Measure" = X,
        table "Time Sheet Header" = X,
        table "Time Sheet Line" = X,
        table "Time Sheet Detail" = X,
        table "Thyme Project Source Link" = X,
        tabledata Job = R,
        tabledata "Job Task" = R,
        tabledata "Job Planning Line" = R,
        tabledata Customer = R,
        tabledata Resource = R,
        // Resource.Capacity reads these entries when the resources page is opened.
        tabledata "Res. Capacity Entry" = R,
        tabledata "Resource Unit of Measure" = R,
        tabledata "Time Sheet Header" = R,
        tabledata "Time Sheet Line" = R,
        tabledata "Time Sheet Detail" = R,
        tabledata "Thyme Project Source Link" = R,
        tabledata "Thyme Setup" = R,
        // The API checks the caller's setup when calculating UI capabilities.
        tabledata "User Setup" = r,
        // User Permissions checks the caller when projects and resources calculate edit flags.
        tabledata User = r,
        codeunit "User Permissions" = X,
        codeunit "Thyme Record Security" = X,
        codeunit "Thyme Time Sheet Actions" = X,
        page "Thyme Projects API" = X,
        page "Thyme Job Tasks API" = X,
        page "Thyme Job Planning Lines API" = X,
        page "Thyme Resources API" = X,
        page "Thyme Resource UoM API" = X,
        page "Thyme Time Sheet API" = X,
        page "Thyme Time Sheet Line API" = X,
        page "Thyme Time Sheet Detail API" = X,
        page "Thyme Project Source Links API" = X;
}
