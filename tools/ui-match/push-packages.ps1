# Builds pkg-N.luau chunks that recreate game/Packages (Wally) under ReplicatedStorage.Packages
# in the open place (Edit mode). Rojo rules: dir with init.lua -> ModuleScript, other dir -> Folder,
# x.lua -> ModuleScript x. Run the chunks in order (chunk 1 clears the old folder).
$root = [IO.Path]::GetFullPath("$PSScriptRoot\..\..\game\Packages")
$eq = "=" * 12
$head = @(
 'local RS = game:GetService("ReplicatedStorage")',
 'local function set(path, class, src)',
 '  local node = RS:FindFirstChild("Packages")',
 '  for i = 1, #path - 1 do node = node:FindFirstChild(path[i]) end',
 '  local leaf = path[#path]',
 '  local c = node:FindFirstChild(leaf)',
 '  if not c then c = Instance.new(class) c.Name = leaf c.Parent = node end',
 '  if src then c.Source = src end',
 'end'
)
$entries = New-Object System.Collections.Generic.List[string]
function Walk([string]$dir, [string[]]$path) {
  foreach ($d in Get-ChildItem $dir -Directory | Sort-Object Name) {
    $p = $path + $d.Name
    $dirPath = $d.FullName
    $proj = Join-Path $dirPath "default.project.json"
    if (Test-Path $proj) { $tp = (Get-Content $proj -Raw | ConvertFrom-Json).tree.'$path'; if ($tp) { $dirPath = Join-Path $dirPath $tp } }
    $init = Get-ChildItem $dirPath -File | Where-Object { $_.Name -in "init.lua","init.luau" } | Select-Object -First 1
    $pl = "{" + (($p | ForEach-Object { '"' + $_ + '"' }) -join ",") + "}"
    if ($init) { $src = [IO.File]::ReadAllText($init.FullName); $entries.Add("set($pl, `"ModuleScript`", [$eq[$src]$eq])") }
    else { $entries.Add("set($pl, `"Folder`")") }
    Walk $dirPath $p
  }
  foreach ($f in Get-ChildItem $dir -File | Where-Object { $_.Extension -in ".lua",".luau" -and $_.BaseName -ne "init" } | Sort-Object Name) {
    $p = $path + $f.BaseName
    $pl = "{" + (($p | ForEach-Object { '"' + $_ + '"' }) -join ",") + "}"
    $src = [IO.File]::ReadAllText($f.FullName)
    $entries.Add("set($pl, `"ModuleScript`", [$eq[$src]$eq])")
  }
}
Walk $root @()
Get-ChildItem $PSScriptRoot -Filter "pkg-*.luau" | Remove-Item
$n = 1; $cur = New-Object System.Collections.Generic.List[string]; $size = 0
$first = 'local old = RS:FindFirstChild("Packages") if old then old:Destroy() end local pk = Instance.new("Folder") pk.Name = "Packages" pk.Parent = RS'
function Flush() {
  $lines = $head + $(if ($script:n -eq 1) { @($first) } else { @() }) + $script:cur + @("return `"chunk $($script:n) ok`"")
  [IO.File]::WriteAllText((Join-Path $PSScriptRoot "pkg-$($script:n).luau"), ($lines -join "`n"), (New-Object Text.UTF8Encoding $false))
  $script:n++; $script:cur = New-Object System.Collections.Generic.List[string]; $script:size = 0
}
foreach ($e in $entries) { $cur.Add($e); $size += $e.Length; if ($size -gt 350000) { Flush } }
if ($cur.Count -gt 0) { Flush }
"chunks: $($n - 1), entries: $($entries.Count)"
