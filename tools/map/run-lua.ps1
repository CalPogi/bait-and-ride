# Runs a Luau file in the open Studio place (for scripts too long to paste).
# Usage: run-lua.ps1 -Studio <id from list_roblox_studios> -File <path> [-Model Edit|Client|Server]
param([Parameter(Mandatory)][string]$Studio, [Parameter(Mandatory)][string]$File, [string]$Model = "Edit", [int]$Timeout = 180)
$req = @(@{ method = "tools/call"; params = @{ name = "execute_luau"; arguments = @{ code = [IO.File]::ReadAllText($File); datamodel_type = $Model; studio_id = $Studio } } })
$tmp = [IO.Path]::GetTempFileName()
[IO.File]::WriteAllText($tmp, (ConvertTo-Json -InputObject $req -Depth 10))
& (Join-Path $PSScriptRoot "..\ui-match\mcp.ps1") -Requests $tmp -Timeout $Timeout
Remove-Item $tmp
