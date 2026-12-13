# Finds where each layer sits on the board: searches centre and size, maximising luminance
# correlation over the layer's opaque pixels. Input CSV lines: name,path,cx,cy,boxW,boxH[,range]
param([string]$Board, [string]$List)
Add-Type -AssemblyName System.Drawing
Add-Type -ReferencedAssemblies System.Drawing -TypeDefinition @"
using System; using System.Drawing; using System.Drawing.Imaging; using System.Runtime.InteropServices;
public static class Reg {
  static float[] Lum(Bitmap b, out int w, out int h, out float[] alpha) {
    w = b.Width; h = b.Height; var r = new Rectangle(0, 0, w, h);
    var d = b.LockBits(r, ImageLockMode.ReadOnly, PixelFormat.Format32bppArgb); var px = new byte[w * h * 4];
    Marshal.Copy(d.Scan0, px, 0, px.Length); b.UnlockBits(d);
    var l = new float[w * h]; alpha = new float[w * h];
    for (int i = 0; i < w * h; i++) { l[i] = 0.114f * px[i*4] + 0.587f * px[i*4+1] + 0.299f * px[i*4+2]; alpha[i] = px[i*4+3]; }
    return l;
  }
  static float[] B; static int BW, BH;
  public static void LoadBoard(string p) { float[] a; using (var b = new Bitmap(p)) B = Lum(b, out BW, out BH, out a); }
  public static string Find(string layer, double cx, double cy, double w0, double range, double smin, double smax) {
    int lw, lh; float[] la; float[] ll; using (var b = new Bitmap(layer)) ll = Lum(b, out lw, out lh, out la);
    int step = Math.Max(1, (int)Math.Sqrt(lw * lh / 2500.0));
    var us = new System.Collections.Generic.List<int>(); var vs = new System.Collections.Generic.List<int>(); var vals = new System.Collections.Generic.List<float>();
    for (int v = 0; v < lh; v += step) for (int u = 0; u < lw; u += step) if (la[v * lw + u] > 220) { us.Add(u); vs.Add(v); vals.Add(ll[v * lw + u]); }
    int n = vals.Count; double m = 0; foreach (var x in vals) m += x; m /= n; double sv = 0; var c = new double[n];
    for (int i = 0; i < n; i++) { c[i] = vals[i] - m; sv += c[i] * c[i]; }
    double best = -2, bx = cx, by = cy, bw = w0;
    Func<double, double, double, double> score = (X, Y, W) => {
      double k = W / lw, sb = 0, sbb = 0, sxb = 0; int cnt = 0;
      for (int i = 0; i < n; i++) { int x = (int)(X + (us[i] - lw / 2.0) * k), y = (int)(Y + (vs[i] - lh / 2.0) * k);
        if (x < 0 || y < 0 || x >= BW || y >= BH) return -2; double t = B[y * BW + x]; sb += t; sbb += t * t; sxb += c[i] * t; cnt++; }
      double vb = sbb - sb * sb / cnt; if (vb <= 1e-6) return -2; return sxb / Math.Sqrt(sv * vb); };
    for (double s = smin; s <= smax + 1e-9; s += 0.02) for (double dy = -range; dy <= range; dy += 2) for (double dx = -range; dx <= range; dx += 2) {
      double q = score(cx + dx, cy + dy, w0 * s); if (q > best) { best = q; bx = cx + dx; by = cy + dy; bw = w0 * s; } }
    double fx = bx, fy = by, fw = bw;
    for (double s = 0.975; s <= 1.0251; s += 0.005) for (double dy = -2; dy <= 2; dy += 0.5) for (double dx = -2; dx <= 2; dx += 0.5) {
      double q = score(bx + dx, by + dy, bw * s); if (q > best) { best = q; fx = bx + dx; fy = by + dy; fw = bw * s; } }
    return String.Format("{0:F1},{1:F1},{2:F1},{3:F1},{4:F3}", fx, fy, fw, fw * lh / lw, best);
  }
}
"@
[Reg]::LoadBoard($Board)
foreach ($line in Get-Content $List) { if (-not $line.Trim() -or $line.StartsWith("#")) { continue }
  $p = $line.Split(","); $im = [System.Drawing.Image]::FromFile($p[1]); $k = [Math]::Min([double]$p[4] / $im.Width, [double]$p[5] / $im.Height); $w0 = $im.Width * $k; $im.Dispose()
  $rg = if ($p.Length -gt 6) { [double]$p[6] } else { 20 }
  $res = [Reg]::Find($p[1], [double]$p[2], [double]$p[3], $w0, $rg, 0.8, 1.24)
  "{0,-14} start {1},{2} w{3:F0}  ->  cx,cy,w,h,ncc = {4}" -f $p[0], $p[2], $p[3], $w0, $res }
