# Device setup

Configured on 2026-10-25.

For automatic path discovery, deployment, HFM history requests, and tester runs, see [AUTOMATION.md](AUTOMATION.md). The automation command handles the root-file synchronization described below.

- MT5 installation: `C:\Users\pcc\AppData\Roaming\MetaTrader 5`
- MT5 data folder: `C:\Users\pcc\AppData\Roaming\MetaQuotes\Terminal\C9BB210B2ED31CB70AB66FA91EA182B8`
- Source workspace: `C:\Users\pcc\OneDrive\Documentos\Failure_To_Succes`

`MQL5\Include\Failure_To_Success` in the data folder is a directory junction to this workspace. Included modules therefore use the current workspace sources.

The root `Failure_To_Success.mq5` is copied into `MQL5\Experts`. After editing the root file, copy it there again before compiling. Included `.mqh` files need no copying.

To rebuild from PowerShell in the workspace:

```powershell
$ftsData = 'C:\Users\pcc\AppData\Roaming\MetaQuotes\Terminal\C9BB210B2ED31CB70AB66FA91EA182B8\MQL5'
Copy-Item -LiteralPath '.\Failure_To_Success.mq5' -Destination "$ftsData\Experts\Failure_To_Success.mq5"
.\Tests\Framework\Invoke-FTSCompileTest.ps1 -TargetPath "$ftsData\Experts\Failure_To_Success.mq5" -MetaEditorPath 'C:\Users\pcc\AppData\Roaming\MetaTrader 5\MetaEditor64.exe'
```

Check MetaEditor's final result for both errors and warnings. Compilation does not verify runtime behavior or trading performance.

In MT5, refresh Navigator > Expert Advisors to find `Failure_To_Success`. Use Strategy Tester or a demo account for initial runtime checks. Device setup does not attach the EA to a chart or enable algorithmic trading.
