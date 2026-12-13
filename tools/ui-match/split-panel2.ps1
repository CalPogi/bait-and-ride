# Border/wood split by flood fill: from the centre, fill every pixel brighter than -Dark. The frame's
# dark inner outline stops the fill; plank seams inside the wood are lighter, so they do not.
# Filled pixels (grown by -Grow px to swallow the outline's anti-alias) become transparent in the border layer.
param([string]$Src, [string]$Border, [string]$Wood, [int]$Dark = 80, [int]$Grow = 1, [int]$CX0 = 0, [int]$CY0 = 0, [int]$CX1 = 99999, [int]$CY1 = 99999)
Add-Type -AssemblyName System.Drawing
if (-not ("PanelSplit3" -as [type])) {
Add-Type -ReferencedAssemblies System.Drawing -TypeDefinition @"
using System; using System.Collections.Generic; using System.Drawing; using System.Drawing.Imaging;
public static class PanelSplit3 {
  public static string Run(string src, string border, string wood, int dark, int grow, int cx0, int cy0, int cx1, int cy1) {
    var b = new Bitmap(src); int W = b.Width, H = b.Height;
    var px = new Color[W, H];
    for (int y = 0; y < H; y++) for (int x = 0; x < W; x++) px[x, y] = b.GetPixel(x, y);
    var fill = new bool[W, H]; var q = new Queue<int>(); q.Enqueue((H/2) * W + W/2); fill[W/2, H/2] = true;
    int x0 = W, x1 = 0, y0 = H, y1 = 0;
    while (q.Count > 0) {
      int p = q.Dequeue(); int x = p % W, y = p / W;
      if (x < x0) x0 = x; if (x > x1) x1 = x; if (y < y0) y0 = y; if (y > y1) y1 = y;
      int[] dx = {1,-1,0,0}, dy = {0,0,1,-1};
      for (int k = 0; k < 4; k++) {
        int nx = x + dx[k], ny = y + dy[k];
        if (nx < cx0 || ny < cy0 || nx > cx1 || ny > cy1 || fill[nx, ny]) continue;
        Color c = px[nx, ny];
        if (0.3*c.R + 0.59*c.G + 0.11*c.B < dark) continue;
        fill[nx, ny] = true; q.Enqueue(ny * W + nx);
      }
    }
    var ob = new Bitmap(W, H, PixelFormat.Format32bppArgb);
    for (int y = 0; y < H; y++) for (int x = 0; x < W; x++) {
      Color c = px[x, y];
      bool mag = Math.Min(c.R, c.B) - c.G > 150;
      bool inside = false;
      for (int j = -grow; j <= grow && !inside; j++) for (int i = -grow; i <= grow && !inside; i++) {
        int sx = x + i, sy = y + j; if (sx >= 0 && sy >= 0 && sx < W && sy < H && fill[sx, sy]) inside = true; }
      ob.SetPixel(x, y, Color.FromArgb(mag || inside ? 0 : 255, c.R, c.G, c.B));
    }
    ob.Save(border, ImageFormat.Png); ob.Dispose();
    var wb = b.Clone(new Rectangle(x0 + 14, y0 + 14, x1 - x0 - 28, y1 - y0 - 28), PixelFormat.Format32bppArgb);
    wb.Save(wood, ImageFormat.Png); wb.Dispose(); b.Dispose();
    return "fill box x " + x0 + "-" + x1 + " y " + y0 + "-" + y1 + "; wood " + (x1 - x0 - 28) + "x" + (y1 - y0 - 28);
  }
}
"@
}
[PanelSplit3]::Run($Src, $Border, $Wood, $Dark, $Grow, $CX0, $CY0, $CX1, $CY1)
