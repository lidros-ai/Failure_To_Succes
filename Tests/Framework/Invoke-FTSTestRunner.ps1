<#
.SYNOPSIS
  FTS test discovery/execution runner (Program 2, Phase 06).

.DESCRIPTION
  Discovers every test file under Tests/Unit, Tests/Integration, Tests/Scenario, and Tests/Regression,
  compile-verifies each via Invoke-FTSCompileTest.ps1 (Phase 02), and prints an aggregate pass/fail
  report in a machine-parseable format.

  Architecture note (recorded here because it shaped this file's design, not assumed away): MQL5 has
  no reflection and no way for one running script to dynamically load and execute another compiled
  .ex5 file. There is therefore no way to build a single MQL5 program that "discovers and runs" other
  tests from inside the terminal. Discovery and aggregation happen at the file-system level instead
  (this PowerShell script); actual per-file compile verification reuses Phase 02's harness; actual
  runtime execution (attaching a script to a chart, or driving an Expert Advisor through the Strategy
  Tester) is Phase 09's scope and is layered on top of this runner's discovery list, not duplicated
  inside it.

.PARAMETER Category
  Restrict discovery to one category: Unit, Integration, Scenario, Regression, or All (default).

.PARAMETER EvidenceDir
  Directory to retain compile logs in (Phase 11). Optional.

.OUTPUTS
  One FTS_COMPILE_TEST line per discovered file (from Phase 02's harness), followed by:
    FTS_TEST_RUN_SUMMARY discovered=<n> compiled_pass=<n> compiled_fail=<n>
  Exit code 0 if every discovered file compiled clean, 1 otherwise.
#>
param(
   [ValidateSet("Unit", "Integration", "Scenario", "Regression", "All")]
   [string]$Category = "All",

   [string]$EvidenceDir = "",

   [string]$MetaEditorPath = ""
)

$ErrorActionPreference = "Stop"

$scriptRoot = Split-Path -Parent $MyInvocation.MyCommand.Path
$testsRoot  = Split-Path -Parent $scriptRoot
$compileHarness = Join-Path $scriptRoot "Invoke-FTSCompileTest.ps1"

$categories = if ($Category -eq "All") { @("Unit", "Integration", "Scenario", "Regression") } else { @($Category) }

$targets = @()
foreach ($cat in $categories) {
   $dir = Join-Path $testsRoot $cat
   if (Test-Path $dir) {
      $targets += Get-ChildItem -Path $dir -Recurse -Filter "*.mq5" -File
   }
}

Write-Output "FTS_TEST_RUN_DISCOVERY categories=$($categories -join ',') discovered=$($targets.Count)"

$compiledPass = 0
$compiledFail = 0

foreach ($target in $targets) {
   # Files named *_ExpectFail.mq5 are permanent regression fixtures for compile-time-catchable defects
   # (see Tests/Regression/FTS_Regression_Registry.md) -- their whole purpose is to fail to compile.
   # A successful run of the suite means these fail and everything else passes; invert the verdict
   # for them so the aggregate compiled_pass/compiled_fail counts reflect "did the suite behave as
   # expected", not "did every file produce a clean compile".
   $expectFail = $target.BaseName -like "*_ExpectFail"

   $args = @{ TargetPath = $target.FullName }
   if ($MetaEditorPath) { $args['MetaEditorPath'] = $MetaEditorPath }
   if ($EvidenceDir -ne "") { $args["EvidenceDir"] = $EvidenceDir }
   $compileOutput = @(& $compileHarness @args)
   $actualPass = ($LASTEXITCODE -eq 0)
   $compileOutput | Write-Output

   # Missing compiler/logs must never satisfy an expected syntax-error fixture.
   $confirmedError = @($compileOutput | Where-Object { $_ -match 'FTS_COMPILE_TEST .* result=FAIL errors=[1-9]\d* ' -and $_ -match ' complete=True$' }).Count -gt 0
   $expectedOutcomeMet = if ($expectFail) { -not $actualPass -and $confirmedError } else { $actualPass }

   if ($expectFail) {
      Write-Output "FTS_COMPILE_TEST_EXPECTATION target=$($target.Name) expect=FAIL actual=$(if($actualPass){'PASS'}else{'FAIL'}) expectation_met=$expectedOutcomeMet"
   }

   if ($expectedOutcomeMet) { $compiledPass++ } else { $compiledFail++ }
}

Write-Output "FTS_TEST_RUN_SUMMARY discovered=$($targets.Count) compiled_pass=$compiledPass compiled_fail=$compiledFail"

if ($compiledFail -gt 0) { exit 1 } else { exit 0 }
