# Assembles the "New species!" Reveal pop-up from the matched rv-* layers at the board's pixel size (1672x941), using the
# game's reveal data (client/Screens/Reveal.luau, shared/Util/Format.luau) and FredokaOne. Sample catch: Clownfish, COMMON,
# Reef, 0.42 kg, sells 40K, no mutation, size Huge, new species. Writes the mock, a pair with the board and a 50/50 blend.
#   mock-reveal.ps1            (writes to assets/art/ui/layers/_mock-reveal*.png)
param([string]$Out, [string]$PairOut, [string]$BlendOut)
Add-Type -AssemblyName System.Drawing
$root = Resolve-Path "$PSScriptRoot\..\.."
$L = "$root\assets\art\ui\layers"; $ref = "$root\Brain\_attachments\page-ref-reveal.png"
if (-not $Out) { $Out = "$L\_mock-reveal.png" }; if (-not $PairOut) { $PairOut = "$L\_mock-reveal-vs-board.png" }; if (-not $BlendOut) { $BlendOut = "$L\_mock-reveal-blend.png" }
. "$PSScriptRoot\mock-lib.ps1"
$W = 1672; $H = 941
$bmp = New-Object System.Drawing.Bitmap $W, $H; $g = [System.Drawing.Graphics]::FromImage($bmp)
$g.SmoothingMode = 'AntiAlias'; $g.InterpolationMode = 'HighQualityBicubic'; $g.PixelOffsetMode = 'HighQuality'
$bgb = New-Object System.Drawing.Drawing2D.LinearGradientBrush((New-Object System.Drawing.Point 0,0), (New-Object System.Drawing.Point 0,$H), (C "#4696c8"), (C "#195f8c"))
$g.FillRectangle($bgb, 0, 0, $W, $H)
# board's golden light behind the pop-up (centre of the frame; brightest ring near the frame edge) and its five sparkles
Shine 835 470 830 508
$white = [System.Drawing.Color]::White; $ink = C "#1c1410"; $brown = C "#3e2818"; $dot = [char]0xB7
function Lyr($n) { Img "$L\$n.png" }
function IconH($img, $cx, $cy, $h, $maxW) { $w = $h * $img.Width / $img.Height; if ($w -gt $maxW) { $h = $h * $maxW / $w; $w = $maxW }; FitOpaque $img $cx $cy $w $h }
function RowSize($texts, $size, $maxW) { foreach ($t in $texts) { $w = TextW $t $size; if ($w -gt $maxW) { $size = $size * $maxW / $w } }; [math]::Floor($size) }
function RectF($x, $y, $w, $h) { New-Object System.Drawing.RectangleF -ArgumentList ([single]$x), ([single]$y), ([single]$w), ([single]$h) }
# run a block with everything rotated by deg around (cx, cy)
function Rot([float]$cx, [float]$cy, [float]$deg, [scriptblock]$blk) { $st = $g.Save(); $g.TranslateTransform($cx, $cy); $g.RotateTransform($deg); $g.TranslateTransform(-$cx, -$cy); & $blk; $g.Restore($st) }

# --- sample catch (args = { item, value, isNew, isBest }); game: title "New species!" when isNew, else RARITY + "!"
$species = "Clownfish"; $rarity = "COMMON"; $zone = "Reef"; $sizeId = "Huge"; $isNew = $true
$weight = "0.42 kg"; $sells = "40K"; $mutation = "None"   # Format.weight(0.42), Format.short(40000), item.mutation or "None"
$title = if ($isNew) { "New species!" } else { "$rarity!" }

# --- frame. Layer 1526x937, measured: outer ring ~ 70 px, inner wood x 73..1451, y 74..871 (layer px).
# Drawn at the board's bounds x 288..1381, y 178..849 (scale 0.716): inner wood x 340..1327, y 231..803. Pad 14 -> content x 354..1313.
DrawOpaque (Lyr "rv-frame") 288 178 1093 671
Glint 465 135 40; Glint 1210 125 40; Glint 262 448 52; Glint 1412 393 34; Glint 1420 515 54
# --- hanging sign (ropes run off the top): board bounds x 532..1148, y 0..273; face text centred at x 835, wave under it
DrawOpaque (Lyr "rv-sign") 532 0 616 273
Text $title 836 191 66 $white $brown 520
Draw (Lyr "title-wave") 668 222 340 36
Fit (Lyr "close-button") 1334 209 154 154

# --- photo card (left). Layer 555x522, drawn at board bounds x 356..783, y 260..672 (tilt ~ -2.4 deg, as the board).
# Hole (picture window) measured in layer px: x 57..485, y 57..365 -> board x 400..729, y 305..548; water is drawn behind it.
$cxp = 565; $cyp = 427
Rot $cxp $cyp -2.6 { $wt = Lyr "rv-water"; Draw $wt ($cxp - 185) ($cyp - 140) 370 280
  $fish = [SilMask1]::Run([System.Drawing.Bitmap](Img "$root\assets\art\icons\clownfish.png")); FitOpaque $fish 568 432 215 190 }
DrawOpaque (Lyr "rv-card") 356 260 427 412
# tags (rotated as in the game: HUGE -8, NEW +8), blank layers + text
DrawOpaque (Lyr "rv-huge") 379 263 175 102
TextRot "HUGE" 466 313 44 $white $brown -10
if ($isNew) { DrawOpaque (Lyr "rv-new") 601 283 142 77; TextRot "NEW" 672 313 40 $white (C "#6b1410") 8 }
# name + rarity/zone on the cream strip, tilted with the card
Rot 569 466 -2.6 { Text $species 569 581 46 $ink $null 230
  $pen = New-Object System.Drawing.Pen (C "#7a6a58"), 2; $g.DrawLine($pen, 484, 610, 654, 610)
  Text "$rarity  $dot  $zone" 569 633 25 $ink $null 215 }

# --- facts (right): brown label plank + cream value plaque, 3 rows. Board rows 258..261 wide, ~78 tall, pitch 100;
# first row at y 316 as on the board. Labels start at x 887 like the board and run to 8 px before the plaque (158 wide).
# Plank face text sits a little below the geometric centre.
$px = 797; $pw = 262; $vx = 1055; $vw = 259; $rh = 78; $top = 316
$rows = @(@("rv-ico-scale", "WEIGH-IN", $weight, $null), @("rv-ico-stack", "SELLS FOR", $sells, "rv-ico-coin"), @("rv-ico-dna", "MUTATION", $mutation, $null))
$ls = RowSize ($rows | ForEach-Object { $_[1] }) 34 158
$vs = RowSize ($rows | ForEach-Object { $_[2] }) 50 165
for ($i = 0; $i -lt 3; $i++) { $q = $rows[$i]; $ry = $top + $i * 100; $rc = $ry + $rh / 2 + 2
  DrawOpaque (Lyr "rv-plank") $px $ry $pw $rh
  DrawOpaque (Lyr "rv-plaque") $vx $ry $vw $rh
  IconH (Lyr $q[0]) ($px + 58) ($ry + $rh / 2) 54 62
  Text $q[1] ($px + 90) $rc $ls $white $brown 0 "left"
  $vc = $vx + $vw / 2
  if ($q[3]) { $ci = Lyr $q[3]; $iw = 56 * $ci.Width / $ci.Height; $tw = TextW $q[2] $vs; $x0 = $vc - ($iw + 12 + $tw) / 2; IconH $ci ($x0 + $iw / 2) ($ry + $rh / 2) 56 70; Text $q[2] ($x0 + $iw + 12) $rc $vs (C "#4fd23a") (C "#14451a") 0 "left" }
  else { Text $q[2] $vc $rc $vs $ink $null 200 } }
# --- buttons across the foot: board x 392..680 / 705..982 / 1008..1288, y 683..778 (95 tall)
$bs = 52
$btns = @(@("rv-btn-orange", "Place", 392, 288, "#7a2f00"), @("rv-btn-green", "Sell", 705, 277, "#14451a"), @("rv-btn-cream", "Keep", 1008, 280, "#4a2c14"))
foreach ($b in $btns) { DrawCapped (Lyr $b[0]) $b[2] 685 $b[3] 95; Text $b[1] ($b[2] + $b[3] / 2) 735 $bs $white (C $b[4]) 0 }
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