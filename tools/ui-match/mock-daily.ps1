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

# Layout: everything sits between x 196 and 1484 (the two section boards' outer edges). Section board frames are
# ~37 px at the sides, ~41 px on top (the sign sits on it) and ~27 px at the bottom; contents keep 12 px inside.
# --- streak: medal column (190 wide), six day cards (134x208, 144 apart from x 398) with arrows, Day 7 card (220x228)
DrawOpaque (Lyr "streak-medal") 196 160 190 184
Text "1" 291 233 74 (C "#ffd84a") (C "#5a3510")
Text "Days in a row" 291 308 23 $white (C "#7a1410") 160
DrawCapped (Lyr "pill-timer") 196 352 190 38
$null = PillUnit (Ico "ui-clock") 26 26 "Next in 4 h 57 m" 19 (C "#0b3d40") 291 371 6
$days = @(
  @("grey", "coins", @("500K")), @("green", "bait-bread", @("Bread Dough", "${x}10")), @("blue", "narwhal", @("Free Epic", "fish")),
  @("purple", "coins-pouch", @("2.5M")), @("purple", "bait-spinner", @("Spinner", "${x}10")), @("pink", "boost-luck", @("2$x Luck", "30 min")))
for ($d = 0; $d -lt 6; $d++) { $cx0 = 398 + $d * 144; $cy0 = 181; $mx = $cx0 + 67; $day = $days[$d]
  DrawOpaque (Lyr "day-card-$($day[0])") $cx0 $cy0 134 208
  Text "Day $($d + 1)" $mx ($cy0 + 21) 25 $white (C "#3e3430") 118
  FitOpaque (Ico $day[1]) $mx ($cy0 + 97) 100 74
  if ($d -eq 0) { RewardLabel $day[2] $mx ($cy0 + 151) 30 20 118
    DrawCapped (Lyr "chip-claimed") ($cx0 + 8) ($cy0 + 170) 118 32; Text "Claimed" $mx ($cy0 + 186) 20 $white (C "#1f5a12")
    FitOpaque (Lyr "check") ($cx0 + 112) ($cy0 + 52) 44 40 }
  else { RewardLabel $day[2] $mx ($cy0 + 161) 30 22 124 }
  FitOpaque (Lyr "arrow-next") ($cx0 + 139) ($cy0 + 110) 16 24 }
DrawOpaque (Lyr "day-card-day7") 1264 170 220 228
Text "Day 7" 1374 197 31 $white (C "#5a3510")
FitOpaque (Ico "golden-turtle") 1374 290 176 112
Text "Free Legendary" 1374 367 25 $white (C "#6a3d00") 186

# --- Daily Bounties: board 196,422 756x470 (inner 233..917 x 463..866). Sign and timer sit on the top frame between
# the rope knots; three rows 660x108, 10 apart from y 506, 12 inside the frame.
DrawOpaque (Lyr "board-bounties") 196 422 756 470
DrawCapped (Lyr "sign-plank") 278 424 352 70
FitOpaque (Ico "bw-ico-bounties") 320 459 56 58
Text "Daily Bounties" 358 457 38 $white $brown 258 "left"
DrawCapped (Lyr "pill-timer") 642 439 222 40
$null = PillUnit (Ico "ui-clock") 26 26 "New in 4 h 57 m" 20 (C "#0b3d40") 753 459 6
$bounties = @(
  @("easy", "EASY", "#1f5a12", "red-snapper", "Catch a Red Snapper over 3.8 kg", 0, 1, "coins", @("1.5M")),
  @("medium", "MEDIUM", "#0e3a73", "salmon", "Catch 4 Rare fish", 0, 4, "bait-fly", @("Feather Fly", "${x}5")),
  @("hard", "HARD", "#6a1010", "ride-surfboard", "Land 6 ramp jumps on the tow", 3, 6, "boost-weight", @("2$x Weight", "15 min")))
$rx = 245; $rw = 660
for ($r = 0; $r -lt 3; $r++) { $b = $bounties[$r]; $y = 506 + $r * 118
  DrawOpaque (Lyr "bounty-row") $rx $y $rw 108
  $tw = if ($r -eq 1) { 108 } else { 96 }
  DrawOpaque (Lyr "tag-$($b[0])") ($rx + 8) ($y + 6) $tw 34; Text $b[1] ($rx + 8 + $tw / 2) ($y + 23) 19 $white (C $b[2])
  FitOpaque (Ico $b[3]) ($rx + 134) ($y + 62) 140 76
  $lines = Wrap $b[4] 23 240; $tx = $rx + 226
  if ($lines.Count -eq 1) { Text $lines[0] $tx ($y + 30) 23 $ink $null 0 "left" }
  else { Text $lines[0] $tx ($y + 21) 23 $ink $null 0 "left"; Text $lines[1] $tx ($y + 45) 23 $ink $null 0 "left" }
  DrawCapped (Lyr "bar-dark") $tx ($y + 66) 248 28
  if ($b[5] -gt 0) { DrawCapped (Lyr "bar-green") $tx ($y + 66) ([Math]::Max(40, 248 * $b[5] / $b[6])) 28 }
  Text "$($b[5]) / $($b[6])" ($tx + 124) ($y + 80) 22 $white (C "#2a2a2a")
  $mx = $rx + [int]($rw * 0.873)
  FitOpaque (Ico $b[7]) $mx ($y + 38) 92 56
  RewardLabel $b[8] $mx ($y + 82) 28 19 130 }

# --- Bounty Chest: board 961,422 523x470 (inner 997..1446 x 463..864, centre x 1222). Sign on the top frame, then
# picture, done plank, three 134x96 tiles 12 apart and the Open button, stacked with even gaps.
DrawOpaque (Lyr "board-chest") 961 422 523 470
DrawCapped (Lyr "sign-plank") 1044 424 356 70
FitOpaque (Ico "treasure-chest") 1088 459 70 60
Text "Bounty Chest" 1128 457 38 $white $brown 256 "left"
$ccx = 1222
FitOpaque (Lyr "bounty-chest-pic") $ccx 562 330 116
DrawOpaque (Lyr "done-plank") ($ccx - 138) 624 276 52
Text "0 / 3 done" $ccx 650 31 $cream $brown
$chest = @(@("coins", @("5M")), @("bait-golden-lure", @("Golden Lure", "${x}2")), @("pearl", @("+1")))
for ($c = 0; $c -lt 3; $c++) { $tx = $ccx - 213 + $c * 146; $mx = $tx + 67
  DrawOpaque (Lyr "reward-tile") $tx 686 134 96
  FitOpaque (Ico $chest[$c][0]) $mx 716 84 46
  RewardLabel $chest[$c][1] $mx 757 28 18 120 }
DrawOpaque (Lyr "btn-grey") ($ccx - 138) 794 276 60
$null = PillUnit (Ico "bw-ico-lock") 34 42 "Open" 36 (C "#2e2e2e") $ccx 824 12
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
