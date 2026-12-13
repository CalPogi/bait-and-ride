# Cut one board piece onto magenta by its dark outline. Box = generous search box around the piece.
# Edge from each side = first pixel with sum<DarkT followed within 12 px by >=5 px with sum>FillT.
# Gaps filled from neighbours, outer-biased percentile smoothing. Writes the tight masked crop.
param([string]$Board, [int]$X, [int]$Y, [int]$W, [int]$H, [string]$Out, [int]$DarkT = 210, [int]$FillT = 260, [int]$Win = 4, [double]$Pct = 0.2)
Add-Type -AssemblyName System.Drawing
if (-not ("PI" -as [type])) { Add-Type -ReferencedAssemblies System.Drawing -TypeDefinition @"
using System; using System.Drawing; using System.Drawing.Imaging; using System.Runtime.InteropServices;
public static class PI {
  public static int[] Px; public static int W, H;
  public static void Load(string p) { using (var b = new Bitmap(p)) { W = b.Width; H = b.Height; var d = b.LockBits(new Rectangle(0,0,W,H), ImageLockMode.ReadOnly, PixelFormat.Format32bppArgb); Px = new int[W*H]; Marshal.Copy(d.Scan0, Px, 0, Px.Length); b.UnlockBits(d); } }
  static int S(int x,int y){int i=y*W+x; return ((Px[i]>>16)&255)+((Px[i]>>8)&255)+(Px[i]&255);}
  static bool Edge(int x,int y,int dx,int dy,int dT,int fT,int x0,int y0,int x1,int y1){ if(S(x,y)>=dT) return false; int run=0; for(int k=1;k<=12;k++){int xx=x+dx*k,yy=y+dy*k; if(xx<x0||yy<y0||xx>x1||yy>y1) break; if(S(xx,yy)>fT){run++; if(run>=5) return true;} } return false; }
  public static int[] Scan(int x0,int y0,int x1,int y1,int dT,int fT){ int w=x1-x0+1,h=y1-y0+1; var r=new int[2*h+2*w];
    for(int j=0;j<h;j++){int y=y0+j; r[j]=-1; r[h+j]=-1; for(int x=x0;x<=x1;x++) if(Edge(x,y,1,0,dT,fT,x0,y0,x1,y1)){r[j]=x;break;} for(int x=x1;x>=x0;x--) if(Edge(x,y,-1,0,dT,fT,x0,y0,x1,y1)){r[h+j]=x;break;} }
    for(int i=0;i<w;i++){int x=x0+i; r[2*h+i]=-1; r[2*h+w+i]=-1; for(int y=y0;y<=y1;y++) if(Edge(x,y,0,1,dT,fT,x0,y0,x1,y1)){r[2*h+i]=y;break;} for(int y=y1;y>=y0;y--) if(Edge(x,y,0,-1,dT,fT,x0,y0,x1,y1)){r[2*h+w+i]=y;break;} }
    return r; }
}
"@ }
[PI]::Load($Board); $x1 = $X + $W - 1; $y1 = $Y + $H - 1; $r = [PI]::Scan($X, $Y, $x1, $y1, $DarkT, $FillT)
function Smooth($start, $len, $win, $pct) { $v = @(); for ($i = 0; $i -lt $len; $i++) { $v += $r[$start + $i] }
  $valid = @(); for ($i = 0; $i -lt $len; $i++) { if ($v[$i] -ge 0) { $valid += $i } }; if ($valid.Count -eq 0) { return }
  for ($i = 0; $i -lt $len; $i++) { if ($v[$i] -lt 0) { $best = $valid[0]; foreach ($j in $valid) { if ([Math]::Abs($j - $i) -lt [Math]::Abs($best - $i)) { $best = $j } }; $v[$i] = $v[$best] } }
  for ($i = 0; $i -lt $len; $i++) { $wnd = @(); for ($j = [Math]::Max(0, $i - $win); $j -le [Math]::Min($len - 1, $i + $win); $j++) { $wnd += $v[$j] }; $r[$start + $i] = ($wnd | Sort-Object)[[int](($wnd.Count - 1) * $pct)] } }
Smooth 0 $H $Win $Pct; Smooth $H $H $Win (1 - $Pct); Smooth (2 * $H) $W $Win $Pct; Smooth (2 * $H + $W) $W $Win (1 - $Pct)
$b = [System.Drawing.Bitmap]::FromFile($Board); $mx0 = 9999; $my0 = 9999; $mx1 = -1; $my1 = -1
$in = New-Object 'bool[,]' $W, $H
for ($j = 0; $j -lt $H; $j++) { for ($i = 0; $i -lt $W; $i++) { $qx = $X + $i; $qy = $Y + $j
  if ($qx -ge $r[$j] -and $qx -le $r[$H + $j] -and $qy -ge $r[2 * $H + $i] -and $qy -le $r[2 * $H + $W + $i] -and $r[$j] -ge 0) { $in[$i, $j] = $true; if ($i -lt $mx0) { $mx0 = $i }; if ($i -gt $mx1) { $mx1 = $i }; if ($j -lt $my0) { $my0 = $j }; if ($j -gt $my1) { $my1 = $j } } } }
$ow = $mx1 - $mx0 + 1; $oh = $my1 - $my0 + 1; $o = New-Object System.Drawing.Bitmap $ow, $oh; $mag = [System.Drawing.Color]::FromArgb(255,0,255)
for ($j = 0; $j -lt $oh; $j++) { for ($i = 0; $i -lt $ow; $i++) { if ($in[($mx0 + $i), ($my0 + $j)]) { $o.SetPixel($i, $j, $b.GetPixel($X + $mx0 + $i, $Y + $my0 + $j)) } else { $o.SetPixel($i, $j, $mag) } } }
$o.Save($Out); $o.Dispose(); $b.Dispose()
"{0}: board box {1},{2} {3}x{4} ratio {5:F2}" -f (Split-Path $Out -Leaf), ($X + $mx0), ($Y + $my0), $ow, $oh, ($ow / $oh)
