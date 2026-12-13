param($Src, $OutDir, $Boxes)
Add-Type -AssemblyName System.Drawing
$L = Resolve-Path "$PSScriptRoot\..\..\assets\art\ui\layers"
New-Item -ItemType Directory -Force $OutDir | Out-Null
$s = [System.Drawing.Bitmap]::FromFile($Src)
foreach ($b in $Boxes) { $r = New-Object System.Drawing.Rectangle $b[1], $b[2], $b[3], $b[4]; $c = $s.Clone($r, $s.PixelFormat); $c.Save("$OutDir\$($b[0]).png"); $c.Dispose()
  & "$PSScriptRoot\magkey.ps1" -Src "$OutDir\$($b[0]).png" -Dst "$L\$($b[0]).png" -Trim | Out-Null
  $k = [System.Drawing.Bitmap]::FromFile("$L\$($b[0]).png"); "{0} {1}x{2}" -f $b[0], $k.Width, $k.Height; $k.Dispose() }
$s.Dispose()