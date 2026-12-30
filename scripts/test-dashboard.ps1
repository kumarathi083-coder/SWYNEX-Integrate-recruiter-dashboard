<#
.SYNOPSIS
    Runs automated validation tests (T01-T05) for Task 03 status filters and recruiter review screen.
#>
Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

$RepoRoot = Split-Path -Parent $PSScriptRoot
. (Join-Path $PSScriptRoot "dashboard-core.ps1")

$BaselineJson = Join-Path $RepoRoot "data\baseline\task02-working-output.json"
$PracticeCsv  = Join-Path $RepoRoot "data\original\practice-data.csv"
$CasesPath    = Join-Path $RepoRoot "data\synthetic\synthetic-dashboard-cases.json"
$OutputDir    = Join-Path $RepoRoot "output"
$ValDir       = Join-Path $RepoRoot "validation"

New-Item -ItemType Directory -Path $OutputDir -Force | Out-Null
New-Item -ItemType Directory -Path $ValDir -Force | Out-Null

$Store = New-DashboardStore -BaselineJsonPath $BaselineJson -PracticeCsvPath $PracticeCsv
$Cases = Get-Content -Path $CasesPath -Raw | ConvertFrom-Json

$Log = New-Object System.Collections.Generic.List[string]
$Log.Add("=== SWYNEX Task 03 Recruiter Dashboard Validation Log ===")
$Log.Add("Run Timestamp (UTC): $((Get-Date).ToUniversalTime().ToString('yyyy-MM-ddTHH:mm:ssZ'))")
$Log.Add("Baseline records loaded: $($Store.Count)")
$Log.Add("")

$Results = New-Object System.Collections.Generic.List[object]

# T01: Normal status filter checks
$all = Invoke-DashboardRoute -Method "GET" -Path "/api/applications" -Query @{} -Body "" -Store $Store
$pend = Invoke-DashboardRoute -Method "GET" -Path "/api/applications" -Query @{ status = "pending" } -Body "" -Store $Store
$open = Invoke-DashboardRoute -Method "GET" -Path "/api/applications" -Query @{ status = "open" } -Body "" -Store $Store
$closed = Invoke-DashboardRoute -Method "GET" -Path "/api/applications" -Query @{ status = "closed" } -Body "" -Store $Store
$t01Pass = ($all.status_code -eq 200) -and (($pend.body.count + $open.body.count + $closed.body.count) -eq $all.body.count)
$t01Exp = "All status filters (pending/open/closed) return HTTP 200 and sum equals total record count ($($all.body.count))."
$t01Obs = "total=$($all.body.count); pending=$($pend.body.count), open=$($open.body.count), closed=$($closed.body.count) (sum=$($pend.body.count + $open.body.count + $closed.body.count))."
$Results.Add([PSCustomObject]@{ test_id = "T01"; test_case = "Normal input (status filters)"; expected = $t01Exp; observed = $t01Obs; pass_fail = if ($t01Pass) { "PASS" } else { "FAIL" }; evidence = "output/working-output.json; validation/test-evidence.log [T01]" })
$Log.Add("[T01] Normal input (status filters) -> $(if ($t01Pass) { 'PASS' } else { 'FAIL' })")
$Log.Add("  Expected: $t01Exp"); $Log.Add("  Observed: $t01Obs"); $Log.Add("")

# T02: Empty / no-match search & missing review status
$noMatch = Invoke-DashboardRoute -Method "GET" -Path "/api/applications" -Query @{ search = "DOES-NOT-EXIST-9999" } -Body "" -Store $Store
$r02 = $Cases.review_cases[1]
$missingSt = Invoke-DashboardRoute -Method "PATCH" -Path "/api/applications/$($r02.application_id)/status" -Query @{} -Body ($r02.payload | ConvertTo-Json -Compress) -Store $Store
$t02Pass = ($noMatch.status_code -eq 200) -and ($noMatch.body.count -eq 0) -and ($missingSt.status_code -eq 400)
$t02Exp = "Unmatched search returns 0 records (HTTP 200); missing review status returns HTTP 400."
$t02Obs = "search count=$($noMatch.body.count) (HTTP=$($noMatch.status_code)); missing status HTTP=$($missingSt.status_code) ('$($missingSt.body.error)')."
$Results.Add([PSCustomObject]@{ test_id = "T02"; test_case = "Missing or empty input"; expected = $t02Exp; observed = $t02Obs; pass_fail = if ($t02Pass) { "PASS" } else { "FAIL" }; evidence = "data/synthetic/synthetic-dashboard-cases.json; validation/test-evidence.log [T02]" })
$Log.Add("[T02] Missing or empty input -> $(if ($t02Pass) { 'PASS' } else { 'FAIL' })")
$Log.Add("  Expected: $t02Exp"); $Log.Add("  Observed: $t02Obs"); $Log.Add("")

# T03: Constraint violation (invalid status filter)
$badFilter = Invoke-DashboardRoute -Method "GET" -Path "/api/applications" -Query @{ status = "archived" } -Body "" -Store $Store
$t03Pass = ($badFilter.status_code -eq 400)
$t03Exp = "Invalid status filter ('archived') rejected with HTTP 400."
$t03Obs = "HTTP=$($badFilter.status_code) ('$($badFilter.body.error)')."
$Results.Add([PSCustomObject]@{ test_id = "T03"; test_case = "Constraint violation (invalid filter)"; expected = $t03Exp; observed = $t03Obs; pass_fail = if ($t03Pass) { "PASS" } else { "FAIL" }; evidence = "data/synthetic/synthetic-dashboard-cases.json; validation/test-evidence.log [T03]" })
$Log.Add("[T03] Constraint violation (invalid filter) -> $(if ($t03Pass) { 'PASS' } else { 'FAIL' })")
$Log.Add("  Expected: $t03Exp"); $Log.Add("  Observed: $t03Obs"); $Log.Add("")

# T04: Recruiter review action & viewer denial
$r01 = $Cases.review_cases[0]
$r03 = $Cases.review_cases[2]
$revOk = Invoke-DashboardRoute -Method "PATCH" -Path "/api/applications/$($r01.application_id)/status" -Query @{} -Body ($r01.payload | ConvertTo-Json -Compress) -Store $Store
$revDeny = Invoke-DashboardRoute -Method "PATCH" -Path "/api/applications/$($r03.application_id)/status" -Query @{} -Body ($r03.payload | ConvertTo-Json -Compress) -Store $Store
$t04Pass = ($revOk.status_code -eq 200) -and ($revDeny.status_code -eq 403)
$t04Exp = "recruiter review pending->open returns 200; viewer review returns 403."
$t04Obs = "recruiter HTTP=$($revOk.status_code) ('$($revOk.body.message)'); viewer HTTP=$($revDeny.status_code) ('$($revDeny.body.error)')."
$Results.Add([PSCustomObject]@{ test_id = "T04"; test_case = "Recruiter review screen RBAC"; expected = $t04Exp; observed = $t04Obs; pass_fail = if ($t04Pass) { "PASS" } else { "FAIL" }; evidence = "data/synthetic/synthetic-dashboard-cases.json; validation/test-evidence.log [T04]" })
$Log.Add("[T04] Recruiter review screen RBAC -> $(if ($t04Pass) { 'PASS' } else { 'FAIL' })")
$Log.Add("  Expected: $t04Exp"); $Log.Add("  Observed: $t04Obs"); $Log.Add("")

# T05: Prohibited transition & missing audit reason on hold
$r04 = $Cases.review_cases[3]
$r05 = $Cases.review_cases[4]
$proh = Invoke-DashboardRoute -Method "PATCH" -Path "/api/applications/$($r04.application_id)/status" -Query @{} -Body ($r04.payload | ConvertTo-Json -Compress) -Store $Store
$noReason = Invoke-DashboardRoute -Method "PATCH" -Path "/api/applications/$($r05.application_id)/status" -Query @{} -Body ($r05.payload | ConvertTo-Json -Compress) -Store $Store
$t05Pass = ($proh.status_code -eq 403) -and ($noReason.status_code -eq 400)
$t05Exp = "closed->pending denied (403); hold open->pending without reason denied (400)."
$t05Obs = "closed->pending HTTP=$($proh.status_code); hold no-reason HTTP=$($noReason.status_code) ('$($noReason.body.error)')."
$Results.Add([PSCustomObject]@{ test_id = "T05"; test_case = "Prohibited transition & hold reason guard"; expected = $t05Exp; observed = $t05Obs; pass_fail = if ($t05Pass) { "PASS" } else { "FAIL" }; evidence = "data/synthetic/synthetic-dashboard-cases.json; validation/test-evidence.log [T05]" })
$Log.Add("[T05] Prohibited transition & hold reason guard -> $(if ($t05Pass) { 'PASS' } else { 'FAIL' })")
$Log.Add("  Expected: $t05Exp"); $Log.Add("  Observed: $t05Obs"); $Log.Add("")

@($Store.ToArray()) | ConvertTo-Json -Depth 8 | Set-Content -Path (Join-Path $OutputDir "working-output.json") -Encoding UTF8
@($Store.ToArray()) | ForEach-Object {
    [PSCustomObject]@{
        application_id        = $_.application_id
        role                  = $_.role
        status                = $_.status
        submitted_date        = $_.submitted_date
        reviewer_role         = $_.reviewer_role
        submitted_date_is_iso = $_.submitted_date_is_iso
        history_count         = @($_.status_history).Count
    }
} | Export-Csv -Path (Join-Path $OutputDir "working-output.csv") -NoTypeInformation -Encoding UTF8

$Results | Export-Csv -Path (Join-Path $ValDir "validation-results.csv") -NoTypeInformation -Encoding UTF8
$Log | Set-Content -Path (Join-Path $ValDir "test-evidence.log") -Encoding UTF8

$Results | Format-Table test_id, test_case, pass_fail -AutoSize
$failed = @($Results | Where-Object { $_.pass_fail -ne "PASS" }).Count
if ($failed -gt 0) { throw "$failed validation test(s) failed." }
