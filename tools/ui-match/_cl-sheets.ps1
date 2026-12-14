# Cuts the Claim board into the 4 source sheets (claimA..D) for ChatGPT.
Add-Type -AssemblyName System.Drawing
$root = Resolve-Path "$PSScriptRoot\..\.."
$ref=[System.Drawing.Bitmap]::FromFile("$root\Brain\_attachments\page-ref-claim.png"); $bc="$root\assets\art\sheets\board-cuts"
function Sheet($name,$cuts){ $sh=New-Object System.Drawing.Bitmap 1536,1024; $gx=[System.Drawing.Graphics]::FromImage($sh); $gx.Clear([System.Drawing.Color]::FromArgb(255,0,255)); $gx.InterpolationMode='HighQualityBicubic'
 foreach($c in $cuts){ $w=$c[3]*$c[7]; $h=$c[4]*$c[7]; $gx.DrawImage($ref,(New-Object System.Drawing.RectangleF ([single]$c[5]),([single]$c[6]),([single]$w),([single]$h)),(New-Object System.Drawing.RectangleF ([single]$c[1]),([single]$c[2]),([single]$c[3]),([single]$c[4])),'Pixel') }
 $gx.Dispose(); $sh.Save("$bc\$name-src.png"); $sh.Dispose() }
Sheet "claimA" @(,@('frame',300,140,1060,735,36,5,1.38))
Sheet "claimB" @(@('sign',495,0,675,242,10,10,1.4), @('button',488,688,694,150,10,370,1.2), @('plank',425,343,833,74,10,580,1.1))
Sheet "claimC" @(@('c1',383,414,300,272,10,10,1.45), @('c2',693,414,296,272,465,10,1.45), @('c3',996,414,298,272,915,10,1.45), @('spl',398,262,76,76,10,440,2.5), @('spr',1207,262,76,76,230,440,2.5), @('spark',1180,115,58,60,450,440,3))
Sheet "claimD" @(@('bowl',420,420,232,194,10,10,2), @('dock',722,420,253,192,500,10,2), @('palm',556,76,204,166,1020,10,2), @('bag',1018,425,244,189,10,420,2), @('map',555,698,170,124,520,420,2))
$ref.Dispose(); "ok"
