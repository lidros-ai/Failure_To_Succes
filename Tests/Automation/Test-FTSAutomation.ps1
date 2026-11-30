<# Replays retained broker/test evidence and checks real compiler-cache failure recovery. #>
[CmdletBinding()]
param([switch]$CompileChecks)
$ErrorActionPreference='Stop'
$root=Split-Path (Split-Path $PSScriptRoot -Parent) -Parent
. (Join-Path $root 'Tools\FTS.Results.ps1')
. (Join-Path $root 'Tools\FTS.Build.ps1')
. (Join-Path $root 'Tools\FTS.Device.ps1')
$script:passed=0
$script:failed=0
function Check-Accepts([string]$Name,[scriptblock]$Check) {
    try { & $Check | Out-Null; $script:passed++; Write-Output "FTS_AUTOMATION_CHECK name=$Name result=PASS" }
    catch { $script:failed++; Write-Output "FTS_AUTOMATION_CHECK name=$Name result=FAIL reason=$($_.Exception.Message)" }
}
function Check-Rejects([string]$Name,[scriptblock]$Check) {
    $rejected=$false
    try { & $Check | Out-Null } catch { $rejected=$true }
    if($rejected) { $script:passed++; Write-Output "FTS_AUTOMATION_CHECK name=$Name result=PASS" }
    else { $script:failed++; Write-Output "FTS_AUTOMATION_CHECK name=$Name result=FAIL reason=invalid_evidence_accepted" }
}
$historyPath=Join-Path $root '.local\runs\20261025-154058-a1ea65cc-History\history.csv'
$journalPath=Join-Path $root '.local\runs\20261025-154402-b7a97c38-Scenario\journal.log'
foreach($file in @($historyPath,$journalPath)) {
    if(-not(Test-Path -LiteralPath $file)) { throw "Retained device evidence is required for this replay check: $file" }
}
$rows=@(Import-Csv -LiteralPath $historyPath -Delimiter ';')
$journal=Get-Content -LiteralPath $journalPath -Raw
$subject='FTS_Scenario_Runner_Template'
Check-Accepts 'recorded_scenario_passes' { Get-FTSAssertionResults $journal @($subject) }
Check-Rejects 'foreign_subject_cannot_satisfy_suite' { Get-FTSAssertionResults $journal @('A_different_suite') }
Check-Rejects 'missing_assertions_rejected' { Get-FTSAssertionResults 'Tester final balance 10000 USD' @($subject) }
Check-Rejects 'inconsistent_counts_rejected' { Get-FTSAssertionResults ($journal.Replace('pass=4 fail=0 total=4','pass=4 fail=0 total=5')) @($subject) }
Check-Rejects 'failure_marked_pass_rejected' { Get-FTSAssertionResults ($journal.Replace('pass=4 fail=0 total=4','pass=3 fail=1 total=4')) @($subject) }
Check-Rejects 'zero_assertions_rejected' { Get-FTSAssertionResults ($journal.Replace('pass=4 fail=0 total=4','pass=0 fail=0 total=0')) @($subject) }
Check-Rejects 'malformed_assertions_rejected' { Get-FTSAssertionResults ($journal.Replace('total=4','total=unknown')) @($subject) }
Check-Accepts 'recorded_history_passes' { Test-FTSHistoryResults $rows @('EURUSD') '2026-10-19' '2026-10-20' -DownloadTicks }
Check-Rejects 'missing_timeframe_rejected' { Test-FTSHistoryResults @($rows | Where-Object timeframe -ne 'PERIOD_H4') @('EURUSD') '2026-10-19' '2026-10-20' -DownloadTicks }
Check-Rejects 'missing_tick_day_rejected' { Test-FTSHistoryResults @($rows | Where-Object kind -ne 'TICKS') @('EURUSD') '2026-10-19' '2026-10-20' -DownloadTicks }
Check-Rejects 'foreign_symbol_rejected' { Test-FTSHistoryResults $rows @('GBPUSD') '2026-10-19' '2026-10-20' -DownloadTicks }
Check-Rejects 'duplicate_data_row_rejected' { Test-FTSHistoryResults @($rows+@($rows | Where-Object timeframe -eq 'PERIOD_H4')) @('EURUSD') '2026-10-19' '2026-10-20' -DownloadTicks }
Check-Rejects 'summary_without_data_rejected' { Test-FTSHistoryResults @($rows | Where-Object kind -eq 'SUMMARY') @('EURUSD') '2026-10-19' '2026-10-20' -DownloadTicks }

if($CompileChecks) {
    $device=Get-FTSDevice
    $audit=Join-Path $root ('.local\validation\cache-'+[guid]::NewGuid().ToString('N'))
    New-Item -ItemType Directory -Path $audit -Force | Out-Null
    Check-Accepts 'included_mq5_changes_dependency_key' {
        $dependencyRoot=Join-Path $audit 'dependencies'
        New-Item -ItemType Directory -Path (Join-Path $dependencyRoot 'Tests') -Force | Out-Null
        Set-Content -LiteralPath (Join-Path $dependencyRoot 'Failure_To_Success.mq5') -Value '// root' -Encoding UTF8
        $included=Join-Path $dependencyRoot 'Tests\IncludedScenario.mq5'
        Set-Content -LiteralPath $included -Value '// version one' -Encoding UTF8
        $before=Get-FTSDependencyKey $dependencyRoot $device.MetaEditorPath
        Set-Content -LiteralPath $included -Value '// version two' -Encoding UTF8
        $after=Get-FTSDependencyKey $dependencyRoot $device.MetaEditorPath
        if($before -eq $after) { throw 'Included mq5 change did not invalidate the dependency key.' }
    }
    $source=Join-Path $audit 'source.mq5'
    $target=Join-Path $audit 'target.mq5'
    $good='#property strict' + "`r`n" + 'void OnStart(){ Print("FTS cache audit"); }'
    $bad='#property strict' + "`r`n" + 'void OnStart(){ FTS_ThisFunctionDoesNotExist(); }'
    $build=@{ SourcePath=$source; TargetPath=$target; MetaEditorPath=$device.MetaEditorPath; DependencyKey='audit-dependency-1';
        CacheDirectory=(Join-Path $audit 'cache'); EvidenceDirectory=(Join-Path $audit 'logs');
        CompileHarness=(Join-Path $root 'Tests\Framework\Invoke-FTSCompileTest.ps1') }
    $good | Set-Content -LiteralPath $source -Encoding UTF8
    Check-Accepts 'real_compiler_success' { Invoke-FTSBuild @build }
    Check-Accepts 'verified_build_reuses_cache' {
        $output=@(Invoke-FTSBuild @build)
        if(-not @($output | Where-Object { $_ -match 'cached=True' }).Count) { throw 'Verified build was not cached.' }
    }
    $bad | Set-Content -LiteralPath $source -Encoding UTF8
    Check-Rejects 'failed_rebuild_rejected' { Invoke-FTSBuild @build }
    Check-Rejects 'old_binary_not_reused_after_failure' { Invoke-FTSBuild @build }
    $good | Set-Content -LiteralPath $source -Encoding UTF8
    Check-Accepts 'repaired_source_rebuilds' { Invoke-FTSBuild @build }
    $build.DependencyKey='audit-dependency-2'
    Check-Accepts 'dependency_change_rebuilds' {
        $output=@(Invoke-FTSBuild @build)
        if(-not @($output | Where-Object { $_ -match 'cached=False' }).Count) { throw 'Changed dependency was incorrectly cached.' }
    }
    $binary=[IO.Path]::ChangeExtension($target,'.ex5')
    [IO.File]::AppendAllText($binary,'corruption audit')
    Check-Accepts 'modified_binary_rebuilds' {
        $output=@(Invoke-FTSBuild @build)
        if(-not @($output | Where-Object { $_ -match 'cached=False' }).Count) { throw 'Modified binary was incorrectly cached.' }
    }
}
Write-Output "FTS_AUTOMATION_CHECK_SUMMARY passed=$script:passed failed=$script:failed"
if($script:failed) { exit 1 }
exit 0
