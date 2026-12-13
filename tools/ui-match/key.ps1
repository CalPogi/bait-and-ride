# Keys out a magenta (#FF00FF) background and writes trimmed transparent PNGs.
#   key.ps1 -Src sheet.png -Names a,b,c,d -OutDir dir [-Grid 2] [-Max 512]
#   -Grid 1 = one asset fills the image; -Grid 2 = 2x2 sheet, one asset per quarter (row-major).
#   -Max: longest side after trimming (0 = keep size).
#   -Regions "x,y,w,h;x,y,w,h": explicit search boxes (source px), one per name, instead of the grid.
param([string]$Src, [string[]]$Names, [string]$OutDir, [int]$Grid = 2, [int]$Max = 512, [string]$Regions = "")
if (-not ("Keyer" -as [type])) {
Add-Type -ReferencedAssemblies System.Drawing -TypeDefinition @"
using System; using System.Drawing; using System.Drawing.Imaging; using System.Runtime.InteropServices;
public static class Keyer {
  // Soft key: distance from magenta in RGB. Near magenta -> transparent, far -> opaque.
  // Also removes magenta spill from semi-transparent edge pixels.
  public static Bitmap Key(Bitmap src) {
    int w = src.Width, h = src.Height;
    var outb = new Bitmap(w, h, PixelFormat.Format32bppArgb);
    var r = new Rectangle(0,0,w,h);
    var sd = src.LockBits(r, ImageLockMode.ReadOnly, PixelFormat.Format32bppArgb);
    var od = outb.LockBits(r, ImageLockMode.WriteOnly, PixelFormat.Format32bppArgb);
    int n = w*h*4; byte[] p = new byte[n]; Marshal.Copy(sd.Scan0, p, 0, n);
    for (int i=0;i<n;i+=4) {
      int b=p[i], g=p[i+1], rr=p[i+2];
      // magenta-ness: high R and B, low G
      double m = Math.Min(rr, b) - g; // 255 for pure magenta, ~0 for neutral colours
      double a;
      if (m > 150) a = 0; else if (m < 60) a = 1; else a = (150 - m) / 90.0;
      if (a < 1 && a > 0) {
        // unmix magenta from the edge colour
        double k = 1 - a;
        rr = (int)Math.Max(0, Math.Min(255, (rr - 255*k) / Math.Max(a, 0.05)));
        b  = (int)Math.Max(0, Math.Min(255, (b  - 255*k) / Math.Max(a, 0.05)));
      }
      p[i]=(byte)b; p[i+1]=(byte)g; p[i+2]=(byte)rr; p[i+3]=(byte)(a*255);
    }
    Marshal.Copy(p, 0, od.Scan0, n);
    src.UnlockBits(sd); outb.UnlockBits(od);
    return outb;
  }
  // Bounding box of pixels with alpha > 24 inside a region.
  public static Rectangle Bounds(Bitmap b, Rectangle reg) {
    var d = b.LockBits(new Rectangle(0,0,b.Width,b.Height), ImageLockMode.ReadOnly, PixelFormat.Format32bppArgb);
    int n=b.Width*b.Height*4; byte[] p=new byte[n]; Marshal.Copy(d.Scan0,p,0,n); b.UnlockBits(d);
    int x0=int.MaxValue,y0=int.MaxValue,x1=-1,y1=-1;
    for (int y=reg.Top;y<reg.Bottom;y++) for (int x=reg.Left;x<reg.Right;x++) {
      if (p[(y*b.Width+x)*4+3] > 24) { if(x<x0)x0=x; if(y<y0)y0=y; if(x>x1)x1=x; if(y>y1)y1=y; }
    }
    if (x1<0) return reg;
    return Rectangle.FromLTRB(x0,y0,x1+1,y1+1);
  }
}
"@
}
Add-Type -AssemblyName System.Drawing
New-Item -ItemType Directory -Force $OutDir | Out-Null
$img = [System.Drawing.Bitmap]::FromFile($Src)
$keyed = [Keyer]::Key($img)
$img.Dispose()
$cw = [int]($keyed.Width / $Grid); $ch = [int]($keyed.Height / $Grid)
for ($i = 0; $i -lt $Names.Count; $i++) {
	if ($Regions -ne "") {
		$v = $Regions.Split(";")[$i].Split(",") | ForEach-Object { [int]$_ }
		$reg = [System.Drawing.Rectangle]::Intersect((New-Object System.Drawing.Rectangle $v[0], $v[1], $v[2], $v[3]), (New-Object System.Drawing.Rectangle 0, 0, $keyed.Width, $keyed.Height))
	} else {
		$cx = ($i % $Grid) * $cw; $cy = [Math]::Floor($i / $Grid) * $ch
		$reg = New-Object System.Drawing.Rectangle $cx, $cy, $cw, $ch
	}
	$bb = [Keyer]::Bounds($keyed, $reg)
	$pad = 4
	$bb = [System.Drawing.Rectangle]::FromLTRB([Math]::Max(0, $bb.Left - $pad), [Math]::Max(0, $bb.Top - $pad), [Math]::Min($keyed.Width, $bb.Right + $pad), [Math]::Min($keyed.Height, $bb.Bottom + $pad))
	$scale = 1.0
	if ($Max -gt 0) { $scale = [Math]::Min(1.0, $Max / [Math]::Max($bb.Width, $bb.Height)) }
	$w = [int][Math]::Round($bb.Width * $scale); $h = [int][Math]::Round($bb.Height * $scale)
	$out = New-Object System.Drawing.Bitmap $w, $h, ([System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
	$g = [System.Drawing.Graphics]::FromImage($out)
	$g.InterpolationMode = "HighQualityBicubic"; $g.PixelOffsetMode = "HighQuality"; $g.CompositingMode = "SourceCopy"
	$g.DrawImage($keyed, (New-Object System.Drawing.Rectangle 0, 0, $w, $h), $bb, [System.Drawing.GraphicsUnit]::Pixel)
	$g.Dispose()
	$file = Join-Path $OutDir "$($Names[$i]).png"
	$out.Save($file, [System.Drawing.Imaging.ImageFormat]::Png); $out.Dispose()
	"$($Names[$i]) ${w}x${h}"
}
$keyed.Dispose()
