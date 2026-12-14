# Assembles the Leaderboards page from the matched layers at the board's pixel size (1672x941), following
# client/Screens/Leaderboards.luau: three top-10 boards, gold/silver/bronze medals, your row in green, values in the
# game's formats (Format.weight: whole kg from 100 up; "R$ " .. commas; Format.short .. "/s"). Names are the board's.
# The game shows real Roblox headshots; the mock uses painted heads as stand-ins.
#   mock-leaderboards.ps1       (writes to assets/art/ui/layers/_mock-leaderboards*.png)
param([string]$Out, [string]$PairOut, [string]$BlendOut)
Add-Type -AssemblyName System.Drawing
$root = Resolve-Path "$PSScriptRoot\..\.."
$L = "$root\assets\art\ui\layers"; $ref = "$root\Brain\_attachments\page-ref-leaderboards.png"
if (-not $Out) { $Out = "$L\_mock-leaderboards.png" }; if (-not $PairOut) { $PairOut = "$L\_mock-leaderboards-vs-board.png" }; if (-not $BlendOut) { $BlendOut = "$L\_mock-leaderboards-blend.png" }
. "$PSScriptRoot\mock-lib.ps1"
$W = 1672; $H = 941
$bmp = New-Object System.Drawing.Bitmap $W, $H; $g = [System.Drawing.Graphics]::FromImage($bmp)
$g.SmoothingMode = 'AntiAlias'; $g.InterpolationMode = 'HighQualityBicubic'; $g.PixelOffsetMode = 'HighQuality'
$bgb = New-Object System.Drawing.Drawing2D.LinearGradientBrush((New-Object System.Drawing.Point 0,0), (New-Object System.Drawing.Point 0,$H), (C "#4696c8"), (C "#195f8c"))
$g.FillRectangle($bgb, 0, 0, $W, $H)
$white = [System.Drawing.Color]::White; $ink = C "#2a211c"; $brown = C "#3e2818"
function Lyr($n) { Img "$L\$n.png" }
function IconH($img, $cx, $cy, $h, $maxW) { $w = $h * $img.Width / $img.Height; if ($w -gt $maxW) { $h = $h * $maxW / $w; $w = $maxW }; FitOpaque $img $cx $cy $w $h }
function RowSize($texts, $size, $maxW) { foreach ($t in $texts) { $w = TextW $t $size; if ($w -gt $maxW) { $size = $size * $maxW / $w } }; [math]::Floor($size) }

# --- panel, title, close (same bounds as the other pages)
DrawOpaque (Lyr "shop-panel") 118 95 1432 818
Draw (Lyr "title-sign") (834 - 254.5) 3 509 170
$tcx = PillUnit (Lyr "lb-trophy") 80 71 "Leaderboards" 58 $brown 834 96 12
Draw (Lyr "title-wave") ($tcx - 80) 126 160 24
Fit (Lyr "close-button") 1494 128 128 128

# Layout: inside the panel with a 16 px margin: x 193..1472, down to 851. The title sign hangs to y 173, so the page
# starts 12 below it: note plank 185..233 | 12 gap | three columns 417 wide, 14 apart: header plank 245..323 over the
# list box 305..851, low enough to cover the box's ~18 px top frame. Rows: 331..833, ten of 50.2.
DrawCapped (Lyr "lb-note") 439 185 790 48
Text "Top 100 across all servers, updates every 2 minutes." 834 209 25 $ink $null 700

$boards = @(
  @{ head = "lb-head-gold"; icon = "lb-trophy"; title = "Heaviest Catch"; stroke = "#7a4a00"; heads = @(0, 1, 2, 3, 4, 5, 6, 7, 8, 9)
     rows = @(@("SeaHunterX", "812 kg"), @("AquaDane", "798 kg"), @("TideMaster", "756 kg"), @("ReelKing", "722 kg"), @("Marinette", "701 kg"), @("CoralBoi", "688 kg"), @("You", "672 kg"), @("FishNami", "667 kg"), @("AbyssRay", "651 kg"), @("BaitLord", "648 kg")) },
  @{ head = "lb-head-pink"; icon = "lb-crown"; title = "Robux Spent"; stroke = "#8a1f4f"; heads = @("vip", 5, 0, 9, 7, 2, 6, 4, 3, 8)
     rows = @(@("VIPAster", "R$ 45,200"), @("LuxeFishing", "R$ 39,800"), @("OceanTycoon", "R$ 36,100"), @("AquaWhale", "R$ 31,000"), @("GachaReel", "R$ 28,400"), @("TidalVIP", "R$ 27,900"), @("You", "R$ 26,500"), @("PearlSpend", "R$ 24,800"), @("CoralRich", "R$ 22,600"), @("WhaleCart", "R$ 20,400")) },
  @{ head = "lb-head-teal"; icon = "lb-bowl"; title = "Richest Tank"; stroke = "#0b4a52"; heads = @("vip", 1, 3, 0, 4, 5, 6, 9, 2, 7)
     rows = @(@("TankEmperor", "2.1M/s"), @("AquaPalace", "1.9M/s"), @("ReefEstate", "1.7M/s"), @("GlassOcean", "1.6M/s"), @("CoralManor", "1.5M/s"), @("Marinarium", "1.4M/s"), @("You", "1.3M/s"), @("SeaGallery", "1.2M/s"), @("FishCollector", "1.1M/s"), @("AquaVault", "1M/s")) })
# one size for all names and one for all values, across the three boards
# name space: from x+126 to the pill (x+269) less an 8 px gap = 135
$nameSize = RowSize ($boards | ForEach-Object { $_.rows | Where-Object { $_[0] -ne "You" } | ForEach-Object { $_[0] } }) 24 135
$valSize = RowSize ($boards | ForEach-Object { $_.rows | ForEach-Object { $_[1] } }) 22 84
$titleSize = RowSize ($boards | ForEach-Object { $_.title }) 34 250
$div = New-Object System.Drawing.Pen ((C "#e2cfa8")), 2

for ($b = 0; $b -lt 3; $b++) { $d = $boards[$b]; $bx = 193 + $b * 431
  DrawOpaque (Lyr "lb-box") $bx 305 417 546
  # header: icon + title centred as one block on the plank
  DrawOpaque (Lyr $d.head) $bx 245 417 78
  $ic = Lyr $d.icon; $iw = 56 * $ic.Width / $ic.Height; $tw = TextW $d.title $titleSize; $x0 = $bx + 208.5 - ($iw + 10 + $tw) / 2
  FitOpaque $ic ($x0 + $iw / 2) 287 $iw 56; Text $d.title ($x0 + $iw + 10) 288 $titleSize $white (C $d.stroke) 0 "left"
  # medal 48 (to x+70) | 6 gap | head 42 (x+76..x+120) | 6 gap | name | 8 gap | value pill 96x34 (to x+365) |
  # 6 gap | scrollbar 26 (x+371..x+397), same proportions as the Index scrollbar. Top 100: the list scrolls, the thumb is 10/100 of the track.
  for ($r = 0; $r -lt 10; $r++) { $q = $d.rows[$r]; $cy = 331 + ($r + 0.5) * 50.2; $me = ($q[0] -eq "You")
    if ($me) { DrawCapped (Lyr "lb-row-you") ($bx + 20) ($cy - 24) 347 48 }
    elseif ($r -lt 9 -and $d.rows[$r + 1][0] -ne "You") { $g.DrawLine($div, $bx + 70, $cy + 25.1, $bx + 365, $cy + 25.1) }
    $mx = $bx + 46
    if ($r -lt 3) { $m = Lyr "lb-medal-$($r + 1)"; $mh = 50; $mw = $mh * $m.Width / $m.Height; FitOpaque $m $mx ($cy - $mh * 0.446 + $mh / 2) $mw $mh
      Text "$($r + 1)" $mx $cy 25 $white $brown }
    else { FitOpaque (Lyr "lb-medal-n") $mx $cy 42 42; Text "$($r + 1)" $mx ($cy + 1) $(if ($r -eq 9) { 20 } else { 23 }) $ink $null }
    $hd = $d.heads[$r]; IconH (Lyr "lb-head-$hd") ($bx + 98) $cy 42 44
    if ($me) { Text "You" ($bx + 126) $cy 28 $white (C "#2f6a12") 0 "left" } else { Text $q[0] ($bx + 126) $cy $nameSize $ink $null 0 "left" }
    DrawCapped (Lyr $(if ($me) { "lb-pill-you" } else { "lb-pill" })) ($bx + 269) ($cy - 17) 96 34
    Text $q[1] ($bx + 317) $cy $valSize $ink $null 0 } }
# scrollbars: track over the ten rows, thumb at the top (10 of 100 rows shown)
for ($b = 0; $b -lt 3; $b++) { $sx = 193 + $b * 431 + 371; DrawOpaque (Lyr "scroll-track") $sx 333 26 498; DrawOpaque (Lyr "scroll-thumb") ($sx + 4.5) 360 17 60 }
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
