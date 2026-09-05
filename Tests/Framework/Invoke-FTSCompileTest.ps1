<#
.SYNOPSIS
  FTS compile-test harness (Program 2, Phase 02).

.DESCRIPTION
  Non-interactive wrapper around MetaEditor64.exe that compiles a single .mq5 target, parses its
  (UTF-16) log, and reports a machine-parseable PASS/FAIL verdict plus the raw error/warning lines.
  This is the harness every later program's own compile verification should call, rather than each
  program inventing its own MetaEditor CLI invocation independently.

.PARAMETER TargetPath
  Absolute path to the .mq5 file to compile.

.PARAMETER MetaEditorPath
  Path to MetaEditor64.exe. Defaults to the standard install location used throughout this project.

.PARAMETER EvidenceDir
  Directory to copy the retained compile log into (Phase 11 evidence retention). Optional.

.OUTPUTS
  Writes one line to stdout in the form:
    FTS_COMPILE_TEST target=<path> result=PASS|FAIL errors=<n> warnings=<n> elapsed_ms=<n> log=<path>
  Exit code 0 on PASS (0 errors), 1 on FAIL (1+ errors) or if the log could not be produced/parsed.

.EXAMPLE
  ./Invoke-FTSCompileTest.ps1 -TargetPath "C:\...\Tests\Unit\Program02\FTS_Test_Assert_Smoke.mq5"
#>
param(
   [Parameter(Mandatory = $true)]
   [string]$TargetPath,

   [string]$MetaEditorPath = "C:\Program Files\MetaTrader 5\MetaEditor64.exe",

   [string]$EvidenceDir = ""
)

$ErrorActionPreference = "Stop"

if (-not (Test-Path $TargetPath)) {
   Write-Output "FTS_COMPILE_TEST target=$TargetPath result=FAIL errors=-1 warnings=-1 elapsed_ms=0 log=NONE reason=target_not_found"
   exit 1
}

$logPath = [System.IO.Path]::ChangeExtension($TargetPath, ".log")
if (Test-Path $logPath) {
   Remove-Item $logPath -Force
}

$sw = [System.Diagnostics.Stopwatch]::StartNew()
$proc = Start-Process -FilePath $MetaEditorPath `
   -ArgumentList @("/compile:`"$TargetPath`"", "/log:`"$logPath`"") `
   -Wait -PassThru -NoNewWindow
$sw.Stop()

if (-not (Test-Path $logPath)) {
   Write-Output "FTS_COMPILE_TEST target=$TargetPath result=FAIL errors=-1 warnings=-1 elapsed_ms=$($sw.ElapsedMilliseconds) log=NONE reason=log_not_produced exit_code=$($proc.ExitCode)"
   exit 1
}

# MetaEditor CLI logs are UTF-16 (little-endian) regardless of exit code; exit code alone is not a
# reliable pass/fail signal (a non-zero exit has been observed on genuinely clean 0-error/0-warning
# compiles) -- the log content is the only trustworthy evidence source.
$logLines = Get-Content -Path $logPath -Encoding Unicode

$errorLines   = $logLines | Select-String -Pattern ": error"
$warningLines = $logLines | Select-String -Pattern ": warning"
$resultLine   = $logLines | Select-String -Pattern "^Result"

$errorCount   = $errorLines.Count
$warningCount = $warningLines.Count

$result = if ($errorCount -eq 0) { "PASS" } else { "FAIL" }

if ($EvidenceDir -ne "") {
   if (-not (Test-Path $EvidenceDir)) {
      New-Item -ItemType Directory -Path $EvidenceDir -Force | Out-Null
   }
   $stamp = Get-Date -Format "yyyyMMdd-HHmmss"
   $destName = "$stamp-$([System.IO.Path]::GetFileNameWithoutExtension($TargetPath)).log"
   Copy-Item -Path $logPath -Destination (Join-Path $EvidenceDir $destName) -Force
}

Write-Output "FTS_COMPILE_TEST target=$TargetPath result=$result errors=$errorCount warnings=$warningCount elapsed_ms=$($sw.ElapsedMilliseconds) log=$logPath"

if ($errorCount -gt 0) {
   Write-Output "--- errors ---"
   $errorLines | ForEach-Object { Write-Output $_.Line }
}
if ($warningCount -gt 0) {
   Write-Output "--- warnings ---"
   $warningLines | ForEach-Object { Write-Output $_.Line }
}
if ($resultLine) {
   Write-Output "--- result line ---"
   $resultLine | ForEach-Object { Write-Output $_.Line }
}

if ($errorCount -gt 0) { exit 1 } else { exit 0 }
