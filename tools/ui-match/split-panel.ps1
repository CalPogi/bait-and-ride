# Splits a generated panel (magenta bg) into a BORDER layer (beams + ropes, transparent middle) and
# a WOOD layer (plank interior only). The inner edge is found per row/column by scanning from just
# inside the frame outwards to the frame's dark outline.
param([string]$Src, [string]$Border, [string]$Wood, [int]$InL = 140, [int]$InT = 150, [int]$InR = 140, [int]$InB = 150, [int]$Dark = 105)
Add-Type -AssemblyName System.Drawing
if (-not ("PanelSplit" -as [type])) {
Add-Type -ReferencedAssemblies System.Drawing -TypeDefinition @"
using System; using System.Drawing; using System.Drawing.Imaging;
public static class PanelSplit {
  static double Lum(Color c) { return 0.3*c.R + 0.59*c.G + 0.11*c.B; }
  static bool Mag(Color c) { return Math.Min(c.R, c.B) - c.G > 150; }
  public static string Run(string src, string border, string wood, int inL, int inT, int inR, int inB, int dark) {
    var b = new Bitmap(src); int W = b.Width, H = b.Height;
    var L = new int[H]; var R = new int[H]; var T = new int[W]; var B = new int[W];
    for (int y = 0; y < H; y++) {
      L[y] = inL - 40; for (int x = inL; x > 0; x--) if (Lum(b.GetPixel(x, y)) < dark) { L[y] = x + 1; break; }
      R[y] = W - inR + 40; for (int x = W - inR; x < W - 1; x++) if (Lum(b.GetPixel(x, y)) < dark) { R[y] = x - 1; break; }
    }
    for (int x = 0; x < W; x++) {
      T[x] = inT - 40; for (int y = inT; y > 0; y--) if (Lum(b.GetPixel(x, y)) < dark) { T[x] = y + 1; break; }
      B[x] = H - inB + 40; for (int y = H - inB; y < H - 1; y++) if (Lum(b.GetPixel(x, y)) < dark) { B[x] = y - 1; break; }
    }
    var ob = new Bitmap(W, H, PixelFormat.Format32bppArgb);
    for (int y = 0; y < H; y++) for (int x = 0; x < W; x++) {
      Color c = b.GetPixel(x, y);
      bool inside = x >= L[y] && x <= R[y] && y >= T[x] && y <= B[x];
      int a = Mag(c) ? 0 : (inside ? 0 : 255);
      ob.SetPixel(x, y, Color.FromArgb(a, c.R, c.G, c.B));
    }
    // wood: the interior box, a little larger than the opening so it tucks under the border
    int x0 = 0, x1 = 0, y0 = 0, y1 = 0; int n = 0;
    for (int y = H/4; y < 3*H/4; y++) { x0 += L[y]; x1 += R[y]; n++; } x0 /= n; x1 /= n; n = 0;
    for (int x = W/4; x < 3*W/4; x++) { y0 += T[x]; y1 += B[x]; n++; } y0 /= n; y1 /= n;
    var wb = b.Clone(new Rectangle(x0 + 6, y0 + 6, (x1 - x0) - 12, (y1 - y0) - 12), PixelFormat.Format32bppArgb);
    wb.Save(wood, ImageFormat.Png); wb.Dispose();
    ob.Save(border, ImageFormat.Png); ob.Dispose(); b.Dispose();
    return "opening x " + x0 + "-" + x1 + " y " + y0 + "-" + y1;
  }
}
"@
}
[PanelSplit]::Run($Src, $Border, $Wood, $InL, $InT, $InR, $InB, $Dark)
