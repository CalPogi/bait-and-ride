# Assembles the Shop page from the matched layers at the board's own pixel size (1672x941), using the
# game's own rod data (Gear.luau + Catalog.luau TIERS9) and FredokaOne. Writes the mock, a side-by-side
# pair with the board, and a 50/50 blend (doubled outlines = misplaced). Mock only: layers are not changed.
#   mock-shop.ps1            (writes to assets/art/ui/layers/_mock-shop*.png)
param([string]$Out, [string]$PairOut, [string]$BlendOut)
Add-Type -AssemblyName System.Drawing
$root = Resolve-Path "$PSScriptRoot\..\.."
$L = "$root\assets\art\ui\layers"; $I = "$root\assets\art\icons"; $ref = "$root\Brain\_attachments\page-ref-shop.png"
if (-not $Out) { $Out = "$L\_mock-shop.png" }; if (-not $PairOut) { $PairOut = "$L\_mock-shop-vs-board.png" }; if (-not $BlendOut) { $BlendOut = "$L\_mock-shop-blend.png" }
$pfc = New-Object System.Drawing.Text.PrivateFontCollection
$pfc.AddFontFile((Get-ChildItem "$env:LOCALAPPDATA\Roblox\Versions" -Recurse -Filter "FredokaOne-Regular.ttf" | Select-Object -First 1).FullName); $ff = $pfc.Families[0]
function Img($p) { [System.Drawing.Image]::FromFile($p) }
function C($hex) { [System.Drawing.ColorTranslator]::FromHtml($hex) }
$W = 1672; $H = 941
$bmp = New-Object System.Drawing.Bitmap $W, $H; $g = [System.Drawing.Graphics]::FromImage($bmp)
$g.SmoothingMode = 'AntiAlias'; $g.InterpolationMode = 'HighQualityBicubic'; $g.PixelOffsetMode = 'HighQuality'
$bgb = New-Object System.Drawing.Drawing2D.LinearGradientBrush((New-Object System.Drawing.Point 0,0), (New-Object System.Drawing.Point 0,$H), (C "#4696c8"), (C "#195f8c"))
$g.FillRectangle($bgb, 0, 0, $W, $H)

# Text: FredokaOne path, optional outline (pen = 0.175 em as on the HUD), centred on (cx, cy) or left-aligned.
function Text([string]$t, [float]$cx, [float]$cy, [float]$size, $fill, $stroke = $null, [float]$maxW = 0, [string]$align = "center") {
  $fmt = New-Object System.Drawing.StringFormat
  do { $p = New-Object System.Drawing.Drawing2D.GraphicsPath; $p.AddString($t, $ff, 0, $size, (New-Object System.Drawing.PointF 0,0), $fmt); $r = $p.GetBounds()
       if ($maxW -gt 0 -and $r.Width -gt $maxW) { $size *= 0.95; $p.Dispose() } else { break } } while ($true)
  $x0 = if ($align -eq "left") { $cx - $r.X } else { $cx - $r.X - $r.Width / 2 }
  # vertical: centre on the cap height of "H" at this size, so lines with descenders (g, y, p) keep a shared baseline
  $hp = New-Object System.Drawing.Drawing2D.GraphicsPath; $hp.AddString("H", $ff, 0, $size, (New-Object System.Drawing.PointF 0,0), $fmt); $hr = $hp.GetBounds(); $hp.Dispose()
  $m = New-Object System.Drawing.Drawing2D.Matrix; $m.Translate($x0, $cy - $hr.Y - $hr.Height / 2); $p.Transform($m)
  if ($stroke) { $pen = New-Object System.Drawing.Pen $stroke, ($size * 0.175); $pen.LineJoin = 'Round'; $g.DrawPath($pen, $p); $pen.Dispose() }
  $g.FillPath((New-Object System.Drawing.SolidBrush $fill), $p); $p.Dispose()
}
function TextW([string]$t, [float]$size) { $p = New-Object System.Drawing.Drawing2D.GraphicsPath; $p.AddString($t, $ff, 0, $size, (New-Object System.Drawing.PointF 0,0), (New-Object System.Drawing.StringFormat)); $w = $p.GetBounds().Width; $p.Dispose(); $w }
# Icon + gap + text centred as one unit on (cx, cy). Returns the text's centre x (for things placed under it).
function PillUnit($icon, [float]$iw, [float]$ih, [string]$t, [float]$size, $stroke, [float]$cx, [float]$cy, [float]$gap = 12) {
  $tw = TextW $t $size; $x0 = $cx - ($iw + $gap + $tw) / 2; Fit $icon ($x0 + $iw / 2) $cy $iw $ih; Text $t ($x0 + $iw + $gap) $cy $size $white $stroke 0 "left"
  return ($x0 + $iw + $gap + $tw / 2) }
# Draws an image so its opaque bounds (alpha > 128) land exactly on the target rect; transparent padding is ignored.
$script:ob = @{}
function DrawOpaque($im, [float]$x, [float]$y, [float]$w, [float]$h) {
  $key = $im.GetHashCode(); if (-not $script:ob.ContainsKey($key)) { $bm = [System.Drawing.Bitmap]$im; $x0 = $bm.Width; $y0 = $bm.Height; $x1 = -1; $y1 = -1
    for ($j = 0; $j -lt $bm.Height; $j += 1) { for ($i = 0; $i -lt $bm.Width; $i += 2) { if ($bm.GetPixel($i, $j).A -gt 128) { if ($i -lt $x0) { $x0 = $i }; if ($i -gt $x1) { $x1 = $i }; if ($j -lt $y0) { $y0 = $j }; if ($j -gt $y1) { $y1 = $j } } } }
    $script:ob[$key] = @($x0, $y0, ($x1 - $x0 + 1), ($y1 - $y0 + 1)) }
  $o = $script:ob[$key]; $g.DrawImage($im, (New-Object System.Drawing.RectangleF $x, $y, $w, $h), (New-Object System.Drawing.RectangleF $o[0], $o[1], $o[2], $o[3]), [System.Drawing.GraphicsUnit]::Pixel) }
function Draw($im, [float]$x, [float]$y, [float]$w, [float]$h) { $g.DrawImage($im, (New-Object System.Drawing.RectangleF $x, $y, $w, $h)) }
function DrawW($im, [float]$x, [float]$y, [float]$w) { Draw $im $x $y $w ($w * $im.Height / $im.Width) }
function Fit($im, [float]$cx, [float]$cy, [float]$bw, [float]$bh) { $k = [Math]::Min($bw / $im.Width, $bh / $im.Height); Draw $im ($cx - $im.Width * $k / 2) ($cy - $im.Height * $k / 2) ($im.Width * $k) ($im.Height * $k) }
function Tinted($im, [float]$x, [float]$y, [float]$w, [float]$h, $c, [float]$alpha) {
  $cm = New-Object System.Drawing.Imaging.ColorMatrix; $cm.Matrix00 = 0; $cm.Matrix11 = 0; $cm.Matrix22 = 0; $cm.Matrix33 = $alpha
  $cm.Matrix40 = $c.R / 255; $cm.Matrix41 = $c.G / 255; $cm.Matrix42 = $c.B / 255; $cm.Matrix44 = 1
  $ia = New-Object System.Drawing.Imaging.ImageAttributes; $ia.SetColorMatrix($cm)
  $g.DrawImage($im, (New-Object System.Drawing.Rectangle ([int]$x), ([int]$y), ([int]$w), ([int]$h)), 0, 0, $im.Width, $im.Height, [System.Drawing.GraphicsUnit]::Pixel, $ia) }

$white = [System.Drawing.Color]::White; $ink = C "#3e2e26"; $soft = C "#5a4a42"
# --- panel (one layer: frame + floor), board box 131,80 1399x844
Draw (Img "$L\shop-panel.png") 131 80 1399 844
# --- title sign 575,3 509x170 + wave 739,124 210x28
# Sign plank spans x 577-1076 (centre 830); rope knots and rivets sit at x 604-674 / 999-1066 above and below the text.
# Icon + 12 px gap + title centred on the plank as one unit; the wave is centred under the title text.
Draw (Img "$L\title-sign.png") 575 3 509 170
$tcx = PillUnit (Img "$I\bw-ico-shop.png") 88 88 "Rod & Bait" 60 (C "#3e2818") 830 96 12
Draw (Img "$L\title-wave.png") ($tcx - 105) 124 210 28
# --- close button
Fit (Img "$L\close-button.png") 1480 120 128 128
# --- tabs (registered): teal 232,149 252x90; wood 495,165 234x76
# Both tabs share one size (user, 2026-12-13: "not the same size"): opaque 246x80 at y 166, clear of the title sign (its bottom edge reaches y 160 over the Bait tab), 14 px apart.
# Icon (66x62 box) + 12 px gap + label (40) is centred on each tab as one unit.
$tabW = 246; $tabH = 80; $tabY = 166; $tabX = @(234, (234 + $tabW + 14))
DrawOpaque (Img "$L\tab-teal.png") $tabX[0] $tabY $tabW $tabH; $null = PillUnit (Img "$I\bw-ico-rod.png") 66 62 "Rods" 40 (C "#04262c") ($tabX[0] + $tabW / 2) ($tabY + $tabH / 2)
DrawOpaque (Img "$L\tab-wood.png") $tabX[1] $tabY $tabW $tabH; $null = PillUnit (Img "$I\bait-shrimp.png") 66 62 "Bait" 40 (C "#3e3430") ($tabX[1] + $tabW / 2) ($tabY + $tabH / 2)
# --- wallet 1097,152 328x83
# Wallet plank spans x 1100-1424 (centre 1262): coin + 12 px gap + amount centred as one unit.
Draw (Img "$L\wallet-plank.png") 1097 152 328 83; $coin = Img "$I\bw-ico-coin.png"
$null = PillUnit $coin 62 62 "52.24M" 46 (C "#2e1e16") 1262 193 12
# --- cards: board grid x 204/465/721/969/1220, y 254/541, 251x286. Tiers from Catalog.luau TIERS9, data from Gear.luau.
$tiers = @("Common","Common","Uncommon","Uncommon","Rare","Rare","Epic","Epic","Legendary")
$rods = @( @("rod-bamboo","Bamboo Rod",2.5,0,0), @("rod-driftwood","Driftwood Rod",3,5,800000), @("rod-fiberglass","Fiberglass Rod",4,5,2500000),
  @("rod-coral","Coral Rod",4.7,10,8000000), @("rod-carbon","Carbon Rod",5.5,10,25000000), @("rod-pearl","Pearl Rod",6.5,15,60000000),
  @("rod-trident","Trident Rod",7.5,15,150000000), @("rod-storm","Storm Rod",8.2,20,400000000), @("rod-leviathan","Leviathan Rod",9,25,1000000000) )
$coins = 52240000
function Short([double]$n) { if ($n -ge 1e9) { "{0:0.##}B" -f ($n / 1e9) } elseif ($n -ge 1e6) { "{0:0.##}M" -f ($n / 1e6) } elseif ($n -ge 1e3) { "{0:0.##}K" -f ($n / 1e3) } else { "$n" } }
$swCol = @{ Common = C "#9a9a9a"; Uncommon = C "#6ebe3c"; Rare = C "#3c96dc"; Epic = C "#b45ad2"; Legendary = C "#f0b428" }
# Measured on the board (2026-12-13): the columns are not evenly spaced and ribbons/pills narrow on columns 3-5.
# Even grid, least-squares fitted to the board's column centres (331/587/839/1090/1341 -> pitch 252.3).
# Every card is the same size with the same gap both ways: 244 wide + 8 gap = 252.3 pitch; 276 tall + 8 gap = 284 row pitch.
$pitch = 252.3; $colC = 0..4 | ForEach-Object { 333 + $_ * $pitch }; $cardW = 244; $ch = 276; $gap = $pitch - $cardW
$rowY = @(254, (254 + $ch + $gap)); $ribWd = 240; $pillWd = 201
$paper = Img "$L\card-paper.png"; $sw = Img "$I\bw-swatch.png"; $lock = Img "$I\bw-ico-lock.png"; $check = Img "$L\check.png"
$po = Img "$L\pill-owned.png"; $pg = Img "$L\pill-green.png"; $pgr = Img "$L\pill-grey.png"
for ($k = 0; $k -lt 9; $k++) { $rod = $rods[$k]; $tier = $tiers[$k]; $col = $k % 5; $mx = $colC[$col]; $cw = $cardW; $x = $mx - $cw / 2; $y = $rowY[[Math]::Floor($k / 5)]
  DrawOpaque $paper $x $y $cw $ch
  Tinted $sw ($x + 34) ($y + 62) ($cw - 68) 92 $swCol[$tier] 0.33
  $rib = Img "$L\rib-$($tier.ToLower()).png"; DrawOpaque $rib ($mx - $ribWd / 2) $y $ribWd 47; $rib.Dispose()
  Text $tier $mx ($y + 24) 28 $white (C "#3c3434") ($ribWd - 74)
  $ic = Img "$I\$($rod[0]).png"; Fit $ic $mx ($y + 100) 180 108; $ic.Dispose()
  Text $rod[1] $mx ($y + 164) 27 $ink $null 222
  $meta = "{0} km reach   |   {1}" -f $rod[2], $(if ($rod[3] -gt 0) { "+$($rod[3])% luck" } else { "starter" })
  Text $meta $mx ($y + 196) 17 $soft $null 222
  $bw = $pillWd; $bh = 45; $bx = $mx - $bw / 2; $by = $y + 218
  # pill content: icon, 12 px gap, text, centred on the pill as one unit (as on the board)
  if ($rod[4] -eq 0) { DrawOpaque $po $bx $by $bw $bh; $null = PillUnit $check 38 34 "Owned" 29 (C "#22400f") $mx ($by + 23) }
  elseif ($coins -ge $rod[4]) { DrawOpaque $pg $bx $by $bw $bh; $null = PillUnit $coin 40 40 (Short $rod[4]) 32 (C "#22400f") $mx ($by + 23) }
  else { DrawOpaque $pgr $bx $by $bw $bh; $null = PillUnit $lock 36 38 (Short $rod[4]) 32 (C "#3e3430") $mx ($by + 22) }
}
# --- "more rods" card (registered 1218,541 251x276) + glyph 1289,582 117x67
# "more rods" card: same cell and size as every rod card (column 5, row 2)
$ex = $colC[4]; $ey = $rowY[1]
DrawOpaque (Img "$L\card-empty.png") ($ex - $cardW / 2) $ey $cardW $ch; Fit (Img "$L\card-empty-glyph.png") ($ex + 3) ($ey + 74) 117 67
foreach ($ln in @(@("More rods arrive", 136), @("with each", 165), @("update.", 194))) { Text $ln[0] ($ex + 2) ($ey + $ln[1]) 25 (C "#5a483c") $null 186 }
# --- tip plank (grid: the registration score was too low to trust)
DrawW (Img "$L\tip-plank.png") 283 829 1104; Fit (Img "$I\bw-starfish.png") 360 858 56 56
Text "Tip:" 394 857 28 $white (C "#3e2a1e") 80 "left"
Text "Buy here, equip from your Bag. Longer reach catches rarer fish!" 456 858 25 (C "#3e2a1e") $null 880 "left"
$g.Dispose(); $bmp.Save($Out)

$r = Img $ref
$pair = New-Object System.Drawing.Bitmap 1672, 500; $p2 = [System.Drawing.Graphics]::FromImage($pair); $p2.Clear((C "#141e28")); $p2.InterpolationMode = 'HighQualityBicubic'
$p2.DrawImage($r, 0, 30, 832, 468); $p2.DrawImage($bmp, 840, 30, 832, 468)
$f = New-Object System.Drawing.Font "Segoe UI", 14, ([System.Drawing.FontStyle]::Bold)
$p2.DrawString("Board", $f, [System.Drawing.Brushes]::White, 8, 4); $p2.DrawString("Mock from matched layers", $f, [System.Drawing.Brushes]::White, 848, 4); $p2.Dispose(); $pair.Save($PairOut); $pair.Dispose()
$bl = New-Object System.Drawing.Bitmap $W, $H; $g3 = [System.Drawing.Graphics]::FromImage($bl); $g3.DrawImage($r, 0, 0, $W, $H)
$cm = New-Object System.Drawing.Imaging.ColorMatrix; $cm.Matrix33 = 0.5; $ia = New-Object System.Drawing.Imaging.ImageAttributes; $ia.SetColorMatrix($cm)
$g3.DrawImage($bmp, (New-Object System.Drawing.Rectangle 0, 0, $W, $H), 0, 0, $W, $H, [System.Drawing.GraphicsUnit]::Pixel, $ia); $g3.Dispose(); $bl.Save($BlendOut); $bl.Dispose()
$r.Dispose(); $bmp.Dispose(); "ok $Out"



