# HUD mock built from positions measured on the board with a pixel grid (board is 1672x941).
# Text uses Roblox's own FredokaOne. Writes: mock, board|mock pair, and a 50/50 blend for alignment checks.
param([string]$Out, [string]$PairOut, [string]$BlendOut)
Add-Type -AssemblyName System.Drawing
$L = "C:\Users\Bren\Desktop\Game Dev\assets\art\ui\layers"; $I = "C:\Users\Bren\Desktop\Game Dev\assets\art\icons"
$ref = "C:\Users\Bren\Desktop\Game Dev\Brain\_attachments\hud-ref-a2-boardwalk.png"
$fontFile = Get-ChildItem "$env:LOCALAPPDATA\Roblox\Versions" -Recurse -Filter "FredokaOne-Regular.ttf" | Select-Object -First 1
$pfc = New-Object System.Drawing.Text.PrivateFontCollection; $pfc.AddFontFile($fontFile.FullName); $ff = $pfc.Families[0]
function Img($p) { [System.Drawing.Image]::FromFile($p) }
$W = 1672; $H = 941
$bmp = New-Object System.Drawing.Bitmap $W, $H; $g = [System.Drawing.Graphics]::FromImage($bmp)
$g.SmoothingMode = 'AntiAlias'; $g.InterpolationMode = 'HighQualityBicubic'; $g.PixelOffsetMode = 'HighQuality'
$sky = New-Object System.Drawing.Drawing2D.LinearGradientBrush((New-Object System.Drawing.Point 0,0), (New-Object System.Drawing.Point 0,300), [System.Drawing.Color]::FromArgb(90,170,235), [System.Drawing.Color]::FromArgb(170,220,245))
$g.FillRectangle($sky, 0, 0, $W, 300)
$sea = New-Object System.Drawing.Drawing2D.LinearGradientBrush((New-Object System.Drawing.Point 0,300), (New-Object System.Drawing.Point 0,$H), [System.Drawing.Color]::FromArgb(60,200,210), [System.Drawing.Color]::FromArgb(20,140,170))
$g.FillRectangle($sea, 0, 300, $W, $H - 300)
$white = [System.Drawing.Color]::White; $ink = [System.Drawing.Color]::FromArgb(40,28,22)

function PathOf([string]$t, [float]$size) { $p = New-Object System.Drawing.Drawing2D.GraphicsPath; $p.AddString($t, $ff, 0, $size, (New-Object System.Drawing.PointF 0,0), [System.Drawing.StringFormat]::GenericTypographic); $p }
# em size whose ink width (outline included) is $w
function SizeForWidth([string]$t, [float]$w, [float]$pen) { $p = PathOf $t 100; $bw = $p.GetBounds().Width; $p.Dispose(); 100 * ($w - $pen) / $bw }
# em size whose ink height (outline included) is $h
function SizeForHeight([string]$t, [float]$h, [float]$pen) { $p = PathOf $t 100; $bh = $p.GetBounds().Height; $p.Dispose(); 100 * ($h - $pen) / $bh }
# draws text; $x is the left ink edge, centre or right ink edge per $align; $cy is the ink's vertical centre
function Text([string]$t, [float]$x, [float]$cy, [float]$size, [float]$pen, [string]$align = "center") {
  $p = PathOf $t $size; $r = $p.GetBounds()
  $x0 = switch ($align) { "left" { $x - $r.X + $pen / 2 } "right" { $x - $r.X - $r.Width - $pen / 2 } default { $x - $r.X - $r.Width / 2 } }
  $m = New-Object System.Drawing.Drawing2D.Matrix; $m.Translate($x0, $cy - $r.Y - $r.Height / 2); $p.Transform($m)
  $pn = New-Object System.Drawing.Pen $ink, $pen; $pn.LineJoin = 'Round'; $g.DrawPath($pn, $p); $pn.Dispose()
  $g.FillPath((New-Object System.Drawing.SolidBrush $white), $p); $p.Dispose()
}
function Draw($im, [float]$x, [float]$y, [float]$w, [float]$h) { $g.DrawImage($im, (New-Object System.Drawing.RectangleF $x, $y, $w, $h)) }
function Fit($im, [float]$cx, [float]$cy, [float]$bw, [float]$bh) { $k = [Math]::Min($bw / $im.Width, $bh / $im.Height); Draw $im ($cx - $im.Width * $k / 2) ($cy - $im.Height * $k / 2) ($im.Width * $k) ($im.Height * $k) }
# draws an image $w wide by $h tall, keeping $cap source px at each end unstretched (scaled by height)
function Cap3($im, [float]$x, [float]$y, [float]$w, [float]$h, [float]$cap) {
  $k = $h / $im.Height; $cw = $cap * $k; $u = [System.Drawing.GraphicsUnit]::Pixel
  $g.DrawImage($im, (New-Object System.Drawing.RectangleF $x, $y, $cw, $h), (New-Object System.Drawing.RectangleF 0, 0, $cap, $im.Height), $u)
  $g.DrawImage($im, (New-Object System.Drawing.RectangleF ($x + $cw - 0.5), $y, ($w - 2 * $cw + 1), $h), (New-Object System.Drawing.RectangleF $cap, 0, ($im.Width - 2 * $cap), $im.Height), $u)
  $g.DrawImage($im, (New-Object System.Drawing.RectangleF ($x + $w - $cw), $y, $cw, $h), (New-Object System.Drawing.RectangleF ($im.Width - $cap), 0, $cap, $im.Height), $u) }
# first row where the layer is opaque across most of its width (top of the plank, below the ropes)
function PlankTop($im) { $b = [System.Drawing.Bitmap]$im; for ($y = 0; $y -lt $b.Height; $y++) { $n = 0; $s = 0; for ($x = 0; $x -lt $b.Width; $x += 3) { $s++; if ($b.GetPixel($x, $y).A -gt 128) { $n++ } }; if ($n -gt 0.85 * $s) { return $y } }; 0 }

# ---- top-left money: coin centre (66,59) d82; "52.24M" ink x122-302; "+5.6K/s" ink x127-235, cy 96
Fit (Img "$I\bw-ico-coin.png") 66 59 82 82
Text "52.24M" 122 55 (SizeForWidth "52.24M" 180 10) 10 "left"
Text "+5.6K/s" 127 91 (SizeForWidth "+5.6K/s" 108 7) 7 "left"

# ---- left column: icon centres x70, label cy, badge at icon +40,-28
$labelSize = SizeForWidth "Rewards" 96 7
$left = @(@("Index","$I\bw-ico-index.png",193,236), @("Daily","$I\bw-ico-daily.png",307,354), @("Rewards","$I\bw-ico-rewards.png",413,467), @("Rebirth","$I\bw-ico-rebirth.png",534,588), @("Store","$L\hud-store.png",643,687))
$badge = Img "$L\badge-red.png"
foreach ($b in $left) { Fit (Img $b[1]) 70 ($b[2]) 90 76; Text $b[0] 68 ($b[3]) $labelSize 7
  Fit $badge 110 ($b[2] - 28) 33 33; Text "!" 110 ($b[2] - 28) (SizeForHeight "!" 22 0) 0 }

# ---- nav signs: plank 199x86 at y34, x 571 / 783 / 990; icon + text centres measured per sign
$sign = Img "$L\hud-nav-sign.png"; $pt = PlankTop $sign; $sy = 82 / ($sign.Height - $pt)
$navSize = SizeForWidth "Shop" 85 8
$nav = @(@("Shop","bw-ico-shop",571,615,78,708), @("Tank","bw-ico-tank",783,842,68,924), @("Sell","bw-ico-coins",990,1043,62,1122))
foreach ($n in $nav) { Cap3 $sign ($n[2]) (34 - $pt * $sy) 199 ($sign.Height * $sy) 70
  Fit (Img "$I\$($n[1]).png") ($n[3]) 81 ($n[4]) 58; Text $n[0] ($n[5]) 80 $navSize 8 }

# ---- top right: weather centre (1430,55) 110x80; Restock ink x1510-1625 cy42; clock (1518,76) d34; timer ink x1541-1651 cy76
Fit (Img "$L\hud-weather.png") 1430 55 110 82
Text "Restock" 1567 42 (SizeForWidth "Restock" 115 7) 7
Fit (Img "$L\hud-clock.png") 1518 76 33 33
Text "00:27:36" 1537 76 (SizeForWidth "00:27:36" 110 7) 7 "left"

# ---- hotbar: tray x295-1188 y797-922; slots 88x86 from x334 on a 92.9 step, top 814
Cap3 (Img "$L\hud-hotbar.png") 295 797 893 125 70
$slot = Img "$L\hud-slot.png"; $sel = Img "$L\hud-slot-selected.png"
$numSize = SizeForHeight "1" 21 5; $wtSize = SizeForWidth "2.34kg" 60 6
$items = @(@("rod-bamboo","",74,74), @("bait-worm","x48",64,56), @("clownfish","2.34kg",70,52), @("bluefin-tuna","6.17kg",70,52), @("red-snapper","3.08kg",70,52), @("yellow-tang","1.22kg",70,52), @("mackerel","7.46kg",70,52), @("pufferfish","4.31kg",70,52), @("giant-squid","5.02kg",70,52))
for ($k = 0; $k -lt 9; $k++) { $x = 334 + $k * 92.9; $y = 814
  if ($k -eq 0) { Draw $sel $x $y 88 86 } else { Draw $slot $x $y 88 86 }
  $iy = if ($k -eq 0) { $y + 42 } else { $y + 39 }
  Fit (Img "$I\$($items[$k][0]).png") ($x + 46) $iy ($items[$k][2]) ($items[$k][3])
  Text "$($k + 1)" ($x + 13) ($y + 12) $numSize 5
  if ($items[$k][1]) { Text $items[$k][1] ($x + 78) ($y + 73) $wtSize 6 "right" } }

# ---- bag plank x1192-1324 y797-919; bag icon (1257,836) 80x58; "Bag" ink x1227-1282 cy 884
Draw (Img "$L\hud-bag-plank.png") 1192 797 132 122
Fit (Img "$I\bw-ico-bag.png") 1257 836 80 60
Text "Bag" 1255 884 (SizeForWidth "Bag" 55 7) 7

# ---- cast: ring 340 wide centred (1482,713); face 0.76 of ring; hook 146 wide centred (1490,719)
Fit (Img "$L\hud-cast-face.png") 1484 718 258 258
Fit (Img "$L\hud-cast-ring.png") 1479 709 326 348
Fit (Img "$L\hud-hook.png") 1490 719 150 150

$g.Dispose(); $bmp.Save($Out)
$r = Img $ref
$pairBmp = New-Object System.Drawing.Bitmap 1672, 500; $p2 = [System.Drawing.Graphics]::FromImage($pairBmp); $p2.Clear([System.Drawing.Color]::FromArgb(20,30,40)); $p2.InterpolationMode = 'HighQualityBicubic'
$p2.DrawImage($r, 0, 30, 832, 468); $p2.DrawImage($bmp, 840, 30, 832, 468)
$f = New-Object System.Drawing.Font "Segoe UI", 14, ([System.Drawing.FontStyle]::Bold); $p2.DrawString("Board", $f, [System.Drawing.Brushes]::White, 8, 4); $p2.DrawString("HUD mock (measured positions)", $f, [System.Drawing.Brushes]::White, 848, 4)
$p2.Dispose(); $pairBmp.Save($PairOut); $pairBmp.Dispose()
$bl = New-Object System.Drawing.Bitmap $W, $H; $b2 = [System.Drawing.Graphics]::FromImage($bl); $b2.DrawImage($r, 0, 0, $W, $H)
$cm = New-Object System.Drawing.Imaging.ColorMatrix; $cm.Matrix33 = 0.5; $ia = New-Object System.Drawing.Imaging.ImageAttributes; $ia.SetColorMatrix($cm)
$b2.DrawImage($bmp, (New-Object System.Drawing.Rectangle 0, 0, $W, $H), 0, 0, $W, $H, [System.Drawing.GraphicsUnit]::Pixel, $ia)
$b2.Dispose(); $bl.Save($BlendOut); $bl.Dispose(); $r.Dispose(); $bmp.Dispose(); "ok pt=$pt"
