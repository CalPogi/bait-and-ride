# Writes the Boardwalk reference artboards + an updated canvas.json into canvas-bw/project.
$sp = $PSScriptRoot
$root = Join-Path $sp "canvas-bw"
$proj = Join-Path $root "project"
New-Item -ItemType Directory -Force $proj | Out-Null
$enc = New-Object Text.UTF8Encoding $false

# file, title, blob, alt
$boards = @(
	@("BwHud",          "6.1 · HUD",                         "/_blob/ee5b52a3fe79fd00b4431e250e34f72c", "Boardwalk HUD with icon-only hook cast button"),
	@("BwClaim",        "6.2 · Claim your plot",             "/_blob/b45e0a2542d0d5efc8ffaaf37f2292f0", "Your Plot claim popup"),
	@("BwBag",          "6.3 · Bag",                         "/_blob/554766e79ff68cbe6e70211565eb4b07", "Bag screen with fish tiles and detail card"),
	@("BwAquarium",     "6.4 · Aquarium",                    "/_blob/5e7efa912203fb1b95485db37808942e", "Aquarium tank slots with collect and place best"),
	@("BwIndex",        "6.5 · Fish Index",                  "/_blob/5f5c5c2eb18bb377f32fc1f903be4702", "Fish Index field guide grouped by rarity"),
	@("BwRebirth",      "6.6 · Rebirth",                     "/_blob/d69e580d23060f798a6163083e35479f", "Rebirth requirements, gains and rebirth road"),
	@("BwShop",         "6.7 · Shop · rods",                 "/_blob/00ef8aece82bc4e7e948923d68f1d031", "Rod and Bait shop grid"),
	@("BwSurf",         "6.8 · Surf Shack",                  "/_blob/c6c111b30a1642d16c8c45819723eeb6", "Surf Shack ride cards"),
	@("BwStore",        "6.9 · Robux store",                 "/_blob/2d2c8653ee62795b9339646717edbf75", "Store with VIP hero card and passes"),
	@("BwDaily",        "6.10 · Daily",                      "/_blob/d0f340a3b3d1e660200d30fdf5aa72a3", "Daily streak road, bounties and bounty chest"),
	@("BwRewards",      "6.11 · Rewards + codes",            "/_blob/e2053a65436000463ccedc63d035ed8a", "Community chest, social cards and code bar"),
	@("BwLeaderboards", "6.12 · Leaderboards",               "/_blob/3103e396bf6407df160f5b206c2f8476", "Three top-10 leaderboard columns"),
	@("BwReveal",       "6.13 · Catch reveal",               "/_blob/40ba8b3c6df6878707524e0d2b111d85", "New species catch popup")
)

$tpl = @'
<!doctype html>
<html lang="en">
<head>
<meta charset="utf-8">
<title>__TITLE__</title>
<script src="./support.js"></script>
</head>
<body>
<x-dc>
<helmet>
<style>
body{margin:0}
</style>
</helmet>
<div style="width: 800px; height: 450px; overflow: hidden; background: #0d2a3a">
<img src="__SRC__" alt="__ALT__" style="display: block; width: 800px; height: 450px; object-fit: cover">
</div>
</x-dc>
<script type="text/x-dc" data-dc-script data-props='{"$preview":{"width":800,"height":450}}'>
class Component extends DCLogic {
renderVals() { return {}; }
}
</script>
</body>
</html>
'@

foreach ($b in $boards) {
	$html = $tpl.Replace("__TITLE__", $b[1]).Replace("__SRC__", $b[2]).Replace("__ALT__", $b[3])
	[IO.File]::WriteAllText((Join-Path $proj "$($b[0]).dc.html"), $html, $enc)
}

# Index: add boards in rows of 5 / 4 / 4 below section 5, plus a section title.
$src = Join-Path $sp "artifact-files\046fade1-6232-4a6a-8ebb-1faa27b02e37\project\canvas.json"
$json = [IO.File]::ReadAllText($src) | ConvertFrom-Json
$rows = @(@(0..4), @(5..8), @(9..12))
$rowY = @(5720, 6290, 6860)
for ($r = 0; $r -lt 3; $r++) {
	$col = 0
	foreach ($i in $rows[$r]) {
		$b = $boards[$i]
		$entry = [ordered]@{ h = 450; title = $b[1]; w = 800; x = $col * 880; y = $rowY[$r] }
		$json.boards | Add-Member -NotePropertyName "$($b[0]).dc.html" -NotePropertyValue ([pscustomobject]$entry) -Force
		$json.order += "$($b[0]).dc.html"
		$col++
	}
}
$note = [pscustomobject][ordered]@{ kind = "title1"; maxW = 4320; text = "6 · Boardwalk look (chosen 2026-12-04)"; w = 240; x = 0; y = 5480 }
$json.notes | Add-Member -NotePropertyName "t6" -NotePropertyValue $note -Force
$json.noteOrder += "t6"
[IO.File]::WriteAllText((Join-Path $proj "canvas.json"), ($json | ConvertTo-Json -Depth 20), $enc)
"wrote $($boards.Count) boards + canvas.json"
