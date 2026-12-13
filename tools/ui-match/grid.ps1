# Crops a region of an image, scales it, and draws a coordinate grid in SOURCE pixels so
# positions can be read off: thin lines every -Minor px, red labelled lines every -Major px.
# Usage: grid.ps1 -Src img -Out file -X -Y -W -H [-Scale 2] [-Minor 10] [-Major 50]
param([string]$Src, [string]$Out, [int]$X, [int]$Y, [int]$W, [int]$H, [double]$Scale = 2, [int]$Minor = 10, [int]$Major = 50)
Add-Type -AssemblyName System.Drawing
$img = [System.Drawing.Image]::FromFile($Src)
$bw = [int]($W * $Scale); $bh = [int]($H * $Scale)
$bmp = New-Object System.Drawing.Bitmap $bw, $bh
$g = [System.Drawing.Graphics]::FromImage($bmp)
$g.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::NearestNeighbor
$g.PixelOffsetMode = [System.Drawing.Drawing2D.PixelOffsetMode]::Half
$g.DrawImage($img, (New-Object System.Drawing.Rectangle 0, 0, $bw, $bh), (New-Object System.Drawing.Rectangle $X, $Y, $W, $H), [System.Drawing.GraphicsUnit]::Pixel)
$thin = New-Object System.Drawing.Pen ([System.Drawing.Color]::FromArgb(70, 0, 0, 0)), 1
$red = New-Object System.Drawing.Pen ([System.Drawing.Color]::FromArgb(200, 255, 0, 60)), 1
$font = New-Object System.Drawing.Font "Arial", 9
$brush = New-Object System.Drawing.SolidBrush ([System.Drawing.Color]::FromArgb(255, 255, 0, 60))
$bg = New-Object System.Drawing.SolidBrush ([System.Drawing.Color]::FromArgb(180, 255, 255, 255))
for ($v = [Math]::Ceiling($X / $Minor) * $Minor; $v -le $X + $W; $v += $Minor) {
  $px = [int](($v - $X) * $Scale)
  if ($v % $Major -eq 0) { $g.DrawLine($red, $px, 0, $px, $bh); $g.FillRectangle($bg, $px + 1, 0, 30, 12); $g.DrawString("$v", $font, $brush, $px + 1, 0) } else { $g.DrawLine($thin, $px, 0, $px, $bh) }
}
for ($v = [Math]::Ceiling($Y / $Minor) * $Minor; $v -le $Y + $H; $v += $Minor) {
  $py = [int](($v - $Y) * $Scale)
  if ($v % $Major -eq 0) { $g.DrawLine($red, 0, $py, $bw, $py); $g.FillRectangle($bg, 0, $py + 1, 30, 12); $g.DrawString("$v", $font, $brush, 0, $py + 1) } else { $g.DrawLine($thin, 0, $py, $bw, $py) }
}
$bmp.Save($Out, [System.Drawing.Imaging.ImageFormat]::Png)
$g.Dispose(); $bmp.Dispose(); $img.Dispose()
$Out
