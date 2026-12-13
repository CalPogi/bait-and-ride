# Blank piece v2: the middle (between caps L and R) is filled per row with the MEDIAN colour of
# several clean column ranges (no single-column streaks), blended into the caps over -F px so
# there is no seam. Then keys the board background (colour distance from the corners, or -Lum:
# flood through pixels lighter than Lum, i.e. stop at a dark outline).
# -Ranges "a-b,c-d" are absolute board x ranges free of text/icons.
param([string]$Src, [string]$Out, [int]$X, [int]$Y, [int]$W, [int]$H, [int]$L, [int]$R, [string]$Ranges, [int]$F = 10, [int]$Dist = 48, [int]$Lum = 0, [switch]$NoBottom)
Add-Type -AssemblyName System.Drawing
if (-not ("Cutter3" -as [type])) {
Add-Type -ReferencedAssemblies System.Drawing -TypeDefinition @"
using System; using System.Drawing; using System.Drawing.Imaging; using System.Collections.Generic;
public static class Cutter3 {
  static int Med(List<int> v) { v.Sort(); return v[v.Count/2]; }
  public static void Run(string src, string dst, int X, int Y, int W, int H, int L, int R, string ranges, int F, int dist, int lum, bool noBottom) {
    var img = new Bitmap(src);
    var cols = new List<int>();
    foreach (var part in ranges.Split(',')) { var ab = part.Split('-'); for (int x = int.Parse(ab[0]); x <= int.Parse(ab[1]); x++) cols.Add(x); }
    var px = new int[W*H];
    for (int y = 0; y < H; y++) {
      var rs = new List<int>(); var gs = new List<int>(); var bs = new List<int>();
      foreach (int cx in cols) { Color c = img.GetPixel(cx, Y+y); rs.Add(c.R); gs.Add(c.G); bs.Add(c.B); }
      int mr = Med(rs), mg = Med(gs), mb = Med(bs);
      for (int x = 0; x < W; x++) {
        Color c = img.GetPixel(X+x, Y+y);
        double t; // 1 = fill, 0 = original
        if (x < L - F || x >= W - R + F) t = 0;
        else if (x < L) t = (x - (L - F) + 0.5) / F;
        else if (x >= W - R) t = 1 - (x - (W - R) + 0.5) / F;
        else t = 1;
        int r = (int)(c.R*(1-t) + mr*t), g = (int)(c.G*(1-t) + mg*t), b = (int)(c.B*(1-t) + mb*t);
        px[y*W+x] = (255<<24)|(r<<16)|(g<<8)|b;
      }
    }
    img.Dispose();
    int[] cs = { px[0], px[W-1], px[(H-1)*W], px[H*W-1] };
    int br=0,bg=0,bb=0; foreach (int c in cs) { br+=(c>>16)&255; bg+=(c>>8)&255; bb+=c&255; } br/=4; bg/=4; bb/=4;
    var m = new bool[W*H]; var q = new Queue<int>();
    Func<int,bool> isBg = i => { int c = px[i]; if (lum > 0) { double l = 0.3*((c>>16)&255)+0.59*((c>>8)&255)+0.11*(c&255); return l > lum; }
      int dr=((c>>16)&255)-br, dg=((c>>8)&255)-bg, db=(c&255)-bb; return dr*dr+dg*dg+db*db < dist*dist; };
    Action<int,int> seed = (x,y) => { int i=y*W+x; if (!m[i] && isBg(i)) { m[i]=true; q.Enqueue(i);} };
    if (dist > 0 || lum > 0) {
      for (int x = 0; x < W; x++) { seed(x,0); if (!noBottom) seed(x,H-1); }
      for (int y = 0; y < H; y++) { seed(0,y); seed(W-1,y); }
      while (q.Count > 0) { int i=q.Dequeue(); int x=i%W, y=i/W; if (x>0) seed(x-1,y); if (x<W-1) seed(x+1,y); if (y>0) seed(x,y-1); if (y<H-1) seed(x,y+1); }
    }
    var o = new Bitmap(W,H,PixelFormat.Format32bppArgb);
    for (int y = 0; y < H; y++) for (int x = 0; x < W; x++) { int i=y*W+x; int c=px[i]; int a = m[i]?0:255;
      if (!m[i]) { int n=0; if (x>0&&m[i-1]) n++; if (x<W-1&&m[i+1]) n++; if (y<H-1&&m[i+W]) n++; if (y>0&&m[i-W]) n++; if (n>=2) a=150; else if (n==1) a=210; }
      o.SetPixel(x,y,Color.FromArgb(a,(c>>16)&255,(c>>8)&255,c&255)); }
    o.Save(dst, ImageFormat.Png); o.Dispose();
  }
}
"@
}
[Cutter3]::Run($Src, $Out, $X, $Y, $W, $H, $L, $R, $Ranges, $F, $Dist, $Lum, [bool]$NoBottom)
$Out
