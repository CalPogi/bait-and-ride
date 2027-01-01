# Prepares the ui-match layers for the game and writes game/src/client/Ui/Layers.luau.
#   make-layers.ps1 -Prepare -Paths <file listing every png the mocks load>
#       Bakes the fx layers (fx-glint, fx-glow, fx-rays), writes a <=1024 px copy of any
#       layer that is bigger (Roblox shrinks those on upload anyway) to assets/art/ui/layers-1024, measures
#       each file as uploaded (size + opaque bounds, alpha > 128) and writes assets/art/ui/layers-manifest.json.
#   make-layers.ps1 -Lua
#       Joins the manifest with the asset ids (assets/art/ui/layer-asset-ids.json, then Ui/Icons.luau for
#       item icons that were uploaded before) and writes game/src/client/Ui/Layers.luau.
# List the pngs the mocks load by running them with $env:LAYER_LOG set (mock-lib's Img logs each path).
param([switch]$Prepare, [switch]$Lua, [string]$Paths)
Add-Type -AssemblyName System.Drawing
$root = (Resolve-Path "$PSScriptRoot\..\..").Path
$ui = "$root\assets\art\ui"; $manifest = "$ui\layers-manifest.json"; $idsFile = "$ui\layer-asset-ids.json"
$utf8 = New-Object Text.UTF8Encoding $false

function Bounds([System.Drawing.Bitmap]$bm) {
  $r = New-Object System.Drawing.Rectangle 0, 0, $bm.Width, $bm.Height
  $d = $bm.LockBits($r, 'ReadOnly', [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
  $bytes = New-Object byte[] ($d.Stride * $bm.Height); [Runtime.InteropServices.Marshal]::Copy($d.Scan0, $bytes, 0, $bytes.Length); $bm.UnlockBits($d)
  $x0 = $bm.Width; $y0 = $bm.Height; $x1 = -1; $y1 = -1
  for ($y = 0; $y -lt $bm.Height; $y++) { $row = $y * $d.Stride
    for ($x = 0; $x -lt $bm.Width; $x++) { if ($bytes[$row + $x * 4 + 3] -gt 128) { if ($x -lt $x0) { $x0 = $x }; if ($x -gt $x1) { $x1 = $x }; if ($y -lt $y0) { $y0 = $y }; if ($y -gt $y1) { $y1 = $y } } } }
  if ($x1 -lt 0) { return @(0, 0, $bm.Width, $bm.Height) }
  @($x0, $y0, ($x1 - $x0 + 1), ($y1 - $y0 + 1)) }

function Shrink([string]$src, [string]$dst) {
  $im = [System.Drawing.Image]::FromFile($src); $k = 1024 / [Math]::Max($im.Width, $im.Height)
  $w = [int][Math]::Round($im.Width * $k); $h = [int][Math]::Round($im.Height * $k)
  $bm = New-Object System.Drawing.Bitmap $w, $h; $g = [System.Drawing.Graphics]::FromImage($bm)
  $g.InterpolationMode = 'HighQualityBicubic'; $g.PixelOffsetMode = 'HighQuality'; $g.CompositingMode = 'SourceCopy'
  $ia = New-Object System.Drawing.Imaging.ImageAttributes; $ia.SetWrapMode('TileFlipXY')
  $g.DrawImage($im, (New-Object System.Drawing.Rectangle 0, 0, $w, $h), 0, 0, $im.Width, $im.Height, 'Pixel', $ia)
  $g.Dispose(); $im.Dispose(); $bm.Save($dst); $bm.Dispose() }

if ($Prepare) {
  # --- fx layers, baked with the same mock-lib code the mocks use
  $fx = "$ui\fx"; New-Item -ItemType Directory -Force $fx, "$ui\layers-1024" | Out-Null
  # fx-glow / fx-rays: the two halves of mock-lib's Shine, each a circle filling 1024 px that fades to nothing
  # at its edge (same ShineBrush colours). Canvas.shine stretches the glow onto each screen's ellipse and
  # turns the rays, so they are centred on (512, 512).
  $bmp = New-Object System.Drawing.Bitmap 1024, 1024; $g = [System.Drawing.Graphics]::FromImage($bmp); $g.SmoothingMode = 'AntiAlias'
  . "$PSScriptRoot\mock-lib.ps1"
  $el = New-Object System.Drawing.Drawing2D.GraphicsPath; $el.AddEllipse(0, 0, 1024, 1024)
  $g.FillPath((ShineBrush $el 512 512 150 200 0.66), $el); $g.Dispose(); $bmp.Save("$fx\fx-glow.png"); $bmp.Dispose()
  $bmp = New-Object System.Drawing.Bitmap 1024, 1024; $g = [System.Drawing.Graphics]::FromImage($bmp); $g.SmoothingMode = 'AntiAlias'
  $wp = New-Object System.Drawing.Drawing2D.GraphicsPath; $n = 18; $h = [math]::PI / $n * 0.42
  for ($i = 0; $i -lt $n; $i++) { $a = 2 * [math]::PI * $i / $n + 0.1
    $wp.AddPolygon([System.Drawing.PointF[]]@((New-Object System.Drawing.PointF 512, 512),
      (New-Object System.Drawing.PointF (512 + 1024 * [math]::Cos($a - $h)), (512 + 1024 * [math]::Sin($a - $h))),
      (New-Object System.Drawing.PointF (512 + 1024 * [math]::Cos($a + $h)), (512 + 1024 * [math]::Sin($a + $h))))) }
  $g.SetClip($wp); $g.FillPath((ShineBrush $el 512 512 170 235 0.66), $el); $g.Dispose(); $bmp.Save("$fx\fx-rays.png"); $bmp.Dispose()
  # fx-glint: Glint at w 100 on a 170 px square (halo radius 0.85 w)
  $bmp = New-Object System.Drawing.Bitmap 170, 170; $g = [System.Drawing.Graphics]::FromImage($bmp); $g.SmoothingMode = 'AntiAlias'; $g.InterpolationMode = 'HighQualityBicubic'
  . "$PSScriptRoot\mock-lib.ps1"; Glint 85 85 100; $g.Dispose(); $bmp.Save("$fx\fx-glint.png"); $bmp.Dispose()

  $files = @(Get-Content $Paths | Where-Object { $_ }) + @("$fx\fx-glint.png", "$fx\fx-glow.png", "$fx\fx-rays.png")
  $out = @()
  foreach ($p in $files) { if (-not [IO.Path]::IsPathRooted($p)) { $p = "$root\$p" }; $p = [IO.Path]::GetFullPath($p); $name = [IO.Path]::GetFileNameWithoutExtension($p)
    $im = [System.Drawing.Image]::FromFile($p); $big = [Math]::Max($im.Width, $im.Height) -gt 1024; $srcW = $im.Width; $srcH = $im.Height; $im.Dispose()
    $up = $p; if ($big) { $up = "$ui\layers-1024\$name.png"; Shrink $p $up }
    $bm = [System.Drawing.Bitmap]::FromFile($up); $o = Bounds $bm
    $out += [ordered]@{ name = $name; path = $up.Substring($root.Length + 1).Replace('\', '/'); w = $bm.Width; h = $bm.Height; srcW = $srcW; srcH = $srcH; o = $o }
    $bm.Dispose() }
  [IO.File]::WriteAllText($manifest, ($out | ConvertTo-Json -Depth 5), $utf8)
  "manifest: $($out.Count) layers, $(@($out | Where-Object { $_.w -ne $_.srcW }).Count) shrunk to 1024"
}

if ($Lua) {
  $m = Get-Content $manifest -Raw | ConvertFrom-Json
  $ids = @{}; if (Test-Path $idsFile) { (Get-Content $idsFile -Raw | ConvertFrom-Json).PSObject.Properties | ForEach-Object { $ids[$_.Name] = $_.Value } }
  $icons = [IO.File]::ReadAllText("$root\game\src\client\Ui\Icons.luau")
  foreach ($x in [regex]::Matches($icons, '\["([^"]+)"\]\s*=\s*"rbxassetid://(\d+)"')) { if (-not $ids.ContainsKey($x.Groups[1].Value)) { $ids[$x.Groups[1].Value] = $x.Groups[2].Value } }
  $lines = @("--!strict", "-- GENERATED by tools/ui-match/make-layers.ps1 -Lua. Do not edit by hand.",
    "-- Every image the ui-match mocks draw: uploaded asset id, size as uploaded (px) and opaque bounds",
    "-- o = { x, y, w, h } (alpha > 128) in those px. Ui/Canvas draws them at the mocks' numbers.", "",
    "export type Layer = { id: string, w: number, h: number, o: { number }, icon: boolean? } -- icon: item icon, not preloaded", "", "local Layers: { [string]: Layer } = {")
  $missing = @()
  foreach ($l in ($m | Sort-Object name)) {
    # "from": an old name drawn with another entry's picture, so the picture is uploaded once
    $key = if ($l.from) { $l.from } else { $l.name }
    if (-not $ids.ContainsKey($key)) { $missing += $l.name; continue }
    $lines += "`t[`"$($l.name)`"] = { id = `"rbxassetid://$($ids[$key])`", w = $($l.w), h = $($l.h), o = { $($l.o -join ', ') }$(if ($l.icon) { ', icon = true' }) }," }
  # Item icons uploaded earlier (Icons.luau) that no mock loads: measured from assets/art/icons so screens can draw
  # any item through Canvas too (sizes as Roblox stores them: >1024 px is scaled down, bounds with it).
  $inManifest = @{}; foreach ($l in $m) { $inManifest[$l.name] = $true }
  $extra = 0
  foreach ($x in ([regex]::Matches($icons, '\["([^"]+)"\]\s*=\s*"rbxassetid://(\d+)"') | Sort-Object { $_.Groups[1].Value })) {
    $name = $x.Groups[1].Value; $png = "$root\assets\art\icons\$name.png"
    if ($inManifest.ContainsKey($name) -or -not (Test-Path $png)) { continue }
    $bm = [System.Drawing.Bitmap]::FromFile($png); $o = Bounds $bm; $k = [Math]::Min(1, 1024 / [Math]::Max($bm.Width, $bm.Height))
    $w = [int][Math]::Round($bm.Width * $k); $h = [int][Math]::Round($bm.Height * $k); $bm.Dispose()
    $o = $o | ForEach-Object { [int][Math]::Round($_ * $k) }
    $lines += "`t[`"$name`"] = { id = `"rbxassetid://$($x.Groups[2].Value)`", w = $w, h = $h, o = { $($o -join ', ') }, icon = true },"; $extra++ }
  "icons added: $extra"
  $lines += @("}", "", "return Layers", "")
  [IO.File]::WriteAllText("$root\game\src\client\Ui\Layers.luau", ($lines -join "`n"), $utf8)
  "Layers.luau: $($m.Count - $missing.Count) layers"; if ($missing) { "MISSING ids: $($missing -join ', ')" }
}
