# Assembles the Bag page (Fish tab) from the matched layers at the board's pixel size (1672x941), using the
# game's fish (Fish.luau) and FredokaOne. Writes the mock, a pair with the board and a 50/50 blend.
#   mock-bag.ps1            (writes to assets/art/ui/layers/_mock-bag*.png)
param([string]$Out, [string]$PairOut, [string]$BlendOut)
Add-Type -AssemblyName System.Drawing
$root = Resolve-Path "$PSScriptRoot\..\.."
$L = "$root\assets\art\ui\layers"; $I = "$root\assets\art\icons"; $ref = "$root\Brain\_attachments\page-ref-bag.png"
if (-not $Out) { $Out = "$L\_mock-bag.png" }; if (-not $PairOut) { $PairOut = "$L\_mock-bag-vs-board.png" }; if (-not $BlendOut) { $BlendOut = "$L\_mock-bag-blend.png" }
. "$PSScriptRoot\mock-lib.ps1"
$W = 1672; $H = 941
$bmp = New-Object System.Drawing.Bitmap $W, $H; $g = [System.Drawing.Graphics]::FromImage($bmp)
$g.SmoothingMode = 'AntiAlias'; $g.InterpolationMode = 'HighQualityBicubic'; $g.PixelOffsetMode = 'HighQuality'
$bgb = New-Object System.Drawing.Drawing2D.LinearGradientBrush((New-Object System.Drawing.Point 0,0), (New-Object System.Drawing.Point 0,$H), (C "#4696c8"), (C "#195f8c"))
$g.FillRectangle($bgb, 0, 0, $W, $H)
$white = [System.Drawing.Color]::White; $ink = C "#2a211c"; $outl = C "#3c3434"

# --- panel: the Shop's panel drawn at the Bag board's panel bounds (user, 2026-12-13: "Reuse Shop panel")
DrawOpaque (Img "$L\shop-panel.png") 62 99 1545 812
# --- title sign at full size, centred on the panel (x 833); plank bottom ~y 169, clear of the tabs at y 189
Draw (Img "$L\title-sign.png") (833 - 254.5) 3 509 170
$tcx = PillUnit (Img "$I\bw-ico-bag.png") 84 84 "Bag" 62 (C "#3e2818") 833 96 12
Draw (Img "$L\title-wave.png") ($tcx - 80) 126 160 24
Fit (Img "$L\close-button.png") 1553 137 128 128

# --- five tabs (the game's: Fish, Rods, Bait, Rides, Spirits) in the board's tab span x 145-1121, 14 px apart.
# Same size as each other; narrower than the Shop's, so drawn with fixed end caps to keep the rivets round.
$tabW = 184; $tabH = 80; $tabY = 189
$tabs = @(@("Fish", "bw-ico-fish"), @("Rods", "bw-ico-rod"), @("Bait", "bait-shrimp"), @("Rides", "ride-bodyboard"), @("Spirits", "spirit-bubble-wisp"))
for ($ti = 0; $ti -lt 5; $ti++) { $tx = 145 + $ti * ($tabW + 14); $sel = $ti -eq 0
  DrawCapped (Img "$L\$(if ($sel) { 'tab-teal' } else { 'tab-wood' }).png") $tx $tabY $tabW $tabH
  $null = PillUnit (Img "$I\$($tabs[$ti][1]).png") 52 48 $tabs[$ti][0] 32 (C $(if ($sel) { "#04262c" } else { "#3e3430" })) ($tx + $tabW / 2) ($tabY + $tabH / 2) 8 }
# divider, Space, Bulk sell
$g.FillRectangle((New-Object System.Drawing.SolidBrush (C "#7a5a3c")), 1149, 196, 4, 68)
Text "Space" 1236 207 30 $white $outl; Text "10 / 40" 1236 244 32 $white $outl
DrawOpaque (Img "$L\btn-teal.png") 1318 192 206 72; Text "Bulk sell" 1421 228 32 $white (C "#04262c") 170

# no grid tray or detail panel: the cards and the detail column sit straight on the panel (user, 2026-12-13)

# --- fish cards: even grid, 170x244, 16 px apart both ways, from (144, 325). Data from Fish.luau (all Reef).
$fish = @(@("wrasse", "Wrasse", "Common", "0.39 kg"), @("blue-tang", "Blue Tang", "Common", "0.65 kg"), @("butterflyfish", "Butterflyfish", "Common", "0.31 kg"),
  @("clownfish", "Clownfish", "Common", "0.42 kg"), @("pufferfish", "Pufferfish", "Uncommon", "1.8 kg"))
$barOf = @{ Common = "bar-common"; Uncommon = "bar-uncommon" }
$card = Img "$L\fish-card.png"; $chipW = Img "$L\chip-white.png"; $chipK = Img "$L\chip-weight.png"
for ($n = 0; $n -lt 10; $n++) { $f = $fish[$n % 5]; $x = 145 + ($n % 5) * 186; $y = 315 + [Math]::Floor($n / 5) * 260; $mx = $x + 85
  DrawOpaque $card $x $y 170 244
  DrawOpaque (Img "$L\$($barOf[$f[2]]).png") ($x + 3) ($y + 5) 164 43; Text $f[2].ToUpper() $mx ($y + 27) 22 $white $outl 150
  $ic = Img "$I\$($f[0]).png"; FitOpaque $ic $mx ($y + 119) 160 84; $ic.Dispose()
  DrawOpaque $chipW ($mx - 30) ($y + 51) 60 26; Text "Reef" $mx ($y + 64) 18 $ink
  DrawOpaque $chipK ($x + 6) ($y + 165) 90 32; Text $f[3] ($x + 51) ($y + 181) 20 $white $null 80
  Text $f[1] $mx ($y + 218) 22 $ink $null 158 }
DrawOpaque (Img "$L\select-ring.png") 131 306 199 262

# --- detail panel: selected fish (Wrasse)
# One layout grid: content spans the tab row's edges (x 145-1524) and is centred between the tabs (y 269) and the
# frame's inner bottom (y 865): y 315-819. Detail column x 1091-1524 (32 px from the grid), parts 12 px apart.
$dx = 1091; $dw = 433; $dc = $dx + $dw / 2
DrawOpaque (Img "$L\plate-grey.png") ($dc - 150) 315 300 50; Text ("COMMON  " + [char]0xB7 + "  Reef") $dc 340 30 $white $outl 260
DrawOpaque (Img "$L\picture-water.png") $dx 377 $dw 260; $ic = Img "$I\wrasse.png"; FitOpaque $ic $dc 500 330 175
DrawOpaque $chipK ($dx + 13) 579 142 46; Text "0.39 kg" ($dx + 84) 602 30 $white $null 125
DrawOpaque (Img "$L\stat-plank.png") $dx 649 $dw 52; Text "Earns +1K/s in your tank" $dc 675 27 $ink $null 340
DrawOpaque (Img "$L\btn-orange.png") $dx 713 210 106; Text "Place" ($dx + 105) 766 44 $white (C "#5a2a08") 170
DrawOpaque (Img "$L\btn-green.png") ($dx + 223) 713 210 106; Text "Sell" ($dx + 328) 744 36 $white (C "#22400f") 170
$null = PillUnit (Img "$I\bw-ico-coin.png") 40 40 "40K" 36 (C "#22400f") ($dx + 328) 788 6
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

