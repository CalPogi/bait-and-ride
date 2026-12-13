param([string]$Src, [string]$Out, [int]$Cols = 8, [int]$Rows = 5, [int]$Cell = 170, [string]$Filter = "*.png", [string[]]$Names, [switch]$NoLabel, [string]$Bg = "466E82")
Add-Type -AssemblyName System.Drawing
if ($Names) { $files = @($Names | ForEach-Object { Get-Item (Join-Path $Src "$_.png") }) }
else { $files = Get-ChildItem -Path $Src -Filter $Filter -File | Sort-Object Name }
$per = $Cols * $Rows
$labelH = if ($NoLabel) { 0 } else { 22 }
$sheets = [math]::Ceiling($files.Count / $per)
$font = New-Object System.Drawing.Font("Segoe UI", 9)
for ($s = 0; $s -lt $sheets; $s++) {
  $bmp = New-Object System.Drawing.Bitmap ($Cols * $Cell), ($Rows * ($Cell + $labelH))
  $g = [System.Drawing.Graphics]::FromImage($bmp)
  $g.InterpolationMode = "HighQualityBicubic"
  $g.Clear([System.Drawing.ColorTranslator]::FromHtml("#$Bg"))
  for ($i = 0; $i -lt $per; $i++) {
    $idx = $s * $per + $i
    if ($idx -ge $files.Count) { break }
    $f = $files[$idx]
    $x = ($i % $Cols) * $Cell; $y = [math]::Floor($i / $Cols) * ($Cell + $labelH)
    try {
      $img = [System.Drawing.Image]::FromFile($f.FullName)
      $sc = [math]::Min(($Cell - 10) / $img.Width, ($Cell - 10) / $img.Height)
      $w = [int]($img.Width * $sc); $h = [int]($img.Height * $sc)
      $g.DrawImage($img, $x + ($Cell - $w) / 2, $y + ($Cell - $h) / 2, $w, $h)
      $img.Dispose()
    } catch {}
    if (-not $NoLabel) { $g.DrawString(("{0} {1}" -f ($idx + 1), $f.BaseName), $font, [System.Drawing.Brushes]::White, $x + 3, $y + $Cell + 2) }
  }
  $g.Dispose()
  $p = "{0}-{1}.png" -f $Out, ($s + 1)
  $bmp.Save($p, [System.Drawing.Imaging.ImageFormat]::Png); $bmp.Dispose()
  Write-Output $p
}
