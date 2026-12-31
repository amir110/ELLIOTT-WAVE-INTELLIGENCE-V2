# Single-script Windows PowerShell runner; scans and processes every monthly archive.
[CmdletBinding()]
param(
    [string]$RootPath,
    [string]$Repository = 'amir110/ELLIOTT-WAVE-INTELLIGENCE-V2',
    [string]$ReleaseTag = 'histdata-xauusd-ticks-source-v1',
    [string]$ReportDirectory = (Join-Path $env:USERPROFILE 'Documents\EWI_HistData_Reports'),
    [ValidateRange(1,10)][int]$RetryCount = 3,
    [switch]$ScanOnly,
    [switch]$NoPause
)
$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
$MaxAssetBytes = [int64]2147483648
$ManifestName = 'HISTDATA_XAUUSD_TICK_MANIFEST_v1.csv'
$SummaryName = 'HISTDATA_XAUUSD_TICK_QA_SUMMARY_v1.txt'
$DateFormats = @('yyyyMMdd HHmmssfff','yyyyMMdd HHmmssff','yyyyMMdd HHmmss','yyyyMMddHHmmssfff')

function Invoke-Gh {
    param([string[]]$Arguments, [switch]$AllowFailure)
    $out = & gh @Arguments 2>&1
    $code = $LASTEXITCODE
    $msg = ($out | ForEach-Object { $_.ToString() }) -join [Environment]::NewLine
    if (($code -ne 0) -and (-not $AllowFailure)) { throw "GitHub CLI failed ($code): $msg" }
    [pscustomobject]@{ ExitCode=$code; Text=$msg }
}
function Select-DataRoot {
    Add-Type -AssemblyName System.Windows.Forms
    $dialog = New-Object System.Windows.Forms.FolderBrowserDialog
    $dialog.Description = 'Select the main HistData folder. It must contain year folders such as 2009, 2010, and so on.'
    $dialog.ShowNewFolderButton = $false
    if ($dialog.ShowDialog() -ne [System.Windows.Forms.DialogResult]::OK) { throw 'Folder selection was cancelled.' }
    $dialog.SelectedPath
}
function Resolve-DataRoot([string]$Path) {
    if ([string]::IsNullOrWhiteSpace($Path)) { $Path = Select-DataRoot }
    if (-not (Test-Path -LiteralPath $Path -PathType Container)) { throw "Folder not found: $Path" }
    $resolved = (Resolve-Path -LiteralPath $Path).Path
    if ((Split-Path -Leaf $resolved) -match '^\d{4}$') { $resolved = Split-Path -Parent $resolved }
    $years = @(Get-ChildItem -LiteralPath $resolved -Directory | Where-Object { $_.Name -match '^\d{4}$' })
    if ($years.Count -eq 0) { throw 'The selected folder must directly contain year folders such as 2009 and 2010.' }
    $resolved
}
function Ensure-GitHubAccess {
    if (-not (Get-Command gh -ErrorAction SilentlyContinue)) {
        $winget = Get-Command winget -ErrorAction SilentlyContinue
        if (-not $winget) {
            Start-Process 'https://cli.github.com/'
            throw 'Install GitHub CLI from the opened page, then run this script again.'
        }
        if ((Read-Host 'Type INSTALL to install GitHub CLI automatically with winget') -cne 'INSTALL') { throw 'GitHub CLI installation was not approved.' }
        & winget install --id GitHub.cli -e --source winget --accept-package-agreements --accept-source-agreements
        if ($LASTEXITCODE -ne 0) { throw 'GitHub CLI installation failed.' }
        foreach ($dir in @((Join-Path $env:ProgramFiles 'GitHub CLI'),(Join-Path $env:LOCALAPPDATA 'Programs\GitHub CLI'))) {
            if (Test-Path (Join-Path $dir 'gh.exe')) { $env:PATH = "$dir;$env:PATH" }
        }
        if (-not (Get-Command gh -ErrorAction SilentlyContinue)) { throw 'GitHub CLI was installed. Close PowerShell and run this script again.' }
    }
    $auth = Invoke-Gh @('auth','status','--hostname','github.com') -AllowFailure
    if ($auth.ExitCode -ne 0) {
        Write-Host 'GitHub sign-in will open in your browser. Do not share your password or token in chat.' -ForegroundColor Yellow
        & gh auth login --hostname github.com --web --git-protocol https --scopes repo
        if ($LASTEXITCODE -ne 0) { throw 'GitHub sign-in did not complete.' }
    }
    $push = Invoke-Gh @('api',"repos/$Repository",'--jq','.permissions.push') -AllowFailure
    if (($push.ExitCode -ne 0) -or ($push.Text.Trim() -ne 'true')) {
        $null = Invoke-Gh @('auth','refresh','--hostname','github.com','--scopes','repo') -AllowFailure
        $push = Invoke-Gh @('api',"repos/$Repository",'--jq','.permissions.push') -AllowFailure
    }
    if (($push.ExitCode -ne 0) -or ($push.Text.Trim() -ne 'true')) { throw "The current GitHub account does not have write access to repository $Repository." }
}
function Read-TickStream {
    param([System.IO.Stream]$Stream, [string]$SourceName)
    $m = [ordered]@{
        PhysicalLines=[int64]0; HeaderLines=[int64]0; ParsedTicks=[int64]0
        MalformedRows=[int64]0; BadPriceRows=[int64]0; InvalidVolumeRows=[int64]0; NegativeSpreadRows=[int64]0
        DuplicateTimestamps=[int64]0; OutOfOrderTimestamps=[int64]0
        GapsOver5Minutes=[int64]0; GapsOver1Hour=[int64]0; GapsOver24Hours=[int64]0
        MaxGapSeconds=[double]0; FirstLocal=''; LastLocal=''; FirstUTC=''; LastUTC=''
    }
    $reader = [System.IO.StreamReader]::new($Stream,[System.Text.Encoding]::ASCII,$true,65536,$true)
    $previous = $null; $first = $null; $last = $null
    try {
        while ($null -ne ($line = $reader.ReadLine())) {
            $m.PhysicalLines++
            $line = $line.Trim()
            if ([string]::IsNullOrWhiteSpace($line)) { continue }
            if ($line.StartsWith('#')) { $m.HeaderLines++; continue }
            if (($m.PhysicalLines -eq 1) -and ($line -match '(?i)datetime|timestamp|date|time|bid|ask|volume')) { $m.HeaderLines++; continue }
            $fields = $line.Split(',')
            if ($fields.Count -lt 4) { $m.MalformedRows++; continue }
            $stamp = $fields[0].Trim().Trim('"')
            $dateMatch = [regex]::Match($stamp,'^(?<date>\d{8})\s*(?<clock>\d{6})(?<fraction>\d{1,3})?$')
            $dt = [datetime]::MinValue
            $ok = $false
            if ($dateMatch.Success) {
                $fraction = $dateMatch.Groups['fraction'].Value
                if ([string]::IsNullOrEmpty($fraction)) {
                    $canonicalStamp = $dateMatch.Groups['date'].Value + ' ' + $dateMatch.Groups['clock'].Value
                    $dateFormat = 'yyyyMMdd HHmmss'
                } else {
                    $canonicalStamp = $dateMatch.Groups['date'].Value + ' ' + $dateMatch.Groups['clock'].Value + '.' + $fraction.PadRight(3,'0')
                    $dateFormat = 'yyyyMMdd HHmmss.fff'
                }
                $ok = [datetime]::TryParseExact($canonicalStamp,$dateFormat,[Globalization.CultureInfo]::InvariantCulture,[Globalization.DateTimeStyles]::None,[ref]$dt)
            }
            if (-not $ok) { $m.MalformedRows++; continue }
            $bid=0.0; $ask=0.0; $volume=0.0
            $bOK=[double]::TryParse($fields[1].Trim().Trim('"'),[Globalization.NumberStyles]::Float,[Globalization.CultureInfo]::InvariantCulture,[ref]$bid)
            $aOK=[double]::TryParse($fields[2].Trim().Trim('"'),[Globalization.NumberStyles]::Float,[Globalization.CultureInfo]::InvariantCulture,[ref]$ask)
            $vOK=[double]::TryParse($fields[3].Trim().Trim('"'),[Globalization.NumberStyles]::Float,[Globalization.CultureInfo]::InvariantCulture,[ref]$volume)
            if (-not ($bOK -and $aOK -and $vOK)) { $m.MalformedRows++; $m.InvalidVolumeRows++; continue }
            if ([double]::IsNaN($volume) -or [double]::IsInfinity($volume) -or $volume -lt 0) { $m.InvalidVolumeRows++ }
            $m.ParsedTicks++
            if ([double]::IsNaN($bid) -or [double]::IsInfinity($bid) -or [double]::IsNaN($ask) -or [double]::IsInfinity($ask) -or $bid -le 0 -or $ask -le 0) { $m.BadPriceRows++ }
            if ($ask -lt $bid) { $m.NegativeSpreadRows++ }
            if ($null -eq $first) { $first=$dt }
            if ($null -ne $previous) {
                $gap=($dt-$previous).TotalSeconds
                if ($gap -eq 0) { $m.DuplicateTimestamps++ }
                elseif ($gap -lt 0) { $m.OutOfOrderTimestamps++ }
                else {
                    if ($gap -gt $m.MaxGapSeconds) { $m.MaxGapSeconds=$gap }
                    if ($gap -gt 300) { $m.GapsOver5Minutes++ }
                    if ($gap -gt 3600) { $m.GapsOver1Hour++ }
                    if ($gap -gt 86400) { $m.GapsOver24Hours++ }
                }
            }
            $previous=$dt; $last=$dt
        }
    } finally { $reader.Dispose() }
    if ($m.ParsedTicks -eq 0) { throw "No readable tick rows were found in $SourceName." }
    $m.FirstLocal=$first.ToString('yyyy-MM-dd HH:mm:ss.fff',[Globalization.CultureInfo]::InvariantCulture)
    $m.LastLocal=$last.ToString('yyyy-MM-dd HH:mm:ss.fff',[Globalization.CultureInfo]::InvariantCulture)
    # HistData timestamps are fixed EST (UTC-5), without daylight-saving adjustment.
    $m.FirstUTC=$first.AddHours(5).ToString('yyyy-MM-dd HH:mm:ss.fff',[Globalization.CultureInfo]::InvariantCulture)+'Z'
    $m.LastUTC=$last.AddHours(5).ToString('yyyy-MM-dd HH:mm:ss.fff',[Globalization.CultureInfo]::InvariantCulture)+'Z'
    [pscustomobject]$m
}
function Test-HistDataMonth([string]$Path) {
    Add-Type -AssemblyName System.IO.Compression
    Add-Type -AssemblyName System.IO.Compression.FileSystem
    $probe=[IO.File]::OpenRead($Path)
    $magic=New-Object byte[] 4
    $n=$probe.Read($magic,0,4)
    $probe.Dispose()
    $isZip=($n -ge 4 -and $magic[0] -eq 0x50 -and $magic[1] -eq 0x4B)
    $archive=$null

    if ($isZip) {
        $archive=[IO.Compression.ZipFile]::OpenRead($Path)
        $entries=@($archive.Entries | Where-Object {
            $_.Length -gt 0 -and $_.FullName -notmatch '(^|/)(__MACOSX|\.DS_Store)(/|$)'
        })

        # HistData ZIPs may include a README/TXT companion beside the real CSV.
        # Prefer a canonical monthly XAUUSD member, then one CSV, then one
        # non-document TXT. README and other documentation are never tick data.
        $canonical=@($entries | Where-Object {
            $_.Name -match '(?i)^(DAT_ASCII_XAUUSD_T_?\d{6}|HISTDATA_COM_ASCII_XAUUSD_T\d{6})(\.(csv|txt))?$'
        })
        $csv=@($entries | Where-Object { $_.Name -match '(?i)\.csv$' })
        $text=@($entries | Where-Object {
            ($_.Name -match '(?i)\.txt$') -and
            ($_.Name -notmatch '(?i)^(readme|license|licence|notice|info|about|manifest)([-_. ]|$)')
        })

        if ($canonical.Count -eq 1) {
            $entry=$canonical[0]
        } elseif ($canonical.Count -gt 1) {
            $archive.Dispose()
            $names=($canonical | ForEach-Object { $_.FullName }) -join ', '
            throw "Archive $([IO.Path]::GetFileName($Path)) has multiple canonical XAUUSD data members: $names"
        } elseif ($csv.Count -eq 1) {
            $entry=$csv[0]
        } elseif ($csv.Count -gt 1) {
            $archive.Dispose()
            $names=($csv | ForEach-Object { $_.FullName }) -join ', '
            throw "Archive $([IO.Path]::GetFileName($Path)) contains multiple CSV candidates and cannot be disambiguated: $names"
        } elseif ($text.Count -eq 1) {
            $entry=$text[0]
        } elseif ($text.Count -gt 1) {
            $archive.Dispose()
            $names=($text | ForEach-Object { $_.FullName }) -join ', '
            throw "Archive $([IO.Path]::GetFileName($Path)) contains multiple TXT data candidates: $names"
        } elseif ($entries.Count -eq 1) {
            $entry=$entries[0]
        } else {
            $archive.Dispose()
            $names=($entries | ForEach-Object { $_.FullName }) -join ', '
            throw "Archive $([IO.Path]::GetFileName($Path)) does not have one identifiable XAUUSD tick-data member. Entries: $names"
        }

        $stream=$entry.Open()
        $archiveEntries=$archive.Entries.Count
        $dataEntry=$entry.FullName
        $uncompressedBytes=[int64]$entry.Length
        $archiveType='ZIP'
    } else {
        $stream=[IO.File]::OpenRead($Path)
        $archiveEntries=1
        $dataEntry=[IO.Path]::GetFileName($Path)
        $uncompressedBytes=(Get-Item -LiteralPath $Path).Length
        $archiveType='PLAIN_TEXT'
    }

    try {
        $metrics=Read-TickStream -Stream $stream -SourceName $dataEntry
    } finally {
        $stream.Dispose()
        if ($null -ne $archive) { $archive.Dispose() }
    }

    $status='PASS'
    if ($metrics.MalformedRows -gt 0 -or $metrics.BadPriceRows -gt 0 -or $metrics.InvalidVolumeRows -gt 0 -or $metrics.NegativeSpreadRows -gt 0 -or $metrics.OutOfOrderTimestamps -gt 0) {
        $status='WARN'
    }
    [pscustomobject]@{
        ArchiveType=$archiveType
        ArchiveEntries=$archiveEntries
        DataEntry=$dataEntry
        UncompressedBytes=$uncompressedBytes
        Metrics=$metrics
        QAStatus=$status
    }
}
function Get-Sha256([string]$Path) { (Get-FileHash -LiteralPath $Path -Algorithm SHA256).Hash.ToLowerInvariant() }
function Get-RemoteAssets([int64]$ReleaseId) {
    $jq='.[] | [.name, (.size|tostring), (.digest // ""), (.state // "")] | @tsv'
    $result=Invoke-Gh @('api',"repos/$Repository/releases/$ReleaseId/assets?per_page=100",'--paginate','--jq',$jq)
    $map=@{}
    foreach ($line in ($result.Text -split '\r\n|\n|\r')) {
        if ([string]::IsNullOrWhiteSpace($line)) { continue }
        $c=[regex]::Split($line,[string][char]9,4)
        if ($c.Count -ne 4) { throw "Could not parse GitHub asset metadata: $line" }
        $map[$c[0]]=[pscustomobject]@{ Name=$c[0]; Size=[int64]$c[1]; Digest=$c[2]; State=$c[3] }
    }
    $map
}
function Get-OrCreateDraftRelease {
    $endpoint="repos/$Repository/releases/tags/$ReleaseTag"
    $check=Invoke-Gh @('api',$endpoint) -AllowFailure
    if ($check.ExitCode -eq 0) { $release=$check.Text | ConvertFrom-Json }
    elseif ($check.Text -match 'HTTP 404|Not Found') {
        $notes='DRAFT - NOT PUBLISHED. Original HistData XAUUSD monthly tick archives. Local archive readability, tick-row structure, price sanity checks and SHA-256 are recorded in the manifest. HF overlap comparison and redistribution-permission review are pending. Do not publish before both are accepted.'
        $null=Invoke-Gh @('release','create',$ReleaseTag,'--draft','--title','HistData XAUUSD Tick Archives (QA Pending)','--notes',$notes,'--repo',$Repository)
        $check=Invoke-Gh @('api',$endpoint); $release=$check.Text | ConvertFrom-Json
    } else { throw "Could not inspect the GitHub Release: $($check.Text)" }
    if (-not $release.draft) { throw "Release with tag $ReleaseTag is already published. Stopping to avoid modifying a public Release." }
    $release
}
function Upload-OneAsset([string]$Path,[int64]$ReleaseId) {
    $name=[IO.Path]::GetFileName($Path); $bytes=(Get-Item -LiteralPath $Path).Length
    if ($bytes -ge $MaxAssetBytes) { throw "$name must be smaller than 2 GiB." }
    $sha=Get-Sha256 $Path
    for ($attempt=1;$attempt -le $RetryCount;$attempt++) {
        $assets=Get-RemoteAssets $ReleaseId
        if ($assets.ContainsKey($name)) {
            $a=$assets[$name]
            if ($a.State -eq 'uploaded' -and $a.Size -eq $bytes -and $a.Digest -eq "sha256:$sha") { Write-Host "Previously verified; skipping: $name" -ForegroundColor DarkGreen; return }
            if ($a.State -eq 'starter') {
                $null=Invoke-Gh @('release','delete-asset',$ReleaseTag,$name,'--yes','--repo',$Repository)
                Start-Sleep -Seconds 2; continue
            }
            throw "An asset named $name already exists with a different size or SHA-256. It will not be overwritten."
        }
        Write-Host "Uploading $name (attempt $attempt of $RetryCount)"
        $upload=Invoke-Gh @('release','upload',$ReleaseTag,$Path,'--repo',$Repository) -AllowFailure
        if ($upload.ExitCode -ne 0) { Write-Warning $upload.Text; Start-Sleep -Seconds ([Math]::Min(20,4*$attempt)); continue }
        for ($poll=0;$poll -lt 15;$poll++) {
            Start-Sleep -Seconds 2
            $assets=Get-RemoteAssets $ReleaseId
            if ($assets.ContainsKey($name)) {
                $a=$assets[$name]
                if ($a.State -eq 'uploaded' -and $a.Size -eq $bytes -and $a.Digest -eq "sha256:$sha") { Write-Host "SHA-256 verified: $name" -ForegroundColor Green; return }
                if ($a.State -eq 'uploaded' -and ($a.Size -ne $bytes -or $a.Digest -ne "sha256:$sha")) { throw "GitHub hash verification failed for $name." }
            }
        }
        Write-Warning "Upload verification did not complete in this attempt: $name"
    }
    throw "Upload failed for $name. Run this same script again; previously verified assets will not be uploaded again."
}

$exitCode=0
try {
    if ($PSVersionTable.PSVersion.Major -lt 5) { throw 'Windows PowerShell 5.1 or later is required.' }
    Write-Host '=== HistData XAUUSD - Integrated Scan, QA and Upload ===' -ForegroundColor Cyan
    $root=Resolve-DataRoot $RootPath
    New-Item -ItemType Directory -Path $ReportDirectory -Force | Out-Null
    $report=(Resolve-Path -LiteralPath $ReportDirectory).Path
    $yearDirs=@(Get-ChildItem -LiteralPath $root -Directory | Where-Object { $_.Name -match '^\d{4}$' })
    $rows=New-Object System.Collections.Generic.List[object]
    foreach ($yearDir in $yearDirs) {
        $tickDirs=@(Get-ChildItem -LiteralPath $yearDir.FullName -Directory | Where-Object { ($_.Name -replace '\s','') -ieq 'TickData' })
        foreach ($tickDir in $tickDirs) {
            foreach ($file in (Get-ChildItem -LiteralPath $tickDir.FullName -File -Recurse)) {
                $match=[regex]::Match($file.Name,'^HISTDATA_COM_ASCII_XAUUSD_T(?<Ym>\d{6})(?:\.[A-Za-z0-9]{1,10})?$')
                if (-not $match.Success) { continue }
                $ym=$match.Groups['Ym'].Value; $yy=[int]$ym.Substring(0,4); $mm=[int]$ym.Substring(4,2)
                if ($mm -lt 1 -or $mm -gt 12) { throw "Invalid month in file name: $($file.Name)" }
                if ($yy -ne [int]$yearDir.Name) { throw "File year does not match its year folder: $($file.FullName)" }
                if ($file.Length -ge $MaxAssetBytes) { throw "$($file.Name) must be smaller than 2 GiB." }
                $prefix=$root.TrimEnd([char[]]@('\','/'))+[IO.Path]::DirectorySeparatorChar
                $relative=$file.FullName.Substring($prefix.Length).Replace('\','/')
                $rows.Add([pscustomobject]@{ YearMonth=$ym; RelativePath=$relative; AssetName=$file.Name; FullName=$file.FullName; Bytes=[int64]$file.Length })
            }
        }
    }
    if ($rows.Count -eq 0) { throw 'No monthly files matching HISTDATA_COM_ASCII_XAUUSD_TYYYYMM were found.' }
    if (@($rows | Group-Object YearMonth | Where-Object { $_.Count -gt 1 }).Count -gt 0) { throw 'More than one file was found for at least one month.' }
    if (@($rows | Group-Object AssetName | Where-Object { $_.Count -gt 1 }).Count -gt 0) { throw 'Duplicate Release asset names were found.' }
    $rows=@($rows | Sort-Object YearMonth)
    if ($rows.Count+2 -gt 1000) { throw 'The number of assets exceeds the 1,000-asset limit for one Release.' }

    $present=@{}; foreach ($r in $rows) { $present[$r.YearMonth]=$true }
    $missing=New-Object System.Collections.Generic.List[string]
    $firstYear=[int]$rows[0].YearMonth.Substring(0,4)
    $lastYear=[int]$rows[$rows.Count-1].YearMonth.Substring(0,4)

    # The first and last calendar years may be partial. Check only the observed
    # month span inside each boundary year; require all 12 months only for years
    # fully enclosed by the available data range.
    for ($year=$firstYear; $year -le $lastYear; $year++) {
        $yearRows=@($rows | Where-Object { [int]$_.YearMonth.Substring(0,4) -eq $year })
        if ($yearRows.Count -eq 0) {
            $startMonth=1; $endMonth=12
        } elseif ($year -eq $firstYear -or $year -eq $lastYear) {
            $startMonth=[int]$yearRows[0].YearMonth.Substring(4,2)
            $endMonth=[int]$yearRows[$yearRows.Count-1].YearMonth.Substring(4,2)
        } else {
            $startMonth=1; $endMonth=12
        }
        for ($month=$startMonth; $month -le $endMonth; $month++) {
            $key=('{0:D4}{1:D2}' -f $year,$month)
            if (-not $present.ContainsKey($key)) { $missing.Add($key) }
        }
    }

    Write-Host "Data folder: $root"
    Write-Host "Monthly files: $($rows.Count) | range: $($rows[0].YearMonth) to $($rows[$rows.Count-1].YearMonth)"
    Write-Host 'Reading monthly archives and validating tick rows. This may take some time.' -ForegroundColor Yellow

    $manifestRows=New-Object System.Collections.Generic.List[object]
    $totalBytes=[int64]0; $totalTicks=[int64]0; $totalMalformed=[int64]0; $totalBadPrices=[int64]0; $totalInvalidVolume=[int64]0
    $totalNegativeSpread=[int64]0; $totalDuplicates=[int64]0; $totalOutOfOrder=[int64]0; $warnFiles=0
    foreach ($r in $rows) {
        Write-Host "Checking $($r.YearMonth) ..." -NoNewline
        $qa=Test-HistDataMonth -Path $r.FullName; $m=$qa.Metrics; $sha=Get-Sha256 $r.FullName
        $status=$qa.QAStatus
        if ($status -ne 'PASS') { $warnFiles++ }
        $totalBytes+=$r.Bytes; $totalTicks+=$m.ParsedTicks; $totalMalformed+=$m.MalformedRows
        $totalBadPrices+=$m.BadPriceRows; $totalInvalidVolume+=$m.InvalidVolumeRows; $totalNegativeSpread+=$m.NegativeSpreadRows
        $totalDuplicates+=$m.DuplicateTimestamps; $totalOutOfOrder+=$m.OutOfOrderTimestamps
        $manifestRows.Add([pscustomobject]@{
            YearMonth=$r.YearMonth; RelativePath=$r.RelativePath; AssetName=$r.AssetName; Bytes=$r.Bytes; SHA256=$sha
            ArchiveType=$qa.ArchiveType; ArchiveEntries=$qa.ArchiveEntries; DataEntry=$qa.DataEntry; UncompressedBytes=$qa.UncompressedBytes
            PhysicalLines=$m.PhysicalLines; HeaderLines=$m.HeaderLines; ParsedTicks=$m.ParsedTicks
            MalformedRows=$m.MalformedRows; BadPriceRows=$m.BadPriceRows; InvalidVolumeRows=$m.InvalidVolumeRows; NegativeSpreadRows=$m.NegativeSpreadRows
            DuplicateTimestamps=$m.DuplicateTimestamps; OutOfOrderTimestamps=$m.OutOfOrderTimestamps
            GapsOver5Minutes=$m.GapsOver5Minutes; GapsOver1Hour=$m.GapsOver1Hour; GapsOver24Hours=$m.GapsOver24Hours
            MaxGapSeconds=[math]::Round($m.MaxGapSeconds,3); FirstLocal_EST=$m.FirstLocal; LastLocal_EST=$m.LastLocal
            FirstUTC=$m.FirstUTC; LastUTC=$m.LastUTC; QAStatus=$status
        })
        Write-Host " $status | ticks=$($m.ParsedTicks) | sha256=$sha"
    }

    $overallQA=if ($warnFiles -gt 0 -or $missing.Count -gt 0) {'WARN'} else {'PASS'}
    $manifestPath=Join-Path $report $ManifestName; $summaryPath=Join-Path $report $SummaryName
    $manifestRows | Export-Csv -LiteralPath $manifestPath -NoTypeInformation -Encoding UTF8
    $summaryLines=@(
        'HistData XAUUSD Tick inventory and local QA'
        "Repository: $Repository"; "ReleaseTag: $ReleaseTag"; 'Status: DRAFT ONLY / NOT PUBLISHED'
        "OverallQA: $overallQA"; "FirstMonth: $($rows[0].YearMonth)"; "LastMonth: $($rows[$rows.Count-1].YearMonth)"
        "MonthlyFiles: $($rows.Count)"; "TotalArchiveBytes: $totalBytes"; "ParsedTicks: $totalTicks"
        "FilesWithWarnings: $warnFiles"; "MissingMonthsWithinYearCoverage: $($missing.Count)"
        "MalformedRows: $totalMalformed"; "BadPriceRows: $totalBadPrices"; "InvalidVolumeRows: $totalInvalidVolume"; "AskBelowBidRows: $totalNegativeSpread"
        "DuplicateTimestamps: $totalDuplicates"; "OutOfOrderTimestamps: $totalOutOfOrder"
        'Time conversion: HistData fixed EST (UTC-5), no DST; UTC = source time + 5 hours.'
        'Duplicates are counted, not removed; gaps are reported, not filled; tick volume is not consolidated FX market volume.'
        'HF overlap comparison: PENDING.'; 'Redistribution permission: NOT VERIFIED. Do not publish.'
        'Original source files are not modified, renamed, extracted in place, recompressed or merged.'
    )
    if ($missing.Count -gt 0) { $summaryLines+=('MissingYYYYMM: '+($missing -join ',')) }
    [IO.File]::WriteAllLines($summaryPath,$summaryLines,[Text.UTF8Encoding]::new($false))

    Write-Host ''
    Write-Host "QA: $overallQA | Files: $($rows.Count) | Ticks: $totalTicks | Files with warnings: $warnFiles | Missing months: $($missing.Count)" -ForegroundColor Cyan
    Write-Host "Manifest: $manifestPath"; Write-Host "Summary: $summaryPath"
    if ($missing.Count -gt 0) { Write-Warning ('Missing months inside covered year spans: '+($missing -join ', ')) }

    if ($ScanOnly) {
        Write-Host 'ScanOnly: validation and reports are complete. No Release was created and nothing was uploaded.'
    } else {
        Write-Host 'The Release will be created as a Draft only. It will not be published.'
        if ((Read-Host 'Type YES exactly to continue with the upload') -cne 'YES') {
            Write-Host 'Upload cancelled. Local reports have been kept.'
        } else {
            Ensure-GitHubAccess
            $release=Get-OrCreateDraftRelease
            Write-Host "Draft Release: $($release.html_url)" -ForegroundColor Cyan
            $uploadList=New-Object System.Collections.Generic.List[string]
            foreach ($r in $rows) { $uploadList.Add($r.FullName) }
            $uploadList.Add($manifestPath); $uploadList.Add($summaryPath)
            $i=0
            foreach ($path in $uploadList) { $i++; Write-Host "[$i/$($uploadList.Count)]"; Upload-OneAsset -Path $path -ReleaseId ([int64]$release.id) }
            $remote=Get-RemoteAssets ([int64]$release.id)
            foreach ($path in $uploadList) {
                $name=[IO.Path]::GetFileName($path); $size=(Get-Item -LiteralPath $path).Length; $hash=Get-Sha256 $path
                if (-not $remote.ContainsKey($name)) { throw "Final Release asset was not found: $name" }
                $a=$remote[$name]
                if ($a.State -ne 'uploaded' -or $a.Size -ne $size -or $a.Digest -ne "sha256:$hash") { throw "Final size/SHA-256 verification failed for $name" }
            }
            Write-Host 'All assets match the sizes and SHA-256 digests reported by GitHub.' -ForegroundColor Green
            Write-Host 'The Release remains a Draft. HF overlap comparison and redistribution permission review are still pending.'
            Write-Host $release.html_url
        }
    }
}
catch {
    $exitCode=1
    Write-Host "ERROR: $($_.Exception.Message)" -ForegroundColor Red
    Write-Host 'If the upload is interrupted, run this same script again. Previously verified assets will not be uploaded again.'
}
finally {
    if (-not $NoPause) { Write-Host ''; Read-Host 'Press Enter to close this window' }
}
if ($exitCode -ne 0) { exit 1 }

        })
        if ($canonical.Count -eq 1) {
            $data=$canonical
        } else {
            $csv=@($entries | Where-Object { $_.Name -match '(?i)\.csv
        $dataEntry=$entry.FullName; $uncompressedBytes=[int64]$entry.Length; $archiveType='ZIP'
    } else {
        $stream=[IO.File]::OpenRead($Path); $archiveEntries=1
        $dataEntry=[IO.Path]::GetFileName($Path); $uncompressedBytes=(Get-Item -LiteralPath $Path).Length; $archiveType='PLAIN_TEXT'
    }
    try { $metrics=Read-TickStream -Stream $stream -SourceName $dataEntry }
    finally { $stream.Dispose(); if ($null -ne $archive) { $archive.Dispose() } }
    $status='PASS'
    if ($metrics.MalformedRows -gt 0 -or $metrics.BadPriceRows -gt 0 -or $metrics.InvalidVolumeRows -gt 0 -or $metrics.NegativeSpreadRows -gt 0 -or $metrics.OutOfOrderTimestamps -gt 0) { $status='WARN' }
    [pscustomobject]@{ ArchiveType=$archiveType; ArchiveEntries=$archiveEntries; DataEntry=$dataEntry; UncompressedBytes=$uncompressedBytes; Metrics=$metrics; QAStatus=$status }
}
function Get-Sha256([string]$Path) { (Get-FileHash -LiteralPath $Path -Algorithm SHA256).Hash.ToLowerInvariant() }
function Get-RemoteAssets([int64]$ReleaseId) {
    $jq='.[] | [.name, (.size|tostring), (.digest // ""), (.state // "")] | @tsv'
    $result=Invoke-Gh @('api',"repos/$Repository/releases/$ReleaseId/assets?per_page=100",'--paginate','--jq',$jq)
    $map=@{}
    foreach ($line in ($result.Text -split '\r\n|\n|\r')) {
        if ([string]::IsNullOrWhiteSpace($line)) { continue }
        $c=[regex]::Split($line,[string][char]9,4)
        if ($c.Count -ne 4) { throw "Could not parse GitHub asset metadata: $line" }
        $map[$c[0]]=[pscustomobject]@{ Name=$c[0]; Size=[int64]$c[1]; Digest=$c[2]; State=$c[3] }
    }
    $map
}
function Get-OrCreateDraftRelease {
    $endpoint="repos/$Repository/releases/tags/$ReleaseTag"
    $check=Invoke-Gh @('api',$endpoint) -AllowFailure
    if ($check.ExitCode -eq 0) { $release=$check.Text | ConvertFrom-Json }
    elseif ($check.Text -match 'HTTP 404|Not Found') {
        $notes='DRAFT - NOT PUBLISHED. Original HistData XAUUSD monthly tick archives. Local archive readability, tick-row structure, price sanity checks and SHA-256 are recorded in the manifest. HF overlap comparison and redistribution-permission review are pending. Do not publish before both are accepted.'
        $null=Invoke-Gh @('release','create',$ReleaseTag,'--draft','--title','HistData XAUUSD Tick Archives (QA Pending)','--notes',$notes,'--repo',$Repository)
        $check=Invoke-Gh @('api',$endpoint); $release=$check.Text | ConvertFrom-Json
    } else { throw "Could not inspect the GitHub Release: $($check.Text)" }
    if (-not $release.draft) { throw "Release with tag $ReleaseTag is already published. Stopping to avoid modifying a public Release." }
    $release
}
function Upload-OneAsset([string]$Path,[int64]$ReleaseId) {
    $name=[IO.Path]::GetFileName($Path); $bytes=(Get-Item -LiteralPath $Path).Length
    if ($bytes -ge $MaxAssetBytes) { throw "$name must be smaller than 2 GiB." }
    $sha=Get-Sha256 $Path
    for ($attempt=1;$attempt -le $RetryCount;$attempt++) {
        $assets=Get-RemoteAssets $ReleaseId
        if ($assets.ContainsKey($name)) {
            $a=$assets[$name]
            if ($a.State -eq 'uploaded' -and $a.Size -eq $bytes -and $a.Digest -eq "sha256:$sha") { Write-Host "Previously verified; skipping: $name" -ForegroundColor DarkGreen; return }
            if ($a.State -eq 'starter') {
                $null=Invoke-Gh @('release','delete-asset',$ReleaseTag,$name,'--yes','--repo',$Repository)
                Start-Sleep -Seconds 2; continue
            }
            throw "An asset named $name already exists with a different size or SHA-256. It will not be overwritten."
        }
        Write-Host "Uploading $name (attempt $attempt of $RetryCount)"
        $upload=Invoke-Gh @('release','upload',$ReleaseTag,$Path,'--repo',$Repository) -AllowFailure
        if ($upload.ExitCode -ne 0) { Write-Warning $upload.Text; Start-Sleep -Seconds ([Math]::Min(20,4*$attempt)); continue }
        for ($poll=0;$poll -lt 15;$poll++) {
            Start-Sleep -Seconds 2
            $assets=Get-RemoteAssets $ReleaseId
            if ($assets.ContainsKey($name)) {
                $a=$assets[$name]
                if ($a.State -eq 'uploaded' -and $a.Size -eq $bytes -and $a.Digest -eq "sha256:$sha") { Write-Host "SHA-256 verified: $name" -ForegroundColor Green; return }
                if ($a.State -eq 'uploaded' -and ($a.Size -ne $bytes -or $a.Digest -ne "sha256:$sha")) { throw "GitHub hash verification failed for $name." }
            }
        }
        Write-Warning "Upload verification did not complete in this attempt: $name"
    }
    throw "Upload failed for $name. Run this same script again; previously verified assets will not be uploaded again."
}

$exitCode=0
try {
    if ($PSVersionTable.PSVersion.Major -lt 5) { throw 'Windows PowerShell 5.1 or later is required.' }
    Write-Host '=== HistData XAUUSD - Integrated Scan, QA and Upload ===' -ForegroundColor Cyan
    $root=Resolve-DataRoot $RootPath
    New-Item -ItemType Directory -Path $ReportDirectory -Force | Out-Null
    $report=(Resolve-Path -LiteralPath $ReportDirectory).Path
    $yearDirs=@(Get-ChildItem -LiteralPath $root -Directory | Where-Object { $_.Name -match '^\d{4}$' })
    $rows=New-Object System.Collections.Generic.List[object]
    foreach ($yearDir in $yearDirs) {
        $tickDirs=@(Get-ChildItem -LiteralPath $yearDir.FullName -Directory | Where-Object { ($_.Name -replace '\s','') -ieq 'TickData' })
        foreach ($tickDir in $tickDirs) {
            foreach ($file in (Get-ChildItem -LiteralPath $tickDir.FullName -File -Recurse)) {
                $match=[regex]::Match($file.Name,'^HISTDATA_COM_ASCII_XAUUSD_T(?<Ym>\d{6})(?:\.[A-Za-z0-9]{1,10})?$')
                if (-not $match.Success) { continue }
                $ym=$match.Groups['Ym'].Value; $yy=[int]$ym.Substring(0,4); $mm=[int]$ym.Substring(4,2)
                if ($mm -lt 1 -or $mm -gt 12) { throw "Invalid month in file name: $($file.Name)" }
                if ($yy -ne [int]$yearDir.Name) { throw "File year does not match its year folder: $($file.FullName)" }
                if ($file.Length -ge $MaxAssetBytes) { throw "$($file.Name) must be smaller than 2 GiB." }
                $prefix=$root.TrimEnd([char[]]@('\','/'))+[IO.Path]::DirectorySeparatorChar
                $relative=$file.FullName.Substring($prefix.Length).Replace('\','/')
                $rows.Add([pscustomobject]@{ YearMonth=$ym; RelativePath=$relative; AssetName=$file.Name; FullName=$file.FullName; Bytes=[int64]$file.Length })
            }
        }
    }
    if ($rows.Count -eq 0) { throw 'No monthly files matching HISTDATA_COM_ASCII_XAUUSD_TYYYYMM were found.' }
    if (@($rows | Group-Object YearMonth | Where-Object { $_.Count -gt 1 }).Count -gt 0) { throw 'More than one file was found for at least one month.' }
    if (@($rows | Group-Object AssetName | Where-Object { $_.Count -gt 1 }).Count -gt 0) { throw 'Duplicate Release asset names were found.' }
    $rows=@($rows | Sort-Object YearMonth)
    if ($rows.Count+2 -gt 1000) { throw 'The number of assets exceeds the 1,000-asset limit for one Release.' }

    $present=@{}; foreach ($r in $rows) { $present[$r.YearMonth]=$true }
    $missing=New-Object System.Collections.Generic.List[string]
    $firstYear=[int]$rows[0].YearMonth.Substring(0,4)
    $lastYear=[int]$rows[$rows.Count-1].YearMonth.Substring(0,4)

    # The first and last calendar years may be partial. Check only the observed
    # month span inside each boundary year; require all 12 months only for years
    # fully enclosed by the available data range.
    for ($year=$firstYear; $year -le $lastYear; $year++) {
        $yearRows=@($rows | Where-Object { [int]$_.YearMonth.Substring(0,4) -eq $year })
        if ($yearRows.Count -eq 0) {
            $startMonth=1; $endMonth=12
        } elseif ($year -eq $firstYear -or $year -eq $lastYear) {
            $startMonth=[int]$yearRows[0].YearMonth.Substring(4,2)
            $endMonth=[int]$yearRows[$yearRows.Count-1].YearMonth.Substring(4,2)
        } else {
            $startMonth=1; $endMonth=12
        }
        for ($month=$startMonth; $month -le $endMonth; $month++) {
            $key=('{0:D4}{1:D2}' -f $year,$month)
            if (-not $present.ContainsKey($key)) { $missing.Add($key) }
        }
    }

    Write-Host "Data folder: $root"
    Write-Host "Monthly files: $($rows.Count) | range: $($rows[0].YearMonth) to $($rows[$rows.Count-1].YearMonth)"
    Write-Host 'Reading monthly archives and validating tick rows. This may take some time.' -ForegroundColor Yellow

    $manifestRows=New-Object System.Collections.Generic.List[object]
    $totalBytes=[int64]0; $totalTicks=[int64]0; $totalMalformed=[int64]0; $totalBadPrices=[int64]0; $totalInvalidVolume=[int64]0
    $totalNegativeSpread=[int64]0; $totalDuplicates=[int64]0; $totalOutOfOrder=[int64]0; $warnFiles=0
    foreach ($r in $rows) {
        Write-Host "Checking $($r.YearMonth) ..." -NoNewline
        $qa=Test-HistDataMonth -Path $r.FullName; $m=$qa.Metrics; $sha=Get-Sha256 $r.FullName
        $status=$qa.QAStatus
        if ($status -ne 'PASS') { $warnFiles++ }
        $totalBytes+=$r.Bytes; $totalTicks+=$m.ParsedTicks; $totalMalformed+=$m.MalformedRows
        $totalBadPrices+=$m.BadPriceRows; $totalInvalidVolume+=$m.InvalidVolumeRows; $totalNegativeSpread+=$m.NegativeSpreadRows
        $totalDuplicates+=$m.DuplicateTimestamps; $totalOutOfOrder+=$m.OutOfOrderTimestamps
        $manifestRows.Add([pscustomobject]@{
            YearMonth=$r.YearMonth; RelativePath=$r.RelativePath; AssetName=$r.AssetName; Bytes=$r.Bytes; SHA256=$sha
            ArchiveType=$qa.ArchiveType; ArchiveEntries=$qa.ArchiveEntries; DataEntry=$qa.DataEntry; UncompressedBytes=$qa.UncompressedBytes
            PhysicalLines=$m.PhysicalLines; HeaderLines=$m.HeaderLines; ParsedTicks=$m.ParsedTicks
            MalformedRows=$m.MalformedRows; BadPriceRows=$m.BadPriceRows; InvalidVolumeRows=$m.InvalidVolumeRows; NegativeSpreadRows=$m.NegativeSpreadRows
            DuplicateTimestamps=$m.DuplicateTimestamps; OutOfOrderTimestamps=$m.OutOfOrderTimestamps
            GapsOver5Minutes=$m.GapsOver5Minutes; GapsOver1Hour=$m.GapsOver1Hour; GapsOver24Hours=$m.GapsOver24Hours
            MaxGapSeconds=[math]::Round($m.MaxGapSeconds,3); FirstLocal_EST=$m.FirstLocal; LastLocal_EST=$m.LastLocal
            FirstUTC=$m.FirstUTC; LastUTC=$m.LastUTC; QAStatus=$status
        })
        Write-Host " $status | ticks=$($m.ParsedTicks) | sha256=$sha"
    }

    $overallQA=if ($warnFiles -gt 0 -or $missing.Count -gt 0) {'WARN'} else {'PASS'}
    $manifestPath=Join-Path $report $ManifestName; $summaryPath=Join-Path $report $SummaryName
    $manifestRows | Export-Csv -LiteralPath $manifestPath -NoTypeInformation -Encoding UTF8
    $summaryLines=@(
        'HistData XAUUSD Tick inventory and local QA'
        "Repository: $Repository"; "ReleaseTag: $ReleaseTag"; 'Status: DRAFT ONLY / NOT PUBLISHED'
        "OverallQA: $overallQA"; "FirstMonth: $($rows[0].YearMonth)"; "LastMonth: $($rows[$rows.Count-1].YearMonth)"
        "MonthlyFiles: $($rows.Count)"; "TotalArchiveBytes: $totalBytes"; "ParsedTicks: $totalTicks"
        "FilesWithWarnings: $warnFiles"; "MissingMonthsWithinYearCoverage: $($missing.Count)"
        "MalformedRows: $totalMalformed"; "BadPriceRows: $totalBadPrices"; "InvalidVolumeRows: $totalInvalidVolume"; "AskBelowBidRows: $totalNegativeSpread"
        "DuplicateTimestamps: $totalDuplicates"; "OutOfOrderTimestamps: $totalOutOfOrder"
        'Time conversion: HistData fixed EST (UTC-5), no DST; UTC = source time + 5 hours.'
        'Duplicates are counted, not removed; gaps are reported, not filled; tick volume is not consolidated FX market volume.'
        'HF overlap comparison: PENDING.'; 'Redistribution permission: NOT VERIFIED. Do not publish.'
        'Original source files are not modified, renamed, extracted in place, recompressed or merged.'
    )
    if ($missing.Count -gt 0) { $summaryLines+=('MissingYYYYMM: '+($missing -join ',')) }
    [IO.File]::WriteAllLines($summaryPath,$summaryLines,[Text.UTF8Encoding]::new($false))

    Write-Host ''
    Write-Host "QA: $overallQA | Files: $($rows.Count) | Ticks: $totalTicks | Files with warnings: $warnFiles | Missing months: $($missing.Count)" -ForegroundColor Cyan
    Write-Host "Manifest: $manifestPath"; Write-Host "Summary: $summaryPath"
    if ($missing.Count -gt 0) { Write-Warning ('Missing months inside covered year spans: '+($missing -join ', ')) }

    if ($ScanOnly) {
        Write-Host 'ScanOnly: validation and reports are complete. No Release was created and nothing was uploaded.'
    } else {
        Write-Host 'The Release will be created as a Draft only. It will not be published.'
        if ((Read-Host 'Type YES exactly to continue with the upload') -cne 'YES') {
            Write-Host 'Upload cancelled. Local reports have been kept.'
        } else {
            Ensure-GitHubAccess
            $release=Get-OrCreateDraftRelease
            Write-Host "Draft Release: $($release.html_url)" -ForegroundColor Cyan
            $uploadList=New-Object System.Collections.Generic.List[string]
            foreach ($r in $rows) { $uploadList.Add($r.FullName) }
            $uploadList.Add($manifestPath); $uploadList.Add($summaryPath)
            $i=0
            foreach ($path in $uploadList) { $i++; Write-Host "[$i/$($uploadList.Count)]"; Upload-OneAsset -Path $path -ReleaseId ([int64]$release.id) }
            $remote=Get-RemoteAssets ([int64]$release.id)
            foreach ($path in $uploadList) {
                $name=[IO.Path]::GetFileName($path); $size=(Get-Item -LiteralPath $path).Length; $hash=Get-Sha256 $path
                if (-not $remote.ContainsKey($name)) { throw "Final Release asset was not found: $name" }
                $a=$remote[$name]
                if ($a.State -ne 'uploaded' -or $a.Size -ne $size -or $a.Digest -ne "sha256:$hash") { throw "Final size/SHA-256 verification failed for $name" }
            }
            Write-Host 'All assets match the sizes and SHA-256 digests reported by GitHub.' -ForegroundColor Green
            Write-Host 'The Release remains a Draft. HF overlap comparison and redistribution permission review are still pending.'
            Write-Host $release.html_url
        }
    }
}
catch {
    $exitCode=1
    Write-Host "ERROR: $($_.Exception.Message)" -ForegroundColor Red
    Write-Host 'If the upload is interrupted, run this same script again. Previously verified assets will not be uploaded again.'
}
finally {
    if (-not $NoPause) { Write-Host ''; Read-Host 'Press Enter to close this window' }
}
if ($exitCode -ne 0) { exit 1 }
 })
            if ($csv.Count -eq 1) {
                $data=$csv
            } elseif ($csv.Count -gt 1) {
                $archive.Dispose()
                $names=($csv | ForEach-Object { $_.FullName }) -join ', '
                throw "Archive $([IO.Path]::GetFileName($Path)) contains multiple CSV candidates and cannot be disambiguated: $names"
            } else {
                $text=@($entries | Where-Object {
                    ($_.Name -match '(?i)\.txt
        $dataEntry=$entry.FullName; $uncompressedBytes=[int64]$entry.Length; $archiveType='ZIP'
    } else {
        $stream=[IO.File]::OpenRead($Path); $archiveEntries=1
        $dataEntry=[IO.Path]::GetFileName($Path); $uncompressedBytes=(Get-Item -LiteralPath $Path).Length; $archiveType='PLAIN_TEXT'
    }
    try { $metrics=Read-TickStream -Stream $stream -SourceName $dataEntry }
    finally { $stream.Dispose(); if ($null -ne $archive) { $archive.Dispose() } }
    $status='PASS'
    if ($metrics.MalformedRows -gt 0 -or $metrics.BadPriceRows -gt 0 -or $metrics.InvalidVolumeRows -gt 0 -or $metrics.NegativeSpreadRows -gt 0 -or $metrics.OutOfOrderTimestamps -gt 0) { $status='WARN' }
    [pscustomobject]@{ ArchiveType=$archiveType; ArchiveEntries=$archiveEntries; DataEntry=$dataEntry; UncompressedBytes=$uncompressedBytes; Metrics=$metrics; QAStatus=$status }
}
function Get-Sha256([string]$Path) { (Get-FileHash -LiteralPath $Path -Algorithm SHA256).Hash.ToLowerInvariant() }
function Get-RemoteAssets([int64]$ReleaseId) {
    $jq='.[] | [.name, (.size|tostring), (.digest // ""), (.state // "")] | @tsv'
    $result=Invoke-Gh @('api',"repos/$Repository/releases/$ReleaseId/assets?per_page=100",'--paginate','--jq',$jq)
    $map=@{}
    foreach ($line in ($result.Text -split '\r\n|\n|\r')) {
        if ([string]::IsNullOrWhiteSpace($line)) { continue }
        $c=[regex]::Split($line,[string][char]9,4)
        if ($c.Count -ne 4) { throw "Could not parse GitHub asset metadata: $line" }
        $map[$c[0]]=[pscustomobject]@{ Name=$c[0]; Size=[int64]$c[1]; Digest=$c[2]; State=$c[3] }
    }
    $map
}
function Get-OrCreateDraftRelease {
    $endpoint="repos/$Repository/releases/tags/$ReleaseTag"
    $check=Invoke-Gh @('api',$endpoint) -AllowFailure
    if ($check.ExitCode -eq 0) { $release=$check.Text | ConvertFrom-Json }
    elseif ($check.Text -match 'HTTP 404|Not Found') {
        $notes='DRAFT - NOT PUBLISHED. Original HistData XAUUSD monthly tick archives. Local archive readability, tick-row structure, price sanity checks and SHA-256 are recorded in the manifest. HF overlap comparison and redistribution-permission review are pending. Do not publish before both are accepted.'
        $null=Invoke-Gh @('release','create',$ReleaseTag,'--draft','--title','HistData XAUUSD Tick Archives (QA Pending)','--notes',$notes,'--repo',$Repository)
        $check=Invoke-Gh @('api',$endpoint); $release=$check.Text | ConvertFrom-Json
    } else { throw "Could not inspect the GitHub Release: $($check.Text)" }
    if (-not $release.draft) { throw "Release with tag $ReleaseTag is already published. Stopping to avoid modifying a public Release." }
    $release
}
function Upload-OneAsset([string]$Path,[int64]$ReleaseId) {
    $name=[IO.Path]::GetFileName($Path); $bytes=(Get-Item -LiteralPath $Path).Length
    if ($bytes -ge $MaxAssetBytes) { throw "$name must be smaller than 2 GiB." }
    $sha=Get-Sha256 $Path
    for ($attempt=1;$attempt -le $RetryCount;$attempt++) {
        $assets=Get-RemoteAssets $ReleaseId
        if ($assets.ContainsKey($name)) {
            $a=$assets[$name]
            if ($a.State -eq 'uploaded' -and $a.Size -eq $bytes -and $a.Digest -eq "sha256:$sha") { Write-Host "Previously verified; skipping: $name" -ForegroundColor DarkGreen; return }
            if ($a.State -eq 'starter') {
                $null=Invoke-Gh @('release','delete-asset',$ReleaseTag,$name,'--yes','--repo',$Repository)
                Start-Sleep -Seconds 2; continue
            }
            throw "An asset named $name already exists with a different size or SHA-256. It will not be overwritten."
        }
        Write-Host "Uploading $name (attempt $attempt of $RetryCount)"
        $upload=Invoke-Gh @('release','upload',$ReleaseTag,$Path,'--repo',$Repository) -AllowFailure
        if ($upload.ExitCode -ne 0) { Write-Warning $upload.Text; Start-Sleep -Seconds ([Math]::Min(20,4*$attempt)); continue }
        for ($poll=0;$poll -lt 15;$poll++) {
            Start-Sleep -Seconds 2
            $assets=Get-RemoteAssets $ReleaseId
            if ($assets.ContainsKey($name)) {
                $a=$assets[$name]
                if ($a.State -eq 'uploaded' -and $a.Size -eq $bytes -and $a.Digest -eq "sha256:$sha") { Write-Host "SHA-256 verified: $name" -ForegroundColor Green; return }
                if ($a.State -eq 'uploaded' -and ($a.Size -ne $bytes -or $a.Digest -ne "sha256:$sha")) { throw "GitHub hash verification failed for $name." }
            }
        }
        Write-Warning "Upload verification did not complete in this attempt: $name"
    }
    throw "Upload failed for $name. Run this same script again; previously verified assets will not be uploaded again."
}

$exitCode=0
try {
    if ($PSVersionTable.PSVersion.Major -lt 5) { throw 'Windows PowerShell 5.1 or later is required.' }
    Write-Host '=== HistData XAUUSD - Integrated Scan, QA and Upload ===' -ForegroundColor Cyan
    $root=Resolve-DataRoot $RootPath
    New-Item -ItemType Directory -Path $ReportDirectory -Force | Out-Null
    $report=(Resolve-Path -LiteralPath $ReportDirectory).Path
    $yearDirs=@(Get-ChildItem -LiteralPath $root -Directory | Where-Object { $_.Name -match '^\d{4}$' })
    $rows=New-Object System.Collections.Generic.List[object]
    foreach ($yearDir in $yearDirs) {
        $tickDirs=@(Get-ChildItem -LiteralPath $yearDir.FullName -Directory | Where-Object { ($_.Name -replace '\s','') -ieq 'TickData' })
        foreach ($tickDir in $tickDirs) {
            foreach ($file in (Get-ChildItem -LiteralPath $tickDir.FullName -File -Recurse)) {
                $match=[regex]::Match($file.Name,'^HISTDATA_COM_ASCII_XAUUSD_T(?<Ym>\d{6})(?:\.[A-Za-z0-9]{1,10})?$')
                if (-not $match.Success) { continue }
                $ym=$match.Groups['Ym'].Value; $yy=[int]$ym.Substring(0,4); $mm=[int]$ym.Substring(4,2)
                if ($mm -lt 1 -or $mm -gt 12) { throw "Invalid month in file name: $($file.Name)" }
                if ($yy -ne [int]$yearDir.Name) { throw "File year does not match its year folder: $($file.FullName)" }
                if ($file.Length -ge $MaxAssetBytes) { throw "$($file.Name) must be smaller than 2 GiB." }
                $prefix=$root.TrimEnd([char[]]@('\','/'))+[IO.Path]::DirectorySeparatorChar
                $relative=$file.FullName.Substring($prefix.Length).Replace('\','/')
                $rows.Add([pscustomobject]@{ YearMonth=$ym; RelativePath=$relative; AssetName=$file.Name; FullName=$file.FullName; Bytes=[int64]$file.Length })
            }
        }
    }
    if ($rows.Count -eq 0) { throw 'No monthly files matching HISTDATA_COM_ASCII_XAUUSD_TYYYYMM were found.' }
    if (@($rows | Group-Object YearMonth | Where-Object { $_.Count -gt 1 }).Count -gt 0) { throw 'More than one file was found for at least one month.' }
    if (@($rows | Group-Object AssetName | Where-Object { $_.Count -gt 1 }).Count -gt 0) { throw 'Duplicate Release asset names were found.' }
    $rows=@($rows | Sort-Object YearMonth)
    if ($rows.Count+2 -gt 1000) { throw 'The number of assets exceeds the 1,000-asset limit for one Release.' }

    $present=@{}; foreach ($r in $rows) { $present[$r.YearMonth]=$true }
    $missing=New-Object System.Collections.Generic.List[string]
    $firstYear=[int]$rows[0].YearMonth.Substring(0,4)
    $lastYear=[int]$rows[$rows.Count-1].YearMonth.Substring(0,4)

    # The first and last calendar years may be partial. Check only the observed
    # month span inside each boundary year; require all 12 months only for years
    # fully enclosed by the available data range.
    for ($year=$firstYear; $year -le $lastYear; $year++) {
        $yearRows=@($rows | Where-Object { [int]$_.YearMonth.Substring(0,4) -eq $year })
        if ($yearRows.Count -eq 0) {
            $startMonth=1; $endMonth=12
        } elseif ($year -eq $firstYear -or $year -eq $lastYear) {
            $startMonth=[int]$yearRows[0].YearMonth.Substring(4,2)
            $endMonth=[int]$yearRows[$yearRows.Count-1].YearMonth.Substring(4,2)
        } else {
            $startMonth=1; $endMonth=12
        }
        for ($month=$startMonth; $month -le $endMonth; $month++) {
            $key=('{0:D4}{1:D2}' -f $year,$month)
            if (-not $present.ContainsKey($key)) { $missing.Add($key) }
        }
    }

    Write-Host "Data folder: $root"
    Write-Host "Monthly files: $($rows.Count) | range: $($rows[0].YearMonth) to $($rows[$rows.Count-1].YearMonth)"
    Write-Host 'Reading monthly archives and validating tick rows. This may take some time.' -ForegroundColor Yellow

    $manifestRows=New-Object System.Collections.Generic.List[object]
    $totalBytes=[int64]0; $totalTicks=[int64]0; $totalMalformed=[int64]0; $totalBadPrices=[int64]0; $totalInvalidVolume=[int64]0
    $totalNegativeSpread=[int64]0; $totalDuplicates=[int64]0; $totalOutOfOrder=[int64]0; $warnFiles=0
    foreach ($r in $rows) {
        Write-Host "Checking $($r.YearMonth) ..." -NoNewline
        $qa=Test-HistDataMonth -Path $r.FullName; $m=$qa.Metrics; $sha=Get-Sha256 $r.FullName
        $status=$qa.QAStatus
        if ($status -ne 'PASS') { $warnFiles++ }
        $totalBytes+=$r.Bytes; $totalTicks+=$m.ParsedTicks; $totalMalformed+=$m.MalformedRows
        $totalBadPrices+=$m.BadPriceRows; $totalInvalidVolume+=$m.InvalidVolumeRows; $totalNegativeSpread+=$m.NegativeSpreadRows
        $totalDuplicates+=$m.DuplicateTimestamps; $totalOutOfOrder+=$m.OutOfOrderTimestamps
        $manifestRows.Add([pscustomobject]@{
            YearMonth=$r.YearMonth; RelativePath=$r.RelativePath; AssetName=$r.AssetName; Bytes=$r.Bytes; SHA256=$sha
            ArchiveType=$qa.ArchiveType; ArchiveEntries=$qa.ArchiveEntries; DataEntry=$qa.DataEntry; UncompressedBytes=$qa.UncompressedBytes
            PhysicalLines=$m.PhysicalLines; HeaderLines=$m.HeaderLines; ParsedTicks=$m.ParsedTicks
            MalformedRows=$m.MalformedRows; BadPriceRows=$m.BadPriceRows; InvalidVolumeRows=$m.InvalidVolumeRows; NegativeSpreadRows=$m.NegativeSpreadRows
            DuplicateTimestamps=$m.DuplicateTimestamps; OutOfOrderTimestamps=$m.OutOfOrderTimestamps
            GapsOver5Minutes=$m.GapsOver5Minutes; GapsOver1Hour=$m.GapsOver1Hour; GapsOver24Hours=$m.GapsOver24Hours
            MaxGapSeconds=[math]::Round($m.MaxGapSeconds,3); FirstLocal_EST=$m.FirstLocal; LastLocal_EST=$m.LastLocal
            FirstUTC=$m.FirstUTC; LastUTC=$m.LastUTC; QAStatus=$status
        })
        Write-Host " $status | ticks=$($m.ParsedTicks) | sha256=$sha"
    }

    $overallQA=if ($warnFiles -gt 0 -or $missing.Count -gt 0) {'WARN'} else {'PASS'}
    $manifestPath=Join-Path $report $ManifestName; $summaryPath=Join-Path $report $SummaryName
    $manifestRows | Export-Csv -LiteralPath $manifestPath -NoTypeInformation -Encoding UTF8
    $summaryLines=@(
        'HistData XAUUSD Tick inventory and local QA'
        "Repository: $Repository"; "ReleaseTag: $ReleaseTag"; 'Status: DRAFT ONLY / NOT PUBLISHED'
        "OverallQA: $overallQA"; "FirstMonth: $($rows[0].YearMonth)"; "LastMonth: $($rows[$rows.Count-1].YearMonth)"
        "MonthlyFiles: $($rows.Count)"; "TotalArchiveBytes: $totalBytes"; "ParsedTicks: $totalTicks"
        "FilesWithWarnings: $warnFiles"; "MissingMonthsWithinYearCoverage: $($missing.Count)"
        "MalformedRows: $totalMalformed"; "BadPriceRows: $totalBadPrices"; "InvalidVolumeRows: $totalInvalidVolume"; "AskBelowBidRows: $totalNegativeSpread"
        "DuplicateTimestamps: $totalDuplicates"; "OutOfOrderTimestamps: $totalOutOfOrder"
        'Time conversion: HistData fixed EST (UTC-5), no DST; UTC = source time + 5 hours.'
        'Duplicates are counted, not removed; gaps are reported, not filled; tick volume is not consolidated FX market volume.'
        'HF overlap comparison: PENDING.'; 'Redistribution permission: NOT VERIFIED. Do not publish.'
        'Original source files are not modified, renamed, extracted in place, recompressed or merged.'
    )
    if ($missing.Count -gt 0) { $summaryLines+=('MissingYYYYMM: '+($missing -join ',')) }
    [IO.File]::WriteAllLines($summaryPath,$summaryLines,[Text.UTF8Encoding]::new($false))

    Write-Host ''
    Write-Host "QA: $overallQA | Files: $($rows.Count) | Ticks: $totalTicks | Files with warnings: $warnFiles | Missing months: $($missing.Count)" -ForegroundColor Cyan
    Write-Host "Manifest: $manifestPath"; Write-Host "Summary: $summaryPath"
    if ($missing.Count -gt 0) { Write-Warning ('Missing months inside covered year spans: '+($missing -join ', ')) }

    if ($ScanOnly) {
        Write-Host 'ScanOnly: validation and reports are complete. No Release was created and nothing was uploaded.'
    } else {
        Write-Host 'The Release will be created as a Draft only. It will not be published.'
        if ((Read-Host 'Type YES exactly to continue with the upload') -cne 'YES') {
            Write-Host 'Upload cancelled. Local reports have been kept.'
        } else {
            Ensure-GitHubAccess
            $release=Get-OrCreateDraftRelease
            Write-Host "Draft Release: $($release.html_url)" -ForegroundColor Cyan
            $uploadList=New-Object System.Collections.Generic.List[string]
            foreach ($r in $rows) { $uploadList.Add($r.FullName) }
            $uploadList.Add($manifestPath); $uploadList.Add($summaryPath)
            $i=0
            foreach ($path in $uploadList) { $i++; Write-Host "[$i/$($uploadList.Count)]"; Upload-OneAsset -Path $path -ReleaseId ([int64]$release.id) }
            $remote=Get-RemoteAssets ([int64]$release.id)
            foreach ($path in $uploadList) {
                $name=[IO.Path]::GetFileName($path); $size=(Get-Item -LiteralPath $path).Length; $hash=Get-Sha256 $path
                if (-not $remote.ContainsKey($name)) { throw "Final Release asset was not found: $name" }
                $a=$remote[$name]
                if ($a.State -ne 'uploaded' -or $a.Size -ne $size -or $a.Digest -ne "sha256:$hash") { throw "Final size/SHA-256 verification failed for $name" }
            }
            Write-Host 'All assets match the sizes and SHA-256 digests reported by GitHub.' -ForegroundColor Green
            Write-Host 'The Release remains a Draft. HF overlap comparison and redistribution permission review are still pending.'
            Write-Host $release.html_url
        }
    }
}
catch {
    $exitCode=1
    Write-Host "ERROR: $($_.Exception.Message)" -ForegroundColor Red
    Write-Host 'If the upload is interrupted, run this same script again. Previously verified assets will not be uploaded again.'
}
finally {
    if (-not $NoPause) { Write-Host ''; Read-Host 'Press Enter to close this window' }
}
if ($exitCode -ne 0) { exit 1 }
) -and
                    ($_.Name -notmatch '(?i)^(readme|license|licence|notice|info|about|manifest)([-_. ]|$)')
                })
                if ($text.Count -eq 1) {
                    $data=$text
                } elseif ($text.Count -eq 0 -and $entries.Count -eq 1) {
                    $data=$entries
                } else {
                    $archive.Dispose()
                    $names=($entries | ForEach-Object { $_.FullName }) -join ', '
                    throw "Archive $([IO.Path]::GetFileName($Path)) does not have one identifiable XAUUSD tick-data member. Entries: $names"
                }
            }
        }
        $entry=$data[0]; $stream=$entry.Open(); $archiveEntries=$archive.Entries.Count
        $dataEntry=$entry.FullName; $uncompressedBytes=[int64]$entry.Length; $archiveType='ZIP'
    } else {
        $stream=[IO.File]::OpenRead($Path); $archiveEntries=1
        $dataEntry=[IO.Path]::GetFileName($Path); $uncompressedBytes=(Get-Item -LiteralPath $Path).Length; $archiveType='PLAIN_TEXT'
    }
    try { $metrics=Read-TickStream -Stream $stream -SourceName $dataEntry }
    finally { $stream.Dispose(); if ($null -ne $archive) { $archive.Dispose() } }
    $status='PASS'
    if ($metrics.MalformedRows -gt 0 -or $metrics.BadPriceRows -gt 0 -or $metrics.InvalidVolumeRows -gt 0 -or $metrics.NegativeSpreadRows -gt 0 -or $metrics.OutOfOrderTimestamps -gt 0) { $status='WARN' }
    [pscustomobject]@{ ArchiveType=$archiveType; ArchiveEntries=$archiveEntries; DataEntry=$dataEntry; UncompressedBytes=$uncompressedBytes; Metrics=$metrics; QAStatus=$status }
}
function Get-Sha256([string]$Path) { (Get-FileHash -LiteralPath $Path -Algorithm SHA256).Hash.ToLowerInvariant() }
function Get-RemoteAssets([int64]$ReleaseId) {
    $jq='.[] | [.name, (.size|tostring), (.digest // ""), (.state // "")] | @tsv'
    $result=Invoke-Gh @('api',"repos/$Repository/releases/$ReleaseId/assets?per_page=100",'--paginate','--jq',$jq)
    $map=@{}
    foreach ($line in ($result.Text -split '\r\n|\n|\r')) {
        if ([string]::IsNullOrWhiteSpace($line)) { continue }
        $c=[regex]::Split($line,[string][char]9,4)
        if ($c.Count -ne 4) { throw "Could not parse GitHub asset metadata: $line" }
        $map[$c[0]]=[pscustomobject]@{ Name=$c[0]; Size=[int64]$c[1]; Digest=$c[2]; State=$c[3] }
    }
    $map
}
function Get-OrCreateDraftRelease {
    $endpoint="repos/$Repository/releases/tags/$ReleaseTag"
    $check=Invoke-Gh @('api',$endpoint) -AllowFailure
    if ($check.ExitCode -eq 0) { $release=$check.Text | ConvertFrom-Json }
    elseif ($check.Text -match 'HTTP 404|Not Found') {
        $notes='DRAFT - NOT PUBLISHED. Original HistData XAUUSD monthly tick archives. Local archive readability, tick-row structure, price sanity checks and SHA-256 are recorded in the manifest. HF overlap comparison and redistribution-permission review are pending. Do not publish before both are accepted.'
        $null=Invoke-Gh @('release','create',$ReleaseTag,'--draft','--title','HistData XAUUSD Tick Archives (QA Pending)','--notes',$notes,'--repo',$Repository)
        $check=Invoke-Gh @('api',$endpoint); $release=$check.Text | ConvertFrom-Json
    } else { throw "Could not inspect the GitHub Release: $($check.Text)" }
    if (-not $release.draft) { throw "Release with tag $ReleaseTag is already published. Stopping to avoid modifying a public Release." }
    $release
}
function Upload-OneAsset([string]$Path,[int64]$ReleaseId) {
    $name=[IO.Path]::GetFileName($Path); $bytes=(Get-Item -LiteralPath $Path).Length
    if ($bytes -ge $MaxAssetBytes) { throw "$name must be smaller than 2 GiB." }
    $sha=Get-Sha256 $Path
    for ($attempt=1;$attempt -le $RetryCount;$attempt++) {
        $assets=Get-RemoteAssets $ReleaseId
        if ($assets.ContainsKey($name)) {
            $a=$assets[$name]
            if ($a.State -eq 'uploaded' -and $a.Size -eq $bytes -and $a.Digest -eq "sha256:$sha") { Write-Host "Previously verified; skipping: $name" -ForegroundColor DarkGreen; return }
            if ($a.State -eq 'starter') {
                $null=Invoke-Gh @('release','delete-asset',$ReleaseTag,$name,'--yes','--repo',$Repository)
                Start-Sleep -Seconds 2; continue
            }
            throw "An asset named $name already exists with a different size or SHA-256. It will not be overwritten."
        }
        Write-Host "Uploading $name (attempt $attempt of $RetryCount)"
        $upload=Invoke-Gh @('release','upload',$ReleaseTag,$Path,'--repo',$Repository) -AllowFailure
        if ($upload.ExitCode -ne 0) { Write-Warning $upload.Text; Start-Sleep -Seconds ([Math]::Min(20,4*$attempt)); continue }
        for ($poll=0;$poll -lt 15;$poll++) {
            Start-Sleep -Seconds 2
            $assets=Get-RemoteAssets $ReleaseId
            if ($assets.ContainsKey($name)) {
                $a=$assets[$name]
                if ($a.State -eq 'uploaded' -and $a.Size -eq $bytes -and $a.Digest -eq "sha256:$sha") { Write-Host "SHA-256 verified: $name" -ForegroundColor Green; return }
                if ($a.State -eq 'uploaded' -and ($a.Size -ne $bytes -or $a.Digest -ne "sha256:$sha")) { throw "GitHub hash verification failed for $name." }
            }
        }
        Write-Warning "Upload verification did not complete in this attempt: $name"
    }
    throw "Upload failed for $name. Run this same script again; previously verified assets will not be uploaded again."
}

$exitCode=0
try {
    if ($PSVersionTable.PSVersion.Major -lt 5) { throw 'Windows PowerShell 5.1 or later is required.' }
    Write-Host '=== HistData XAUUSD - Integrated Scan, QA and Upload ===' -ForegroundColor Cyan
    $root=Resolve-DataRoot $RootPath
    New-Item -ItemType Directory -Path $ReportDirectory -Force | Out-Null
    $report=(Resolve-Path -LiteralPath $ReportDirectory).Path
    $yearDirs=@(Get-ChildItem -LiteralPath $root -Directory | Where-Object { $_.Name -match '^\d{4}$' })
    $rows=New-Object System.Collections.Generic.List[object]
    foreach ($yearDir in $yearDirs) {
        $tickDirs=@(Get-ChildItem -LiteralPath $yearDir.FullName -Directory | Where-Object { ($_.Name -replace '\s','') -ieq 'TickData' })
        foreach ($tickDir in $tickDirs) {
            foreach ($file in (Get-ChildItem -LiteralPath $tickDir.FullName -File -Recurse)) {
                $match=[regex]::Match($file.Name,'^HISTDATA_COM_ASCII_XAUUSD_T(?<Ym>\d{6})(?:\.[A-Za-z0-9]{1,10})?$')
                if (-not $match.Success) { continue }
                $ym=$match.Groups['Ym'].Value; $yy=[int]$ym.Substring(0,4); $mm=[int]$ym.Substring(4,2)
                if ($mm -lt 1 -or $mm -gt 12) { throw "Invalid month in file name: $($file.Name)" }
                if ($yy -ne [int]$yearDir.Name) { throw "File year does not match its year folder: $($file.FullName)" }
                if ($file.Length -ge $MaxAssetBytes) { throw "$($file.Name) must be smaller than 2 GiB." }
                $prefix=$root.TrimEnd([char[]]@('\','/'))+[IO.Path]::DirectorySeparatorChar
                $relative=$file.FullName.Substring($prefix.Length).Replace('\','/')
                $rows.Add([pscustomobject]@{ YearMonth=$ym; RelativePath=$relative; AssetName=$file.Name; FullName=$file.FullName; Bytes=[int64]$file.Length })
            }
        }
    }
    if ($rows.Count -eq 0) { throw 'No monthly files matching HISTDATA_COM_ASCII_XAUUSD_TYYYYMM were found.' }
    if (@($rows | Group-Object YearMonth | Where-Object { $_.Count -gt 1 }).Count -gt 0) { throw 'More than one file was found for at least one month.' }
    if (@($rows | Group-Object AssetName | Where-Object { $_.Count -gt 1 }).Count -gt 0) { throw 'Duplicate Release asset names were found.' }
    $rows=@($rows | Sort-Object YearMonth)
    if ($rows.Count+2 -gt 1000) { throw 'The number of assets exceeds the 1,000-asset limit for one Release.' }

    $present=@{}; foreach ($r in $rows) { $present[$r.YearMonth]=$true }
    $missing=New-Object System.Collections.Generic.List[string]
    $firstYear=[int]$rows[0].YearMonth.Substring(0,4)
    $lastYear=[int]$rows[$rows.Count-1].YearMonth.Substring(0,4)

    # The first and last calendar years may be partial. Check only the observed
    # month span inside each boundary year; require all 12 months only for years
    # fully enclosed by the available data range.
    for ($year=$firstYear; $year -le $lastYear; $year++) {
        $yearRows=@($rows | Where-Object { [int]$_.YearMonth.Substring(0,4) -eq $year })
        if ($yearRows.Count -eq 0) {
            $startMonth=1; $endMonth=12
        } elseif ($year -eq $firstYear -or $year -eq $lastYear) {
            $startMonth=[int]$yearRows[0].YearMonth.Substring(4,2)
            $endMonth=[int]$yearRows[$yearRows.Count-1].YearMonth.Substring(4,2)
        } else {
            $startMonth=1; $endMonth=12
        }
        for ($month=$startMonth; $month -le $endMonth; $month++) {
            $key=('{0:D4}{1:D2}' -f $year,$month)
            if (-not $present.ContainsKey($key)) { $missing.Add($key) }
        }
    }

    Write-Host "Data folder: $root"
    Write-Host "Monthly files: $($rows.Count) | range: $($rows[0].YearMonth) to $($rows[$rows.Count-1].YearMonth)"
    Write-Host 'Reading monthly archives and validating tick rows. This may take some time.' -ForegroundColor Yellow

    $manifestRows=New-Object System.Collections.Generic.List[object]
    $totalBytes=[int64]0; $totalTicks=[int64]0; $totalMalformed=[int64]0; $totalBadPrices=[int64]0; $totalInvalidVolume=[int64]0
    $totalNegativeSpread=[int64]0; $totalDuplicates=[int64]0; $totalOutOfOrder=[int64]0; $warnFiles=0
    foreach ($r in $rows) {
        Write-Host "Checking $($r.YearMonth) ..." -NoNewline
        $qa=Test-HistDataMonth -Path $r.FullName; $m=$qa.Metrics; $sha=Get-Sha256 $r.FullName
        $status=$qa.QAStatus
        if ($status -ne 'PASS') { $warnFiles++ }
        $totalBytes+=$r.Bytes; $totalTicks+=$m.ParsedTicks; $totalMalformed+=$m.MalformedRows
        $totalBadPrices+=$m.BadPriceRows; $totalInvalidVolume+=$m.InvalidVolumeRows; $totalNegativeSpread+=$m.NegativeSpreadRows
        $totalDuplicates+=$m.DuplicateTimestamps; $totalOutOfOrder+=$m.OutOfOrderTimestamps
        $manifestRows.Add([pscustomobject]@{
            YearMonth=$r.YearMonth; RelativePath=$r.RelativePath; AssetName=$r.AssetName; Bytes=$r.Bytes; SHA256=$sha
            ArchiveType=$qa.ArchiveType; ArchiveEntries=$qa.ArchiveEntries; DataEntry=$qa.DataEntry; UncompressedBytes=$qa.UncompressedBytes
            PhysicalLines=$m.PhysicalLines; HeaderLines=$m.HeaderLines; ParsedTicks=$m.ParsedTicks
            MalformedRows=$m.MalformedRows; BadPriceRows=$m.BadPriceRows; InvalidVolumeRows=$m.InvalidVolumeRows; NegativeSpreadRows=$m.NegativeSpreadRows
            DuplicateTimestamps=$m.DuplicateTimestamps; OutOfOrderTimestamps=$m.OutOfOrderTimestamps
            GapsOver5Minutes=$m.GapsOver5Minutes; GapsOver1Hour=$m.GapsOver1Hour; GapsOver24Hours=$m.GapsOver24Hours
            MaxGapSeconds=[math]::Round($m.MaxGapSeconds,3); FirstLocal_EST=$m.FirstLocal; LastLocal_EST=$m.LastLocal
            FirstUTC=$m.FirstUTC; LastUTC=$m.LastUTC; QAStatus=$status
        })
        Write-Host " $status | ticks=$($m.ParsedTicks) | sha256=$sha"
    }

    $overallQA=if ($warnFiles -gt 0 -or $missing.Count -gt 0) {'WARN'} else {'PASS'}
    $manifestPath=Join-Path $report $ManifestName; $summaryPath=Join-Path $report $SummaryName
    $manifestRows | Export-Csv -LiteralPath $manifestPath -NoTypeInformation -Encoding UTF8
    $summaryLines=@(
        'HistData XAUUSD Tick inventory and local QA'
        "Repository: $Repository"; "ReleaseTag: $ReleaseTag"; 'Status: DRAFT ONLY / NOT PUBLISHED'
        "OverallQA: $overallQA"; "FirstMonth: $($rows[0].YearMonth)"; "LastMonth: $($rows[$rows.Count-1].YearMonth)"
        "MonthlyFiles: $($rows.Count)"; "TotalArchiveBytes: $totalBytes"; "ParsedTicks: $totalTicks"
        "FilesWithWarnings: $warnFiles"; "MissingMonthsWithinYearCoverage: $($missing.Count)"
        "MalformedRows: $totalMalformed"; "BadPriceRows: $totalBadPrices"; "InvalidVolumeRows: $totalInvalidVolume"; "AskBelowBidRows: $totalNegativeSpread"
        "DuplicateTimestamps: $totalDuplicates"; "OutOfOrderTimestamps: $totalOutOfOrder"
        'Time conversion: HistData fixed EST (UTC-5), no DST; UTC = source time + 5 hours.'
        'Duplicates are counted, not removed; gaps are reported, not filled; tick volume is not consolidated FX market volume.'
        'HF overlap comparison: PENDING.'; 'Redistribution permission: NOT VERIFIED. Do not publish.'
        'Original source files are not modified, renamed, extracted in place, recompressed or merged.'
    )
    if ($missing.Count -gt 0) { $summaryLines+=('MissingYYYYMM: '+($missing -join ',')) }
    [IO.File]::WriteAllLines($summaryPath,$summaryLines,[Text.UTF8Encoding]::new($false))

    Write-Host ''
    Write-Host "QA: $overallQA | Files: $($rows.Count) | Ticks: $totalTicks | Files with warnings: $warnFiles | Missing months: $($missing.Count)" -ForegroundColor Cyan
    Write-Host "Manifest: $manifestPath"; Write-Host "Summary: $summaryPath"
    if ($missing.Count -gt 0) { Write-Warning ('Missing months inside covered year spans: '+($missing -join ', ')) }

    if ($ScanOnly) {
        Write-Host 'ScanOnly: validation and reports are complete. No Release was created and nothing was uploaded.'
    } else {
        Write-Host 'The Release will be created as a Draft only. It will not be published.'
        if ((Read-Host 'Type YES exactly to continue with the upload') -cne 'YES') {
            Write-Host 'Upload cancelled. Local reports have been kept.'
        } else {
            Ensure-GitHubAccess
            $release=Get-OrCreateDraftRelease
            Write-Host "Draft Release: $($release.html_url)" -ForegroundColor Cyan
            $uploadList=New-Object System.Collections.Generic.List[string]
            foreach ($r in $rows) { $uploadList.Add($r.FullName) }
            $uploadList.Add($manifestPath); $uploadList.Add($summaryPath)
            $i=0
            foreach ($path in $uploadList) { $i++; Write-Host "[$i/$($uploadList.Count)]"; Upload-OneAsset -Path $path -ReleaseId ([int64]$release.id) }
            $remote=Get-RemoteAssets ([int64]$release.id)
            foreach ($path in $uploadList) {
                $name=[IO.Path]::GetFileName($path); $size=(Get-Item -LiteralPath $path).Length; $hash=Get-Sha256 $path
                if (-not $remote.ContainsKey($name)) { throw "Final Release asset was not found: $name" }
                $a=$remote[$name]
                if ($a.State -ne 'uploaded' -or $a.Size -ne $size -or $a.Digest -ne "sha256:$hash") { throw "Final size/SHA-256 verification failed for $name" }
            }
            Write-Host 'All assets match the sizes and SHA-256 digests reported by GitHub.' -ForegroundColor Green
            Write-Host 'The Release remains a Draft. HF overlap comparison and redistribution permission review are still pending.'
            Write-Host $release.html_url
        }
    }
}
catch {
    $exitCode=1
    Write-Host "ERROR: $($_.Exception.Message)" -ForegroundColor Red
    Write-Host 'If the upload is interrupted, run this same script again. Previously verified assets will not be uploaded again.'
}
finally {
    if (-not $NoPause) { Write-Host ''; Read-Host 'Press Enter to close this window' }
}
if ($exitCode -ne 0) { exit 1 }
