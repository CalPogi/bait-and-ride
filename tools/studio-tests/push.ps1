# Pushes repo Luau files into the open place (Edit mode) through Studio's MCP: sets each script's Source,
# creating a missing ModuleScript. Only the files named are touched, so other sessions' work in the place is safe.
#   push.ps1 -Studio <id from list_roblox_studios> game/src/client/Controllers/Hud.luau game/src/shared/CastZone.luau ...
# Paths map like default.project.json: src/client -> StarterPlayerScripts.Client, src/server ->
# ServerScriptService.Server, src/shared -> ReplicatedStorage.Shared.
[CmdletBinding(PositionalBinding = $false)]
param([Parameter(ValueFromRemainingArguments = $true)][string[]]$Files, [Parameter(Mandatory = $true)][string]$Studio)
$root = (Resolve-Path "$PSScriptRoot\..\..").Path
$lua = @('local roots = { client = game:GetService("StarterPlayer").StarterPlayerScripts:WaitForChild("Client"),',
  '  server = game:GetService("ServerScriptService"):WaitForChild("Server"), shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared") }',
  'local done = {}',
  'local function put(top, parts, src)',
  '  local node = roots[top]',
  '  for i = 1, #parts - 1 do node = node:FindFirstChild(parts[i]) or (function() local f = Instance.new("Folder"); f.Name = parts[i]; f.Parent = node; return f end)() end',
  '  if #parts == 0 then roots[top].Source = src; table.insert(done, roots[top]:GetFullName()); return end
  local name = parts[#parts]; local s = node:FindFirstChild(name)',
  '  if not s then s = Instance.new("ModuleScript"); s.Name = name; s.Parent = node end',
  '  s.Source = src; table.insert(done, s:GetFullName())',
  'end')
foreach ($f in $Files) {
  $rel = $f.Replace('\', '/') -replace '^game/src/', ''
  $top, $rest = $rel.Split('/', 2)
  $parts = ($rest -replace '\.luau$', '').Split('/') | ForEach-Object { $_ -replace '\.(client|server)$', '' }
  if (@($parts)[-1] -eq 'init') { $parts = @(@($parts) | Where-Object { $_ -ne 'init' }) } # init.luau is the folder's own script: name it before its children
  $src = [IO.File]::ReadAllText((Join-Path $root $f)).Replace("`r`n", "`n")
  $eq = '='; while ($src.Contains("]$eq]")) { $eq += '=' }
  $list = ($parts | ForEach-Object { '"' + $_ + '"' }) -join ', '
  $lua += 'put("' + $top + '", {' + $list + '}, [' + $eq + '[' + $src + ']' + $eq + '])'
}
$lua += 'return table.concat(done, ", ")'
$req = Join-Path $env:TEMP "push-req.json"
$code = $lua -join "`n"
ConvertTo-Json -Depth 10 -InputObject @(@{ method = "tools/call"; params = @{ name = "execute_luau"; arguments = @{ code = $code; datamodel_type = "Edit"; studio_id = $Studio } } }) |
  ForEach-Object { [IO.File]::WriteAllText($req, $_, (New-Object Text.UTF8Encoding $false)) }
& "$root\tools\ui-match\mcp.ps1" -Requests $req -Timeout 90 -Warmup 15
