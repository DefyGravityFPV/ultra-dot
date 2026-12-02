#requires -Version 7.0
[CmdletBinding()]
param([string]$OutputDirectory = (Join-Path $PSScriptRoot '../dist/arcade-cabinet/ultra-dot'))

$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'payload.ps1')
$checkout = Split-Path -Parent $PSScriptRoot
$source = Get-Content -LiteralPath (Join-Path $checkout $UltraDotLauncher) -Raw
$version = [regex]::Match($source, '(?m)^local VERSION = "(\d+\.\d+\.\d+)"\r?$').Groups[1].Value
if (-not $version) { throw 'Could not read the game version from its Lua launcher.' }

$shared = [System.Collections.Generic.List[string]]::new()
$insideStandalone = $false
$standaloneBlocks = 0
foreach ($line in ($source -split '\r?\n')) {
    if ($line -ceq '-- BEGIN STANDALONE') {
        if ($insideStandalone) { throw 'Overlapping standalone sections in the Lua launcher.' }
        $insideStandalone = $true
    } elseif ($line -ceq '-- END STANDALONE') {
        if (-not $insideStandalone) { throw 'Unexpected standalone section terminator in the Lua launcher.' }
        $insideStandalone = $false
        $standaloneBlocks++
    } elseif (-not $insideStandalone) {
        $shared.Add($line)
    }
}
if ($insideStandalone -or $standaloneBlocks -eq 0) { throw 'The Lua launcher has no complete standalone section boundaries.' }

$tail = $shared.Count - 1
while ($tail -ge 0 -and [string]::IsNullOrWhiteSpace($shared[$tail])) { $tail-- }
if ($tail -lt 0 -or $shared[$tail] -cne 'return { init = init, run = run, fastRefresh = true }') {
    throw 'The Lua launcher is missing its standalone module return.'
}
$shared.RemoveAt($tail)

$adapter = Join-Path $PSScriptRoot 'arcade-cabinet'
$marqueeSource = Join-Path $adapter 'marquee.bmp'
$marquee = [IO.File]::ReadAllBytes($marqueeSource)
if ($marquee.Length -lt 54 -or $marquee.Length -gt 384 * 1024 -or
    $marquee[0] -ne 0x42 -or $marquee[1] -ne 0x4d -or
    [BitConverter]::ToInt32($marquee, 18) -ne 120 -or [BitConverter]::ToInt32($marquee, 22) -ne 32 -or
    [BitConverter]::ToUInt16($marquee, 26) -ne 1 -or [BitConverter]::ToUInt16($marquee, 28) -ne 24 -or
    [BitConverter]::ToUInt32($marquee, 30) -ne 0) {
    throw 'Expected marquee.bmp to be a 120 × 32 uncompressed 24-bit BMP.'
}
$pixelOffset = [BitConverter]::ToUInt32($marquee, 10)
if ($pixelOffset -lt 54 -or ($pixelOffset + 120 * 3 * 32) -gt $marquee.Length) {
    throw 'The marquee BMP has an invalid offset or truncated pixel data.'
}

$cues = @(Get-UltraDotPayload $checkout | Where-Object { $_.RelativePath -cmatch '^SCRIPTS/UltraDot/sfx/[a-z0-9_-]+\.wav$' })
$durationRows = foreach ($cue in $cues) {
    $bytes = [IO.FileInfo]::new($cue.Source).Length - 44
    if ($bytes -le 0) { throw "Missing PCM data for $($cue.RelativePath)." }
    $key = [IO.Path]::GetFileNameWithoutExtension($cue.RelativePath)
    $ticks = [int][math]::Ceiling($bytes / 640)
    '    ["{0}"] = {1},' -f $key, $ticks
}
$durations = (@('local cabinetSampleTicks = {') + $durationRows + '}') -join "`n"
$sessionStart = (Get-Content -LiteralPath (Join-Path $adapter 'session-start.lua') -Raw) -replace '\r\n', "`n"
$durationMarker = '(?m)^-- CABINET AUDIO DURATIONS$'
if ([regex]::Matches($sessionStart, $durationMarker).Count -ne 1) {
    throw 'Expected one cabinet audio durations marker in the session adapter.'
}
$sections = @(
    (Get-Content -LiteralPath (Join-Path $adapter 'renderer.lua') -Raw)
    ($sessionStart -creplace $durationMarker, $durations)
    ($shared -join "`n")
    (Get-Content -LiteralPath (Join-Path $adapter 'session-end.lua') -Raw)
)
$entry = (($sections | ForEach-Object { ($_ -replace '\r\n', "`n").TrimEnd() }) -join "`n`n") + "`n"
$license = [IO.File]::ReadAllText((Join-Path $checkout 'LICENSE'))
$legacy = [IO.File]::ReadAllText((Join-Path $checkout 'LICENSE-MIT'))
$notice = "Ultra Dot Arcade Cabinet Integration`nUltra Dot source version: $version`nCabinet ID: ultra-dot`nCabinet API: 1`n`n" +
    "Based on Ultra Dot, created by DefyGravityFPV / Variable Gravity.`n" +
    "The Ultra Dot project synthesized the WAV cues and created the cabinet marquee with OpenAI ImageGen.`n`n" +
    $license + "`n`nEarlier MIT notice retained below.`n`n" + $legacy

$output = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($OutputDirectory)
$media = Join-Path $output 'media'
[void][IO.Directory]::CreateDirectory($media)
$marqueeDestination = Join-Path $media 'marquee.bmp'
[IO.File]::WriteAllBytes($marqueeDestination, $marquee)
if ((Get-FileHash -LiteralPath $marqueeDestination).Hash -cne (Get-FileHash -LiteralPath $marqueeSource).Hash) {
    throw 'Arcade media hash mismatch for marquee.bmp.'
}
foreach ($cue in $cues) {
    $destination = Join-Path $media ([IO.Path]::GetFileName($cue.RelativePath))
    [IO.File]::Copy($cue.Source, $destination, $true)
    if ((Get-FileHash -LiteralPath $destination).Hash -cne $cue.Hash) {
        throw "Arcade media hash mismatch for $($cue.RelativePath)."
    }
}
[IO.File]::WriteAllText((Join-Path $output 'LICENSE.txt'), $notice, [Text.UTF8Encoding]::new($false))
$destination = Join-Path $output 'arcade.lua'
[IO.File]::WriteAllText($destination, $entry, [Text.UTF8Encoding]::new($false))
Write-Output "Exported Ultra Dot $version for cabinet API v1 with a verified marquee and $($cues.Count) WAV cues at $destination"
