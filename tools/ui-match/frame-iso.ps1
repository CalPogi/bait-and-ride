# Isolate the Shop panel (frame + contents) from the board onto magenta.
# Edge = first dark outline pixel (sum<DarkT) followed within 10 px by >=8 pale wood px (sum>500, R>B+15).
param([string]$Board, [string]$Out, [string]$MaskOut, [int]$X0 = 125, [int]$X1 = 1548, [int]$Y0 = 0, [int]$Y1 = 940, [int]$DarkT = 260)
Add-Type -AssemblyName System.Drawing
Add-Type -ReferencedAssemblies System.Drawing -TypeDefinition @"
using System; using System.Drawing; using System.Drawing.Imaging; using System.Runtime.InteropServices;
public static class FI {
  public static int[] Px; public static int W, H;
  public static void Load(string p) { using (var b = new Bitmap(p)) { W = b.Width; H = b.Height; var d = b.LockBits(new Rectangle(0,0,W,H), ImageLockMode.ReadOnly, PixelFormat.Format32bppArgb); Px = new int[W*H]; Marshal.Copy(d.Scan0, Px, 0, Px.Length); b.UnlockBits(d); } }
  static int R(int i){return (Px[i]>>16)&255;} static int G(int i){return (Px[i]>>8)&255;} static int B(int i){return Px[i]&255;}
  static int S(int x,int y){int i=y*W+x; return R(i)+G(i)+B(i);}
  static bool Pale(int x,int y){int i=y*W+x; return R(i)+G(i)+B(i)>430 && R(i)>B(i)+10;}
  static bool Edge(int x,int y,int dx,int dy,int darkT){ if (S(x,y)>=darkT) return false; int run=0; for(int k=1;k<=18;k++){int xx=x+dx*k, yy=y+dy*k; if(xx<0||yy<0||xx>=W||yy>=H) break; if(Pale(xx,yy)){run++; if(run>=6) return true;} else if(k>10 && run==0) return false; else if (run>0 && !Pale(xx,yy)) run=0;} return false; }
  public static int[] Scan(int x0,int x1,int y0,int y1,int darkT){ // returns L[y],Rr[y],T[x],Bt[x] packed
    var res = new int[H*2 + W*2];
    for(int y=0;y<H;y++){ res[y]=-1; res[H+y]=-1; if(y<y0||y>y1) continue; for(int x=x0;x<x0+150;x++) if(Edge(x,y,1,0,darkT)){res[y]=x;break;} for(int x=x1;x>x1-160;x--) if(Edge(x,y,-1,0,darkT)){res[H+y]=x;break;} }
    for(int x=0;x<W;x++){ res[2*H+x]=-1; res[2*H+W+x]=-1; if(x<x0||x>x1) continue; for(int y=y0;y<y0+150;y++) if(Edge(x,y,0,1,darkT)){res[2*H+x]=y;break;} for(int y=y1;y>y1-130;y--) if(Edge(x,y,0,-1,darkT)){res[2*H+W+x]=y;break;} }
    return res; }
}
"@
[FI]::Load($Board); $W = [FI]::W; $H = [FI]::H; $r = [FI]::Scan($X0, $X1, $Y0, $Y1, $DarkT)
function Smooth($arr, $start, $len, $lo, $hi, $win, $pct) { $v = New-Object 'int[]' $len; for ($i = 0; $i -lt $len; $i++) { $v[$i] = $arr[$start + $i] }
  $valid = @(); for ($i = $lo; $i -le $hi; $i++) { if ($v[$i] -ge 0) { $valid += $i } }
  if ($valid.Count -eq 0) { return }
  for ($i = $lo; $i -le $hi; $i++) { if ($v[$i] -lt 0) { $best = $valid[0]; foreach ($j in $valid) { if ([Math]::Abs($j - $i) -lt [Math]::Abs($best - $i)) { $best = $j } }; $v[$i] = $v[$best] } }
  for ($i = $lo; $i -le $hi; $i++) { $wnd = @(); for ($j = [Math]::Max($lo, $i - $win); $j -le [Math]::Min($hi, $i + $win); $j++) { $wnd += $v[$j] }; $arr[$start + $i] = ($wnd | Sort-Object)[[int](($wnd.Count - 1) * $pct)] } }
Smooth $r 0 $H $Y0 $Y1 14 0.15; Smooth $r $H $H $Y0 $Y1 14 0.85; Smooth $r (2 * $H) $W $X0 $X1 14 0.15; Smooth $r (2 * $H + $W) $W $X0 $X1 14 0.85
$b = [System.Drawing.Bitmap]::FromFile($Board); $o = New-Object System.Drawing.Bitmap $W, $H; $m = New-Object System.Drawing.Bitmap $W, $H
$mag = [System.Drawing.Color]::FromArgb(255,0,255); $n = 0
for ($y = 0; $y -lt $H; $y++) { $L = $r[$y]; $Rr = $r[$H + $y]
  for ($x = 0; $x -lt $W; $x++) { $T = $r[2 * $H + $x]; $Bt = $r[2 * $H + $W + $x]
    $in = ($L -ge 0) -and ($Rr -ge 0) -and ($T -ge 0) -and ($Bt -ge 0) -and ($x -ge $L) -and ($x -le $Rr) -and ($y -ge $T) -and ($y -le $Bt)
    if ($in) { $o.SetPixel($x, $y, $b.GetPixel($x, $y)); $m.SetPixel($x, $y, [System.Drawing.Color]::White); $n++ } else { $o.SetPixel($x, $y, $mag); $m.SetPixel($x, $y, [System.Drawing.Color]::Black) } } }
$o.Save($Out); $m.Save($MaskOut); $o.Dispose(); $m.Dispose(); $b.Dispose(); "inside px $n"
