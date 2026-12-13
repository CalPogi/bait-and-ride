# Magenta background -> alpha. Background = magenta pixels connected to the image edge (so pink/purple
# art inside an item is never keyed). Only the 2px rim next to the background gets soft alpha + de-tint.
param([string]$Src, [string]$Dst, [switch]$Trim)
Add-Type -AssemblyName System.Drawing
if (-not ("MagKey7" -as [type])) { Add-Type -ReferencedAssemblies System.Drawing -TypeDefinition @"
using System; using System.Collections.Generic; using System.Drawing; using System.Drawing.Imaging;
public static class MagKey7 {
  public static string Run(string src, string dst, bool trim) {
    var b = new Bitmap(src); int W = b.Width, H = b.Height; var px = new Color[W, H];
    for (int y = 0; y < H; y++) for (int x = 0; x < W; x++) px[x, y] = b.GetPixel(x, y);
    Func<Color, double> mg = c => Math.Min(c.R, c.B) - c.G;
    var bg = new bool[W, H]; var q = new Queue<int>();
    for (int x = 0; x < W; x++) foreach (int y in new[]{0, H - 1}) if (!bg[x, y] && mg(px[x, y]) > 150) { bg[x, y] = true; q.Enqueue(y * W + x); }
    for (int y = 0; y < H; y++) foreach (int x in new[]{0, W - 1}) if (!bg[x, y] && mg(px[x, y]) > 150) { bg[x, y] = true; q.Enqueue(y * W + x); }
    for (int y = 0; y < H; y++) for (int x = 0; x < W; x++) if (!bg[x, y] && mg(px[x, y]) > 200) { bg[x, y] = true; q.Enqueue(y * W + x); }
    int[] dx = {1,-1,0,0}, dy = {0,0,1,-1};
    while (q.Count > 0) { int p = q.Dequeue(); int x = p % W, y = p / W;
      for (int k = 0; k < 4; k++) { int nx = x + dx[k], ny = y + dy[k]; if (nx < 0 || ny < 0 || nx >= W || ny >= H || bg[nx, ny] || mg(px[nx, ny]) <= 150) continue; bg[nx, ny] = true; q.Enqueue(ny * W + nx); } }
    // distance (up to 2) to background
    var near = new bool[W, H];
    for (int y = 0; y < H; y++) for (int x = 0; x < W; x++) if (bg[x, y]) for (int j = -2; j <= 2; j++) for (int i = -2; i <= 2; i++) { int a = x + i, c2 = y + j; if (a >= 0 && c2 >= 0 && a < W && c2 < H) near[a, c2] = true; }
    var o = new Bitmap(W, H, PixelFormat.Format32bppArgb); int x0 = W, y0 = H, x1 = 0, y1 = 0;
    for (int y = 0; y < H; y++) for (int x = 0; x < W; x++) {
      Color c = px[x, y]; int A = 255, R = c.R, G = c.G, B = c.B;
      if (bg[x, y] || x < 2 || y < 2 || x >= W - 2 || y >= H - 2) A = 0;
      else if (near[x, y]) { double m = mg(c); double a = Math.Max(0, Math.Min(1, (220.0 - Math.Max(0, m)) / 220.0)); if (a < 0.04) a = 0;
        A = (int)Math.Round(a * 255);
        if (A > 0 && A < 255) { R = (int)Math.Max(0, Math.Min(255, (c.R - (1 - a) * 252) / a)); B = (int)Math.Max(0, Math.Min(255, (c.B - (1 - a) * 252) / a)); G = (int)Math.Max(0, Math.Min(255, (c.G - (1 - a) * 12) / a)); } }
      o.SetPixel(x, y, Color.FromArgb(A, R, G, B));
      if (A > 20) { if (x < x0) x0 = x; if (x > x1) x1 = x; if (y < y0) y0 = y; if (y > y1) y1 = y; }
    }
    if (!trim) { x0 = 0; y0 = 0; x1 = W - 1; y1 = H - 1; }
    var t = o.Clone(new Rectangle(x0, y0, x1 - x0 + 1, y1 - y0 + 1), PixelFormat.Format32bppArgb); t.Save(dst, ImageFormat.Png);
    string r = (x1 - x0 + 1) + "x" + (y1 - y0 + 1) + " at " + x0 + "," + y0; t.Dispose(); o.Dispose(); b.Dispose(); return r;
  }
}
"@ }
[MagKey7]::Run($Src, $Dst, [bool]$Trim)
