# Assembles the Store page from the matched layers at the board's pixel size (1672x941),
# using the game's own data (Store.luau) and FredokaOne.
#   mock-store.ps1               Passes tab: the mock, a pair with the board and a 50/50 blend (_mock-store*.png)
#   mock-store.ps1 -Tab Boosts   another tab: only the mock (_mock-store-boosts.png); the board draws Passes only
#   mock-store.ps1 -All          all four tabs
param([ValidateSet("Passes", "Boosts", "Coins", "Pearls")][string]$Tab = "Passes", [switch]$All, [string]$Out, [string]$PairOut, [string]$BlendOut)
if ($All) { foreach ($t in "Passes", "Boosts", "Coins", "Pearls") { & $PSCommandPath -Tab $t }; return }
Add-Type -AssemblyName System.Drawing
$root = Resolve-Path "$PSScriptRoot\..\.."
$L = "$root\assets\art\ui\layers"; $I = "$root\assets\art\icons"; $ref = "$root\Brain\_attachments\page-ref-store.png"
if (-not $Out) { $Out = if ($Tab -eq "Passes") { "$L\_mock-store.png" } else { "$L\_mock-store-$($Tab.ToLower()).png" } }; if (-not $PairOut) { $PairOut = "$L\_mock-store-vs-board.png" }; if (-not $BlendOut) { $BlendOut = "$L\_mock-store-blend.png" }
. "$PSScriptRoot\mock-lib.ps1"
$W = 1672; $H = 941
$bmp = New-Object System.Drawing.Bitmap $W, $H; $g = [System.Drawing.Graphics]::FromImage($bmp)
$g.SmoothingMode = 'AntiAlias'; $g.InterpolationMode = 'HighQualityBicubic'; $g.PixelOffsetMode = 'HighQuality'
$bgb = New-Object System.Drawing.Drawing2D.LinearGradientBrush((New-Object System.Drawing.Point 0,0), (New-Object System.Drawing.Point 0,$H), (C "#4696c8"), (C "#195f8c"))
$g.FillRectangle($bgb, 0, 0, $W, $H)
$white = [System.Drawing.Color]::White; $ink = C "#3e2e26"; $soft = C "#4a3a32"; $pillInk = C "#22400f"

# --- panel and close button: same placement as the Shop
Draw (Img "$L\shop-panel.png") 131 80 1399 844
Fit (Img "$L\close-button.png") 1480 120 128 128
# --- title sign at 85% (the Store's tabs sit higher than the Shop's); plank bottom lands at y 136, 5 px above the tabs
$k = 0.85; $sw = 509 * $k; $sh = 170 * $k; $sy = 136 - 166 * $k
Draw (Img "$L\title-sign.png") (830 - $sw / 2) $sy $sw $sh
$tcx = PillUnit (Img "$L\hud-store.png") 76 76 "Store" 56 (C "#3e2818") 830 ($sy + 93 * $k) 12
Draw (Img "$L\title-wave.png") ($tcx - 90) ($sy + 121 * $k) 180 24
# --- four tabs, Shop size (246x80), 14 px apart, centred on x 830 at y 141
$tabW = 246; $tabH = 80; $tabY = 141; $tx0 = 830 - (4 * $tabW + 3 * 14) / 2
$tabs = @(@("Passes", "bw-ico-ticket"), @("Boosts", "bw-ico-boost"), @("Coins", "bw-ico-coins"), @("Pearls", "..\ui\pearl"))
for ($ti = 0; $ti -lt 4; $ti++) { $tx = $tx0 + $ti * ($tabW + 14); $sel = $tabs[$ti][0] -eq $Tab
  DrawOpaque (Img "$L\$(if ($sel) { 'tab-teal' } else { 'tab-wood' }).png") $tx $tabY $tabW $tabH
  $null = PillUnit (Img "$I\$($tabs[$ti][1]).png") 62 58 $tabs[$ti][0] 38 (C $(if ($sel) { "#04262c" } else { "#3e3430" })) ($tx + $tabW / 2) ($tabY + $tabH / 2) }

# --- hero card (VIP), Passes tab only; x 214-571, y 235-815; content offsets measured from the board's hero (centre x 383.5)
if ($Tab -eq "Passes") {
  $hx = 214; $hy = 235; $hw = 357; $hh = 580; $hc = $hx + $hw / 2
  DrawOpaque (Img "$L\vip-card.png") $hx $hy $hw $hh
  Fit (Img "$I\pass-vip.png") $hc 372 250 180
  DrawOpaque (Img "$L\gamepass-plank.png") ($hc - 117) 458 235 42; Text "GAME PASS" $hc 479 26 $white (C "#3e2818") 200
  DrawOpaque (Img "$L\vip-banner.png") ($hc - 163) 505 326 98; Text "VIP" $hc 548 66 (C "#ffd84a") (C "#6e1a34") 200
  Text "Golden name tag," $hc 633 30 $ink; Text "+10% coins." $hc 667 30 $ink
  DrawOpaque (Img "$L\pill-green-rivet.png") ($hc - 138) 728 276 64; Text "R$ 499" $hc 760 44 $white $pillInk 200
  DrawOpaque (Img "$L\pin-best.png") ($hx - 15) ($hy - 10) 155 109; TextRot "BEST" ($hx + 58) ($hy + 22) 26 $white (C "#7a1414") -14; TextRot "SELLER" ($hx + 66) ($hy + 50) 26 $white (C "#7a1414") -14
}

# --- cards, data from Store.luau: icon, name, description, price, tier, corner tag
# Passes: 3x2 beside the hero. Other tabs have no hero: one row, centred on the panel (x 830) and in the grid area (y 235-815,
# so y 382), as Screens/Store.luau centres short tabs. The board draws Passes only, so this layout has no board to match.
$data = @{
  Passes = @(
    @("pass-2x-coins", "2x Coins", "Earn twice the coins from fishing.", 399, "Common", ""),
    @("pass-lucky-charm", "Lucky Charm", "+25% luck: a higher chance of rare fish.", 299, "Uncommon", ""),
    @("pass-auto-collect", "Auto-Collect", "Automatically collects your tank coins.", 199, "Rare", ""),
    @("ui-bag", "Bigger Bag", "+40 bag space to hold more fish.", 249, "Epic", ""),
    @("pass-fast-reel", "Fast Reel", "Shorter tows: reel in fish much faster.", 149, "Legendary", ""),
    @("pack-starter", "Starter Pack", "25M coins and 10 Spinners to kickstart your trip.", 99, "Mythic", "ONE|TIME") )
  Boosts = @(
    @("boost-luck", "2x Luck", "15 minutes", 49, "Uncommon", ""),
    @("boost-weight", "2x Weight", "15 minutes · heavier catches", 49, "Uncommon", ""),
    @("bait-golden-lure", "Golden Lure x5", "The best bait in the game", 99, "Legendary", "") )
  Coins = @(
    @("coins-pouch", "Coin Pouch", "25M coins", 49, "Uncommon", ""),
    @("coins-chest", "Coin Chest", "300M coins", 399, "Legendary", "") )
  Pearls = @(
    @("..\ui\pearl", "Handful of Pearls", "20 pearls", 25, "Uncommon", ""),
    @("..\ui\pearl", "Pearl Pouch", "110 pearls (+10%)", 125, "Rare", ""),
    @("..\ui\pearl", "Pearl Chest", "600 pearls (+20%)", 625, "Epic", "POPULAR"),
    @("..\ui\pearl", "Pearl Treasure", "1,300 pearls (+30%)", 1250, "Legendary", "BEST|VALUE") ) }
$passes = $data[$Tab]
$swCol = @{ Common = C "#9a9a9a"; Uncommon = C "#6ebe3c"; Rare = C "#3c96dc"; Epic = C "#b45ad2"; Legendary = C "#f0b428"; Mythic = C "#e66eaa" }
# even grid (as on the Shop): 282x286 cards, 16 px between columns, 8 px between rows, so the two rows span the hero exactly (y 235-815)
$cw = 282; $ch = 286
if ($Tab -eq "Passes") { $colX = @(587, 885, 1183); $rowY = @(235, 529) }
else { $nc = $passes.Count; $x0 = 830 - ($nc * $cw + ($nc - 1) * 16) / 2; $colX = @(0..($nc - 1) | ForEach-Object { $x0 + $_ * ($cw + 16) }); $rowY = @(382) }
$paper = Img "$L\card-paper.png"; $mpaper = Img "$L\card-mythic.png"; $swi = Img "$I\bw-swatch.png"; $pill = Img "$L\pill-green-rivet.png"
for ($n = 0; $n -lt $passes.Count; $n++) { $p = $passes[$n]; $x = $colX[$n % $colX.Count]; $y = $rowY[[Math]::Floor($n / $colX.Count)]; $mx = $x + $cw / 2; $tier = $p[4]
  DrawOpaque $(if ($tier -eq "Mythic") { $mpaper } else { $paper }) $x $y $cw $ch
  Tinted $swi ($x + 40) ($y + 52) ($cw - 80) 84 $swCol[$tier] 0.33
  $rib = Img "$L\rib-$($tier.ToLower()).png"; if ($tier -eq "Mythic") { DrawOpaque $rib $x $y $cw 37 } else { DrawCapped $rib $x $y $cw 37 }; $rib.Dispose()
  Text $tier $mx ($y + 18) 25 $white (C "#3c3434") ($cw - 80)
  $ic = Img "$I\$($p[0]).png"; Fit $ic $mx ($y + 90) 175 112; $ic.Dispose()
  Text $p[1] $mx ($y + 153) 30 $ink $null 250
  $lines = Wrap $p[2] 19 250; for ($j = 0; $j -lt [Math]::Min(2, $lines.Count); $j++) { Text $lines[$j] $mx ($y + 180 + 20 * $j) 19 $soft }
  DrawOpaque $pill ($mx - 104.5) ($y + 218) 209 46; Text "R$ $($p[3])" $mx ($y + 241) 33 $white $pillInk 160
  if ($p[5]) { $tl = $p[5].Split('|'); DrawOpaque (Img "$L\pin-one.png") ($x + 211) ($y + 17) 85 60
    if ($tl.Count -eq 2) { TextRot $tl[0] ($x + 254) ($y + 36) 20 $white (C "#7a1414") 12; TextRot $tl[1] ($x + 252) ($y + 57) 20 $white (C "#7a1414") 12 }
    else { $ps = 17; while ((TextW $tl[0] $ps) -gt 58) { $ps -= 0.5 }; TextRot $tl[0] ($x + 253) ($y + 46) $ps $white (C "#7a1414") 12 } }
}
# --- tip plank (board: x 340-1330, y about 832-893)
DrawOpaque (Img "$L\tip-plank.png") 338 834 994 58; Fit (Img "$I\bw-starfish.png") 440 863 52 52
Text "Tip:" 472 862 28 $white (C "#3e2a1e") 80 "left"
Text "Passes are forever. Fish and rarities are never for sale." (472 + (TextW "Tip:" 28) + 12) 863 25 (C "#3e2a1e") $null 760 "left"
$g.Dispose(); $bmp.Save($Out)

if ($Tab -ne "Passes") { $bmp.Dispose(); "ok $Out"; return }
$r = Img $ref
$pair = New-Object System.Drawing.Bitmap 1672, 500; $p2 = [System.Drawing.Graphics]::FromImage($pair); $p2.Clear((C "#141e28")); $p2.InterpolationMode = 'HighQualityBicubic'
$p2.DrawImage($r, 0, 30, 832, 468); $p2.DrawImage($bmp, 840, 30, 832, 468)
$f = New-Object System.Drawing.Font "Segoe UI", 14, ([System.Drawing.FontStyle]::Bold)
$p2.DrawString("Board", $f, [System.Drawing.Brushes]::White, 8, 4); $p2.DrawString("Mock from matched layers", $f, [System.Drawing.Brushes]::White, 848, 4); $p2.Dispose(); $pair.Save($PairOut); $pair.Dispose()
$bl = New-Object System.Drawing.Bitmap $W, $H; $g3 = [System.Drawing.Graphics]::FromImage($bl); $g3.DrawImage($r, 0, 0, $W, $H)
$cm = New-Object System.Drawing.Imaging.ColorMatrix; $cm.Matrix33 = 0.5; $ia = New-Object System.Drawing.Imaging.ImageAttributes; $ia.SetColorMatrix($cm)
$g3.DrawImage($bmp, (New-Object System.Drawing.Rectangle 0, 0, $W, $H), 0, 0, $W, $H, [System.Drawing.GraphicsUnit]::Pixel, $ia); $g3.Dispose(); $bl.Save($BlendOut); $bl.Dispose()
$r.Dispose(); $bmp.Dispose(); "ok $Out"

