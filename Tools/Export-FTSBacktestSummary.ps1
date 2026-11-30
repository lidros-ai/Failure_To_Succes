[CmdletBinding()]
param([Parameter(Mandatory=$true)][string]$RunPath)
$ErrorActionPreference='Stop'
$run=(Resolve-Path -LiteralPath $RunPath).Path
$record=Get-Content -LiteralPath (Join-Path $run 'result.json') -Raw | ConvertFrom-Json
if($record.Mode -ne 'Backtest') { throw 'Expected a Backtest run.' }
$html=Get-Content -LiteralPath (Join-Path $run 'report.htm') -Raw
$journal=Get-Content -LiteralPath (Join-Path $run 'journal.log') -Raw
function Read-Metric([string]$label) {
    $pattern=[regex]::Escape($label)+'</td>\s*<td[^>]*>(.*?)</td>'
    $match=[regex]::Match($html,$pattern,[Text.RegularExpressions.RegexOptions]::Singleline)
    if(-not $match.Success) { throw "Missing report metric: $label" }
    [Net.WebUtility]::HtmlDecode(($match.Groups[1].Value -replace '<[^>]+>','')).Trim()
}
$qualification=[regex]::Matches($journal,'Strategy Tester qualification \| qualified=(true|false) score=([\d.]+) passed=(\d+) required=(\d+) ticks=(\d+) bars=(\d+) timers=(\d+) transactions=(\d+) routing_failures=(\d+)')
if(!$qualification.Count) { throw 'No completed production qualification.' }
$q=$qualification[$qualification.Count-1]
$tradeCount=[int]((Read-Metric 'Total Trades:') -replace '\s','')
$orders=@()
$orderSection=[regex]::Match($html,'<b>Orders</b>(.*?)<b>Deals</b>',[Text.RegularExpressions.RegexOptions]::Singleline)
if($orderSection.Success) {
    $orders=@(foreach($row in [regex]::Matches($orderSection.Groups[1].Value,'<tr\b[^>]*>(.*?)</tr>',[Text.RegularExpressions.RegexOptions]::Singleline)) {
        $cells=@([regex]::Matches($row.Groups[1].Value,'<td\b[^>]*>(.*?)</td>',[Text.RegularExpressions.RegexOptions]::Singleline) | ForEach-Object {
            [Net.WebUtility]::HtmlDecode(($_.Groups[1].Value -replace '<[^>]+>','')).Trim()
        })
        if($cells.Count -ne 11 -or $cells[0] -notmatch '^\d{4}\.\d{2}\.\d{2} ') { continue }
        $opened=[datetime]::ParseExact($cells[0],'yyyy.MM.dd HH:mm:ss',[Globalization.CultureInfo]::InvariantCulture)
        $closed=[datetime]::ParseExact($cells[8],'yyyy.MM.dd HH:mm:ss',[Globalization.CultureInfo]::InvariantCulture)
        [pscustomobject]@{ Opened=$cells[0]; Ticket=$cells[1]; Symbol=$cells[2]; Type=$cells[3]; Volume=$cells[4];
            Price=$cells[5]; StopLoss=$cells[6]; TakeProfit=$cells[7]; Resolved=$cells[8]; State=$cells[9];
            Comment=$cells[10]; RestingMinutes=[math]::Round(($closed-$opened).TotalMinutes,2) }
    })
}
if($orders.Count) { $orders | Export-Csv -LiteralPath (Join-Path $run 'orders.csv') -NoTypeInformation }
$pending=@($orders | Where-Object Type -match 'limit|stop')
$endCancellations=@([regex]::Matches($journal,'order canceled due end of test \[#(\d+)') | ForEach-Object { $_.Groups[1].Value } | Select-Object -Unique)
$seen=New-Object 'Collections.Generic.HashSet[string]'
$rejections=@(foreach($match in [regex]::Matches($journal,'Confirmation rejection \| id=(\d+) cycle=(\d+) generation=(\d+) symbol=(\S+) timeframe=(\S+) score=([\d.]+) actionable=false reason=(\S+) hard_veto=(true|false) \| ([^\r\n]+)')) {
    $key=($match.Groups[1..9].Value -join '|')
    if($seen.Add($key)) {
        [pscustomobject]@{ ConfirmationId=$match.Groups[1].Value; Cycle=$match.Groups[2].Value;
            Generation=$match.Groups[3].Value; Symbol=$match.Groups[4].Value; Timeframe=$match.Groups[5].Value;
            Score=$match.Groups[6].Value; Reason=$match.Groups[7].Value; HardVeto=$match.Groups[8].Value; Message=$match.Groups[9].Value }
    }
})
if($rejections.Count) {
    $rejections | Export-Csv -LiteralPath (Join-Path $run 'rejections.csv') -NoTypeInformation
    $rejections | Group-Object Reason | Sort-Object Count -Descending |
        Select-Object @{n='Reason';e={$_.Name}},Count |
        Export-Csv -LiteralPath (Join-Path $run 'rejection-reasons.csv') -NoTypeInformation
}
$summary=[ordered]@{ Run=$run; LauncherStatus=$record.Status; Qualified=($q.Groups[1].Value -eq 'true');
    QualificationScore=$q.Groups[2].Value; PassedCriteria=[int]$q.Groups[3].Value; RequiredCriteria=[int]$q.Groups[4].Value;
    Ticks=[long]$q.Groups[5].Value; Bars=[long]$q.Groups[6].Value; Timers=[long]$q.Groups[7].Value;
    Transactions=[long]$q.Groups[8].Value; RoutingFailures=[long]$q.Groups[9].Value;
    HistoryQuality=(Read-Metric 'History Quality:'); Trades=$tradeCount; NetProfit=(Read-Metric 'Total Net Profit:');
    PendingOrders=$pending.Count; PendingOrdersCancelledAtTestEnd=$endCancellations.Count;
    MaximumPendingRestingMinutes=$(if($pending.Count){($pending | Measure-Object RestingMinutes -Maximum).Maximum}else{$null});
    EquityDrawdown=(Read-Metric 'Equity Drawdown Maximal:');
    ProfitFactor=$(if($tradeCount){Read-Metric 'Profit Factor:'}else{$null});
    UniqueRejectionRecords=$rejections.Count;
    RejectedDecisions=@($rejections | Select-Object ConfirmationId,Cycle,Symbol,Timeframe -Unique).Count;
    Limitation=$(if(!$tradeCount){'No filled trades: profitability, drawdown under exposure and execution costs cannot be assessed.'}else{'Historical results require separate-period validation and sufficient trade coverage.'}) }
$summary | ConvertTo-Json | Set-Content -LiteralPath (Join-Path $run 'metrics.json') -Encoding UTF8
$summary | ConvertTo-Json
