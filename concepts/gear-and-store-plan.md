# Gear & Store plan (art to generate next)

Everything is in the same chibi sticker style as the fish, generated as 2x2 sheets on magenta and cut into icons. **8 sheets, 32 icons.**

Each item's tier colour uses the same rarity tiles as the fish, so players read value the same way everywhere.

## 1. Fishing rods: reach sets rarity (sheets 34–35)

| Rod | Reach | Unlocks | How you get it | Tile |
|---|---|---|---|---|
| Bamboo Rod | 25 m | Common, Uncommon | Starter | Common |
| Fiberglass Rod | 40 m | Rare | Coins | Uncommon |
| Carbon Rod | 55 m | Epic | Coins | Rare |
| Trident Rod | 75 m | Legendary | Coins | Epic |
| Leviathan Rod | 90 m | Mythic | Coins (late game) | Legendary |
| Aurora Rod *(Update 1)* | 100 m | Divine water, during Aurora Nights | Fjord quest line + coins | Divine |
| Abyss Rod *(Update 2)* | Trench depth line | The Trench; needed for a chance at Secret | Trench quest line + coins | Mythic |
| Golden Rod skin | cosmetic only | — | VIP pass | Legendary |

## 2. Bait: luck and size, used up per cast (sheet 36, plus 5 already made)

| Bait | Effect | Where | Price |
|---|---|---|---|
| Worm | no bonus | Base | Free |
| Shrimp | +10% luck | Base | Coins |
| Squid | +25% luck, bigger fish | Base | Coins |
| Glow Lure | +50% luck, doubled at night | Base | Coins |
| Golden Lure | +100% luck, shiny chance | Base | Coins (rare drop) or Robux pack |
| **Thermal Bait** | +luck in freezing water | Update 1 | Coins |
| **Ice Shrimp** | +weight on fjord catches | Update 1 | Coins |
| **Glow Bait** | doubled luck in the dark Trench | Update 2 | Coins |
| **Pressure Lure** | reaches the deepest Trench band | Update 2 | Coins |

## 3. Ride gear for the tow (sheets 37–38)

| Ride | Effect | Where |
|---|---|---|
| Inner Tube | steering ×1, ramp coins ×1 | Starter |
| Surfboard | ×1.5 | Coins |
| Wakeboard | ×2 | Coins |
| Jet Ski | ×3 | Coins |
| **Ice Sled** | the tow ride on frozen water | Update 1 |
| **Mini Sub** | the tow ride in the Trench | Update 2 |
| Shark Board, Rainbow Board | cosmetic skins | Store or Tide Pass |

## 4. Store (Robux) contents (sheets 39–41)

**Fairness rule:** the store never sells fish or rarity tiers, and Divine and Secret can't be bought. Players buy speed, comfort and style.

### Game passes (one-time, permanent)
- **2× Coins:** double every coin you earn
- **Auto-Collect:** aquarium coins come to you
- **+2 Tank Slots:** more fish, more income
- **Lucky Charm:** +25% luck forever
- **Fast Reel:** shorter tows
- **Extra Bait Slot:** a 6th hotbar slot
- **VIP:** Golden Rod skin, gold nameplate, VIP dock

### Boosts (timed, stack with passes)
- **2× Luck:** 15 min
- **2× Weight:** 15 min, heavier catches (ties into the weigh-in)
- **Coin Rush:** 30 min

### Packs
- **Starter Pack** (one-time, discounted): Carbon Rod early, 10 Squid, 1 hour of 2× Coins
- **Bait packs:** Golden Lure ×5, Glow Lure ×20
- **Coin chests:** small, medium, large

### Tide Pass (seasonal, free and premium tracks)
- Each season gives out an exclusive rod skin, board skin and aquarium theme, plus bait and coins along the track.
- The rewards change every update: an Aurora theme in Update 1, an Abyss theme in Update 2.

### Cosmetics
- Rod skins, board skins, dock themes, aquarium themes and nameplate titles.

## 5. Sheets to generate

| Sheet | Icons |
|---|---|
| 34 | Bamboo, Fiberglass, Carbon, Trident rods |
| 35 | Leviathan, Aurora, Abyss rods + Golden Rod skin |
| 36 | Thermal Bait, Ice Shrimp, Glow Bait, Pressure Lure |
| 37 | Inner Tube, Surfboard, Wakeboard, Jet Ski |
| 38 | Ice Sled, Mini Sub, Shark Board, Rainbow Board |
| 39 | Store icons: 2× Coins, Auto-Collect magnet, Tank Slots, Lucky Charm clover |
| 40 | Store icons: VIP crown, Fast Reel, 2× Luck potion, 2× Weight potion |
| 41 | Store icons: Starter Pack crate, Tide Pass ticket, coin chest S/M/L (3 sizes in one sheet → 4 icons) |

## 6. 3D fish models (free pipeline, planned)

Goal: 3D models of the 64 base-game fish for the first release, matching the chibi 2D art.

1. **Clean views:** generate a side view of each fish in ChatGPT (same chat and style), with no sticker border, no outline, on a plain background.
2. **Image to 3D for free:** use the Hugging Face Spaces **TRELLIS** (MIT license) or **Hunyuan3D-2** (check its license before publishing). Export GLB. The daily free quota is roughly 10–25 fish, so the base set takes about 3–6 days.
   - This laptop (RTX 3050, 4 GB VRAM) can't run these locally.
   - The Tripo3D and Meshy free credits are a backup for fixing a few fish only. Check their license terms first.
3. **Blender cleanup:** decimate to about 3k triangles, use shared sphere eyes, add tail and fin bones for swimming.
4. **Roblox:** import with the 3D Importer. The weigh-in uses `Model:ScaleTo` on the same mesh, and Shiny/Golden variants use a texture swap, so no new models are needed.
5. **Test batch first:** Clownfish, Hammerhead, Moray Eel, Kraken (4 different body shapes). Thin, long and see-through fish will need the most manual fixing.

### 3D: things to decide before starting

**Art and consistency**
- One 3D style guide: shared eye models, one outline approach (inverted hull or none), one lighting and material setup.
- Bake soft toon shading into the textures, since Roblox has no cel shading, so the models match the chibi icons.
- Consider rendering the Index and Bag icons from the 3D models so a catch matches its icon.

**Performance**
- Per fish: about 3k triangles and one 512 texture. Legendary and up can use a 1024 texture.
- Aquariums multiply the load (around 200 fish on a full server), so use LOD: distant fish get a lower-poly mesh and no animation.
- Use one shared tail-wiggle swim animation per body type instead of separate bones for every fish.

**Gameplay fit**
- Set a size cap per species so Colossal (2.5×) fish still fit in tanks, the reveal camera and hands.
- Hold and reveal poses: small fish are held in hand, big ones (sharks, whales) hang from a hook or get a splash cutscene.
- Use simple box or capsule collision, never mesh collision.

**Legal**
- Keep a log of the tool and license behind every asset (ChatGPT, TRELLIS or Hunyuan).
- Allow time for Roblox moderation on every upload.

**Production**
- Name files to match the icons (`clownfish.glb` with `clownfish.png`).
- Keep a fish spreadsheet: weight range, rarity, zone, time or weather tag, 3D status.
- Build order: Commons first (the first 10 minutes of play), then Rare and up. Update fish come last.

## 7. Before launch checklist

**Core game feel**
- [ ] Fishing skill: define the player skill (hook timing, steering during the tow) so it isn't pure luck.
- [ ] First 5 minutes: tutorial flow (claim a plot, first cast, first catch, place it in the tank) and a fast first "wow".
- [ ] Economy model: coins per hour against rod, ride and bait prices, in a spreadsheet.

**Systems**
- [ ] Data saving: inventory, Index, personal bests, passes. Session locking and backups.
- [ ] Anti-exploit: catches, weights and coins all decided on the server. Detect auto-fishing.
- [ ] Trading: decide yes or no. If yes, add scam and duplication protection.
- [ ] Mobile: touch controls for the cast meter and tow steering.

**Social and live operations**
- [ ] Multiplayer moments: visiting aquariums, rare-catch announcements, co-op events.
- [ ] Update cadence: dates for Update 1 and Update 2, plus small events between them.
- [ ] Analytics: funnel tracking for where players quit.

**Launch**
- [ ] Game icon, thumbnails and trailer.
- [ ] Playtest group for balance and bugs.
- [ ] Audio: music, splash and reel sounds, a reveal fanfare for each rarity.
