# Renders each string as white FredokaOne text with a dark outline on transparent, for registration.
param([string]$OutDir, [string[]]$Items)
Add-Type -AssemblyName System.Drawing
$ff = (New-Object System.Drawing.Text.PrivateFontCollection); $ff.AddFontFile((Get-ChildItem "$env:LOCALAPPDATA\Roblox\Versions" -Recurse -Filter "FredokaOne-Regular.ttf" | Select-Object -First 1).FullName); $fam = $ff.Families[0]
foreach ($it in $Items) { $name, $t = $it.Split("|")
  $size = 80; $pen = 14; $p = New-Object System.Drawing.Drawing2D.GraphicsPath; $p.AddString($t, $fam, 0, $size, (New-Object System.Drawing.PointF 0,0), [System.Drawing.StringFormat]::GenericTypographic)
  $r = $p.GetBounds(); $w = [int]($r.Width + $pen + 2); $h = [int]($r.Height + $pen + 2)
  $m = New-Object System.Drawing.Drawing2D.Matrix; $m.Translate(-$r.X + $pen / 2 + 1, -$r.Y + $pen / 2 + 1); $p.Transform($m)
  $b = New-Object System.Drawing.Bitmap $w, $h; $g = [System.Drawing.Graphics]::FromImage($b); $g.SmoothingMode = 'AntiAlias'
  $pn = New-Object System.Drawing.Pen ([System.Drawing.Color]::FromArgb(40,28,22)), $pen; $pn.LineJoin = 'Round'; $g.DrawPath($pn, $p); $g.FillPath([System.Drawing.Brushes]::White, $p)
  $g.Dispose(); $b.Save("$OutDir\$name.png"); $b.Dispose(); $p.Dispose() }
"ok"
