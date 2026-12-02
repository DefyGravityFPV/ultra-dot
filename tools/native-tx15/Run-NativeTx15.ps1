[CmdletBinding()]
param(
    [ValidateSet('Game', 'Cadence')]
    [string]$Scenario = 'Game',
    [ValidateRange(5, 8)]
    [int]$Seconds = 6,
    [string]$CompanionBin = (Join-Path ${env:ProgramFiles(x86)} 'EdgeTX/Companion 3.0/bin'),
    [string]$OutputRoot = (Join-Path $PSScriptRoot '../../.build/native-tx15')
)

$ErrorActionPreference = 'Stop'
if (-not $IsWindows -or -not [Environment]::Is64BitProcess -or $PSVersionTable.PSVersion.Major -lt 7) {
    throw 'Use 64-bit PowerShell 7 or newer on Windows.'
}

$binPath = (Resolve-Path -LiteralPath $CompanionBin).ProviderPath
$testedHashes = [ordered]@{
    'libedgetx-tx15-simulator.dll' = '8AD491A795E65D2D6EB0CF89A837AA555E6EC8221191F75E613DF28E3FB33C55'
    'Qt6Core.dll' = 'B95236241CE0B825857064A386B9A22B0F28FA24F3E246AD63528E87C2688B94'
    'SDL2.dll' = '019FA5E93340EFEB1D75153E97B5D46D624643843DA6A889FCC426B314F8F709'
}
foreach ($name in $testedHashes.Keys) {
    $actual = (Get-FileHash -LiteralPath (Join-Path $binPath $name)).Hash
    if ($actual -ne $testedHashes[$name]) {
        throw "Untested Companion DLL ABI for $name. This host requires the validated x64 TX-15 Companion 3.0.0 build (22b948b2)."
    }
}

$runName = $Scenario.ToLowerInvariant() + '-' + [guid]::NewGuid().ToString('N').Substring(0, 8)
$runPath = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath((Join-Path $OutputRoot $runName))
$cardPath = Join-Path $runPath 'sd'
if ($cardPath -match '[^\u0000-\u00ff]') {
    throw 'Choose an output path representable in Latin-1. This Companion build converts SD paths to Latin-1.'
}

foreach ($folder in 'RADIO', 'MODELS', 'THEMES', 'WIDGETS', 'SCRIPTS/TOOLS') {
    [void](New-Item -ItemType Directory -Path (Join-Path $cardPath $folder) -Force)
}
Copy-Item -LiteralPath (Join-Path $PSScriptRoot 'fixtures/radio.yml') -Destination (Join-Path $cardPath 'RADIO/radio.yml')
Copy-Item -LiteralPath (Join-Path $PSScriptRoot 'fixtures/model.yml') -Destination (Join-Path $cardPath 'MODELS/model1.yml')
'2.12.3' | Set-Content -LiteralPath (Join-Path $cardPath 'edgetx.sdcard.version') -Encoding utf8NoBOM

if ($Scenario -eq 'Game') {
    $gamePath = Join-Path $PSScriptRoot '../../SCRIPTS/TOOLS/Ultra Dot.lua'
    & (Join-Path $PSScriptRoot '../deploy.ps1') -SdRoot $cardPath
    Write-Output ('Game SHA256 ' + (Get-FileHash -LiteralPath $gamePath).Hash)
} else {
    Copy-Item -LiteralPath (Join-Path $PSScriptRoot 'cadence.lua') -Destination (Join-Path $cardPath 'SCRIPTS/TOOLS/Cadence.lua')
}

Add-Type -Path (Join-Path $PSScriptRoot 'NativeTx15.cs')
Write-Output "Isolated simulator run: $runPath"
[NativeTx15]::Run($binPath, $cardPath, $runPath, ($Scenario -eq 'Game'), $Seconds * 1000)
