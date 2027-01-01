--!strict
-- Looks that change no numbers: rod skins and trails from packs (Brain/Design/Packs and offers.md).
-- One per slot is worn. How they look: client/Ride/Looks.

export type Style = { id: string, slot: "rod" | "trail", name: string }

local styles: { Style } = {
	{ id = "rodskin-clownfish", slot = "rod", name = "Clownfish Rod" },
	{ id = "rodskin-kraken", slot = "rod", name = "Kraken Rod" },
	{ id = "trail-ink", slot = "trail", name = "Ink Trail" },
}

local byId: { [string]: Style } = {}
for _, style in styles do
	byId[style.id] = style
end

return table.freeze({ styles = table.freeze(styles), byId = table.freeze(byId) })
