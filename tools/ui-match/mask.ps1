# Applies a rounded-rectangle alpha mask (anti-aliased) to a PNG, inset by -Inset px.
param([string]$Src, [string]$Out, [double]$Radius = 12, [double]$Inset = 0)
Add-Type -AssemblyName System.Drawing
if (-not ("RRMask" -as [type])) {
Add-Type -ReferencedAssemblies System.Drawing -TypeDefinition @"
using System; using System.Drawing; using System.Drawing.Imaging;
public static class RRMask {
  public static void Run(string src, string dst, double r, double inset) {
    var a = new Bitmap(src); int W = a.Width, H = a.Height;
    var o = new Bitmap(W, H, PixelFormat.Format32bppArgb);
    double x0 = inset, y0 = inset, x1 = W - inset, y1 = H - inset;
    for (int y = 0; y < H; y++) for (int x = 0; x < W; x++) {
      double px = x + 0.5, py = y + 0.5;
      double cx = Math.Max(x0 + r, Math.Min(x1 - r, px)), cy = Math.Max(y0 + r, Math.Min(y1 - r, py));
      double d = Math.Sqrt((px-cx)*(px-cx) + (py-cy)*(py-cy)) - r; // >0 outside
      double cov = Math.Max(0, Math.Min(1, 0.5 - d));
      Color c = a.GetPixel(x, y);
      o.SetPixel(x, y, Color.FromArgb((int)(c.A * cov), c.R, c.G, c.B));
    }
    a.Dispose(); o.Save(dst, ImageFormat.Png); o.Dispose();
  }
}
"@
}
[RRMask]::Run($Src, $Out, $Radius, $Inset)
$Out
