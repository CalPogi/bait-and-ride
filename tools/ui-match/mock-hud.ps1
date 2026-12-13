# Assembles the HUD from the regenerated layers at the HUD board's pixel size (1672x941) and writes
# board vs mock side by side. Mock only.
param([string]$Out, [string]$PairOut)
Add-Type -AssemblyName System.Drawing
$L = "C:\Users\Bren\Desktop\Game Dev\assets\art\ui\layers"; $I = "C:\Users\Bren\Desktop\Game Dev\assets\art\icons"
$ref = "C:\Users\Bren\Desktop\Game Dev\Brain\_attachments\hud-ref-a2-boardwalk.png"
function Img($p) { [System.Drawing.Image]::FromFile($p) }
$W = 1672; $H = 941
$bmp = New-Object System.Drawing.Bitmap $W, $H; $g = [System.Drawing.Graphics]::FromImage($bmp)
$g.SmoothingMode = 'AntiAlias'; $g.InterpolationMode = 'HighQualityBicubic'; $g.PixelOffsetMode = 'HighQuality'
$sky = New-Object System.Drawing.Drawing2D.LinearGradientBrush((New-Object System.Drawing.Point 0,0), (New-Object System.Drawing.Point 0,300), [System.Drawing.Color]::FromArgb(90,170,235), [System.Drawing.Color]::FromArgb(170,220,245))
$g.FillRectangle($sky, 0, 0, $W, 300)
$sea = New-Object System.Drawing.Drawing2D.LinearGradientBrush((New-Object System.Drawing.Point 0,300), (New-Object System.Drawing.Point 0,$H), [System.Drawing.Color]::FromArgb(60,200,210), [System.Drawing.Color]::FromArgb(20,140,170))
$g.FillRectangle($sea, 0, 300, $W, $H - 300)
$dock = New-Object System.Drawing.SolidBrush ([System.Drawing.Color]::FromArgb(150,110,75)); $g.FillPolygon($dock, @((New-Object System.Drawing.Point 0,560), (New-Object System.Drawing.Point 900,620), (New-Object System.Drawing.Point 1000,941), (New-Object System.Drawing.Point 0,941)))

function Text([string]$t, [float]$cx, [float]$cy, [float]$size, [System.Drawing.Color]$fill, $stroke, [float]$sw, [float]$maxW, [string]$align = "center") {
  $ff = New-Object System.Drawing.FontFamily "Arial Rounded MT Bold"; $fmt = New-Object System.Drawing.StringFormat
  do { $p = New-Object System.Drawing.Drawing2D.GraphicsPath; $p.AddString($t, $ff, 0, $size, (New-Object System.Drawing.PointF 0,0), $fmt); $r = $p.GetBounds(); if ($maxW -gt 0 -and $r.Width -gt $maxW) { $size *= 0.95; $p.Dispose() } else { break } } while ($true)
  $x0 = if ($align -eq "left") { $cx - $r.X } else { $cx - $r.X - $r.Width / 2 }
  $m = New-Object System.Drawing.Drawing2D.Matrix; $m.Translate($x0, $cy - $r.Y - $r.Height / 2); $p.Transform($m)
  if ($stroke) { $pen = New-Object System.Drawing.Pen $stroke, $sw; $pen.LineJoin = 'Round'; $g.DrawPath($pen, $p); $pen.Dispose() }
  $g.FillPath((New-Object System.Drawing.SolidBrush $fill), $p); $p.Dispose()
}
function Draw($im, [float]$x, [float]$y, [float]$w, [float]$h) { $g.DrawImage($im, (New-Object System.Drawing.RectangleF $x, $y, $w, $h)) }
function Cap3($im, [float]$x, [float]$y, [float]$w, [float]$h, [float]$cap) {
  $k = $h / $im.Height; $cw = $cap * $k
  $g.DrawImage($im, (New-Object System.Drawing.RectangleF $x, $y, $cw, $h), (New-Object System.Drawing.RectangleF 0, 0, $cap, $im.Height), [System.Drawing.GraphicsUnit]::Pixel)
  $g.DrawImage($im, (New-Object System.Drawing.RectangleF ($x + $cw - 0.5), $y, ($w - 2 * $cw + 1), $h), (New-Object System.Drawing.RectangleF $cap, 0, ($im.Width - 2 * $cap), $im.Height), [System.Drawing.GraphicsUnit]::Pixel)
  $g.DrawImage($im, (New-Object System.Drawing.RectangleF ($x + $w - $cw), $y, $cw, $h), (New-Object System.Drawing.RectangleF ($im.Width - $cap), 0, $cap, $im.Height), [System.Drawing.GraphicsUnit]::Pixel) }
function Fit($im, [float]$cx, [float]$cy, [float]$bw, [float]$bh) { $k = [Math]::Min($bw / $im.Width, $bh / $im.Height); Draw $im ($cx - $im.Width * $k / 2) ($cy - $im.Height * $k / 2) ($im.Width * $k) ($im.Height * $k) }
$white = [System.Drawing.Color]::White; $ink = [System.Drawing.Color]::FromArgb(46,30,22)

# --- top-left money
Fit (Img "$I\bw-ico-coin.png") 66 60 84 84
Text "52.24M" 122 52 52 $white $ink 8 220 "left"; Text "+5.6K/s" 128 96 26 $white $ink 6 120 "left"
# --- left column
$left = @(@("Index","bw-ico-index",200), @("Daily","bw-ico-daily",315), @("Rewards","bw-ico-rewards",432), @("Rebirth","bw-ico-rebirth",552), @("Store","STORE",680))
$badge = Img "$L\badge-red.png"
foreach ($b in $left) { $ip = if ($b[1] -eq "STORE") { "$L\hud-store.png" } else { "$I\$($b[1]).png" }; Fit (Img $ip) 70 ($b[2]) 100 92; Text $b[0] 70 ($b[2] + 40) 28 $white $ink 6 116
  Fit $badge 111 ($b[2] - 40) 32 32; Text "!" 111 ($b[2] - 40) 20 $white $null 0 30 }
# --- top nav signs (hanging): board x 570-770, 785-978, 993-1183; plank y ~38-128
$sign = Img "$L\hud-nav-sign.png"
$nav = @(@("Shop","bw-ico-shop",570), @("Tank","bw-ico-tank",785), @("Sell","bw-ico-coins",993))
foreach ($n in $nav) { $sw = 200; $sh = $sign.Height * $sw / $sign.Width; $x = $n[2]; Draw $sign $x (128 - $sh) $sw $sh
  Fit (Img "$I\$($n[1]).png") ($x + 56) 84 72 62; Text $n[0] ($x + 130) 84 38 $white $ink 8 92 }
# --- top right: weather + restock
Fit (Img "$L\hud-weather.png") 1430 62 112 94; Text "Restock" 1568 42 32 $white $ink 7 160; Fit (Img "$L\hud-clock.png") 1512 78 32 32; Text "00:27:36" 1601 78 30 $white $ink 7 140
# --- hotbar tray 295-1185 x, 795-925 y
Cap3 (Img "$L\hud-hotbar.png") 272 793 918 136 70
$slot = Img "$L\hud-slot.png"; $sel = Img "$L\hud-slot-selected.png"
$items = @(@("rod-bamboo",""), @("bait-worm","x48"), @("clownfish","2.34kg"), @("bluefin-tuna","6.17kg"), @("red-snapper","3.08kg"), @("yellow-tang","1.22kg"), @("mackerel","7.46kg"), @("pufferfish","4.31kg"), @("giant-squid","5.02kg"))
for ($k = 0; $k -lt 9; $k++) { $x = 342 + $k * 89; $y = 815
  if ($k -eq 0) { Draw $sel $x $y 84 90 } else { Draw $slot $x $y 84 90 }
  Fit (Img "$I\$($items[$k][0]).png") ($x + 44) ($y + 40) 74 64
  Text "$($k + 1)" ($x + 8) ($y + 6) 27 $white $ink 6 30
  if ($items[$k][1]) { Text $items[$k][1] ($x + 48) ($y + 74) 20 $white $ink 5 74 } }
# --- bag plank 1190-1325 x, 795-925 y
Draw (Img "$L\hud-bag-plank.png") 1192 793 134 136; Fit (Img "$I\bw-ico-bag.png") 1259 838 78 70; Text "Bag" 1259 888 34 $white $ink 6 100
# --- cast button centre (1475, 715), ring ~340
$cx = 1475; $cy = 715; $rs = 340
Fit (Img "$L\hud-cast-face.png") $cx $cy ($rs * 0.80) ($rs * 0.80); Fit (Img "$L\hud-cast-ring.png") $cx $cy $rs $rs; Fit (Img "$L\hud-hook.png") ($cx + 4) $cy ($rs * 0.52) ($rs * 0.52)
$g.Dispose(); $bmp.Save($Out)
$r = Img $ref; $pair = New-Object System.Drawing.Bitmap 1672, 500; $p2 = [System.Drawing.Graphics]::FromImage($pair); $p2.Clear([System.Drawing.Color]::FromArgb(20,30,40)); $p2.InterpolationMode = 'HighQualityBicubic'
$p2.DrawImage($r, 0, 30, 832, 468); $p2.DrawImage($bmp, 840, 30, 832, 468)
$f = New-Object System.Drawing.Font "Segoe UI", 14, ([System.Drawing.FontStyle]::Bold); $p2.DrawString("Board", $f, [System.Drawing.Brushes]::White, 8, 4); $p2.DrawString("HUD mock from new layers", $f, [System.Drawing.Brushes]::White, 848, 4)
$p2.Dispose(); $pair.Save($PairOut); $pair.Dispose(); $r.Dispose(); $bmp.Dispose(); "ok"
