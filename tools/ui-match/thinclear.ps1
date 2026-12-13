# Clears opaque runs shorter than -MinRun measured across a beam (vertical runs when -Horizontal), then trims.
param([string]$Path, [switch]$Horizontal, [int]$MinRun = 9)
Add-Type -AssemblyName System.Drawing
if (-not ("ThinClear" -as [type])) { Add-Type -ReferencedAssemblies System.Drawing -TypeDefinition @"
using System; using System.Drawing; using System.Drawing.Imaging;
public static class ThinClear {
  public static string Run(string path, bool horizontal, int minRun) {
    Bitmap b; using (var s = new Bitmap(path)) b = new Bitmap(s); int W = b.Width, H = b.Height;
    var A = new int[W, H]; for (int y = 0; y < H; y++) for (int x = 0; x < W; x++) A[x, y] = b.GetPixel(x, y).A;
    int outer = horizontal ? W : H, inner = horizontal ? H : W;
    for (int o = 0; o < outer; o++) { int i = 0; while (i < inner) {
      int x = horizontal ? o : i, y = horizontal ? i : o;
      if (A[x, y] <= 20) { i++; continue; }
      int st = i; while (i < inner && A[horizontal ? o : i, horizontal ? i : o] > 20) i++;
      if (i - st < minRun) for (int k = st; k < i; k++) { int xx = horizontal ? o : k, yy = horizontal ? k : o; b.SetPixel(xx, yy, Color.FromArgb(0, b.GetPixel(xx, yy))); }
    } }
    int x0 = W, y0 = H, x1 = 0, y1 = 0;
    for (int y = 0; y < H; y++) for (int x = 0; x < W; x++) if (b.GetPixel(x, y).A > 20) { if (x<x0) x0=x; if (x>x1) x1=x; if (y<y0) y0=y; if (y>y1) y1=y; }
    var t = b.Clone(new Rectangle(x0, y0, x1-x0+1, y1-y0+1), PixelFormat.Format32bppArgb); b.Dispose(); t.Save(path, ImageFormat.Png);
    string r = t.Width + "x" + t.Height + " trim " + x0 + "," + y0; t.Dispose(); return r;
  }
}
"@ }
[ThinClear]::Run($Path, [bool]$Horizontal, $MinRun)
