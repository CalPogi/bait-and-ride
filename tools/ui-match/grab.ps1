# Copies a just-downloaded file (finished or still held as .tmp by the browser) into a folder by its exact size.
#   grab.ps1 -Size 2000478 -Dest "...\kit-panel.png"
param([long]$Size, [string]$Dest)
$dl = "$env:USERPROFILE\Downloads"
for ($i = 0; $i -lt 10; $i++) {
	$f = Get-ChildItem $dl -File -Force | Where-Object { $_.Length -eq $Size -and $_.LastWriteTime -gt (Get-Date).AddMinutes(-15) } | Sort-Object LastWriteTime -Descending | Select-Object -First 1
	if ($f) { Copy-Item $f.FullName $Dest -Force; "ok $($f.Name) -> $Dest"; return }
	Start-Sleep -Milliseconds 700
}
"NOT FOUND size $Size"
