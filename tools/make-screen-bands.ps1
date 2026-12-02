#requires -Version 7.0
[CmdletBinding()]
param([switch]$Check)

$ErrorActionPreference = 'Stop'
$art = Join-Path $PSScriptRoot '../SCRIPTS/UltraDot'
$width = 240
$height = 160
$stride = 720
$headerSize = 54
$step = 16

function Read-ScreenBitmap([string]$Path) {
    $bytes = [IO.File]::ReadAllBytes($Path)
    if ($bytes.Length -lt $headerSize) { throw "Truncated bitmap: $Path" }
    $reader = [IO.BinaryReader]::new([IO.MemoryStream]::new($bytes, $false))
    try {
        $signature = $reader.ReadUInt16()
        $reader.BaseStream.Position = 10
        $offset = $reader.ReadUInt32()
        $dibSize = $reader.ReadUInt32()
        $sourceWidth = $reader.ReadInt32()
        $sourceHeight = $reader.ReadInt32()
        $planes = $reader.ReadUInt16()
        $depth = $reader.ReadUInt16()
        $encoding = $reader.ReadUInt32()
        if ($signature -ne 0x4d42 -or $dibSize -lt 40 -or $offset -lt 14 + $dibSize -or
            $sourceWidth -ne $width -or $sourceHeight -notin $height, (-$height) -or
            $planes -ne 1 -or $depth -ne 24 -or $encoding -ne 0 -or $bytes.Length -lt $offset + $stride * $height) {
            throw "Expected an uncompressed 240 x 160 24-bit BMP: $Path"
        }
        return @{ Bytes = $bytes; PixelOffset = $offset; TopDown = $sourceHeight -lt 0 }
    } finally { $reader.Dispose() }
}

function New-ScreenBand($Image, [int]$Top) {
    $rows = [Math]::Min($step + 2, $height - $Top)
    $size = $stride * $rows
    $band = [byte[]]::new($headerSize + $size)
    $writer = [IO.BinaryWriter]::new([IO.MemoryStream]::new($band))
    try {
        $writer.Write([uint16]0x4d42)
        $writer.Write([uint32]$band.Length)
        $writer.Write([uint32]0)
        $writer.Write([uint32]$headerSize)
        $writer.Write([uint32]40)
        $writer.Write([int32]$width)
        $writer.Write([int32]$rows)
        $writer.Write([uint16]1)
        $writer.Write([uint16]24)
        $writer.Write([uint32]0)
        $writer.Write([uint32]$size)
        # The remaining four BITMAPINFOHEADER fields are zero-filled.
    } finally { $writer.Dispose() }

    for ($row = 0; $row -lt $rows; $row++) {
        $displayRow = $Top + $row
        $sourceRow = if ($Image.TopDown) { $displayRow } else { $height - 1 - $displayRow }
        $destinationRow = $rows - 1 - $row
        [Buffer]::BlockCopy($Image.Bytes, $Image.PixelOffset + $sourceRow * $stride,
            $band, $headerSize + $destinationRow * $stride, $stride)
    }
    return ,$band
}

$count = 0
foreach ($scene in 'title', 'signal-lost', 'rf-hold') {
    $image = Read-ScreenBitmap (Join-Path $art "$scene.bmp")
    for ($top = 0; $top -lt $height; $top += $step) {
        $path = Join-Path $art "${scene}_band_$top.bmp"
        $band = New-ScreenBand $image $top
        if ($Check) {
            if (-not [IO.File]::Exists($path) -or
                [Convert]::ToBase64String([IO.File]::ReadAllBytes($path)) -cne [Convert]::ToBase64String($band)) {
                throw "Screen band is missing or stale: $path. Run tools/make-screen-bands.ps1 to regenerate it."
            }
        } else {
            [IO.File]::WriteAllBytes($path, $band)
        }
        $count++
    }
}

$action = if ($Check) { 'Verified' } else { 'Generated' }
Write-Output "$action $count screen bands."
