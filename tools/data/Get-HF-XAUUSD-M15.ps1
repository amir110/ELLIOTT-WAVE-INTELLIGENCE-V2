[CmdletBinding()]
param(
    [string]$OutputDirectory = (Join-Path $PSScriptRoot 'HF_XAUUSD_M15'),
    [switch]$DownloadRawParquet,
    [switch]$KeepArchives
)

$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12

$Repository = 'amir110/ELLIOTT-WAVE-INTELLIGENCE-V2'
$ReleaseTag = 'hf-xauusd-ticks-2021-2026-v1'
$ReleaseApi = "https://api.github.com/repos/$Repository/releases/tags/$ReleaseTag"
$ExpectedM15CsvSha256 = '6b33f21ac2ed8636eb4064c0eeb33dbc6e154c80ed1bcbdd061ba956f608c086'

function Get-Sha256([string]$Path) {
    return (Get-FileHash -LiteralPath $Path -Algorithm SHA256).Hash.ToLowerInvariant()
}

function Get-ReleaseAsset([object]$Release, [string]$Name) {
    $assetMatches = @($Release.assets | Where-Object { $_.name -eq $Name })
    if ($assetMatches.Count -ne 1) {
        throw "Expected one Release asset named '$Name'; found $($assetMatches.Count)."
    }
    return $assetMatches[0]
}

function Save-VerifiedAsset([object]$Asset, [string]$Destination, [string]$ExpectedSha256 = $null) {
    $parent = Split-Path -Parent $Destination
    if (-not (Test-Path -LiteralPath $parent)) {
        New-Item -ItemType Directory -Path $parent -Force | Out-Null
    }
    if ([string]::IsNullOrWhiteSpace($ExpectedSha256)) {
        if ([string]::IsNullOrWhiteSpace([string]$Asset.digest)) {
            throw "GitHub did not provide a SHA-256 digest for '$($Asset.name)'."
        }
        $ExpectedSha256 = ([string]$Asset.digest -replace '^sha256:', '').ToLowerInvariant()
    }
    if (Test-Path -LiteralPath $Destination) {
        $existing = Get-Item -LiteralPath $Destination
        if ($existing.Length -eq [long]$Asset.size -and (Get-Sha256 $Destination) -eq $ExpectedSha256) {
            Write-Host "VERIFIED_EXISTING $($Asset.name)"
            return
        }
        Remove-Item -LiteralPath $Destination -Force
    }
    $temporary = "$Destination.download"
    Remove-Item -LiteralPath $temporary -Force -ErrorAction SilentlyContinue
    Write-Host "DOWNLOAD $($Asset.name) ($([math]::Round($Asset.size / 1MB, 1)) MiB)"

    $client = New-Object System.Net.WebClient
    $client.Headers.Add('User-Agent', 'EWI-HF-XAUUSD-Release-Downloader')
    try {
        $client.DownloadFile([string]$Asset.browser_download_url, $temporary)
    }
    finally {
        $client.Dispose()
    }

    $downloaded = Get-Item -LiteralPath $temporary
    if ($downloaded.Length -ne [long]$Asset.size) {
        Remove-Item -LiteralPath $temporary -Force
        throw "Size mismatch for '$($Asset.name)': $($downloaded.Length) != $($Asset.size)."
    }
    $actual = Get-Sha256 $temporary
    if ($actual -ne $ExpectedSha256) {
        Remove-Item -LiteralPath $temporary -Force
        throw "SHA-256 mismatch for '$($Asset.name)': $actual != $ExpectedSha256."
    }
    Move-Item -LiteralPath $temporary -Destination $Destination -Force
    Write-Host "DOWNLOAD_PASS $($Asset.name) sha256=$actual"
}

if (-not (Test-Path -LiteralPath $OutputDirectory)) {
    New-Item -ItemType Directory -Path $OutputDirectory -Force | Out-Null
}
$OutputDirectory = (Resolve-Path -LiteralPath $OutputDirectory).Path

$headers = @{ 'User-Agent' = 'EWI-HF-XAUUSD-Release-Downloader'; 'Accept' = 'application/vnd.github+json' }
Write-Host "Reading GitHub Release metadata: $ReleaseTag"
$release = Invoke-RestMethod -Uri $ReleaseApi -Headers $headers -Method Get

if (-not $DownloadRawParquet) {
    $assetName = 'HF_XAUUSD_M15_BID_ASK_2021-2026_v1.zip'
    $asset = Get-ReleaseAsset $release $assetName
    $archivePath = Join-Path $OutputDirectory $assetName
    Save-VerifiedAsset $asset $archivePath

    $extractDirectory = Join-Path $OutputDirectory 'M15'
    if (-not (Test-Path -LiteralPath $extractDirectory)) {
        New-Item -ItemType Directory -Path $extractDirectory -Force | Out-Null
    }
    Expand-Archive -LiteralPath $archivePath -DestinationPath $extractDirectory -Force

    $csvPath = Join-Path $extractDirectory 'XAUUSD_M15_HF_TICK_UTC.csv'
    $metaPath = Join-Path $extractDirectory 'XAUUSD_M15_HF_TICK_UTC.meta.json'
    if (-not (Test-Path -LiteralPath $csvPath) -or -not (Test-Path -LiteralPath $metaPath)) {
        throw 'The processed M15 archive is missing its CSV or metadata file.'
    }
    $meta = Get-Content -LiteralPath $metaPath -Raw | ConvertFrom-Json
    $csvHash = Get-Sha256 $csvPath
    if ($meta.rows -ne 118272 -or $meta.csv_sha256 -ne $ExpectedM15CsvSha256 -or $csvHash -ne $ExpectedM15CsvSha256) {
        throw "M15 CSV acceptance mismatch: rows=$($meta.rows), hash=$csvHash."
    }
    Write-Host ''
    Write-Host 'HF_XAUUSD_M15_DOWNLOAD_PASS' -ForegroundColor Green
    Write-Host "CSV: $csvPath"
    Write-Host "Bars: $($meta.rows)"
    Write-Host "UTC: $($meta.first_bar_utc) .. $($meta.last_bar_utc)"
    Write-Host "SHA-256: $csvHash"
    Write-Host 'The raw 2.65 GB Parquet archive was not downloaded.'
    exit 0
}

# Optional full raw archive mode. It downloads roughly 2.65 GB and extracts 174 Parquet partitions.
$manifestUrl = "https://raw.githubusercontent.com/$Repository/main/EWTargetCoverage/HF_XAUUSD_PUBLIC_DATA/HF_XAUUSD_RAW_SHARD_MANIFEST_20261223.json"
$manifest = Invoke-RestMethod -Uri $manifestUrl -Headers $headers -Method Get
if ($manifest.source -ne 'CarlosSilva1/xauusd-ticks' -or $manifest.revision -ne 'd14fc64dc3b0452732e60662d94b500a6bb3d534') {
    throw 'Pinned Hugging Face source/revision mismatch in raw shard manifest.'
}
$rawDirectory = Join-Path $OutputDirectory 'raw-parquet'
if (-not (Test-Path -LiteralPath $rawDirectory)) {
    New-Item -ItemType Directory -Path $rawDirectory -Force | Out-Null
}

foreach ($shard in $manifest.shards) {
    $asset = Get-ReleaseAsset $release ([string]$shard.file)
    if ([long]$asset.size -ne [long]$shard.bytes) {
        throw "Release metadata size mismatch for $($shard.file)."
    }
    $archivePath = Join-Path $OutputDirectory ([string]$shard.file)
    Save-VerifiedAsset $asset $archivePath ([string]$shard.sha256)
    Expand-Archive -LiteralPath $archivePath -DestinationPath $rawDirectory -Force
    if (-not $KeepArchives) {
        Remove-Item -LiteralPath $archivePath -Force
    }
}

$parquetFiles = @(Get-ChildItem -LiteralPath $rawDirectory -Filter '*.parquet' -File -Recurse)
if ($parquetFiles.Count -ne 174) {
    throw "Expected 174 extracted Parquet partitions, found $($parquetFiles.Count)."
}
$totalBytes = ($parquetFiles | Measure-Object -Property Length -Sum).Sum
if ([long]$totalBytes -ne [long]$manifest.parquet_bytes) {
    throw "Extracted Parquet byte count mismatch: $totalBytes != $($manifest.parquet_bytes)."
}
Write-Host ''
Write-Host 'HF_XAUUSD_RAW_PARQUET_DOWNLOAD_PASS' -ForegroundColor Green
Write-Host "Partitions: $($parquetFiles.Count)"
Write-Host "Bytes: $totalBytes"
Write-Host "Folder: $rawDirectory"
Write-Host 'No data was uploaded back to GitHub; the source Release already contains these verified shards.'
