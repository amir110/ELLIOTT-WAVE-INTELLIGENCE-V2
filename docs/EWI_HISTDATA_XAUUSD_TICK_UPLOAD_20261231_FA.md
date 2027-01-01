# Single-Script HistData XAUUSD Monthly Tick Upload Tool

## Files and folders

The PowerShell script and your HistData files do **not** need to be in the same folder.

- Save the script anywhere convenient. The example below assumes it is saved in your Windows Downloads folder.
- Keep your HistData folder wherever it is currently stored. Do not move or rename your data.
- When the script starts, it opens a folder picker. Select the parent folder that contains the year folders (for example, `2009`, `2010`, and so on). Inside each year, the script finds the `TickData` or `Tick Data` folder and scans **all monthly archives** in it. You do not select an individual month or a single ZIP file.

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
2. Finds every monthly file named `HISTDATA_COM_ASCII_XAUUSD_TYYYYMM.zip` (or the same base name with another supported extension) under `YEAR/TickData` or `YEAR/Tick Data`. For example, it processes `2009/Tick Data/HISTDATA_COM_ASCII_XAUUSD_T200903.zip`, `...T200904.zip`, and each following month as separate files.
3. Derives the coverage range from the first and last monthly ZIP actually found. The earliest and latest calendar years may be partial: months before the first available file or after the last available file are not treated as missing. Gaps between the first and last available month inside either boundary year are reported; every fully enclosed calendar year is checked for all 12 months. Duplicate months, year/name mismatches, and files that exceed the GitHub per-asset size limit are also checked.
4. Reads ZIP content without modifying or extracting the original archive. When a ZIP contains the actual monthly tick CSV plus an optional same-stem `.txt` file, the CSV is always the tick-data source. The TXT is a gap report, not tick data; it is not parsed as ticks. Its presence and name are recorded in the manifest. The TXT report is optional, so an archive without it is valid. If multiple plausible CSV data members remain, the script stops with their names rather than guessing.
5. Checks timestamp, Bid, Ask, Volume, invalid rows, invalid prices, negative spreads, duplicate/out-of-order timestamps, and long gaps.
6. Calculates SHA-256 for every source archive and creates a CSV manifest plus a QA summary under `Documents\EWI_HistData_Reports`.
7. Opens a Windows confirmation dialog after the scan. Type `YES` in that dialog to authorize upload. The dialog is modal and waits for the explicit response; closing it or selecting Cancel keeps the reports and creates no Release.
8. Creates or resumes the GitHub Release as a Draft, uploads the monthly files separately, and verifies each remote asset size and SHA-256 digest.

The script looks up Drafts through the paginated Release list (not the published-only “Get a release by tag” endpoint). This matters because GitHub only returns published releases from the latter endpoint. When duplicate Drafts exist for the configured tag, the oldest Draft is the canonical upload target because `gh release upload <tag>` resolves the tag to that Draft. If a newer Draft contains assets while the oldest does not, the script stops rather than upload to one Draft and verify another. Multiple populated Drafts also stop for manual review.
After creating a new Draft, the script retries the Draft-aware listing for up to 30 seconds to handle GitHub's release-list visibility delay before it starts uploads.

### Reusing a completed scan

If a scan has already finished and the manifest and QA summary exist under `Documents\EWI_HistData_Reports`, do not parse the 603-million-plus Tick rows again. Run the same script with `-ResumeFromReports`:

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "$env:USERPROFILE\Downloads\Upload-HistData-XAUUSD-Ticks.ps1" -ResumeFromReports
```

Select the same parent HistData folder. The script checks the monthly inventory and recomputes each archive SHA-256 against the saved manifest, validates the saved summary, and then opens the typed confirmation dialog. It does not re-read or re-parse Tick rows. If any file or report differs from the completed scan, the script stops and asks for a fresh scan.

An overall `QA: WARN` does not itself trigger cancellation. The dialog displays the QA status and warning-file count; inspect the manifest and summary before authorizing upload if needed.

### Optional shutdown after a fully verified upload

Shutdown is **off by default**. To enable it while reusing the completed scan, add `-ShutdownOnNoResponse`:

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "$env:USERPROFILE\Downloads\Upload-HistData-XAUUSD-Ticks.ps1" -ResumeFromReports -ShutdownOnNoResponse
```

This option acts only after every monthly ZIP, the manifest and the QA summary have been uploaded and their remote sizes and SHA-256 digests have all passed final verification. A Windows dialog then displays a two-minute countdown:

- Select **Keep PC On** to cancel shutdown.
- Select **Shut Down Now** to request shutdown immediately.
- If no action is taken within 120 seconds, Windows shutdown is requested automatically.

The script does not use the force-close option. Open applications may still display their normal unsaved-work prompts and can prevent Windows from completing shutdown. Without `-ShutdownOnNoResponse`, the computer is left running as usual. This option cannot be combined with `-ScanOnly`.

The PowerShell file contains English-only, ASCII console prompts and messages for compatibility with Windows PowerShell 5.1 terminals.

## Monthly coverage rule

The script does not assume that the smallest or largest year contains all 12 months. For example, an initial year containing only March through December and a latest year containing only January through November are both valid boundaries. It checks month continuity within the observed span of each boundary year and requires January through December in calendar years fully between them. Missing months outside the discovered first/last file range are never reported. The summary field `MissingMonthsWithinYearCoverage` counts only missing months inside those checked spans.

## TXT gap reports

Some monthly ZIP archives also contain a `.txt` gap report, while others do not. This is expected. The script reads tick rows only from the monthly CSV and never attempts to parse the TXT as prices or timestamps. The manifest records `GapReportEntries` and `GapReportNames`; the summary records the total number of gap-report files found. A missing TXT report is not an error.

## Resume behavior

If the connection is interrupted, run the same command again. Assets whose size and SHA-256 digest already match GitHub are skipped. A same-name asset with different content is not overwritten.

An HTTP 408 message from `uploads.github.com` means the upload stream was idle long enough for the server to time it out; it does not by itself indicate a corrupt ZIP. After such a timeout, GitHub may briefly expose an incomplete asset with state `starter`, or that temporary record may disappear before cleanup. The runner deletes incomplete records by their REST asset ID, rechecks the Release, and retries only after confirming the incomplete record is gone. If GitHub continues to report a `starter` asset after the bounded cleanup attempts, the runner stops without starting a replacement upload. Previously verified monthly assets are retained.

## Data review and publication status

The Release remains Draft. Local archive and Tick-row QA is an initial structural check, not final market-data acceptance. The overlapping period with the HF dataset must still be compared separately. Redistribution permission for the HistData source must also be verified before any public publication.

The script never publishes the Release automatically.
