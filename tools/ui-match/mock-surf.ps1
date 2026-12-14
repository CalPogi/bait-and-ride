# Assembles the Surf Shack page from the matched layers at the board's pixel size (1672x941), using the game's ride data
# (shared/Data/Gear.luau: names, ramp multipliers, prices) and FredokaOne. Sample player: 52.24M coins, Bodyboard owned.
#   mock-surf.ps1            (writes to assets/art/ui/layers/_mock-surf*.png)
param([string]$Out, [string]$PairOut, [string]$BlendOut)
Add-Type -AssemblyName System.Drawing
$root = Resolve-Path "$PSScriptRoot\..\.."
$L = "$root\assets\art\ui\layers"; $ref = "$root\Brain\_attachments\page-ref-surf.png"
if (-not $Out) { $Out = "$L\_mock-surf.png" }; if (-not $PairOut) { $PairOut = "$L\_mock-surf-vs-board.png" }; if (-not $BlendOut) { $BlendOut = "$L\_mock-surf-blend.png" }
. "$PSScriptRoot\mock-lib.ps1"
$W = 1672; $H = 941
$bmp = New-Object System.Drawing.Bitmap $W, $H; $g = [System.Drawing.Graphics]::FromImage($bmp)
$g.SmoothingMode = 'AntiAlias'; $g.InterpolationMode = 'HighQualityBicubic'; $g.PixelOffsetMode = 'HighQuality'
$bgb = New-Object System.Drawing.Drawing2D.LinearGradientBrush((New-Object System.Drawing.Point 0,0), (New-Object System.Drawing.Point 0,$H), (C "#4696c8"), (C "#195f8c"))
$g.FillRectangle($bgb, 0, 0, $W, $H)
$white = [System.Drawing.Color]::White; $ink = C "#2a211c"; $brown = C "#3e2818"; $x = [char]0xD7
function Lyr($n) { Img "$L\$n.png" }
function IconH($img, $cx, $cy, $h, $maxW) { $w = $h * $img.Width / $img.Height; if ($w -gt $maxW) { $h = $h * $maxW / $w; $w = $maxW }; FitOpaque $img $cx $cy $w $h }
function RowSize($texts, $size, $maxW) { foreach ($t in $texts) { $w = TextW $t $size; if ($w -gt $maxW) { $size = $size * $maxW / $w } }; [math]::Floor($size) }
function RectF($x, $y, $w, $h) { New-Object System.Drawing.RectangleF -ArgumentList ([single]$x), ([single]$y), ([single]$w), ([single]$h) }
# card: top slice (ribbon, 74 source rows) and bottom slice (rim, 26 rows) keep their scale, the cream middle stretches
function Card($im, $cx0, $cy0, $cw, $ch) { $k = $cw / $im.Width; $top = 74; $bot = 26
  $g.DrawImage($im, (RectF $cx0 $cy0 $cw ($top * $k)), (RectF 0 0 $im.Width $top), [System.Drawing.GraphicsUnit]::Pixel)
  $g.DrawImage($im, (RectF $cx0 ($cy0 + $top * $k) $cw ($ch - ($top + $bot) * $k)), (RectF 0 $top $im.Width ($im.Height - $top - $bot)), [System.Drawing.GraphicsUnit]::Pixel)
  $g.DrawImage($im, (RectF $cx0 ($cy0 + $ch - $bot * $k) $cw ($bot * $k)), (RectF 0 ($im.Height - $bot) $im.Width $bot), [System.Drawing.GraphicsUnit]::Pixel) }

# --- panel, title, close (same bounds as the other pages)
DrawOpaque (Lyr "shop-panel") 118 95 1432 818
Draw (Lyr "title-sign") (834 - 254.5) 3 509 170
$tcx = PillUnit (Lyr "sf-ic-board") (84 * 188 / 236) 84 "Surf Shack" 62 $brown 834 96 14
Draw (Lyr "title-wave") ($tcx - 80) 126 160 24
Fit (Lyr "close-button") 1494 128 128 128

# Layout: x 193..1472, y 186..851. Gap 12 everywhere. Toolbar 186..248 (tabs left, balance plank right; the sign
# only hangs over x 579..1088). Cards 4x2 from 260 to 830, 310.75 wide, 279 tall. The hint plank sits on the panel's
# bottom frame like the board (842..888), so the cards keep the board's height.
# Measured card (460 px source): ribbon 0..74 (face centre ~36), side rim ~9, bottom rim ~11, so at 0.675 scale the cream
# runs 50..252 and content is inset 6 + 12 = 18 each side. Buttons/planks: outline ~6 of 121 source rows, face centred.
$cw = 310.75; $chh = 279; $gap = 12; $c0y = 260
# name, key, rarity, ribbon-stroke colour, picture layer, ramp multiplier, price text, state (game data: Gear.luau rides)
$rides = @(
 @("Bodyboard", "grey", "Common", "#3a3a3a", "sf-ride-body", 1, "", "owned"),
 @("Skimboard", "green", "Uncommon", "#1f5a12", "sf-ride-skim", 1.25, "600K", "buy"),
 @("Surfboard", "blue", "Rare", "#0e3a73", "sf-ride-surf", 1.5, "1.5M", "buy"),
 @("Paddleboard", "purple", "Epic", "#3a1a63", "sf-ride-padd", 1.75, "3M", "buy"),
 @("Wakeboard", "gold", "Legendary", "#6b4300", "sf-ride-wake", 2, "5M", "buy"),
 @("Water Skis", "gold", "Legendary", "#6b4300", "sf-ride-skis", 2.25, "12M", "buy"),
 @("Jet Board", "pink", "Mythic", "#7a1f4a", "sf-ride-jet", 2.5, "25M", "locked"),
 @("Hydrofoil", "pink", "Mythic", "#7a1f4a", "sf-ride-hydro", 3, "50M", "locked"))
$rs = RowSize ($rides | ForEach-Object { $_[2] }) 30 190
$ns = RowSize ($rides | ForEach-Object { $_[0] }) 32 270
$ps = RowSize ($rides | ForEach-Object { "Ramp coins x" + $_[5] }) 22 270
$bs = RowSize ($rides | ForEach-Object { $_[6] }) 32 150
$picH = 98; $btnH = 52
for ($i = 0; $i -lt 8; $i++) { $q = $rides[$i]; $col = $i % 4; $row = [math]::Floor($i / 4)
  $cx0 = 193 + $col * ($cw + $gap); $cy0 = $c0y + $row * ($chh + $gap); $mid = $cx0 + $cw / 2
  Card (Lyr "sf-card-$($q[1])") $cx0 $cy0 $cw $chh
  Text $q[2] $mid ($cy0 + 26) $rs $white (C $q[3]) 0
  IconH (Lyr $q[4]) $mid ($cy0 + 103) $picH ($cw - 36)
  Text $q[0] $mid ($cy0 + 167) $ns $ink $null 0
  Text ("Ramp coins x" + $q[5]) $mid ($cy0 + 195) $ps (C "#4a3a2e") $null 0
  $by = $cy0 + 215; $bw = $cw - 36; $bc = $by + $btnH / 2 + 1
  switch ($q[7]) {
   "owned" { DrawCapped (Lyr "sf-btn-owned") ($cx0 + 18) $by $bw $btnH; $ck = Lyr "sf-ic-check"; $null = PillUnit $ck (38 * $ck.Width / $ck.Height) 38 "Owned" $bs (C "#1f4d10") $mid $bc 12 }
   "buy" { DrawCapped (Lyr "sf-btn-buy") ($cx0 + 18) $by $bw $btnH; $cn = Lyr "sf-ic-coin"; $null = PillUnit $cn (46 * $cn.Width / $cn.Height) 46 $q[6] $bs (C "#1f4d10") $mid $bc 12 }
   "locked" { DrawCapped (Lyr "sf-btn-locked") ($cx0 + 18) $by $bw $btnH; $lk = Lyr "sf-ic-lock"; $null = PillUnit $lk (44 * $lk.Width / $lk.Height) 44 $q[6] $bs (C "#3a3a3a") $mid $bc 12 } } }

# --- toolbar: tabs (active teal, inactive wood) and the coin balance plank, one row 186..248
$ty = 186; $th = 62
DrawCapped (Lyr "sf-tab-teal") 193 $ty 250 $th
$bd = Lyr "sf-ic-board"; $null = PillUnit $bd (54 * $bd.Width / $bd.Height) 54 "Rides" 36 (C "#0b4a52") 318 ($ty + $th / 2 + 1) 10
DrawCapped (Lyr "sf-tab-wood") 455 $ty 240 $th
$rg = Lyr "sf-ic-ring"; $null = PillUnit $rg 52 52 "Skins" 36 $brown 575 ($ty + $th / 2 + 1) 10
DrawCapped (Lyr "sf-coin-plank") 1172 $ty 300 $th
$cn = Lyr "sf-ic-coin"; $null = PillUnit $cn 46 46 "52.24M" 36 $brown 1322 ($ty + $th / 2 + 1) 12

# --- hint plank (game text: Surf.luau)
$hy = 842; $hint = "Buy rides here, equip them from your Bag. A fish tows you on your ride."; $hs = 24
$st = Lyr "sf-ic-star"; $siw = 34 * $st.Width / $st.Height; $tw = TextW $hint $hs; $blk = $siw + 12 + $tw
$hw = $blk + 2 * (44 + 14); $hx = 832.5 - $hw / 2
DrawCapped (Lyr "sf-hint") $hx $hy $hw 46
$bx0 = 832.5 - $blk / 2; Fit $st ($bx0 + $siw / 2) ($hy + 23) $siw 34
Text $hint ($bx0 + $siw + 12) ($hy + 23) $hs $brown $null 0 "left"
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
