# Minimal stdio MCP client for Roblox Studio's MCP server.
# Usage: mcp.ps1 -Requests <json file with an array of {method, params}> [-Timeout 60] [-Warmup 6]
# Logs all traffic to mcp-raw.log and answers server-to-client requests so the server never waits on us.
# -ImageDir: images a tool returns (screen_capture) are saved there, named after its capture_id.
param([string]$Requests, [int]$Timeout = 60, [int]$Warmup = 6, [string]$ImageDir)

$log = Join-Path $PSScriptRoot "mcp-raw.log"
function Write-Log([string]$s) { Add-Content -Path $log -Value ((Get-Date -Format "HH:mm:ss.fff") + " " + $s.Substring(0, [Math]::Min(500, $s.Length))) }

# the StudioMCP.exe next to the running Studio
$exePath = Join-Path (Split-Path (Get-Process RobloxStudioBeta | Select-Object -First 1).Path) "StudioMCP.exe"
$psi = New-Object System.Diagnostics.ProcessStartInfo $exePath
$psi.RedirectStandardInput = $true; $psi.RedirectStandardOutput = $true; $psi.RedirectStandardError = $true; $psi.UseShellExecute = $false
$psi.StandardOutputEncoding = [System.Text.Encoding]::UTF8
$p = [System.Diagnostics.Process]::Start($psi)
$errTask = $p.StandardError.ReadToEndAsync()

function Send($obj) {
	$j = $obj | ConvertTo-Json -Depth 20 -Compress
	# stdin is not UTF-8 in PowerShell 5.1, so send non-ASCII escaped
	$j = [regex]::Replace($j, "[^\x00-\x7F]", { param($m) "\u{0:x4}" -f [int][char]$m.Value })
	Write-Log (">> " + $j)
	$p.StandardInput.WriteLine($j); $p.StandardInput.Flush()
}

$script:pending = $null
function Read-Response([int]$id, [int]$seconds) {
	$deadline = (Get-Date).AddSeconds($seconds)
	while ((Get-Date) -lt $deadline) {
		if ($null -eq $script:pending) { $script:pending = $p.StandardOutput.ReadLineAsync() }
		if ($script:pending.Wait(500)) {
			$line = $script:pending.Result; $script:pending = $null
			if ($null -eq $line) { Write-Log "<< (server closed stdout)"; return $null }
			Write-Log ("<< " + $line)
			try { $msg = $line | ConvertFrom-Json } catch { continue }
			if ($msg.method -and $null -ne $msg.id) {
				# A request from the server (ping, roots, elicitation): answer it.
				$result = @{}
				if ($msg.method -eq "roots/list") { $result = @{ roots = @() } }
				elseif ($msg.method -like "elicitation*") { $result = @{ action = "accept"; content = @{} } }
				Send @{ jsonrpc = "2.0"; id = $msg.id; result = $result }
				continue
			}
			if ($msg.id -eq $id) { return $msg }
		}
	}
	Write-Log "-- timeout waiting for id $id"
	return $null
}

Send @{ jsonrpc = "2.0"; id = 1; method = "initialize"; params = @{ protocolVersion = "2024-11-05"; capabilities = @{ roots = @{}; elicitation = @{} }; clientInfo = @{ name = "bait-and-ride-tester"; version = "1" } } }
$null = Read-Response 1 15
Send @{ jsonrpc = "2.0"; method = "notifications/initialized" }
Start-Sleep -Seconds $Warmup

$reqs = [IO.File]::ReadAllText($Requests) | ConvertFrom-Json  # UTF-8
$id = 10
foreach ($r in $reqs) {
	$id++
	$params = if ($r.params) { $r.params } else { @{} }
	Send @{ jsonrpc = "2.0"; id = $id; method = $r.method; params = $params }
	$res = Read-Response $id $Timeout
	"=== $($r.method) $(if ($r.params.name) { $r.params.name })"
	if ($null -eq $res) { "(no response within $Timeout s)" }
	elseif ($res.error) { "ERROR: " + ($res.error | ConvertTo-Json -Depth 10 -Compress) }
	elseif ($res.result.content) { foreach ($c in $res.result.content) { if ($c.type -eq "image" -and $ImageDir) { New-Item -ItemType Directory -Force $ImageDir | Out-Null; $file = Join-Path $ImageDir ($r.params.arguments.capture_id + "." + ($c.mimeType -replace "image/", "")); [IO.File]::WriteAllBytes($file, [Convert]::FromBase64String($c.data)); "saved $file" } else { $c.text } } }
	else { $res.result | ConvertTo-Json -Depth 10 }
}
try { $p.Kill() } catch {}
if ($errTask.Wait(1000)) { $e = $errTask.Result; if ($e) { Write-Log ("stderr: " + $e) } }
