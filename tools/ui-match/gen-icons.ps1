# Writes game/src/client/Ui/Icons.luau from icon-ids.json (icon name → Roblox asset id).
$ids = Get-Content (Join-Path $PSScriptRoot "icon-ids.json") -Raw | ConvertFrom-Json
$lines = @()
foreach ($prop in ($ids.PSObject.Properties | Sort-Object Name)) {
	$lines += "`t[`"$($prop.Name)`"] = `"rbxassetid://$($prop.Value)`","
}
$out = @"
--!strict
-- Icon id (same names as assets/art/icons/*.png) → uploaded Roblox image.
-- Generated from the upload of assets/art/icons ($($lines.Count) icons). Any id missing here
-- falls back to a coloured placeholder with the item's initials (see Kit.icon).

local Icons: { [string]: string } = {
$($lines -join "`n")
}

return Icons
"@
$path = "C:\Users\Bren\Desktop\Game Dev\game\src\client\Ui\Icons.luau"
[IO.File]::WriteAllText($path, ($out -replace "`r`n", "`n"), (New-Object Text.UTF8Encoding $false))
"wrote $($lines.Count) icons to $path"
