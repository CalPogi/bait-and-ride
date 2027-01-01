# Uploads PNGs to Roblox through Studio's MCP server (open_cloud_invoke -> Assets API), then polls each
# operation for the asset id. Results are merged into -OutFile (names already in it are skipped).
#   upload.ps1 -Dir <folder of pngs>                    (icons; ids -> icon-ids.json)
#   upload.ps1 -Manifest assets/art/ui/layers-manifest.json -OutFile assets/art/ui/layer-asset-ids.json
#       (ui-match layers; skips names that already have an id in Ui/Icons.luau)
param([string[]]$Names, [int]$Limit = 0, [string]$AssetType = "Image", [string]$Dir, [string]$Manifest, [string]$OutFile,
  [string]$Studio = "a28466ff-e2a5-4b4a-b285-ecfd2416fb54")
$studio = $Studio
$userId = "7036320780"
$root = (Resolve-Path "$PSScriptRoot\..\..").Path
$outFile = if ($OutFile) { [IO.Path]::GetFullPath((Join-Path $root $OutFile)) } else { Join-Path $PSScriptRoot "icon-ids.json" }
$log = Join-Path $PSScriptRoot "upload.log"
function Write-Log([string]$s) { Add-Content -Path $log -Value ((Get-Date -Format "HH:mm:ss") + " " + $s.Substring(0, [Math]::Min(600, $s.Length))) }

$ids = @{}
if (Test-Path $outFile) { (Get-Content $outFile -Raw | ConvertFrom-Json).PSObject.Properties | ForEach-Object { $ids[$_.Name] = $_.Value } }

# the StudioMCP.exe next to the running Studio
$exePath = Join-Path (Split-Path (Get-Process RobloxStudioBeta | Select-Object -First 1).Path) "StudioMCP.exe"
$psi = New-Object System.Diagnostics.ProcessStartInfo $exePath
$psi.RedirectStandardInput = $true; $psi.RedirectStandardOutput = $true; $psi.RedirectStandardError = $true; $psi.UseShellExecute = $false
$psi.StandardOutputEncoding = [System.Text.Encoding]::UTF8
$p = [System.Diagnostics.Process]::Start($psi)
$null = $p.StandardError.ReadToEndAsync()
function Send($obj) { $p.StandardInput.WriteLine(($obj | ConvertTo-Json -Depth 20 -Compress)); $p.StandardInput.Flush() }
$script:pending = $null
function Read-Response([int]$id, [int]$seconds) {
	$deadline = (Get-Date).AddSeconds($seconds)
	while ((Get-Date) -lt $deadline) {
		if ($null -eq $script:pending) { $script:pending = $p.StandardOutput.ReadLineAsync() }
		if ($script:pending.Wait(500)) {
			$line = $script:pending.Result; $script:pending = $null
			if ($null -eq $line) { return $null }
			try { $msg = $line | ConvertFrom-Json } catch { continue }
			if ($msg.method -and $null -ne $msg.id) { Send @{ jsonrpc = "2.0"; id = $msg.id; result = @{} }; continue }
			if ($msg.id -eq $id) { return $msg }
		}
	}
	return $null
}
$script:nextId = 100
function Call-Tool([string]$name, $arguments, [int]$timeout = 60) {
	$script:nextId++
	Send @{ jsonrpc = "2.0"; id = $script:nextId; method = "tools/call"; params = @{ name = $name; arguments = $arguments } }
	$res = Read-Response $script:nextId $timeout
	if ($null -eq $res) { return "(timeout)" }
	if ($res.error) { return "ERROR " + ($res.error | ConvertTo-Json -Compress -Depth 10) }
	return ($res.result.content | ForEach-Object { $_.text }) -join "`n"
}

Send @{ jsonrpc = "2.0"; id = 1; method = "initialize"; params = @{ protocolVersion = "2024-11-05"; capabilities = @{}; clientInfo = @{ name = "bait-and-ride-uploader"; version = "1" } } }
$null = Read-Response 1 15
Send @{ jsonrpc = "2.0"; method = "notifications/initialized" }
Start-Sleep -Seconds 8

if ($Manifest) {
	$known = [regex]::Matches([IO.File]::ReadAllText("$root\game\src\client\Ui\Icons.luau"), '\["([^"]+)"\]\s*=') | ForEach-Object { $_.Groups[1].Value }
	$files = (Get-Content (Join-Path $root $Manifest) -Raw | ConvertFrom-Json) | Where-Object { -not $_.from -and $known -notcontains $_.name } |
		ForEach-Object { [pscustomobject]@{ BaseName = $_.name; FullName = (Join-Path $root $_.path) } }
} else { $files = Get-ChildItem $Dir -Filter *.png | Sort-Object Name }
if ($Names) { $files = $files | Where-Object { $Names -contains $_.BaseName } }
$files = @($files | Where-Object { -not $ids.ContainsKey($_.BaseName) })
"to upload: $($files.Count)"
if ($Limit -gt 0) { $files = $files | Select-Object -First $Limit }

$ops = @{}
foreach ($f in $files) {
	$name = $f.BaseName
	$body = @{ request = @{ assetType = $AssetType; displayName = "BaitRide_$name"; description = "Bait & Ride UI: $name"; creationContext = @{ creator = @{ userId = $userId } } } } | ConvertTo-Json -Depth 10 -Compress
	$r = Call-Tool "open_cloud_invoke" @{ method = "POST"; endpoint = "/assets/v1/assets"; body = $body; files = @(@{ name = "fileContent"; path = ($f.FullName -replace "\\", "/"); contentType = "image/png" }); scopes = @("asset:read", "asset:write"); studio_id = $studio } 90
	Write-Log "POST $name -> $r"
	$m = [regex]::Match($r, '"operationId"\s*:\s*"([^"]+)"')
	if (-not $m.Success) { $m = [regex]::Match($r, 'operations/([0-9a-fA-F-]+)') }
	if ($m.Success) { $ops[$name] = $m.Groups[1].Value; "queued $name" } else { "FAILED $name : $($r.Substring(0, [Math]::Min(300, $r.Length)))" }
}

# Poll operations until each has an asset id (or give up after ~2 minutes per round).
for ($round = 0; $round -lt 12 -and $ops.Count -gt 0; $round++) {
	Start-Sleep -Seconds 5
	foreach ($name in @($ops.Keys)) {
		$r = Call-Tool "open_cloud_invoke" @{ method = "GET"; endpoint = "/assets/v1/operations/$($ops[$name])"; scopes = @("asset:read"); studio_id = $studio } 60
		$a = [regex]::Match($r, '"assetId"\s*:\s*"?(\d+)')
		if ($a.Success) { $ids[$name] = $a.Groups[1].Value; $ops.Remove($name); "done $name = $($a.Groups[1].Value)"; Write-Log "OP $name -> $($a.Groups[1].Value)" }
		elseif ($r -match '"done"\s*:\s*true') { Write-Log "OP $name done without id: $r"; "NOID $name : $($r.Substring(0, [Math]::Min(300, $r.Length)))"; $ops.Remove($name) }
	}
	[IO.File]::WriteAllText($outFile, ($ids | ConvertTo-Json), (New-Object Text.UTF8Encoding $false))
}
foreach ($name in $ops.Keys) { "PENDING $name (operation $($ops[$name]))" }
[IO.File]::WriteAllText($outFile, ($ids | ConvertTo-Json), (New-Object Text.UTF8Encoding $false))
"total ids: $($ids.Count)"
try { $p.Kill() } catch {}
