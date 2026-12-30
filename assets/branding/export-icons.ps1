# Run on Windows with PowerShell. Builds consume the checked-in files directly.
using namespace System.Windows.Media
using namespace System.Windows.Media.Imaging
using namespace System.IO
param([switch]$Check)

$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName PresentationCore
function Read-IconArt([string]$file, [int]$minimum) {
    $source = [BitmapFrame]::Create([uri](Join-Path $PSScriptRoot $file))
    if ($source.PixelWidth -ne $source.PixelHeight -or $source.PixelWidth -lt $minimum) {
        throw "Expected square artwork of at least $minimum px: $file"
    }
    return [FormatConvertedBitmap]::new($source, [PixelFormats]::Pbgra32, $null, 0)
}
$original = Read-IconArt 'openpal4-source.png' 1024
$compact = Read-IconArt 'openpal4-small.png' 64
$square = Read-IconArt 'openpal4-square.png' 256
$backdrop = [BrushConverter]::new().ConvertFromString('#D9F4FF')

function Get-IconFrame([int]$size, [int]$inset = 0, [switch]$Opaque, [BitmapSource]$art = $original) {
    $ratio = ($size - 2 * $inset) / $art.PixelWidth
    $scaled = [TransformedBitmap]::new($art, [ScaleTransform]::new($ratio, $ratio))
    $format = [PixelFormats]::Bgra32
    if ($inset -or $Opaque) {
        $visual = [DrawingVisual]::new()
        $ctx = $visual.RenderOpen()
        if ($Opaque) {
            $ctx.DrawRectangle($backdrop, $null, [Windows.Rect]::new(0, 0, $size, $size))
            $format = [PixelFormats]::Rgb24
        }
        $ctx.DrawImage($scaled, [Windows.Rect]::new($inset, $inset, $scaled.PixelWidth, $scaled.PixelHeight))
        $ctx.Close()
        $scaled = [RenderTargetBitmap]::new($size, $size, 96, 96, [PixelFormats]::Pbgra32)
        $scaled.Render($visual)
    }
    return [BitmapFrame]::Create([FormatConvertedBitmap]::new($scaled, $format, $null, 0))
}

function Get-IconBytes($frame, $encoder = [PngBitmapEncoder]::new()) {
    $buffer = [MemoryStream]::new()
    $encoder.Frames.Add($frame)
    $encoder.Save($buffer)
    return ,$buffer.ToArray()
}

function Write-PlatformIcon([string]$path, [byte[]]$bytes) {
    if ($Check) {
        if (![File]::Exists($path) -or ![Linq.Enumerable]::SequenceEqual([File]::ReadAllBytes($path), $bytes)) {
            throw "Missing or outdated icon: $path"
        }
        return
    }
    [Directory]::CreateDirectory([Path]::GetDirectoryName($path)) | Out-Null
    [File]::WriteAllBytes($path, $bytes)
}

$android = Join-Path $PSScriptRoot '../../launcher/ports/android/res/drawable-xxxhdpi'
# Keep the full artwork and the existing adaptive-icon safe area on Android.
Write-PlatformIcon "$android/ic_launcher_foreground.png" (Get-IconBytes (Get-IconFrame 432 112))
$standard = Get-IconBytes (Get-IconFrame 256)
Write-PlatformIcon "$PSScriptRoot/openpal4.png" $standard
$harmony = Join-Path $PSScriptRoot '../../game/ports/harmonyos/ohos-app'
if ([Directory]::Exists($harmony)) {
    Write-PlatformIcon "$harmony/AppScope/resources/base/media/app_icon.png" $standard
}
Write-PlatformIcon "$PSScriptRoot/openpal4-ios.png" (Get-IconBytes (Get-IconFrame 1024 -Opaque))
$jpeg = [JpegBitmapEncoder]::new()
$jpeg.QualityLevel = 96
Write-PlatformIcon "$PSScriptRoot/openpal4.jpg" (Get-IconBytes (Get-IconFrame 256 -Opaque -art $square) $jpeg)

function Get-DesktopIconBytes([int]$size) {
    $artwork = if ($size -le 64) { $compact } else { $original }
    return ,(Get-IconBytes (Get-IconFrame $size -art $artwork))
}

# ICNS chunks have a four-character tag and big-endian length including the header.
$stream = [MemoryStream]::new()
$writer = [BinaryWriter]::new($stream)
$writer.Write([Text.Encoding]::ASCII.GetBytes('icns'))
$writer.Write([int]0)
$slots = [ordered]@{icp4=16;ic11=32;icp5=32;ic12=64;ic07=128;ic13=256;ic08=256;ic14=512;ic09=512;ic10=1024}
foreach ($slot in $slots.GetEnumerator()) {
    $bytes = Get-DesktopIconBytes $slot.Value
    $writer.Write([Text.Encoding]::ASCII.GetBytes($slot.Key))
    $writer.Write([Net.IPAddress]::HostToNetworkOrder([int]($bytes.Length + 8)))
    $writer.Write($bytes)
}
$stream.Position = 4
$writer.Write([Net.IPAddress]::HostToNetworkOrder([int]$stream.Length))
Write-PlatformIcon "$PSScriptRoot/openpal4.icns" ($stream.ToArray())
$writer.Dispose()

# Windows accepts PNG entries in ICO since Vista (the RW port targets Windows 7).
$sizes = 16,20,24,32,40,48,64,96,128,256
$stream = [MemoryStream]::new()
$writer = [BinaryWriter]::new($stream)
$writer.Write([uint16]0)
$writer.Write([uint16]1)
$writer.Write([uint16]$sizes.Count)
$offset = 6 + 16 * $sizes.Count
foreach ($size in $sizes) {
    $bytes = Get-DesktopIconBytes $size
    $writer.Write([byte]($size % 256))
    $writer.Write([byte]($size % 256))
    $writer.Write([uint16]0)
    $writer.Write([uint16]1)
    $writer.Write([uint16]32)
    $writer.Write([int]$bytes.Length)
    $writer.Write([int]$offset)
    $entry = $stream.Position
    $stream.Position = $offset
    $writer.Write($bytes)
    $offset = $stream.Position
    $stream.Position = $entry
}
Write-PlatformIcon "$PSScriptRoot/openpal4-source.ico" ($stream.ToArray())
$writer.Dispose()
