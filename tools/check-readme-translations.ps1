param(
    [switch]$SourceHash,
    [switch]$Strict
)

$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$translations = @(
    'README.es.md'
    'README.fr.md'
    'README.de.md'
    'README.pt-BR.md'
    'README.it.md'
    'README.nl.md'
    'README.pl.md'
    'README.ru.md'
    'README.uk.md'
    'README.zh-CN.md'
    'README.zh-TW.md'
    'README.ja.md'
    'README.ko.md'
)
$english = [IO.File]::ReadAllText((Join-Path $root 'README.md')).Replace("`r`n", "`n")
# Navigation changes alone do not require a new translation.
$english = [regex]::Replace($english, '\A(?:<details>\n<summary>[^\n]*</summary>\n[\s\S]*?\n</details>|<p align="center"><strong>English</strong>[^\n]*)\n\n', '')
$sha = [Security.Cryptography.SHA256]::Create()
try {
    $bytes = $sha.ComputeHash([Text.Encoding]::UTF8.GetBytes($english))
    $digest = [BitConverter]::ToString($bytes).Replace('-', '').ToLowerInvariant()
} finally {
    $sha.Dispose()
}

if ($SourceHash) {
    $digest
    return
}

$marker = "<!-- Source README.md SHA256: $digest -->"
$stale = $false
foreach ($name in $translations) {
    $path = Join-Path $root ("docs/readme/" + $name)
    if ([IO.File]::Exists($path)) {
        $firstLine = [IO.File]::ReadLines($path) | Select-Object -First 1
        if ($firstLine -ceq $marker) { continue }
    }
    Write-Warning "$name needs review against README.md."
    $stale = $true
}
if (-not $stale) { Write-Output "All $($translations.Count) README translations match the current English source hash." }
if ($stale -and $Strict) { exit 1 }
