#requires -Version 5.1
[CmdletBinding(SupportsShouldProcess)]
param(
    [Parameter(Mandatory)]
    [string]$SdRoot,
    [switch]$Eject,
    [switch]$NoEject
)

$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'payload.ps1')
$runningOnWindows = [Environment]::OSVersion.Platform -eq [PlatformID]::Win32NT

function Write-DeployBanner([string]$ColorMode) {
    $titleRows = @(
        '##  ##  ##      ######  #####    ####       #####    ####   ######',
        '##  ##  ##        ##    ##  ##  ##  ##      ##  ##  ##  ##    ##  ',
        '##  ##  ##        ##    #####   ######      ##  ##  ##  ##    ##  ',
        '##  ##  ##        ##    ## ##   ##  ##      ##  ##  ##  ##    ##  ',
        ' ####   ######    ##    ##  ##  ##  ##      #####    ####     ##  '
    )
    $width = 76
    $innerWidth = $width - 2
    $border = '+' + ('-' * $innerWidth) + '+'
    $rows = @($border)
    foreach ($line in (@('') + $titleRows + @('', '[ EDGETX DEPLOY ]', ''))) {
        $left = [int][Math]::Floor(($innerWidth - $line.Length) / 2)
        $right = $innerWidth - $line.Length - $left
        $rows += '|' + (' ' * $left) + $line + (' ' * $right) + '|'
    }
    $rows += $border

    if ($ColorMode -eq 'Plain') {
        foreach ($line in $rows) { Write-Host $line }
        return
    }

    # Aqua, ice blue, ultraviolet, and plasma pink.
    $palette = foreach ($hex in '67F7F3', '7EB8FF', 'C19AFF', 'FF9AD7') {
        $rgb = [Convert]::ToInt32($hex, 16)
        [pscustomobject]@{ R = ($rgb -shr 16); G = (($rgb -shr 8) -band 255); B = ($rgb -band 255) }
    }
    $consolePalette = @('Cyan', 'White', 'Magenta', 'Magenta')
    $escape = [char]27
    $rowWeight = 2.2
    $lastStop = $palette.Count - 1
    $range = ($width - 1) + $rowWeight * ($rows.Count - 1)

    for ($row = 0; $row -lt $rows.Count; $row++) {
        $line = $rows[$row]
        $rowOffset = $rowWeight * $row
        if ($ColorMode -eq 'TrueColor') {
            $colored = [Text.StringBuilder]::new()
            for ($column = 0; $column -lt $width; $column++) {
                $character = $line[$column]
                if ($character -ne ' ') {
                    $position = ($column + $rowOffset) * $lastStop / $range
                    $index = [Math]::Min($lastStop - 1, [int][Math]::Floor($position))
                    $fraction = $position - $index
                    $start = $palette[$index]
                    $end = $palette[$index + 1]
                    $r = [int][Math]::Round($start.R + ($end.R - $start.R) * $fraction)
                    $g = [int][Math]::Round($start.G + ($end.G - $start.G) * $fraction)
                    $b = [int][Math]::Round($start.B + ($end.B - $start.B) * $fraction)
                    [void]$colored.Append("${escape}[38;2;$r;$g;${b}m")
                }
                [void]$colored.Append($character)
            }
            [void]$colored.Append("${escape}[0m")
            Write-Host ($colored.ToString())
        } else {
            $segmentStart = 0
            $segmentColor = $null
            for ($column = 0; $column -lt $width; $column++) {
                $index = [int][Math]::Floor((($column + $rowOffset) * $lastStop / $range) + 0.5)
                $color = $consolePalette[$index]
                if ($segmentColor -and $segmentColor -ne $color) {
                    Write-Host ($line.Substring($segmentStart, $column - $segmentStart)) -ForegroundColor $segmentColor -NoNewline
                    $segmentStart = $column
                }
                $segmentColor = $color
            }
            Write-Host ($line.Substring($segmentStart)) -ForegroundColor $segmentColor
        }
    }
}

$bannerMode = 'Plain'
if (-not [Console]::IsOutputRedirected -and -not (Test-Path -LiteralPath 'Env:NO_COLOR') -and $env:TERM -ne 'dumb') {
    $virtualTerminal = $Host.UI.PSObject.Properties['SupportsVirtualTerminal']
    $trueColor = $env:COLORTERM -match '^(truecolor|24bit)$' -or $env:WT_SESSION -or
        $env:TERM -match '(^|-)(direct|truecolor)($|-)' -or $env:TERM_PROGRAM -in 'vscode', 'WezTerm', 'iTerm.app'
    $bannerMode = if ($virtualTerminal -and $virtualTerminal.Value -and $trueColor) { 'TrueColor' } else { 'Console' }
}
Write-DeployBanner $bannerMode

function Assert-NormalPath([string]$Path) {
    $item = Get-Item -LiteralPath $Path -Force -ErrorAction SilentlyContinue
    if ($item -and ($item.Attributes -band [IO.FileAttributes]::ReparsePoint)) {
        throw "EdgeTX path points outside its normal storage layout: $Path"
    }
}

function Install-VerifiedFile($Item, [string]$Destination, [IO.FileInfo]$CacheFile) {
    $alreadyInstalled = (Test-Path -LiteralPath $Destination -PathType Leaf) -and
        (Get-FileHash -LiteralPath $Destination).Hash -ceq $Item.Hash
    if (-not $alreadyInstalled) {
        $directory = Split-Path -Parent $Destination
        [void][IO.Directory]::CreateDirectory($directory)
        $stage = Join-Path $directory ('.ultra-dot-' + [guid]::NewGuid().ToString('N') + '.tmp')
        try {
            [IO.File]::Copy($Item.Source, $stage)
            if ((Get-FileHash -LiteralPath $stage).Hash -cne $Item.Hash) { throw "Staged hash mismatch for $Destination." }
            if ($CacheFile) {
                $floorTime = $CacheFile.LastWriteTimeUtc.AddSeconds(4)
                $newTime = if ($floorTime -gt [DateTime]::UtcNow) { $floorTime } else { [DateTime]::UtcNow }
                [IO.File]::SetLastWriteTimeUtc($stage, $newTime)
            }
            $handle = [IO.File]::Open($stage, 'Open', 'ReadWrite', 'None')
            try { $handle.Flush($true) } finally { $handle.Dispose() }
            if ($PSVersionTable.PSEdition -eq 'Desktop') {
                [UltraDotStorageInterop]::CommitFile($stage, $Destination)
            } else {
                [IO.File]::Move($stage, $Destination, $true)
            }
        } finally {
            if ([IO.File]::Exists($stage)) { [IO.File]::Delete($stage) }
        }
    }
    if ((Get-FileHash -LiteralPath $Destination).Hash -cne $Item.Hash) {
        throw "SHA-256 verification failed at $Destination."
    }

    # EdgeTX prefers existing bytecode when its timestamp is at least as new as the source.
    if ($CacheFile -and [IO.File]::GetLastWriteTimeUtc($Destination) -le $CacheFile.LastWriteTimeUtc) {
        [IO.File]::SetLastWriteTimeUtc($Destination, $CacheFile.LastWriteTimeUtc.AddSeconds(4))
        if ([IO.File]::GetLastWriteTimeUtc($Destination) -le $CacheFile.LastWriteTimeUtc) {
            throw 'Could not give the deployed Lua precedence over its compiled cache.'
        }
    }
}

function Get-EjectDevice([string]$Drive) {
    $logical = Get-CimInstance -ClassName Win32_LogicalDisk -Filter "DeviceID='$Drive'"
    if (-not $logical) { throw "Could not identify the mounted volume at $Drive." }
    $partitions = @(Get-CimAssociatedInstance -InputObject $logical `
        -Association Win32_LogicalDiskToPartition -ResultClassName Win32_DiskPartition)
    $disks = @($partitions | Get-CimAssociatedInstance `
        -Association Win32_DiskDriveToDiskPartition -ResultClassName Win32_DiskDrive)
    if ($disks.Count -ne 1 -or -not $disks[0].PNPDeviceID -or
        ($logical.DriveType -ne 2 -and $disks[0].InterfaceType -ne 'USB')) {
        throw "Could not identify a single removable disk behind $Drive."
    }

    $device = $disks[0].PNPDeviceID
    if ($device -like 'USBSTOR\*' -and (Get-Command Get-PnpDeviceProperty -ErrorAction SilentlyContinue)) {
        $parent = (Get-PnpDeviceProperty -InstanceId $device -KeyName DEVPKEY_Device_Parent `
            -ErrorAction SilentlyContinue).Data
        if ($parent -match '^USB\\VID_[0-9A-F]{4}&PID_[0-9A-F]{4}[^\\]*\\') {
            $children = @((Get-PnpDeviceProperty -InstanceId $parent -KeyName DEVPKEY_Device_Children `
                -ErrorAction SilentlyContinue).Data)
            # A dedicated USB function is safe to request. Never eject a shared parent or hub.
            if ($children.Count -eq 1 -and $children[0] -ieq $device) { return $parent }
        }
    }
    return $device
}

function Initialize-WindowsStorage {
    if ('UltraDotStorageInterop' -as [type]) { return }
    Add-Type -TypeDefinition @'
using System;
using System.ComponentModel;
using System.Runtime.InteropServices;
using System.Text;

public static class UltraDotStorageInterop
{
    private const uint ReplaceExisting = 0x1;
    private const uint WriteThrough = 0x8;

    [DllImport("kernel32.dll", CharSet = CharSet.Unicode, ExactSpelling = true, SetLastError = true)]
    private static extern bool MoveFileExW(string source, string destination, uint flags);

    [DllImport("cfgmgr32.dll", CharSet = CharSet.Unicode, ExactSpelling = true)]
    private static extern uint CM_Locate_DevNodeW(out uint node, string id, uint flags);

    [DllImport("cfgmgr32.dll", CharSet = CharSet.Unicode, ExactSpelling = true)]
    private static extern uint CM_Request_Device_EjectW(uint node, out uint veto, StringBuilder name,
        uint nameLength, uint flags);

    public static void CommitFile(string source, string destination)
    {
        if (!MoveFileExW(source, destination, ReplaceExisting | WriteThrough))
            throw new Win32Exception(Marshal.GetLastWin32Error());
    }

    public static uint RequestEject(string id, out uint veto, out string vetoName)
    {
        uint node;
        uint result = CM_Locate_DevNodeW(out node, id, 0);
        if (result != 0)
            throw new InvalidOperationException(string.Format("Device lookup returned CONFIGRET 0x{0:X}.", result));
        var owner = new StringBuilder(512);
        result = CM_Request_Device_EjectW(node, out veto, owner, (uint)owner.Capacity, 0);
        vetoName = owner.ToString();
        return result;
    }
}
'@
}

function Invoke-SafeEject([string]$Drive, [string]$Device) {
    $location = Get-Location
    if ($location.Provider.Name -eq 'FileSystem' -and
        [IO.Path]::GetPathRoot($location.ProviderPath).TrimEnd('\') -ieq $Drive) {
        Set-Location -LiteralPath $env:SystemRoot
    }
    if ([IO.Path]::GetPathRoot([Environment]::CurrentDirectory).TrimEnd('\') -ieq $Drive) {
        [Environment]::CurrentDirectory = $env:SystemRoot
    }

    # Give pending closes and volume activity time to finish before retrying the same device.
    $removeVetoed = 0x17
    [uint32]$veto = 0
    [string]$vetoName = ''
    foreach ($delay in 0, 500, 1000, 2000) {
        if ($delay) { Start-Sleep -Milliseconds $delay }
        $status = [UltraDotStorageInterop]::RequestEject($Device, [ref]$veto, [ref]$vetoName)
        $retryable = $veto -in 2, 3, 4, 5 -or ($veto -eq 6 -and $vetoName -like 'STORAGE\Volume\*')
        if ($status -ne $removeVetoed -or -not $retryable) { break }
    }
    if ($status -ne 0) {
        throw ('Windows declined safe removal of {0} (CONFIGRET 0x{1:X}, veto {2}).' -f $Drive, $status, $veto)
    }

    $deadline = [DateTime]::UtcNow.AddSeconds(12)
    do {
        if (-not (Get-CimInstance -ClassName Win32_LogicalDisk -Filter "DeviceID='$Drive'")) {
            Write-Output "Safely ejected $Drive"
            return
        }
        Start-Sleep -Milliseconds 250
    } while ([DateTime]::UtcNow -lt $deadline)
    throw "Windows accepted safe removal, but $Drive is still mounted."
}

if ($runningOnWindows -and $SdRoot -match '^[A-Za-z]:$') { $SdRoot += '\' }
if ($env:ULTRADOT_LAUNCH_DIRECTORY -and -not [IO.Path]::IsPathRooted($SdRoot)) {
    $SdRoot = Join-Path $env:ULTRADOT_LAUNCH_DIRECTORY $SdRoot
}
$root = (Resolve-Path -LiteralPath $SdRoot).ProviderPath
if (-not (Test-Path -LiteralPath $root -PathType Container)) { throw "Expected an EdgeTX storage directory at $root." }
Assert-NormalPath $root

$drive = [IO.Path]::GetPathRoot($root).TrimEnd('\')
$driveRoot = $runningOnWindows -and $drive -match '^[A-Za-z]:$' -and $root.TrimEnd('\') -ieq $drive
if ($driveRoot -and $drive -ieq $env:SystemDrive) { throw 'Select the EdgeTX storage drive.' }
if ($Eject -and -not $driveRoot) { throw '-Eject requires the root of a Windows removable drive.' }
# Honor the legacy explicit -Eject:$false as well as -NoEject.
$ejectAfterInstall = $driveRoot -and -not $NoEject -and
    ($Eject -or -not $PSBoundParameters.ContainsKey('Eject'))

$marker = Join-Path $root 'edgetx.sdcard.version'
$radioFiles = (Test-Path -LiteralPath (Join-Path $root 'RADIO') -PathType Container) -and
    (Test-Path -LiteralPath (Join-Path $root 'MODELS') -PathType Container)
if (-not ((Test-Path -LiteralPath $marker -PathType Leaf) -or $radioFiles)) {
    throw "Could not recognize EdgeTX storage at $root. Select the card root."
}

$payload = @(Get-UltraDotPayload (Split-Path -Parent $PSScriptRoot))
$cache = [IO.Path]::ChangeExtension((Join-Path $root $UltraDotLauncher), '.luac')
foreach ($relativePath in 'SCRIPTS', 'SCRIPTS/TOOLS', 'SCRIPTS/UltraDot', 'SCRIPTS/UltraDot/sfx') {
    Assert-NormalPath (Join-Path $root $relativePath)
}
foreach ($item in $payload) { Assert-NormalPath (Join-Path $root $item.RelativePath) }
Assert-NormalPath $cache

$action = if ($ejectAfterInstall) { 'Install Ultra Dot, verify SHA-256 and safely eject' } else { 'Install Ultra Dot and verify SHA-256' }
if (-not $PSCmdlet.ShouldProcess($root, $action)) { return }
if ($ejectAfterInstall -or $PSVersionTable.PSEdition -eq 'Desktop') { Initialize-WindowsStorage }
$device = if ($ejectAfterInstall) { Get-EjectDevice $drive }

$cacheFile = Get-Item -LiteralPath $cache -Force -ErrorAction SilentlyContinue
if ($cacheFile -and $cacheFile -isnot [IO.FileInfo]) { throw "Expected a file at $cache." }
foreach ($item in $payload) {
    $destination = Join-Path $root $item.RelativePath
    $compiled = if ($item.RelativePath -ceq $UltraDotLauncher) { $cacheFile }
    Install-VerifiedFile $item $destination $compiled
}

Write-Output "Installed and verified $($payload.Count) Ultra Dot files at $root"
if ($ejectAfterInstall) {
    try {
        Invoke-SafeEject $drive $device
    } catch {
        Write-Warning "Ultra Dot is installed and verified. Ejection was not confirmed. $($_.Exception.Message)"
        Write-Warning "Close any File Explorer windows or apps using $drive, switch terminals away from it, then retry the launcher. It skips files that already match."
        exit 2
    }
}
