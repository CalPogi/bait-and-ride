# Cuts a rope wrap (plus its rivets) off a beam crop on magenta.
# 1) flood from the two crop ends over light, non-magenta pixels = the beam; clear it and the magenta.
# 2) find the rope span: lines across the beam whose opaque run is >= -RopeRun. Outside that span
#    (with -Keep px margin) clear runs shorter than -MinRun (leftover beam outlines; rivets survive).
param([string]$Src, [string]$Dst, [switch]$Horizontal, [int]$Dark = 100, [int]$RopeRun = 60, [int]$MinRun = 18, [int]$Keep = 6)
Add-Type -AssemblyName System.Drawing
if (-not ("RopeCut2" -as [type])) { Add-Type -ReferencedAssemblies System.Drawing -TypeDefinition @"
using System; using System.Collections.Generic; using System.Drawing; using System.Drawing.Imaging;
public static class RopeCut2 {
  public static string Run(string src, string dst, bool hz, int dark, int ropeRun, int minRun, int keep) {
    var b = new Bitmap(src); int W = b.Width, H = b.Height; var px = new Color[W, H];
    for (int y = 0; y < H; y++) for (int x = 0; x < W; x++) px[x, y] = b.GetPixel(x, y);
    Func<Color, bool> mag = c => Math.Min(c.R, c.B) - c.G > 60;
    Func<Color, bool> pass = c => !mag(c) && (0.3*c.R + 0.59*c.G + 0.11*c.B) >= dark;
    var f = new bool[W, H]; var q = new Queue<int>();
    if (hz) { for (int y = 0; y < H; y++) foreach (int x in new[]{0, W-1}) if (pass(px[x,y])) { f[x,y] = true; q.Enqueue(y*W+x); } }
    else { for (int x = 0; x < W; x++) foreach (int y in new[]{0, H-1}) if (pass(px[x,y])) { f[x,y] = true; q.Enqueue(y*W+x); } }
    int[] dx = {1,-1,0,0}, dy = {0,0,1,-1};
    while (q.Count > 0) { int p = q.Dequeue(); int x = p % W, y = p / W;
      for (int k = 0; k < 4; k++) { int nx = x+dx[k], ny = y+dy[k]; if (nx<0||ny<0||nx>=W||ny>=H||f[nx,ny]||!pass(px[nx,ny])) continue; f[nx,ny] = true; q.Enqueue(ny*W+nx); } }
    var A = new int[W, H];
    for (int y = 0; y < H; y++) for (int x = 0; x < W; x++) { Color c = px[x, y]; double m = Math.Min(c.R, c.B) - c.G;
      double a = 1.0 - Math.Max(0, Math.Min(1, (m - 60) / 140.0)); A[x, y] = f[x, y] ? 0 : (int)Math.Round(a * 255); }
    int outer = hz ? W : H, inner = hz ? H : W;
    Func<int,int,int> get = (o, i) => hz ? A[o, i] : A[i, o];
    // rope span
    int s0 = outer, s1 = -1;
    for (int o = 0; o < outer; o++) { int best = 0, run = 0; for (int i = 0; i < inner; i++) { if (get(o, i) > 20) { run++; if (run > best) best = run; } else run = 0; }
      if (best >= ropeRun) { if (o < s0) s0 = o; if (o > s1) s1 = o; } }
    for (int o = 0; o < outer; o++) { if (o >= s0 - keep && o <= s1 + keep) continue; int i = 0; while (i < inner) {
      if (get(o, i) <= 20) { i++; continue; } int st = i; while (i < inner && get(o, i) > 20) i++;
      if (i - st < minRun) for (int k = st; k < i; k++) { if (hz) A[o, k] = 0; else A[k, o] = 0; } } }
    var ob = new Bitmap(W, H, PixelFormat.Format32bppArgb); int x0=W,y0=H,x1=0,y1=0;
    for (int y = 0; y < H; y++) for (int x = 0; x < W; x++) { Color c = px[x, y]; ob.SetPixel(x, y, Color.FromArgb(A[x, y], c.R, c.G, c.B));
      if (A[x, y] > 20) { if (x<x0) x0=x; if (x>x1) x1=x; if (y<y0) y0=y; if (y>y1) y1=y; } }
    var t = ob.Clone(new Rectangle(x0, y0, x1-x0+1, y1-y0+1), PixelFormat.Format32bppArgb); t.Save(dst, ImageFormat.Png);
    string r = (x1-x0+1) + "x" + (y1-y0+1) + " offset " + x0 + "," + y0 + " rope span " + s0 + "-" + s1;
    t.Dispose(); ob.Dispose(); b.Dispose(); return r;
  }
}
"@ }
[RopeCut2]::Run($Src, $Dst, [bool]$Horizontal, $Dark, $RopeRun, $MinRun, $Keep)
