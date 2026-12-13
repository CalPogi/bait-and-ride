# Render concept screens to PNG with headless Edge (WebGL via SwiftShader).
# Usage:  .\render.ps1 bait            -> out\bait.png
#         .\render.ps1 bait ui-kit     -> several
#         .\render.ps1 -Height 1300 roster   -> taller board
param([int]$Height = 1000, [Parameter(ValueFromRemainingArguments = $true)][string[]]$Screens)

$root = $PSScriptRoot
$edge = "${env:ProgramFiles(x86)}\Microsoft\Edge\Application\msedge.exe"
$profile = Join-Path $env:TEMP 'fishing-render-profile'
New-Item -ItemType Directory -Force (Join-Path $root 'out') | Out-Null

foreach ($s in $Screens) {
  $html = Join-Path $root "screens\$s.html"
  $png = Join-Path $root "out\$s.png"
  if (-not (Test-Path $html)) { Write-Warning "missing $html"; continue }
  if (Test-Path $png) { Remove-Item $png -Confirm:$false }
  $url = 'file:///' + ($html -replace '\\', '/')
  & $edge --headless=new --allow-file-access-from-files --enable-unsafe-swiftshader --use-angle=swiftshader --hide-scrollbars `
    --force-device-scale-factor=1 --user-data-dir="$profile" --window-size=1600,$Height `
    --virtual-time-budget=20000 --screenshot="$png" $url 2>$null | Out-Null
  if (Test-Path $png) { "rendered $s" } else { Write-Warning "failed $s" }
}
