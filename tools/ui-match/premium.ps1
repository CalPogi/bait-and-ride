# Premium treatment for top-rarity sticker icons: gold sticker border, tier-coloured aura, sparkles.
#   premium.ps1 -Src in.png -Out out.png -Tier Mythic|Divine|Secret
param([string]$Src, [string]$Out, [string]$Tier = "Mythic", [int]$Pad = 34)
if (-not ("Premium" -as [type])) {
Add-Type -ReferencedAssemblies System.Drawing -TypeDefinition @"
using System; using System.Drawing; using System.Drawing.Imaging; using System.Runtime.InteropServices;
public static class Premium {
  static float[] Chamfer(bool[] seed, int w, int h) {
    // distance (px) to nearest seed pixel, 3-4 chamfer
    float INF = 1e9f; var d = new float[w*h];
    for (int i=0;i<w*h;i++) d[i] = seed[i] ? 0 : INF;
    for (int y=0;y<h;y++) for (int x=0;x<w;x++) { int i=y*w+x; float v=d[i];
      if (x>0) v=Math.Min(v,d[i-1]+1); if (y>0) { v=Math.Min(v,d[i-w]+1); if (x>0) v=Math.Min(v,d[i-w-1]+1.414f); if (x<w-1) v=Math.Min(v,d[i-w+1]+1.414f); } d[i]=v; }
    for (int y=h-1;y>=0;y--) for (int x=w-1;x>=0;x--) { int i=y*w+x; float v=d[i];
      if (x<w-1) v=Math.Min(v,d[i+1]+1); if (y<h-1) { v=Math.Min(v,d[i+w]+1); if (x<w-1) v=Math.Min(v,d[i+w+1]+1.414f); if (x>0) v=Math.Min(v,d[i+w-1]+1.414f); } d[i]=v; }
    return d;
  }
  public static Bitmap Make(Bitmap src0, int pad, int ar, int ag, int ab, int ar2, int ag2, int ab2) {
    int w = src0.Width + pad*2, h = src0.Height + pad*2;
    var src = new Bitmap(w, h, PixelFormat.Format32bppArgb);
    using (var g = Graphics.FromImage(src)) { g.Clear(Color.Transparent); g.DrawImage(src0, pad, pad, src0.Width, src0.Height); }
    var rect = new Rectangle(0,0,w,h);
    var sd = src.LockBits(rect, ImageLockMode.ReadOnly, PixelFormat.Format32bppArgb);
    byte[] p = new byte[w*h*4]; Marshal.Copy(sd.Scan0, p, 0, p.Length); src.UnlockBits(sd);
    var inside = new bool[w*h]; var outside = new bool[w*h];
    int minY=h, maxY=0;
    for (int i=0;i<w*h;i++) { bool a = p[i*4+3] > 127; inside[i]=a; outside[i]=!a; if (a) { int y=i/w; if (y<minY) minY=y; if (y>maxY) maxY=y; } }
    var dIn = Chamfer(outside, w, h);   // for inside pixels: distance to the edge
    var dOut = Chamfer(inside, w, h);   // for outside pixels: distance to the shape
    float R = pad - 4;
    byte[] o = new byte[w*h*4];
    for (int y=0;y<h;y++) for (int x=0;x<w;x++) {
      int i=y*w+x, k=i*4;
      // aura layer (premultiplied-ish compositing below the sticker)
      float auraA = 0; float t = (float)(y - minY) / Math.Max(1, maxY - minY); t = Math.Max(0, Math.Min(1, t));
      float cr = ar + (ar2-ar)*t, cg = ag + (ag2-ag)*t, cb = ab + (ab2-ab)*t;
      if (!inside[i] || p[k+3] < 255) { float d = dOut[i]; if (d <= R) { float f = 1 - d / R; auraA = (float)Math.Pow(f, 1.7) * 0.95f; } }
      // sticker pixel, with the white border turned gold
      float sb=p[k], sg=p[k+1], sr=p[k+2], sa=p[k+3]/255f;
      if (sa > 0) {
        float di = dIn[i];
        float mn = Math.Min(sr, Math.Min(sg, sb)), mx = Math.Max(sr, Math.Max(sg, sb));
        bool whiteish = mn > 185 && (mx - mn) < 55;
        if (di <= 22 && whiteish) {
          // gold gradient: light at top, deep at bottom, plus a bright inner bevel line
          float gr = 255 + (236-255)*t, gg = 232 + (150-232)*t, gb = 120 + (20-120)*t;
          float bevel = di > 4 && di < 7 ? 0.45f : 0f;
          gr += (255-gr)*bevel; gg += (250-gg)*bevel; gb += (215-gb)*bevel;
          if (di <= 2.2f) { gr = 168; gg = 98; gb = 18; } // thin amber outer edge
          float keep = (mn - 185) / 70f; keep = Math.Max(0, Math.Min(1, keep));
          sr = sr + (gr - sr) * keep; sg = sg + (gg - sg) * keep; sb = sb + (gb - sb) * keep;
        }
      }
      // composite sticker over aura
      float oa = sa + auraA * (1 - sa);
      float or_ = 0, og = 0, ob = 0;
      if (oa > 0) { or_ = (sr*sa + cr*auraA*(1-sa)) / oa; og = (sg*sa + cg*auraA*(1-sa)) / oa; ob = (sb*sa + cb*auraA*(1-sa)) / oa; }
      o[k] = (byte)Math.Max(0,Math.Min(255,ob)); o[k+1]=(byte)Math.Max(0,Math.Min(255,og)); o[k+2]=(byte)Math.Max(0,Math.Min(255,or_)); o[k+3]=(byte)Math.Max(0,Math.Min(255,oa*255));
    }
    var outb = new Bitmap(w, h, PixelFormat.Format32bppArgb);
    var od = outb.LockBits(rect, ImageLockMode.WriteOnly, PixelFormat.Format32bppArgb);
    Marshal.Copy(o, 0, od.Scan0, o.Length); outb.UnlockBits(od); src.Dispose();
    return outb;
  }
}
"@
}
Add-Type -AssemblyName System.Drawing
$tiers = @{
	Mythic = @(255, 120, 190, 255, 196, 70)   # hot pink fading to gold
	Divine = @(150, 240, 255, 255, 236, 150)  # cyan fading to pale gold
	Secret = @(170, 90, 255, 70, 40, 140)     # violet fading to deep indigo
}
$c = $tiers[$Tier]
$img = [System.Drawing.Bitmap]::FromFile($Src)
$res = [Premium]::Make($img, $Pad, $c[0], $c[1], $c[2], $c[3], $c[4], $c[5])
$img.Dispose()
# sparkles: four-point stars in the aura margin
$g = [System.Drawing.Graphics]::FromImage($res); $g.SmoothingMode = "AntiAlias"
function Add-Spark($cx, $cy, $r) {
	$pts = New-Object System.Drawing.PointF[] 8
	for ($i = 0; $i -lt 8; $i++) { $a = [math]::PI / 4 * $i - [math]::PI / 2; $rr = if ($i % 2 -eq 0) { $r } else { $r * 0.28 }; $pts[$i] = New-Object System.Drawing.PointF ($cx + [math]::Cos($a) * $rr), ($cy + [math]::Sin($a) * $rr) }
	$pen = New-Object System.Drawing.Pen ([System.Drawing.Color]::FromArgb(255, 176, 104, 20)), ([math]::Max(2, $r * 0.16))
	$pen.LineJoin = "Round"
	$g.DrawPolygon($pen, $pts)
	$g.FillPolygon((New-Object System.Drawing.SolidBrush ([System.Drawing.Color]::FromArgb(255, 255, 236, 140))), $pts)
	$inner = @($pts | ForEach-Object { New-Object System.Drawing.PointF ($cx + ($_.X - $cx) * 0.5), ($cy + ($_.Y - $cy) * 0.5) })
	$g.FillPolygon([System.Drawing.Brushes]::White, [System.Drawing.PointF[]]$inner)
}
$W = $res.Width; $H = $res.Height; $s = [math]::Min($W, $H)
Add-Spark ($W * 0.10) ($H * 0.14) ($s * 0.085)
Add-Spark ($W * 0.90) ($H * 0.80) ($s * 0.07)
Add-Spark ($W * 0.88) ($H * 0.10) ($s * 0.045)
Add-Spark ($W * 0.08) ($H * 0.86) ($s * 0.04)
$g.Dispose()
# fit back to 512 max
$sc = [math]::Min(1.0, 512 / [math]::Max($W, $H)); $w2 = [int]($W * $sc); $h2 = [int]($H * $sc)
$fin = New-Object System.Drawing.Bitmap $w2, $h2, ([System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
$g2 = [System.Drawing.Graphics]::FromImage($fin); $g2.InterpolationMode = "HighQualityBicubic"; $g2.CompositingMode = "SourceCopy"; $g2.DrawImage($res, 0, 0, $w2, $h2); $g2.Dispose(); $res.Dispose()
$fin.Save($Out, [System.Drawing.Imaging.ImageFormat]::Png); $fin.Dispose()
"$Out ${w2}x${h2}"
