#requires -Version 7.0
[CmdletBinding()]
param([string]$LuaPath = 'lua5.3')

$ErrorActionPreference = 'Stop'
$checkout = Split-Path -Parent $PSScriptRoot
$lua = (Get-Command -Name $LuaPath -CommandType Application | Select-Object -First 1).Source
. (Join-Path $PSScriptRoot 'payload.ps1')

& pwsh -NoProfile -File (Join-Path $PSScriptRoot 'check-readme-translations.ps1') -Strict
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
& (Join-Path $PSScriptRoot 'make-screen-bands.ps1') -Check

$work = Join-Path $checkout ('.build/contribution-check/' + [guid]::NewGuid().ToString('N'))
$output = Join-Path $work 'dist'
$sd = Join-Path $work 'sd'
& (Join-Path $PSScriptRoot 'package.ps1') -SkipReview -OutputDirectory $output
$zip = Get-ChildItem -LiteralPath $output -File -Filter 'Ultra-Dot-EdgeTX-v*.zip'
$unpacked = Join-Path $work 'package'
[IO.Compression.ZipFile]::ExtractToDirectory($zip.FullName, $unpacked)

$cabinet = Join-Path $output 'arcade-cabinet/ultra-dot/arcade.lua'
& $lua (Join-Path $PSScriptRoot 'arcade-cabinet/smoke.lua') $cabinet --require-credits
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }

New-Item -ItemType Directory -Force -Path (Join-Path $sd 'RADIO'), (Join-Path $sd 'MODELS') | Out-Null
$fixtures = Join-Path $PSScriptRoot 'native-tx15/fixtures'
Copy-Item -LiteralPath (Join-Path $fixtures 'radio.yml') -Destination (Join-Path $sd 'RADIO/radio.yml')
Copy-Item -LiteralPath (Join-Path $fixtures 'model.yml') -Destination (Join-Path $sd 'MODELS/model1.yml')
& (Join-Path $PSScriptRoot 'deploy.ps1') -SdRoot $sd
$packagedLauncher = Join-Path $unpacked $UltraDotLauncher
$installedLauncher = Join-Path $sd $UltraDotLauncher
if ((Get-FileHash -LiteralPath $packagedLauncher).Hash -cne (Get-FileHash -LiteralPath $installedLauncher).Hash) {
    throw 'The isolated SD launcher differs from the standalone ZIP.'
}
& $lua (Join-Path $PSScriptRoot 'headless.lua') test $installedLauncher
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
& $lua (Join-Path $PSScriptRoot 'locale-smoke.lua') (Join-Path $sd 'SCRIPTS/UltraDot/locales')
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
& $lua (Join-Path $PSScriptRoot 'score-auth-smoke.lua') (Join-Path $sd 'SCRIPTS/UltraDot/scores.lua')
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }

Write-Output "Isolated contribution check passed in $work"
