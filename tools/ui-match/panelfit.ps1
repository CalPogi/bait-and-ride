# Bbox-normalised comparison of panel layers against the board panel silhouette (frame-src.png).
# Excludes the title sign/ropes and close button areas of the board (not part of the panel layer).
param([string]$Src, [string[]]$Layers)
Add-Type -AssemblyName System.Drawing
Add-Type -ReferencedAssemblies System.Drawing -TypeDefinition @"
using System; using System.Drawing; using System.Drawing.Imaging; using System.Runtime.InteropServices;
public static class PF {
  public static bool[] Mask(string p, out int w, out int h, bool fillRows, out int[] px) { using (var b = new Bitmap(p)) { w = b.Width; h = b.Height; var d = b.LockBits(new Rectangle(0,0,w,h), ImageLockMode.ReadOnly, PixelFormat.Format32bppArgb); px = new int[w*h]; Marshal.Copy(d.Scan0, px, 0, px.Length); b.UnlockBits(d); }
    var m = new bool[w*h]; for (int i=0;i<w*h;i++){int r=(px[i]>>16)&255,g=(px[i]>>8)&255,bb=px[i]&255; m[i]=!(r>200&&bb>200&&g<90);}
    if (fillRows) for (int y=0;y<h;y++){int l=-1,rr=-1; for(int x=0;x<w;x++) if(m[y*w+x]){if(l<0)l=x; rr=x;} if(l>=0) for(int x=l;x<=rr;x++) m[y*w+x]=true;}
    return m; }
  static bool Excl(int x,int y){ return (x>480&&x<1030&&y<175)||(x>1390&&y<210); }
  public static string Run(string src, string layer, bool fill) {
    int sw,sh,lw,lh; int[] spx, lpx; var sm = Mask(src,out sw,out sh,false,out spx); var lm = Mask(layer,out lw,out lh,fill,out lpx);
    int sx0=9999,sy0=9999,sx1=-1,sy1=-1; for(int y=0;y<sh;y++) for(int x=0;x<sw;x++) if(sm[y*sw+x]&&!Excl(x,y)){ if(x<sx0)sx0=x; if(x>sx1)sx1=x; if(y<sy0)sy0=y; if(y>sy1)sy1=y; }
    int lx0=9999,ly0=9999,lx1=-1,ly1=-1; for(int y=0;y<lh;y++) for(int x=0;x<lw;x++) if(lm[y*lw+x]){ if(x<lx0)lx0=x; if(x>lx1)lx1=x; if(y<ly0)ly0=y; if(y>ly1)ly1=y; }
    double kx=(double)(lx1-lx0)/(sx1-sx0), ky=(double)(ly1-ly0)/(sy1-sy0); int it=0,un=0;
    for(int y=sy0;y<=sy1;y+=2) for(int x=sx0;x<=sx1;x+=2){ if(Excl(x,y)) continue; int lx=lx0+(int)Math.Round((x-sx0)*kx), ly=ly0+(int)Math.Round((y-sy0)*ky); bool p=sm[y*sw+x], q=lm[ly*lw+lx]; if(p&&q)it++; if(p||q)un++; }
    double ab=(double)(sx1-sx0)/(sy1-sy0), al=(double)(lx1-lx0)/(ly1-ly0);
    return String.Format("board bbox {0}x{1} ratio {2:F3} | layer {3}x{4} ratio {5:F3} (aspect {6:+0.0;-0.0}%) | IoU {7:F3}", sx1-sx0, sy1-sy0, ab, lx1-lx0, ly1-ly0, al, 100*(al/ab-1), (double)it/un);
  }
}
"@
foreach ($l in $Layers) { $p = $l.Split("|"); "{0,-8} {1}" -f $p[0], [PF]::Run($Src, $p[1], ($p.Length -gt 2)) }
