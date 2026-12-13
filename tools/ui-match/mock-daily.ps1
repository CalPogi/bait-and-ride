# Assembles the Daily page from the matched layers at the board's pixel size (1672x941), using the game's
# streak, bounty and chest data (shared/Data/Daily.luau) and FredokaOne. Writes the mock, a pair with the board
# and a 50/50 blend.
#   mock-daily.ps1            (writes to assets/art/ui/layers/_mock-daily*.png)
param([string]$Out, [string]$PairOut, [string]$BlendOut)
Add-Type -AssemblyName System.Drawing
$root = Resolve-Path "$PSScriptRoot\..\.."
$L = "$root\assets\art\ui\layers"; $I = "$root\assets\art\icons"; $ref = "$root\Brain\_attachments\page-ref-daily.png"
if (-not $Out) { $Out = "$L\_mock-daily.png" }; if (-not $PairOut) { $PairOut = "$L\_mock-daily-vs-board.png" }; if (-not $BlendOut) { $BlendOut = "$L\_mock-daily-blend.png" }
. "$PSScriptRoot\mock-lib.ps1"
$W = 1672; $H = 941
$bmp = New-Object System.Drawing.Bitmap $W, $H; $g = [System.Drawing.Graphics]::FromImage($bmp)
$g.SmoothingMode = 'AntiAlias'; $g.InterpolationMode = 'HighQualityBicubic'; $g.PixelOffsetMode = 'HighQuality'
$bgb = New-Object System.Drawing.Drawing2D.LinearGradientBrush((New-Object System.Drawing.Point 0,0), (New-Object System.Drawing.Point 0,$H), (C "#4696c8"), (C "#195f8c"))
$g.FillRectangle($bgb, 0, 0, $W, $H)
$white = [System.Drawing.Color]::White; $ink = C "#2a211c"; $brown = C "#3e2818"; $cream = C "#fff1d0"; $x = [char]0xD7
function Ico($n) { if ($n -eq "pearl") { Img "$root\assets\art\ui\pearl.png" } else { Img "$I\$n.png" } }
function Lyr($n) { Img "$L\$n.png" }
# Label under a reward: short amounts are big cream outlined numbers, words are two dark lines.
function RewardLabel($lines, [float]$cx, [float]$cy, [float]$big, [float]$small, [float]$maxW) {
  if ($lines.Count -eq 1) { Text $lines[0] $cx $cy $big $cream $brown $maxW }
  else { Text $lines[0] $cx ($cy - $small * 0.6) $small $ink $null $maxW; Text $lines[1] $cx ($cy + $small * 0.62) ($small * 1.15) $ink $null $maxW } }

# --- panel, title, close (same bounds as the Aquarium and Index)
DrawOpaque (Lyr "shop-panel") 118 95 1432 818
Draw (Lyr "title-sign") (834 - 254.5) 3 509 170
$tcx = PillUnit (Ico "bw-ico-daily") 90 82 "Daily" 66 $brown 834 96 14
Draw (Lyr "title-wave") ($tcx - 80) 126 160 24
Fit (Lyr "close-button") 1494 128 128 128

# Layout: the panel's inner edges are x 177..1488 and its bottom frame starts at y 867. Everything keeps a 16 px
# margin inside that: x 193..1472, bottom 851. Spacing rule inside the section boards: 14 px padding, 12 px gaps.
# --- streak: medal column (190 wide), six day cards (133x208, 142.4 apart from x 395) with arrows, Day 7 card (220x228)
DrawOpaque (Lyr "streak-medal") 193 160 190 184
Text "1" 288 233 74 (C "#ffd84a") (C "#5a3510")
Text "Days in a row" 288 308 23 $white (C "#7a1410") 160
DrawCapped (Lyr "pill-timer") 193 352 190 38
$null = PillUnit (Ico "ui-clock") 26 26 "Next in 4 h 57 m" 19 (C "#0b3d40") 288 371 6
$days = @(
  @("grey", "coins", @("500K")), @("green", "bait-bread", @("Bread Dough", "${x}10")), @("blue", "narwhal", @("Free Epic", "fish")),
  @("purple", "coins-pouch", @("2.5M")), @("purple", "bait-spinner", @("Spinner", "${x}10")), @("pink", "boost-luck", @("2$x Luck", "30 min")))
for ($d = 0; $d -lt 6; $d++) { $cx0 = 395 + $d * 142.4; $cy0 = 181; $mx = $cx0 + 66.5; $day = $days[$d]
  DrawOpaque (Lyr "day-card-$($day[0])") $cx0 $cy0 133 208
  Text "Day $($d + 1)" $mx ($cy0 + 21) 25 $white (C "#3e3430") 116
  FitOpaque (Ico $day[1]) $mx ($cy0 + 97) 98 74
  if ($d -eq 0) { RewardLabel $day[2] $mx ($cy0 + 151) 30 20 116
    DrawCapped (Lyr "chip-claimed") ($cx0 + 8) ($cy0 + 170) 117 32; Text "Claimed" $mx ($cy0 + 186) 20 $white (C "#1f5a12")
    FitOpaque (Lyr "check") ($cx0 + 111) ($cy0 + 52) 44 40 }
  else { RewardLabel $day[2] $mx ($cy0 + 161) 30 22 122 }
  FitOpaque (Lyr "arrow-next") ($cx0 + 137.7) ($cy0 + 110) 14 22 }
DrawOpaque (Lyr "day-card-day7") 1252 170 220 228
Text "Day 7" 1362 197 31 $white (C "#5a3510")
FitOpaque (Ico "golden-turtle") 1362 290 176 112
Text "Free Legendary" 1362 367 25 $white (C "#6a3d00") 186

# --- Section boards, y 412..851: bounties x 193..953 (760), chest x 962..1472 (510). Frames are ~38-39 px once
# placed, so the inner areas are x 232..914 and 1000..1433, both y 450..813. The 60 px signs are centred on the top
# frame line (y 431) between the rope knots; content runs from y 473 (sign bottom + 12) to 799 (inner bottom - 14).
$PAD = 14; $GAP = 12; $top = 473; $bot = 799; $signY = 431
function Sign([string]$t, $icon, [float]$x, [float]$w) {
  DrawCapped (Lyr "sign-plank") $x ($signY - 30) $w 60
  FitOpaque $icon ($x + 38) $signY 52 52
  Text $t ($x + 72) ($signY - 1) 34 $white $brown ($w - 98) "left" }
function Timer([string]$t, [float]$x, [float]$w) { DrawCapped (Lyr "pill-timer") $x ($signY - 19) $w 38; $null = PillUnit (Ico "ui-clock") 25 25 $t 19 (C "#0b3d40") ($x + $w / 2) $signY 6 }

# Daily Bounties: sign 284..620 and timer 632..852 between the knots; three rows (x 246..900) 12 apart.
DrawOpaque (Lyr "board-bounties") 193 412 760 439
Sign "Daily Bounties" (Ico "bw-ico-bounties") 284 336
Timer "New in 4 h 57 m" 632 220
$bounties = @(
  @("easy", "EASY", "#1f5a12", "red-snapper", "Catch a Red Snapper over 3.8 kg", 0, 1, "coins", @("1.5M")),
  @("medium", "MEDIUM", "#0e3a73", "salmon", "Catch 4 Rare fish", 0, 4, "bait-fly", @("Feather Fly", "${x}5")),
  @("hard", "HARD", "#6a1010", "ride-surfboard", "Land 6 ramp jumps on the tow", 3, 6, "boost-weight", @("2$x Weight", "15 min")))
$rx = 232 + $PAD; $rw = 914 - $PAD - $rx; $rh = ($bot - $top - 2 * $GAP) / 3
for ($r = 0; $r -lt 3; $r++) { $b = $bounties[$r]; $y = $top + $r * ($rh + $GAP)
  DrawOpaque (Lyr "bounty-row") $rx $y $rw $rh
  # left column (150 wide): tag on top, picture under it
  $tw = if ($r -eq 1) { 100 } else { 88 }
  DrawOpaque (Lyr "tag-$($b[0])") ($rx + 12) ($y + 8) $tw 28; Text $b[1] ($rx + 12 + $tw / 2) ($y + 22) 17 $white (C $b[2])
  FitOpaque (Ico $b[3]) ($rx + 90) ($y + 64) 130 58
  # middle column: title lines + 8 + bar, centred as one block
  $tx = $rx + 170; $lines = Wrap $b[4] 22 226; $bh = $lines.Count * 24 + 8 + 24; $ty = $y + ($rh - $bh) / 2
  for ($li = 0; $li -lt $lines.Count; $li++) { Text $lines[$li] $tx ($ty + 11 + $li * 24) 22 $ink $null 0 "left" }
  $by = $ty + $lines.Count * 24 + 8
  DrawCapped (Lyr "bar-dark") $tx $by 286 24
  if ($b[5] -gt 0) { DrawCapped (Lyr "bar-green") $tx $by ([Math]::Max(40, 286 * $b[5] / $b[6])) 24 }
  Text "$($b[5]) / $($b[6])" ($tx + 143) ($by + 12) 20 $white (C "#2a2a2a")
  # reward box (row piece's green area, 76%..98.5% of the width): icon + label centred as one block
  $mx = $rx + $rw * 0.8725
  if ($b[8].Count -eq 1) { FitOpaque (Ico $b[7]) $mx ($y + 36) 86 48; RewardLabel $b[8] $mx ($y + 77) 27 17 128 }
  else { FitOpaque (Ico $b[7]) $mx ($y + 28) 80 40; RewardLabel $b[8] $mx ($y + 71) 27 17 128 } }

# Bounty Chest: sign 1047..1387 between the knots; picture, done plank, tiles and button stacked 473..799.
DrawOpaque (Lyr "board-chest") 962 412 510 439
Sign "Bounty Chest" (Ico "treasure-chest") 1047 340
$ccx = 1216.5
FitOpaque (Lyr "bounty-chest-pic") $ccx 526 280 106
DrawOpaque (Lyr "done-plank") ($ccx - 145) 587 290 46
Text "0 / 3 done" $ccx 610 28 $cream $brown
$chest = @(@("coins", @("5M")), @("bait-golden-lure", @("Golden Lure", "${x}2")), @("pearl", @("+1")))
$tw = 127; $tx0 = 1000 + $PAD
for ($c = 0; $c -lt 3; $c++) { $tx = $tx0 + $c * ($tw + $GAP); $mx = $tx + $tw / 2
  DrawOpaque (Lyr "reward-tile") $tx 645 $tw 88
  if ($chest[$c][1].Count -eq 1) { FitOpaque (Ico $chest[$c][0]) $mx 675 86 48; RewardLabel $chest[$c][1] $mx 715 26 16 114 }
  else { FitOpaque (Ico $chest[$c][0]) $mx 671 82 40; RewardLabel $chest[$c][1] $mx 710 26 16 114 } }
DrawOpaque (Lyr "btn-grey") ($ccx - 145) 745 290 54
$null = PillUnit (Ico "bw-ico-lock") 30 38 "Open" 32 (C "#2e2e2e") $ccx 772 12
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
