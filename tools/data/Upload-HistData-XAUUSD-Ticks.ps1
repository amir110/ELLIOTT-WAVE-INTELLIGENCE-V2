[CmdletBinding()]
param(
    [Parameter(Mandatory=$true)]
    [ValidateScript({ Test-Path -LiteralPath $_ -PathType Container })]
    [string]$RootPath,
    [string]$Repository = 'amir110/ELLIOTT-WAVE-INTELLIGENCE-V2',
    [string]$ReleaseTag = 'histdata-xauusd-ticks-source-v1',
    [string]$ReportDirectory = (Join-Path (Get-Location).Path 'HistData_Upload_Reports'),
    [switch]$Upload,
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
