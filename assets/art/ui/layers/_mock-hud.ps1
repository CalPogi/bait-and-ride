# HUD mock from positions REGISTERED against the board (register.ps1), board is 1672x941.
# Text is FredokaOne rendered white with a dark outline (pen = 0.175 em), sized per group from registration.
param([string]$Out, [string]$PairOut, [string]$BlendOut, [double]$RingW = 355, [double]$RingCx = 1488.5, [double]$RingCy = 720)
Add-Type -AssemblyName System.Drawing
$L = "C:\Users\Bren\Desktop\Game Dev\assets\art\ui\layers"; $I = "C:\Users\Bren\Desktop\Game Dev\assets\art\icons"
$ref = "C:\Users\Bren\Desktop\Game Dev\Brain\_attachments\hud-ref-a2-boardwalk.png"
$pfc = New-Object System.Drawing.Text.PrivateFontCollection; $pfc.AddFontFile((Get-ChildItem "$env:LOCALAPPDATA\Roblox\Versions" -Recurse -Filter "FredokaOne-Regular.ttf" | Select-Object -First 1).FullName); $ff = $pfc.Families[0]
$cache = @{}; function Img($p) { if (-not $cache[$p]) { $cache[$p] = [System.Drawing.Image]::FromFile($p) }; $cache[$p] }
$W = 1672; $H = 941
$bmp = New-Object System.Drawing.Bitmap $W, $H; $g = [System.Drawing.Graphics]::FromImage($bmp)
$g.SmoothingMode = 'AntiAlias'; $g.InterpolationMode = 'HighQualityBicubic'; $g.PixelOffsetMode = 'HighQuality'
$sky = New-Object System.Drawing.Drawing2D.LinearGradientBrush((New-Object System.Drawing.Point 0,0), (New-Object System.Drawing.Point 0,300), [System.Drawing.Color]::FromArgb(90,170,235), [System.Drawing.Color]::FromArgb(170,220,245))
$g.FillRectangle($sky, 0, 0, $W, 300)
$sea = New-Object System.Drawing.Drawing2D.LinearGradientBrush((New-Object System.Drawing.Point 0,300), (New-Object System.Drawing.Point 0,$H), [System.Drawing.Color]::FromArgb(60,200,210), [System.Drawing.Color]::FromArgb(20,140,170))
$g.FillRectangle($sea, 0, 300, $W, $H - 300)

# text as a path: em size $size, outline pen 0.175 em; $ax: 0 left / 0.5 centre / 1 right of the ink box (outline included)
function InkW([string]$t) { $p = New-Object System.Drawing.Drawing2D.GraphicsPath; $p.AddString($t, $ff, 0, 100, (New-Object System.Drawing.PointF 0,0), [System.Drawing.StringFormat]::GenericTypographic); $w = $p.GetBounds().Width + 17.5; $p.Dispose(); $w / 100 }
function Text([string]$t, [double]$x, [double]$cy, [double]$size, [double]$ax = 0.5) {
  $p = New-Object System.Drawing.Drawing2D.GraphicsPath; $p.AddString($t, $ff, 0, $size, (New-Object System.Drawing.PointF 0,0), [System.Drawing.StringFormat]::GenericTypographic)
  $r = $p.GetBounds(); $pen = 0.175 * $size; $iw = $r.Width + $pen
  $m = New-Object System.Drawing.Drawing2D.Matrix; $m.Translate($x - $ax * $iw + $pen / 2 - $r.X, $cy - $r.Y - $r.Height / 2); $p.Transform($m)
  $pn = New-Object System.Drawing.Pen ([System.Drawing.Color]::FromArgb(40,28,22)), $pen; $pn.LineJoin = 'Round'; $g.DrawPath($pn, $p); $pn.Dispose()
  $g.FillPath([System.Drawing.Brushes]::White, $p); $p.Dispose() }
# em size from a registered ink width
function Em([string]$t, [double]$w) { $w / (InkW $t) }
function Draw($im, [double]$x, [double]$y, [double]$w, [double]$h) { $g.DrawImage($im, (New-Object System.Drawing.RectangleF $x, $y, $w, $h)) }
function At($p, [double]$cx, [double]$cy, [double]$w) { $im = Img $p; $h = $w * $im.Height / $im.Width; Draw $im ($cx - $w / 2) ($cy - $h / 2) $w $h }
function Cap3($im, [double]$x, [double]$y, [double]$w, [double]$h, [double]$cap) {
  $k = $h / $im.Height; $cw = $cap * $k; $u = [System.Drawing.GraphicsUnit]::Pixel
  $g.DrawImage($im, (New-Object System.Drawing.RectangleF $x, $y, $cw, $h), (New-Object System.Drawing.RectangleF 0, 0, $cap, $im.Height), $u)
  $g.DrawImage($im, (New-Object System.Drawing.RectangleF ($x + $cw - 0.5), $y, ($w - 2 * $cw + 1), $h), (New-Object System.Drawing.RectangleF $cap, 0, ($im.Width - 2 * $cap), $im.Height), $u)
  $g.DrawImage($im, (New-Object System.Drawing.RectangleF ($x + $w - $cw), $y, $cw, $h), (New-Object System.Drawing.RectangleF ($im.Width - $cap), 0, $cap, $im.Height), $u) }
# draws $im $w x $h, cut into vertical strips at source x $cuts; strips flagged 1 in $fixed keep their aspect (scaled by height),
# the rest share the leftover width in proportion to their source width
function SliceH($im, [double]$x, [double]$y, [double]$w, [double]$h, [int[]]$cuts, [int[]]$fixed) {
  $k = $h / $im.Height; $edges = @(0) + $cuts + @($im.Width); $fw = 0; $flex = 0
  for ($j = 0; $j -lt $edges.Count - 1; $j++) { $sw = $edges[$j + 1] - $edges[$j]; if ($fixed[$j]) { $fw += $sw * $k } else { $flex += $sw } }
  $q = ($w - $fw) / $flex; $dx = $x; $u = [System.Drawing.GraphicsUnit]::Pixel
  for ($j = 0; $j -lt $edges.Count - 1; $j++) { $sw = $edges[$j + 1] - $edges[$j]; $dw = if ($fixed[$j]) { $sw * $k } else { $sw * $q }
    $g.DrawImage($im, (New-Object System.Drawing.RectangleF ($dx - 0.4), $y, ($dw + 0.8), $h), (New-Object System.Drawing.RectangleF $edges[$j], 0, $sw, $im.Height), $u); $dx += $dw } }
function PlankTop($im) { $b = [System.Drawing.Bitmap]$im; for ($y = 0; $y -lt $b.Height; $y++) { $n = 0; $s = 0; for ($x = 0; $x -lt $b.Width; $x += 3) { $s++; if ($b.GetPixel($x, $y).A -gt 128) { $n++ } }; if ($n -gt 0.85 * $s) { return $y } }; 0 }
function Median($a) { $s = $a | Sort-Object; $s[[int][Math]::Floor($s.Count / 2)] }

# ---- top-left (registered)
At "$I\bw-ico-coin.png" 65.5 61 78.8
Text "52.24M" 213 53.5 (Em "52.24M" 189.8); Text "+5.6K/s" 185 95.5 (Em "+5.6K/s" 111.8)

# ---- left column (registered icons, labels, badges); one label size for all
$lab = Median @((Em "Index" 68), (Em "Daily" 60.7), (Em "Rewards" 101.3), (Em "Rebirth" 87.2), (Em "Store" 74.4))
$left = @(
  @("Index",   "$I\bw-ico-index.png",   73.5, 200,   91.3, 75,   235.5, 113.5, 161.5),
  @("Daily",   "$I\bw-ico-daily.png",   71,   306.5, 78,   71,   353.5, 110,   276),
  @("Rewards", "$I\bw-ico-rewards.png", 70,   424.5, 80.6, 71,   465.5, 109.5, 391),
  @("Rebirth", "$I\bw-ico-rebirth.png", 66.5, 542,   81.8, 70.5, 586.5, 108,   506.5),
  @("Store",   "$L\hud-store.png",      70.5, 667,   102.8,71.5, 715.5, 110,   628))
foreach ($b in $left) { At $b[1] $b[2] $b[3] $b[4]; Text $b[0] $b[5] $b[6] $lab
  At "$L\badge-red.png" $b[7] $b[8] 34; Text "!" $b[7] ($b[8]) 22 }

# ---- nav signs: DELIBERATELY bigger than the board (user asked for more room): planks 240x100 at y30, 14 apart,
# group centred where the board's is (x 879). Icon (84x70 box) + 10px gap + word, centred as one unit on the plank. Board text size.
$sign = Img "$L\hud-nav-sign.png"; $pt = PlankTop $sign; $SW = 240; $SH = 100; $sy = $SH / ($sign.Height - $pt)
$nav = Median @((Em "Shop" 86.7), (Em "Tank" 76.7), (Em "Sell" 69.6))
$ni = 0
foreach ($n in @(@("Shop","hud-ico-shop"), @("Tank","hud-ico-tank"), @("Sell","hud-ico-sell"))) { $x = 505 + $ni * ($SW + 14); $ni++
  SliceH $sign $x (30 - $pt * $sy) $SW ($sign.Height * $sy) @(125, 180, 335, 1112, 1265, 1316) @(1, 0, 1, 0, 1, 0, 1)
  $ic = Img "$L\$($n[1]).png"; $k = [Math]::Min(84 / $ic.Width, 70 / $ic.Height); $iw = $ic.Width * $k
  $tw = (InkW $n[0]) * $nav; $gap = 10; $x0 = $x + ($SW - ($iw + $gap + $tw)) / 2
  At "$L\$($n[1]).png" ($x0 + $iw / 2) 81 $iw; Text $n[0] ($x0 + $iw + $gap) 80 $nav 0 }
# ---- top right (registered)
At "$L\hud-weather.png" 1435.5 64 102.7
Text "Restock" 1568.5 41.5 (Em "Restock" 121.9)
At "$L\hud-clock.png" 1517.5 79 35.7
Text "00:27:36" 1598.5 78 (Em "00:27:36" 117.2)

# ---- hotbar: tray and slots from the grid; slot text registered (number at left+12.7, cy 824; weight right edge at left+85, cy 888)
Cap3 (Img "$L\hud-hotbar.png") 295 797 893 125 70
$num = ((Em "1" 15.2) + (Em "5" 17.8)) / 2
$wt = ((Em "2.34kg" 61.5) + (Em "5.02kg" 60.3) + (Em "x48" 39.1)) / 3
$items = @(@("rod-bamboo","",76), @("bait-worm","x48",66), @("clownfish","2.34kg",74), @("bluefin-tuna","6.17kg",76), @("red-snapper","3.08kg",74), @("yellow-tang","1.22kg",70), @("mackerel","7.46kg",76), @("pufferfish","4.31kg",70), @("giant-squid","5.02kg",66))
for ($k = 0; $k -lt 9; $k++) { $x = 334 + $k * 92.9; $y = 814
  if ($k -eq 0) { Draw (Img "$L\hud-slot-selected.png") $x $y 88 86 } else { Draw (Img "$L\hud-slot.png") $x $y 88 86 }
  # item icon fits the space between the slot number row and the weight label (slot 1 has no label, so it gets the full slot)
  $ic = Img "$I\$($items[$k][0]).png"; if ($items[$k][1]) { $bw = 74; $bh = 53; $cy = $y + 37 } else { $bw = 80; $bh = 80; $cy = $y + 44 }
  $kk = [Math]::Min($bw / $ic.Width, $bh / $ic.Height); At "$I\$($items[$k][0]).png" ($x + 48) $cy ($ic.Width * $kk)
  Text "$($k + 1)" ($x + 12.7) 824 $num
  if ($items[$k][1]) { Text $items[$k][1] ($x + 85) 888 $wt 1 } }

# ---- bag: plank from grid, icon and text registered
Draw (Img "$L\hud-bag-plank.png") 1192 797 132 122
At "$I\bw-ico-bag.png" 1256 840 76
Text "Bag" 1254.5 887 (Em "Bag" 58.3)

# ---- cast: face and hook registered; ring concentric with the face
At "$L\hud-cast-face.png" 1488.5 722 263.2
At "$L\hud-cast-ring.png" $RingCx $RingCy $RingW
At "$L\hud-hook.png" 1490.5 718 149.2

$g.Dispose(); $bmp.Save($Out)
$r = [System.Drawing.Image]::FromFile($ref)
if ($PairOut) { $pairBmp = New-Object System.Drawing.Bitmap 1672, 500; $p2 = [System.Drawing.Graphics]::FromImage($pairBmp); $p2.Clear([System.Drawing.Color]::FromArgb(20,30,40)); $p2.InterpolationMode = 'HighQualityBicubic'
  $p2.DrawImage($r, 0, 30, 832, 468); $p2.DrawImage($bmp, 840, 30, 832, 468)
  $f = New-Object System.Drawing.Font "Segoe UI", 14, ([System.Drawing.FontStyle]::Bold); $p2.DrawString("Board", $f, [System.Drawing.Brushes]::White, 8, 4); $p2.DrawString("HUD mock (positions registered to the board)", $f, [System.Drawing.Brushes]::White, 848, 4)
  $p2.Dispose(); $pairBmp.Save($PairOut); $pairBmp.Dispose() }
if ($BlendOut) { $bl = New-Object System.Drawing.Bitmap $W, $H; $b2 = [System.Drawing.Graphics]::FromImage($bl); $b2.DrawImage($r, 0, 0, $W, $H)
  $cm = New-Object System.Drawing.Imaging.ColorMatrix; $cm.Matrix33 = 0.5; $ia = New-Object System.Drawing.Imaging.ImageAttributes; $ia.SetColorMatrix($cm)
  $b2.DrawImage($bmp, (New-Object System.Drawing.Rectangle 0, 0, $W, $H), 0, 0, $W, $H, [System.Drawing.GraphicsUnit]::Pixel, $ia); $b2.Dispose(); $bl.Save($BlendOut); $bl.Dispose() }
$r.Dispose(); $bmp.Dispose(); "ok"
