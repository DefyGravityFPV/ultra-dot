param(
    [ValidateSet('test', 'bench', 'memory', 'all')]
    [string]$Task = 'all',
    [string]$LuaPath,
    [ValidateRange(60, 1000000)]
    [int]$Frames = 6000
)

$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
if ($LuaPath) {
    $LuaPath = (Get-Command -Name $LuaPath -CommandType Application).Source
} else {
    $LuaPath = (Get-Command -Name lua5.3,lua5.4,lua -CommandType Application -ErrorAction SilentlyContinue |
        Select-Object -First 1).Source
}
if (-not $LuaPath) { throw 'Install Lua 5.3 or 5.4, or pass -LuaPath with the interpreter executable.' }

$jobs = if ($Task -eq 'all') { 'test', 'bench', 'memory' } else { $Task }
$runner = Join-Path $PSScriptRoot 'headless.lua'
$tool = Join-Path $root 'SCRIPTS/TOOLS/Ultra Dot.lua'
foreach ($job in $jobs) {
    & $LuaPath $runner $job $tool $Frames
    if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
}
