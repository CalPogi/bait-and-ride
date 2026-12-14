# Assembles the Claim ("Your Plot") pop-up from the matched cl-* layers at the board's pixel size (1672x941).
# Content follows game/src/client/Screens/Claim.luau: title sign "Your Plot", "This island is free!", subtitle, three perk
# cards (Aquarium / Private dock / Idle coins) and a "Claim plot" button. Writes the mock, a pair with the board and a blend.
#   mock-claim.ps1            (writes to assets/art/ui/layers/_mock-claim*.png)
param([string]$Out, [string]$PairOut, [string]$BlendOut)
Add-Type -AssemblyName System.Drawing
$root = Resolve-Path "$PSScriptRoot\..\.."
$L = "$root\assets\art\ui\layers"; $ref = "$root\Brain\_attachments\page-ref-claim.png"
if (-not $Out) { $Out = "$L\_mock-claim.png" }; if (-not $PairOut) { $PairOut = "$L\_mock-claim-vs-board.png" }; if (-not $BlendOut) { $BlendOut = "$L\_mock-claim-blend.png" }
. "$PSScriptRoot\mock-lib.ps1"
$W = 1672; $H = 941
$bmp = New-Object System.Drawing.Bitmap $W, $H; $g = [System.Drawing.Graphics]::FromImage($bmp)
$g.SmoothingMode = 'AntiAlias'; $g.InterpolationMode = 'HighQualityBicubic'; $g.PixelOffsetMode = 'HighQuality'
$bgb = New-Object System.Drawing.Drawing2D.LinearGradientBrush((New-Object System.Drawing.Point 0,0), (New-Object System.Drawing.Point 0,$H), (C "#4696c8"), (C "#195f8c"))
$g.FillRectangle($bgb, 0, 0, $W, $H)
$white = [System.Drawing.Color]::White; $ink = C "#2a140a"; $brown = C "#4a2110"
function Lyr($n) { Img "$L\$n.png" }
function IconH($img, $cx, $cy, $h, $maxW) { $w = $h * $img.Width / $img.Height; if ($w -gt $maxW) { $h = $h * $maxW / $w; $w = $maxW }; FitOpaque $img $cx $cy $w $h }
function RowSize($texts, $size, $maxW) { foreach ($t in $texts) { $w = TextW $t $size; if ($w -gt $maxW) { $size = $size * $maxW / $w } }; [math]::Floor($size) }

# --- Frame (cl-frame, drawn at the board's frame bounds 310,147 1044x721; board rim outer x 315..1351 at y 500).
# Measured on the layer (1449x994, scale 0.7205 x / 0.7253 y): inner plank area x 73..1371 -> board x 363..1298,
# y 88..923 -> board y 211..816. Hanging sign bottom is at y 238, so content runs y 250..804 inside that.
# One padding 14 inside the frame (cards x 377.5..1283.5), one gap 12 between blocks.
$fcx = 830.5
function Spark($cx, $cy, $w) { $s = Lyr "cl-spark"; Draw $s ($cx - $w / 2) ($cy - $w * $s.Height / $s.Width / 2) $w ($w * $s.Height / $s.Width) }
Spark 457 140 46; Spark 1208 148 50; Spark 292 445 54; Spark 1385 432 66
DrawOpaque (Lyr "cl-frame") 310 147 1044 721
Draw (Lyr "close-button") 1228 107 148 144

# --- hanging title sign (ropes to the top edge), palm island, title + wave
DrawOpaque (Lyr "cl-sign") 499 0 666 238
IconH (Lyr "cl-palm") 659 158 164 200
Text "Your Plot" 920 143 70 $white $brown 322
Draw (Lyr "title-wave") 782 188 276 28

# --- heading and sub plank. Stack (y): title 250..316, sub 328..388, cards 400..662, button 674..800.
Text "This island is free!" $fcx 283 84 $white $brown 676
DrawOpaque (Lyr "cl-splash-l") 403 267 66 66
DrawOpaque (Lyr "cl-splash-r") 1212 267 66 66
DrawCapped (Lyr "cl-sub") ($fcx - 411) 328 822 60
Text "Claim it for your own aquarium house and dock." $fcx 360 30 $ink $null 700

# --- perk cards 294x262, 12 apart. Measured on cl-card (426x393): plaque face y 290..359 (centre 324.5 of 389),
# plaque face x between the rivets ~65..361 of 425; labels run nearly rivet to rivet like the board (maxW 196). Icons at one
# height (IconH 178) filling the zone above the plaque, as big as the board's.
$perks = @(@("cl-bowl", "Aquarium"), @("cl-dock", "Private dock"), @("cl-bag", "Idle coins"))
$ps = RowSize ($perks | ForEach-Object { $_[1] }) 36 196
for ($i = 0; $i -lt 3; $i++) { $q = $perks[$i]; $cx0 = $fcx - 453 + $i * 306; $cy0 = 400
  DrawOpaque (Lyr "cl-card") $cx0 $cy0 294 262
  IconH (Lyr $q[0]) ($cx0 + 147) ($cy0 + 96) 178 270
  Text $q[1] ($cx0 + 0.5 * 294) ($cy0 + 0.834 * 262 + 2) $ps $ink $null 0 }

# --- claim button 680x126 (icon + text as one unit, centred between the rivets)
DrawCapped (Lyr "cl-btn") ($fcx - 340) 674 680 126
$mp = Lyr "cl-map"; $null = PillUnit $mp (112 * $mp.Width / $mp.Height) 112 "Claim plot" 66 (C "#4b1d0c") $fcx 737 12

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
