# One sheet: for each region, board crop (left) and mock crop (right) at the same zoom, labelled.
param([string]$Board, [string]$Mock, [string]$Out, [string[]]$Regions)  # "label|x|y|w|h"
Add-Type -AssemblyName System.Drawing
$bi = [System.Drawing.Image]::FromFile($Board); $mi = [System.Drawing.Image]::FromFile($Mock)
$colW = 760; $rows = @(); $tot = 0
foreach ($r in $Regions) { $p = $r.Split("|"); $w = [int]$p[3]; $h = [int]$p[4]; $k = [Math]::Min($colW / $w, [double]440 / $h); $rows += ,@($p[0], [int]$p[1], [int]$p[2], $w, $h, $k); $tot += [int]($h * $k) + 34 }
$o = New-Object System.Drawing.Bitmap (2 * $colW + 30), $tot; $g = [System.Drawing.Graphics]::FromImage($o); $g.Clear([System.Drawing.Color]::FromArgb(24,28,36)); $g.InterpolationMode = 'HighQualityBicubic'
$f = New-Object System.Drawing.Font "Segoe UI", 13, ([System.Drawing.FontStyle]::Bold); $y = 0; $u = [System.Drawing.GraphicsUnit]::Pixel
foreach ($r in $rows) { $src = New-Object System.Drawing.Rectangle $r[1], $r[2], $r[3], $r[4]; $dw = [int]($r[3] * $r[5]); $dh = [int]($r[4] * $r[5])
  $g.DrawString("$($r[0]) - board", $f, [System.Drawing.Brushes]::White, 4, ($y + 6)); $g.DrawString("$($r[0]) - mock", $f, [System.Drawing.Brushes]::White, ($colW + 34), ($y + 6))
  $g.DrawImage($bi, (New-Object System.Drawing.Rectangle 0, ($y + 30), $dw, $dh), $src, $u); $g.DrawImage($mi, (New-Object System.Drawing.Rectangle ($colW + 30), ($y + 30), $dw, $dh), $src, $u)
  $y += $dh + 34 }
$g.Dispose(); $o.Save($Out); $o.Dispose(); $bi.Dispose(); $mi.Dispose(); "ok $tot"
