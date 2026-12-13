# Assembles the Shop page from the regenerated layers at the board's own pixel size (1672x941),
# then writes the board and the mock side by side. Mock only: nothing here changes the layers.
param([string]$Out, [string]$PairOut, [double]$BorderScale = 0.6)
Add-Type -AssemblyName System.Drawing
$L = "C:\Users\Bren\Desktop\Game Dev\assets\art\ui\layers"; $I = "C:\Users\Bren\Desktop\Game Dev\assets\art\icons"
$ref = "C:\Users\Bren\Desktop\Game Dev\Brain\_attachments\page-ref-shop.png"
function Img($p) { [System.Drawing.Image]::FromFile($p) }
$W = 1672; $H = 941
$bmp = New-Object System.Drawing.Bitmap $W, $H; $g = [System.Drawing.Graphics]::FromImage($bmp)
$g.SmoothingMode = 'AntiAlias'; $g.InterpolationMode = 'HighQualityBicubic'; $g.PixelOffsetMode = 'HighQuality'; $g.TextRenderingHint = 'AntiAliasGridFit'
$bgb = New-Object System.Drawing.Drawing2D.LinearGradientBrush((New-Object System.Drawing.Point 0,0), (New-Object System.Drawing.Point 0,$H), [System.Drawing.Color]::FromArgb(70,150,200), [System.Drawing.Color]::FromArgb(25,95,140))
$g.FillRectangle($bgb, 0, 0, $W, $H)

function Text([string]$t, [float]$cx, [float]$cy, [float]$size, [System.Drawing.Color]$fill, $stroke, [float]$sw, [float]$maxW, [string]$font = "Arial Rounded MT Bold", [string]$align = "center") {
  $ff = New-Object System.Drawing.FontFamily $font
  $fmt = New-Object System.Drawing.StringFormat; $fmt.Alignment = 'Near'; $fmt.LineAlignment = 'Near'
  do { $p = New-Object System.Drawing.Drawing2D.GraphicsPath; $p.AddString($t, $ff, 0, $size, (New-Object System.Drawing.PointF 0,0), $fmt); $r = $p.GetBounds(); if ($maxW -gt 0 -and $r.Width -gt $maxW) { $size *= 0.95; $p.Dispose() } else { break } } while ($true)
  $x0 = if ($align -eq "left") { $cx - $r.X } else { $cx - $r.X - $r.Width / 2 }
  $m = New-Object System.Drawing.Drawing2D.Matrix; $m.Translate($x0, $cy - $r.Y - $r.Height / 2); $p.Transform($m)
  if ($stroke) { $pen = New-Object System.Drawing.Pen $stroke, $sw; $pen.LineJoin = 'Round'; $g.DrawPath($pen, $p); $pen.Dispose() }
  $g.FillPath((New-Object System.Drawing.SolidBrush $fill), $p); $p.Dispose()
}
function Draw($im, [float]$x, [float]$y, [float]$w, [float]$h) { $g.DrawImage($im, (New-Object System.Drawing.RectangleF $x, $y, $w, $h)) }
function DrawSrc($im, [float]$x, [float]$y, [float]$w, [float]$h, [float]$sx, [float]$sy, [float]$sw, [float]$sh) {
  $g.DrawImage($im, (New-Object System.Drawing.RectangleF $x, $y, $w, $h), (New-Object System.Drawing.RectangleF $sx, $sy, $sw, $sh), [System.Drawing.GraphicsUnit]::Pixel) }
function Fit($im, [float]$cx, [float]$cy, [float]$bw, [float]$bh) { $k = [Math]::Min($bw / $im.Width, $bh / $im.Height); Draw $im ($cx - $im.Width * $k / 2) ($cy - $im.Height * $k / 2) ($im.Width * $k) ($im.Height * $k) }
function Tinted($im, [float]$x, [float]$y, [float]$w, [float]$h, [System.Drawing.Color]$c, [float]$alpha) {
  $cm = New-Object System.Drawing.Imaging.ColorMatrix; $cm.Matrix00 = 0; $cm.Matrix11 = 0; $cm.Matrix22 = 0; $cm.Matrix33 = $alpha
  $cm.Matrix40 = $c.R / 255; $cm.Matrix41 = $c.G / 255; $cm.Matrix42 = $c.B / 255; $cm.Matrix44 = 1
  $ia = New-Object System.Drawing.Imaging.ImageAttributes; $ia.SetColorMatrix($cm)
  $g.DrawImage($im, (New-Object System.Drawing.Rectangle ([int]$x), ([int]$y), ([int]$w), ([int]$h)), 0, 0, $im.Width, $im.Height, [System.Drawing.GraphicsUnit]::Pixel, $ia) }
# 5-part slicing along each axis: corner | beam (stretch) | rope (fixed) | beam (stretch) | corner
function Border($im, [float]$x, [float]$y, [float]$w, [float]$h, [float]$s, [float[]]$xs, [float[]]$ys) {
  $sw = $im.Width; $sh = $im.Height
  $srcX = @(0, $xs[0], $xs[1], $xs[2], $xs[3], $sw); $srcY = @(0, $ys[0], $ys[1], $ys[2], $ys[3], $sh)
  function Dst($src, [float]$total) { $fixed = ($src[1] - $src[0]) + ($src[3] - $src[2]) + ($src[5] - $src[4]); $str = ($total / $s - $fixed) / (($src[2] - $src[1]) + ($src[4] - $src[3]))
    $d = @(0); for ($k = 0; $k -lt 5; $k++) { $len = ($src[$k + 1] - $src[$k]) * $s; if ($k -eq 1 -or $k -eq 3) { $len *= $str }; $d += $d[$k] + $len }; ,$d }
  $dx = Dst $srcX $w; $dy = Dst $srcY $h
  for ($j = 0; $j -lt 5; $j++) { for ($i = 0; $i -lt 5; $i++) { if ($i -ge 1 -and $i -le 3 -and $j -ge 1 -and $j -le 3) { continue }
    DrawSrc $im ($x + $dx[$i]) ($y + $dy[$j]) ($dx[$i + 1] - $dx[$i] + 0.6) ($dy[$j + 1] - $dy[$j] + 0.6) $srcX[$i] $srcY[$j] ($srcX[$i + 1] - $srcX[$i]) ($srcY[$j + 1] - $srcY[$j]) } }
}

$white = [System.Drawing.Color]::White
# --- panel: wood then border. Board frame outer edge: x 150-1520, y 88-910
$fx = 150; $fy = 88; $fw = 1370; $fh = 822; $s = $BorderScale
$wood = Img "$L\panel-wood.png"; $inset = 70 * $s; Draw $wood ($fx + $inset) ($fy + $inset) ($fw - 2 * $inset) ($fh - 2 * $inset)
$bd = Img "$L\panel-border.png"; Border $bd $fx $fy $fw $fh $s @(150, 705, 785, 1330) @(180, 395, 555, 785)
# --- title sign (plank 585-1080 x, 45-165 y on the board; ropes run off the top)
$sign = Img "$L\title-sign.png"; $sk = 470 / 892 * 1.0; $sx = 832 - 892 * $sk / 2; $sy = 165 - 488 * $sk + 8
DrawSrc $sign $sx -40 (892 * $sk) (60) 0 0 892 1; Draw $sign $sx $sy (892 * $sk) (488 * $sk)
$shop = Img "$I\bw-ico-shop.png"; Fit $shop 690 110 86 86
Text "Rod & Bait" 872 106 54 $white ([System.Drawing.Color]::FromArgb(62,40,28)) 9 250
# --- close button, centre (1480, 120)
$cl = Img "$L\close-button.png"; Fit $cl 1480 120 128 128
# --- tabs: active teal 235-482 x 157-240 y, inactive wood 497-725 x 167-237 y
$tt = Img "$L\tab-teal.png"; Draw $tt 233 155 250 87; $rodI = Img "$I\bw-ico-rod.png"; Fit $rodI 300 198 72 72
Text "Rods" 388 197 46 $white ([System.Drawing.Color]::FromArgb(4,38,44)) 8 118
$tw = Img "$L\tab-wood.png"; Draw $tw 497 166 230 72; $baitI = Img "$I\bw-ico-bait.png"; Fit $baitI 560 202 64 64
Text "Bait" 640 202 40 $white ([System.Drawing.Color]::FromArgb(62,52,48)) 7 104
# --- wallet 1097-1420 x, 157-235 y
$wp = Img "$L\wallet-plank.png"; Draw $wp 1097 155 325 82; $coin = Img "$I\bw-ico-coin.png"; Fit $coin 1166 196 66 66
Text "52.24M" 1290 195 50 $white ([System.Drawing.Color]::FromArgb(46,30,22)) 8 170
# --- cards
$rar = @{ common = [System.Drawing.Color]::FromArgb(150,150,150); uncommon = [System.Drawing.Color]::FromArgb(110,190,60); rare = [System.Drawing.Color]::FromArgb(60,150,220); epic = [System.Drawing.Color]::FromArgb(180,90,210); legendary = [System.Drawing.Color]::FromArgb(240,180,40) }
$cards = @(
  @("common","rod-bamboo","Bamboo Rod","2.5 km reach  |  starter","owned"),
  @("uncommon","rod-driftwood","Driftwood Rod","3 km reach  |  +5% luck","800K"),
  @("rare","rod-fiberglass","Fiberglass Rod","4 km reach  |  +5% luck","2.5M"),
  @("epic","rod-coral","Coral Rod","4.7 km reach  |  +10% luck","8M"),
  @("legendary","rod-carbon","Carbon Rod","5.5 km reach  |  +10% luck","25M"),
  @("epic","rod-pearl","Pearl Rod","6.5 km reach  |  +15% luck","60M"),
  @("legendary","rod-trident","Trident Rod","7.5 km reach  |  +15% luck","150M"),
  @("legendary","rod-storm","Storm Rod","8.2 km reach  |  +20% luck","400M"),
  @("legendary","rod-leviathan","Leviathan Rod","9 km reach  |  +25% luck","1B"),
  @("soon","","","","") )
$colX = @(207, 467, 721, 972, 1222); $rowY = @(258, 543); $cw = 243; $ch = 272
$paper = Img "$L\card-paper.png"; $empty = Img "$L\card-empty.png"; $sw = Img "$I\bw-swatch.png"; $lock = Img "$I\bw-ico-lock.png"
$pg = Img "$L\pill-green.png"; $pgr = Img "$L\pill-grey.png"; $po = Img "$L\pill-owned.png"; $fishI = Img "$I\bw-ico-fish.png"
for ($k = 0; $k -lt 10; $k++) { $c = $cards[$k]; $x = $colX[$k % 5]; $y = $rowY[[Math]::Floor($k / 5)]
  if ($c[0] -eq "soon") { Draw $empty $x ($y + 4) $cw ($ch - 4); $ia = New-Object System.Drawing.Imaging.ImageAttributes; $cm = New-Object System.Drawing.Imaging.ColorMatrix; $cm.Matrix33 = 0.35; $ia.SetColorMatrix($cm)
    $g.DrawImage($fishI, (New-Object System.Drawing.Rectangle ([int]($x + 70)), ([int]($y + 40)), 104, 90), 0, 0, $fishI.Width, $fishI.Height, [System.Drawing.GraphicsUnit]::Pixel, $ia)
    Text "More rods arrive" ($x + $cw / 2) ($y + 150) 25 ([System.Drawing.Color]::FromArgb(70,55,45)) $null 0 200; Text "with each" ($x + $cw / 2) ($y + 180) 25 ([System.Drawing.Color]::FromArgb(70,55,45)) $null 0 200; Text "update." ($x + $cw / 2) ($y + 210) 25 ([System.Drawing.Color]::FromArgb(70,55,45)) $null 0 200; continue }
  Draw $paper $x ($y + 22) $cw ($ch - 22)
  Tinted $sw ($x + 30) ($y + 58) ($cw - 60) 100 $rar[$c[0]] 0.35
  $rib = Img "$L\rib-$($c[0]).png"; Draw $rib ($x - 4) ($y - 1) ($cw + 8) 46; $rib.Dispose()
  $tier = (Get-Culture).TextInfo.ToTitleCase($c[0]); Text $tier ($x + $cw / 2) ($y + 21) 27 $white ([System.Drawing.Color]::FromArgb(76,68,68)) 6 150
  $ic = Img "$I\$($c[1]).png"; Fit $ic ($x + $cw / 2) ($y + 100) 170 96; $ic.Dispose()
  Text $c[2] ($x + $cw / 2) ($y + 162) 30 ([System.Drawing.Color]::FromArgb(62,46,38)) $null 0 210
  Text $c[3] ($x + $cw / 2) ($y + 193) 17 ([System.Drawing.Color]::FromArgb(70,62,60)) $null 0 214 "Arial"
  $bx = $x + 20; $by = $y + 212; $bw2 = $cw - 40; $bh = 52
  if ($c[4] -eq "owned") { Draw $po $bx $by $bw2 $bh; Text "Owned" ($x + $cw / 2 + 12) ($by + 26) 32 $white ([System.Drawing.Color]::FromArgb(34,64,16)) 6 150 }
  else { $price = $c[4]; $afford = @("800K","2.5M","8M","25M") -contains $price
    if ($afford) { Draw $pg $bx $by $bw2 $bh; Fit $coin ($x + 70) ($by + 26) 40 40; Text $price ($x + 138) ($by + 26) 34 $white ([System.Drawing.Color]::FromArgb(34,64,16)) 6 110 }
    else { Draw $pgr $bx $by $bw2 $bh; Fit $lock ($x + 70) ($by + 25) 38 38; Text $price ($x + 138) ($by + 26) 34 $white ([System.Drawing.Color]::FromArgb(62,52,48)) 6 110 } }
}
# --- tip plank 290-1380 x, 830-885 y
$tp = Img "$L\tip-plank.png"; Draw $tp 285 826 1100 64; $star = Img "$I\bw-starfish.png"; Fit $star 360 858 54 54
Text "Tip:" 392 858 30 $white ([System.Drawing.Color]::FromArgb(62,42,30)) 6 80 "Arial Rounded MT Bold" "left"
Text "Buy here, equip from your Bag. Longer reach catches rarer fish!" 458 858 26 ([System.Drawing.Color]::FromArgb(62,42,30)) $null 0 860 "Arial Rounded MT Bold" "left"
$g.Dispose(); $bmp.Save($Out)
# pair: board left, mock right, half size each
$r = Img $ref; $pair = New-Object System.Drawing.Bitmap 1672, 500; $pg2 = [System.Drawing.Graphics]::FromImage($pair); $pg2.Clear([System.Drawing.Color]::FromArgb(20,30,40)); $pg2.InterpolationMode = 'HighQualityBicubic'
$pg2.DrawImage($r, 0, 30, 832, 468); $pg2.DrawImage($bmp, 840, 30, 832, 468)
$f = New-Object System.Drawing.Font "Segoe UI", 14, ([System.Drawing.FontStyle]::Bold); $pg2.DrawString("Board", $f, [System.Drawing.Brushes]::White, 8, 4); $pg2.DrawString("Mock from new layers", $f, [System.Drawing.Brushes]::White, 848, 4)
$pg2.Dispose(); $pair.Save($PairOut); $pair.Dispose(); $r.Dispose(); $bmp.Dispose()
"ok"
