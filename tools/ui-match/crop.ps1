# Cuts a screenshot into overlapping tiles (or named regions) and upscales them so small pixel
# defects are visible.
# Usage: crop.ps1 -Src <image> -Name <prefix> [-Cols 2] [-Rows 2] [-Scale 2]
#        crop.ps1 -Src <image> -Name <prefix> -Regions "x,y,w,h;x,y,w,h" [-Scale 2]
param([string]$Src, [string]$Name, [int]$Cols = 2, [int]$Rows = 2, [double]$Scale = 2, [string]$Regions = "")
Add-Type -AssemblyName System.Drawing
$img = [System.Drawing.Image]::FromFile($Src)
$out = Join-Path $PSScriptRoot "crops"
New-Item -ItemType Directory -Force $out | Out-Null

function Save-Crop([int]$x, [int]$y, [int]$w, [int]$h, [string]$file) {
	$w = [Math]::Min($img.Width - $x, $w); $h = [Math]::Min($img.Height - $y, $h)
	$bmp = New-Object System.Drawing.Bitmap ([int]($w * $Scale)), ([int]($h * $Scale))
	$g = [System.Drawing.Graphics]::FromImage($bmp)
	$g.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::NearestNeighbor
	$g.PixelOffsetMode = [System.Drawing.Drawing2D.PixelOffsetMode]::Half
	$g.DrawImage($img, (New-Object System.Drawing.Rectangle 0, 0, $bmp.Width, $bmp.Height), (New-Object System.Drawing.Rectangle $x, $y, $w, $h), [System.Drawing.GraphicsUnit]::Pixel)
	$bmp.Save($file, [System.Drawing.Imaging.ImageFormat]::Png)
	$g.Dispose(); $bmp.Dispose()
	$file
}

if ($Regions -ne "") {
	$i = 0
	foreach ($r in $Regions.Split(";")) {
		$v = $r.Split(",") | ForEach-Object { [int]$_ }
		Save-Crop $v[0] $v[1] $v[2] $v[3] (Join-Path $out "$Name-$i.png")
		$i++
	}
} else {
	$tw = [int]($img.Width / $Cols); $th = [int]($img.Height / $Rows); $ov = 40
	for ($r = 0; $r -lt $Rows; $r++) {
		for ($c = 0; $c -lt $Cols; $c++) {
			$x = [Math]::Max(0, $c * $tw - $ov); $y = [Math]::Max(0, $r * $th - $ov)
			Save-Crop $x $y ($tw + 2 * $ov) ($th + 2 * $ov) (Join-Path $out "$Name-r$r-c$c.png")
		}
	}
}
$img.Dispose()
