# Assembles the Shop page from the matched layers at the board's own pixel size (1672x941), using the
# game's own rod data (Gear.luau + Catalog.luau TIERS9) and FredokaOne. Writes the mock, a side-by-side
# pair with the board, and a 50/50 blend (doubled outlines = misplaced). Mock only: layers are not changed.
#   mock-shop.ps1            (writes to assets/art/ui/layers/_mock-shop*.png)
param([string]$Out, [string]$PairOut, [string]$BlendOut)
Add-Type -AssemblyName System.Drawing
$root = Resolve-Path "$PSScriptRoot\..\.."
$L = "$root\assets\art\ui\layers"; $I = "$root\assets\art\icons"; $ref = "$root\Brain\_attachments\page-ref-shop.png"
if (-not $Out) { $Out = "$L\_mock-shop.png" }; if (-not $PairOut) { $PairOut = "$L\_mock-shop-vs-board.png" }; if (-not $BlendOut) { $BlendOut = "$L\_mock-shop-blend.png" }
. "$PSScriptRoot\mock-lib.ps1"
$W = 1672; $H = 941
$bmp = New-Object System.Drawing.Bitmap $W, $H; $g = [System.Drawing.Graphics]::FromImage($bmp)
$g.SmoothingMode = 'AntiAlias'; $g.InterpolationMode = 'HighQualityBicubic'; $g.PixelOffsetMode = 'HighQuality'
$bgb = New-Object System.Drawing.Drawing2D.LinearGradientBrush((New-Object System.Drawing.Point 0,0), (New-Object System.Drawing.Point 0,$H), (C "#4696c8"), (C "#195f8c"))
$g.FillRectangle($bgb, 0, 0, $W, $H)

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



