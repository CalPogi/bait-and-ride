# Assembles the Aquarium page (growing-tank redesign, 2026-12-14) from the matched layers at the board's pixel size
# (1672x941), with FredokaOne. Writes the mock, a pair with the board and a 50/50 blend.
#   mock-tank.ps1            (writes to assets/art/ui/layers/_mock-tank*.png)
param([string]$Out, [string]$PairOut, [string]$BlendOut)
Add-Type -AssemblyName System.Drawing
$root = Resolve-Path "$PSScriptRoot\..\.."
$L = "$root\assets\art\ui\layers"; $I = "$root\assets\art\icons"; $ref = "$root\Brain\_attachments\page-ref-tank.png"
if (-not $Out) { $Out = "$L\_mock-tank.png" }; if (-not $PairOut) { $PairOut = "$L\_mock-tank-vs-board.png" }; if (-not $BlendOut) { $BlendOut = "$L\_mock-tank-blend.png" }
. "$PSScriptRoot\mock-lib.ps1"
$W = 1672; $H = 941
$bmp = New-Object System.Drawing.Bitmap $W, $H; $g = [System.Drawing.Graphics]::FromImage($bmp)
$g.SmoothingMode = 'AntiAlias'; $g.InterpolationMode = 'HighQualityBicubic'; $g.PixelOffsetMode = 'HighQuality'
$bgb = New-Object System.Drawing.Drawing2D.LinearGradientBrush((New-Object System.Drawing.Point 0,0), (New-Object System.Drawing.Point 0,$H), (C "#4696c8"), (C "#195f8c"))
$g.FillRectangle($bgb, 0, 0, $W, $H)
$white = [System.Drawing.Color]::White; $ink = C "#2a211c"; $outl = C "#3c3434"; $gold = C "#ffe27a"

# --- panel, title, close (same parts as Shop/Store/Bag)
DrawOpaque (Img "$L\shop-panel.png") 118 95 1432 818
Draw (Img "$L\title-sign.png") (834 - 254.5) 3 509 170
$tcx = PillUnit (Img "$I\tank-1-fishbowl.png") 84 84 "Aquarium" 62 (C "#3e2818") 834 96 12
Draw (Img "$L\title-wave.png") ($tcx - 80) 126 160 24
Fit (Img "$L\close-button.png") 1494 128 128 128

# --- header boards (board bounds): income + Place best, bank + Collect
DrawOpaque (Img "$L\head-card.png") 186 190 642 122; DrawOpaque (Img "$L\head-card.png") 840 190 642 122
FitOpaque (Img "$I\bw-ico-coins.png") 276 252 124 92
Text "Tank earns" 345 222 30 $ink $null 0 "left"; Text "+7.6K coins/s" 345 266 40 $gold $outl 260 "left"
DrawOpaque (Img "$L\btn-teal.png") 618 218 192 68; Text "Place best" 714 252 30 $white (C "#04262c") 160
FitOpaque (Img "$I\treasure-chest.png") 936 252 136 100
Text "In the tank now" 1012 222 30 $ink $null 0 "left"; Text "11.48M coins" 1012 266 40 $gold $outl 260 "left"
DrawCapped (Img "$L\pill-orange.png") 1288 220 178 66; Text "Collect" 1377 253 31 $white (C "#5a2a08") 112

# --- one layout grid below the header: left column x 186-1072 (tank + fish cards), Next size board x 1092-1482,
# both y 330-842. Gaps: 20 between columns, 14 between the tank and the cards and between cards.
DrawOpaque (Img "$L\tank-scene.png") 186 340 886 262
$fishIn = @(@("flying-fish", 340, 455, 230, 120), @("clownfish", 535, 520, 170, 104), @("moray-eel", 745, 462, 220, 130), @("blue-tang", 905, 520, 190, 110))
foreach ($f in $fishIn) { $ic = Img "$I\$($f[0]).png"; FitOpaque $ic $f[1] $f[2] $f[3] $f[4]; $ic.Dispose() }
DrawOpaque (Img "$L\tag-cream.png") (629 - 160) 328 320 58; Text "Small tank    4 / 5" 629 357 30 $ink $null 280

$fish = @(@("flying-fish", "Flying Fish", "Uncommon", "0.12 kg", "+2.8K/s"), @("moray-eel", "Moray Eel", "Uncommon", "5.2 kg", "+2.8K/s"),
  @("clownfish", "Clownfish", "Common", "0.42 kg", "+1K/s"), @("blue-tang", "Blue Tang", "Common", "0.65 kg", "+1K/s"))
$cw = 166; $ch = 226; $cy = 616
for ($n = 0; $n -lt 5; $n++) { $x = 186 + $n * ($cw + 14); $mx = $x + $cw / 2
  if ($n -ge $fish.Count) { DrawOpaque (Img "$L\tank-card-empty.png") $x $cy $cw $ch; Text "Place fish" $mx ($cy + 162) 22 $ink $null 140; continue }
  $f = $fish[$n]; DrawOpaque (Img "$L\tank-card.png") $x $cy $cw $ch
  DrawOpaque (Img "$L\banner-$($f[2].ToLower()).png") ($x - 4) ($cy - 6) ($cw + 8) 34; Text $f[2].ToUpper() $mx ($cy + 11) 17 $white $outl 106
  $ic = Img "$I\$($f[0]).png"; FitOpaque $ic $mx ($cy + 88) 140 92; $ic.Dispose()
  Text $f[1] $mx ($cy + 162) 21 $ink $null 140
  DrawOpaque (Img "$L\chip-teal.png") ($x + 5) ($cy + 186) 66 28; Text $f[3] ($x + 38) ($cy + 200) 14 $white (C "#0b3c48") 56
  DrawOpaque (Img "$L\chip-green.png") ($x + 75) ($cy + 186) 86 28; $null = PillUnit (Img "$I\bw-ico-coin.png") 15 15 $f[4] 14 (C "#22400f") ($x + 118) ($cy + 200) 3 }

# --- Next size board
$nx = 1092; $nw = 390; $nc = $nx + $nw / 2
DrawOpaque (Img "$L\next-board.png") $nx 330 $nw 512
DrawOpaque (Img "$L\tag-cream.png") ($nc - 120) 352 240 54; Text "Next size" $nc 379 32 $ink $null 200
FitOpaque (Img "$I\tank-3-big.png") $nc 515 340 200
DrawOpaque (Img "$L\stat-plank.png") ($nx + 22) 622 ($nw - 44) 50; Text "Big tank  -  holds 8 fish" $nc 647 25 $ink $null 300
DrawCapped (Img "$L\pill-orange.png") ($nx + 22) 686 ($nw - 44) 86; Text "Upgrade" ($nx + 133) 729 34 $white (C "#5a2a08") 150
$null = PillUnit (Img "$I\bw-ico-coin.png") 30 30 "250K" 30 (C "#5a2a08") ($nx + 268) 729 5
Text "Reef tank needs Rebirth 1" $nc 806 21 $ink $null 340
$g.Dispose(); $bmp.Save($Out)

$r = Img $ref
$pair = New-Object System.Drawing.Bitmap 1672, 500; $p2 = [System.Drawing.Graphics]::FromImage($pair); $p2.Clear((C "#141e28")); $p2.InterpolationMode = 'HighQualityBicubic'
$p2.DrawImage($r, 0, 30, 832, 468); $p2.DrawImage($bmp, 840, 30, 832, 468)
$ft = New-Object System.Drawing.Font "Segoe UI", 14, ([System.Drawing.FontStyle]::Bold)
$p2.DrawString("Board", $ft, [System.Drawing.Brushes]::White, 8, 4); $p2.DrawString("Mock from matched layers", $ft, [System.Drawing.Brushes]::White, 848, 4); $p2.Dispose(); $pair.Save($PairOut); $pair.Dispose()
$bl = New-Object System.Drawing.Bitmap $W, $H; $g3 = [System.Drawing.Graphics]::FromImage($bl); $g3.DrawImage($r, 0, 0, $W, $H)
$cm = New-Object System.Drawing.Imaging.ColorMatrix; $cm.Matrix33 = 0.5; $ia = New-Object System.Drawing.Imaging.ImageAttributes; $ia.SetColorMatrix($cm)
$g3.DrawImage($bmp, (New-Object System.Drawing.Rectangle 0, 0, $W, $H), 0, 0, $W, $H, [System.Drawing.GraphicsUnit]::Pixel, $ia); $g3.Dispose(); $bl.Save($BlendOut); $bl.Dispose()
$r.Dispose(); $bmp.Dispose(); "ok $Out"
