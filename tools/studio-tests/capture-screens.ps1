# Opens each screen in a running Play session and saves a capture of it (the place must already be in Play).
#   capture-screens.ps1 -Studio <id from list_roblox_studios> -Out <folder> [-Only claim,shop-rods]
param([Parameter(Mandatory = $true)][string]$Studio, [Parameter(Mandatory = $true)][string]$Out, [string[]]$Only)
$item = '{ uid = "test", speciesId = "clownfish", sizeId = "Huge", weightKg = 0.42 }'
$shots = [ordered]@{
  "claim" = '"Claim"'; "shop-rods" = '"Shop", { tab = "Rods" }'; "shop-bait" = '"Shop", { tab = "Bait" }'; "shop-rides" = '"Shop", { tab = "Rides" }'
  "surf" = '"Surf"'; "store-passes" = '"Store", { tab = "Passes" }'; "store-boosts" = '"Store", { tab = "Boosts" }'; "store-coins" = '"Store", { tab = "Coins" }'; "store-pearls" = '"Store", { tab = "Pearls" }'
  "bag-fish" = '"Bag", { tab = "Fish" }'; "bag-bulk" = '"Bag", { tab = "Fish", bulk = true }'; "bag-rods" = '"Bag", { tab = "Rods" }'; "bag-bait" = '"Bag", { tab = "Bait" }'; "bag-rides" = '"Bag", { tab = "Rides" }'; "bag-spirits" = '"Bag", { tab = "Spirits" }'
  "index" = '"Index"'; "rebirth" = '"Rebirth"'; "daily" = '"Daily"'; "rewards" = '"Rewards"'
  "reveal" = "`"Reveal`", { item = $item, value = 40000, isNew = true, isBest = true }" }
$reqs = @()
foreach ($k in $shots.Keys) { if ($Only -and $Only -notcontains $k) { continue }
  $code = "local s = game.Players.LocalPlayer.PlayerGui.Screens`nlocal ok, e = pcall(function() s.TestOpen:Invoke(`"`"); task.wait(0.4); s.TestOpen:Invoke($($shots[$k])) end)`ntask.wait(2.5)`nreturn `"$k `" .. (if ok then `"opened`" else tostring(e))"
  $reqs += @{ method = "tools/call"; params = @{ name = "execute_luau"; arguments = @{ code = $code; datamodel_type = "Client"; studio_id = $Studio } } }
  $reqs += @{ method = "tools/call"; params = @{ name = "screen_capture"; arguments = @{ capture_id = $k; studio_id = $Studio } } } }
$f = Join-Path $env:TEMP "capture-req.json"
[IO.File]::WriteAllText($f, (ConvertTo-Json -Depth 10 -InputObject $reqs), (New-Object Text.UTF8Encoding $false))
& "$PSScriptRoot\..\ui-match\mcp.ps1" -Requests $f -Timeout 60 -Warmup 15 -ImageDir $Out
