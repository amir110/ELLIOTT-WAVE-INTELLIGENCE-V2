[CmdletBinding()]
param(
    [string]$RootPath,
    [string]$Repository = 'amir110/ELLIOTT-WAVE-INTELLIGENCE-V2',
    [string]$ReleaseTag = 'histdata-xauusd-ticks-source-v1',
    [string]$ReportDirectory = (Join-Path $env:USERPROFILE 'Documents\EWI_HistData_Reports'),
    [switch]$ScanOnly,
    [switch]$NoPause,
    [ValidateRange(1,10)]
    [int]$RetryCount = 3
)

$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
$MaxAssetBytes = [int64]2147483648
$ManifestName = 'HISTDATA_XAUUSD_TICK_MANIFEST_v1.csv'
$SummaryName = 'HISTDATA_XAUUSD_TICK_UPLOAD_SUMMARY_v1.txt'

function Invoke-Gh {
    param([string[]]$GhArguments, [switch]$AllowFailure)
    $out = & gh @GhArguments 2>&1
    $code = $LASTEXITCODE
    $txt = ($out | ForEach-Object { $_.ToString() }) -join [Environment]::NewLine
    if (($code -ne 0) -and (-not $AllowFailure)) { throw "gh failed ($code): $txt" }
    [pscustomobject]@{ ExitCode=$code; Text=$txt }
}


function Select-HistDataRoot {
    Add-Type -AssemblyName System.Windows.Forms
    $dialog = New-Object System.Windows.Forms.FolderBrowserDialog
    $dialog.Description = 'پوشه اصلی HistData را انتخاب کن؛ پوشه‌ای که سال‌های 2009، 2010 و ... داخل آن هستند.'
    $dialog.ShowNewFolderButton = $false
    if ($dialog.ShowDialog() -ne [System.Windows.Forms.DialogResult]::OK) {
        throw 'انتخاب پوشه لغو شد.'
    }
    $dialog.SelectedPath
}

function Ensure-GitHubAccess {
    if (-not (Get-Command gh -ErrorAction SilentlyContinue)) {
        $winget = Get-Command winget -ErrorAction SilentlyContinue
        if (-not $winget) {
            Start-Process 'https://cli.github.com/'
            throw 'GitHub CLI را از صفحه بازشده نصب کن و همین فایل را دوباره اجرا کن.'
        }
        if ((Read-Host 'برای نصب خودکار GitHub CLI با winget کلمه INSTALL را وارد کن') -cne 'INSTALL') {
            throw 'نصب GitHub CLI تأیید نشد.'
        }
        & winget install --id GitHub.cli -e --source winget --accept-package-agreements --accept-source-agreements
        if ($LASTEXITCODE -ne 0) { throw 'نصب GitHub CLI ناموفق بود.' }
        foreach ($dir in @((Join-Path $env:ProgramFiles 'GitHub CLI'),(Join-Path $env:LOCALAPPDATA 'Programs\\GitHub CLI'))) {
            if (Test-Path (Join-Path $dir 'gh.exe')) { $env:PATH = "$dir;$env:PATH" }
        }
        if (-not (Get-Command gh -ErrorAction SilentlyContinue)) {
            throw 'GitHub CLI نصب شد؛ PowerShell را ببند و همین فایل را دوباره اجرا کن.'
        }
    }
    $auth = Invoke-Gh @('auth','status','--hostname','github.com') -AllowFailure
    if ($auth.ExitCode -ne 0) {
        Write-Host 'ورود امن از طریق مرورگر GitHub انجام می‌شود. رمز یا Token را در چت وارد نکن.' -ForegroundColor Yellow
        & gh auth login --hostname github.com --web --git-protocol https --scopes repo
        if ($LASTEXITCODE -ne 0) { throw 'ورود GitHub کامل نشد.' }
    }
    $push = Invoke-Gh @('api',"repos/$Repository",'--jq','.permissions.push') -AllowFailure
    if (($push.ExitCode -ne 0) -or ($push.Text.Trim() -ne 'true')) {
        $null = Invoke-Gh @('auth','refresh','--hostname','github.com','--scopes','repo') -AllowFailure
        $push = Invoke-Gh @('api',"repos/$Repository",'--jq','.permissions.push') -AllowFailure
    }
    if (($push.ExitCode -ne 0) -or ($push.Text.Trim() -ne 'true')) {
        throw "حساب GitHub اجازه نوشتن در $Repository را ندارد."
    }
}

function Test-HistDataMonth([string]$Path) {
    Add-Type -AssemblyName System.IO.Compression
    Add-Type -AssemblyName System.IO.Compression.FileSystem
    $probe = [IO.File]::OpenRead($Path)
    $magic = New-Object byte[] 4
    $read = $probe.Read($magic,0,4)
    $probe.Dispose()
    $isZip = ($read -ge 4 -and $magic[0] -eq 0x50 -and $magic[1] -eq 0x4B)
    $archive = $null
    $entry = $null
    if ($isZip) {
        $archive = [IO.Compression.ZipFile]::OpenRead($Path)
        $all = @($archive.Entries | Where-Object {
            ($_.Length -gt 0) -and ($_.FullName -notmatch '(^|/)(__MACOSX|\\.DS_Store)(/|$)')
        })
        $data = @($all | Where-Object {
            ($_.FullName -match '(?i)\\.(csv|txt)
    (Get-FileHash -LiteralPath $Path -Algorithm SHA256).Hash.ToLowerInvariant()
}

function Get-Assets([int64]$ReleaseId) {
    $jq = '.[] | [.name, (.size|tostring), (.digest // ""), (.state // "")] | @tsv'
    $r = Invoke-Gh @('api',"repos/$Repository/releases/$ReleaseId/assets?per_page=100",'--paginate','--jq',$jq)
    $map = @{}
    foreach ($line in ($r.Text -split '\r\n|\n|\r')) {
        if ([string]::IsNullOrWhiteSpace($line)) { continue }
        $p = $line -split ([string][char]9), 4
        if ($p.Count -ne 4) { throw "Cannot parse remote Release asset: $line" }
        $map[$p[0]] = [pscustomobject]@{
            Name=$p[0]; Size=[int64]$p[1]; Digest=$p[2]; State=$p[3]
        }
    }
    $map
}

function Get-DraftRelease {
    $endpoint = "repos/$Repository/releases/tags/$ReleaseTag"
    $r = Invoke-Gh @('api',$endpoint) -AllowFailure
    if ($r.ExitCode -eq 0) {
        $release = $r.Text | ConvertFrom-Json
    } elseif ($r.Text -match 'HTTP 404|Not Found') {
        $notes = 'DRAFT — NOT PUBLISHED. Original HistData XAUUSD monthly tick archives. Only file inventory and transport SHA-256 are checked at this stage. Tick-content QA and redistribution-permission review are pending. Do not publish before both gates pass.'
        $null = Invoke-Gh @('release','create',$ReleaseTag,'--draft','--title','HistData XAUUSD Tick Archives (Unreviewed Source Data)','--notes',$notes,'--repo',$Repository)
        $r = Invoke-Gh @('api',$endpoint)
        $release = $r.Text | ConvertFrom-Json
    } else {
        throw "Cannot inspect Release: $($r.Text)"
    }
    if (-not $release.draft) { throw "Release $ReleaseTag is published. Refusing to modify a public Release; select a new draft tag." }
    $release
}

function Upload-One([string]$Path, [int64]$ReleaseId) {
    $name = [IO.Path]::GetFileName($Path)
    $bytes = (Get-Item -LiteralPath $Path).Length
    if ($bytes -ge $MaxAssetBytes) { throw "$name is not below GitHub's 2 GiB per-asset limit." }
    $sha = Get-Sha256 $Path
    for ($tryNo=1; $tryNo -le $RetryCount; $tryNo++) {
        $assets = Get-Assets $ReleaseId
        if ($assets.ContainsKey($name)) {
            $a = $assets[$name]
            if (($a.State -eq 'uploaded') -and ($a.Size -eq $bytes) -and ($a.Digest -eq "sha256:$sha")) {
                Write-Host "SKIP verified: $name"
                return
            }
            if ($a.State -eq 'starter') {
                Write-Warning "Removing incomplete upload: $name"
                $null = Invoke-Gh @('release','delete-asset',$ReleaseTag,$name,'--yes','--repo',$Repository)
                Start-Sleep -Seconds 2
                continue
            }
            throw "Remote asset $name exists but SHA-256/size differs. It was not overwritten."
        }

        Write-Host "Upload $tryNo/$RetryCount : $name ($bytes bytes)"
        $u = Invoke-Gh @('release','upload',$ReleaseTag,$Path,'--repo',$Repository) -AllowFailure
        if ($u.ExitCode -ne 0) {
            Write-Warning $u.Text
            Start-Sleep -Seconds ([Math]::Min(15,3*$tryNo))
            continue
        }

        for ($poll=0; $poll -lt 8; $poll++) {
            Start-Sleep -Seconds 2
            $assets = Get-Assets $ReleaseId
            if ($assets.ContainsKey($name)) {
                $a = $assets[$name]
                if (($a.State -eq 'uploaded') -and ($a.Size -eq $bytes) -and ($a.Digest -eq "sha256:$sha")) {
                    Write-Host "VERIFIED: $name sha256=$sha"
                    return
                }
                if (($a.State -eq 'uploaded') -and (($a.Size -ne $bytes) -or ($a.Digest -ne "sha256:$sha"))) {
                    throw "GitHub digest mismatch for $name."
                }
                if ($a.State -eq 'starter') { break }
            }
        }
        Write-Warning "Upload not yet digest-verified: $name"
    }
    throw "Upload/verification failed for $name. Rerun the same command to resume."
}

# Scan the YEAR/TickData or YEAR/Tick Data hierarchy; do not modify source files.
if ([string]::IsNullOrWhiteSpace($RootPath)) { $RootPath = Select-HistDataRoot }
if (-not (Test-Path -LiteralPath $RootPath -PathType Container)) { throw "پوشه انتخاب‌شده پیدا نشد: $RootPath" }
$root = (Resolve-Path -LiteralPath $RootPath).Path
if ((Split-Path -Leaf $root) -match '^\d{4}
$years = @(Get-ChildItem -LiteralPath $root -Directory | Where-Object { $_.Name -match '^\d{4}$' })
if ($years.Count -eq 0) { throw 'RootPath must contain four-digit year folders such as 2009, 2010, and 2011.' }

$rows = New-Object System.Collections.Generic.List[object]
$ignored = 0
foreach ($yearDir in $years) {
    $tickDirs = @(Get-ChildItem -LiteralPath $yearDir.FullName -Directory | Where-Object { ($_.Name -replace '\s','') -ieq 'TickData' })
    foreach ($tickDir in $tickDirs) {
        foreach ($f in (Get-ChildItem -LiteralPath $tickDir.FullName -File -Recurse)) {
            $m = [regex]::Match($f.Name,'^HISTDATA_COM_ASCII_XAUUSD_T(?<Ym>\d{6})(?:\.[A-Za-z0-9]{1,10})?$')
            if (-not $m.Success) { $ignored++; continue }
            $ym = $m.Groups['Ym'].Value
            $yy = [int]$ym.Substring(0,4)
            $mm = [int]$ym.Substring(4,2)
            if (($mm -lt 1) -or ($mm -gt 12)) { throw "Invalid month in $($f.Name)." }
            if ($yy -ne [int]$yearDir.Name) { throw "Year folder mismatch: $($yearDir.Name) contains $($f.Name)." }
            if ($f.Length -ge $MaxAssetBytes) { throw "$($f.FullName) is not below GitHub's 2 GiB asset limit." }
            $prefix = $root.TrimEnd([char[]]@('\','/')) + [IO.Path]::DirectorySeparatorChar
            $rel = $f.FullName.Substring($prefix.Length).Replace('\','/')
            $rows.Add([pscustomobject]@{ YearMonth=$ym; Year=$yy; Month=$mm; RelativePath=$rel; AssetName=$f.Name; FullName=$f.FullName; Bytes=[int64]$f.Length })
        }
    }
}
if ($rows.Count -eq 0) { throw 'No files matching HISTDATA_COM_ASCII_XAUUSD_TYYYYMM found under YEAR/TickData or YEAR/Tick Data.' }
$dups = @($rows | Group-Object YearMonth | Where-Object { $_.Count -gt 1 })
if ($dups.Count -gt 0) { throw ('Duplicate month(s): ' + (($dups | ForEach-Object { $_.Name }) -join ', ')) }
$nameDups = @($rows | Group-Object AssetName | Where-Object { $_.Count -gt 1 })
if ($nameDups.Count -gt 0) { throw 'Duplicate Release asset file names found.' }
$rows = @($rows | Sort-Object YearMonth)

$present = @{}
foreach ($r in $rows) { $present[$r.YearMonth] = $true }
$first = [DateTime]::ParseExact($rows[0].YearMonth+'01','yyyyMMdd',[Globalization.CultureInfo]::InvariantCulture)
$last = [DateTime]::ParseExact($rows[$rows.Count-1].YearMonth+'01','yyyyMMdd',[Globalization.CultureInfo]::InvariantCulture)
$missing = New-Object System.Collections.Generic.List[string]
$cur = $first
while ($cur -le $last) {
    $k = $cur.ToString('yyyyMM',[Globalization.CultureInfo]::InvariantCulture)
    if (-not $present.ContainsKey($k)) { $missing.Add($k) }
    $cur = $cur.AddMonths(1)
}
$total = [int64](($rows | Measure-Object -Property Bytes -Sum).Sum)
if ($rows.Count + 2 -gt 1000) { throw 'GitHub allows at most 1000 assets per Release including manifest and summary.' }
if (-not $ScanOnly) {
    # GitHub authentication is completed after the user confirms the upload.
}

New-Item -ItemType Directory -Path $ReportDirectory -Force | Out-Null
$report = (Resolve-Path -LiteralPath $ReportDirectory).Path
$manifest = Join-Path $report $ManifestName
$summary = Join-Path $report $SummaryName

Write-Host 'HISTDATA XAUUSD INVENTORY'
Write-Host "Files/months: $($rows.Count); range: $($rows[0].YearMonth)-$($rows[$rows.Count-1].YearMonth)"
Write-Host "Total bytes: $total; missing months in range: $($missing.Count); ignored files: $ignored"
if ($missing.Count -gt 0) { Write-Warning ('Missing YYYYMM: ' + ($missing -join ', ')) }
Write-Host 'Tick-content QA: NOT RUN in this upload stage.'

$manifestRows = New-Object System.Collections.Generic.List[object]
foreach ($r in $rows) {
    Write-Host "QA $($r.YearMonth) ..." -NoNewline
    $qa = Test-HistDataMonth -Path $r.FullName
    $hash = Get-Sha256 $r.FullName
    $m = $qa.Metrics
    $qaStatus = $qa.QAStatus
    $manifestRows.Add([pscustomobject]@{
        YearMonth=$r.YearMonth; Year=$r.Year; Month=$r.Month; RelativePath=$r.RelativePath
        AssetName=$r.AssetName; Bytes=$r.Bytes; SHA256=$hash
        ArchiveType=$qa.ArchiveType; ArchiveEntries=$qa.ArchiveEntries; DataEntry=$qa.DataEntry
        UncompressedBytes=$qa.UncompressedBytes; ParsedTicks=$m.ParsedTicks
        MalformedRows=$m.MalformedRows; BadPriceRows=$m.BadPriceRows; NegativeSpreadRows=$m.NegativeSpreadRows
        DuplicateTimestamps=$m.DuplicateTimestamps; OutOfOrderTimestamps=$m.OutOfOrderTimestamps
        GapsOver5Minutes=$m.GapsOver5Minutes; GapsOver1Hour=$m.GapsOver1Hour; GapsOver24Hours=$m.GapsOver24Hours
        MaxGapSeconds=[math]::Round($m.MaxGapSeconds,3)
        FirstLocal_EST=$m.FirstLocal; LastLocal_EST=$m.LastLocal; FirstUTC=$m.FirstUTC; LastUTC=$m.LastUTC
        QAStatus=$qaStatus
    })
    Write-Host " $qaStatus | ticks=$($m.ParsedTicks) | sha256=$hash"
}
$manifestRows | Export-Csv -LiteralPath $manifest -NoTypeInformation -Encoding UTF8

$state = if ($ScanOnly) { 'LOCAL INVENTORY ONLY / NOT UPLOADED' } else { 'DRAFT / NOT PUBLISHED' }
$summaryLines = @(
    "Status: $state",
    "Tick-content QA: $((@($manifestRows | Where-Object { $_.QAStatus -eq 'WARN' })).Count) monthly file(s) have warnings; inspect Manifest",
    "Total parsed ticks: $((($manifestRows | Measure-Object -Property ParsedTicks -Sum).Sum))",
    'HF overlap comparison: PENDING',
    'Timestamp conversion: HistData fixed EST (UTC-5), no DST; UTC = EST + 5 hours',
    'Redistribution permission: NOT VERIFIED',
    "Repository: $Repository",
    "Planned Release tag: $ReleaseTag",
    "First month: $($rows[0].YearMonth)",
    "Last month: $($rows[$rows.Count-1].YearMonth)",
    "Monthly files: $($rows.Count)",
    "Total bytes: $total",
    "Missing months: $($missing.Count)",
    "Ignored files: $ignored",
    'Original source archives are not modified; this report records inventory and SHA-256 only.'
)
if ($missing.Count -gt 0) { $summaryLines += 'Missing YYYYMM: ' + ($missing -join ', ') }
[IO.File]::WriteAllLines($summary,$summaryLines,(New-Object System.Text.UTF8Encoding($false)))
Write-Host "Manifest: $manifest"
Write-Host "Summary: $summary"

if ($ScanOnly) {
    Write-Host 'SCAN ONLY: checks and reports completed; no Release was created and nothing was uploaded.'
    return
}
Write-Host ''
Write-Host 'فایل‌های اصلی بدون تغییر به Release پیش‌نویس منتقل می‌شوند؛ Release عمومی نخواهد شد.'
if ((Read-Host 'برای ادامه و آپلود، دقیقاً YES را وارد کن') -cne 'YES') {
    Write-Host 'آپلود لغو شد؛ گزارش‌های محلی باقی ماندند.'
    return
}
Ensure-GitHubAccess

$assetsToUpload = New-Object System.Collections.Generic.List[string]
foreach ($r in $rows) { $assetsToUpload.Add($r.FullName) }
$assetsToUpload.Add($manifest)
$assetsToUpload.Add($summary)

$release = Get-DraftRelease
Write-Host "Draft Release: $($release.html_url)"
foreach ($local in $assetsToUpload) { Upload-One -Path $local -ReleaseId ([int64]$release.id) }

$remote = Get-Assets ([int64]$release.id)
foreach ($local in $assetsToUpload) {
    $n = [IO.Path]::GetFileName($local)
    $h = Get-Sha256 $local
    $b = (Get-Item -LiteralPath $local).Length
    if (-not $remote.ContainsKey($n)) { throw "Final verification missing asset $n." }
    $a = $remote[$n]
    if (($a.State -ne 'uploaded') -or ($a.Size -ne $b) -or ($a.Digest -ne "sha256:$h")) { throw "Final SHA-256 verification failed for $n." }
}
Write-Host 'UPLOAD COMPLETE: all assets match GitHub-reported size and SHA-256.'
Write-Host 'Release remains Draft. HF overlap comparison and redistribution permission review are still required before publication.'
Write-Host "Release URL: $($release.html_url)"
) -or ($_.Name -match '^HISTDATA_COM_ASCII_XAUUSD_T\\d{6}
    (Get-FileHash -LiteralPath $Path -Algorithm SHA256).Hash.ToLowerInvariant()
}

function Get-Assets([int64]$ReleaseId) {
    $jq = '.[] | [.name, (.size|tostring), (.digest // ""), (.state // "")] | @tsv'
    $r = Invoke-Gh @('api',"repos/$Repository/releases/$ReleaseId/assets?per_page=100",'--paginate','--jq',$jq)
    $map = @{}
    foreach ($line in ($r.Text -split '\r\n|\n|\r')) {
        if ([string]::IsNullOrWhiteSpace($line)) { continue }
        $p = $line -split ([string][char]9), 4
        if ($p.Count -ne 4) { throw "Cannot parse remote Release asset: $line" }
        $map[$p[0]] = [pscustomobject]@{
            Name=$p[0]; Size=[int64]$p[1]; Digest=$p[2]; State=$p[3]
        }
    }
    $map
}

function Get-DraftRelease {
    $endpoint = "repos/$Repository/releases/tags/$ReleaseTag"
    $r = Invoke-Gh @('api',$endpoint) -AllowFailure
    if ($r.ExitCode -eq 0) {
        $release = $r.Text | ConvertFrom-Json
    } elseif ($r.Text -match 'HTTP 404|Not Found') {
        $notes = 'DRAFT — NOT PUBLISHED. Original HistData XAUUSD monthly tick archives. Only file inventory and transport SHA-256 are checked at this stage. Tick-content QA and redistribution-permission review are pending. Do not publish before both gates pass.'
        $null = Invoke-Gh @('release','create',$ReleaseTag,'--draft','--title','HistData XAUUSD Tick Archives (Unreviewed Source Data)','--notes',$notes,'--repo',$Repository)
        $r = Invoke-Gh @('api',$endpoint)
        $release = $r.Text | ConvertFrom-Json
    } else {
        throw "Cannot inspect Release: $($r.Text)"
    }
    if (-not $release.draft) { throw "Release $ReleaseTag is published. Refusing to modify a public Release; select a new draft tag." }
    $release
}

function Upload-One([string]$Path, [int64]$ReleaseId) {
    $name = [IO.Path]::GetFileName($Path)
    $bytes = (Get-Item -LiteralPath $Path).Length
    if ($bytes -ge $MaxAssetBytes) { throw "$name is not below GitHub's 2 GiB per-asset limit." }
    $sha = Get-Sha256 $Path
    for ($tryNo=1; $tryNo -le $RetryCount; $tryNo++) {
        $assets = Get-Assets $ReleaseId
        if ($assets.ContainsKey($name)) {
            $a = $assets[$name]
            if (($a.State -eq 'uploaded') -and ($a.Size -eq $bytes) -and ($a.Digest -eq "sha256:$sha")) {
                Write-Host "SKIP verified: $name"
                return
            }
            if ($a.State -eq 'starter') {
                Write-Warning "Removing incomplete upload: $name"
                $null = Invoke-Gh @('release','delete-asset',$ReleaseTag,$name,'--yes','--repo',$Repository)
                Start-Sleep -Seconds 2
                continue
            }
            throw "Remote asset $name exists but SHA-256/size differs. It was not overwritten."
        }

        Write-Host "Upload $tryNo/$RetryCount : $name ($bytes bytes)"
        $u = Invoke-Gh @('release','upload',$ReleaseTag,$Path,'--repo',$Repository) -AllowFailure
        if ($u.ExitCode -ne 0) {
            Write-Warning $u.Text
            Start-Sleep -Seconds ([Math]::Min(15,3*$tryNo))
            continue
        }

        for ($poll=0; $poll -lt 8; $poll++) {
            Start-Sleep -Seconds 2
            $assets = Get-Assets $ReleaseId
            if ($assets.ContainsKey($name)) {
                $a = $assets[$name]
                if (($a.State -eq 'uploaded') -and ($a.Size -eq $bytes) -and ($a.Digest -eq "sha256:$sha")) {
                    Write-Host "VERIFIED: $name sha256=$sha"
                    return
                }
                if (($a.State -eq 'uploaded') -and (($a.Size -ne $bytes) -or ($a.Digest -ne "sha256:$sha"))) {
                    throw "GitHub digest mismatch for $name."
                }
                if ($a.State -eq 'starter') { break }
            }
        }
        Write-Warning "Upload not yet digest-verified: $name"
    }
    throw "Upload/verification failed for $name. Rerun the same command to resume."
}

# Scan the YEAR/TickData or YEAR/Tick Data hierarchy; do not modify source files.
$root = (Resolve-Path -LiteralPath $RootPath).Path
$years = @(Get-ChildItem -LiteralPath $root -Directory | Where-Object { $_.Name -match '^\d{4}$' })
if ($years.Count -eq 0) { throw 'RootPath must contain four-digit year folders such as 2009, 2010, and 2011.' }

$rows = New-Object System.Collections.Generic.List[object]
$ignored = 0
foreach ($yearDir in $years) {
    $tickDirs = @(Get-ChildItem -LiteralPath $yearDir.FullName -Directory | Where-Object { ($_.Name -replace '\s','') -ieq 'TickData' })
    foreach ($tickDir in $tickDirs) {
        foreach ($f in (Get-ChildItem -LiteralPath $tickDir.FullName -File -Recurse)) {
            $m = [regex]::Match($f.Name,'^HISTDATA_COM_ASCII_XAUUSD_T(?<Ym>\d{6})(?:\.[A-Za-z0-9]{1,10})?$')
            if (-not $m.Success) { $ignored++; continue }
            $ym = $m.Groups['Ym'].Value
            $yy = [int]$ym.Substring(0,4)
            $mm = [int]$ym.Substring(4,2)
            if (($mm -lt 1) -or ($mm -gt 12)) { throw "Invalid month in $($f.Name)." }
            if ($yy -ne [int]$yearDir.Name) { throw "Year folder mismatch: $($yearDir.Name) contains $($f.Name)." }
            if ($f.Length -ge $MaxAssetBytes) { throw "$($f.FullName) is not below GitHub's 2 GiB asset limit." }
            $prefix = $root.TrimEnd([char[]]@('\','/')) + [IO.Path]::DirectorySeparatorChar
            $rel = $f.FullName.Substring($prefix.Length).Replace('\','/')
            $rows.Add([pscustomobject]@{ YearMonth=$ym; Year=$yy; Month=$mm; RelativePath=$rel; AssetName=$f.Name; FullName=$f.FullName; Bytes=[int64]$f.Length })
        }
    }
}
if ($rows.Count -eq 0) { throw 'No files matching HISTDATA_COM_ASCII_XAUUSD_TYYYYMM found under YEAR/TickData or YEAR/Tick Data.' }
$dups = @($rows | Group-Object YearMonth | Where-Object { $_.Count -gt 1 })
if ($dups.Count -gt 0) { throw ('Duplicate month(s): ' + (($dups | ForEach-Object { $_.Name }) -join ', ')) }
$nameDups = @($rows | Group-Object AssetName | Where-Object { $_.Count -gt 1 })
if ($nameDups.Count -gt 0) { throw 'Duplicate Release asset file names found.' }
$rows = @($rows | Sort-Object YearMonth)

$present = @{}
foreach ($r in $rows) { $present[$r.YearMonth] = $true }
$first = [DateTime]::ParseExact($rows[0].YearMonth+'01','yyyyMMdd',[Globalization.CultureInfo]::InvariantCulture)
$last = [DateTime]::ParseExact($rows[$rows.Count-1].YearMonth+'01','yyyyMMdd',[Globalization.CultureInfo]::InvariantCulture)
$missing = New-Object System.Collections.Generic.List[string]
$cur = $first
while ($cur -le $last) {
    $k = $cur.ToString('yyyyMM',[Globalization.CultureInfo]::InvariantCulture)
    if (-not $present.ContainsKey($k)) { $missing.Add($k) }
    $cur = $cur.AddMonths(1)
}
$total = [int64](($rows | Measure-Object -Property Bytes -Sum).Sum)
if ($rows.Count + 2 -gt 1000) { throw 'GitHub allows at most 1000 assets per Release including manifest and summary.' }
if ($Upload) {
    if (-not (Get-Command gh -ErrorAction SilentlyContinue)) { throw 'Install GitHub CLI (gh) before using -Upload.' }
    $null = Invoke-Gh @('auth','status','--hostname','github.com')
}

New-Item -ItemType Directory -Path $ReportDirectory -Force | Out-Null
$report = (Resolve-Path -LiteralPath $ReportDirectory).Path
$manifest = Join-Path $report $ManifestName
$summary = Join-Path $report $SummaryName

Write-Host 'HISTDATA XAUUSD INVENTORY'
Write-Host "Files/months: $($rows.Count); range: $($rows[0].YearMonth)-$($rows[$rows.Count-1].YearMonth)"
Write-Host "Total bytes: $total; missing months in range: $($missing.Count); ignored files: $ignored"
if ($missing.Count -gt 0) { Write-Warning ('Missing YYYYMM: ' + ($missing -join ', ')) }
Write-Host 'Tick-content QA: NOT RUN in this upload stage.'

$manifestRows = New-Object System.Collections.Generic.List[object]
foreach ($r in $rows) {
    $hash = Get-Sha256 $r.FullName
    $manifestRows.Add([pscustomobject]@{ YearMonth=$r.YearMonth; Year=$r.Year; Month=$r.Month; RelativePath=$r.RelativePath; AssetName=$r.AssetName; Bytes=$r.Bytes; SHA256=$hash })
    Write-Host "HASHED $($r.YearMonth) $hash"
}
$manifestRows | Export-Csv -LiteralPath $manifest -NoTypeInformation -Encoding UTF8

$state = if ($Upload) { 'DRAFT / NOT PUBLISHED' } else { 'LOCAL INVENTORY ONLY / NOT UPLOADED' }
$summaryLines = @(
    "Status: $state",
    'Tick-content QA: NOT RUN',
    'Redistribution permission: NOT VERIFIED',
    "Repository: $Repository",
    "Planned Release tag: $ReleaseTag",
    "First month: $($rows[0].YearMonth)",
    "Last month: $($rows[$rows.Count-1].YearMonth)",
    "Monthly files: $($rows.Count)",
    "Total bytes: $total",
    "Missing months: $($missing.Count)",
    "Ignored files: $ignored",
    'Original source archives are not modified; this report records inventory and SHA-256 only.'
)
if ($missing.Count -gt 0) { $summaryLines += 'Missing YYYYMM: ' + ($missing -join ', ') }
[IO.File]::WriteAllLines($summary,$summaryLines,(New-Object System.Text.UTF8Encoding($false)))
Write-Host "Manifest: $manifest"
Write-Host "Summary: $summary"

if (-not $Upload) {
    Write-Host 'SCAN ONLY: no Release was created and no data was uploaded. Review the reports, then rerun with -Upload.'
    return
}

$assetsToUpload = New-Object System.Collections.Generic.List[string]
foreach ($r in $rows) { $assetsToUpload.Add($r.FullName) }
$assetsToUpload.Add($manifest)
$assetsToUpload.Add($summary)

$release = Get-DraftRelease
Write-Host "Draft Release: $($release.html_url)"
foreach ($local in $assetsToUpload) { Upload-One -Path $local -ReleaseId ([int64]$release.id) }

$remote = Get-Assets ([int64]$release.id)
foreach ($local in $assetsToUpload) {
    $n = [IO.Path]::GetFileName($local)
    $h = Get-Sha256 $local
    $b = (Get-Item -LiteralPath $local).Length
    if (-not $remote.ContainsKey($n)) { throw "Final verification missing asset $n." }
    $a = $remote[$n]
    if (($a.State -ne 'uploaded') -or ($a.Size -ne $b) -or ($a.Digest -ne "sha256:$h")) { throw "Final SHA-256 verification failed for $n." }
}
Write-Host 'UPLOAD COMPLETE: all assets match GitHub-reported size and SHA-256.'
Write-Host 'Release remains Draft. Tick-content QA and redistribution permission review are still required before publication.'
Write-Host "Release URL: $($release.html_url)"
)
        })
        if (($data.Count -eq 0) -and ($all.Count -eq 1)) { $data = $all }
        if ($data.Count -ne 1) {
            $archive.Dispose()
            throw "آرشیو $([IO.Path]::GetFileName($Path)) باید دقیقاً یک فایل داده داشته باشد؛ تعداد: $($data.Count)"
        }
        $entry = $data[0]
        $stream = $entry.Open()
        $archiveEntries = $archive.Entries.Count
        $entryName = $entry.FullName
        $uncompressedBytes = [int64]$entry.Length
        $archiveType = 'ZIP'
    }
    else {
        $stream = [IO.File]::OpenRead($Path)
        $archiveEntries = 1
        $entryName = [IO.Path]::GetFileName($Path)
        $uncompressedBytes = (Get-Item -LiteralPath $Path).Length
        $archiveType = 'PLAIN_TEXT'
    }

    $metrics = @{
        PhysicalLines=[int64]0; HeaderLines=[int64]0; ParsedTicks=[int64]0
        MalformedRows=[int64]0; BadPriceRows=[int64]0; NegativeSpreadRows=[int64]0
        DuplicateTimestamps=[int64]0; OutOfOrderTimestamps=[int64]0
        GapsOver5Minutes=[int64]0; GapsOver1Hour=[int64]0; GapsOver24Hours=[int64]0
        MaxGapSeconds=[double]0; FirstLocal=''; LastLocal=''; FirstUTC=''; LastUTC=''
    }
    $formats = @('yyyyMMdd HHmmssfff','yyyyMMdd HHmmssff','yyyyMMdd HHmmss','yyyyMMddHHmmssfff')
    $reader = [IO.StreamReader]::new($stream,[Text.Encoding]::ASCII,$true,65536,$true)
    $previous = $null
    $first = $null
    $last = $null
    try {
        while ($null -ne ($line = $reader.ReadLine())) {
            $metrics.PhysicalLines++
            $line = $line.Trim()
            if ([string]::IsNullOrWhiteSpace($line)) { continue }
            if ($line.StartsWith('#')) { $metrics.HeaderLines++; continue }
            if (($metrics.PhysicalLines -eq 1) -and ($line -match '(?i)datetime|timestamp|date|time|bid|ask|volume')) {
                $metrics.HeaderLines++
                continue
            }
            $parts = $line.Split(',')
            if ($parts.Count -lt 4) { $metrics.MalformedRows++; continue }
            $dt = [datetime]::MinValue
            $dateOK = [datetime]::TryParseExact($parts[0].Trim().Trim('"'),$formats,
                [Globalization.CultureInfo]::InvariantCulture,[Globalization.DateTimeStyles]::None,[ref]$dt)
            if (-not $dateOK) { $metrics.MalformedRows++; continue }
            $bid = 0.0; $ask = 0.0
            $bidOK = [double]::TryParse($parts[1].Trim().Trim('"'),[Globalization.NumberStyles]::Float,
                [Globalization.CultureInfo]::InvariantCulture,[ref]$bid)
            $askOK = [double]::TryParse($parts[2].Trim().Trim('"'),[Globalization.NumberStyles]::Float,
                [Globalization.CultureInfo]::InvariantCulture,[ref]$ask)
            if (-not ($bidOK -and $askOK)) { $metrics.MalformedRows++; continue }
            $metrics.ParsedTicks++
            if ([double]::IsNaN($bid) -or [double]::IsInfinity($bid) -or
                [double]::IsNaN($ask) -or [double]::IsInfinity($ask) -or $bid -le 0 -or $ask -le 0) {
                $metrics.BadPriceRows++
            }
            if ($ask -lt $bid) { $metrics.NegativeSpreadRows++ }
            if ($null -eq $first) { $first = $dt }
            if ($null -ne $previous) {
                $gap = ($dt - $previous).TotalSeconds
                if ($gap -eq 0) { $metrics.DuplicateTimestamps++ }
                elseif ($gap -lt 0) { $metrics.OutOfOrderTimestamps++ }
                else {
                    if ($gap -gt $metrics.MaxGapSeconds) { $metrics.MaxGapSeconds = $gap }
                    if ($gap -gt 300) { $metrics.GapsOver5Minutes++ }
                    if ($gap -gt 3600) { $metrics.GapsOver1Hour++ }
                    if ($gap -gt 86400) { $metrics.GapsOver24Hours++ }
                }
            }
            $previous = $dt
            $last = $dt
        }
    }
    finally {
        $reader.Dispose()
        $stream.Dispose()
        if ($null -ne $archive) { $archive.Dispose() }
    }
    if ($metrics.ParsedTicks -eq 0) { throw "هیچ Tick قابل‌خواندنی در $Path پیدا نشد." }
    $metrics.FirstLocal = $first.ToString('yyyy-MM-dd HH:mm:ss.fff',[Globalization.CultureInfo]::InvariantCulture)
    $metrics.LastLocal = $last.ToString('yyyy-MM-dd HH:mm:ss.fff',[Globalization.CultureInfo]::InvariantCulture)
    # HistData uses fixed EST (UTC-5), without DST.
    $metrics.FirstUTC = $first.AddHours(5).ToString('yyyy-MM-dd HH:mm:ss.fff',[Globalization.CultureInfo]::InvariantCulture) + 'Z'
    $metrics.LastUTC = $last.AddHours(5).ToString('yyyy-MM-dd HH:mm:ss.fff',[Globalization.CultureInfo]::InvariantCulture) + 'Z'
    $status = 'PASS'
    if ($metrics.MalformedRows -gt 0 -or $metrics.BadPriceRows -gt 0 -or
        $metrics.NegativeSpreadRows -gt 0 -or $metrics.OutOfOrderTimestamps -gt 0) { $status = 'WARN' }
    [pscustomobject]@{
        ArchiveType=$archiveType; ArchiveEntries=$archiveEntries; DataEntry=$entryName
        UncompressedBytes=$uncompressedBytes; Metrics=[pscustomobject]$metrics; QAStatus=$status
    }
}

function Get-Sha256([string]$Path) {
    (Get-FileHash -LiteralPath $Path -Algorithm SHA256).Hash.ToLowerInvariant()
}

function Get-Assets([int64]$ReleaseId) {
    $jq = '.[] | [.name, (.size|tostring), (.digest // ""), (.state // "")] | @tsv'
    $r = Invoke-Gh @('api',"repos/$Repository/releases/$ReleaseId/assets?per_page=100",'--paginate','--jq',$jq)
    $map = @{}
    foreach ($line in ($r.Text -split '\r\n|\n|\r')) {
        if ([string]::IsNullOrWhiteSpace($line)) { continue }
        $p = $line -split ([string][char]9), 4
        if ($p.Count -ne 4) { throw "Cannot parse remote Release asset: $line" }
        $map[$p[0]] = [pscustomobject]@{
            Name=$p[0]; Size=[int64]$p[1]; Digest=$p[2]; State=$p[3]
        }
    }
    $map
}

function Get-DraftRelease {
    $endpoint = "repos/$Repository/releases/tags/$ReleaseTag"
    $r = Invoke-Gh @('api',$endpoint) -AllowFailure
    if ($r.ExitCode -eq 0) {
        $release = $r.Text | ConvertFrom-Json
    } elseif ($r.Text -match 'HTTP 404|Not Found') {
        $notes = 'DRAFT — NOT PUBLISHED. Original HistData XAUUSD monthly tick archives. Only file inventory and transport SHA-256 are checked at this stage. Tick-content QA and redistribution-permission review are pending. Do not publish before both gates pass.'
        $null = Invoke-Gh @('release','create',$ReleaseTag,'--draft','--title','HistData XAUUSD Tick Archives (Unreviewed Source Data)','--notes',$notes,'--repo',$Repository)
        $r = Invoke-Gh @('api',$endpoint)
        $release = $r.Text | ConvertFrom-Json
    } else {
        throw "Cannot inspect Release: $($r.Text)"
    }
    if (-not $release.draft) { throw "Release $ReleaseTag is published. Refusing to modify a public Release; select a new draft tag." }
    $release
}

function Upload-One([string]$Path, [int64]$ReleaseId) {
    $name = [IO.Path]::GetFileName($Path)
    $bytes = (Get-Item -LiteralPath $Path).Length
    if ($bytes -ge $MaxAssetBytes) { throw "$name is not below GitHub's 2 GiB per-asset limit." }
    $sha = Get-Sha256 $Path
    for ($tryNo=1; $tryNo -le $RetryCount; $tryNo++) {
        $assets = Get-Assets $ReleaseId
        if ($assets.ContainsKey($name)) {
            $a = $assets[$name]
            if (($a.State -eq 'uploaded') -and ($a.Size -eq $bytes) -and ($a.Digest -eq "sha256:$sha")) {
                Write-Host "SKIP verified: $name"
                return
            }
            if ($a.State -eq 'starter') {
                Write-Warning "Removing incomplete upload: $name"
                $null = Invoke-Gh @('release','delete-asset',$ReleaseTag,$name,'--yes','--repo',$Repository)
                Start-Sleep -Seconds 2
                continue
            }
            throw "Remote asset $name exists but SHA-256/size differs. It was not overwritten."
        }

        Write-Host "Upload $tryNo/$RetryCount : $name ($bytes bytes)"
        $u = Invoke-Gh @('release','upload',$ReleaseTag,$Path,'--repo',$Repository) -AllowFailure
        if ($u.ExitCode -ne 0) {
            Write-Warning $u.Text
            Start-Sleep -Seconds ([Math]::Min(15,3*$tryNo))
            continue
        }

        for ($poll=0; $poll -lt 8; $poll++) {
            Start-Sleep -Seconds 2
            $assets = Get-Assets $ReleaseId
            if ($assets.ContainsKey($name)) {
                $a = $assets[$name]
                if (($a.State -eq 'uploaded') -and ($a.Size -eq $bytes) -and ($a.Digest -eq "sha256:$sha")) {
                    Write-Host "VERIFIED: $name sha256=$sha"
                    return
                }
                if (($a.State -eq 'uploaded') -and (($a.Size -ne $bytes) -or ($a.Digest -ne "sha256:$sha"))) {
                    throw "GitHub digest mismatch for $name."
                }
                if ($a.State -eq 'starter') { break }
            }
        }
        Write-Warning "Upload not yet digest-verified: $name"
    }
    throw "Upload/verification failed for $name. Rerun the same command to resume."
}

# Scan the YEAR/TickData or YEAR/Tick Data hierarchy; do not modify source files.
$root = (Resolve-Path -LiteralPath $RootPath).Path
$years = @(Get-ChildItem -LiteralPath $root -Directory | Where-Object { $_.Name -match '^\d{4}$' })
if ($years.Count -eq 0) { throw 'RootPath must contain four-digit year folders such as 2009, 2010, and 2011.' }

$rows = New-Object System.Collections.Generic.List[object]
$ignored = 0
foreach ($yearDir in $years) {
    $tickDirs = @(Get-ChildItem -LiteralPath $yearDir.FullName -Directory | Where-Object { ($_.Name -replace '\s','') -ieq 'TickData' })
    foreach ($tickDir in $tickDirs) {
        foreach ($f in (Get-ChildItem -LiteralPath $tickDir.FullName -File -Recurse)) {
            $m = [regex]::Match($f.Name,'^HISTDATA_COM_ASCII_XAUUSD_T(?<Ym>\d{6})(?:\.[A-Za-z0-9]{1,10})?$')
            if (-not $m.Success) { $ignored++; continue }
            $ym = $m.Groups['Ym'].Value
            $yy = [int]$ym.Substring(0,4)
            $mm = [int]$ym.Substring(4,2)
            if (($mm -lt 1) -or ($mm -gt 12)) { throw "Invalid month in $($f.Name)." }
            if ($yy -ne [int]$yearDir.Name) { throw "Year folder mismatch: $($yearDir.Name) contains $($f.Name)." }
            if ($f.Length -ge $MaxAssetBytes) { throw "$($f.FullName) is not below GitHub's 2 GiB asset limit." }
            $prefix = $root.TrimEnd([char[]]@('\','/')) + [IO.Path]::DirectorySeparatorChar
            $rel = $f.FullName.Substring($prefix.Length).Replace('\','/')
            $rows.Add([pscustomobject]@{ YearMonth=$ym; Year=$yy; Month=$mm; RelativePath=$rel; AssetName=$f.Name; FullName=$f.FullName; Bytes=[int64]$f.Length })
        }
    }
}
if ($rows.Count -eq 0) { throw 'No files matching HISTDATA_COM_ASCII_XAUUSD_TYYYYMM found under YEAR/TickData or YEAR/Tick Data.' }
$dups = @($rows | Group-Object YearMonth | Where-Object { $_.Count -gt 1 })
if ($dups.Count -gt 0) { throw ('Duplicate month(s): ' + (($dups | ForEach-Object { $_.Name }) -join ', ')) }
$nameDups = @($rows | Group-Object AssetName | Where-Object { $_.Count -gt 1 })
if ($nameDups.Count -gt 0) { throw 'Duplicate Release asset file names found.' }
$rows = @($rows | Sort-Object YearMonth)

$present = @{}
foreach ($r in $rows) { $present[$r.YearMonth] = $true }
$first = [DateTime]::ParseExact($rows[0].YearMonth+'01','yyyyMMdd',[Globalization.CultureInfo]::InvariantCulture)
$last = [DateTime]::ParseExact($rows[$rows.Count-1].YearMonth+'01','yyyyMMdd',[Globalization.CultureInfo]::InvariantCulture)
$missing = New-Object System.Collections.Generic.List[string]
$cur = $first
while ($cur -le $last) {
    $k = $cur.ToString('yyyyMM',[Globalization.CultureInfo]::InvariantCulture)
    if (-not $present.ContainsKey($k)) { $missing.Add($k) }
    $cur = $cur.AddMonths(1)
}
$total = [int64](($rows | Measure-Object -Property Bytes -Sum).Sum)
if ($rows.Count + 2 -gt 1000) { throw 'GitHub allows at most 1000 assets per Release including manifest and summary.' }
if ($Upload) {
    if (-not (Get-Command gh -ErrorAction SilentlyContinue)) { throw 'Install GitHub CLI (gh) before using -Upload.' }
    $null = Invoke-Gh @('auth','status','--hostname','github.com')
}

New-Item -ItemType Directory -Path $ReportDirectory -Force | Out-Null
$report = (Resolve-Path -LiteralPath $ReportDirectory).Path
$manifest = Join-Path $report $ManifestName
$summary = Join-Path $report $SummaryName

Write-Host 'HISTDATA XAUUSD INVENTORY'
Write-Host "Files/months: $($rows.Count); range: $($rows[0].YearMonth)-$($rows[$rows.Count-1].YearMonth)"
Write-Host "Total bytes: $total; missing months in range: $($missing.Count); ignored files: $ignored"
if ($missing.Count -gt 0) { Write-Warning ('Missing YYYYMM: ' + ($missing -join ', ')) }
Write-Host 'Tick-content QA: NOT RUN in this upload stage.'

$manifestRows = New-Object System.Collections.Generic.List[object]
foreach ($r in $rows) {
    $hash = Get-Sha256 $r.FullName
    $manifestRows.Add([pscustomobject]@{ YearMonth=$r.YearMonth; Year=$r.Year; Month=$r.Month; RelativePath=$r.RelativePath; AssetName=$r.AssetName; Bytes=$r.Bytes; SHA256=$hash })
    Write-Host "HASHED $($r.YearMonth) $hash"
}
$manifestRows | Export-Csv -LiteralPath $manifest -NoTypeInformation -Encoding UTF8

$state = if ($Upload) { 'DRAFT / NOT PUBLISHED' } else { 'LOCAL INVENTORY ONLY / NOT UPLOADED' }
$summaryLines = @(
    "Status: $state",
    'Tick-content QA: NOT RUN',
    'Redistribution permission: NOT VERIFIED',
    "Repository: $Repository",
    "Planned Release tag: $ReleaseTag",
    "First month: $($rows[0].YearMonth)",
    "Last month: $($rows[$rows.Count-1].YearMonth)",
    "Monthly files: $($rows.Count)",
    "Total bytes: $total",
    "Missing months: $($missing.Count)",
    "Ignored files: $ignored",
    'Original source archives are not modified; this report records inventory and SHA-256 only.'
)
if ($missing.Count -gt 0) { $summaryLines += 'Missing YYYYMM: ' + ($missing -join ', ') }
[IO.File]::WriteAllLines($summary,$summaryLines,(New-Object System.Text.UTF8Encoding($false)))
Write-Host "Manifest: $manifest"
Write-Host "Summary: $summary"

if (-not $Upload) {
    Write-Host 'SCAN ONLY: no Release was created and no data was uploaded. Review the reports, then rerun with -Upload.'
    return
}

$assetsToUpload = New-Object System.Collections.Generic.List[string]
foreach ($r in $rows) { $assetsToUpload.Add($r.FullName) }
$assetsToUpload.Add($manifest)
$assetsToUpload.Add($summary)

$release = Get-DraftRelease
Write-Host "Draft Release: $($release.html_url)"
foreach ($local in $assetsToUpload) { Upload-One -Path $local -ReleaseId ([int64]$release.id) }

$remote = Get-Assets ([int64]$release.id)
foreach ($local in $assetsToUpload) {
    $n = [IO.Path]::GetFileName($local)
    $h = Get-Sha256 $local
    $b = (Get-Item -LiteralPath $local).Length
    if (-not $remote.ContainsKey($n)) { throw "Final verification missing asset $n." }
    $a = $remote[$n]
    if (($a.State -ne 'uploaded') -or ($a.Size -ne $b) -or ($a.Digest -ne "sha256:$h")) { throw "Final SHA-256 verification failed for $n." }
}
Write-Host 'UPLOAD COMPLETE: all assets match GitHub-reported size and SHA-256.'
Write-Host 'Release remains Draft. Tick-content QA and redistribution permission review are still required before publication.'
Write-Host "Release URL: $($release.html_url)"
) { $root = Split-Path -Parent $root }
if (@(Get-ChildItem -LiteralPath $root -Directory | Where-Object { $_.Name -match '^\d{4}
$years = @(Get-ChildItem -LiteralPath $root -Directory | Where-Object { $_.Name -match '^\d{4}$' })
if ($years.Count -eq 0) { throw 'RootPath must contain four-digit year folders such as 2009, 2010, and 2011.' }

$rows = New-Object System.Collections.Generic.List[object]
$ignored = 0
foreach ($yearDir in $years) {
    $tickDirs = @(Get-ChildItem -LiteralPath $yearDir.FullName -Directory | Where-Object { ($_.Name -replace '\s','') -ieq 'TickData' })
    foreach ($tickDir in $tickDirs) {
        foreach ($f in (Get-ChildItem -LiteralPath $tickDir.FullName -File -Recurse)) {
            $m = [regex]::Match($f.Name,'^HISTDATA_COM_ASCII_XAUUSD_T(?<Ym>\d{6})(?:\.[A-Za-z0-9]{1,10})?$')
            if (-not $m.Success) { $ignored++; continue }
            $ym = $m.Groups['Ym'].Value
            $yy = [int]$ym.Substring(0,4)
            $mm = [int]$ym.Substring(4,2)
            if (($mm -lt 1) -or ($mm -gt 12)) { throw "Invalid month in $($f.Name)." }
            if ($yy -ne [int]$yearDir.Name) { throw "Year folder mismatch: $($yearDir.Name) contains $($f.Name)." }
            if ($f.Length -ge $MaxAssetBytes) { throw "$($f.FullName) is not below GitHub's 2 GiB asset limit." }
            $prefix = $root.TrimEnd([char[]]@('\','/')) + [IO.Path]::DirectorySeparatorChar
            $rel = $f.FullName.Substring($prefix.Length).Replace('\','/')
            $rows.Add([pscustomobject]@{ YearMonth=$ym; Year=$yy; Month=$mm; RelativePath=$rel; AssetName=$f.Name; FullName=$f.FullName; Bytes=[int64]$f.Length })
        }
    }
}
if ($rows.Count -eq 0) { throw 'No files matching HISTDATA_COM_ASCII_XAUUSD_TYYYYMM found under YEAR/TickData or YEAR/Tick Data.' }
$dups = @($rows | Group-Object YearMonth | Where-Object { $_.Count -gt 1 })
if ($dups.Count -gt 0) { throw ('Duplicate month(s): ' + (($dups | ForEach-Object { $_.Name }) -join ', ')) }
$nameDups = @($rows | Group-Object AssetName | Where-Object { $_.Count -gt 1 })
if ($nameDups.Count -gt 0) { throw 'Duplicate Release asset file names found.' }
$rows = @($rows | Sort-Object YearMonth)

$present = @{}
foreach ($r in $rows) { $present[$r.YearMonth] = $true }
$first = [DateTime]::ParseExact($rows[0].YearMonth+'01','yyyyMMdd',[Globalization.CultureInfo]::InvariantCulture)
$last = [DateTime]::ParseExact($rows[$rows.Count-1].YearMonth+'01','yyyyMMdd',[Globalization.CultureInfo]::InvariantCulture)
$missing = New-Object System.Collections.Generic.List[string]
$cur = $first
while ($cur -le $last) {
    $k = $cur.ToString('yyyyMM',[Globalization.CultureInfo]::InvariantCulture)
    if (-not $present.ContainsKey($k)) { $missing.Add($k) }
    $cur = $cur.AddMonths(1)
}
$total = [int64](($rows | Measure-Object -Property Bytes -Sum).Sum)
if ($rows.Count + 2 -gt 1000) { throw 'GitHub allows at most 1000 assets per Release including manifest and summary.' }
if ($Upload) {
    if (-not (Get-Command gh -ErrorAction SilentlyContinue)) { throw 'Install GitHub CLI (gh) before using -Upload.' }
    $null = Invoke-Gh @('auth','status','--hostname','github.com')
}

New-Item -ItemType Directory -Path $ReportDirectory -Force | Out-Null
$report = (Resolve-Path -LiteralPath $ReportDirectory).Path
$manifest = Join-Path $report $ManifestName
$summary = Join-Path $report $SummaryName

Write-Host 'HISTDATA XAUUSD INVENTORY'
Write-Host "Files/months: $($rows.Count); range: $($rows[0].YearMonth)-$($rows[$rows.Count-1].YearMonth)"
Write-Host "Total bytes: $total; missing months in range: $($missing.Count); ignored files: $ignored"
if ($missing.Count -gt 0) { Write-Warning ('Missing YYYYMM: ' + ($missing -join ', ')) }
Write-Host 'Tick-content QA: NOT RUN in this upload stage.'

$manifestRows = New-Object System.Collections.Generic.List[object]
foreach ($r in $rows) {
    $hash = Get-Sha256 $r.FullName
    $manifestRows.Add([pscustomobject]@{ YearMonth=$r.YearMonth; Year=$r.Year; Month=$r.Month; RelativePath=$r.RelativePath; AssetName=$r.AssetName; Bytes=$r.Bytes; SHA256=$hash })
    Write-Host "HASHED $($r.YearMonth) $hash"
}
$manifestRows | Export-Csv -LiteralPath $manifest -NoTypeInformation -Encoding UTF8

$state = if ($Upload) { 'DRAFT / NOT PUBLISHED' } else { 'LOCAL INVENTORY ONLY / NOT UPLOADED' }
$summaryLines = @(
    "Status: $state",
    'Tick-content QA: NOT RUN',
    'Redistribution permission: NOT VERIFIED',
    "Repository: $Repository",
    "Planned Release tag: $ReleaseTag",
    "First month: $($rows[0].YearMonth)",
    "Last month: $($rows[$rows.Count-1].YearMonth)",
    "Monthly files: $($rows.Count)",
    "Total bytes: $total",
    "Missing months: $($missing.Count)",
    "Ignored files: $ignored",
    'Original source archives are not modified; this report records inventory and SHA-256 only.'
)
if ($missing.Count -gt 0) { $summaryLines += 'Missing YYYYMM: ' + ($missing -join ', ') }
[IO.File]::WriteAllLines($summary,$summaryLines,(New-Object System.Text.UTF8Encoding($false)))
Write-Host "Manifest: $manifest"
Write-Host "Summary: $summary"

if (-not $Upload) {
    Write-Host 'SCAN ONLY: no Release was created and no data was uploaded. Review the reports, then rerun with -Upload.'
    return
}

$assetsToUpload = New-Object System.Collections.Generic.List[string]
foreach ($r in $rows) { $assetsToUpload.Add($r.FullName) }
$assetsToUpload.Add($manifest)
$assetsToUpload.Add($summary)

$release = Get-DraftRelease
Write-Host "Draft Release: $($release.html_url)"
foreach ($local in $assetsToUpload) { Upload-One -Path $local -ReleaseId ([int64]$release.id) }

$remote = Get-Assets ([int64]$release.id)
foreach ($local in $assetsToUpload) {
    $n = [IO.Path]::GetFileName($local)
    $h = Get-Sha256 $local
    $b = (Get-Item -LiteralPath $local).Length
    if (-not $remote.ContainsKey($n)) { throw "Final verification missing asset $n." }
    $a = $remote[$n]
    if (($a.State -ne 'uploaded') -or ($a.Size -ne $b) -or ($a.Digest -ne "sha256:$h")) { throw "Final SHA-256 verification failed for $n." }
}
Write-Host 'UPLOAD COMPLETE: all assets match GitHub-reported size and SHA-256.'
Write-Host 'Release remains Draft. Tick-content QA and redistribution permission review are still required before publication.'
Write-Host "Release URL: $($release.html_url)"
) -or ($_.Name -match '^HISTDATA_COM_ASCII_XAUUSD_T\\d{6}
    (Get-FileHash -LiteralPath $Path -Algorithm SHA256).Hash.ToLowerInvariant()
}

function Get-Assets([int64]$ReleaseId) {
    $jq = '.[] | [.name, (.size|tostring), (.digest // ""), (.state // "")] | @tsv'
    $r = Invoke-Gh @('api',"repos/$Repository/releases/$ReleaseId/assets?per_page=100",'--paginate','--jq',$jq)
    $map = @{}
    foreach ($line in ($r.Text -split '\r\n|\n|\r')) {
        if ([string]::IsNullOrWhiteSpace($line)) { continue }
        $p = $line -split ([string][char]9), 4
        if ($p.Count -ne 4) { throw "Cannot parse remote Release asset: $line" }
        $map[$p[0]] = [pscustomobject]@{
            Name=$p[0]; Size=[int64]$p[1]; Digest=$p[2]; State=$p[3]
        }
    }
    $map
}

function Get-DraftRelease {
    $endpoint = "repos/$Repository/releases/tags/$ReleaseTag"
    $r = Invoke-Gh @('api',$endpoint) -AllowFailure
    if ($r.ExitCode -eq 0) {
        $release = $r.Text | ConvertFrom-Json
    } elseif ($r.Text -match 'HTTP 404|Not Found') {
        $notes = 'DRAFT — NOT PUBLISHED. Original HistData XAUUSD monthly tick archives. Only file inventory and transport SHA-256 are checked at this stage. Tick-content QA and redistribution-permission review are pending. Do not publish before both gates pass.'
        $null = Invoke-Gh @('release','create',$ReleaseTag,'--draft','--title','HistData XAUUSD Tick Archives (Unreviewed Source Data)','--notes',$notes,'--repo',$Repository)
        $r = Invoke-Gh @('api',$endpoint)
        $release = $r.Text | ConvertFrom-Json
    } else {
        throw "Cannot inspect Release: $($r.Text)"
    }
    if (-not $release.draft) { throw "Release $ReleaseTag is published. Refusing to modify a public Release; select a new draft tag." }
    $release
}

function Upload-One([string]$Path, [int64]$ReleaseId) {
    $name = [IO.Path]::GetFileName($Path)
    $bytes = (Get-Item -LiteralPath $Path).Length
    if ($bytes -ge $MaxAssetBytes) { throw "$name is not below GitHub's 2 GiB per-asset limit." }
    $sha = Get-Sha256 $Path
    for ($tryNo=1; $tryNo -le $RetryCount; $tryNo++) {
        $assets = Get-Assets $ReleaseId
        if ($assets.ContainsKey($name)) {
            $a = $assets[$name]
            if (($a.State -eq 'uploaded') -and ($a.Size -eq $bytes) -and ($a.Digest -eq "sha256:$sha")) {
                Write-Host "SKIP verified: $name"
                return
            }
            if ($a.State -eq 'starter') {
                Write-Warning "Removing incomplete upload: $name"
                $null = Invoke-Gh @('release','delete-asset',$ReleaseTag,$name,'--yes','--repo',$Repository)
                Start-Sleep -Seconds 2
                continue
            }
            throw "Remote asset $name exists but SHA-256/size differs. It was not overwritten."
        }

        Write-Host "Upload $tryNo/$RetryCount : $name ($bytes bytes)"
        $u = Invoke-Gh @('release','upload',$ReleaseTag,$Path,'--repo',$Repository) -AllowFailure
        if ($u.ExitCode -ne 0) {
            Write-Warning $u.Text
            Start-Sleep -Seconds ([Math]::Min(15,3*$tryNo))
            continue
        }

        for ($poll=0; $poll -lt 8; $poll++) {
            Start-Sleep -Seconds 2
            $assets = Get-Assets $ReleaseId
            if ($assets.ContainsKey($name)) {
                $a = $assets[$name]
                if (($a.State -eq 'uploaded') -and ($a.Size -eq $bytes) -and ($a.Digest -eq "sha256:$sha")) {
                    Write-Host "VERIFIED: $name sha256=$sha"
                    return
                }
                if (($a.State -eq 'uploaded') -and (($a.Size -ne $bytes) -or ($a.Digest -ne "sha256:$sha"))) {
                    throw "GitHub digest mismatch for $name."
                }
                if ($a.State -eq 'starter') { break }
            }
        }
        Write-Warning "Upload not yet digest-verified: $name"
    }
    throw "Upload/verification failed for $name. Rerun the same command to resume."
}

# Scan the YEAR/TickData or YEAR/Tick Data hierarchy; do not modify source files.
$root = (Resolve-Path -LiteralPath $RootPath).Path
$years = @(Get-ChildItem -LiteralPath $root -Directory | Where-Object { $_.Name -match '^\d{4}$' })
if ($years.Count -eq 0) { throw 'RootPath must contain four-digit year folders such as 2009, 2010, and 2011.' }

$rows = New-Object System.Collections.Generic.List[object]
$ignored = 0
foreach ($yearDir in $years) {
    $tickDirs = @(Get-ChildItem -LiteralPath $yearDir.FullName -Directory | Where-Object { ($_.Name -replace '\s','') -ieq 'TickData' })
    foreach ($tickDir in $tickDirs) {
        foreach ($f in (Get-ChildItem -LiteralPath $tickDir.FullName -File -Recurse)) {
            $m = [regex]::Match($f.Name,'^HISTDATA_COM_ASCII_XAUUSD_T(?<Ym>\d{6})(?:\.[A-Za-z0-9]{1,10})?$')
            if (-not $m.Success) { $ignored++; continue }
            $ym = $m.Groups['Ym'].Value
            $yy = [int]$ym.Substring(0,4)
            $mm = [int]$ym.Substring(4,2)
            if (($mm -lt 1) -or ($mm -gt 12)) { throw "Invalid month in $($f.Name)." }
            if ($yy -ne [int]$yearDir.Name) { throw "Year folder mismatch: $($yearDir.Name) contains $($f.Name)." }
            if ($f.Length -ge $MaxAssetBytes) { throw "$($f.FullName) is not below GitHub's 2 GiB asset limit." }
            $prefix = $root.TrimEnd([char[]]@('\','/')) + [IO.Path]::DirectorySeparatorChar
            $rel = $f.FullName.Substring($prefix.Length).Replace('\','/')
            $rows.Add([pscustomobject]@{ YearMonth=$ym; Year=$yy; Month=$mm; RelativePath=$rel; AssetName=$f.Name; FullName=$f.FullName; Bytes=[int64]$f.Length })
        }
    }
}
if ($rows.Count -eq 0) { throw 'No files matching HISTDATA_COM_ASCII_XAUUSD_TYYYYMM found under YEAR/TickData or YEAR/Tick Data.' }
$dups = @($rows | Group-Object YearMonth | Where-Object { $_.Count -gt 1 })
if ($dups.Count -gt 0) { throw ('Duplicate month(s): ' + (($dups | ForEach-Object { $_.Name }) -join ', ')) }
$nameDups = @($rows | Group-Object AssetName | Where-Object { $_.Count -gt 1 })
if ($nameDups.Count -gt 0) { throw 'Duplicate Release asset file names found.' }
$rows = @($rows | Sort-Object YearMonth)

$present = @{}
foreach ($r in $rows) { $present[$r.YearMonth] = $true }
$first = [DateTime]::ParseExact($rows[0].YearMonth+'01','yyyyMMdd',[Globalization.CultureInfo]::InvariantCulture)
$last = [DateTime]::ParseExact($rows[$rows.Count-1].YearMonth+'01','yyyyMMdd',[Globalization.CultureInfo]::InvariantCulture)
$missing = New-Object System.Collections.Generic.List[string]
$cur = $first
while ($cur -le $last) {
    $k = $cur.ToString('yyyyMM',[Globalization.CultureInfo]::InvariantCulture)
    if (-not $present.ContainsKey($k)) { $missing.Add($k) }
    $cur = $cur.AddMonths(1)
}
$total = [int64](($rows | Measure-Object -Property Bytes -Sum).Sum)
if ($rows.Count + 2 -gt 1000) { throw 'GitHub allows at most 1000 assets per Release including manifest and summary.' }
if ($Upload) {
    if (-not (Get-Command gh -ErrorAction SilentlyContinue)) { throw 'Install GitHub CLI (gh) before using -Upload.' }
    $null = Invoke-Gh @('auth','status','--hostname','github.com')
}

New-Item -ItemType Directory -Path $ReportDirectory -Force | Out-Null
$report = (Resolve-Path -LiteralPath $ReportDirectory).Path
$manifest = Join-Path $report $ManifestName
$summary = Join-Path $report $SummaryName

Write-Host 'HISTDATA XAUUSD INVENTORY'
Write-Host "Files/months: $($rows.Count); range: $($rows[0].YearMonth)-$($rows[$rows.Count-1].YearMonth)"
Write-Host "Total bytes: $total; missing months in range: $($missing.Count); ignored files: $ignored"
if ($missing.Count -gt 0) { Write-Warning ('Missing YYYYMM: ' + ($missing -join ', ')) }
Write-Host 'Tick-content QA: NOT RUN in this upload stage.'

$manifestRows = New-Object System.Collections.Generic.List[object]
foreach ($r in $rows) {
    $hash = Get-Sha256 $r.FullName
    $manifestRows.Add([pscustomobject]@{ YearMonth=$r.YearMonth; Year=$r.Year; Month=$r.Month; RelativePath=$r.RelativePath; AssetName=$r.AssetName; Bytes=$r.Bytes; SHA256=$hash })
    Write-Host "HASHED $($r.YearMonth) $hash"
}
$manifestRows | Export-Csv -LiteralPath $manifest -NoTypeInformation -Encoding UTF8

$state = if ($Upload) { 'DRAFT / NOT PUBLISHED' } else { 'LOCAL INVENTORY ONLY / NOT UPLOADED' }
$summaryLines = @(
    "Status: $state",
    'Tick-content QA: NOT RUN',
    'Redistribution permission: NOT VERIFIED',
    "Repository: $Repository",
    "Planned Release tag: $ReleaseTag",
    "First month: $($rows[0].YearMonth)",
    "Last month: $($rows[$rows.Count-1].YearMonth)",
    "Monthly files: $($rows.Count)",
    "Total bytes: $total",
    "Missing months: $($missing.Count)",
    "Ignored files: $ignored",
    'Original source archives are not modified; this report records inventory and SHA-256 only.'
)
if ($missing.Count -gt 0) { $summaryLines += 'Missing YYYYMM: ' + ($missing -join ', ') }
[IO.File]::WriteAllLines($summary,$summaryLines,(New-Object System.Text.UTF8Encoding($false)))
Write-Host "Manifest: $manifest"
Write-Host "Summary: $summary"

if (-not $Upload) {
    Write-Host 'SCAN ONLY: no Release was created and no data was uploaded. Review the reports, then rerun with -Upload.'
    return
}

$assetsToUpload = New-Object System.Collections.Generic.List[string]
foreach ($r in $rows) { $assetsToUpload.Add($r.FullName) }
$assetsToUpload.Add($manifest)
$assetsToUpload.Add($summary)

$release = Get-DraftRelease
Write-Host "Draft Release: $($release.html_url)"
foreach ($local in $assetsToUpload) { Upload-One -Path $local -ReleaseId ([int64]$release.id) }

$remote = Get-Assets ([int64]$release.id)
foreach ($local in $assetsToUpload) {
    $n = [IO.Path]::GetFileName($local)
    $h = Get-Sha256 $local
    $b = (Get-Item -LiteralPath $local).Length
    if (-not $remote.ContainsKey($n)) { throw "Final verification missing asset $n." }
    $a = $remote[$n]
    if (($a.State -ne 'uploaded') -or ($a.Size -ne $b) -or ($a.Digest -ne "sha256:$h")) { throw "Final SHA-256 verification failed for $n." }
}
Write-Host 'UPLOAD COMPLETE: all assets match GitHub-reported size and SHA-256.'
Write-Host 'Release remains Draft. Tick-content QA and redistribution permission review are still required before publication.'
Write-Host "Release URL: $($release.html_url)"
)
        })
        if (($data.Count -eq 0) -and ($all.Count -eq 1)) { $data = $all }
        if ($data.Count -ne 1) {
            $archive.Dispose()
            throw "آرشیو $([IO.Path]::GetFileName($Path)) باید دقیقاً یک فایل داده داشته باشد؛ تعداد: $($data.Count)"
        }
        $entry = $data[0]
        $stream = $entry.Open()
        $archiveEntries = $archive.Entries.Count
        $entryName = $entry.FullName
        $uncompressedBytes = [int64]$entry.Length
        $archiveType = 'ZIP'
    }
    else {
        $stream = [IO.File]::OpenRead($Path)
        $archiveEntries = 1
        $entryName = [IO.Path]::GetFileName($Path)
        $uncompressedBytes = (Get-Item -LiteralPath $Path).Length
        $archiveType = 'PLAIN_TEXT'
    }

    $metrics = @{
        PhysicalLines=[int64]0; HeaderLines=[int64]0; ParsedTicks=[int64]0
        MalformedRows=[int64]0; BadPriceRows=[int64]0; NegativeSpreadRows=[int64]0
        DuplicateTimestamps=[int64]0; OutOfOrderTimestamps=[int64]0
        GapsOver5Minutes=[int64]0; GapsOver1Hour=[int64]0; GapsOver24Hours=[int64]0
        MaxGapSeconds=[double]0; FirstLocal=''; LastLocal=''; FirstUTC=''; LastUTC=''
    }
    $formats = @('yyyyMMdd HHmmssfff','yyyyMMdd HHmmssff','yyyyMMdd HHmmss','yyyyMMddHHmmssfff')
    $reader = [IO.StreamReader]::new($stream,[Text.Encoding]::ASCII,$true,65536,$true)
    $previous = $null
    $first = $null
    $last = $null
    try {
        while ($null -ne ($line = $reader.ReadLine())) {
            $metrics.PhysicalLines++
            $line = $line.Trim()
            if ([string]::IsNullOrWhiteSpace($line)) { continue }
            if ($line.StartsWith('#')) { $metrics.HeaderLines++; continue }
            if (($metrics.PhysicalLines -eq 1) -and ($line -match '(?i)datetime|timestamp|date|time|bid|ask|volume')) {
                $metrics.HeaderLines++
                continue
            }
            $parts = $line.Split(',')
            if ($parts.Count -lt 4) { $metrics.MalformedRows++; continue }
            $dt = [datetime]::MinValue
            $dateOK = [datetime]::TryParseExact($parts[0].Trim().Trim('"'),$formats,
                [Globalization.CultureInfo]::InvariantCulture,[Globalization.DateTimeStyles]::None,[ref]$dt)
            if (-not $dateOK) { $metrics.MalformedRows++; continue }
            $bid = 0.0; $ask = 0.0
            $bidOK = [double]::TryParse($parts[1].Trim().Trim('"'),[Globalization.NumberStyles]::Float,
                [Globalization.CultureInfo]::InvariantCulture,[ref]$bid)
            $askOK = [double]::TryParse($parts[2].Trim().Trim('"'),[Globalization.NumberStyles]::Float,
                [Globalization.CultureInfo]::InvariantCulture,[ref]$ask)
            if (-not ($bidOK -and $askOK)) { $metrics.MalformedRows++; continue }
            $metrics.ParsedTicks++
            if ([double]::IsNaN($bid) -or [double]::IsInfinity($bid) -or
                [double]::IsNaN($ask) -or [double]::IsInfinity($ask) -or $bid -le 0 -or $ask -le 0) {
                $metrics.BadPriceRows++
            }
            if ($ask -lt $bid) { $metrics.NegativeSpreadRows++ }
            if ($null -eq $first) { $first = $dt }
            if ($null -ne $previous) {
                $gap = ($dt - $previous).TotalSeconds
                if ($gap -eq 0) { $metrics.DuplicateTimestamps++ }
                elseif ($gap -lt 0) { $metrics.OutOfOrderTimestamps++ }
                else {
                    if ($gap -gt $metrics.MaxGapSeconds) { $metrics.MaxGapSeconds = $gap }
                    if ($gap -gt 300) { $metrics.GapsOver5Minutes++ }
                    if ($gap -gt 3600) { $metrics.GapsOver1Hour++ }
                    if ($gap -gt 86400) { $metrics.GapsOver24Hours++ }
                }
            }
            $previous = $dt
            $last = $dt
        }
    }
    finally {
        $reader.Dispose()
        $stream.Dispose()
        if ($null -ne $archive) { $archive.Dispose() }
    }
    if ($metrics.ParsedTicks -eq 0) { throw "هیچ Tick قابل‌خواندنی در $Path پیدا نشد." }
    $metrics.FirstLocal = $first.ToString('yyyy-MM-dd HH:mm:ss.fff',[Globalization.CultureInfo]::InvariantCulture)
    $metrics.LastLocal = $last.ToString('yyyy-MM-dd HH:mm:ss.fff',[Globalization.CultureInfo]::InvariantCulture)
    # HistData uses fixed EST (UTC-5), without DST.
    $metrics.FirstUTC = $first.AddHours(5).ToString('yyyy-MM-dd HH:mm:ss.fff',[Globalization.CultureInfo]::InvariantCulture) + 'Z'
    $metrics.LastUTC = $last.AddHours(5).ToString('yyyy-MM-dd HH:mm:ss.fff',[Globalization.CultureInfo]::InvariantCulture) + 'Z'
    $status = 'PASS'
    if ($metrics.MalformedRows -gt 0 -or $metrics.BadPriceRows -gt 0 -or
        $metrics.NegativeSpreadRows -gt 0 -or $metrics.OutOfOrderTimestamps -gt 0) { $status = 'WARN' }
    [pscustomobject]@{
        ArchiveType=$archiveType; ArchiveEntries=$archiveEntries; DataEntry=$entryName
        UncompressedBytes=$uncompressedBytes; Metrics=[pscustomobject]$metrics; QAStatus=$status
    }
}

function Get-Sha256([string]$Path) {
    (Get-FileHash -LiteralPath $Path -Algorithm SHA256).Hash.ToLowerInvariant()
}

function Get-Assets([int64]$ReleaseId) {
    $jq = '.[] | [.name, (.size|tostring), (.digest // ""), (.state // "")] | @tsv'
    $r = Invoke-Gh @('api',"repos/$Repository/releases/$ReleaseId/assets?per_page=100",'--paginate','--jq',$jq)
    $map = @{}
    foreach ($line in ($r.Text -split '\r\n|\n|\r')) {
        if ([string]::IsNullOrWhiteSpace($line)) { continue }
        $p = $line -split ([string][char]9), 4
        if ($p.Count -ne 4) { throw "Cannot parse remote Release asset: $line" }
        $map[$p[0]] = [pscustomobject]@{
            Name=$p[0]; Size=[int64]$p[1]; Digest=$p[2]; State=$p[3]
        }
    }
    $map
}

function Get-DraftRelease {
    $endpoint = "repos/$Repository/releases/tags/$ReleaseTag"
    $r = Invoke-Gh @('api',$endpoint) -AllowFailure
    if ($r.ExitCode -eq 0) {
        $release = $r.Text | ConvertFrom-Json
    } elseif ($r.Text -match 'HTTP 404|Not Found') {
        $notes = 'DRAFT — NOT PUBLISHED. Original HistData XAUUSD monthly tick archives. Only file inventory and transport SHA-256 are checked at this stage. Tick-content QA and redistribution-permission review are pending. Do not publish before both gates pass.'
        $null = Invoke-Gh @('release','create',$ReleaseTag,'--draft','--title','HistData XAUUSD Tick Archives (Unreviewed Source Data)','--notes',$notes,'--repo',$Repository)
        $r = Invoke-Gh @('api',$endpoint)
        $release = $r.Text | ConvertFrom-Json
    } else {
        throw "Cannot inspect Release: $($r.Text)"
    }
    if (-not $release.draft) { throw "Release $ReleaseTag is published. Refusing to modify a public Release; select a new draft tag." }
    $release
}

function Upload-One([string]$Path, [int64]$ReleaseId) {
    $name = [IO.Path]::GetFileName($Path)
    $bytes = (Get-Item -LiteralPath $Path).Length
    if ($bytes -ge $MaxAssetBytes) { throw "$name is not below GitHub's 2 GiB per-asset limit." }
    $sha = Get-Sha256 $Path
    for ($tryNo=1; $tryNo -le $RetryCount; $tryNo++) {
        $assets = Get-Assets $ReleaseId
        if ($assets.ContainsKey($name)) {
            $a = $assets[$name]
            if (($a.State -eq 'uploaded') -and ($a.Size -eq $bytes) -and ($a.Digest -eq "sha256:$sha")) {
                Write-Host "SKIP verified: $name"
                return
            }
            if ($a.State -eq 'starter') {
                Write-Warning "Removing incomplete upload: $name"
                $null = Invoke-Gh @('release','delete-asset',$ReleaseTag,$name,'--yes','--repo',$Repository)
                Start-Sleep -Seconds 2
                continue
            }
            throw "Remote asset $name exists but SHA-256/size differs. It was not overwritten."
        }

        Write-Host "Upload $tryNo/$RetryCount : $name ($bytes bytes)"
        $u = Invoke-Gh @('release','upload',$ReleaseTag,$Path,'--repo',$Repository) -AllowFailure
        if ($u.ExitCode -ne 0) {
            Write-Warning $u.Text
            Start-Sleep -Seconds ([Math]::Min(15,3*$tryNo))
            continue
        }

        for ($poll=0; $poll -lt 8; $poll++) {
            Start-Sleep -Seconds 2
            $assets = Get-Assets $ReleaseId
            if ($assets.ContainsKey($name)) {
                $a = $assets[$name]
                if (($a.State -eq 'uploaded') -and ($a.Size -eq $bytes) -and ($a.Digest -eq "sha256:$sha")) {
                    Write-Host "VERIFIED: $name sha256=$sha"
                    return
                }
                if (($a.State -eq 'uploaded') -and (($a.Size -ne $bytes) -or ($a.Digest -ne "sha256:$sha"))) {
                    throw "GitHub digest mismatch for $name."
                }
                if ($a.State -eq 'starter') { break }
            }
        }
        Write-Warning "Upload not yet digest-verified: $name"
    }
    throw "Upload/verification failed for $name. Rerun the same command to resume."
}

# Scan the YEAR/TickData or YEAR/Tick Data hierarchy; do not modify source files.
$root = (Resolve-Path -LiteralPath $RootPath).Path
$years = @(Get-ChildItem -LiteralPath $root -Directory | Where-Object { $_.Name -match '^\d{4}$' })
if ($years.Count -eq 0) { throw 'RootPath must contain four-digit year folders such as 2009, 2010, and 2011.' }

$rows = New-Object System.Collections.Generic.List[object]
$ignored = 0
foreach ($yearDir in $years) {
    $tickDirs = @(Get-ChildItem -LiteralPath $yearDir.FullName -Directory | Where-Object { ($_.Name -replace '\s','') -ieq 'TickData' })
    foreach ($tickDir in $tickDirs) {
        foreach ($f in (Get-ChildItem -LiteralPath $tickDir.FullName -File -Recurse)) {
            $m = [regex]::Match($f.Name,'^HISTDATA_COM_ASCII_XAUUSD_T(?<Ym>\d{6})(?:\.[A-Za-z0-9]{1,10})?$')
            if (-not $m.Success) { $ignored++; continue }
            $ym = $m.Groups['Ym'].Value
            $yy = [int]$ym.Substring(0,4)
            $mm = [int]$ym.Substring(4,2)
            if (($mm -lt 1) -or ($mm -gt 12)) { throw "Invalid month in $($f.Name)." }
            if ($yy -ne [int]$yearDir.Name) { throw "Year folder mismatch: $($yearDir.Name) contains $($f.Name)." }
            if ($f.Length -ge $MaxAssetBytes) { throw "$($f.FullName) is not below GitHub's 2 GiB asset limit." }
            $prefix = $root.TrimEnd([char[]]@('\','/')) + [IO.Path]::DirectorySeparatorChar
            $rel = $f.FullName.Substring($prefix.Length).Replace('\','/')
            $rows.Add([pscustomobject]@{ YearMonth=$ym; Year=$yy; Month=$mm; RelativePath=$rel; AssetName=$f.Name; FullName=$f.FullName; Bytes=[int64]$f.Length })
        }
    }
}
if ($rows.Count -eq 0) { throw 'No files matching HISTDATA_COM_ASCII_XAUUSD_TYYYYMM found under YEAR/TickData or YEAR/Tick Data.' }
$dups = @($rows | Group-Object YearMonth | Where-Object { $_.Count -gt 1 })
if ($dups.Count -gt 0) { throw ('Duplicate month(s): ' + (($dups | ForEach-Object { $_.Name }) -join ', ')) }
$nameDups = @($rows | Group-Object AssetName | Where-Object { $_.Count -gt 1 })
if ($nameDups.Count -gt 0) { throw 'Duplicate Release asset file names found.' }
$rows = @($rows | Sort-Object YearMonth)

$present = @{}
foreach ($r in $rows) { $present[$r.YearMonth] = $true }
$first = [DateTime]::ParseExact($rows[0].YearMonth+'01','yyyyMMdd',[Globalization.CultureInfo]::InvariantCulture)
$last = [DateTime]::ParseExact($rows[$rows.Count-1].YearMonth+'01','yyyyMMdd',[Globalization.CultureInfo]::InvariantCulture)
$missing = New-Object System.Collections.Generic.List[string]
$cur = $first
while ($cur -le $last) {
    $k = $cur.ToString('yyyyMM',[Globalization.CultureInfo]::InvariantCulture)
    if (-not $present.ContainsKey($k)) { $missing.Add($k) }
    $cur = $cur.AddMonths(1)
}
$total = [int64](($rows | Measure-Object -Property Bytes -Sum).Sum)
if ($rows.Count + 2 -gt 1000) { throw 'GitHub allows at most 1000 assets per Release including manifest and summary.' }
if ($Upload) {
    if (-not (Get-Command gh -ErrorAction SilentlyContinue)) { throw 'Install GitHub CLI (gh) before using -Upload.' }
    $null = Invoke-Gh @('auth','status','--hostname','github.com')
}

New-Item -ItemType Directory -Path $ReportDirectory -Force | Out-Null
$report = (Resolve-Path -LiteralPath $ReportDirectory).Path
$manifest = Join-Path $report $ManifestName
$summary = Join-Path $report $SummaryName

Write-Host 'HISTDATA XAUUSD INVENTORY'
Write-Host "Files/months: $($rows.Count); range: $($rows[0].YearMonth)-$($rows[$rows.Count-1].YearMonth)"
Write-Host "Total bytes: $total; missing months in range: $($missing.Count); ignored files: $ignored"
if ($missing.Count -gt 0) { Write-Warning ('Missing YYYYMM: ' + ($missing -join ', ')) }
Write-Host 'Tick-content QA: NOT RUN in this upload stage.'

$manifestRows = New-Object System.Collections.Generic.List[object]
foreach ($r in $rows) {
    $hash = Get-Sha256 $r.FullName
    $manifestRows.Add([pscustomobject]@{ YearMonth=$r.YearMonth; Year=$r.Year; Month=$r.Month; RelativePath=$r.RelativePath; AssetName=$r.AssetName; Bytes=$r.Bytes; SHA256=$hash })
    Write-Host "HASHED $($r.YearMonth) $hash"
}
$manifestRows | Export-Csv -LiteralPath $manifest -NoTypeInformation -Encoding UTF8

$state = if ($Upload) { 'DRAFT / NOT PUBLISHED' } else { 'LOCAL INVENTORY ONLY / NOT UPLOADED' }
$summaryLines = @(
    "Status: $state",
    'Tick-content QA: NOT RUN',
    'Redistribution permission: NOT VERIFIED',
    "Repository: $Repository",
    "Planned Release tag: $ReleaseTag",
    "First month: $($rows[0].YearMonth)",
    "Last month: $($rows[$rows.Count-1].YearMonth)",
    "Monthly files: $($rows.Count)",
    "Total bytes: $total",
    "Missing months: $($missing.Count)",
    "Ignored files: $ignored",
    'Original source archives are not modified; this report records inventory and SHA-256 only.'
)
if ($missing.Count -gt 0) { $summaryLines += 'Missing YYYYMM: ' + ($missing -join ', ') }
[IO.File]::WriteAllLines($summary,$summaryLines,(New-Object System.Text.UTF8Encoding($false)))
Write-Host "Manifest: $manifest"
Write-Host "Summary: $summary"

if (-not $Upload) {
    Write-Host 'SCAN ONLY: no Release was created and no data was uploaded. Review the reports, then rerun with -Upload.'
    return
}

$assetsToUpload = New-Object System.Collections.Generic.List[string]
foreach ($r in $rows) { $assetsToUpload.Add($r.FullName) }
$assetsToUpload.Add($manifest)
$assetsToUpload.Add($summary)

$release = Get-DraftRelease
Write-Host "Draft Release: $($release.html_url)"
foreach ($local in $assetsToUpload) { Upload-One -Path $local -ReleaseId ([int64]$release.id) }

$remote = Get-Assets ([int64]$release.id)
foreach ($local in $assetsToUpload) {
    $n = [IO.Path]::GetFileName($local)
    $h = Get-Sha256 $local
    $b = (Get-Item -LiteralPath $local).Length
    if (-not $remote.ContainsKey($n)) { throw "Final verification missing asset $n." }
    $a = $remote[$n]
    if (($a.State -ne 'uploaded') -or ($a.Size -ne $b) -or ($a.Digest -ne "sha256:$h")) { throw "Final SHA-256 verification failed for $n." }
}
Write-Host 'UPLOAD COMPLETE: all assets match GitHub-reported size and SHA-256.'
Write-Host 'Release remains Draft. Tick-content QA and redistribution permission review are still required before publication.'
Write-Host "Release URL: $($release.html_url)"
 }).Count -eq 0) {
    throw 'پوشه اصلی باید سال‌ها مانند 2009 و 2010 را مستقیماً در خود داشته باشد.'
}
$years = @(Get-ChildItem -LiteralPath $root -Directory | Where-Object { $_.Name -match '^\d{4}$' })
if ($years.Count -eq 0) { throw 'RootPath must contain four-digit year folders such as 2009, 2010, and 2011.' }

$rows = New-Object System.Collections.Generic.List[object]
$ignored = 0
foreach ($yearDir in $years) {
    $tickDirs = @(Get-ChildItem -LiteralPath $yearDir.FullName -Directory | Where-Object { ($_.Name -replace '\s','') -ieq 'TickData' })
    foreach ($tickDir in $tickDirs) {
        foreach ($f in (Get-ChildItem -LiteralPath $tickDir.FullName -File -Recurse)) {
            $m = [regex]::Match($f.Name,'^HISTDATA_COM_ASCII_XAUUSD_T(?<Ym>\d{6})(?:\.[A-Za-z0-9]{1,10})?$')
            if (-not $m.Success) { $ignored++; continue }
            $ym = $m.Groups['Ym'].Value
            $yy = [int]$ym.Substring(0,4)
            $mm = [int]$ym.Substring(4,2)
            if (($mm -lt 1) -or ($mm -gt 12)) { throw "Invalid month in $($f.Name)." }
            if ($yy -ne [int]$yearDir.Name) { throw "Year folder mismatch: $($yearDir.Name) contains $($f.Name)." }
            if ($f.Length -ge $MaxAssetBytes) { throw "$($f.FullName) is not below GitHub's 2 GiB asset limit." }
            $prefix = $root.TrimEnd([char[]]@('\','/')) + [IO.Path]::DirectorySeparatorChar
            $rel = $f.FullName.Substring($prefix.Length).Replace('\','/')
            $rows.Add([pscustomobject]@{ YearMonth=$ym; Year=$yy; Month=$mm; RelativePath=$rel; AssetName=$f.Name; FullName=$f.FullName; Bytes=[int64]$f.Length })
        }
    }
}
if ($rows.Count -eq 0) { throw 'No files matching HISTDATA_COM_ASCII_XAUUSD_TYYYYMM found under YEAR/TickData or YEAR/Tick Data.' }
$dups = @($rows | Group-Object YearMonth | Where-Object { $_.Count -gt 1 })
if ($dups.Count -gt 0) { throw ('Duplicate month(s): ' + (($dups | ForEach-Object { $_.Name }) -join ', ')) }
$nameDups = @($rows | Group-Object AssetName | Where-Object { $_.Count -gt 1 })
if ($nameDups.Count -gt 0) { throw 'Duplicate Release asset file names found.' }
$rows = @($rows | Sort-Object YearMonth)

$present = @{}
foreach ($r in $rows) { $present[$r.YearMonth] = $true }
$first = [DateTime]::ParseExact($rows[0].YearMonth+'01','yyyyMMdd',[Globalization.CultureInfo]::InvariantCulture)
$last = [DateTime]::ParseExact($rows[$rows.Count-1].YearMonth+'01','yyyyMMdd',[Globalization.CultureInfo]::InvariantCulture)
$missing = New-Object System.Collections.Generic.List[string]
$cur = $first
while ($cur -le $last) {
    $k = $cur.ToString('yyyyMM',[Globalization.CultureInfo]::InvariantCulture)
    if (-not $present.ContainsKey($k)) { $missing.Add($k) }
    $cur = $cur.AddMonths(1)
}
$total = [int64](($rows | Measure-Object -Property Bytes -Sum).Sum)
if ($rows.Count + 2 -gt 1000) { throw 'GitHub allows at most 1000 assets per Release including manifest and summary.' }
if ($Upload) {
    if (-not (Get-Command gh -ErrorAction SilentlyContinue)) { throw 'Install GitHub CLI (gh) before using -Upload.' }
    $null = Invoke-Gh @('auth','status','--hostname','github.com')
}

New-Item -ItemType Directory -Path $ReportDirectory -Force | Out-Null
$report = (Resolve-Path -LiteralPath $ReportDirectory).Path
$manifest = Join-Path $report $ManifestName
$summary = Join-Path $report $SummaryName

Write-Host 'HISTDATA XAUUSD INVENTORY'
Write-Host "Files/months: $($rows.Count); range: $($rows[0].YearMonth)-$($rows[$rows.Count-1].YearMonth)"
Write-Host "Total bytes: $total; missing months in range: $($missing.Count); ignored files: $ignored"
if ($missing.Count -gt 0) { Write-Warning ('Missing YYYYMM: ' + ($missing -join ', ')) }
Write-Host 'Tick-content QA: NOT RUN in this upload stage.'

$manifestRows = New-Object System.Collections.Generic.List[object]
foreach ($r in $rows) {
    $hash = Get-Sha256 $r.FullName
    $manifestRows.Add([pscustomobject]@{ YearMonth=$r.YearMonth; Year=$r.Year; Month=$r.Month; RelativePath=$r.RelativePath; AssetName=$r.AssetName; Bytes=$r.Bytes; SHA256=$hash })
    Write-Host "HASHED $($r.YearMonth) $hash"
}
$manifestRows | Export-Csv -LiteralPath $manifest -NoTypeInformation -Encoding UTF8

$state = if ($Upload) { 'DRAFT / NOT PUBLISHED' } else { 'LOCAL INVENTORY ONLY / NOT UPLOADED' }
$summaryLines = @(
    "Status: $state",
    'Tick-content QA: NOT RUN',
    'Redistribution permission: NOT VERIFIED',
    "Repository: $Repository",
    "Planned Release tag: $ReleaseTag",
    "First month: $($rows[0].YearMonth)",
    "Last month: $($rows[$rows.Count-1].YearMonth)",
    "Monthly files: $($rows.Count)",
    "Total bytes: $total",
    "Missing months: $($missing.Count)",
    "Ignored files: $ignored",
    'Original source archives are not modified; this report records inventory and SHA-256 only.'
)
if ($missing.Count -gt 0) { $summaryLines += 'Missing YYYYMM: ' + ($missing -join ', ') }
[IO.File]::WriteAllLines($summary,$summaryLines,(New-Object System.Text.UTF8Encoding($false)))
Write-Host "Manifest: $manifest"
Write-Host "Summary: $summary"

if (-not $Upload) {
    Write-Host 'SCAN ONLY: no Release was created and no data was uploaded. Review the reports, then rerun with -Upload.'
    return
}

$assetsToUpload = New-Object System.Collections.Generic.List[string]
foreach ($r in $rows) { $assetsToUpload.Add($r.FullName) }
$assetsToUpload.Add($manifest)
$assetsToUpload.Add($summary)

$release = Get-DraftRelease
Write-Host "Draft Release: $($release.html_url)"
foreach ($local in $assetsToUpload) { Upload-One -Path $local -ReleaseId ([int64]$release.id) }

$remote = Get-Assets ([int64]$release.id)
foreach ($local in $assetsToUpload) {
    $n = [IO.Path]::GetFileName($local)
    $h = Get-Sha256 $local
    $b = (Get-Item -LiteralPath $local).Length
    if (-not $remote.ContainsKey($n)) { throw "Final verification missing asset $n." }
    $a = $remote[$n]
    if (($a.State -ne 'uploaded') -or ($a.Size -ne $b) -or ($a.Digest -ne "sha256:$h")) { throw "Final SHA-256 verification failed for $n." }
}
Write-Host 'UPLOAD COMPLETE: all assets match GitHub-reported size and SHA-256.'
Write-Host 'Release remains Draft. Tick-content QA and redistribution permission review are still required before publication.'
Write-Host "Release URL: $($release.html_url)"
) -or ($_.Name -match '^HISTDATA_COM_ASCII_XAUUSD_T\\d{6}
    (Get-FileHash -LiteralPath $Path -Algorithm SHA256).Hash.ToLowerInvariant()
}

function Get-Assets([int64]$ReleaseId) {
    $jq = '.[] | [.name, (.size|tostring), (.digest // ""), (.state // "")] | @tsv'
    $r = Invoke-Gh @('api',"repos/$Repository/releases/$ReleaseId/assets?per_page=100",'--paginate','--jq',$jq)
    $map = @{}
    foreach ($line in ($r.Text -split '\r\n|\n|\r')) {
        if ([string]::IsNullOrWhiteSpace($line)) { continue }
        $p = $line -split ([string][char]9), 4
        if ($p.Count -ne 4) { throw "Cannot parse remote Release asset: $line" }
        $map[$p[0]] = [pscustomobject]@{
            Name=$p[0]; Size=[int64]$p[1]; Digest=$p[2]; State=$p[3]
        }
    }
    $map
}

function Get-DraftRelease {
    $endpoint = "repos/$Repository/releases/tags/$ReleaseTag"
    $r = Invoke-Gh @('api',$endpoint) -AllowFailure
    if ($r.ExitCode -eq 0) {
        $release = $r.Text | ConvertFrom-Json
    } elseif ($r.Text -match 'HTTP 404|Not Found') {
        $notes = 'DRAFT — NOT PUBLISHED. Original HistData XAUUSD monthly tick archives. Only file inventory and transport SHA-256 are checked at this stage. Tick-content QA and redistribution-permission review are pending. Do not publish before both gates pass.'
        $null = Invoke-Gh @('release','create',$ReleaseTag,'--draft','--title','HistData XAUUSD Tick Archives (Unreviewed Source Data)','--notes',$notes,'--repo',$Repository)
        $r = Invoke-Gh @('api',$endpoint)
        $release = $r.Text | ConvertFrom-Json
    } else {
        throw "Cannot inspect Release: $($r.Text)"
    }
    if (-not $release.draft) { throw "Release $ReleaseTag is published. Refusing to modify a public Release; select a new draft tag." }
    $release
}

function Upload-One([string]$Path, [int64]$ReleaseId) {
    $name = [IO.Path]::GetFileName($Path)
    $bytes = (Get-Item -LiteralPath $Path).Length
    if ($bytes -ge $MaxAssetBytes) { throw "$name is not below GitHub's 2 GiB per-asset limit." }
    $sha = Get-Sha256 $Path
    for ($tryNo=1; $tryNo -le $RetryCount; $tryNo++) {
        $assets = Get-Assets $ReleaseId
        if ($assets.ContainsKey($name)) {
            $a = $assets[$name]
            if (($a.State -eq 'uploaded') -and ($a.Size -eq $bytes) -and ($a.Digest -eq "sha256:$sha")) {
                Write-Host "SKIP verified: $name"
                return
            }
            if ($a.State -eq 'starter') {
                Write-Warning "Removing incomplete upload: $name"
                $null = Invoke-Gh @('release','delete-asset',$ReleaseTag,$name,'--yes','--repo',$Repository)
                Start-Sleep -Seconds 2
                continue
            }
            throw "Remote asset $name exists but SHA-256/size differs. It was not overwritten."
        }

        Write-Host "Upload $tryNo/$RetryCount : $name ($bytes bytes)"
        $u = Invoke-Gh @('release','upload',$ReleaseTag,$Path,'--repo',$Repository) -AllowFailure
        if ($u.ExitCode -ne 0) {
            Write-Warning $u.Text
            Start-Sleep -Seconds ([Math]::Min(15,3*$tryNo))
            continue
        }

        for ($poll=0; $poll -lt 8; $poll++) {
            Start-Sleep -Seconds 2
            $assets = Get-Assets $ReleaseId
            if ($assets.ContainsKey($name)) {
                $a = $assets[$name]
                if (($a.State -eq 'uploaded') -and ($a.Size -eq $bytes) -and ($a.Digest -eq "sha256:$sha")) {
                    Write-Host "VERIFIED: $name sha256=$sha"
                    return
                }
                if (($a.State -eq 'uploaded') -and (($a.Size -ne $bytes) -or ($a.Digest -ne "sha256:$sha"))) {
                    throw "GitHub digest mismatch for $name."
                }
                if ($a.State -eq 'starter') { break }
            }
        }
        Write-Warning "Upload not yet digest-verified: $name"
    }
    throw "Upload/verification failed for $name. Rerun the same command to resume."
}

# Scan the YEAR/TickData or YEAR/Tick Data hierarchy; do not modify source files.
$root = (Resolve-Path -LiteralPath $RootPath).Path
$years = @(Get-ChildItem -LiteralPath $root -Directory | Where-Object { $_.Name -match '^\d{4}$' })
if ($years.Count -eq 0) { throw 'RootPath must contain four-digit year folders such as 2009, 2010, and 2011.' }

$rows = New-Object System.Collections.Generic.List[object]
$ignored = 0
foreach ($yearDir in $years) {
    $tickDirs = @(Get-ChildItem -LiteralPath $yearDir.FullName -Directory | Where-Object { ($_.Name -replace '\s','') -ieq 'TickData' })
    foreach ($tickDir in $tickDirs) {
        foreach ($f in (Get-ChildItem -LiteralPath $tickDir.FullName -File -Recurse)) {
            $m = [regex]::Match($f.Name,'^HISTDATA_COM_ASCII_XAUUSD_T(?<Ym>\d{6})(?:\.[A-Za-z0-9]{1,10})?$')
            if (-not $m.Success) { $ignored++; continue }
            $ym = $m.Groups['Ym'].Value
            $yy = [int]$ym.Substring(0,4)
            $mm = [int]$ym.Substring(4,2)
            if (($mm -lt 1) -or ($mm -gt 12)) { throw "Invalid month in $($f.Name)." }
            if ($yy -ne [int]$yearDir.Name) { throw "Year folder mismatch: $($yearDir.Name) contains $($f.Name)." }
            if ($f.Length -ge $MaxAssetBytes) { throw "$($f.FullName) is not below GitHub's 2 GiB asset limit." }
            $prefix = $root.TrimEnd([char[]]@('\','/')) + [IO.Path]::DirectorySeparatorChar
            $rel = $f.FullName.Substring($prefix.Length).Replace('\','/')
            $rows.Add([pscustomobject]@{ YearMonth=$ym; Year=$yy; Month=$mm; RelativePath=$rel; AssetName=$f.Name; FullName=$f.FullName; Bytes=[int64]$f.Length })
        }
    }
}
if ($rows.Count -eq 0) { throw 'No files matching HISTDATA_COM_ASCII_XAUUSD_TYYYYMM found under YEAR/TickData or YEAR/Tick Data.' }
$dups = @($rows | Group-Object YearMonth | Where-Object { $_.Count -gt 1 })
if ($dups.Count -gt 0) { throw ('Duplicate month(s): ' + (($dups | ForEach-Object { $_.Name }) -join ', ')) }
$nameDups = @($rows | Group-Object AssetName | Where-Object { $_.Count -gt 1 })
if ($nameDups.Count -gt 0) { throw 'Duplicate Release asset file names found.' }
$rows = @($rows | Sort-Object YearMonth)

$present = @{}
foreach ($r in $rows) { $present[$r.YearMonth] = $true }
$first = [DateTime]::ParseExact($rows[0].YearMonth+'01','yyyyMMdd',[Globalization.CultureInfo]::InvariantCulture)
$last = [DateTime]::ParseExact($rows[$rows.Count-1].YearMonth+'01','yyyyMMdd',[Globalization.CultureInfo]::InvariantCulture)
$missing = New-Object System.Collections.Generic.List[string]
$cur = $first
while ($cur -le $last) {
    $k = $cur.ToString('yyyyMM',[Globalization.CultureInfo]::InvariantCulture)
    if (-not $present.ContainsKey($k)) { $missing.Add($k) }
    $cur = $cur.AddMonths(1)
}
$total = [int64](($rows | Measure-Object -Property Bytes -Sum).Sum)
if ($rows.Count + 2 -gt 1000) { throw 'GitHub allows at most 1000 assets per Release including manifest and summary.' }
if ($Upload) {
    if (-not (Get-Command gh -ErrorAction SilentlyContinue)) { throw 'Install GitHub CLI (gh) before using -Upload.' }
    $null = Invoke-Gh @('auth','status','--hostname','github.com')
}

New-Item -ItemType Directory -Path $ReportDirectory -Force | Out-Null
$report = (Resolve-Path -LiteralPath $ReportDirectory).Path
$manifest = Join-Path $report $ManifestName
$summary = Join-Path $report $SummaryName

Write-Host 'HISTDATA XAUUSD INVENTORY'
Write-Host "Files/months: $($rows.Count); range: $($rows[0].YearMonth)-$($rows[$rows.Count-1].YearMonth)"
Write-Host "Total bytes: $total; missing months in range: $($missing.Count); ignored files: $ignored"
if ($missing.Count -gt 0) { Write-Warning ('Missing YYYYMM: ' + ($missing -join ', ')) }
Write-Host 'Tick-content QA: NOT RUN in this upload stage.'

$manifestRows = New-Object System.Collections.Generic.List[object]
foreach ($r in $rows) {
    $hash = Get-Sha256 $r.FullName
    $manifestRows.Add([pscustomobject]@{ YearMonth=$r.YearMonth; Year=$r.Year; Month=$r.Month; RelativePath=$r.RelativePath; AssetName=$r.AssetName; Bytes=$r.Bytes; SHA256=$hash })
    Write-Host "HASHED $($r.YearMonth) $hash"
}
$manifestRows | Export-Csv -LiteralPath $manifest -NoTypeInformation -Encoding UTF8

$state = if ($Upload) { 'DRAFT / NOT PUBLISHED' } else { 'LOCAL INVENTORY ONLY / NOT UPLOADED' }
$summaryLines = @(
    "Status: $state",
    'Tick-content QA: NOT RUN',
    'Redistribution permission: NOT VERIFIED',
    "Repository: $Repository",
    "Planned Release tag: $ReleaseTag",
    "First month: $($rows[0].YearMonth)",
    "Last month: $($rows[$rows.Count-1].YearMonth)",
    "Monthly files: $($rows.Count)",
    "Total bytes: $total",
    "Missing months: $($missing.Count)",
    "Ignored files: $ignored",
    'Original source archives are not modified; this report records inventory and SHA-256 only.'
)
if ($missing.Count -gt 0) { $summaryLines += 'Missing YYYYMM: ' + ($missing -join ', ') }
[IO.File]::WriteAllLines($summary,$summaryLines,(New-Object System.Text.UTF8Encoding($false)))
Write-Host "Manifest: $manifest"
Write-Host "Summary: $summary"

if (-not $Upload) {
    Write-Host 'SCAN ONLY: no Release was created and no data was uploaded. Review the reports, then rerun with -Upload.'
    return
}

$assetsToUpload = New-Object System.Collections.Generic.List[string]
foreach ($r in $rows) { $assetsToUpload.Add($r.FullName) }
$assetsToUpload.Add($manifest)
$assetsToUpload.Add($summary)

$release = Get-DraftRelease
Write-Host "Draft Release: $($release.html_url)"
foreach ($local in $assetsToUpload) { Upload-One -Path $local -ReleaseId ([int64]$release.id) }

$remote = Get-Assets ([int64]$release.id)
foreach ($local in $assetsToUpload) {
    $n = [IO.Path]::GetFileName($local)
    $h = Get-Sha256 $local
    $b = (Get-Item -LiteralPath $local).Length
    if (-not $remote.ContainsKey($n)) { throw "Final verification missing asset $n." }
    $a = $remote[$n]
    if (($a.State -ne 'uploaded') -or ($a.Size -ne $b) -or ($a.Digest -ne "sha256:$h")) { throw "Final SHA-256 verification failed for $n." }
}
Write-Host 'UPLOAD COMPLETE: all assets match GitHub-reported size and SHA-256.'
Write-Host 'Release remains Draft. Tick-content QA and redistribution permission review are still required before publication.'
Write-Host "Release URL: $($release.html_url)"
)
        })
        if (($data.Count -eq 0) -and ($all.Count -eq 1)) { $data = $all }
        if ($data.Count -ne 1) {
            $archive.Dispose()
            throw "آرشیو $([IO.Path]::GetFileName($Path)) باید دقیقاً یک فایل داده داشته باشد؛ تعداد: $($data.Count)"
        }
        $entry = $data[0]
        $stream = $entry.Open()
        $archiveEntries = $archive.Entries.Count
        $entryName = $entry.FullName
        $uncompressedBytes = [int64]$entry.Length
        $archiveType = 'ZIP'
    }
    else {
        $stream = [IO.File]::OpenRead($Path)
        $archiveEntries = 1
        $entryName = [IO.Path]::GetFileName($Path)
        $uncompressedBytes = (Get-Item -LiteralPath $Path).Length
        $archiveType = 'PLAIN_TEXT'
    }

    $metrics = @{
        PhysicalLines=[int64]0; HeaderLines=[int64]0; ParsedTicks=[int64]0
        MalformedRows=[int64]0; BadPriceRows=[int64]0; NegativeSpreadRows=[int64]0
        DuplicateTimestamps=[int64]0; OutOfOrderTimestamps=[int64]0
        GapsOver5Minutes=[int64]0; GapsOver1Hour=[int64]0; GapsOver24Hours=[int64]0
        MaxGapSeconds=[double]0; FirstLocal=''; LastLocal=''; FirstUTC=''; LastUTC=''
    }
    $formats = @('yyyyMMdd HHmmssfff','yyyyMMdd HHmmssff','yyyyMMdd HHmmss','yyyyMMddHHmmssfff')
    $reader = [IO.StreamReader]::new($stream,[Text.Encoding]::ASCII,$true,65536,$true)
    $previous = $null
    $first = $null
    $last = $null
    try {
        while ($null -ne ($line = $reader.ReadLine())) {
            $metrics.PhysicalLines++
            $line = $line.Trim()
            if ([string]::IsNullOrWhiteSpace($line)) { continue }
            if ($line.StartsWith('#')) { $metrics.HeaderLines++; continue }
            if (($metrics.PhysicalLines -eq 1) -and ($line -match '(?i)datetime|timestamp|date|time|bid|ask|volume')) {
                $metrics.HeaderLines++
                continue
            }
            $parts = $line.Split(',')
            if ($parts.Count -lt 4) { $metrics.MalformedRows++; continue }
            $dt = [datetime]::MinValue
            $dateOK = [datetime]::TryParseExact($parts[0].Trim().Trim('"'),$formats,
                [Globalization.CultureInfo]::InvariantCulture,[Globalization.DateTimeStyles]::None,[ref]$dt)
            if (-not $dateOK) { $metrics.MalformedRows++; continue }
            $bid = 0.0; $ask = 0.0
            $bidOK = [double]::TryParse($parts[1].Trim().Trim('"'),[Globalization.NumberStyles]::Float,
                [Globalization.CultureInfo]::InvariantCulture,[ref]$bid)
            $askOK = [double]::TryParse($parts[2].Trim().Trim('"'),[Globalization.NumberStyles]::Float,
                [Globalization.CultureInfo]::InvariantCulture,[ref]$ask)
            if (-not ($bidOK -and $askOK)) { $metrics.MalformedRows++; continue }
            $metrics.ParsedTicks++
            if ([double]::IsNaN($bid) -or [double]::IsInfinity($bid) -or
                [double]::IsNaN($ask) -or [double]::IsInfinity($ask) -or $bid -le 0 -or $ask -le 0) {
                $metrics.BadPriceRows++
            }
            if ($ask -lt $bid) { $metrics.NegativeSpreadRows++ }
            if ($null -eq $first) { $first = $dt }
            if ($null -ne $previous) {
                $gap = ($dt - $previous).TotalSeconds
                if ($gap -eq 0) { $metrics.DuplicateTimestamps++ }
                elseif ($gap -lt 0) { $metrics.OutOfOrderTimestamps++ }
                else {
                    if ($gap -gt $metrics.MaxGapSeconds) { $metrics.MaxGapSeconds = $gap }
                    if ($gap -gt 300) { $metrics.GapsOver5Minutes++ }
                    if ($gap -gt 3600) { $metrics.GapsOver1Hour++ }
                    if ($gap -gt 86400) { $metrics.GapsOver24Hours++ }
                }
            }
            $previous = $dt
            $last = $dt
        }
    }
    finally {
        $reader.Dispose()
        $stream.Dispose()
        if ($null -ne $archive) { $archive.Dispose() }
    }
    if ($metrics.ParsedTicks -eq 0) { throw "هیچ Tick قابل‌خواندنی در $Path پیدا نشد." }
    $metrics.FirstLocal = $first.ToString('yyyy-MM-dd HH:mm:ss.fff',[Globalization.CultureInfo]::InvariantCulture)
    $metrics.LastLocal = $last.ToString('yyyy-MM-dd HH:mm:ss.fff',[Globalization.CultureInfo]::InvariantCulture)
    # HistData uses fixed EST (UTC-5), without DST.
    $metrics.FirstUTC = $first.AddHours(5).ToString('yyyy-MM-dd HH:mm:ss.fff',[Globalization.CultureInfo]::InvariantCulture) + 'Z'
    $metrics.LastUTC = $last.AddHours(5).ToString('yyyy-MM-dd HH:mm:ss.fff',[Globalization.CultureInfo]::InvariantCulture) + 'Z'
    $status = 'PASS'
    if ($metrics.MalformedRows -gt 0 -or $metrics.BadPriceRows -gt 0 -or
        $metrics.NegativeSpreadRows -gt 0 -or $metrics.OutOfOrderTimestamps -gt 0) { $status = 'WARN' }
    [pscustomobject]@{
        ArchiveType=$archiveType; ArchiveEntries=$archiveEntries; DataEntry=$entryName
        UncompressedBytes=$uncompressedBytes; Metrics=[pscustomobject]$metrics; QAStatus=$status
    }
}

function Get-Sha256([string]$Path) {
    (Get-FileHash -LiteralPath $Path -Algorithm SHA256).Hash.ToLowerInvariant()
}

function Get-Assets([int64]$ReleaseId) {
    $jq = '.[] | [.name, (.size|tostring), (.digest // ""), (.state // "")] | @tsv'
    $r = Invoke-Gh @('api',"repos/$Repository/releases/$ReleaseId/assets?per_page=100",'--paginate','--jq',$jq)
    $map = @{}
    foreach ($line in ($r.Text -split '\r\n|\n|\r')) {
        if ([string]::IsNullOrWhiteSpace($line)) { continue }
        $p = $line -split ([string][char]9), 4
        if ($p.Count -ne 4) { throw "Cannot parse remote Release asset: $line" }
        $map[$p[0]] = [pscustomobject]@{
            Name=$p[0]; Size=[int64]$p[1]; Digest=$p[2]; State=$p[3]
        }
    }
    $map
}

function Get-DraftRelease {
    $endpoint = "repos/$Repository/releases/tags/$ReleaseTag"
    $r = Invoke-Gh @('api',$endpoint) -AllowFailure
    if ($r.ExitCode -eq 0) {
        $release = $r.Text | ConvertFrom-Json
    } elseif ($r.Text -match 'HTTP 404|Not Found') {
        $notes = 'DRAFT — NOT PUBLISHED. Original HistData XAUUSD monthly tick archives. Only file inventory and transport SHA-256 are checked at this stage. Tick-content QA and redistribution-permission review are pending. Do not publish before both gates pass.'
        $null = Invoke-Gh @('release','create',$ReleaseTag,'--draft','--title','HistData XAUUSD Tick Archives (Unreviewed Source Data)','--notes',$notes,'--repo',$Repository)
        $r = Invoke-Gh @('api',$endpoint)
        $release = $r.Text | ConvertFrom-Json
    } else {
        throw "Cannot inspect Release: $($r.Text)"
    }
    if (-not $release.draft) { throw "Release $ReleaseTag is published. Refusing to modify a public Release; select a new draft tag." }
    $release
}

function Upload-One([string]$Path, [int64]$ReleaseId) {
    $name = [IO.Path]::GetFileName($Path)
    $bytes = (Get-Item -LiteralPath $Path).Length
    if ($bytes -ge $MaxAssetBytes) { throw "$name is not below GitHub's 2 GiB per-asset limit." }
    $sha = Get-Sha256 $Path
    for ($tryNo=1; $tryNo -le $RetryCount; $tryNo++) {
        $assets = Get-Assets $ReleaseId
        if ($assets.ContainsKey($name)) {
            $a = $assets[$name]
            if (($a.State -eq 'uploaded') -and ($a.Size -eq $bytes) -and ($a.Digest -eq "sha256:$sha")) {
                Write-Host "SKIP verified: $name"
                return
            }
            if ($a.State -eq 'starter') {
                Write-Warning "Removing incomplete upload: $name"
                $null = Invoke-Gh @('release','delete-asset',$ReleaseTag,$name,'--yes','--repo',$Repository)
                Start-Sleep -Seconds 2
                continue
            }
            throw "Remote asset $name exists but SHA-256/size differs. It was not overwritten."
        }

        Write-Host "Upload $tryNo/$RetryCount : $name ($bytes bytes)"
        $u = Invoke-Gh @('release','upload',$ReleaseTag,$Path,'--repo',$Repository) -AllowFailure
        if ($u.ExitCode -ne 0) {
            Write-Warning $u.Text
            Start-Sleep -Seconds ([Math]::Min(15,3*$tryNo))
            continue
        }

        for ($poll=0; $poll -lt 8; $poll++) {
            Start-Sleep -Seconds 2
            $assets = Get-Assets $ReleaseId
            if ($assets.ContainsKey($name)) {
                $a = $assets[$name]
                if (($a.State -eq 'uploaded') -and ($a.Size -eq $bytes) -and ($a.Digest -eq "sha256:$sha")) {
                    Write-Host "VERIFIED: $name sha256=$sha"
                    return
                }
                if (($a.State -eq 'uploaded') -and (($a.Size -ne $bytes) -or ($a.Digest -ne "sha256:$sha"))) {
                    throw "GitHub digest mismatch for $name."
                }
                if ($a.State -eq 'starter') { break }
            }
        }
        Write-Warning "Upload not yet digest-verified: $name"
    }
    throw "Upload/verification failed for $name. Rerun the same command to resume."
}

# Scan the YEAR/TickData or YEAR/Tick Data hierarchy; do not modify source files.
$root = (Resolve-Path -LiteralPath $RootPath).Path
$years = @(Get-ChildItem -LiteralPath $root -Directory | Where-Object { $_.Name -match '^\d{4}$' })
if ($years.Count -eq 0) { throw 'RootPath must contain four-digit year folders such as 2009, 2010, and 2011.' }

$rows = New-Object System.Collections.Generic.List[object]
$ignored = 0
foreach ($yearDir in $years) {
    $tickDirs = @(Get-ChildItem -LiteralPath $yearDir.FullName -Directory | Where-Object { ($_.Name -replace '\s','') -ieq 'TickData' })
    foreach ($tickDir in $tickDirs) {
        foreach ($f in (Get-ChildItem -LiteralPath $tickDir.FullName -File -Recurse)) {
            $m = [regex]::Match($f.Name,'^HISTDATA_COM_ASCII_XAUUSD_T(?<Ym>\d{6})(?:\.[A-Za-z0-9]{1,10})?$')
            if (-not $m.Success) { $ignored++; continue }
            $ym = $m.Groups['Ym'].Value
            $yy = [int]$ym.Substring(0,4)
            $mm = [int]$ym.Substring(4,2)
            if (($mm -lt 1) -or ($mm -gt 12)) { throw "Invalid month in $($f.Name)." }
            if ($yy -ne [int]$yearDir.Name) { throw "Year folder mismatch: $($yearDir.Name) contains $($f.Name)." }
            if ($f.Length -ge $MaxAssetBytes) { throw "$($f.FullName) is not below GitHub's 2 GiB asset limit." }
            $prefix = $root.TrimEnd([char[]]@('\','/')) + [IO.Path]::DirectorySeparatorChar
            $rel = $f.FullName.Substring($prefix.Length).Replace('\','/')
            $rows.Add([pscustomobject]@{ YearMonth=$ym; Year=$yy; Month=$mm; RelativePath=$rel; AssetName=$f.Name; FullName=$f.FullName; Bytes=[int64]$f.Length })
        }
    }
}
if ($rows.Count -eq 0) { throw 'No files matching HISTDATA_COM_ASCII_XAUUSD_TYYYYMM found under YEAR/TickData or YEAR/Tick Data.' }
$dups = @($rows | Group-Object YearMonth | Where-Object { $_.Count -gt 1 })
if ($dups.Count -gt 0) { throw ('Duplicate month(s): ' + (($dups | ForEach-Object { $_.Name }) -join ', ')) }
$nameDups = @($rows | Group-Object AssetName | Where-Object { $_.Count -gt 1 })
if ($nameDups.Count -gt 0) { throw 'Duplicate Release asset file names found.' }
$rows = @($rows | Sort-Object YearMonth)

$present = @{}
foreach ($r in $rows) { $present[$r.YearMonth] = $true }
$first = [DateTime]::ParseExact($rows[0].YearMonth+'01','yyyyMMdd',[Globalization.CultureInfo]::InvariantCulture)
$last = [DateTime]::ParseExact($rows[$rows.Count-1].YearMonth+'01','yyyyMMdd',[Globalization.CultureInfo]::InvariantCulture)
$missing = New-Object System.Collections.Generic.List[string]
$cur = $first
while ($cur -le $last) {
    $k = $cur.ToString('yyyyMM',[Globalization.CultureInfo]::InvariantCulture)
    if (-not $present.ContainsKey($k)) { $missing.Add($k) }
    $cur = $cur.AddMonths(1)
}
$total = [int64](($rows | Measure-Object -Property Bytes -Sum).Sum)
if ($rows.Count + 2 -gt 1000) { throw 'GitHub allows at most 1000 assets per Release including manifest and summary.' }
if ($Upload) {
    if (-not (Get-Command gh -ErrorAction SilentlyContinue)) { throw 'Install GitHub CLI (gh) before using -Upload.' }
    $null = Invoke-Gh @('auth','status','--hostname','github.com')
}

New-Item -ItemType Directory -Path $ReportDirectory -Force | Out-Null
$report = (Resolve-Path -LiteralPath $ReportDirectory).Path
$manifest = Join-Path $report $ManifestName
$summary = Join-Path $report $SummaryName

Write-Host 'HISTDATA XAUUSD INVENTORY'
Write-Host "Files/months: $($rows.Count); range: $($rows[0].YearMonth)-$($rows[$rows.Count-1].YearMonth)"
Write-Host "Total bytes: $total; missing months in range: $($missing.Count); ignored files: $ignored"
if ($missing.Count -gt 0) { Write-Warning ('Missing YYYYMM: ' + ($missing -join ', ')) }
Write-Host 'Tick-content QA: NOT RUN in this upload stage.'

$manifestRows = New-Object System.Collections.Generic.List[object]
foreach ($r in $rows) {
    $hash = Get-Sha256 $r.FullName
    $manifestRows.Add([pscustomobject]@{ YearMonth=$r.YearMonth; Year=$r.Year; Month=$r.Month; RelativePath=$r.RelativePath; AssetName=$r.AssetName; Bytes=$r.Bytes; SHA256=$hash })
    Write-Host "HASHED $($r.YearMonth) $hash"
}
$manifestRows | Export-Csv -LiteralPath $manifest -NoTypeInformation -Encoding UTF8

$state = if ($Upload) { 'DRAFT / NOT PUBLISHED' } else { 'LOCAL INVENTORY ONLY / NOT UPLOADED' }
$summaryLines = @(
    "Status: $state",
    'Tick-content QA: NOT RUN',
    'Redistribution permission: NOT VERIFIED',
    "Repository: $Repository",
    "Planned Release tag: $ReleaseTag",
    "First month: $($rows[0].YearMonth)",
    "Last month: $($rows[$rows.Count-1].YearMonth)",
    "Monthly files: $($rows.Count)",
    "Total bytes: $total",
    "Missing months: $($missing.Count)",
    "Ignored files: $ignored",
    'Original source archives are not modified; this report records inventory and SHA-256 only.'
)
if ($missing.Count -gt 0) { $summaryLines += 'Missing YYYYMM: ' + ($missing -join ', ') }
[IO.File]::WriteAllLines($summary,$summaryLines,(New-Object System.Text.UTF8Encoding($false)))
Write-Host "Manifest: $manifest"
Write-Host "Summary: $summary"

if (-not $Upload) {
    Write-Host 'SCAN ONLY: no Release was created and no data was uploaded. Review the reports, then rerun with -Upload.'
    return
}

$assetsToUpload = New-Object System.Collections.Generic.List[string]
foreach ($r in $rows) { $assetsToUpload.Add($r.FullName) }
$assetsToUpload.Add($manifest)
$assetsToUpload.Add($summary)

$release = Get-DraftRelease
Write-Host "Draft Release: $($release.html_url)"
foreach ($local in $assetsToUpload) { Upload-One -Path $local -ReleaseId ([int64]$release.id) }

$remote = Get-Assets ([int64]$release.id)
foreach ($local in $assetsToUpload) {
    $n = [IO.Path]::GetFileName($local)
    $h = Get-Sha256 $local
    $b = (Get-Item -LiteralPath $local).Length
    if (-not $remote.ContainsKey($n)) { throw "Final verification missing asset $n." }
    $a = $remote[$n]
    if (($a.State -ne 'uploaded') -or ($a.Size -ne $b) -or ($a.Digest -ne "sha256:$h")) { throw "Final SHA-256 verification failed for $n." }
}
Write-Host 'UPLOAD COMPLETE: all assets match GitHub-reported size and SHA-256.'
Write-Host 'Release remains Draft. Tick-content QA and redistribution permission review are still required before publication.'
Write-Host "Release URL: $($release.html_url)"
