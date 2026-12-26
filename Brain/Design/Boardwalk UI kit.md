# Boardwalk UI kit

The look for the HUD and **every page**, chosen 2026-12-04. It's pulled from the round-2 references:

| HUD | Shop | Bag | Catch popup |
|---|---|---|---|
| ![[hud-ref-a2-boardwalk.png]] | ![[page-ref-shop.png]] | ![[page-ref-bag.png]] | ![[page-ref-reveal.png]] |

### All pages (round 3, 2026-12-04)
On the design board as **section 4 · Boardwalk look**: https://claude.ai/artifact/1YmpfBMHSMyYhpsT4GqkBQ#artboard-BwHud

| Claim | Aquarium | Index | Rebirth | Surf |
|---|---|---|---|---|
| ![[page-ref-claim.png]] | ![[page-ref-tank.png]] | ![[page-ref-index.png]] | ![[page-ref-rebirth.png]] | ![[page-ref-surf.png]] |

| Store | Daily | Rewards | Leaderboards |
|---|---|---|---|
| ![[page-ref-store.png]] | ![[page-ref-daily.png]] | ![[page-ref-rewards.png]] | ![[page-ref-leaderboards.png]] |

**Fix when building (the references got these wrong):**
- Surf: there's no "Skins" tab, and every ride says ×1.25. Real multipliers run ×1 → ×3.
- Index: shows a crab, a starfish and a hermit crab, which were removed from the roster. Fish only.
- Rebirth: the RESETS card shows a **jet ski** for Rides. Use the bodyboard.
- Claim and catch popups: the old CAST button shows in the background. Ignore it.
- All pages: art is ChatGPT's own; use our icons.

## Materials
- **Panel:** light sun-bleached planks with a darker plank frame; rope-knot wraps at the corners and mid-edges; brass rivets.
- **Title:** a wooden sign hanging from two ropes at the top centre, with an icon + white outlined title and a small blue wave under it.
- **Close:** a round buoy-red X button in a rope ring, top-right.
- **Tabs:** wooden plank tabs, each with an icon; the selected tab is painted **sea teal**.
- **Buttons:** wooden planks painted solid colour with brass rivets in the corners. Green = buy/sell, orange = place/main, teal = secondary, plain wood = dismiss, grey + padlock = locked.
- **Cards:** a cream paper face with a **rarity ribbon** across the top (grey / green / blue / purple / gold) and brass pins.
- **Fact rows (popup):** a dark wood label half + a light wood value half.
- **Wallet:** a coin + number on a short dark plank.
- **Empty slot:** a dashed outline with a faded fish.

## HUD specifics
- Coins: icon + outlined number, no box. Income line under it.
- Travel buttons: wooden signs hanging on rope (Shop / Tank / Sell).
- Menu: loose icons down the left with red "!" badges.
- Hotbar: a wooden plank tray with numbered cream slots and a Bag button at the end.
- **Cast button:** icon-only (our hook icon on an orange face) in a wooden ring with rope wraps. **No "CAST" text.**

## Keep from our game, not from the references
- Use **our** chibi sticker icons for fish, rods, bait and rides; the references painted their own.
- Use our real data. The shop reference invented reach numbers (5–50 km) and rarities; ours are 2.5–9 km.
- **No jet ski**: the Bag reference used one for the Rides tab. Use the bodyboard icon.
- Ignore the old "CAST" button that shows behind the popup reference.

## Building it in Roblox
- Generate the kit as clean **parts on #FF00FF** (panel 9-slice, sign, close ring, tab plank on/off, button planks in 5 colours, card ribbon set, hotbar tray, cast ring). Same pipeline as [[Asset pipeline]].
- Keep the parts flat and simple enough to 9-slice. The rope and rivets live only in the corners so edges can stretch.
- Text stays live (Roblox fonts), never baked into images, so prices and names can change.

## Motion (from [[UI motion]])
- Hanging signs swing a little when a panel opens, then settle (spring).
- The cast ring spins slowly while charging and the rope wraps bounce on release.
- Plank buttons squash on press; rivets make the "thunk" read.
- Panels drop in from above on their ropes; closing lifts them away fast.

Related: [[HUD]], [[Art style]], [[Decisions]]

## Built parts (2026-12-07)
Rebuilt to the boards: Rebirth, Aquarium (glass jars, lid planks, name tags, chips), Bag (tray, badge cards, rarity pill, Place / two-line Sell), Index (rarity plates, water vs sand tiles, flat silhouettes), Store (pink VIP hero, big cards), Daily (medal, ribbon day cards, bounty + chest sections on signs), Rewards (blue chest board with rope track, ribbon cards, plank code bar), Leaderboards (coloured header planks, medals, headshots, green "You" row), Claim (perk cards with tags).
Still differs from the boards: no laurels or sunburst on the VIP card, no zone icons on Index tabs, no starfish on the tip strip (coin instead).
