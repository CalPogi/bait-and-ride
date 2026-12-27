# Uploads fish GLBs (from roblox.py) to Roblox as Model assets through Studio's MCP server, one at a time.
#   upload.ps1 -Studio <id from list_roblox_studios> -Dir <folder of glbs> -Names clownfish        (try one first)
#   upload.ps1 -Studio <id> -Dir <folder of glbs>                                                  (all the rest)
# -Dir must be inside a folder Studio may upload from. Each id is written at once to
# assets/art/fish-model-ids.json; names already in it are skipped. Stops at the first failure.
# Uploads are permanent and go on the owner's account.
param([Parameter(Mandatory)][string]$Studio, [Parameter(Mandatory)][string]$Dir, [string[]]$Names,
  [string]$OutFile = "assets/art/fish-model-ids.json")
$userId = "7036320780"
$root = (Resolve-Path "$PSScriptRoot\..\..").Path
$outPath = [IO.Path]::GetFullPath((Join-Path $root $OutFile))
$log = Join-Path $PSScriptRoot "upload.log"
function Write-Log([string]$s) { Add-Content -Path $log -Value ((Get-Date -Format "HH:mm:ss") + " " + $s.Substring(0, [Math]::Min(600, $s.Length))) }

$ids = [ordered]@{}
if (Test-Path $outPath) { (Get-Content $outPath -Raw | ConvertFrom-Json).PSObject.Properties | ForEach-Object { $ids[$_.Name] = $_.Value } }

$files = @(Get-ChildItem $Dir -Filter *.glb | Sort-Object Name)
if ($Names) {
	$Names = @($Names | ForEach-Object { $_ -split "," } | ForEach-Object { $_.Trim() } | Where-Object { $_ })
	$lost = @($Names | Where-Object { $files.BaseName -notcontains $_ })
	if ($lost) { "FAILED no GLB for: $($lost -join ', ')"; exit 1 }
	$files = @($files | Where-Object { $Names -contains $_.BaseName })
}
$files = @($files | Where-Object { -not $ids.Contains($_.BaseName) })
"to upload: $($files.Count)"
if ($files.Count -eq 0) { exit 0 }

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
function Short([string]$s) { $s.Substring(0, [Math]::Min(400, $s.Length)) }

$failed = $false
try {
	Send @{ jsonrpc = "2.0"; id = 1; method = "initialize"; params = @{ protocolVersion = "2024-11-05"; capabilities = @{}; clientInfo = @{ name = "bait-and-ride-uploader"; version = "1" } } }
	$null = Read-Response 1 15
	Send @{ jsonrpc = "2.0"; method = "notifications/initialized" }
	Start-Sleep -Seconds 8

	foreach ($f in $files) {
		$name = $f.BaseName
		$body = @{ request = @{ assetType = "Model"; displayName = "BaitRideFish_$name"; description = "Bait & Ride fish: $name"; creationContext = @{ creator = @{ userId = $userId } } } } | ConvertTo-Json -Depth 10 -Compress
		$r = Call-Tool "open_cloud_invoke" @{ method = "POST"; endpoint = "/assets/v1/assets"; body = $body; files = @(@{ name = "fileContent"; path = ($f.FullName -replace "\\", "/"); contentType = "model/gltf-binary" }); scopes = @("asset:read", "asset:write"); studio_id = $Studio } 120
		Write-Log "POST $name -> $r"
		$m = [regex]::Match($r, '"operationId"\s*:\s*"([^"]+)"')
		if (-not $m.Success) { $m = [regex]::Match($r, 'operations/([0-9a-fA-F-]+)') }
		if (-not $m.Success) { "FAILED $name : $(Short $r)"; "After a timeout, look in the Creator Hub for BaitRideFish_$name before trying again."; $failed = $true; break }
		$op = $m.Groups[1].Value

		$asset = $null
		for ($round = 0; $round -lt 36; $round++) {
			Start-Sleep -Seconds 5
			$r = Call-Tool "open_cloud_invoke" @{ method = "GET"; endpoint = "/assets/v1/operations/$op"; scopes = @("asset:read"); studio_id = $Studio } 60
			$a = [regex]::Match($r, '"assetId"\s*:\s*"?(\d+)')
			if ($a.Success) { $asset = $a.Groups[1].Value; break }
			if ($r -match '"done"\s*:\s*true') { break }
		}
		Write-Log "OP $name $op -> $r"
		if (-not $asset) { "FAILED $name (operation $op) : $(Short $r)"; "It may still finish: check that operation, and add its id to $OutFile by hand, before trying again."; $failed = $true; break }
		$ids[$name] = $asset
		[IO.File]::WriteAllText($outPath, ($ids | ConvertTo-Json), (New-Object Text.UTF8Encoding $false))
		"done $name = $asset"
	}
} finally { try { $p.Kill() } catch {} }
"total ids: $($ids.Count)"
if ($failed) { exit 1 }
