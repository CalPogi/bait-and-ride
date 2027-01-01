# Bait & Ride

Roblox fishing simulator: cast kilometres out, get towed on a board by whatever bites, fill your tank for idle coins, rebirth to unlock more tank slots.

Design reference: the "Bait & Ride Concepts" canvas on claude.ai, and the mockups in `../assets/art/ui/layers/_mock-*.png` (icons in `../assets/art/icons`).

## Development

1. Toolchain (once): `rokit install`
2. Sync: `rojo serve`, then connect with the Rojo plugin in Roblox Studio.

## Structure

- `src/shared` → ReplicatedStorage/Shared
  - `Data/` — every number from the final board: rarities, 112 fish, gear, weather and mutations, rebirth
  - `Catch.luau` — pure catch roll (power → distance → rarity → fish → size → weight → value)
  - `Util/Format.luau` — 12.48M, 4,412 m, 1.1 kg, 2:05
- `src/shared/Economy.luau` — sell values, tank income, offline earnings, ramp coins
- `src/shared/Remotes.luau` — every remote by name
- `src/server` → ServerScriptService/Server — authoritative systems (`Systems/`)
  - `PlayerData` — DataStore load/save with session lock, autosave, replication
  - `Fishing` — charge → land → bite → hook → tow + ramps → catch
  - `Inventory` — Bag sell (single + filter), tank place/collect, shops, equip, rebirth, slots
  - `WeatherSystem` — server weather rotation
- `src/first/Loading.client.luau` → ReplicatedFirst — the loading screen
- `src/client` → StarterPlayerScripts/Client — input, HUD, UI (`Controllers/`)
  - `TestControls` — TEMPORARY keyboard/mouse controls until the real HUD exists

## Playtesting the core loop

1. `rojo serve`, connect the Rojo plugin, press Play.
2. Hold the mouse and release to cast (gold zone 88–96% = Perfect). Click on BITE to hook, Space while towing for ramps.
3. G sells Common + Uncommon, P places your best fish in the tank, C collects tank coins, B buys the next rod.
4. Saving needs Game Settings → Security → "Enable Studio Access to API Services". Without it the session plays fine but nothing saves.

## Checks

- Format: `stylua src`
- Lint: `selene src`
