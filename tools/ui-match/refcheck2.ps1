# Same-scale check of a regenerated layer against its board piece.
# Items: "label|layerPath|bx|by|bw|bh|plank" (bx..bh = the piece's box on the board; plank=1 drops rope knots above the plank)
# Columns, all at ONE scale: board piece | layer drawn at the board piece's width | 50/50 overlay of layer on board.
param([string]$Board, [string]$Out, [string[]]$Items)
Add-Type -AssemblyName System.Drawing
$bi = [System.Drawing.Bitmap]::FromFile($Board); $u = [System.Drawing.GraphicsUnit]::Pixel
function PlankTop($b) { for ($y = 0; $y -lt $b.Height; $y++) { $n = 0; $s = 0; for ($x = 0; $x -lt $b.Width; $x += 3) { $s++; if ($b.GetPixel($x, $y).A -gt 128) { $n++ } }; if ($n -gt 0.85 * $s) { return $y } }; 0 }
function Med($b, $x0, $y0, $w, $h, [bool]$alpha) { $rs = @(); $gs = @(); $bs = @(); for ($y = [int]$y0; $y -lt $y0 + $h; $y += 2) { for ($x = [int]$x0; $x -lt $x0 + $w; $x += 2) { $c = $b.GetPixel($x, $y); if ($alpha -and $c.A -lt 250) { continue }; $rs += $c.R; $gs += $c.G; $bs += $c.B } }
  if ($rs.Count -eq 0) { return "n/a" }; $m = { param($a) ($a | Sort-Object)[[int]($a.Count / 2)] }; "#{0:X2}{1:X2}{2:X2}" -f (& $m $rs), (& $m $gs), (& $m $bs) }
$rowH = 300; $o = New-Object System.Drawing.Bitmap 1560, ($rowH * $Items.Count); $g = [System.Drawing.Graphics]::FromImage($o); $g.Clear([System.Drawing.Color]::FromArgb(24,28,36)); $g.InterpolationMode = 'HighQualityBicubic'
$f = New-Object System.Drawing.Font "Segoe UI", 11, ([System.Drawing.FontStyle]::Bold); $y = 0; $rep = @()
foreach ($it in $Items) { $p = $it.Split("|"); $bx = [int]$p[2]; $by = [int]$p[3]; $bw = [int]$p[4]; $bh = [int]$p[5]; $plank = ($p.Length -gt 6 -and $p[6] -eq "1")
  $ly = [System.Drawing.Bitmap]::FromFile($p[1]); $top = if ($plank) { PlankTop $ly } else { 0 }; $lh = $ly.Height - $top
  $k = [Math]::Min(480 / $bw, 200 / $bh); $dw = $bw * $k; $dh = $bh * $k; $lk = $dw / $ly.Width; $ldh = $lh * $lk
  $src = New-Object System.Drawing.Rectangle $bx, $by, $bw, $bh; $bg = New-Object System.Drawing.SolidBrush ($bi.GetPixel([Math]::Max(0, $bx - 4), [Math]::Max(0, $by - 4)))
  $g.FillRectangle($bg, 10, ($y + 40), 500, 250); $g.FillRectangle($bg, 530, ($y + 40), 500, 250); $g.FillRectangle($bg, 1050, ($y + 40), 500, 250)
  $g.DrawImage($bi, (New-Object System.Drawing.RectangleF 20, ($y + 50), $dw, $dh), $src, $u)
  $g.DrawImage($ly, (New-Object System.Drawing.RectangleF 540, ($y + 50), $dw, $ldh), (New-Object System.Drawing.RectangleF 0, $top, $ly.Width, $lh), $u)
  $g.DrawImage($bi, (New-Object System.Drawing.RectangleF 1060, ($y + 50), $dw, $dh), $src, $u)
  $cm = New-Object System.Drawing.Imaging.ColorMatrix; $cm.Matrix33 = 0.5; $ia = New-Object System.Drawing.Imaging.ImageAttributes; $ia.SetColorMatrix($cm)
  $g.DrawImage($ly, (New-Object System.Drawing.Rectangle 1060, ([int]($y + 50)), ([int]$dw), ([int]$ldh)), 0, $top, $ly.Width, $lh, $u, $ia)
  $ar = $bw / $bh; $lar = $ly.Width / $lh; $hd = 100 * ($ldh - $dh) / $dh
  $fr = if ($p.Length -gt 7) { $p[7].Split(",") | ForEach-Object { [double]$_ } } else { @(0.3, 0.35, 0.4, 0.3) }
  $bm = Med $bi ($bx + $bw * $fr[0]) ($by + $bh * $fr[1]) ($bw * $fr[2]) ($bh * $fr[3]) $false; $lm = Med $ly ($ly.Width * $fr[0]) ($top + $lh * $fr[1]) ($ly.Width * $fr[2]) ($lh * $fr[3]) $true
  $line = "{0}:  board {1}x{2} ratio {3:F2}  |  layer ratio {4:F2}  (height at board width {5:+0;-0}%)  |  colour board {6}  layer {7}" -f $p[0], $bw, $bh, $ar, $lar, $hd, $bm, $lm
  $g.DrawString($line, $f, [System.Drawing.Brushes]::White, 10, ($y + 8)); $g.DrawString("board", $f, [System.Drawing.Brushes]::Gray, 20, ($y + 270)); $g.DrawString("new layer at board width", $f, [System.Drawing.Brushes]::Gray, 540, ($y + 270)); $g.DrawString("50/50 overlay", $f, [System.Drawing.Brushes]::Gray, 1060, ($y + 270))
  $rep += $line; $ly.Dispose(); $y += $rowH }
$g.Dispose(); $o.Save($Out); $o.Dispose(); $bi.Dispose(); $rep
