param([string]$Out)
Add-Type -AssemblyName System.Drawing
$bd = [System.Drawing.Image]::FromFile("C:\Users\Bren\Desktop\Game Dev\assets\art\ui\layers\badge-red.png"); $mk = [System.Drawing.Image]::FromFile("$PSScriptRoot\meas\txt\bang.png")
$b = New-Object System.Drawing.Bitmap $bd.Width, $bd.Height; $g = [System.Drawing.Graphics]::FromImage($b); $g.InterpolationMode = 'HighQualityBicubic'
$g.DrawImage($bd, 0, 0, $bd.Width, $bd.Height); $h = $bd.Height * 0.62; $w = $mk.Width * $h / $mk.Height
$g.DrawImage($mk, ($bd.Width - $w) / 2, ($bd.Height - $h) / 2, $w, $h); $g.Dispose(); $b.Save($Out); "ok $($bd.Width)x$($bd.Height)"
