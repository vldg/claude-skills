[CmdletBinding()]
param(
    # A release of Product.psd1 whose brcc32.exe compiles the resource; the newest by default.
    [string]$DelphiVersion,
    [string]$DelphiBin,
    # Writes the .rc and compiles the .dcr from the images already there, without drawing:
    # for icons drawn by hand or by another tool.
    [switch]$ResourcesOnly
)

# Draws one palette icon per component of Product.psd1 (Components): a monogram of its
# Text, white on a rounded square of IconColor, at 16, 24, 32 and 128 pixels. Then
# writes <RegistrationUnit>.rc beside the registration unit and compiles it with brcc32
# into <RegistrationUnit>.dcr, which that unit links with {$R *.dcr} (Delphi only).
# - Resources\ComponentIcons\png\<Name>-<size>.png: real alpha, for the high-DPI palette
#   of Delphi 11 and later, the splash screen, the About box, DPM and GetIt.
# - Resources\ComponentIcons\bmp\<Class>.bmp: the 24-pixel palette bitmap of older IDEs,
#   a 24-bit BMP whose fuchsia lower-left pixel is the transparent color.
# Resource names are the class in upper case: TWIDGET (bitmap), TWIDGET16_PNG,
# TWIDGET_PNG (24), TWIDGET32_PNG, TWIDGET128_PNG.
$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'BuildTools.ps1')
$product = Get-Product
$DelphiVersion = Resolve-DelphiVersion $DelphiVersion
$settings = Get-DelphiSettings $DelphiVersion $DelphiBin
$resourceCompiler = Join-Path $settings.Bin 'brcc32.exe'
if (-not (Test-Path -LiteralPath $resourceCompiler)) { throw "Resource compiler not found: $resourceCompiler" }
if ($product.Components.Count -eq 0) { throw 'Product.psd1 lists no Components.' }
if (-not $product.RegistrationUnit) { throw 'Product.psd1 names no RegistrationUnit.' }
$repository = Split-Path -Parent $PSScriptRoot
$iconDirectory = Join-Path $repository 'Resources\ComponentIcons'
$pngDirectory = Join-Path $iconDirectory 'png'
$bmpDirectory = Join-Path $iconDirectory 'bmp'
$sourceDirectory = Join-Path $repository $product.SourceFolder
foreach ($directory in $pngDirectory, $bmpDirectory) { $null = New-Item -ItemType Directory -Path $directory -Force }

Add-Type -AssemblyName System.Drawing
$color = [System.Drawing.ColorTranslator]::FromHtml($product.IconColor)
$dark = [System.Drawing.Color]::FromArgb(255, [int]($color.R * 0.6), [int]($color.G * 0.6), [int]($color.B * 0.6))
$fuchsia = [System.Drawing.Color]::FromArgb(255, 255, 0, 255)

function New-Artwork([int]$Size, [string]$Text, [bool]$Bitmap) {
    # The PNG is drawn on transparency with smooth edges; the palette bitmap on fuchsia
    # with hard edges, so that no pink fringe surrounds the square.
    $image = New-Object System.Drawing.Bitmap $Size, $Size, ([System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
    $g = [System.Drawing.Graphics]::FromImage($image)
    try {
        if ($Bitmap) { $g.Clear($fuchsia); $g.SmoothingMode = 'None' } else { $g.Clear([System.Drawing.Color]::Transparent); $g.SmoothingMode = 'AntiAlias' }
        $radius = [Math]::Max(2, [int]($Size * 0.2))
        $square = New-Object System.Drawing.Drawing2D.GraphicsPath
        $last = $Size - 1
        $square.AddArc(0, 0, 2 * $radius, 2 * $radius, 180, 90)
        $square.AddArc($last - 2 * $radius, 0, 2 * $radius, 2 * $radius, 270, 90)
        $square.AddArc($last - 2 * $radius, $last - 2 * $radius, 2 * $radius, 2 * $radius, 0, 90)
        $square.AddArc(0, $last - 2 * $radius, 2 * $radius, 2 * $radius, 90, 90)
        $square.CloseFigure()
        $brush = New-Object System.Drawing.Drawing2D.LinearGradientBrush (
            (New-Object System.Drawing.Point(0, 0)), (New-Object System.Drawing.Point(0, $Size)), $color, $dark)
        $g.FillPath($brush, $square)
        $brush.Dispose(); $square.Dispose()
        # The monogram: one letter below 24 pixels, up to three above.
        $letters = if ($Size -lt 24) { $Text.Substring(0, 1) } else { $Text.Substring(0, [Math]::Min(3, $Text.Length)) }
        $scale = switch ($letters.Length) { 1 { 0.62 } 2 { 0.48 } default { 0.36 } }
        $font = New-Object System.Drawing.Font ('Segoe UI', [float]($Size * $scale), [System.Drawing.FontStyle]::Bold, [System.Drawing.GraphicsUnit]::Pixel)
        $format = New-Object System.Drawing.StringFormat
        $format.Alignment = 'Center'; $format.LineAlignment = 'Center'
        $g.TextRenderingHint = 'AntiAliasGridFit'
        $white = New-Object System.Drawing.SolidBrush ([System.Drawing.Color]::White)
        $g.DrawString($letters, $font, $white, (New-Object System.Drawing.RectangleF(0, 0, $Size, $Size)), $format)
        $white.Dispose(); $font.Dispose(); $format.Dispose()
    } finally {
        $g.Dispose()
    }
    $image
}

function Save-PaletteBitmap($Image, [string]$Path) {
    # A classic 24-bit BMP (what brcc32 accepts): BITMAPFILEHEADER, BITMAPINFOHEADER, rows
    # bottom-up padded to 4 bytes.
    $width = $Image.Width; $height = $Image.Height
    $rowBytes = $width * 3
    $padding = (4 - ($rowBytes % 4)) % 4
    $pixelBytes = ($rowBytes + $padding) * $height
    $stream = [IO.File]::Create($Path)
    $writer = New-Object IO.BinaryWriter $stream
    try {
        $writer.Write([char]'B'); $writer.Write([char]'M')
        $writer.Write([uint32](54 + $pixelBytes)); $writer.Write([uint32]0); $writer.Write([uint32]54)
        $writer.Write([uint32]40); $writer.Write([int32]$width); $writer.Write([int32]$height)
        $writer.Write([uint16]1); $writer.Write([uint16]24)
        $writer.Write([uint32]0); $writer.Write([uint32]$pixelBytes)
        $writer.Write([int32]2835); $writer.Write([int32]2835)
        $writer.Write([uint32]0); $writer.Write([uint32]0)
        for ($y = $height - 1; $y -ge 0; $y--) {
            for ($x = 0; $x -lt $width; $x++) {
                $pixel = $Image.GetPixel($x, $y)
                $writer.Write([byte]$pixel.B); $writer.Write([byte]$pixel.G); $writer.Write([byte]$pixel.R)
            }
            for ($p = 0; $p -lt $padding; $p++) { $writer.Write([byte]0) }
        }
    } finally {
        $writer.Dispose(); $stream.Dispose()
    }
}

function Get-RelativePath([string]$From, [string]$To) {
    # $To relative to the folder $From, with backslashes (Windows PowerShell 5.1 has no
    # [IO.Path]::GetRelativePath).
    $base = New-Object Uri ($From.TrimEnd('\') + '\')
    [Uri]::UnescapeDataString($base.MakeRelativeUri((New-Object Uri $To)).ToString()).Replace('/', '\')
}

$rcLines = @('// Generated by Scripts/Build-ComponentIcons.ps1.')
foreach ($component in $product.Components) {
    $class = $component.Class
    $name = Get-IconBaseName $class
    $text = if ($component.ContainsKey('Text') -and $component.Text) { $component.Text } else { $name.Substring(0, 1).ToUpper() }
    $bmpPath = Join-Path $bmpDirectory "$class.bmp"
    if (-not $ResourcesOnly) {
        foreach ($size in 16, 24, 32, 128) {
            $png = New-Artwork $size $text $false
            try {
                # A corner must be transparent, or the palette shows a colored square.
                if ($png.GetPixel(0, 0).A -gt 64) { throw "$name-$size.png has an opaque corner." }
                $png.Save((Join-Path $pngDirectory "$name-$size.png"), [System.Drawing.Imaging.ImageFormat]::Png)
            } finally { $png.Dispose() }
        }
        $bitmap = New-Artwork 24 $text $true
        try {
            # The IDE takes the lower-left pixel as the transparent color.
            if ($bitmap.GetPixel(0, 23).ToArgb() -ne $fuchsia.ToArgb()) { throw "$class.bmp: the lower-left pixel is not fuchsia." }
            Save-PaletteBitmap $bitmap $bmpPath
        } finally { $bitmap.Dispose() }
        Write-Host "Icons ready for $($class): Resources\ComponentIcons\png\$name-*.png, bmp\$class.bmp"
    }
    $resource = $class.ToUpperInvariant()
    $rcLines += "$resource BITMAP ""$(Get-RelativePath $sourceDirectory $bmpPath)"""
    foreach ($entry in @(@('16_PNG', 16), @('_PNG', 24), @('32_PNG', 32), @('128_PNG', 128))) {
        $png = Join-Path $pngDirectory "$name-$($entry[1]).png"
        if (-not (Test-Path -LiteralPath $png -PathType Leaf)) { throw "Missing icon: $png" }
        $rcLines += "$resource$($entry[0]) RCDATA ""$(Get-RelativePath $sourceDirectory $png)"""
    }
}

$unit = $product.RegistrationUnit
[IO.File]::WriteAllLines((Join-Path $sourceDirectory "$unit.rc"), [string[]]$rcLines, [Text.UTF8Encoding]::new($false))
Push-Location -LiteralPath $sourceDirectory
try {
    & $resourceCompiler '-32' "-fo$unit.dcr" "$unit.rc"
    if ($LASTEXITCODE -ne 0) { throw "Resource compilation failed: $unit.dcr" }
} finally { Pop-Location }
Write-Host "Palette resource ready: $($product.SourceFolder)\$unit.dcr (commit the images, the .rc and the .dcr)"
