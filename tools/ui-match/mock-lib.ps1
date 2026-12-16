# Shared drawing helpers for the page mocks (mock-shop.ps1, mock-store.ps1). Dot-source after creating $g.
Add-Type -AssemblyName System.Drawing
$pfc = New-Object System.Drawing.Text.PrivateFontCollection
$pfc.AddFontFile((Get-ChildItem "$env:LOCALAPPDATA\Roblox\Versions" -Recurse -Filter "FredokaOne-Regular.ttf" | Select-Object -First 1).FullName); $ff = $pfc.Families[0]
function Img($p) { if ($env:LAYER_LOG) { Add-Content -Path $env:LAYER_LOG -Value $p }; [System.Drawing.Image]::FromFile($p) }
function C($hex) { [System.Drawing.ColorTranslator]::FromHtml($hex) }
# Text: FredokaOne path, optional outline (pen = 0.175 em as on the HUD), centred on (cx, cy) or left-aligned.
function Text([string]$t, [float]$cx, [float]$cy, [float]$size, $fill, $stroke = $null, [float]$maxW = 0, [string]$align = "center") {
  $fmt = New-Object System.Drawing.StringFormat
  do { $p = New-Object System.Drawing.Drawing2D.GraphicsPath; $p.AddString($t, $ff, 0, $size, (New-Object System.Drawing.PointF 0,0), $fmt); $r = $p.GetBounds()
       if ($maxW -gt 0 -and $r.Width -gt $maxW) { $size *= 0.95; $p.Dispose() } else { break } } while ($true)
  $x0 = if ($align -eq "left") { $cx - $r.X } else { $cx - $r.X - $r.Width / 2 }
  # vertical: centre on the cap height of "H" at this size, so lines with descenders (g, y, p) keep a shared baseline
  $hp = New-Object System.Drawing.Drawing2D.GraphicsPath; $hp.AddString("H", $ff, 0, $size, (New-Object System.Drawing.PointF 0,0), $fmt); $hr = $hp.GetBounds(); $hp.Dispose()
  $m = New-Object System.Drawing.Drawing2D.Matrix; $m.Translate($x0, $cy - $hr.Y - $hr.Height / 2); $p.Transform($m)
  if ($stroke) { $pen = New-Object System.Drawing.Pen $stroke, ($size * 0.175); $pen.LineJoin = 'Round'; $g.DrawPath($pen, $p); $pen.Dispose() }
  $g.FillPath((New-Object System.Drawing.SolidBrush $fill), $p); $p.Dispose()
}
function TextW([string]$t, [float]$size) { $p = New-Object System.Drawing.Drawing2D.GraphicsPath; $p.AddString($t, $ff, 0, $size, (New-Object System.Drawing.PointF 0,0), (New-Object System.Drawing.StringFormat)); $w = $p.GetBounds().Width; $p.Dispose(); $w }
# Icon + gap + text centred as one unit on (cx, cy). Returns the text's centre x (for things placed under it).
function PillUnit($icon, [float]$iw, [float]$ih, [string]$t, [float]$size, $stroke, [float]$cx, [float]$cy, [float]$gap = 12) {
  $tw = TextW $t $size; $x0 = $cx - ($iw + $gap + $tw) / 2; Fit $icon ($x0 + $iw / 2) $cy $iw $ih; Text $t ($x0 + $iw + $gap) $cy $size $white $stroke 0 "left"
  return ($x0 + $iw + $gap + $tw / 2) }
# Draws an image so its opaque bounds (alpha > 128) land exactly on the target rect; transparent padding is ignored.
$script:ob = @{}
function DrawOpaque($im, [float]$x, [float]$y, [float]$w, [float]$h) {
  $key = $im.GetHashCode(); if (-not $script:ob.ContainsKey($key)) { $bm = [System.Drawing.Bitmap]$im; $x0 = $bm.Width; $y0 = $bm.Height; $x1 = -1; $y1 = -1
    for ($j = 0; $j -lt $bm.Height; $j += 1) { for ($i = 0; $i -lt $bm.Width; $i += 2) { if ($bm.GetPixel($i, $j).A -gt 128) { if ($i -lt $x0) { $x0 = $i }; if ($i -gt $x1) { $x1 = $i }; if ($j -lt $y0) { $y0 = $j }; if ($j -gt $y1) { $y1 = $j } } } }
    $script:ob[$key] = @($x0, $y0, ($x1 - $x0 + 1), ($y1 - $y0 + 1)) }
  $o = $script:ob[$key]; $g.DrawImage($im, (New-Object System.Drawing.RectangleF $x, $y, $w, $h), (New-Object System.Drawing.RectangleF $o[0], $o[1], $o[2], $o[3]), [System.Drawing.GraphicsUnit]::Pixel) }
function Draw($im, [float]$x, [float]$y, [float]$w, [float]$h) { $g.DrawImage($im, (New-Object System.Drawing.RectangleF $x, $y, $w, $h)) }
function DrawW($im, [float]$x, [float]$y, [float]$w) { Draw $im $x $y $w ($w * $im.Height / $im.Width) }
function Fit($im, [float]$cx, [float]$cy, [float]$bw, [float]$bh) { $k = [Math]::Min($bw / $im.Width, $bh / $im.Height); Draw $im ($cx - $im.Width * $k / 2) ($cy - $im.Height * $k / 2) ($im.Width * $k) ($im.Height * $k) }
# Fit by opaque bounds (ignores transparent padding), centred on cx,cy.
function FitOpaque($im, [float]$cx, [float]$cy, [float]$bw, [float]$bh) { DrawOpaque $im -1e6 -1e6 1 1; $o = $script:ob[$im.GetHashCode()]
  $k = [Math]::Min($bw / $o[2], $bh / $o[3]); DrawOpaque $im ($cx - $o[2] * $k / 2) ($cy - $o[3] * $k / 2) ($o[2] * $k) ($o[3] * $k) }
# Fish icons are stickers with a thick white rim; a silhouette must drop that rim. Clears near-white pixels that
# connect to the transparent outside (flood fill), keeping the dark outline and body.
if (-not ("SilMask1" -as [type])) { Add-Type -ReferencedAssemblies System.Drawing -TypeDefinition @"
using System; using System.Collections.Generic; using System.Drawing;
public static class SilMask1 {
  public static Bitmap Run(Bitmap src) {
    int W = src.Width, H = src.Height; var o = new Bitmap(W, H); var seen = new bool[W, H]; var q = new Queue<int>();
    Func<Color, bool> pass = c => c.A < 40 || (c.R > 200 && c.G > 200 && c.B > 200);
    for (int x = 0; x < W; x++) foreach (int y in new[]{0, H - 1}) { seen[x, y] = true; q.Enqueue(y * W + x); }
    for (int y = 0; y < H; y++) foreach (int x in new[]{0, W - 1}) { if (!seen[x, y]) { seen[x, y] = true; q.Enqueue(y * W + x); } }
    while (q.Count > 0) { int p = q.Dequeue(), x = p % W, y = p / W;
      foreach (var d in new[]{new[]{1,0}, new[]{-1,0}, new[]{0,1}, new[]{0,-1}}) { int nx = x + d[0], ny = y + d[1];
        if (nx < 0 || ny < 0 || nx >= W || ny >= H || seen[nx, ny]) continue; if (pass(src.GetPixel(nx, ny))) { seen[nx, ny] = true; q.Enqueue(ny * W + nx); } } }
    for (int y = 0; y < H; y++) for (int x = 0; x < W; x++) { var c = src.GetPixel(x, y); o.SetPixel(x, y, seen[x, y] ? Color.Transparent : c); }
    return o; } }
"@ }
# Like FitOpaque, but drawn as a flat-colour silhouette at the given alpha (uncaught fish in the Index).
function FitTinted($im, [float]$cx, [float]$cy, [float]$bw, [float]$bh, $c, [float]$alpha) { $im = [SilMask1]::Run([System.Drawing.Bitmap]$im); DrawOpaque $im -1e6 -1e6 1 1; $o = $script:ob[$im.GetHashCode()]
  $k = [Math]::Min($bw / $o[2], $bh / $o[3]); $w = $o[2] * $k; $h = $o[3] * $k
  $cm = New-Object System.Drawing.Imaging.ColorMatrix; $cm.Matrix00 = 0; $cm.Matrix11 = 0; $cm.Matrix22 = 0; $cm.Matrix33 = $alpha
  $cm.Matrix40 = $c.R / 255; $cm.Matrix41 = $c.G / 255; $cm.Matrix42 = $c.B / 255; $cm.Matrix44 = 1
  $ia = New-Object System.Drawing.Imaging.ImageAttributes; $ia.SetColorMatrix($cm)
  $g.DrawImage($im, (New-Object System.Drawing.Rectangle ([int]($cx - $w / 2)), ([int]($cy - $h / 2)), ([int]$w), ([int]$h)), $o[0], $o[1], $o[2], $o[3], [System.Drawing.GraphicsUnit]::Pixel, $ia) }
function Tinted($im, [float]$x, [float]$y, [float]$w, [float]$h, $c, [float]$alpha) {
  $cm = New-Object System.Drawing.Imaging.ColorMatrix; $cm.Matrix00 = 0; $cm.Matrix11 = 0; $cm.Matrix22 = 0; $cm.Matrix33 = $alpha
  $cm.Matrix40 = $c.R / 255; $cm.Matrix41 = $c.G / 255; $cm.Matrix42 = $c.B / 255; $cm.Matrix44 = 1
  $ia = New-Object System.Drawing.Imaging.ImageAttributes; $ia.SetColorMatrix($cm)
  $g.DrawImage($im, (New-Object System.Drawing.Rectangle ([int]$x), ([int]$y), ([int]$w), ([int]$h)), 0, 0, $im.Width, $im.Height, [System.Drawing.GraphicsUnit]::Pixel, $ia) }

# Draws a horizontal bar with fixed end caps (one source-height wide) so rivets keep their shape; only the middle stretches.
function DrawCapped($im, [float]$x, [float]$y, [float]$w, [float]$h) {
  DrawOpaque $im -1e5 -1e5 1 1; $o = $script:ob[$im.GetHashCode()]; $cs = $o[3]; $cd = $h
  $g.DrawImage($im, (New-Object System.Drawing.RectangleF $x, $y, $cd, $h), (New-Object System.Drawing.RectangleF $o[0], $o[1], $cs, $o[3]), [System.Drawing.GraphicsUnit]::Pixel)
  $g.DrawImage($im, (New-Object System.Drawing.RectangleF ($x + $cd), $y, ($w - 2 * $cd), $h), (New-Object System.Drawing.RectangleF ($o[0] + $cs), $o[1], ($o[2] - 2 * $cs), $o[3]), [System.Drawing.GraphicsUnit]::Pixel)
  $g.DrawImage($im, (New-Object System.Drawing.RectangleF ($x + $w - $cd), $y, $cd, $h), (New-Object System.Drawing.RectangleF ($o[0] + $o[2] - $cs), $o[1], $cs, $o[3]), [System.Drawing.GraphicsUnit]::Pixel) }
# Text rotated by deg around (cx, cy).
function TextRot([string]$t, [float]$cx, [float]$cy, [float]$size, $fill, $stroke, [float]$deg) {
  $st = $g.Save(); $g.TranslateTransform($cx, $cy); $g.RotateTransform($deg); Text $t 0 0 $size $fill $stroke; $g.Restore($st) }
# Word-wraps t to maxW at size; returns the lines.
function Wrap([string]$t, [float]$size, [float]$maxW) { $lines = @(); $cur = ""
  foreach ($w in $t.Split(' ')) { $try = if ($cur) { "$cur $w" } else { $w }; if ($cur -and (TextW $try $size) -gt $maxW) { $lines += $cur; $cur = $w } else { $cur = $try } }
  if ($cur) { $lines += $cur }; return ,$lines }

# Shine: the boards' golden pop-up light. A soft glow plus n rays fanning out from (cx, cy), drawn on the background
# before the pop-up. The light fades to nothing at the ellipse rx/ry; its brightest ring is at fraction $ring of the radius
# (put that on the frame edge, so the light fades out ~250 px past the frame, as on the boards).
function ShineBrush($el, [float]$cx, [float]$cy, [int]$a1, [int]$a2, [float]$ring) {
  $b = New-Object System.Drawing.Drawing2D.PathGradientBrush($el); $b.CenterPoint = New-Object System.Drawing.PointF $cx, $cy
  $cb = New-Object System.Drawing.Drawing2D.ColorBlend 3
  $cb.Colors = [System.Drawing.Color[]]@([System.Drawing.Color]::FromArgb(0, 255, 200, 60), [System.Drawing.Color]::FromArgb($a1, 255, 205, 70), [System.Drawing.Color]::FromArgb($a2, 255, 236, 150))
  $cb.Positions = [single[]]@(0, (1 - $ring), 1); $b.InterpolationColors = $cb; $b }
function Shine([float]$cx, [float]$cy, [float]$rx, [float]$ry, [float]$ring = 0.66, [int]$n = 18) {
  $el = New-Object System.Drawing.Drawing2D.GraphicsPath; $el.AddEllipse($cx - $rx, $cy - $ry, 2 * $rx, 2 * $ry)
  $g.FillPath((ShineBrush $el $cx $cy 150 200 $ring), $el)
  $wp = New-Object System.Drawing.Drawing2D.GraphicsPath; $h = [math]::PI / $n * 0.42; $far = 2 * $rx
  for ($i = 0; $i -lt $n; $i++) { $a = 2 * [math]::PI * $i / $n + 0.1
    $wp.AddPolygon([System.Drawing.PointF[]]@((New-Object System.Drawing.PointF $cx, $cy),
      (New-Object System.Drawing.PointF ($cx + $far * [math]::Cos($a - $h)), ($cy + $far * [math]::Sin($a - $h))),
      (New-Object System.Drawing.PointF ($cx + $far * [math]::Cos($a + $h)), ($cy + $far * [math]::Sin($a + $h))))) }
  $st = $g.Save(); $g.SetClip($wp); $g.FillPath((ShineBrush $el $cx $cy 170 235 $ring), $el); $g.Restore($st) }
# Glint: the boards' painted sparkle (cl-spark, w wide) with a soft warm halo behind it.
function Glint([float]$cx, [float]$cy, [float]$w) {
  $r = $w * 0.85; $el = New-Object System.Drawing.Drawing2D.GraphicsPath; $el.AddEllipse($cx - $r, $cy - $r, 2 * $r, 2 * $r)
  $b = New-Object System.Drawing.Drawing2D.PathGradientBrush($el); $b.CenterColor = [System.Drawing.Color]::FromArgb(150, 255, 245, 200)
  $b.SurroundColors = [System.Drawing.Color[]]@([System.Drawing.Color]::FromArgb(0, 255, 230, 150)); $g.FillPath($b, $el)
  $s = Img "$PSScriptRoot\..\..\assets\art\ui\layers\cl-spark.png"; $sh = $w * $s.Height / $s.Width
  $g.DrawImage($s, (New-Object System.Drawing.RectangleF -ArgumentList ([single]($cx - $w / 2)), ([single]($cy - $sh / 2)), ([single]$w), ([single]$sh))) }
