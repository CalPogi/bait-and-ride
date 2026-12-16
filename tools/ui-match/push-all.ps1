# Builds push-all.luau: sets Source for every game/src .luau file in the open place (Edit mode),
# creating folders/ModuleScripts that don't exist yet. Mirrors default.project.json.
$root = [IO.Path]::GetFullPath("$PSScriptRoot\..\..\game\src")
$map = @{ "shared" = 'game:GetService("ReplicatedStorage")'; "server" = 'game:GetService("ServerScriptService")'; "client" = 'game:GetService("StarterPlayer"):WaitForChild("StarterPlayerScripts")' }
$top = @{ "shared" = "Shared"; "server" = "Server"; "client" = "Client" }
$eq = "=" * 8
$lines = @(
	'local out = {}',
	'local function child(parent, name, class) local c = parent:FindFirstChild(name) if not c then c = Instance.new(class) c.Name = name c.Parent = parent table.insert(out, "created " .. c:GetFullName()) end return c end',
	'local function set(rootInst, topName, topClass, path, src)',
	'  local node = child(rootInst, topName, topClass)',
	'  for i = 1, #path - 1 do node = child(node, path[i], "Folder") end',
	'  local leaf = path[#path]',
	'  if leaf == "" then node.Source = src return end',
	'  local m = child(node, leaf, "ModuleScript")',
	'  m.Source = src',
	'end'
)
foreach ($f in Get-ChildItem $root -Recurse -Filter *.luau) {
	$rel = $f.FullName.Substring($root.Length + 1) -replace "\\", "/"
	$parts = $rel.Split("/")
	$kind = $parts[0]
	$rest = @($parts[1..($parts.Length - 1)])
	$file = $rest[-1]
	$topClass = "Folder"
	if ($file -eq "init.server.luau") { $topClass = "Script"; $rest = @("") }
	elseif ($file -eq "init.client.luau") { $topClass = "LocalScript"; $rest = @("") }
	else { $rest[-1] = $file -replace "\.luau$", "" }
	$pathLua = "{" + (($rest | ForEach-Object { '"' + $_ + '"' }) -join ",") + "}"
	$src = [IO.File]::ReadAllText($f.FullName)
	$lines += "set($($map[$kind]), `"$($top[$kind])`", `"$topClass`", $pathLua, [$eq[$src]$eq])"
}
$lines += 'return (#out > 0 and table.concat(out, "\n") .. "\n" or "") .. "pushed all files"'
$luaFile = Join-Path $PSScriptRoot "push-all.luau"
[IO.File]::WriteAllText($luaFile, ($lines -join "`n"), (New-Object Text.UTF8Encoding $false))
"wrote $luaFile ($((Get-Item $luaFile).Length) bytes)"
