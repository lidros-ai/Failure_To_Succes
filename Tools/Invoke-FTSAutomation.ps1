<#
.SYNOPSIS
Discover/deploy MT5, download HFM history, or run a backtest/scenario with retained evidence.
.DESCRIPTION
Uses MT5's saved account credentials. Never writes passwords or enables chart trading.
Runtime modes require MT5 to be closed, or -RestartTerminal for a graceful restart.
#>
[CmdletBinding()]
param(
    [ValidateSet('Setup','History','Backtest','Scenario','Test')][string]$Mode='Setup',
    [string]$DataPath='',
    [long]$Login=0,
    [string]$Symbol='EURUSD',
    [ValidateSet('M1','M5','M15','M30','H1','H4','D1')][string]$Period='M15',
    [datetime]$FromDate='2026-10-20',
    [datetime]$ToDate='2026-10-21',
    [ValidateRange(0,4)][int]$Model=4,
    [ValidateRange(0,100)][int]$SmokeBars=0,
    [ValidateRange(1,100000000)][double]$Deposit=10000,
    [ValidateRange(1,1000)][int]$Leverage=1000,
    [string]$ScenarioPath='Tests\Scenario\Program02\FTS_Scenario_Runner_Template.mq5',
    [string]$TestPath='Tests\Unit\ExecutionOutbox\FTS_Test_ExecutionOutbox_Phase02.mq5',
    [string[]]$ExpectedSubject=@(),
    [string[]]$TesterInput=@(),
    [ValidateRange(60,86400)][int]$TimeoutSeconds=1800,
    [switch]$DownloadTicks,
    [switch]$RestartTerminal,
    [switch]$PrepareOnly,
    [switch]$Rebuild
)
$ErrorActionPreference='Stop'
. (Join-Path $PSScriptRoot 'FTS.Device.ps1')
. (Join-Path $PSScriptRoot 'FTS.Build.ps1')
. (Join-Path $PSScriptRoot 'FTS.Results.ps1')
$root=Split-Path $PSScriptRoot -Parent
$local=Join-Path $root '.local'
New-Item -ItemType Directory -Path $local -Force | Out-Null
$run=$null
$timedOut=$false
$qualification=if($Mode -eq 'Backtest'){'NOT_EVALUATED'}else{'NOT_APPLICABLE'}
# Serialize preparation, deployment, and runtime use of this terminal/workspace.
try { $automationLock=[IO.File]::Open((Join-Path $local 'automation.lock'),[IO.FileMode]::OpenOrCreate,[IO.FileAccess]::ReadWrite,[IO.FileShare]::None) }
catch { throw 'Another automation command holds this workspace lock. Wait for it to finish before starting another run.' }
try {
$profile=Join-Path $local 'device.json'
if (Test-Path -LiteralPath $profile) {
    $saved=Get-Content -LiteralPath $profile -Raw | ConvertFrom-Json
    if (-not $DataPath) { $DataPath=$saved.DataPath }
    if (-not $Login) { $Login=[long]$saved.Login }
}
$device=Get-FTSDevice -DataPath $DataPath
if ($Symbol -notmatch '^[A-Za-z0-9_.,#&+!\-]+$') { throw 'Use exact Market Watch symbol names, comma-separated for History.' }
$symbols=@($Symbol.Split(',') | ForEach-Object { $_.Trim() })
if (@($symbols | Where-Object { -not $_ }).Count -or @($symbols | Select-Object -Unique).Count -ne $symbols.Count) { throw 'Symbol list contains an empty or duplicate name.' }
if ($Mode -ne 'History' -and $Symbol.Contains(',')) { throw 'Backtests use one symbol at a time.' }
if ($FromDate.Date -ge $ToDate.Date) { throw 'FromDate must be earlier than ToDate (date boundaries, end exclusive).' }
if ($FromDate -ne $FromDate.Date -or $ToDate -ne $ToDate.Date) { throw 'Use calendar dates at midnight; tester date settings do not preserve intraday times.' }
if ($SmokeBars -and $Mode -ne 'Backtest') { throw 'SmokeBars is supported only in Backtest mode.' }
if ($DownloadTicks -and $Mode -ne 'History') { throw 'DownloadTicks is supported only in History mode.' }
if ($TesterInput.Count -and $Mode -notin @('Backtest','Scenario','Test')) { throw 'TesterInput requires a tester mode.' }
$inputKeys=@()
foreach ($line in $TesterInput) {
    if ($line -notmatch '^(Inp[A-Za-z0-9_]+)=[^\r\n]*$') { throw 'TesterInput must be a single InpName=value line.' }
    $inputKey=$Matches[1]
    if ($inputKey -in $inputKeys -or $inputKey -in @('InpPersistenceUseCommonFiles','InpValidationUseCommonFiles','InpSmokeBars') -or
        $inputKey -like 'InpTester*' -or $inputKey -eq 'InpEnableStrategyTesterQualification') {
        throw "Duplicate or protected tester input: $inputKey"
    }
    $inputKeys+=$inputKey
}
if ($Model -eq 3 -and $Mode -ne 'Setup') { throw 'Math-calculation mode is not suitable for FTS history/backtest runs.' }
$mql=Join-Path $device.DataPath 'MQL5'
$link=Join-Path $mql 'Include\Failure_To_Success'
if (Test-Path -LiteralPath $link) {
    $item=Get-Item -LiteralPath $link
    if ($item.LinkType -ne 'Junction' -or [IO.Path]::GetFullPath([string]$item.Target[0]).TrimEnd('\') -ne $root.TrimEnd('\')) {
        throw "Include path already exists and does not link to this workspace: $link"
    }
} else {
    New-Item -ItemType Junction -Path $link -Target $root | Out-Null
}
$compile=Join-Path $root 'Tests\Framework\Invoke-FTSCompileTest.ps1'
$dependencyKey=Get-FTSDependencyKey -Root $root -MetaEditorPath $device.MetaEditorPath
function Build-FTSFile([string]$source,[string]$target) {
    Invoke-FTSBuild -SourcePath $source -TargetPath $target -MetaEditorPath $device.MetaEditorPath -DependencyKey $dependencyKey `
        -CacheDirectory (Join-Path $local 'build') -EvidenceDirectory (Join-Path $local 'compile') -CompileHarness $compile -Rebuild:$Rebuild
}
Build-FTSFile (Join-Path $root 'Failure_To_Success.mq5') (Join-Path $mql 'Experts\Failure_To_Success.mq5')
[ordered]@{ DataPath=$device.DataPath; InstallPath=$device.InstallPath; Login=$Login; Server='HFMarketsGlobal-Demo' } |
    ConvertTo-Json | Set-Content -LiteralPath $profile -Encoding UTF8
if ($Mode -eq 'Setup') { Write-Output "FTS_SETUP result=PASS device=$profile"; return }
$runId=(Get-Date -Format 'yyyyMMdd-HHmmss')+'-'+[guid]::NewGuid().ToString('N').Substring(0,8)
$run=Join-Path $local "runs\$runId-$Mode"
New-Item -ItemType Directory -Path $run -Force | Out-Null
$common=@('[Common]','Server=HFMarketsGlobal-Demo')
if ($Login) { $common+="Login=$Login" }
$common+=@('[Experts]','Enabled=1','AllowLiveTrading=0','AllowDllImport=0')
$reportName="FTS-$runId"
$reportDirs=@($device.InstallPath,$device.DataPath) | Select-Object -Unique
foreach ($dir in $reportDirs) { New-Item -ItemType Directory -Path (Join-Path $dir 'FTS_Reports') -Force | Out-Null }
if ($Mode -eq 'History') {
    Build-FTSFile (Join-Path $PSScriptRoot 'FTS_DownloadHistory.mq5') (Join-Path $mql 'Scripts\Failure_To_Success\FTS_DownloadHistory.mq5')
    $preset="$reportName.set"
    $presetDir=Join-Path $mql 'Presets'
    New-Item -ItemType Directory -Path $presetDir -Force | Out-Null
    @("InpSymbols=$Symbol", "InpFrom=$($FromDate.ToString('yyyy.MM.dd'))", "InpTo=$($ToDate.ToString('yyyy.MM.dd'))",
      "InpDownloadTicks=$($DownloadTicks.IsPresent.ToString().ToLowerInvariant())", "InpReport=$reportName.csv") |
        Set-Content -LiteralPath (Join-Path $presetDir $preset) -Encoding Unicode
    Copy-Item -LiteralPath (Join-Path $presetDir $preset) -Destination (Join-Path $run 'parameters.set')
    $config=$common+@('[Charts]','MaxBars=1000000','[StartUp]','Script=Failure_To_Success\FTS_DownloadHistory',
       "ScriptParameters=$preset", "Symbol=$(($Symbol -split ',')[0])", "Period=$Period",'ShutdownTerminal=1')
} else {
    $expert='Failure_To_Success'
    if ($Mode -eq 'Backtest' -and $SmokeBars -gt 0) {
        $expert='Failure_To_Success\FTS_BacktestSmoke'
        Build-FTSFile (Join-Path $PSScriptRoot 'FTS_BacktestSmoke.mq5') (Join-Path $mql "Experts\$expert.mq5")
    }
    if ($Mode -eq 'Scenario') {
        $source=(Resolve-Path -LiteralPath (Join-Path $root $ScenarioPath)).Path
        if (-not $source.StartsWith((Join-Path $root 'Tests\Scenario\'),[StringComparison]::OrdinalIgnoreCase) -or
            [IO.Path]::GetExtension($source) -ne '.mq5') { throw 'ScenarioPath must point to a .mq5 inside Tests/Scenario.' }
        $name=[IO.Path]::GetFileNameWithoutExtension($source)
        Copy-Item -LiteralPath $source -Destination (Join-Path $run "$name.mq5")
        if (-not $ExpectedSubject.Count) {
            $ExpectedSubject=@([regex]::Matches((Get-Content -LiteralPath $source -Raw -Encoding UTF8),'CFTSTestAssert\s+\w+\s*\(\s*"([^"]+)"') | ForEach-Object { $_.Groups[1].Value } | Select-Object -Unique)
        }
        $expert="Failure_To_Success\Scenarios\$name"
        Build-FTSFile $source (Join-Path $mql "Experts\$expert.mq5")
    }
    if ($Mode -eq 'Test') {
        $source=(Resolve-Path -LiteralPath (Join-Path $root $TestPath)).Path
        if (-not $source.StartsWith((Join-Path $root 'Tests\'),[StringComparison]::OrdinalIgnoreCase) -or
            [IO.Path]::GetExtension($source) -ne '.mq5' -or $source -like '*_ExpectFail.mq5') {
            throw 'TestPath must be a runtime .mq5 suite inside Tests (not an ExpectFail compiler fixture).'
        }
        $body=Get-Content -LiteralPath $source -Raw -Encoding UTF8
        if (-not $ExpectedSubject.Count) {
            $ExpectedSubject=@([regex]::Matches($body,'CFTSTestAssert\s+\w+\s*\(\s*"([^"]+)"') | ForEach-Object { $_.Groups[1].Value } | Select-Object -Unique)
        }
        if ([regex]::Matches($body,'\bvoid\s+OnStart\s*\(').Count -ne 1 -or $body -match '\b(?:OnInit|OnTick|OnTimer|OnDeinit)\s*\(') {
            throw 'Test mode supports OnStart script suites only; use Scenario for EAs.'
        }
        # Scripts cannot run in Strategy Tester: retain a generated EA wrapper outside tracked source.
        $body=[regex]::Replace($body,'(?m)^\s*#property[^\r\n]*','')
        $body=[regex]::Replace($body,'\bvoid\s+OnStart\s*\(','void FTSRunTest(')
        $body+="`r`nint OnInit(){ if(!EventSetMillisecondTimer(200)) return(INIT_FAILED); return(INIT_SUCCEEDED); }`r`nvoid OnTimer(){ EventKillTimer(); FTSRunTest(); ExpertRemove(); }`r`nvoid OnTick(){} `r`nvoid OnDeinit(const int reason){} `r`n"
        $name='FTS_Auto_'+[IO.Path]::GetFileNameWithoutExtension($source)
        $wrapper=Join-Path $run "$name.mq5"
        $body | Set-Content -LiteralPath $wrapper -Encoding UTF8
        $expert="Failure_To_Success\Tests\$name"
        Build-FTSFile $wrapper (Join-Path $mql "Experts\$expert.mq5")
    }
    # Explicit settings prevent stale optimization/cloud/tester inputs from leaking into a run.
    $testerPresets=Join-Path $mql 'Profiles\Tester'
    New-Item -ItemType Directory -Path $testerPresets -Force | Out-Null
    $testerInputs=@('; Source defaults, with tester-local persistence for the production EA')
    if ($Mode -eq 'Backtest') { $testerInputs+=@('InpPersistenceUseCommonFiles=false','InpValidationUseCommonFiles=false') }
    if ($SmokeBars -gt 0 -and $Mode -eq 'Backtest') { $testerInputs+="InpSmokeBars=$SmokeBars" }
    $testerInputs+=$TesterInput
    Set-Content -LiteralPath (Join-Path $testerPresets "$reportName.set") -Value $testerInputs -Encoding Unicode
    Copy-Item -LiteralPath (Join-Path $testerPresets "$reportName.set") -Destination (Join-Path $run 'parameters.set')
    $config=$common+@('[Tester]',"Expert=$expert", "ExpertParameters=$reportName.set", "Symbol=$Symbol", "Period=$Period",
       "Model=$Model",'Optimization=0','ForwardMode=0','Visual=0', 'UseLocal=1','UseRemote=0','UseCloud=0',
       "FromDate=$($FromDate.ToString('yyyy.MM.dd'))", "ToDate=$($ToDate.ToString('yyyy.MM.dd'))",
       "Deposit=$($Deposit.ToString([Globalization.CultureInfo]::InvariantCulture))",'Currency=USD',"Leverage=1:$Leverage",
       "Report=FTS_Reports\$reportName.htm",'ReplaceReport=1','ShutdownTerminal=1')
}
$ini=Join-Path $run 'terminal.ini'
if ($Mode -in @('Scenario','Test') -and -not $ExpectedSubject.Count) { throw 'No literal test subject was found; specify -ExpectedSubject for this suite.' }
$config | Set-Content -LiteralPath $ini -Encoding Unicode
Write-Output "FTS_PREPARED mode=$Mode config=$ini"
@{ Mode=$Mode; Status='PREPARED'; Evidence=$run } | ConvertTo-Json | Set-Content -LiteralPath (Join-Path $run 'result.json') -Encoding UTF8
if ($PrepareOnly) { return }
Close-FTSTerminal -Device $device -RestartTerminal:$RestartTerminal

# Capture only log bytes added during this invocation, including newly created agent logs.
$agentRoot=Join-Path (Join-Path $env:APPDATA 'MetaQuotes\Tester') (Split-Path $device.DataPath -Leaf)
$logRoots=@((Join-Path $device.DataPath 'logs'),(Join-Path $device.DataPath 'MQL5\Logs'),
    (Join-Path $device.DataPath 'Tester'),$agentRoot)
function Get-FTSLogs {
    @($logRoots | Where-Object { Test-Path -LiteralPath $_ } | ForEach-Object {
        Get-ChildItem -LiteralPath $_ -Recurse -Filter '*.log' -File -ErrorAction SilentlyContinue
    })
}
$offsets=@{}
foreach ($file in (Get-FTSLogs)) { $offsets[$file.FullName]=$file.Length }
$launchStarted=Get-Date
$process=Start-Process -FilePath $device.TerminalPath -ArgumentList "/config:`"$ini`"" -WindowStyle Hidden -PassThru
@{ Mode=$Mode; Status='RUNNING'; ProcessId=$process.Id; Started=$launchStarted.ToString('o'); Evidence=$run } | ConvertTo-Json |
    Set-Content -LiteralPath (Join-Path $run 'result.json') -Encoding UTF8
$deadline=(Get-Date).AddSeconds($TimeoutSeconds)
while (-not $process.HasExited -and (Get-Date) -lt $deadline) { Start-Sleep -Seconds 2; $process.Refresh() }
$timedOut= -not $process.HasExited
$parts=@()
foreach ($file in (Get-FTSLogs)) {
    $offset=0
    if ($offsets.ContainsKey($file.FullName) -and $file.Length -ge $offsets[$file.FullName]) { $offset=$offsets[$file.FullName] }
    $stream=[IO.File]::Open($file.FullName,[IO.FileMode]::Open,[IO.FileAccess]::Read,[IO.FileShare]::ReadWrite)
    try {
        [void]$stream.Seek($offset,[IO.SeekOrigin]::Begin)
        $reader=New-Object IO.StreamReader($stream,[Text.Encoding]::Unicode,$true)
        try { $content=$reader.ReadToEnd() } finally { $reader.Dispose() }
    } finally { $stream.Dispose() }
    if ($content) { $parts+="FILE: $($file.FullName)`r`n$content" }
}
$journal=$parts -join "`r`n"
$journal | Set-Content -LiteralPath (Join-Path $run 'journal.log') -Encoding UTF8
if ($timedOut) {
    # The live tester can hold its CSVs exclusively. Preserve the timeout reason
    # and fresh journal instead of masking it with a failed runtime-file copy.
    throw "Timeout after $TimeoutSeconds seconds. MT5 was left running; inspect its progress and $run. No success was recorded."
}
# Agent sandboxes may be reset by the next test: retain current runtime CSVs now.
$agentRoot=Join-Path (Join-Path $env:APPDATA 'MetaQuotes\Tester') (Split-Path $device.DataPath -Leaf)
foreach ($agent in @(Get-ChildItem -LiteralPath $agentRoot -Directory -Filter 'Agent-*' -ErrorAction SilentlyContinue)) {
    foreach ($name in @('FTS_Runtime_Validation.csv','FTS_StrategyTester_Qualification.csv','FTS_TestResults.csv')) {
        $csvPath=Join-Path $agent.FullName "MQL5\Files\$name"
        if ((Test-Path -LiteralPath $csvPath) -and (Get-Item -LiteralPath $csvPath).LastWriteTime -ge $launchStarted) {
            $runtime=Join-Path $run "runtime\$($agent.Name)"
            New-Item -ItemType Directory -Path $runtime -Force | Out-Null
            Copy-Item -LiteralPath $csvPath -Destination $runtime
        }
    }
}
if ($Mode -eq 'History') {
    $csv=Join-Path $mql "Files\$reportName.csv"
    if (-not (Test-Path -LiteralPath $csv)) { throw "History script produced no report; inspect $run\journal.log" }
    Copy-Item -LiteralPath $csv -Destination (Join-Path $run 'history.csv')
    $rows=@(Import-Csv -LiteralPath $csv -Delimiter ';')
    Test-FTSHistoryResults -Rows $rows -Symbols $symbols -FromDate $FromDate -ToDate $ToDate -DownloadTicks:$DownloadTicks
} else {
    $report=@($reportDirs | ForEach-Object { Join-Path $_ "FTS_Reports\$reportName.htm" } | Where-Object { Test-Path -LiteralPath $_ })
    if ($report.Count -eq 0) { throw "Tester produced no HTML report; inspect $run\journal.log" }
    Copy-Item -LiteralPath $report[0] -Destination (Join-Path $run 'report.htm')
    Get-ChildItem -LiteralPath (Split-Path $report[0] -Parent) -Filter "$reportName*.png" -File |
        ForEach-Object { Copy-Item -LiteralPath $_.FullName -Destination $run }
    if ($journal -notmatch 'final balance') { throw "No completed tester balance in fresh logs; inspect $run\journal.log" }
    if ($Mode -eq 'Backtest' -and $journal -notmatch '\[Failure_To_Success\] EA initialized') {
        throw "Production EA did not initialize successfully; inspect $run\journal.log"
    }
    if ($Mode -eq 'Backtest' -and $SmokeBars -gt 0 -and $journal -notmatch 'FTS_SMOKE result=COMPLETE') {
        throw "Smoke run did not reach its closed-bar limit; inspect $run\journal.log"
    }
    if ($Mode -eq 'Backtest') {
        $qualification='FAIL'
        if ($journal -notmatch 'Strategy Tester qualification \| qualified=true' -or
            $journal -match 'Strategy Tester qualification \| qualified=false') {
            throw "Tester finished but the production EA failed runtime qualification; inspect $run\journal.log and runtime CSVs."
        }
        $qualification='PASS'
    }
    if ($Mode -in @('Scenario','Test')) {
        $results=@(Get-FTSAssertionResults -Journal $journal -ExpectedSubjects $ExpectedSubject)
        $results | Set-Content -LiteralPath (Join-Path $run 'assertions.txt') -Encoding UTF8
    }
}
[ordered]@{ Mode=$Mode; Status='PASS'; Symbol=$Symbol; FromDate=$FromDate.ToString('yyyy-MM-dd'); ToDate=$ToDate.ToString('yyyy-MM-dd');
    Model=$Model; SmokeBars=$SmokeBars; Qualification=$qualification; Server='HFMarketsGlobal-Demo'; Evidence=$run } | ConvertTo-Json |
    Set-Content -LiteralPath (Join-Path $run 'result.json') -Encoding UTF8
Write-Output "FTS_AUTOMATION mode=$Mode result=PASS evidence=$run"
} catch {
    if ($run -and (Test-Path -LiteralPath $run)) {
        [ordered]@{ Mode=$Mode; Status=$(if($timedOut){'TIMEOUT'}else{'FAIL'}); Qualification=$qualification; Reason=$_.Exception.Message; Evidence=$run } |
            ConvertTo-Json | Set-Content -LiteralPath (Join-Path $run 'result.json') -Encoding UTF8
    }
    throw
} finally {
    $automationLock.Dispose()
}
