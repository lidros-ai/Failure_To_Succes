function Get-FTSAssertionResults {
    param([string]$Journal, [string[]]$ExpectedSubjects)
    if (-not $ExpectedSubjects.Count) { throw 'No expected test subjects were specified.' }
    $lines=@([regex]::Matches($Journal,'FTS_TEST_RESULT[^\r\n]+') | ForEach-Object Value | Select-Object -Unique)
    if (-not $lines.Count) { throw 'No fresh test assertion summaries were recorded.' }
    $seen=@()
    foreach ($line in $lines) {
        $match=[regex]::Match($line,'^FTS_TEST_RESULT subject=(\S+) result=(PASS|FAIL) pass=(\d+) fail=(\d+) total=(\d+)\s*$')
        if (-not $match.Success) { throw "Malformed test summary: $line" }
        $subject=$match.Groups[1].Value
        $passes=[long]$match.Groups[3].Value
        $failures=[long]$match.Groups[4].Value
        $total=[long]$match.Groups[5].Value
        if ($match.Groups[2].Value -ne 'PASS' -or $failures -ne 0 -or $total -le 0 -or $passes+$failures -ne $total) {
            throw "Failed, empty, or inconsistent test summary: $line"
        }
        $seen+=$subject
    }
    foreach ($subject in $ExpectedSubjects) {
        if ($subject -notin $seen) { throw "Missing result for expected subject: $subject" }
    }
    $lines
}

function Test-FTSHistoryResults {
    param([object[]]$Rows, [string[]]$Symbols, [datetime]$FromDate, [datetime]$ToDate, [switch]$DownloadTicks)
    $summary=@($Rows | Where-Object kind -eq 'SUMMARY')
    if ($summary.Count -ne 1 -or $summary[0].status -ne 'PASS' -or $summary[0].count -ne '0') {
        throw 'History summary is missing, failed, duplicated, or inconsistent.'
    }
    if (@($Rows | Where-Object status -ne 'PASS').Count) { throw 'History contains a failed data request.' }
    $account=@($Rows | Where-Object kind -eq 'ACCOUNT')
    if ($account.Count -ne 1 -or $account[0].detail -ne 'HFMarketsGlobal-Demo') { throw 'History broker account proof is missing.' }
    foreach ($symbol in $Symbols) {
        if (@($Rows | Where-Object { $_.kind -eq 'SPEC' -and $_.symbol -eq $symbol }).Count -ne 1) { throw "Missing/duplicate symbol specifications: $symbol" }
        foreach ($frame in @('PERIOD_M1','PERIOD_M5','PERIOD_M15','PERIOD_H1','PERIOD_H4','PERIOD_D1','PERIOD_W1','PERIOD_MN1')) {
            $bars=@($Rows | Where-Object { $_.kind -eq 'BARS' -and $_.symbol -eq $symbol -and $_.timeframe -eq $frame })
            if ($bars.Count -ne 1 -or $bars[0].count -notmatch '^\d+$' -or [long]$bars[0].count -le 0) { throw "Missing/empty/duplicate bars: $symbol $frame" }
        }
        if ($DownloadTicks) {
            for ($day=$FromDate.Date; $day -lt $ToDate.Date; $day=$day.AddDays(1)) {
                $first=$day.ToString('yyyy.MM.dd')
                $last=$day.AddDays(1).ToString('yyyy.MM.dd')
                $ticks=@($Rows | Where-Object { $_.kind -eq 'TICKS' -and $_.symbol -eq $symbol -and $_.first -eq $first -and $_.last -eq $last })
                if ($ticks.Count -ne 1 -or $ticks[0].count -notmatch '^\d+$') { throw "Missing/invalid/duplicate tick request: $symbol $first" }
            }
        }
    }
}
