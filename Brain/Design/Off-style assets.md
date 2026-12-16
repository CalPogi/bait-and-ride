# Off-style assets

An audit on 2026-12-08 of all 238 live icons in `assets/art/icons` and the 20 files in `assets/art/ui`, checked against [[Art style]]. The user asked to "check for other assets that isnt similar style to our style", then said "fix em all".

**Status: fixed on 2026-12-08.** The old art was deleted in the 2026-12-17 clean-up (it is still in Git history, commit `7294ea7`).

Before: ![[off-style-audit-2026-12-08.png]]
After: ![[off-style-fixed-2026-12-08.png]]

## What was off, and the fix
1. **The top-rarity fish (8):** Crystal Marlin, Storm Swordfish, Phoenix Fish, Sakura Bream, Frost Wyrmfish, Abyssal Leviathan, Aurora Leviathan (Divine) and Void Fish (Secret). They were painterly and wispy, with thin lines and no house outline.
   - **Fix:** each original design was redrawn in the house style. They keep the dramatic pose and the big elemental fins, and now have the thick dark-brown outline, white border and chibi eye. See the Mythic+ rule in [[Art style]].
   - **Two rejected attempts:**
     - A plain chibi redraw: "it feels like a normal fish".
     - An ornate redraw with gold filigree and a gem on the body: "not fit the current style", "why did u add like a emblem".
2. **Trench deep-sea fish:** spiky and purple, with beady eyes.
   - **Fix:** redrawn as cute house-style fish that keep their species features: Loosejaw, Black Dragonfish, Viperfish, Fangtooth, Sabertooth, Rattail, Bristlemouth, Tripod Fish.
3. **Fjord fish with realistic texture:** Capelin, Glacier Sturgeon, Greenland Shark, Lingcod, Snow Sculpin, Snow Grouper, Frost Barracuda, Frost Marlin (Legendary, gets the gold glow), Halibut, Wolffish, Polar Cod, Rockfish.
   - **Fix:** redrawn chubby, with a little frost.
4. **HUD set mix-ups:**
   - `bw-ico-fish` and `bw-ico-bait` were redrawn.
   - New `bw-ico-lock`, `bw-ico-unlock`, `bw-ico-chat` and `bw-ico-video` replace `ui-lock`, `ui-slot-unlock`, `soc-discord` and `soc-tiktok` in code.
   - Rebirth now uses `bw-ico-trophy` and `bw-ico-rebirth`.

## Left as is on purpose
- `bw-ico-chat`, `bw-ico-video`, `skin-*`, `fishing-rod`, `ride-wakeskate`, `ui-cast` and other icons no screen draws were taken out of the game's icon list (`Ui/Icons.luau`) on 2026-12-17. Their pictures stay in `assets/art/icons/` and their ids in `icon-asset-ids.json`; add a line to `Icons.luau` to use one again.
- The raw sheets `assets/art/ui/fishgame-ui-43/44/45` and `fishgame-ui-panel` stay, because `cut-sheets.html` loads them by path.

Related: [[Art style]], [[Asset pipeline]], [[Draws]]
