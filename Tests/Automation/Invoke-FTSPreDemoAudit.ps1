<# Sequential device checks; no chart EA is attached and no trading policy is changed. #>
[CmdletBinding()]
param([switch]$RestartTerminal, [string[]]$CaseName=@(), [ValidateRange(60,86400)][int]$TimeoutSeconds=1800)
$ErrorActionPreference='Stop'
$root=Split-Path (Split-Path $PSScriptRoot -Parent) -Parent
$automation=Join-Path $root 'Tools\Invoke-FTSAutomation.ps1'
$audit=Join-Path $root ('.local\validation\pre-demo-'+(Get-Date -Format 'yyyyMMdd-HHmmss'))
New-Item -ItemType Directory -Path $audit -Force | Out-Null
$cases=@(
    @{ Name='complete_lifecycle'; Arguments=@('-Mode','Scenario','-ScenarioPath','Tests\Scenario\CompleteTradeLifecycle\FTS_Scenario_CompleteTradeLifecycle.mq5','-ExpectedSubject','FTS_Scenario_CompleteTradeLifecycle','-Model','4'); Expected='PASS' },
    @{ Name='fresh_recovery_filled_position'; Arguments=@('-Mode','Scenario','-ScenarioPath','Tests\Scenario\CompleteTradeLifecycle\FTS_Scenario_FreshRecoveryWithFilledPosition.mq5','-ExpectedSubject','FTS_Scenario_CompleteTradeLifecycle','-Model','4'); Expected='PASS' },
    @{ Name='standing_pending_admission'; Arguments=@('-Mode','Scenario','-ScenarioPath','Tests\Scenario\CompleteTradeLifecycle\FTS_Scenario_StandingPendingAdmission.mq5','-ExpectedSubject','FTS_Scenario_CompleteTradeLifecycle','-Model','4'); Expected='PASS' },
    @{ Name='target_rounding'; Test='Tests\Unit\Entry\FTS_Test_Entry_TargetRounding.mq5'; Expected='PASS' },
    @{ Name='confirmation_policy'; Test='Tests\Unit\Confirmation\FTS_Test_Confirmation_PolicyRejection.mq5'; Expected='PASS' },
    @{ Name='mandatory_gates'; Test='Tests\Unit\Confirmation\FTS_Test_Confirmation_MandatoryGateEnforcement_Phase03.mq5'; Expected='PASS' },
    @{ Name='execution_request_integrity'; Test='Tests\Unit\Execution\FTS_Test_Execution_RequestBuilderInterlocks_Phase05.mq5'; Expected='PASS' },
    @{ Name='position_action_retry'; Test='Tests\Unit\Execution\FTS_Test_Execution_PositionActionRetryAndValidation.mq5'; Expected='PASS' },
    @{ Name='clean_restart'; Test='Tests\Scenario\CleanRestart\FTS_Scenario_CleanRestart_Phase03.mq5'; Expected='PASS' },
    @{ Name='existing_position_discovery'; Test='Tests\Scenario\ExistingPositionRestart\FTS_Scenario_ExistingPositionRestart_Phase02.mq5'; Expected='PASS' },
    @{ Name='orphan_restart'; Test='Tests\Scenario\OrphanRestart\FTS_Scenario_OrphanRestart_Phase05.mq5'; Expected='PASS' },
    @{ Name='partial_commit_restart'; Test='Tests\Scenario\PartialCommitRestart\FTS_Scenario_PartialCommitRestart_Phase04.mq5'; Expected='PASS' },
    @{ Name='pending_cancellation'; Arguments=@('-Mode','Scenario','-ScenarioPath','Tests\Scenario\PendingOrderCancellation\FTS_Scenario_PendingCancellationTradingSession.mq5','-ExpectedSubject','FTS_Scenario_PendingOrderCancellation','-Model','4'); Expected='PASS' },
    @{ Name='orphan_transactions'; Test='Tests\Scenario\OrphanTransactionHandling\FTS_Scenario_OrphanTransactionHandling.mq5'; Expected='PASS' },
    @{ Name='partial_execution_commit'; Test='Tests\Scenario\PartialExecutionCommit\FTS_Scenario_PartialExecutionCommit.mq5'; Expected='PASS' },
    @{ Name='lifecycle_partial_commit'; Test='Tests\Unit\TradeLifecycle\FTS_Test_TradeLifecycle_PartialCommitRestartMismatch_Phase04.mq5'; Expected='PASS' },
    @{ Name='duplicate_action_replay'; Test='Tests\Scenario\RestartWithOpenPosition\FTS_Scenario_RestartWithOpenPosition.mq5'; Expected='PASS' },
    @{ Name='baseline_week'; Arguments=@('-Mode','Backtest','-FromDate','2026-10-19','-ToDate','2026-10-24','-Model','4','-TesterInput','InpValidationWriteCsvReport=false'); Expected='PASS' },
    @{ Name='validation_week'; Arguments=@('-Mode','Backtest','-FromDate','2026-10-26','-ToDate','2026-10-31','-Model','4','-TesterInput','InpValidationWriteCsvReport=false'); Expected='PASS' }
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
    $arguments+=@('-TimeoutSeconds',$TimeoutSeconds.ToString())
    if($RestartTerminal) { $arguments+='-RestartTerminal' }
    $stdout=Join-Path $audit ($case.Name+'.stdout.txt')
    $stderr=Join-Path $audit ($case.Name+'.stderr.txt')
    Write-Output "FTS_PRE_DEMO_CASE name=$($case.Name) state=STARTING"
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
    Write-Output "FTS_PRE_DEMO_CASE name=$($case.Name) expected=$($case.Expected) actual=$($record.Actual) expectation_met=$met evidence=$run"
    # A timeout leaves MT5 running for diagnosis. Do not restart/overwrite it with the next case.
    if($result -and $result.Status -eq 'TIMEOUT') { break }
    if(-not $met -and $case.Name -eq 'baseline_week') { break }
}
$failed=@($results | Where-Object { -not $_.ExpectationMet }).Count
$summary=[ordered]@{ Passed=@($results | Where-Object ExpectationMet).Count; Failed=$failed;
    Planned=$cases.Count; Executed=$results.Count; Evidence=$audit }
$summary | ConvertTo-Json | Set-Content -LiteralPath (Join-Path $audit 'summary.json') -Encoding UTF8
Write-Output "FTS_PRE_DEMO_SUMMARY passed=$($summary.Passed) failed=$failed executed=$($results.Count) planned=$($cases.Count) evidence=$audit"
if($failed -or $results.Count -ne $cases.Count) { exit 1 }
exit 0
