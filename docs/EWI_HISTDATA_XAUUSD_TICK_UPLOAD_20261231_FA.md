# Single-File HistData XAUUSD Tick Upload Tool

## Files and folders

The PowerShell script and your HistData files do **not** need to be in the same folder.

- Save the script anywhere convenient. The example below assumes it is saved in your Windows Downloads folder.
- Keep your HistData folder wherever it is currently stored. Do not move or rename your data.
- When the script starts, it opens a folder picker. Select the parent folder that contains the year folders (for example, `2009`, `2010`, and so on). The script then finds `TickData` or `Tick Data` inside each year folder.

## One command to run

When the script is in Downloads, run:

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "$env:USERPROFILE\Downloads\Upload-HistData-XAUUSD-Ticks.ps1"
```

If you saved the script somewhere else, replace the path after `-File` with the actual script location. For example:

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "D:\Tools\Upload-HistData-XAUUSD-Ticks.ps1"
```

## What the script does

1. Opens a folder picker for the HistData parent folder.
2. Finds monthly files named `HISTDATA_COM_ASCII_XAUUSD_TYYYYMM` under `YEAR/TickData` or `YEAR/Tick Data`.
3. Checks for duplicate months, missing months, year/name mismatches, and files that exceed the GitHub per-asset size limit.
4. Reads ZIP content without modifying or extracting the original archive.
5. Checks timestamp, Bid, Ask, Volume, invalid rows, invalid prices, negative spreads, duplicate/out-of-order timestamps, and long gaps.
6. Calculates SHA-256 for every source archive and creates a CSV manifest plus a QA summary under `Documents\EWI_HistData_Reports`.
7. Requests one explicit confirmation: type `YES` to start uploading.
8. Creates or resumes the GitHub Release as a Draft, uploads the monthly files separately, and verifies each remote asset size and SHA-256 digest.

The PowerShell file contains English-only, ASCII console prompts and messages for compatibility with Windows PowerShell 5.1 terminals.

## Resume behavior

If the connection is interrupted, run the same command again. Assets whose size and SHA-256 digest already match GitHub are skipped. A same-name asset with different content is not overwritten.

## Data review and publication status

The Release remains Draft. Local archive and Tick-row QA is an initial structural check, not final market-data acceptance. The overlapping period with the HF dataset must still be compared separately. Redistribution permission for the HistData source must also be verified before any public publication.

The script never publishes the Release automatically.
