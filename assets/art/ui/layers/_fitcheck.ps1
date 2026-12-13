# Shape check: board piece mask (by colour rule) vs layer alpha mask, layer fitted into the board piece's own bbox.
# Reports board bbox/ratio, layer bbox/ratio, IoU, and writes an edge overlay (board = red, layer = cyan) at 4x.
param([string]$Board, [string]$Layer, [int]$X, [int]$Y, [int]$W, [int]$H, [string]$Rule, [string]$Out, [int]$MaxRow = 99999)
Add-Type -AssemblyName System.Drawing
$b = [System.Drawing.Bitmap]::FromFile($Board)
function IsOn($c) { switch ($Rule) { "blue" { return $c.B -gt $c.R + 70 } "grey" { return ($c.R + $c.G + $c.B) -lt 600 -and $c.R -gt 150 } "nonsky" { return -not ($c.B -gt $c.R + 40) } } }
$bm = New-Object 'bool[,]' $W, $H; $minx = 9999; $miny = 9999; $maxx = -1; $maxy = -1
for ($j = 0; $j -lt $H; $j++) { for ($i = 0; $i -lt $W; $i++) { if (IsOn $b.GetPixel($X + $i, $Y + $j)) { $bm[$i, $j] = $true; if ($i -lt $minx) { $minx = $i }; if ($i -gt $maxx) { $maxx = $i }; if ($j -lt $miny) { $miny = $j }; if ($j -gt $maxy) { $maxy = $j } } } }
$bw = $maxx - $minx + 1; $bh = $maxy - $miny + 1
# layer alpha bbox
$l = [System.Drawing.Bitmap]::FromFile($Layer); $lx0 = 9999; $ly0 = 9999; $lx1 = -1; $ly1 = -1
for ($j = 0; $j -lt $l.Height; $j += 1) { for ($i = 0; $i -lt $l.Width; $i += 1) { if ($l.GetPixel($i, $j).A -gt 128) { if ($i -lt $lx0) { $lx0 = $i }; if ($i -gt $lx1) { $lx1 = $i }; if ($j -lt $ly0) { $ly0 = $j }; if ($j -gt $ly1) { $ly1 = $j } } } }
$lw = $lx1 - $lx0 + 1; $lh = $ly1 - $ly0 + 1
# draw layer into board bbox size
$fit = New-Object System.Drawing.Bitmap $bw, $bh; $g = [System.Drawing.Graphics]::FromImage($fit); $g.InterpolationMode = 'HighQualityBicubic'
$g.DrawImage($l, (New-Object System.Drawing.Rectangle 0, 0, $bw, $bh), $lx0, $ly0, $lw, $lh, [System.Drawing.GraphicsUnit]::Pixel); $g.Dispose()
$inter = 0; $uni = 0
for ($j = 0; $j -lt $bh; $j++) { if ($miny + $j + $Y -gt $MaxRow) { continue }; for ($i = 0; $i -lt $bw; $i++) { $p = $bm[($minx + $i), ($miny + $j)]; $q = $fit.GetPixel($i, $j).A -gt 128; if ($p -and $q) { $inter++ }; if ($p -or $q) { $uni++ } } }
# edge overlay at 4x
$k = 4; $o = New-Object System.Drawing.Bitmap ($bw * $k), ($bh * $k); $go = [System.Drawing.Graphics]::FromImage($o); $go.InterpolationMode = 'NearestNeighbor'
$go.DrawImage($b, (New-Object System.Drawing.Rectangle 0, 0, ($bw * $k), ($bh * $k)), ($X + $minx), ($Y + $miny), $bw, $bh, [System.Drawing.GraphicsUnit]::Pixel)
$red = New-Object System.Drawing.SolidBrush ([System.Drawing.Color]::Red); $cy = New-Object System.Drawing.SolidBrush ([System.Drawing.Color]::Cyan)
for ($j = 1; $j -lt $bh - 1; $j++) { for ($i = 1; $i -lt $bw - 1; $i++) {
  $p = $bm[($minx + $i), ($miny + $j)]; if ($p -ne $bm[($minx + $i + 1), ($miny + $j)] -or $p -ne $bm[($minx + $i), ($miny + $j + 1)]) { $go.FillRectangle($red, $i * $k, $j * $k, $k, $k) }
  $q = $fit.GetPixel($i, $j).A -gt 128; if ($q -ne ($fit.GetPixel($i + 1, $j).A -gt 128) -or $q -ne ($fit.GetPixel($i, $j + 1).A -gt 128)) { $go.FillRectangle($cy, $i * $k + 1, $j * $k + 1, $k - 2, $k - 2) } } }
$go.Dispose(); $o.Save($Out); $o.Dispose(); $fit.Dispose(); $l.Dispose(); $b.Dispose()
"board {0}x{1} ratio {2:F2} | layer {3}x{4} ratio {5:F2} (aspect diff {6:+0.0;-0.0}%) | shape IoU {7:F3}" -f $bw, $bh, ($bw / $bh), $lw, $lh, ($lw / $lh), (100 * (($lw / $lh) / ($bw / $bh) - 1)), ($inter / [Math]::Max(1, $uni))
