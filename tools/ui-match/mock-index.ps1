# Assembles the Fish Index page (Base tab) from the matched layers at the board's pixel size (1672x941), using the
# game's species (Fish.luau, update 0) and FredokaOne. Writes the mock, a pair with the board and a 50/50 blend.
#   mock-index.ps1            (writes to assets/art/ui/layers/_mock-index*.png)
param([string]$Out, [string]$PairOut, [string]$BlendOut)
Add-Type -AssemblyName System.Drawing
$root = Resolve-Path "$PSScriptRoot\..\.."
$L = "$root\assets\art\ui\layers"; $I = "$root\assets\art\icons"; $ref = "$root\Brain\_attachments\page-ref-index.png"
if (-not $Out) { $Out = "$L\_mock-index.png" }; if (-not $PairOut) { $PairOut = "$L\_mock-index-vs-board.png" }; if (-not $BlendOut) { $BlendOut = "$L\_mock-index-blend.png" }
. "$PSScriptRoot\mock-lib.ps1"
$W = 1672; $H = 941
$bmp = New-Object System.Drawing.Bitmap $W, $H; $g = [System.Drawing.Graphics]::FromImage($bmp)
$g.SmoothingMode = 'AntiAlias'; $g.InterpolationMode = 'HighQualityBicubic'; $g.PixelOffsetMode = 'HighQuality'
$bgb = New-Object System.Drawing.Drawing2D.LinearGradientBrush((New-Object System.Drawing.Point 0,0), (New-Object System.Drawing.Point 0,$H), (C "#4696c8"), (C "#195f8c"))
$g.FillRectangle($bgb, 0, 0, $W, $H)
$white = [System.Drawing.Color]::White; $ink = C "#2a211c"; $outl = C "#3c3434"

# --- panel, title, close (same bounds as the Aquarium)
DrawOpaque (Img "$L\shop-panel.png") 118 95 1432 818
Draw (Img "$L\title-sign.png") (834 - 254.5) 3 509 170
$tcx = PillUnit (Img "$I\bw-ico-index.png") 90 74 "Fish Index" 62 (C "#3e2818") 834 96 12
Draw (Img "$L\title-wave.png") ($tcx - 80) 126 160 24
Fit (Img "$L\close-button.png") 1494 128 128 128

# --- tabs (Shop size 246x80, 14 apart) and the progress board, one row at y 176
$tabs = @(@("Base", "tab-base"), @("Fjord", "tab-fjord"), @("Trench", "tab-trench"))
for ($ti = 0; $ti -lt 3; $ti++) { $tx = 192 + $ti * 260; $sel = $ti -eq 0
  Draw (Img "$L\$(if ($sel) { 'tab-teal' } else { 'tab-wood' }).png") $tx 176 246 80
  $null = PillUnit (Img "$I\$($tabs[$ti][1]).png") 56 52 $tabs[$ti][0] 36 (C $(if ($sel) { "#04262c" } else { "#3e3430" })) ($tx + 123) 216 10 }
DrawCapped (Img "$L\head-card.png") 982 176 494 80
Text "7 / 64 found" 1229 199 28 $ink $null 300
DrawCapped (Img "$L\bar-track.png") 1000 216 458 30; DrawCapped (Img "$L\bar-fill.png") 1004 219 ([Math]::Max(44, 450 * 7 / 64)) 24

# --- rarity rows: plate 210x118, then 8 tiles of 118 (10 apart), then the scrollbar. Rows 146 apart from y 278.
$rows = @(
  @("Common", 18, 4, @("clownfish", "blue-tang", "yellow-tang", "butterflyfish", "damselfish", "angelfish", "moorish-idol", "wrasse")),
  @("Uncommon", 14, 3, @("pufferfish", "seahorse", "pipefish", "mandarinfish", "lionfish", "frogfish", "grouper", "moray-eel")),
  @("Rare", 12, 0, @("mahi-mahi", "barracuda", "salmon", "bluefin-tuna", "sailfish", "swordfish", "sunfish", "manta-ray")),
  @("Epic", 10, 0, @("oarfish", "giant-squid", "sawfish", "great-white", "thresher-shark", "tiger-shark", "whale-shark", "narwhal")))
$line = New-Object System.Drawing.Pen ((C "#d2b48c")), 2
$tileC = Img "$L\idx-tile-caught.png"; $tileE = Img "$L\idx-tile-empty.png"; $sil = C "#7a5a3a"
for ($r = 0; $r -lt $rows.Count; $r++) { $row = $rows[$r]; $y = 278 + $r * 146
  if ($r -gt 0) { $g.DrawLine($line, 192, $y - 14, 1428, $y - 14) }
  DrawOpaque (Img "$L\plate-$($row[0].ToLower()).png") 192 $y 210 118
  Text $row[0] 297 ($y + 33) 32 $white $outl 170; Text "$($row[2]) / $($row[1]) found" 297 ($y + 86) 24 $ink $null 160
  for ($c = 0; $c -lt 8; $c++) { $x = 414 + $c * 128; $cx = $x + 59; $ic = Img "$I\$($row[3][$c]).png"
    if ($c -lt $row[2]) { DrawOpaque $tileC $x $y 118 118; FitOpaque $ic $cx ($y + 56) 100 84; Text "x1" ($x + 96) ($y + 98) 24 $white $outl }
    else { DrawOpaque $tileE $x $y 118 118; FitTinted $ic $cx ($y + 59) 96 80 $sil 0.45 }
    $ic.Dispose() } }
DrawOpaque (Img "$L\scroll-track.png") 1440 278 36 554; DrawOpaque (Img "$L\scroll-thumb.png") 1446 316 24 130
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
