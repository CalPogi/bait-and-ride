# Stacks the same region of two images (board on top, mock below) for close comparison.
param([string]$A, [string]$B, [string]$Out, [int]$X, [int]$Y, [int]$W, [int]$H, [double]$Scale = 1.0)
Add-Type -AssemblyName System.Drawing
$ia = [System.Drawing.Image]::FromFile($A); $ib = [System.Drawing.Image]::FromFile($B)
$w = [int]($W * $Scale); $h = [int]($H * $Scale)
$o = New-Object System.Drawing.Bitmap $w, (2 * $h + 8); $g = [System.Drawing.Graphics]::FromImage($o); $g.Clear([System.Drawing.Color]::Black); $g.InterpolationMode = 'HighQualityBicubic'
$src = New-Object System.Drawing.Rectangle $X, $Y, $W, $H
$g.DrawImage($ia, (New-Object System.Drawing.Rectangle 0, 0, $w, $h), $src, [System.Drawing.GraphicsUnit]::Pixel)
$g.DrawImage($ib, (New-Object System.Drawing.Rectangle 0, ($h + 8), $w, $h), $src, [System.Drawing.GraphicsUnit]::Pixel)
$g.Dispose(); $o.Save($Out); $o.Dispose(); $ia.Dispose(); $ib.Dispose()
