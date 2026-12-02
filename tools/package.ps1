#requires -Version 7.0
[CmdletBinding()]
param(
    [string]$OutputDirectory = (Join-Path $PSScriptRoot '../dist'),
    [switch]$SkipReview,
    [ValidateRange(0, 2147483647)][int]$ReviewSeed = 7067,
    [ValidateRange(1, 9999999)][int]$ReviewSeconds = 300,
    [ValidatePattern('^[a-z]{2}$')][string]$ReviewMenuLanguage = 'en',
    [string]$ReviewEdgeTxSource = (Join-Path $PSScriptRoot '../.build/edgetx-v2.12.6'),
    [string]$ReviewSimulator = (Join-Path $PSScriptRoot '../.build/edgetx-native-wsl/plugins/libedgetx-tx15-simulator.so')
)

$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'payload.ps1')
$checkout = Split-Path -Parent $PSScriptRoot
$payload = @(Get-UltraDotPayload $checkout)
$launcher = Get-Content -LiteralPath (Join-Path $checkout $UltraDotLauncher) -Raw
$version = [regex]::Match($launcher, '(?m)^local VERSION = "(\d+\.\d+\.\d+)"\r?$').Groups[1].Value
if (-not $version) { throw 'Could not read the game version from its Lua launcher.' }
$output = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($OutputDirectory)
[void][IO.Directory]::CreateDirectory($output)
$destination = Join-Path $output "Ultra-Dot-EdgeTX-v$version.zip"
$stage = Join-Path $output ('.ultra-dot-' + [guid]::NewGuid().ToString('N') + '.tmp')
$reviewPackage = "$stage.review.zip"

try {
    $archive = [IO.Compression.ZipFile]::Open($stage, [IO.Compression.ZipArchiveMode]::Create)
    try {
        foreach ($item in $payload) {
            [void][IO.Compression.ZipFileExtensions]::CreateEntryFromFile($archive, $item.Source, $item.RelativePath,
                [IO.Compression.CompressionLevel]::Optimal)
        }
    } finally { $archive.Dispose() }

    $archive = [IO.Compression.ZipFile]::OpenRead($stage)
    try {
        if ($archive.Entries.Count -ne $payload.Count) { throw 'Unexpected SD package layout.' }
        foreach ($item in $payload) {
            $entry = $archive.GetEntry($item.RelativePath)
            if (-not $entry) { throw "Missing ZIP entry $($item.RelativePath)." }
            $stream = $entry.Open()
            try { $hash = (Get-FileHash -InputStream $stream).Hash } finally { $stream.Dispose() }
            if ($hash -cne $item.Hash) { throw "ZIP hash mismatch for $($item.RelativePath)." }
        }
    } finally { $archive.Dispose() }
    if (-not $SkipReview) {
        # Retain the exact verified archive while another build may publish the same version.
        [IO.File]::Copy($stage, $reviewPackage)
    }
    [IO.File]::Move($stage, $destination, $true)
    Write-Output "Packaged and verified $($payload.Count) files at $destination"
    & (Join-Path $PSScriptRoot 'export-arcade.ps1') -OutputDirectory (Join-Path $output 'arcade-cabinet/ultra-dot')
    if (-not $SkipReview) {
        $review = @{
            PackagePath = $reviewPackage
            OutputDirectory = Join-Path $output 'review'
            Seed = $ReviewSeed
            Seconds = $ReviewSeconds
            MenuLanguage = $ReviewMenuLanguage
            EdgeTxSource = $ReviewEdgeTxSource
            Simulator = $ReviewSimulator
        }
        & (Join-Path $PSScriptRoot 'review.ps1') @review
    }
} finally {
    if ([IO.File]::Exists($stage)) { [IO.File]::Delete($stage) }
    if ([IO.File]::Exists($reviewPackage)) { [IO.File]::Delete($reviewPackage) }
}
