# Blank card paper from a board card: keeps the real left/right/bottom edges (outline + torn
# grunge), fills the middle with flat paper colour (feathered into the edges) and keys out the
# board background around the card.
param([string]$Src, [string]$Out, [int]$X, [int]$Y, [int]$W, [int]$H, [int]$L, [int]$R, [int]$B, [string]$Fill = "f6e8da", [int]$Feather = 8, [int]$Dist = 40)
Add-Type -AssemblyName System.Drawing
if (-not ("PaperCut" -as [type])) {
Add-Type -ReferencedAssemblies System.Drawing -TypeDefinition @"
using System; using System.Drawing; using System.Drawing.Imaging; using System.Collections.Generic;
public static class PaperCut {
  public static void Run(string src, string dst, int X, int Y, int W, int H, int L, int R, int B, string fill, int fe, int dist) {
    var img = new Bitmap(src);
    int fr = Convert.ToInt32(fill.Substring(0,2),16), fg = Convert.ToInt32(fill.Substring(2,2),16), fb = Convert.ToInt32(fill.Substring(4,2),16);
    var px = new int[W*H];
    for (int y = 0; y < H; y++) for (int x = 0; x < W; x++) {
      Color c = img.GetPixel(X+x, Y+y);
      // distance into the middle (0 at the strip boundary)
      int d = Math.Min(Math.Min(x - L, (W - R) - 1 - x), (H - B) - 1 - y);
      double t = d < 0 ? 0 : Math.Min(1.0, (d + 1) / (double)fe);
      int r = (int)(c.R*(1-t) + fr*t), g = (int)(c.G*(1-t) + fg*t), b = (int)(c.B*(1-t) + fb*t);
      px[y*W+x] = (255<<24)|(r<<16)|(g<<8)|b;
    }
    // background = mean of the two bottom corners and left/right mid edges
    int[] cs = { px[(H-1)*W], px[H*W-1], px[(H/2)*W], px[(H/2)*W+W-1] };
    int br=0,bg=0,bb=0; foreach (int c in cs) { br+=(c>>16)&255; bg+=(c>>8)&255; bb+=c&255; } br/=4; bg/=4; bb/=4;
    img.Dispose();
    var m = new bool[W*H]; var q = new Queue<int>();
    Func<int,bool> isBg = i => { int c = px[i]; int dr=((c>>16)&255)-br, dg=((c>>8)&255)-bg, db=(c&255)-bb; return dr*dr+dg*dg+db*db < dist*dist; };
    Action<int,int> seed = (x,y) => { int i=y*W+x; if (!m[i] && isBg(i)) { m[i]=true; q.Enqueue(i);} };
    for (int x = 0; x < W; x++) seed(x,H-1);
    for (int y = 0; y < H; y++) { seed(0,y); seed(W-1,y); }
    while (q.Count > 0) { int i=q.Dequeue(); int x=i%W, y=i/W; if (x>0) seed(x-1,y); if (x<W-1) seed(x+1,y); if (y>0) seed(x,y-1); if (y<H-1) seed(x,y+1); }
    var o = new Bitmap(W,H,PixelFormat.Format32bppArgb);
    for (int y = 0; y < H; y++) for (int x = 0; x < W; x++) { int i=y*W+x; int c=px[i]; int a = m[i]?0:255;
      if (!m[i]) { int n=0; if (x>0&&m[i-1]) n++; if (x<W-1&&m[i+1]) n++; if (y<H-1&&m[i+W]) n++; if (y>0&&m[i-W]) n++; if (n>=2) a=150; else if (n==1) a=210; }
      o.SetPixel(x,y,Color.FromArgb(a,(c>>16)&255,(c>>8)&255,c&255)); }
    o.Save(dst, ImageFormat.Png); o.Dispose();
  }
}
"@
}
[PaperCut]::Run($Src, $Out, $X, $Y, $W, $H, $L, $R, $B, $Fill, $Feather, $Dist)
$Out
