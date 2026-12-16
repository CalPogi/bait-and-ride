# Pushes local .luau files into the open Studio place (Edit mode) by setting ModuleScript.Source,
# for when Rojo isn't connected. Maps game/src paths the same way default.project.json does.
param([string[]]$Files)
$root = [IO.Path]::GetFullPath("$PSScriptRoot\..\..\game\src")
$map = @{ "shared" = 'game:GetService("ReplicatedStorage").Shared'; "server" = 'game:GetService("ServerScriptService").Server'; "client" = 'game:GetService("StarterPlayer").StarterPlayerScripts.Client' }
$lines = @('local out = {}')
foreach ($f in $Files) {
	$rel = $f.Substring($root.Length + 1) -replace "\\", "/"
	$parts = $rel.Split("/")
	$expr = $map[$parts[0]]
	for ($i = 1; $i -lt $parts.Length; $i++) {
		$name = $parts[$i] -replace "\.luau$", ""
		$expr += ":FindFirstChild(`"$name`")"
	}
	$src = [IO.File]::ReadAllText($f)
	$eq = "=" * 6
	$lines += "do local m = $expr if m then m.Source = [$eq[$src]$eq] table.insert(out, `"ok $rel`") else table.insert(out, `"MISSING $rel`") end end"
}
$lines += 'return table.concat(out, "\n")'
$luaFile = Join-Path $PSScriptRoot "push.luau"
[IO.File]::WriteAllText($luaFile, ($lines -join "`n"), (New-Object Text.UTF8Encoding $false))
& (Join-Path $PSScriptRoot "run.ps1") -Steps @("lua:Edit:$luaFile") -Timeout 60
