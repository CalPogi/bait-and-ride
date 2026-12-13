# Takes a Studio screenshot over MCP and saves every returned image to shots\<name>-N.png
param([string]$Name = "hud")
$studio = "6637a5e7-168c-4a1b-a98d-0ba319d4843f"
$exePath = Join-Path $env:LOCALAPPDATA "Roblox\Versions\version-8d7a1009c17e4ff8\StudioMCP.exe"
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
Send @{ jsonrpc = "2.0"; id = 1; method = "initialize"; params = @{ protocolVersion = "2024-11-05"; capabilities = @{}; clientInfo = @{ name = "shot"; version = "1" } } }
$null = Read-Response 1 15
Send @{ jsonrpc = "2.0"; method = "notifications/initialized" }
Start-Sleep -Seconds 8
Send @{ jsonrpc = "2.0"; id = 2; method = "tools/call"; params = @{ name = "screen_capture"; arguments = @{ capture_id = $Name; studio_id = $studio } } }
$res = Read-Response 2 60
$dir = Join-Path $PSScriptRoot "shots"; New-Item -ItemType Directory -Force $dir | Out-Null
$n = 0
if ($res -and $res.result) {
	foreach ($c in $res.result.content) {
		if ($c.type -eq "image") { $n++; $f = Join-Path $dir "$Name-$n.png"; [IO.File]::WriteAllBytes($f, [Convert]::FromBase64String($c.data)); "saved $f" }
		elseif ($c.text) { "text: " + $c.text.Substring(0, [Math]::Min(300, $c.text.Length)) }
	}
} else { "no result: " + ($res | ConvertTo-Json -Depth 5 -Compress) }
try { $p.Kill() } catch {}
