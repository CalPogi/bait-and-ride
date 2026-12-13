# Trims transparent margins from PNGs (alpha > 24 counts as content) and pads to a square.
#   trim.ps1 -Files a.png,b.png [-Size 512]
param([string[]]$Files, [int]$Size = 512)
Add-Type -AssemblyName System.Drawing
foreach ($f in $Files) {
	$b = [System.Drawing.Bitmap]::FromFile($f)
	$r = New-Object System.Drawing.Rectangle 0, 0, $b.Width, $b.Height
	$d = $b.LockBits($r, [System.Drawing.Imaging.ImageLockMode]::ReadOnly, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
	$n = $b.Width * $b.Height * 4
	$p = New-Object byte[] $n
	[System.Runtime.InteropServices.Marshal]::Copy($d.Scan0, $p, 0, $n)
	$b.UnlockBits($d)
	$x0 = $b.Width; $y0 = $b.Height; $x1 = -1; $y1 = -1
	for ($y = 0; $y -lt $b.Height; $y += 2) {
		$row = $y * $b.Width * 4
		for ($x = 0; $x -lt $b.Width; $x += 2) {
			if ($p[$row + $x * 4 + 3] -gt 24) {
				if ($x -lt $x0) { $x0 = $x }
				if ($x -gt $x1) { $x1 = $x }
				if ($y -lt $y0) { $y0 = $y }
				if ($y -gt $y1) { $y1 = $y }
			}
		}
	}
	$w = $x1 - $x0 + 3
	$h = $y1 - $y0 + 3
	$side = [Math]::Max($w, $h)
	$s = $Size / $side
	$dw = [int]($w * $s); $dh = [int]($h * $s)
	$dx = [int](($Size - $dw) / 2); $dy = [int](($Size - $dh) / 2)
	$out = New-Object System.Drawing.Bitmap $Size, $Size, ([System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
	$g = [System.Drawing.Graphics]::FromImage($out)
	$g.InterpolationMode = "HighQualityBicubic"
	$g.PixelOffsetMode = "HighQuality"
	$dst = New-Object System.Drawing.Rectangle $dx, $dy, $dw, $dh
	$srcR = New-Object System.Drawing.Rectangle $x0, $y0, $w, $h
	$g.DrawImage($b, $dst, $srcR, [System.Drawing.GraphicsUnit]::Pixel)
	$g.Dispose()
	$b.Dispose()
	$out.Save($f, [System.Drawing.Imaging.ImageFormat]::Png)
	$out.Dispose()
	"$([IO.Path]::GetFileName($f)) content ${w}x${h}"
}
