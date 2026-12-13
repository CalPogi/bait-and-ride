# Assembles the Rebirth page from the matched layers at the board's pixel size (1672x941), using the game's rebirth
# data (shared/Data/Rebirth.luau, client/Screens/Rebirth.luau) and FredokaOne. Sample player: Rebirth 0, 52.24M coins,
# no Trident Rod, 7/30 species (the board's state). Writes the mock, a pair with the board and a 50/50 blend.
#   mock-rebirth.ps1            (writes to assets/art/ui/layers/_mock-rebirth*.png)
param([string]$Out, [string]$PairOut, [string]$BlendOut)
Add-Type -AssemblyName System.Drawing
$root = Resolve-Path "$PSScriptRoot\..\.."
$L = "$root\assets\art\ui\layers"; $ref = "$root\Brain\_attachments\page-ref-rebirth.png"
if (-not $Out) { $Out = "$L\_mock-rebirth.png" }; if (-not $PairOut) { $PairOut = "$L\_mock-rebirth-vs-board.png" }; if (-not $BlendOut) { $BlendOut = "$L\_mock-rebirth-blend.png" }
. "$PSScriptRoot\mock-lib.ps1"
$W = 1672; $H = 941
$bmp = New-Object System.Drawing.Bitmap $W, $H; $g = [System.Drawing.Graphics]::FromImage($bmp)
$g.SmoothingMode = 'AntiAlias'; $g.InterpolationMode = 'HighQualityBicubic'; $g.PixelOffsetMode = 'HighQuality'
$bgb = New-Object System.Drawing.Drawing2D.LinearGradientBrush((New-Object System.Drawing.Point 0,0), (New-Object System.Drawing.Point 0,$H), (C "#4696c8"), (C "#195f8c"))
$g.FillRectangle($bgb, 0, 0, $W, $H)
$white = [System.Drawing.Color]::White; $ink = C "#2a211c"; $brown = C "#3e2818"; $plum = C "#2a1450"; $x = [char]0xD7
function Lyr($n) { Img "$L\$n.png" }
$pearl = Img "$root\assets\art\ui\pearl.png"
# icon at a fixed height (width from its own shape, capped), so a row of icons reads as one size
function IconH($img, $cx, $cy, $h, $maxW) { $w = $h * $img.Width / $img.Height; if ($w -gt $maxW) { $h = $h * $maxW / $w; $w = $maxW }; FitOpaque $img $cx $cy $w $h }

# one font size for a whole row of labels: the size at which the longest one fits maxW
function RowSize($texts, $size, $maxW) { foreach ($t in $texts) { $w = TextW $t $size; if ($w -gt $maxW) { $size = $size * $maxW / $w } }; [math]::Floor($size) }
function RectF($x, $y, $w, $h) { New-Object System.Drawing.RectangleF -ArgumentList ([single]$x), ([single]$y), ([single]$w), ([single]$h) }

# --- panel, title, close (same bounds as the other pages)
DrawOpaque (Lyr "shop-panel") 118 95 1432 818
Draw (Lyr "title-sign") (834 - 254.5) 3 509 170
$tcx = PillUnit (Lyr "rb-shell") 82 72 "Rebirth" 62 $brown 834 96 14
Draw (Lyr "title-wave") ($tcx - 80) 126 160 24
Fit (Lyr "close-button") 1494 128 128 128

# Layout: inside the panel (x 177..1488, bottom frame at 867) with a 16 px margin: x 193..1472, y 162..851.
# Left column 193..613 (purple board), 14 gap, right column 627..1472. Inside every frame: 12-14 px padding, 12 px gaps.

# --- left: purple board 420x689. Measured rim ~6 px here, so content runs x 213..593, y 182..831.
DrawOpaque (Lyr "rebirth-panel") 193 162 420 689
$lx = 403
Text "Rebirth 1" $lx 208 52 $white $plum 360
Text "You are Rebirth 0 now." $lx 252 26 $white $plum 370
IconH (Lyr "rb-swirl") $lx 358 172 380
# requirement rows 380x73, 10 apart: icon | name over bar | value pill
$reqs = @(@("rb-coin", "500M coins", (52.24 / 500), "52.24M"), @("rb-trident", "Own the Trident Rod", 0, "No"), @("rb-fish-blue", "Index 30 species", (7 / 30), "7/30"))
$qs = RowSize ($reqs | ForEach-Object { $_[1] }) 23 196
for ($r = 0; $r -lt 3; $r++) { $q = $reqs[$r]; $ry = 450 + $r * 83; $rc = $ry + 36.5
  DrawCapped (Lyr "req-row") 213 $ry 380 73
  IconH (Lyr $q[0]) 248 $rc 58 56
  Text $q[1] 284 ($ry + 24) $qs $ink $null 0 "left"
  DrawCapped (Lyr "bar-grey") 284 ($ry + 44) 192 14
  if ($q[2] -gt 0) { $g.SetClip((RectF 284 ($ry + 40) (192 * $q[2]) 22)); DrawCapped (Lyr "bar-green") 284 ($ry + 44) 192 14; $g.ResetClip() }
  DrawCapped (Lyr "pill-tan") 489 ($rc - 18) 92 36
  Text $q[3] 535 $rc 21 $white $brown 80 }
DrawCapped (Lyr "btn-pill-grey") 213 701 380 78
$lk = Lyr "rw-lock"; $null = PillUnit $lk (40 * $lk.Width / $lk.Height) 40 "Rebirth" 38 (C "#3a3a3a") $lx 740 12
Text "Catch 23 more species to unlock." $lx 805 21 $white $plum 370

# --- right: band headers are the long plank; its raised sign spans 230..1224 of 1511, so text centres at x 1033.
function Band($y, $t) { DrawOpaque (Lyr "band-plank") 627 $y 845 61; Text $t 1033 ($y + 30) 33 $white $brown 520 }
Band 162 "You gain (forever):"
# gain cards 202x196, 12 apart. Measured: ribbon ends at +47, cream +48..+189. Picture +56..+142 (86 tall), caption at +160.
$gs = 0
$gains = @(@("teal", "#0b4a52", "Slot 9 Unlocked", "rb-tank", "to buy"), @("green", "#1f5a12", "${x}1.25 coins", "rb-coins", "Up from ${x}1"),
  @("blue", "#0e3a73", "+3 pearls", "pearl", "For spirits & draws"), @("purple", "#3a1a63", "Title", "rb-crown", "Rebirth 1"))
$gs = RowSize ($gains | ForEach-Object { $_[2] }) 22 134
for ($i = 0; $i -lt 4; $i++) { $q = $gains[$i]; $gx = 627 + $i * 214.25; $gy = 235; $gc = $gx + 101.1
  DrawOpaque (Lyr "gain-card-$($q[0])") $gx $gy 202.25 196
  Text $q[2] $gc ($gy + 24) $gs $white (C $q[1]) 0
  $im = if ($q[3] -eq "pearl") { $pearl } else { Lyr $q[3] }; IconH $im $gc ($gy + 99) 86 170
  Text $q[4] $gc ($gy + 160) 21 $ink $null 178 }
# keep / resets boxes 416x186, 12 apart. Measured: ribbon ends at +53, cream +54..+179. Icons 72 tall at +100, labels at +156.
function IconBox($bx, $t, $items) { DrawOpaque (Lyr "keep-box") $bx 443 416.5 186; Text $t ($bx + 208) 470 34 $white (C "#0b4a52") 300
  for ($c = 0; $c -lt 4; $c++) { $cx = $bx + 18 + 95.1 * ($c + 0.5); $im = if ($items[$c][0] -eq "pearl") { $pearl } else { Lyr $items[$c][0] }
    IconH $im $cx 543 72 90; Text $items[$c][1] $cx 599 21 $ink $null 92 } }
IconBox 627 "YOU KEEP" @(@("rb-fish", "Tank Fish"), @("rb-book", "Index"), @("rb-ticket", "Passes"), @("pearl", "Pearls"))
IconBox 1055.5 "RESETS" @(@("rb-coin-stack", "Coins"), @("rb-rod", "Rods"), @("rb-jetski", "Rides"), @("rb-shrimp", "Bait"))
Band 641 "Rebirth Road"
# road: 6 cells of 140.8 across 714..851. Rope at the node line, nodes 56 at y 718..774, tags 124x58 at 784..842.
$road = @(@("1", "Slot 9"), @("2", "Slot 10"), @("3", "Slot 11"), @("4", "Slot 12"), @("lock", "Deep Tank"), @("lock", "Mythic Tank"))
$ts = RowSize ($road | ForEach-Object { $_[1] }) 21 110; $cw = 845 / 6; $c0 = 627 + $cw / 2; $c5 = 627 + $cw * 5.5; $ny = 746
$rp = Lyr "road-rope"; $rw = 12 * $rp.Width / $rp.Height
$g.SetClip((RectF $c0 ($ny - 8) ($c5 - $c0) 16)); for ($rx = $c0; $rx -lt $c5; $rx += $rw - 2) { DrawOpaque $rp $rx ($ny - 6) $rw 12 }; $g.ResetClip()
for ($i = 0; $i -lt 6; $i++) { $q = $road[$i]; $cx = 627 + $cw * ($i + 0.5); $next = ($i -eq 0)
  FitOpaque (Lyr $(if ($next) { "road-node-gold" } else { "road-node-brown" })) $cx $ny 56 56
  if ($q[0] -eq "lock") { IconH $lk $cx $ny 36 36 } else { Text $q[0] $cx $ny 30 $white $(if ($next) { C "#6b4300" } else { $brown }) }
  DrawCapped (Lyr $(if ($next) { "road-tag-gold" } else { "road-tag-brown" })) ($cx - 64) 784 128 58
  Text $q[1] $cx 813 $ts $white $(if ($next) { C "#6b4300" } else { $brown }) 0 }
$g.Dispose(); $bmp.Save($Out)

$rf = Img $ref
$pair = New-Object System.Drawing.Bitmap 1672, 500; $p2 = [System.Drawing.Graphics]::FromImage($pair); $p2.Clear((C "#141e28")); $p2.InterpolationMode = 'HighQualityBicubic'
$p2.DrawImage($rf, 0, 30, 832, 468); $p2.DrawImage($bmp, 840, 30, 832, 468)
$ft = New-Object System.Drawing.Font "Segoe UI", 14, ([System.Drawing.FontStyle]::Bold)
$p2.DrawString("Board", $ft, [System.Drawing.Brushes]::White, 8, 4); $p2.DrawString("Mock from matched layers", $ft, [System.Drawing.Brushes]::White, 848, 4); $p2.Dispose(); $pair.Save($PairOut); $pair.Dispose()
$bl = New-Object System.Drawing.Bitmap $W, $H; $g3 = [System.Drawing.Graphics]::FromImage($bl); $g3.DrawImage($rf, 0, 0, $W, $H)
$cm = New-Object System.Drawing.Imaging.ColorMatrix; $cm.Matrix33 = 0.5; $ia = New-Object System.Drawing.Imaging.ImageAttributes; $ia.SetColorMatrix($cm)
$g3.DrawImage($bmp, (New-Object System.Drawing.Rectangle 0, 0, $W, $H), 0, 0, $W, $H, [System.Drawing.GraphicsUnit]::Pixel, $ia); $g3.Dispose(); $bl.Save($BlendOut); $bl.Dispose()
$rf.Dispose(); $bmp.Dispose(); "ok $Out"
