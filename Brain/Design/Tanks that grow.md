# Tanks that grow

Kiel, 2027-01-02, about a 1,961 kg shark of only 10 studs: heavy fish should be "ridiculously big", "it should be the same size in the tank and yes, make em accurate". Then picked option 1 below, and about the tank: "it should base on the progression of the player", "design several tanks per rebirth".

**Status 2027-01-02: paused. Kiel wants the HUD and menus first. Sizes and swimming are in code, the tanks are only planned, nothing is in Studio.**

![[huge-fish-tank-options-2027-01-02.jpg]]

## Do not put this branch's fish code in Studio alone
`FishSize`, `TankLanes`, `TankFish`, `Ride/Lip` and `Ride/Show` on `claude/project-thread-ch4xtj` need the bigger tank and the bigger island ([[Bigger islands]]). In today's tank (24.8 x 13.2 x 25) most heavy fish are too long and get shrunk to fit, which is what Kiel does not want.

## What is done, in code
- Size: [[Fish models]], "Size in the world".
- Fish never shrink. What does not fit at once takes turns of 45 seconds, by the server's clock, fading in and out.
- Checked outside Roblox with random groups of 3 to 24 fish in water of 52 x 37 x 37: none touch each other or the glass, none shrink, every fish gets a turn. About 5 Legendaries, 2 to 4 Mythics or all 24 light fish swim at once. Planning takes up to 30 ms.
- The catch camera steps back farther for giants. Not looked at yet.

## The tanks: a proposal, not seen by Kiel
One new tank for each rebirth, after three bought with coins. I read "several tanks per rebirth" this way; Kiel has not confirmed it. Each is a clear rectangle (that is how the fish swim) with its own look.

| Unlocked | Tank | Look | Water: long x deep x high | Longest fish, about |
|---|---|---|---|---|
| Start | Crate tank | driftwood and rope | 12 x 9 x 10 | 7.5 |
| Coins | Market tank | striped awning round the top | 17 x 12 x 13 | 10 |
| Coins | Lantern tank | today's tank | 26 x 17.5 x 20 | 15.5 |
| Rebirth 1 | Reef tank | coral and shells on the posts | 32 x 22 x 25 | 20 |
| Rebirth 2 | Shipwreck tank | masts, nets, a ship's wheel | 37 x 26 x 28 | 23.5 |
| Rebirth 3 | Crystal tank | purple crystals at the corners | 42 x 30 x 31 | 27.5 |
| Rebirth 4 | Kraken tank | tentacles round the posts | 47 x 33.5 x 34 | 31 |
| Rebirth 5 | Ocean crown | gold, shells, a crown | 52 x 37 x 37 | 34.8 (the heaviest whale) |

- The long side stays along the path, so the way is open.
- A fish too long for the tank waits in the Bag until the tank is big enough (told to Kiel by the project chat).
- Today `Data/Tanks.luau` has six sizes, at rebirth 0, 0, 0, 1, 3 and 5. Two more change how many fish earn coins: agree on places and prices with [[Progression]].

## Next
1. Model the tanks, show them side by side beside a player, and wait for Kiel's yes before building them in.
2. Update `tools/fish/board/engine.js` (sizes and lanes) and the design board: both still have the old sizes.
3. Place only fish that fit, and give back those already in a tank that is too small.
4. Put it in Studio together with the bigger islands. Look at a giant being caught, carried and swimming, the fade, and a phone.

Pictures: `TANK_SIZE=26,18.5,37 TANK_AT=-18.2,-1,1.5708 node tools/forge/node-export.mjs OUT.json TankReef IslePath`, then `tools/world/pieces.py` and `tools/world/scene.py --map ... --only Plot1 --player x,y,z,turn`.
