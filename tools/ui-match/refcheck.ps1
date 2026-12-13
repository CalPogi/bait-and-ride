# For each piece: board crop (left) | new layer drawn over the board's own backdrop colour (right), same height.
# Also reports mean RGB of the opaque pixels (layer) vs the board crop's inner area, to judge colour match.
param([string]$Board, [string]$Out, [string[]]$Items)  # "label|layerPath|x|y|w|h"
Add-Type -AssemblyName System.Drawing
$bi = [System.Drawing.Bitmap]::FromFile($Board); $rows = @(); $H = 0
foreach ($it in $Items) { $p = $it.Split("|"); $rows += ,$p; $H += 250 }
$o = New-Object System.Drawing.Bitmap 1500, $H; $g = [System.Drawing.Graphics]::FromImage($o); $g.Clear([System.Drawing.Color]::FromArgb(24,28,36)); $g.InterpolationMode = 'HighQualityBicubic'
$f = New-Object System.Drawing.Font "Segoe UI", 12, ([System.Drawing.FontStyle]::Bold); $y = 0; $u = [System.Drawing.GraphicsUnit]::Pixel
function MeanRGB($bmp, $rx, $ry, $rw, $rh, [bool]$alphaOnly) { $sr = 0; $sg = 0; $sb = 0; $n = 0
  for ($yy = $ry; $yy -lt $ry + $rh; $yy += 3) { for ($xx = $rx; $xx -lt $rx + $rw; $xx += 3) { $c = $bmp.GetPixel($xx, $yy); if ($alphaOnly -and $c.A -lt 250) { continue }; $sr += $c.R; $sg += $c.G; $sb += $c.B; $n++ } }
  if ($n -eq 0) { return "n/a" }; "{0},{1},{2}" -f [int]($sr / $n), [int]($sg / $n), [int]($sb / $n) }
$report = @()
foreach ($p in $rows) { $x = [int]$p[2]; $yy0 = [int]$p[3]; $w = [int]$p[4]; $h = [int]$p[5]; $k = [Math]::Min(700 / $w, 210 / $h)
  $g.DrawString("$($p[0]) - board", $f, [System.Drawing.Brushes]::White, 4, ($y + 4)); $g.DrawString("$($p[0]) - new layer", $f, [System.Drawing.Brushes]::White, 754, ($y + 4))
  $g.DrawImage($bi, (New-Object System.Drawing.Rectangle 0, ($y + 28), ([int]($w * $k)), ([int]($h * $k))), (New-Object System.Drawing.Rectangle $x, $yy0, $w, $h), $u)
  $ly = [System.Drawing.Bitmap]::FromFile($p[1]); $kl = [Math]::Min(700 / $ly.Width, 210 / $ly.Height)
  $g.FillRectangle((New-Object System.Drawing.SolidBrush ($bi.GetPixel([Math]::Max(0, $x - 3), [Math]::Max(0, $yy0 - 3)))), 750, ($y + 28), 700, 212)
  $g.DrawImage($ly, (New-Object System.Drawing.Rectangle 750, ($y + 28), ([int]($ly.Width * $kl)), ([int]($ly.Height * $kl))))
  $report += "{0,-14} board mean {1}   layer mean {2}" -f $p[0], (MeanRGB $bi ($x + [int]($w * 0.2)) ($yy0 + [int]($h * 0.3)) ([int]($w * 0.6)) ([int]($h * 0.4)) $false), (MeanRGB $ly 0 0 $ly.Width $ly.Height $true)
  $ly.Dispose(); $y += 250 }
$g.Dispose(); $o.Save($Out); $o.Dispose(); $bi.Dispose(); $report
