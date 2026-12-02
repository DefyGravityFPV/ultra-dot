#requires -Version 7.0
[CmdletBinding()]
param(
    [Parameter(Mandatory)][string]$PackagePath,
    [string]$OutputDirectory,
    [ValidateRange(0, 2147483647)][int]$Seed = 7067,
    [ValidateRange(1, 9999999)][int]$Seconds = 300,
    [ValidatePattern('^[a-z]{2}$')][string]$MenuLanguage = 'en',
    [string]$EdgeTxSource = (Join-Path $PSScriptRoot '../.build/edgetx-v2.12.6'),
    [string]$Simulator = (Join-Path $PSScriptRoot '../.build/edgetx-native-wsl/plugins/libedgetx-tx15-simulator.so')
)

$ErrorActionPreference = 'Stop'
$checkout = Split-Path -Parent $PSScriptRoot
$package = (Resolve-Path -LiteralPath $PackagePath).ProviderPath
if (-not [IO.File]::Exists($package)) { throw "Expected a standalone ZIP at $package" }
if (-not $OutputDirectory) { $OutputDirectory = Join-Path (Split-Path -Parent $package) 'review' }
$output = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($OutputDirectory)

if ($IsWindows) {
    $wsl = Get-Command wsl.exe -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
    if (-not $wsl) { throw 'Review recording on Windows requires WSL.' }
}

function Get-NativePath([string]$Path, [string]$Description, [switch]$Directory) {
    if ($IsWindows -and $Path.StartsWith('/')) { return $Path }
    $pathType = if ($Directory) { 'Container' } else { 'Leaf' }
    if (-not (Test-Path -LiteralPath $Path -PathType $pathType)) {
        throw "Missing $Description at $Path. Pass -EdgeTxSource and -Simulator for your build."
    }
    $resolved = (Resolve-Path -LiteralPath $Path).ProviderPath
    if (-not $IsWindows) { return $resolved }
    $native = & $wsl.Source -- wslpath -u $resolved
    if ($LASTEXITCODE -ne 0 -or -not $native) { throw "Could not resolve $Description in WSL." }
    return $native
}

$source = Get-NativePath $EdgeTxSource 'EdgeTX source checkout' -Directory
$library = Get-NativePath $Simulator 'headless TX-15 simulator library'
if ([long]$Seed + [long]$Seconds * 100 -gt [int]::MaxValue) {
    throw 'Review seed and elapsed ticks must fit the EdgeTX Lua integer range.'
}
[void][IO.Directory]::CreateDirectory($output)

$id = [guid]::NewGuid().ToString('N')
$work = Join-Path $checkout ".build/build-review/$id"
$snapshot = Join-Path $work 'package'
$captures = Join-Path $work 'capture'
[void][IO.Directory]::CreateDirectory($snapshot)
[void][IO.Directory]::CreateDirectory($captures)
$archiveCopy = Join-Path $work 'standalone.zip'
[IO.File]::Copy($package, $archiveCopy)
$packageHash = (Get-FileHash -LiteralPath $archiveCopy).Hash
[IO.Compression.ZipFile]::ExtractToDirectory($archiveCopy, $snapshot)

. (Join-Path $PSScriptRoot 'payload.ps1')
$launcher = Join-Path $snapshot $UltraDotLauncher
$launcherSource = Get-Content -LiteralPath $launcher -Raw
$version = [regex]::Match($launcherSource, '(?m)^local VERSION = "(\d+\.\d+\.\d+)"\r?$').Groups[1].Value
if (-not $version) { throw 'Could not read the version from the packaged game.' }

# Copy the recording tools next to the extracted files so record.sh uses the packaged
# Lua, art and audio. This also isolates the recorder from edits during a build.
$snapshotTools = Join-Path $snapshot 'tools'
$snapshotHarness = Join-Path $snapshotTools 'native-tx15'
[void][IO.Directory]::CreateDirectory($snapshotHarness)
Copy-Item -LiteralPath (Join-Path $PSScriptRoot 'playthrough') -Destination $snapshotTools -Recurse
Copy-Item -LiteralPath (Join-Path $PSScriptRoot 'native-tx15/fixtures') -Destination $snapshotHarness -Recurse
$record = Get-NativePath (Join-Path $snapshotTools 'playthrough/record.sh') 'playthrough recorder'
$captureOutput = Get-NativePath $captures 'capture directory' -Directory

Write-Output "Recording Ultra Dot v$version at stock TX-15 cadence (seed $Seed, up to $Seconds seconds)"
if ($IsWindows) {
    & $wsl.Source -- bash $record $source $library $Seed $Seconds $captureOutput human 20 $MenuLanguage
} else {
    & bash $record $source $library $Seed $Seconds $captureOutput human 20 $MenuLanguage
}
if ($LASTEXITCODE -ne 0) { throw "Headless playthrough failed. Capture files are in $work" }

$runs = @(Get-ChildItem -LiteralPath $captures -Directory)
if ($runs.Count -ne 1) { throw "Expected one completed playthrough under $captures" }
$video = Join-Path $runs[0].FullName 'Ultra-Dot-Playthrough.mp4'
$recording = Get-Content -LiteralPath (Join-Path $runs[0].FullName 'recording.txt') -Raw
$summary = ConvertFrom-StringData -StringData $recording
$gameHash = (Get-FileHash -LiteralPath $launcher).Hash
if ($summary.game_sha256 -ine $gameHash -or $summary.seed -ne [string]$Seed -or
    $summary.play_seconds -ne [string]$Seconds -or $summary.callback_hz -ne '20' -or $summary.pilot -ne 'human' -or
    $summary.menu_language -cne $MenuLanguage -or
    $summary.reason -notin 'game-over', 'time-limit' -or -not $summary.level -or -not $summary.lives) {
    throw "The recording does not match the packaged game and requested review settings. See $work"
}
if ((Get-Item -LiteralPath $video).Length -le 0) { throw 'The recorded MP4 is empty.' }

$timestamp = [DateTimeOffset]::UtcNow.ToString('yyyyMMddTHHmmssZ', [Globalization.CultureInfo]::InvariantCulture)
$name = "v$version-$timestamp-$($id.Substring(0, 8))"
$published = Join-Path $output $name
$stage = Join-Path $output ".$name.tmp"
[void][IO.Directory]::CreateDirectory($stage)
[IO.File]::Copy($video, (Join-Path $stage 'Ultra-Dot-Playthrough.mp4'))
$metadata = "source_version=$version`npackage_sha256=$packageHash`n" + $recording
[IO.File]::WriteAllText((Join-Path $stage 'recording.txt'), $metadata, [Text.UTF8Encoding]::new($false))
[IO.Directory]::Move($stage, $published)
Write-Output "Review video with game audio at $(Join-Path $published 'Ultra-Dot-Playthrough.mp4')"
Write-Output "Reached level $($summary.level) with $($summary.lives) hull ($($summary.reason))."
Write-Output "Review summary at $(Join-Path $published 'recording.txt')"
