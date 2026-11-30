function Get-FTSTextHash {
    param([string]$Text)
    $algorithm=[Security.Cryptography.SHA256]::Create()
    try { ([BitConverter]::ToString($algorithm.ComputeHash([Text.Encoding]::UTF8.GetBytes($Text)))).Replace('-','') }
    finally { $algorithm.Dispose() }
}

function Get-FTSDependencyKey {
    param([string]$Root, [string]$MetaEditorPath)
    $files=@(Get-Item -LiteralPath (Join-Path $Root 'Failure_To_Success.mq5'))
    foreach ($directory in Get-ChildItem -LiteralPath $Root -Directory) {
        if ($directory.Name -notin @('.git','.local','docs','Documentation')) {
            # Scenario EAs can include other .mq5 fixtures as well as headers.
            $files+=@(Get-ChildItem -LiteralPath $directory.FullName -Recurse -File |
                      Where-Object { $_.Extension -in @('.mqh','.mq5') })
        }
    }
    $entries=@($files | Sort-Object FullName | ForEach-Object { "$($_.FullName.Substring($Root.Length))=$((Get-FileHash -LiteralPath $_.FullName).Hash)" })
    $entries+="compiler=$((Get-FileHash -LiteralPath $MetaEditorPath).Hash)"
    Get-FTSTextHash ($entries -join "`n")
}

function Invoke-FTSBuild {
    param(
        [string]$SourcePath, [string]$TargetPath, [string]$MetaEditorPath,
        [string]$DependencyKey, [string]$CacheDirectory, [string]$EvidenceDirectory,
        [string]$CompileHarness, [switch]$Rebuild
    )
    New-Item -ItemType Directory -Path $CacheDirectory,(Split-Path $TargetPath -Parent) -Force | Out-Null
    $sourceHash=(Get-FileHash -LiteralPath $SourcePath).Hash
    $key=Get-FTSTextHash "$sourceHash|$DependencyKey"
    $manifest=Join-Path $CacheDirectory ((Get-FTSTextHash ([IO.Path]::GetFullPath($TargetPath).ToLowerInvariant()))+'.json')
    $binary=[IO.Path]::ChangeExtension($TargetPath,'.ex5')
    $record=$null
    if (Test-Path -LiteralPath $manifest) {
        try { $record=Get-Content -LiteralPath $manifest -Raw | ConvertFrom-Json } catch { $record=$null }
    }
    $cached=$false
    if (-not $Rebuild -and $record -and $record.State -eq 'PASS' -and $record.Key -eq $key -and
        (Test-Path -LiteralPath $TargetPath) -and (Test-Path -LiteralPath $binary)) {
        $cached=(Get-FileHash -LiteralPath $TargetPath).Hash -eq $sourceHash -and
                (Get-FileHash -LiteralPath $binary).Hash -eq $record.BinaryHash
    }
    if (-not $cached) {
        # Invalidate before copying/compiling. An old .ex5 can never prove this build succeeded.
        $record=[ordered]@{ State='BUILDING'; Key=$key; Target=$TargetPath; BinaryHash='' }
        $record | ConvertTo-Json | Set-Content -LiteralPath $manifest -Encoding UTF8
        try {
            if ([IO.Path]::GetFullPath($SourcePath) -ne [IO.Path]::GetFullPath($TargetPath)) {
                Copy-Item -LiteralPath $SourcePath -Destination $TargetPath
            }
            & $CompileHarness -TargetPath $TargetPath -MetaEditorPath $MetaEditorPath -EvidenceDir $EvidenceDirectory
            if ($LASTEXITCODE -ne 0) { throw "Compile failed: $TargetPath" }
            if (-not (Test-Path -LiteralPath $binary)) { throw "Compiler produced no binary: $binary" }
            $record.State='PASS'
            $record.BinaryHash=(Get-FileHash -LiteralPath $binary).Hash
            $record | ConvertTo-Json | Set-Content -LiteralPath $manifest -Encoding UTF8
        } catch {
            $record.State='FAIL'
            $record | ConvertTo-Json | Set-Content -LiteralPath $manifest -Encoding UTF8
            throw
        }
    }
    Write-Output "FTS_DEPLOY source=$SourcePath binary=$binary cached=$cached sha256=$($record.BinaryHash)"
}
