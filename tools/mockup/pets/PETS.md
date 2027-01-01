# Shared brief: pets, eggs, luck (Bait & Ride, a Roblox fishing game for kids and teens, landscape phone first)
Status: a DESIGN PROPOSAL. Never touch game/, Studio, git, or publish anything. Your output is local files only.

## The 13 Reef Egg pets (id, name, rarity, chance, perk)
| id | name | rarity | chance | perk |
|---|---|---|---|---|
| duck | Puddle Duck | Common | 11% | +5% ramp coins |
| hermit | Shelly Crab | Common | 11% | +5% sell value |
| frog | Lily Frog | Common | 11% | 10% free casts |
| pup | Beach Pup | Common | 11% | +5% fish weight |
| gull | Snack Gull | Uncommon | 9.5% | +10% sell value |
| otter | Clam Otter | Uncommon | 9.5% | +10% tank income |
| cat | Snorkel Cat | Uncommon | 9.5% | Fish tire 10% faster |
| axolotl | Bubble Axolotl | Rare | 5.5% | +10% luck |
| capybara | Captain Capy | Rare | 5.5% | +15% tank income |
| redpanda | Surf Panda | Rare | 5.5% | +15% ramp coins |
| parrot | Pirate Parrot | Epic | 4% | +20% sell value |
| dragon | Coral Dragon | Epic | 4% | +15% luck |
| fox | Tide Fox | Legendary | 3% | +20% luck |
By rarity: 44 / 28.5 / 16.5 / 8 / 3 = exactly 100%.
Eggs: Reef Egg (launch), Frost Egg (Update 1), Abyss Egg (Update 2), Storm Egg (only from the boss chase, never sold).
Price: 25 pearls for 1, 225 for 10. Duplicates turn into pearls: Common 5, Uncommon 8, Rare 12, Epic 25, Legendary 60.
Guarantee: if 49 eggs in a row give no Epic or Legendary, the 50th is one (Epic 72.7273%, Legendary 27.2727%).
Equip 1 pet; a 2nd slot at Rebirth 3. Rarity colours: Common #C9D3DA, Uncommon #5DBB4B, Rare #4DA3E8, Epic #A25CE0, Legendary #F2A91E.

## Roblox rules that shape the screens (create.roblox.com/docs/production/monetization/paid-random-items, updated 2026-12-18)
Pearls can be bought with Robux, so: every pet's % is shown before you pay (a button with a WORD, "All odds", not just an i); they sum to 100%; the guarantee is explained;
players for whom ArePaidRandomItemsRestricted is true can't spend pearls on eggs, but may hatch FREE eggs earned by playing.

## Look
Boardwalk kit: sun-bleached planks, rope, cream paper cards, dark brown outline #3B2314, white outlined FredokaOne text, green buy, orange main action, teal secondary. Layers: assets/art/ui/layers/*.png,
font tools/mockup/draws/fredoka-one.woff2. The approved Draws page: Brain/_attachments/draws-in-code-2026-12-27.jpg and tools/mockup/draws/. Kiel (owner) finds current screens too dense: fewer things, bigger, one main action.
Pet pictures come out as transparent PNG, no white sticker border, no sparkles, one even outline. No emoji. No em dashes in any text. Simple words.

## Updates, 21:35 (these win over anything above)
- Call them PETS everywhere. Never write "spirit" on a game screen. 
- All 13 pets and all eggs are drawn: /tmp/board/art/<id>.png, 1024 px transparent (capybara and redpanda get a small face fix soon, same name). Ready-made webp at 640 px: /tmp/board/project/art/pet-<id>.webp and /tmp/board/project/art/<egg id>.webp and pearl.webp. Use those names; don't convert them again.
- Free pearls (simulated): 5% chance on a landed Rare 1, Epic 2, Legendary 5, Mythic 10; daily bounty 1 each; bounty chest 1; streak day 7: 10; first boss win of the day 2; each finished Index row 5; each rebirth 3; duplicate pets. Free Reef Eggs: the first one (tutorial) and one every streak day 7. NOT at rebirth. Storm Egg from the boss chase.
- First month, free play: typical (17 min a day) 11 eggs, 7 pets; regular (35 min) 15 eggs, 9 pets; fan (65 min) 24 eggs, 10 pets; grinder (3 h) 36 eggs, 12 pets.
- Outline colour of drawn things #3B2314. The section's number on the board is 12.
