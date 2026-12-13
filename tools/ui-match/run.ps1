# Builds an MCP request list and runs it. Steps: "play", "stop", "state", "console", "shot:<id>", "lua:<Client|Server|Edit>:<file>"
param([string[]]$Steps, [int]$Timeout = 120)
$studio = "6637a5e7-168c-4a1b-a98d-0ba319d4843f"
$reqs = @()
foreach ($s in $Steps) {
	if ($s -eq "play") { $reqs += @{ method = "tools/call"; params = @{ name = "start_stop_play"; arguments = @{ is_start = $true; studio_id = $studio } } } }
	elseif ($s -eq "stop") { $reqs += @{ method = "tools/call"; params = @{ name = "start_stop_play"; arguments = @{ is_start = $false; studio_id = $studio } } } }
	elseif ($s -eq "state") { $reqs += @{ method = "tools/call"; params = @{ name = "get_studio_state"; arguments = @{ studio_id = $studio } } } }
	elseif ($s -eq "console") { $reqs += @{ method = "tools/call"; params = @{ name = "get_console_output"; arguments = @{ studio_id = $studio } } } }
	elseif ($s -like "shot:*") { $reqs += @{ method = "tools/call"; params = @{ name = "screen_capture"; arguments = @{ capture_id = $s.Substring(5); studio_id = $studio } } } }
	elseif ($s -like "lua:*") {
		$parts = $s.Split(":", 3)
		$code = [System.IO.File]::ReadAllText($parts[2])
		$reqs += @{ method = "tools/call"; params = @{ name = "execute_luau"; arguments = @{ code = $code; datamodel_type = $parts[1]; studio_id = $studio } } }
	}
}
$file = Join-Path $PSScriptRoot "steps.json"
ConvertTo-Json -InputObject $reqs -Depth 10 | Set-Content -Path $file -Encoding utf8
& (Join-Path $PSScriptRoot "mcp.ps1") -Requests $file -Timeout $Timeout -Warmup 8

