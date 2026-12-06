Add-Type -AssemblyName System.Drawing

$outDir = Join-Path $PSScriptRoot "..\assets\icon"
New-Item -ItemType Directory -Force -Path $outDir | Out-Null

function New-PadariaIcon {
    param(
        [string]$FilePath,
        [bool]$TransparentBackground,
        [float]$Scale = 1.0
    )

    $size = 1024
    $bmp = New-Object System.Drawing.Bitmap($size, $size)
    $g = [System.Drawing.Graphics]::FromImage($bmp)
    $g.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::AntiAlias
    $g.TextRenderingHint = [System.Drawing.Text.TextRenderingHint]::AntiAliasGridFit

    if ($TransparentBackground) {
        $g.Clear([System.Drawing.Color]::Transparent)
    } else {
        $diaRed = [System.Drawing.Color]::FromArgb(255, 217, 32, 39) # #D92027
        $g.Clear($diaRed)
    }

    $sf = New-Object System.Drawing.StringFormat
    $sf.Alignment = [System.Drawing.StringAlignment]::Center
    $sf.LineAlignment = [System.Drawing.StringAlignment]::Center

    $whiteBrush = [System.Drawing.Brushes]::White
    $softWhite = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(230, 255, 255, 255))

    $mainFont = New-Object System.Drawing.Font("Segoe UI", (340 * $Scale), [System.Drawing.FontStyle]::Bold, [System.Drawing.GraphicsUnit]::Pixel)
    $subFont  = New-Object System.Drawing.Font("Segoe UI", (86 * $Scale), [System.Drawing.FontStyle]::Bold, [System.Drawing.GraphicsUnit]::Pixel)

    $mainRect = New-Object System.Drawing.RectangleF(0, ($size * 0.14), $size, ($size * 0.56))
    $subRect  = New-Object System.Drawing.RectangleF(0, ($size * 0.64), $size, ($size * 0.18))

    $g.DrawString("511", $mainFont, $whiteBrush, $mainRect, $sf)
    $g.DrawString("PADARIA", $subFont, $softWhite, $subRect, $sf)

    $bmp.Save($FilePath, [System.Drawing.Imaging.ImageFormat]::Png)

    $mainFont.Dispose()
    $subFont.Dispose()
    $softWhite.Dispose()
    $sf.Dispose()
    $g.Dispose()
    $bmp.Dispose()
}

New-PadariaIcon -FilePath (Join-Path $outDir "app_icon.png") -TransparentBackground $false -Scale 1.0
New-PadariaIcon -FilePath (Join-Path $outDir "app_icon_foreground.png") -TransparentBackground $true -Scale 0.72

Write-Host "Icons generated in $outDir" -ForegroundColor Green