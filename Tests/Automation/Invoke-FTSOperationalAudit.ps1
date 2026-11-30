<# Sequential device checks; no chart EA is attached and no trading policy is changed. #>
[CmdletBinding()]
param([switch]$RestartTerminal, [string[]]$CaseName=@())
$ErrorActionPreference='Stop'
$root=Split-Path (Split-Path $PSScriptRoot -Parent) -Parent
$automation=Join-Path $root 'Tools\Invoke-FTSAutomation.ps1'
$audit=Join-Path $root ('.local\validation\operational-'+(Get-Date -Format 'yyyyMMdd-HHmmss'))
New-Item -ItemType Directory -Path $audit -Force | Out-Null
$cases=@(
    @{ Name='required_symbol_history'; Arguments=@('-Mode','History','-Symbol','EURUSD,USDJPY','-FromDate','2026-09-25','-ToDate','2026-10-24'); Expected='PASS' },
    @{ Name='history'; Arguments=@('-Mode','History','-FromDate','2026-10-19','-ToDate','2026-10-20','-DownloadTicks'); Expected='PASS' },
    @{ Name='scenario'; Arguments=@('-Mode','Scenario','-Model','1'); Expected='PASS' },
    @{ Name='configuration'; Test='Tests\Unit\Config\CFTSConfiguration\FTS_Test_CFTSConfiguration_Validation.mq5'; Expected='PASS' },
    @{ Name='confirmation_freshness'; Test='Tests\Unit\Confirmation\FTS_Test_Confirmation_FreshnessMixedCycle_Phase07.mq5'; Expected='PASS' },
    @{ Name='mandatory_gates'; Test='Tests\Unit\Confirmation\FTS_Test_Confirmation_MandatoryGateEnforcement_Phase03.mq5'; Expected='PASS' },
    @{ Name='confirmation_policy_rejection'; Test='Tests\Unit\Confirmation\FTS_Test_Confirmation_PolicyRejection.mq5'; Expected='PASS' },
    @{ Name='risk_position_sizing'; Test='Tests\Unit\Risk\FTS_Test_Risk_PositionSizing_Phase02.mq5'; Expected='PASS' },
    @{ Name='risk_loss_limits'; Test='Tests\Unit\Risk\FTS_Test_Risk_ExposureLossLimit_Phase03.mq5'; Expected='PASS' },
    @{ Name='execution_approval'; Test='Tests\Unit\Execution\FTS_Test_Execution_ApprovalInterlocks_Phase05.mq5'; Expected='PASS' },
    @{ Name='execution_request'; Test='Tests\Unit\Execution\FTS_Test_Execution_RequestBuilderInterlocks_Phase05.mq5'; Expected='PASS' },
    @{ Name='cancel_escalation'; Test='Tests\Unit\Execution\FTS_Test_CancelEscalation_Phase06.mq5'; Expected='PASS' },
    @{ Name='execution_outbox'; Test='Tests\Unit\ExecutionOutbox\FTS_Test_ExecutionOutbox_Phase02.mq5'; Expected='PASS' },
    @{ Name='plan_persistence'; Test='Tests\Unit\TradePlanPersistence\FTS_Test_TradePlanPersistence_AtomicWrite.mq5'; Expected='PASS' },
    @{ Name='intentional_assertion_failure'; Test='Tests\Unit\Program02\FTS_TestAssert\FTS_Test_Assert_Smoke.mq5'; Expected='FAIL' }
)
if($CaseName.Count) {
    $known=@($cases | ForEach-Object Name)
    foreach($name in $CaseName) { if($name -notin $known) { throw "Unknown audit case: $name" } }
    $cases=@($cases | Where-Object { $_.Name -in $CaseName })
}
$results=@()
foreach($case in $cases) {
    $arguments=@('-NoProfile','-ExecutionPolicy','Bypass','-File',('"{0}"' -f $automation))
    if($case.Test) { $arguments+=@('-Mode','Test','-TestPath',$case.Test,'-Model','1') }
    else { $arguments+=$case.Arguments }
    $arguments+=@('-TimeoutSeconds','600')
    if($RestartTerminal) { $arguments+='-RestartTerminal' }
    $stdout=Join-Path $audit ($case.Name+'.stdout.txt')
    $stderr=Join-Path $audit ($case.Name+'.stderr.txt')
    Write-Output "FTS_OPERATIONAL_CASE name=$($case.Name) state=STARTING"
    $process=Start-Process -FilePath 'powershell.exe' -ArgumentList $arguments -WindowStyle Hidden -PassThru -Wait -RedirectStandardOutput $stdout -RedirectStandardError $stderr
    $output=[string](Get-Content -LiteralPath $stdout -Raw)
    $match=[regex]::Match($output,'FTS_PREPARED mode=\S+ config=([^\r\n]+)')
    $run=''
    $result=$null
    if($match.Success) {
        $run=Split-Path $match.Groups[1].Value.Trim() -Parent
        $resultPath=Join-Path $run 'result.json'
        if(Test-Path -LiteralPath $resultPath) { $result=Get-Content -LiteralPath $resultPath -Raw | ConvertFrom-Json }
    }
    $met=$result -and $result.Status -eq $case.Expected
    if($case.Expected -eq 'PASS') { $met=$met -and $process.ExitCode -eq 0 }
    else { $met=$met -and $process.ExitCode -ne 0 -and $result.Reason -like '*Failed, empty, or inconsistent test summary*' }
    $record=[pscustomobject]@{ Name=$case.Name; Expected=$case.Expected; Actual=$(if($result){$result.Status}else{'NO_RESULT'});
        ExitCode=$process.ExitCode; ExpectationMet=[bool]$met; Evidence=$run }
    $results+=$record
    $results | Export-Csv -LiteralPath (Join-Path $audit 'cases.csv') -NoTypeInformation
    Write-Output "FTS_OPERATIONAL_CASE name=$($case.Name) expected=$($case.Expected) actual=$($record.Actual) expectation_met=$met evidence=$run"
    # A timeout leaves MT5 running for diagnosis. Do not restart/overwrite it with the next case.
    if($result -and $result.Status -eq 'TIMEOUT') { break }
}
$failed=@($results | Where-Object { -not $_.ExpectationMet }).Count
$summary=[ordered]@{ Passed=@($results | Where-Object ExpectationMet).Count; Failed=$failed;
    Planned=$cases.Count; Executed=$results.Count; Evidence=$audit }
$summary | ConvertTo-Json | Set-Content -LiteralPath (Join-Path $audit 'summary.json') -Encoding UTF8
Write-Output "FTS_OPERATIONAL_SUMMARY passed=$($summary.Passed) failed=$failed executed=$($results.Count) planned=$($cases.Count) evidence=$audit"
if($failed -or $results.Count -ne $cases.Count) { exit 1 }
exit 0
