# Shared MT5 discovery. No credentials are read or stored by these helpers.
function Get-FTSDevice {
    param([string]$DataPath = '')
    if (-not $DataPath) {
        $candidates = @(Get-ChildItem (Join-Path $env:APPDATA 'MetaQuotes\Terminal') -Directory -ErrorAction SilentlyContinue |
            Where-Object { Test-Path (Join-Path $_.FullName 'origin.txt') })
        if ($candidates.Count -ne 1) { throw 'Specify -DataPath: expected exactly one MT5 data folder containing origin.txt.' }
        $DataPath = $candidates[0].FullName
    }
    $DataPath = (Resolve-Path -LiteralPath $DataPath -ErrorAction Stop).Path
    $install = (Get-Content -LiteralPath (Join-Path $DataPath 'origin.txt') -Raw).Trim()
    $terminal = Join-Path $install 'terminal64.exe'
    $editor = Join-Path $install 'MetaEditor64.exe'
    foreach ($file in @($terminal, $editor)) {
        if (-not (Test-Path -LiteralPath $file)) { throw "Missing MT5 executable: $file" }
    }
    [pscustomobject]@{ DataPath=$DataPath; InstallPath=$install; TerminalPath=$terminal; MetaEditorPath=$editor }
}

function Get-FTSTerminalProcess {
    param($Device)
    @(Get-Process terminal64 -ErrorAction SilentlyContinue | Where-Object { $_.Path -eq $Device.TerminalPath })
}

function Close-FTSTerminal {
    param($Device, [switch]$RestartTerminal)
    $running = @(Get-FTSTerminalProcess $Device)
    if ($running.Count -and -not $RestartTerminal) {
        throw 'MT5 is open. Close it first or use -RestartTerminal to request a graceful restart for automation.'
    }
    foreach ($process in $running) {
        if (-not $process.CloseMainWindow()) { throw 'MT5 could not be closed gracefully. Please close it manually and retry.' }
        if (-not $process.WaitForExit(30000)) { throw 'MT5 has not closed. Resolve any open dialogs and retry. No process was force-killed.' }
    }
}
