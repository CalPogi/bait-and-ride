# Splits a sheet of separate items on #FF00FF into one PNG per item. Items are found as groups of
# non-magenta pixels; groups closer than -Gap px are joined (ropes, loose bits). Magenta -> alpha.
# Output names are given in reading order (top-to-bottom rows, then left-to-right).
param([string]$Src, [string]$OutDir, [string[]]$Names, [int]$Gap = 14, [int]$MinArea = 2000, [int]$Pad = 2)
Add-Type -AssemblyName System.Drawing
if (-not ("SheetSplit" -as [type])) { Add-Type -ReferencedAssemblies System.Drawing -TypeDefinition @"
using System; using System.Collections.Generic; using System.Drawing; using System.Drawing.Imaging;
public static class SheetSplit {
  public static List<int[]> Boxes(string src, int gap, int minArea) {
    var b = new Bitmap(src); int W = b.Width, H = b.Height; int s = 4; int w = W / s + 1, h = H / s + 1;
    var on = new bool[w, h];
    for (int y = 0; y < H; y++) for (int x = 0; x < W; x++) { Color c = b.GetPixel(x, y); if (Math.Min(c.R, c.B) - c.G < 120) on[x / s, y / s] = true; }
    b.Dispose(); int g = Math.Max(1, gap / s);
    var dil = new bool[w, h];
    for (int y = 0; y < h; y++) for (int x = 0; x < w; x++) if (on[x, y]) for (int j = -g; j <= g; j++) for (int i = -g; i <= g; i++) { int a = x + i, c2 = y + j; if (a >= 0 && c2 >= 0 && a < w && c2 < h) dil[a, c2] = true; }
    var seen = new bool[w, h]; var res = new List<int[]>();
    for (int y = 0; y < h; y++) for (int x = 0; x < w; x++) { if (!dil[x, y] || seen[x, y]) continue;
      var q = new Queue<int>(); q.Enqueue(y * w + x); seen[x, y] = true; int x0 = w, y0 = h, x1 = 0, y1 = 0, area = 0;
      while (q.Count > 0) { int p = q.Dequeue(); int px = p % w, py = p / w;
        if (on[px, py]) { area++; if (px < x0) x0 = px; if (px > x1) x1 = px; if (py < y0) y0 = py; if (py > y1) y1 = py; }
        int[] dx = {1,-1,0,0}, dy = {0,0,1,-1};
        for (int k = 0; k < 4; k++) { int nx = px + dx[k], ny = py + dy[k]; if (nx < 0 || ny < 0 || nx >= w || ny >= h || seen[nx, ny] || !dil[nx, ny]) continue; seen[nx, ny] = true; q.Enqueue(ny * w + nx); } }
      if (area * s * s >= minArea) res.Add(new[]{ x0 * s, y0 * s, Math.Min(W - 1, x1 * s + s - 1), Math.Min(H - 1, y1 * s + s - 1) }); }
    // reading order: sort by row (centre y bands of 1/3 of the tallest), then x
    res.Sort((p, q2) => { int cy1 = (p[1] + p[3]) / 2, cy2 = (q2[1] + q2[3]) / 2; if (Math.Abs(cy1 - cy2) > 120) return cy1.CompareTo(cy2); return p[0].CompareTo(q2[0]); });
    return res;
  }
}
"@ }
$boxes = [SheetSplit]::Boxes($Src, $Gap, $MinArea)
$sp = Split-Path $MyInvocation.MyCommand.Path
$bm = New-Object System.Drawing.Bitmap $Src
for ($k = 0; $k -lt $boxes.Count; $k++) {
  $bx = $boxes[$k]; $x0 = [Math]::Max(0, $bx[0] - $Pad); $y0 = [Math]::Max(0, $bx[1] - $Pad); $x1 = [Math]::Min($bm.Width - 1, $bx[2] + $Pad); $y1 = [Math]::Min($bm.Height - 1, $bx[3] + $Pad)
  $n = if ($k -lt $Names.Count) { $Names[$k] } else { "item$k" }
  $tmp = Join-Path $env:TEMP "sheet-$n.png"; $bm.Clone((New-Object System.Drawing.Rectangle $x0, $y0, ($x1 - $x0 + 1), ($y1 - $y0 + 1)), $bm.PixelFormat).Save($tmp)
  "$n box $x0,$y0 -> " + (& "$sp\magkey.ps1" -Src $tmp -Dst (Join-Path $OutDir "$n.png") -Trim)
  Remove-Item $tmp
}
$bm.Dispose()
