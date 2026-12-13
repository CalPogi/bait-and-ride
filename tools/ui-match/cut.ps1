# Cuts a blank UI piece out of a board PNG: copies a rect, replaces the middle (between the left
# and right caps) with copies of one clean column, then keys out the board background around the
# shape by flood-filling from the rect edges through pixels close to the background colour.
# Usage: cut.ps1 -Src img -Out png -X -Y -W -H [-L 30 -R 30 -Col absX] [-Dist 48] [-NoBottom] [-NoTop]
param([string]$Src, [string]$Out, [int]$X, [int]$Y, [int]$W, [int]$H, [int]$L = 0, [int]$R = 0, [int]$Col = -1, [int]$Dist = 48, [switch]$NoBottom, [switch]$NoTop, [string]$Bg = "", [int]$Lum = 0)
Add-Type -AssemblyName System.Drawing
if (-not ("Cutter2" -as [type])) {
Add-Type -ReferencedAssemblies System.Drawing -TypeDefinition @"
using System; using System.Drawing; using System.Drawing.Imaging; using System.Collections.Generic;
public static class Cutter2 {
  public static void Run(string src, string dst, int X, int Y, int W, int H, int L, int R, int col, int dist, bool noBottom, bool noTop, string bgHex, int lum) {
    var img = new Bitmap(src);
    var px = new int[W * H];
    for (int y = 0; y < H; y++) for (int x = 0; x < W; x++) {
      int sx = x;
      if (col >= 0 && x >= L && x < W - R) sx = col - X;
      px[y * W + x] = img.GetPixel(X + sx, Y + y).ToArgb();
    }
    img.Dispose();
    // Background colour: given, or the mean of the four corners.
    int br, bgc, bb;
    if (bgHex.Length == 6) { br = Convert.ToInt32(bgHex.Substring(0,2),16); bgc = Convert.ToInt32(bgHex.Substring(2,2),16); bb = Convert.ToInt32(bgHex.Substring(4,2),16); }
    else { int[] cs = { px[0], px[W-1], px[(H-1)*W], px[H*W-1] }; br=0; bgc=0; bb=0; foreach (int c in cs) { br += (c>>16)&255; bgc += (c>>8)&255; bb += c&255; } br/=4; bgc/=4; bb/=4; }
    var bgMask = new bool[W * H];
    var q = new Queue<int>();
    Func<int,bool> isBg = i => { int c = px[i]; if (lum > 0) { double l = 0.3*((c>>16)&255) + 0.59*((c>>8)&255) + 0.11*(c&255); return l > lum; } int dr=((c>>16)&255)-br, dg=((c>>8)&255)-bgc, db=(c&255)-bb; return dr*dr+dg*dg+db*db < dist*dist; };
    Action<int,int> seed = (x,y) => { int i = y*W+x; if (!bgMask[i] && isBg(i)) { bgMask[i]=true; q.Enqueue(i);} };
    for (int x = 0; x < W; x++) { if (!noTop) seed(x,0); if (!noBottom) seed(x,H-1); }
    for (int y = 0; y < H; y++) { seed(0,y); seed(W-1,y); }
    while (q.Count > 0) { int i = q.Dequeue(); int x = i % W, y = i / W;
      if (x>0) seed(x-1,y); if (x<W-1) seed(x+1,y); if (y>0) seed(x,y-1); if (y<H-1) seed(x,y+1); }
    var outB = new Bitmap(W, H, PixelFormat.Format32bppArgb);
    for (int y = 0; y < H; y++) for (int x = 0; x < W; x++) {
      int i = y*W+x; int c = px[i];
      int a = 255;
      if (bgMask[i]) a = 0;
      else { // soften the rim: pixels touching keyed background get partial alpha
        int n = 0; if (x>0&&bgMask[i-1]) n++; if (x<W-1&&bgMask[i+1]) n++; if (y>0&&bgMask[i-W]) n++; if (y<H-1&&bgMask[i+W]) n++;
        if (n >= 2) a = 150; else if (n == 1) a = 210; }
      outB.SetPixel(x, y, Color.FromArgb(a, (c>>16)&255, (c>>8)&255, c&255));
    }
    outB.Save(dst, ImageFormat.Png); outB.Dispose();
  }
}
"@
}
[Cutter2]::Run($Src, $Out, $X, $Y, $W, $H, $L, $R, $Col, $Dist, [bool]$NoBottom, [bool]$NoTop, $Bg, $Lum)
$Out
