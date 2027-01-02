# Decisions

Newest first. Each one has a date and a **Why**.

- **2027-01-02: Gubernaut, Kiel's admin panel, can see this game and act in it. Draft, switched off, not in Studio.** A rewind never takes what was paid for with Robux: bought since then, it is handed out again. For that a save now remembers which store item each receipt bought (`paid`). See [[Admin panel]].
  **Why:** Kiel: "I want a dynamic admin panel where I can do shi in all of my future games", then "Start building". Keeping what was paid for is Claude's choice, as is every number in it.
- **2027-01-02: The game's screens copy the approved pictures one to one.** Kiel: "do a 1 to 1 copy", after "those interface are nothing alike in the game". Sizes, places, colours and outlines are measured off `ui-v3`, each page with its own numbers. Kept as the game's own: the fish pictures, a colour per rarity, the newer menu (8 buttons), tabs that scroll in the Store. See [[Screens v2]].
  **Why:** what Kiel okays must be what the game shows.
- **2027-01-02: Draws, Pets, Events, Bag, Tank, Rewards and Top players are okayed and built.** Kiel: "Yes, all of them". Spirits are gone from the code; old spirits turn into pets on joining. The Storm Egg (Epic or better) is the last Kraken Hunt prize. Limited rods no longer come from Draws. Claude's numbers, not Kiel's: one free Reef Egg for everyone, 1 pearl for a bounty, 5% chance of a pearl from a rare fish, all event prizes. See [[Pets]], [[Screens v2]].
  **Why:** one page for one thing; free players need a way to hatch.
- **2027-01-02: The item bar is dark glass, yellow when chosen.** Kiel picked bar A.
  **Why:** the old bar was the one piece still in the old look ("this?").
- **2027-01-02: No blurry pictures, no see-through fish, tabs scroll.** 12 fish were filled, 40 icons redrawn at 512 to 640 px, page tabs got room and scroll. See [[Sharp pictures]].
  **Why:** Kiel: "why are u using low quality assets", "why this octopus transparent", "too compact, this part should or can be scrolled".
- **2027-01-02: One page for one thing.** Draws is only for hatching eggs (`Screens/Draws`), Pets is only the pet index (`Screens/Pets`), the player's own pets are in the Bag, and events have a page of their own. The menu gets 8 buttons for it. See [[Screens v2]].
  **Why:** Kiel: "draws and pets have different interface", "put the index of pets in the pets alone, put the acquired pets in the bag", "make a page for only events and stuffs", "u should've have known this kind of things bro".
- **2027-01-02: The Events page follows Genshin's Events Overview.** Full-screen art of the open event, hanging list at the left, name, time left and prize cards at the right. One event each weekend in turn (`shared/Data/Events`): Kraken Hunt, Coin Rush, Giant Tide, Pearl Dive, and a page for the rare skies. Events, effects and prizes are Claude's proposal.
  **Why:** Kiel: "I want a genshin grade events page".
- **2027-01-02: Run and Jump buttons are for touch screens only, and on PC all menu buttons stand at the left.** Shift runs, Space jumps.
  **Why:** Kiel: "the jump and run are for only mobile. put all 6 in the left corner for pc".
- **2027-01-02: The Shop, Tank and Sell signs hang on a rope in chunky pieces with a round end, are as wide as their word, and keep clear of Roblox's own buttons.**
  **Why:** Kiel: "THIS exact rope", "too much space in between", "blocked".
- **2027-01-02: No claim page. Everyone gets an island on joining.** The server gives the lowest free island, moves the player there and frees it when they leave (`Systems/Plots`, `tools/studio-tests/plots_test.luau`). `Screens/Claim` and the `ClaimPlot` remote are gone. If a server ever had more players than islands, the next free one goes to whoever waited longest.
  **Why:** Kiel: "just completely remove the claim ur plot panel then".
- **2027-01-02: Late prices are lower, and only three jumps of a ride pay.** Rebirths 400M to 14B (were 500M to 25B), Leviathan Rod 6B (was 10B), Ocean dome 7B (was 12B); a jump pays 35% of the fish, without the combo. In code, not in Studio yet. See [[Progression]].
  **Why:** the wave ride is longer and harder, so a player gets a third fewer bites in the same time; with the old prices the month took about 45 days. And jumping all the time paid over ten times the fish. Claude's numbers, by simulation only.

- **2027-01-02: Each weather brings two rare fish up.** When a weather starts, the server picks 2 of its 3 fitting fish (`Data/Weather`, Legendary or rarer); they bite three times as often as the others of their own rarity. Numbers are Claude's proposal. **Why:** the weather card Kiel okayed shows which rare fish are up, and "only legendary up". The rarity itself bites no more often, so it never adds to luck.
- **2027-01-02: Three packs in the Store: Starter 99, Kraken 499, Lucky 199.** The Starter Pack keeps 25M coins. See [[Packs and offers]].
  **Why:** Kiel: "I need a much better starter pack and other packs as well", then picked "Yes, keep 25M coins" over Claude's 5M. 25M buys the Carbon Rod at once, so watch the early game.

- **2027-01-02: UI art is made in layers.** Every button, panel, card, icon, fish and background is its own picture; words and numbers stay real text. Cut with `tools/key_layers.py`. See [[Screens v2]].
  **Why:** Kiel: "make sure to generate them in layers".

- **2027-01-02: The loading screen shows the rider's rod and a hooked marlin dragging them.**
  **Why:** Kiel: "wheres the rod and the fish dragging".
- **2027-01-02: The top of the wave is one smooth green, on the full and the light sea.** The lip has no foam picture of its own any more; only the spray makes it white. ![[wave-top-kiel-before-after.jpg]] (Kiel's picture, the same spot drawn outside Studio, and after the fix.)
  **Why:** Kiel: "wtf is this", "whole ride, the top of the wave looks like that". Part of the crest used the dark open-sea foam picture, with hard edges, and the light sea's large cells made it a wide band. Check the wave from above too: `AIR=12 SEA_LIGHT=1 python3 tools/studio-tests/water/preview-ride.py`.

- **2027-01-02: Nobody wins a ride by doing nothing.** After 1.5 s without steering the board slides down twice as fast and lost hearts stop coming back (`idle` in `shared/Surf`). Doing nothing now loses 99 to 100% of the rides (Common was 68%); made-up players catch as much as before.
  **Why:** Kiel: "the run is too easy". Hearts that come back (Claude's idea) let an idle player through.

- **2027-01-02: The whirlpool is a rushing column of torn water, as in the film, not a turning funnel.** See [[One whole catch]].
  **Why:** Kiel, on version 315: "whirlpool animation looks shi". It turned as one stiff piece, like a screw.

- **2027-01-02: Every moment of the new catch gets its own sound.** The wave, the tube, white water, each of the five pulls, the "?" and the splash down, still only real recordings from Roblox's library. Which ones is Claude's pick. See [[Sound]].
  **Why:** Kiel: "sfx could be improve as well", and the new catch was mostly silent.

- **2027-01-02: One coin design in the whole game, also on the wave.** Gold with a raised star, as on the new screens; the star is not confirmed by Kiel yet, so it is one list of corners (`MARK` in `client/Ride/Surfing.luau`).
  **Why:** Kiel: "only one coin design in the whole game pls".

- **2027-01-02: A lost ride ends in a wipeout.** The wave breaks over the player, who comes up beside the board and watches the fish leave. See [[One whole catch]].
  **Why:** Kiel, on the picture of the rider standing stiffly on a flat sea: "wtf is this animation in this state".

- **2027-01-02: The "?" ball stands on one centred whirlpool instead of loose ribbons of water.** See [[One whole catch]].
  **Why:** Kiel: "the whirlpool couldve been better, center it".

- **2027-01-02: Every ride on the wave is put together anew, longer and harder.** Sections in an order that hangs on the fish's luck, about 14, 20 and 28 seconds, white water on the wall to get past, hearts that come back after 5 s without a fall, and no more hopping along by holding one key. Coins on the water pay 2% instead of 3% of the fish, as there are more of them. See [[One whole catch]].
  **Why:** Kiel: "the run is too easy and the wave are too consistent to the point it's the same run every time the player plays, also I want it to be longer". The white water is the wave's own, not the rocks and barrels Kiel turned down; it is Claude's idea, as are the hearts coming back.

- **2027-01-01: Every ride gets its own wave.** Height, steepness, and where its peaks and dips come differ from ride to ride; the film's wave is the middle one. See [[Surf wave]].
  **Why:** Kiel: "the wave are too consistent to the point it's the same run every time the player plays".

- **2027-01-01: A and D steer during the whole run.** From the moment the player is in the water, at half strength while knocked over. See [[One whole catch]].
  **Why:** Kiel: "I should be able to move A D during the run".

- **2027-01-01: The player is not told the weight when the fish is hooked.** The server no longer sends it either; the exact kilos show at the catch. See [[Ride and catch]].
  **Why:** Kiel: "dont tell the player how heavy it is in the start".

- **2027-01-01: The ride on the big wave replaces the drag over flat water.** No rocks, barrels or ramps any more; hearts stay, the tube is what can hurt. In code, goes into the place once it has been played in Studio. See [[One whole catch]].
  **Why:** it is the ride in the film Kiel approved ("the whole catch works for me and I love the sea", then "just straight up build it and put it in the game").

- **2027-01-01: Reeling is a left and right tug-of-war, softer than in the film, and a fish's temper is random.** Rarity sets how long the fight is, not how wild the fish. The gold zone and the Reel press are gone. See [[Ride and catch]].
  **Why:** Kiel approved the film with it, and said difficulty "should not be based on the rarity"; simulated beginners caught only 10% with the film's numbers.

- **2027-01-01: The new catch goes into the game now, no more films first.** With the hook's distance and landing spot on the throw and the fish's weight. Not published, nothing uploaded. See [[One whole catch]].
  **Why:** Kiel: "dont make the video, just straight up build it and put it in the game"; "it lacks info on where and how far is the hook is going"; "also put info on how heavy that fish is".

- **2027-01-01: No camera cuts on the sea until the fish stops.** One camera behind the player through the whole ride, then a smooth swing to the side. See [[One whole catch]].
  **Why:** Kiel: "maybe remove the sudden camera change while the player is in the ocean before the fish stops moving".

- **2027-01-01: Realistic water and sky in the whole game, everything else stays cartoon.** Every sea uses the big wave's water and its sky; islands, player, fish and menus keep their cartoon look. Shown as a film, not in the game. See [[One whole catch]].
  **Why:** Kiel: "the water in the ride in the big wave should match the whole water of the game", "so a mixed style of realistic water and cartoonish other things", "make the sky like that in the whole game as well".

- **2027-01-01: Waves can be seen from the island, but only small ones reach it.** The big wave stays far out and fades before the shore. See [[One whole catch]].
  **Why:** Kiel: "make sure the waves are accurate and also visible even if the player is in the island", then "not big wave to the shore bro, maybe a lil weak".

- **2027-01-01: Drag and ride are one straight shot, and the sea follows real wave physics.** No cut: the big wave comes in from the left and lifts the player. Speeds, lengths and heights come from wave formulas. Approved the same day on the film. See [[One whole catch]].
  **Why:** Kiel: "why is the transition like that and why not just make it straight, also the waves in the sea isnt accurate, make it hyper accurate and respects the laws of physics", then on the new film: "the whole catch works for me and I love the sea".

- **2026-12-28: The light pattern on the water is one uploaded picture instead of drawn curves.** It looks the same side by side and takes about 450 draw calls in place of 2,200. See [[Performance]].
  **Why:** it was the largest cost found in a frame; Kiel answered "yes" to uploading this one picture.

- **2026-12-27: A loading screen on joining.** Name sign, a bar with the clownfish at its head, one tip. In the Studio place and tested on 2026-12-28, not published; the backdrop with the rider is uploaded (Kiel's yes, 2026-12-28). See [[Loading screen]].
  **Why:** Kiel: "can u add a loading screen? like while the assets are still being downloaded".
- **2026-12-27: Every water after the first release has its own fish from Uncommon to Mythic, with a Divine or Secret on top.** No Commons there, and no fish from other waters. The 14 Commons drawn for the Fjord and the Trench are Uncommon now. In the code, switched off. See [[Update plan]].
  **Why:** Kiel: "So another uncommon to up right? After the first release?", and to Claude's yes, "Pass it on". Until now the odds gave Commons there too, and the fishing code would have given base fish.

- **2026-12-28: Ramps pay 25% of a fish's price and coins on the water 3%** (were 15% and 1%). See [[Progression]].
  **Why:** the two-part catch has fewer ramps and coins and takes longer, which pushed the end of the month to day 36 for a player with an hour a day. Now it is day 29 to 31 again. Claude's numbers, by simulation only.

- **2026-12-28: The two-part catch replaces the first ride, whose code is gone.** First only reeling from the island, then the fish drags the player out and they only steer, with three hearts. See [[Ride and catch]].
  **Why:** Kiel: "what if as the playing reel the fish from the island, then after the fish reaches the island, the fish will drag the player and it will be the A D mechanics", "yeah go for it", then "I JUST WANT THE NEW GAMEPLAY, REMOVE THE OLD". One thing to do at a time is easier to follow. Hearts, coin loss and lengths are Claude's numbers.

- **2026-12-28: Fish are bigger, up to 45% for the light and mid ones.** A clownfish is 4.4 studs long (was 3.1), a bluefin tuna 7.5 (was 5.3), a Starcrown Whale 11.3 (was 10.4). The catch, the carried fish and the aquarium use the same size; only a crowded tank shrinks them. In the repo, not in Studio yet. A tank 1.35 times as large in every direction would fit a whale of 15: Kiel is asked. Numbers: [[Fish models]]. ![[fish-bigger-options-2026-12-28.jpg]]
  **Why:** Kiel: "kg still isnt accurate and they still look small".

- **2026-12-28: What nobody can see is not drawn, and slow devices draw less.** Far outlines under half a pixel, coral under the opaque sea and pieces of a few pixels are left out on each player's screen; a device whose frames take longer than 1/32 s steps down through two levels by itself. The look up close stays as approved. See [[Performance]].
  **Why:** Kiel: "okay do a great optimization for the game". The graphics card was the slow part, and outlines were 4 of every 10 triangles.

- **2026-12-28: Music and sound effects come from Roblox's audio library, and Kiel judges them while playing.** 7 songs (steel drums and ukulele on the islands, surf rock in the ride) and 53 recordings, no uploads. A first pick by name and description, easy to swap in `Sounds.luau`. See [[Sound]].
  **Why:** Kiel: "how about the sfx and background music of the game?", then "put them in" after being offered to hear them in the game instead of on Roblox's site.

- **2026-12-27: Twelve kinds of map things redone to match the fish.** Painted sky with still clouds instead of Roblox's, clean coral, mangroves, snow peaks, grass, barrels, sails and more; tanks nobody owns stay empty. See [[Texture audit 2026-12-27]].
  **Why:** Kiel: "give another agent a task where he finds textures that still doesnt match our art style", then "yes" to the upload.

- **2026-12-28: The line bar shows everything that moves the line.** The line no longer sways by itself. The bar shows how long a full line still holds, says when a hit jerked it, says to steer when a dash pulls harder than letting go helps, and stays full when the line snaps (it dropped to empty first). Rare and Epic lines hold 0.5 seconds at full tension instead of 0.4, which keeps those rides about as hard as before. In the repo, not in Studio yet. See [[Ride and catch]].
  **Why:** Kiel: "why does the line tension sometimes isnt accurate". The needle was right, but hidden things moved it and broke the line.

- **2026-12-28: The hardest rides (Legendary and up) are easier.** The line holds 0.7 seconds at full tension instead of 0.4, a dash pulls less (1.05, was 1.18), and the gold zone is a little wider and slower. Speed, obstacles and lane stay. Made-up players, 300 rides each: beginner 44% to 77% caught, average 62% to 90%, good 79% to 97%, about the same as Rare and Epic but a longer and faster ride. In the repo, not in Studio yet. See [[Ride and catch]].
  **Why:** Kiel, after playing: "also the hardest part of the game is too hard". Snapped lines were what lost most fish.

- **2026-12-28: The lines on the sea keep their look but use a third of the points, and blocks of them off the screen are hidden.** See [[Gameplay in the game]] for the numbers.
  **Why:** of the web, the dark outlines and the spray, the web cost the most each frame. Joining the lines into fewer strokes looked the same but was slower.

- **2026-12-28: Players can carry a fish from their Bag in their hands.** Tap a fish in the hotbar (or its number key), or "Carry" in the Bag; again puts it away. It stays in the Bag, everyone sees it, a small one lies across both hands and a large one goes over the head. It is put away when it is sold or placed. How it works: `server/Systems/Carry.luau`, `client/Controllers/Carry.luau`, `shared/CarryCode.luau`.
  **Why:** Kiel: "players could also carry the fish they caught while walking when they select in in their inventory".

- **2026-12-27: A fish's length follows its kg, and the difference shows more.** Before, size was half length and half bulk: a 56 kg eel was 6.5 studs long and a 270 kg tuna 4.8. The glass also shrank big fish, a whale to 8. Now the longest side follows the weight, light fish differ more from each other, and big fish have room to swim at full size. 5 kg stays the minimum. Numbers: [[Fish models]]. ![[fish-size-matches-kg-2026-12-27.jpg]]
  **Why:** Kiel: "the kg doesnt really match the size when it goes to the aquarium".

- **2026-12-27: Updates add no new islands.** Frozen Fjord, Abyssal Trench and every later water lie farther out from the same eight islands, reached with a longer rod. This drops the ferry trip in [[World map]]. First release is planned for the first week of February 2027, then one update a month: [[Update plan]] (a proposal until Kiel has looked).
  **Why:** Kiel: "I don't think we need another island for that, similar to throw a food bro".

- **2026-12-27: Luck stacks less, and a rebirth asks twice.** The Golden Lure gives +60% luck (was +100%), the other good baits a little less than before, and luck over +100% counts half. A rebirth also takes the coins waiting in the tank, and its button needs a second tap because the Bag's fish are lost. See [[Progression]].
  **Why:** Kiel: "make sure the rebirth works well and the luck is not that op".

- **2026-12-27: One update is paced to last about a month.** Rare fish follow a table of odds per water, tanks earn far less, and rebirths, the big tanks and the last two rods cost more; bait costs less. A player with an hour a day finishes around day 30. This replaces the tank prices of 2026-12-26. Claude's numbers, checked by simulation, not by players. See [[Progression]].
  **Why:** Kiel: "make the players play a month coz Im planning to make the updates monthly". Before this, a simulated player with an hour a day finished everything on day 1.

- **2026-12-27: The Draws page becomes a full-screen banner, like Genshin's wish screen.** Approved on the playable mockup: Kiel wrote "I fckn love that" and chose "Yes, build it", then "Yes, upload both", which covers uploading its four backgrounds, the rope frame and the effects sheet. Our own art and scenes, the same prices and odds, and the odds stay on the page. No way to buy spirits directly. See [[Draws]] (Page layout).
  **Why:** Kiel: "I want a better one, similar to genshins pull windows or someething", and "also spriits should not be buyable". The page had kept the old frame because it never got a mock like the other menu pages.

- **2026-12-27: Pictures download in the order a player meets them, not all at once.** HUD first, then the map's sheets, the player's own tank fish, page art and item icons. Tank fish appear once their picture is here, never grey. In the repo, not tested in Studio yet. See [[Asset loading]].
  **Why:** Kiel: "fix the slow loading of assets". On joining, 336 page pictures were asked for in one go, in the same queue as everything on screen.

- **2026-12-27: The lines on the sea are drawn with curves, not with an image made by the game.** See [[Gameplay in the game]].
  **Why:** the image way (EditableImage) needs a Roblox permission this experience does not have. Without it players would see a pink and blue checkerboard on the water.

- **2026-12-27: No wood behind the hotbar and the Bag button.** Each slot and the Bag is its own see-through cream card with a dark outline, like the Run button; what is in use (rod, bait) is solid cream with an orange edge. Read as the bar on the play screen, not the Bag page. The four wood pictures are out of `Layers.luau`, so they no longer download. See [[HUD]]. ![[hotbar-no-wood-2026-12-27.jpg]]
  **Why:** Kiel: "also maybe just remove the wooden part of the inventory and bag".

- **2026-12-27: Spirits can't be bought.** They come only from the Spirits banner in Draws. The free ones planned for Daily Day 7 and the bounty chest are not built. The Spirits page, its pearl prices and the server's buy request are gone; the Bag shows and equips them. This replaces the direct pearl price of 2026-12-07 and 2026-12-08. Players in places where paid draws are blocked have no way to get one until those free rewards exist.
  **Why:** Kiel: "also spriits should not be buyable".

- **2026-12-27: Every menu page wears the same title sign.** One helper, `Canvas.titleSign`, draws it at one size ([[Design rules]]). The Store's sign went from 85% to full size, so its tabs moved down and are 60 high. Draws, the last page on the old frame, sits on the same canvas.
  **Why:** Kiel, on the Draws and Spirits titles: "inconsistent size, these are too big". Those two had no mock, so the old frame drew them with its own bigger sign.

- **2026-12-28: The lines on the sea keep their look but use a third of the points, and blocks of them off the screen are hidden.** See [[Gameplay in the game]] for the numbers.
  **Why:** of the web, the dark outlines and the spray, the web cost the most each frame. Joining the lines into fewer strokes looked the same but was slower.

- **2026-12-28: Players can carry a fish from their Bag in their hands.** Tap a fish in the hotbar (or its number key), or "Carry" in the Bag; again puts it away. It stays in the Bag, everyone sees it, a small one lies across both hands and a large one goes over the head. It is put away when it is sold or placed. How it works: `server/Systems/Carry.luau`, `client/Controllers/Carry.luau`, `shared/CarryCode.luau`.
  **Why:** Kiel: "players could also carry the fish they caught while walking when they select in in their inventory".

- **2026-12-27: Pictures download in the order a player meets them, not all at once.** HUD first, then the map's sheets, the player's own tank fish, page art and item icons. Tank fish appear once their picture is here, never grey. The island picker's art goes before all of it. In the Studio place (version 190, not published); joining measured about the same as before with a warm cache. See [[Asset loading]].
  **Why:** Kiel: "fix the slow loading of assets". On joining, 336 page pictures were asked for in one go, in the same queue as everything on screen.

- **2026-12-27: The lines on the sea are drawn with curves, not with an image made by the game.** See [[Gameplay in the game]].
  **Why:** the image way (EditableImage) needs a Roblox permission this experience does not have. Without it players would see a pink and blue checkerboard on the water.

- **2026-12-27: The ride's keys, line bar and cards are see-through cream glass, like the Run button.** Dark outline, dark text, and a pressed key turns orange. Not painted wood, and no solid orange buttons. See [[Gameplay in the game]].
  **Why:** Kiel: "make these guys match the style of the dialogues", then "not woodd, but similar to the button run".

- **2026-12-27: The length of a catch depends on the rarity.** Common and Uncommon are short, Rare and Epic medium, Legendary and up get the full show, and scenes already seen can be skipped. Never the ride. See [[Ride and catch]].
  **Why:** Kiel asked if the 56 second catch was too long for gameplay, and said "let's go with that" to this plan. Players catch hundreds of fish, so a long scene every time gets old.

- **2026-12-27: A hooked fish races in from where the bobber landed.** Proposed in the gameplay mockup, waiting for Kiel's look. The fish swims at the dock, turns, and drags the player off, so a far cast leads naturally to a close fight. See [[Ride and catch]].
  **Why:** Kiel: "casting far away and sudenly it was near doesnt make sense".

- **2026-12-27: No generated sound effects.** The gameplay mockup is silent. The game's sounds should be real recordings from Roblox's own audio library, picked in Studio. See [[Ride and catch]].
  **Why:** Kiel: "I dont want ai slop sound effects".

- **2026-12-27: A lookout deck on the main island's hilltop.** The bushes beside the lighthouse make way for a deck with a campfire, 18 seats, a telescope and string lights, open to the sea on both sides. Kiel on the pictures: "thats better", then "yes upload it bro". See [[Lookout]].
  **Why:** Kiel, on a screenshot of the hilltop: "i also need a better view here so players can hang out".

- **2026-12-27: You cast only from your own island's dock.** Each island's throwing line carries its plot number (`Index`), and `shared/CastZone.luau` lets only that plot's owner use it, on the server as well as on screen. The "Fishing spot" card shows at your own dock only. A line without a number, such as one on a shared pier later, is open to everyone. In the Studio place (version 146, not published), tested in a playtest: no cast without an island or at two other docks, also with `CastStart` sent straight to the server; a full catch at the own dock.
  **Why:** Kiel: "also I shoundt be able to cast in other islands".

- **2026-12-27: The aquarium gets higher itself, not lifted on a hill.** Twice the water height, straight on the sand, standing sideways along the left so the way from the dock to the bridge is open. One plank path, open sand. Kiel approved it from the design board (section 8): "I like the new one, apply it to every island". It is in the Studio place (version 142, not published). See [[Home island]].
  **Why:** Kiel: "all aquarium should be higher and need a better placement in the island, redesign the small island per player, make em better not cluttered", and on the first version, a tank on a rocky hill with steps: "thats not what I meant, I mean higher or bigger aquarium via height, not a stone with a stair", then "and maybe standing sideways so the way isnt really blocked".

- **2026-12-27: The 3D world is being repainted to match the fish models.** Clean colour, soft gradients, dark tinted outlines and small shine marks replace the brush-stroke textures. The three texture sheets keep their layout, so the models stay as they are. Read as the world only, not menus or icons. Kiel approved it with the dark outlines, and it is in the Studio place (version 132, not published). See [[World textures]].
  **Why:** Kiel: "retexture everything in the game, I want it to match the art style of the fish models", then "Yes, with dark outlines" on the card.

- **2026-12-27: No fish weighs under 5 kg, and light fish are built bigger.** All kinds under 100 kg got new ranges in `Fish.luau`, in about their real order (Clownfish 11 to 35 kg). 1, 5 and 10 kg were compared in the tall tank: 5 kg reads clearly, 10 adds little. When a tank gets full the largest fish shrink the most, so a small one is still about 2 studs among 24. Fish caught before keep their size class and get a weight in the new range when a save loads. Formula: [[Fish models]]. ![[small-fish-before-after-2026-12-27.jpg]]
  **Why:** Kiel: "those are too small bro, like they even cant be seen in a aquarium, maybe 1kg minimum for all?", "or maybe more?", "u judge it".

- **2026-12-27: Only its kg decides how large a fish is.** A heavier fish is always larger, whatever its kind. A fish too large for the glass is made to fit. Formula: [[Fish models]].
  **Why:** Kiel, asked if the fish in the tall tank should all be bigger: "it really should depends on their kg honestly".

- **2026-12-27: All 66 fish models and the eight waiting icons are on Roblox, and the fish swim in the tanks.** Ids are in `assets/art/fish-model-ids.json` and `icon-asset-ids.json`; the models sit in `ReplicatedStorage.FishModels` in the place (saved, not published). The Dragon Arowana and Leafy Seadragon joined `Fish.luau` as Legendaries. How it went: [[Fish models]].
  **Why:** Kiel: "yes upload em all, including the fish models".

- **2026-12-27: A fish's size follows its kg, and Legendaries and above weigh more.** Minimums: Legendary 2,000 kg, Mythic 10,000, Divine 50,000, Secret 100,000, updates included (`Fish.luau`). Sizes are squeezed, so a seahorse still shows beside a whale. See [[Fish models]]. ![[fish-sizes-by-kg-2026-12-27.jpg]]
  **Why:** Kiel: "in the game, it's based on kg" and "but legendaries above should have higher minimum kg". Before this a clownfish was as big as a whale, and the Phoenix Fish weighed 10 to 80 kg.

- **2026-12-27: The Phoenix Fish is sculpted again, and its fire flies behind it.** It now has a longer scaled body, a rounder face with a smile, cream flame plumes behind the cheeks, and separate flame feathers that run from red to yellow in crisp steps. The fire leaves the fin tips, is drawn behind the fish and gets shorter when the fish slows, so the fins and face always show. See [[Fish models]]. ![[phoenix-2026-12-27.jpg]]
  **Why:** Kiel: "can u make the phoenix better?". It was one of the oldest sculpts, and the fire hid its fins.

- **2026-12-27: All four Mythics are sculpted, glow in their own colour and have stronger effects.** The Sakura Bream and Storm Swordfish are sculpted from their new icons, which ends the hold on the Mythics. Glow colours: bream pink, swordfish electric violet, serpent sea green, phoenix fire orange. The serpent leaves a wake of flowing water instead of thin lines. The phoenix swims with one wave that grows from a steady head to a whipping tail, a few strong strokes and then a glide. The swordfish throws forked bolts, arcs between its fins and has big strikes about every seven seconds. The Legendaries' gold is lighter and their stars are half the size. On the design board only. See [[Fish models]]. ![[mythics-2026-12-27.jpg]]
  **Why:** Kiel: "the remodel of some in the mythic", "make the trail better and the phoenix fish swimming animation bbetter", "these mythics should have their own color glow", "more lightning for the storm swordfish", "the glistening effect of the legendaries are too big" and "why not make the gold aura lighter".

- **2026-12-27: The 66 base-game fish have new rarities, rated on looks, and three have new names.** 25 fish move: 14 up, 11 down. The game now has 14 Common, 15 Uncommon, 16 Rare, 11 Epic, 6 Legendary and 4 Mythic fish, counting the two that wait for their icon upload. Every score is in the picture. The Sea Serpent goes up to Mythic and gets its own water effect; the Crystal Marlin comes down to Legendary. New names: Tidecaller Serpent (was Sea Serpent), Starcrown Whale (was Blue Whale), Royal Kraken (was Kraken). Their ids stay the same, so icons and saves still match. Price and catch distance follow the rarity. ![[rarities-by-looks-2026-12-27.jpg]]
  **Why:** Kiel: "reroster the whole main fishes coz I dont think some doesnt deserve the rarity they have, rate them in their appearance", then "put the leafy dragon to legendary, rename sea serpernt into a better one" and "same with the whale and kraken".

- **2026-12-27: The Legendary glow is a gold rim with a soft halo.** A thin bright gold line hugs the fish's outline, a soft gold halo sits behind it, a light runs along both, fine gold dust drifts off, and gold four-point stars like the ones on the icons twinkle round the fish and on its body. The Crystal Marlin lost its old trail and crystal chips and glows like the other Legendaries. On the design board only. See [[Fish models]]. ![[gold-glow-2026-12-27.jpg]]
  **Why:** Kiel: "I need a better gold glow", "where are the glistening effects, also remove the trail and crystal effect of the marlin".

- **2026-12-27: The Dragon Arowana and Leafy Seadragon are the two new Legendaries, and the Blue Whale is rebuilt from its icon.** Both new fish are sculpted from icon option B and are on the design board. They are listed in `COMING` in `tools/fish/build.py`, not in `Fish.luau`, until their icons are on Roblox; otherwise players would catch a fish with no picture. The whale's crown is now one gold piece with a tall blue crystal, a jewelled peak and two flame tongues. See [[Fish models]]. ![[whale-arowana-seadragon-2026-12-27.jpg]]
  **Why:** Kiel picked "Arowana B and Seadragon B", and on the whale: "still aint identical, specially the crown".

- **2026-12-27: The Pearl Nautilus and Treasure Crab are kept for Mythic; two plainer Legendaries are drawn instead.** The nautilus and crab designs join the Galaxy Manta as ideas for later Mythics (icons in `assets/art/sheets/mythic-options`). The new Legendary ideas are the Dragon Arowana and the Leafy Seadragon, two icon options each in `assets/art/sheets/legendary-options`; Kiel picks before any model is made. A Legendary gets one or two gold accents, not crowns, gems and treasure. ![[new-legendary-icon-options-2-2026-12-27.jpg]]
  **Why:** Kiel: "both of the suggestions u make they look myhtic grade".

- **2026-12-27: The Kraken's hood has the front's design all the way round, and the Blue Whale is longer.** The back of the hood repeats the pale panel, star, jewel, small marks and gold flames of the front; the hood's shape is the same. The whale is about 45% longer from the eye back. See [[Fish models]]. ![[kraken-back-longer-whale-2026-12-27.jpg]]
  **Why:** Kiel: "not the shape of the krakens head but continue the fornt design to its back" and "make blue whale more longer".

- **2026-12-27: The Megalodon and Coelacanth are Epic, and two new Legendaries take their place.** Both lost the gold aura, on the model and on the icon, and moved to Epic in `Fish.luau`. The new Legendaries are the Pearl Nautilus and the Treasure Crab (a royal crab carrying a chest of gold); Kiel picks their icons (two options each) before any model is made. ![[new-legendary-icon-options-2026-12-27.jpg]] The Galaxy Manta is kept as an idea for a later Mythic. The Roblox icons still show the aura until their upload is approved.
  **Why:** Kiel: "megalodon and coelacanth doesnt have that legendary worthy", picked "Two new Legendary fish", and "galaxy manta sounds like a mythic one".

- **2026-12-27: Four Legendaries reshaped after Kiel's look.** The Golden Turtle has a shell of thick gold plates with a gem on top. The Blue Whale is a new model. The Kraken's headpiece is fine gold lines lying on a tall hood. The Sea Serpent has large webbed fins with gold edges. See [[Fish models]]. ![[fish-legendaries-2-2026-12-27.jpg]]
  **Why:** Kiel: "sea serpent fins isnt accurate", "the shell of the golden turtle isnt accurate", "the whole model of blue whale isnt accurate", "krakens headpiece isnt accurate as well".

- **2026-12-27: All 6 Legendary fish are sculpted, and the Narwhal is longer.** Megalodon, Blue Whale, Coelacanth, Golden Turtle, Kraken and Sea Serpent got their own bodies, paint and movement, checked beside their icons. The Narwhal got the longer body the Orca and Beluga have. 62 of the 64 fish are now sculpted; the two Mythics left (Sakura Bream, Storm Swordfish) stay on hold. On the design board only, waiting for approval. See [[Fish models]]. ![[fish-legendaries-2026-12-27.jpg]]
  **Why:** Kiel: "yeah fix that as well. adter that proceed to legendary".

- **2026-12-27: Five Epics reshaped after Kiel's look.** The Giant Squid's suckers sit on the under side of its arms. The Thresher Shark's long and short tail fins are one piece. The Whale Shark is about a third wider. The Orca has the Dolphin's long body and side mouth, with a blunter snout, so it no longer copies its icon's round shape. The Beluga is longer. See [[Fish models]].
  **Why:** Kiel: "why the suction cup of the squid is facing upwards", "the long fin isnt connected to the short fin of thresher shark", "whale shark aint wide enough", "orca should be similar to the dolphin", "beluga should be more lengthy".

- **2026-12-27: All 10 Epic fish are sculpted.** The other nine (oarfish, giant squid, sawfish, thresher, tiger and whale sharks, narwhal, orca, beluga) got their own bodies, paint and movement, checked beside their icons. 56 of the 64 fish are now sculpted; six Legendaries and two Mythics are left. On the design board only, waiting for approval. See [[Fish models]]. ![[fish-epics-2026-12-27.jpg]]
  **Why:** Kiel: "after fixing that proceed to epic".

- **2026-12-27: The Mythics are not sculpted yet.** Drafts of the Sakura Bream and Storm Swordfish exist in `tools/fish/mythics.py` (`DRAFTS`), but no build uses them and the board keeps the old models. Wait for Kiel's go-ahead. See [[Fish models]].
  **Why:** Kiel: "dont sculp the mythics yet".

- **2026-12-27: The Sakura Bream and Storm Swordfish have new icons.** The bream curves through the water with long petal fins and blossoms; the swordfish arches, with four lightning blades on its back and no cloud. Two plainer versions were rejected ("that even looks worse than the first orig one"): a Mythic icon needs long, rich, flowing fins and our painted style. The game still shows the old icons until their upload is approved. ![[mythic-icon-options-2026-12-27.jpg]]
  **Why:** Kiel asked for both to be redesigned in "the art style of our fishes", and picked option A for each.

- **2026-12-27: All 12 Rare fish are sculpted.** The other 11 got their own bodies, paint and movement, checked beside their icons. Of the 18 Epic and higher fish, only the Crystal Marlin and Storm Swordfish changed (next entry). On the design board only, waiting for approval. See [[Fish models]]. ![[fish-rares-2026-12-27.jpg]]
  **Why:** Kiel: "next remodel, rare".

- **2026-12-27: The Crystal Marlin has a new shape, and the Storm Swordfish has no thundercloud.** The Crystal Marlin's icon and model now dive with the bill down and the tail curled up, with a row of standing crystals for a back fin. Every other billfish leaps with the bill up. The Storm Swordfish's icon lost its cloud, and its model the violet mist; the lightning stays. The game still shows the old icons until their upload is approved. ![[billfish-icons-2026-12-27.jpg]]
  **Why:** Kiel: "redesign crystal marlin coz its the same shape as the storm swordfish" and, on the Storm Swordfish, "remove the thunderclouds".

- **2026-12-27: All 14 Uncommon fish are sculpted.** The other 12 got their own bodies, paint and movement, checked beside their icons. The 29 Rare and higher fish are unchanged. On the design board only, waiting for approval. See [[Fish models]]. ![[fish-uncommons-2026-12-27.jpg]]
  **Why:** Kiel: "after that go with the uncommon".

- **2026-12-27: The cowfish has one mouth, the tube.** The smile line under it is gone from the model and from the icon (`assets/art/icons/cowfish.png`, repainted with ChatGPT). The game still shows the old icon until its upload is approved. See [[Fish models]].
  **Why:** Kiel: "the mouth of the cow fish is a bit redundant, what's the real one"; a real cowfish has only the small tube mouth.

- **2026-12-27: All 18 Common fish are sculpted.** The other 17 got their own bodies, fins, paint and a closed smile, checked beside their icons. The other 41 fish are unchanged. On the design board only, waiting for approval. See [[Fish models]]. ![[fish-commons-2026-12-27.jpg]]
  **Why:** Kiel: "focus on remodeling these guys first like what u did to the six main".

- **2026-12-27: Sculpted fish rest with the mouth shut, and the Common fish are sculpted next.** The six main fish keep a closed smile and open it softly about once in 12 seconds. The other 58 stay as they are until each is sculpted; the 17 other Commons come first. On the design board only. See [[Fish models]].
  **Why:** Kiel: "mouths a bit awkward" and "they dont need to constantly open and close it"; "dont change the others yet, just the main ones coz the model of others are not that good"; and, on the Commons, "focus on remodeling these guys first like what u did to the six main".

- **2026-12-27: Every fish mouth closes fully, and long bodies move in waves.** The mouths of the 64 fish shut with the lips touching. The moray eel swims like a snake, with waves running from head to tail; the octopus's arms ripple one by one; the phoenix's fins flow and its fire comes off the fin tips. On the design board only, waiting for approval. See [[Fish models]]. ![[fish-swimming-2026-12-27.jpg]]
  **Why:** Kiel: "these mouths should learn how to properly close", "same with all fishes", and "make it look like a reel eel that is like snake when moving".

- **2026-12-27: Fish are sculpted in 3D with the icon as reference, mouth included.** Each gets its own smooth body, cut-in mouth, fins and paint; the icon picture is not pasted on. Six first (clownfish, great white, salmon, octopus, moray eel, phoenix), on the design board only, then the other 58 once Kiel likes them. See [[Fish models]]. ![[fish-sculpted-six-2026-12-27.jpg]]
  **Why:** Kiel: "still unsatisfactory like 99% of em all. also match the mouth bro", "must be a 1 to 1 replicate", and on using the icon art itself, "well not exactly like that bro, u know what each fish really looks like".

- **2026-12-27: Every fish model must be recognisable beside its icon.** All 64 were rebuilt against their icons: same pose, proportions, colours and face, with a dark outline built into the mesh and a resting curl in the body. The board shows each one at its icon's angle. On the design board only, waiting for approval. See [[Fish models]]. ![[fish-all-64-2026-12-26.jpg]]
  **Why:** Kiel: "some models doesnt even remotely look like the one in their icons or pictures bro" and "improve models".

- **2026-12-26: Fish fins beat to the real swimming speed, and a blink folds the eye itself.** On all six test fish, fins and tail speed up and slow down with the fish. The separate eyelid is gone; the eye closes into a curved line on the face. On the design board only, waiting for approval. See [[Fish models]].
  **Why:** Kiel: "match the fin movement to the speed", "not just the phoenix but all of em"; and "blinking animation of all looks off".

- **2026-12-26: A Mythic fish carries its own effects, and they flow; no flame-shaped stickers.** Every fin of the phoenix leaves a trail of fire that stays in the water, and two wings of fire open every seven seconds. This replaced a first try with flame pictures, a sun wheel and a ring. Mouths on all fish lie flush with the face. On the design board only, waiting for approval. See [[Fish models]]. ![[phoenix-fire-2026-12-26.jpg]]
  **Why:** Kiel: "phoenix fish not that much effect to distinguish it as mythical"; on the first try, "the effects of the phoenix looks shit", "its like fire emojis just yk"; on the second, "when the phoenix fins moves, the fire follows. the fire should be like a trail, but i like the amount and idea"; and "the mouths of the fish are too far out to the body".

- **2026-12-26: Fish models and their animation go on the design board before anything is built in the game.** Fish must look alive: eyes blink and look, mouths move, and bodies bend with bones instead of stiff parts. Mythics must look special. The six test fish were rebuilt this way and wait for approval. How: [[Fish models]]. ![[fish-models-2026-12-26.jpg]]
  **Why:** Kiel: "U have to show me the models in the design board before u build it, as well as the animation"; on the first version: "doesnt look alive, eyes and mouth should be moving, some animation looks stiff", and on the phoenix, "looks shit for a mythic one".

- **2026-12-26: The Aquarium page is the approved mock, and tanks come in six sizes.** Fishbowl 3 fish (free), Small 5 (5K), Big 8 (250K), Reef 12 (25M, Rebirth 1), Deep 16 (100M, Rebirth 3), Ocean dome 24 (1B, Rebirth 5); the numbers live in `Data/Tanks.luau`. One Upgrade button replaces buying single slots. Old saves round up to the next size. The tank model on the island does not change with the size yet. ![[aquarium-page-2026-12-26.jpg]]
  **Why:** Kiel on the old page: "is this even remotely close to the mockup u made before"; on the mock: "yeah, there it is".

- **2026-12-26: The leaderboards leave the ways to the shops open.** Heaviest Catch and Robux Spent flank the cave pier at x -18.5 and 18.5, in front of the lagoon; Richest Tank stands on the right front deck at (44, -90) with its back to the sea. The opening to the fish market is about 33 studs wide (was 23). Walked in play: both shops, both side walkways, the two front bridges, the cave pier and the ferry. ![[boards-spacing-2026-12-26.jpg]]
  **Why:** Kiel: "the spacing bruh, almost covered the way".

- **2026-12-26: Cream cards over the world are see-through.** `Theme.GLASS` 0.5 for the card and `GLASS2` 0.35 for key caps, chips and dialogue choices; `Kit.halo` puts a thin cream edge round the text so it reads over dark wood and rock, and the orange name line is darker (`Theme.NAME`). It covers Run, the E prompt, the dialogue, the "Fishing spot" card and the HUD's power, fight, ride, toast, weather and stock cards. Full screens stay solid. ![[glass-cards-2026-12-26.jpg]] ![[glass-dialogue-2026-12-26.jpg]]
  **Why:** Kiel: "I need somthing with more transparency, same with the other things that has the same design".

- **2026-12-26: No fishing from the hub decks.** The two throwing lines on the plaza's railed front decks are gone; casting is only from the open end of the eight island docks. This drops the shared hub fishing of the Party Pier idea in [[World map]].
  **Why:** Kiel, on the card over the railed deck: "this aint a fising spot".

- **2026-12-26: No hook button; casting is explained by one line of text at the bottom of the screen.** The words follow the phase and the input: "Hold left click, then let go to cast", "Let go to cast", "Press R to reel in", "Click now to hook it!" (touch: hold or tap the text itself; a bite takes a tap anywhere). The floating card stays only as the "Fishing spot" marker from a distance. Replaces the icon-only cast button of 2026-12-04. ![[cast-text-2026-12-26.jpg]]
  **Why:** Kiel: "i dont want the icon anymore, so a text below the screen only".

- **2026-12-26: The island tanks are clear and empty, and stair ropes are solid.** The tank model is only the frame now: sand, rocks, kelp, corals and the treasure chest are out of `lib-tank.js`. The build tints the water faintly and adds a flat pale floor. One upload, approved by Kiel: Model 125628397863535 (`tank-2026-12-26.glb`). All four staircases have rope walls. ![[clear-tank-2026-12-26.jpg]]
  **Why:** Kiel: "i need a clear aquarium, no teraformation inside", and on the passable bridge ropes, "same as the rope in the stairs"; then "yeah why is there a chest".

- **2026-12-26 (fourth pass): bigger boards, one card style for prompts and tips, open sea, solid ropes and stalls.** Studio v117, no upload.
  - Leaderboards are 2.4x their first size, top 5, name over score.
  - The E prompt is a cream card like the speech bubble (`Controllers/PromptBubbles`): key, keeper's name, action. On touch the card says Tap and is the button.
  - The floating rod is gone. `Controllers/CastTip` floats a card at the nearest throwing line: "Fishing spot, walk to the edge to cast", then "Hold the hook button, then let go to cast".
  - Ramps and lane buoys show only during the ride (`Controllers/SeaLanes`), per player. Scenery (mangroves, rocks, wrecks) stays.
  - Rope walls now also line the island bridges and docks; the dock's sea edge stays open. A jump still clears them.
  - Each stall with a keeper has one invisible block over it, so nobody gets behind the counter.
  - Pictures: ![[boards-2026-12-26b.jpg]] ![[prompt-2026-12-26.jpg]] ![[cast-tip-2026-12-26.jpg]]
  - **Why:** Kiel: "leaderboards too small", "match it with the design of the dialogue", "instead of a reel icon, it should be like an instruction", "should not be visible until the reel tooks in", "the rope of the bridges still passable", "there should be an invisible barrier around the npc stalls".

- **2026-12-26: The hotbar is spaced looser than its mock.** 10 px between slots, the end slots clear of the tray's bolts by about the same, the row centred in the tray, and numbers and weights inside their slots (`Controllers/Hud`). Checked on desktop, iPhone 7 and iPhone 16 Pro sizes: it stays clear of the joystick and jump button. ![[hotbar-2026-12-26.jpg]]
  **Why:** Kiel: "spacing not that ogod"; the end slots sat on the bolts and the numbers hung off the slot corners.

- **2026-12-26 (third pass): open decks, running, floating dialogue, bigger boards, lighter client.**
  - Walking speed 20, running 38 (`Config`): hold Shift, tap the Run button, or press the left stick. Roblox's shift lock is off because it uses the same key. Rope rails have an invisible wall so runners do not fall off the decks; a jump clears them.
  - Keepers talk in a speech bubble beside their head with the choices under it (`Controllers/Dialogue`). The full-screen Talk page is gone. See [[Stall keepers]].
  - Leaderboards are 1.5x bigger and list the top 6 (`Controllers/WorldBoards`). Two flank the cave pier, Richest Tank stands on the plaza's right edge.
  - Furniture and crates stand along the rails; the middle of the plaza and both front decks stays empty.
  - Casting works only at the front decks' middle stretches and the island docks, within 3 studs of the line, each marked by a floating rod.
  - Rowboats have plank floors above the water and stay out of the fishing spots. Brass collars cover the rope loops on the tank posts.
  - Boats and buoys move only within 220 studs of the camera; small and far pieces cast no shadow; streaming target 600 studs (was 1024).
  - Pictures: ![[plaza-2026-12-26.jpg]] ![[keeper-dialogue-2026-12-26.jpg]] ![[rowboat-2026-12-26.jpg]]
  - No upload was needed.
  - **Why:** Kiel: "leaderboards too small", "rope is cut out", "some of these pop out outside the real thing", "game is too laggy", "add a run mechanic", "is this boat even real", "why am I able to pull here", "not walkable enough", "i need simple dialogue similar to grow a garden, a floating one beside the npc".

- **2026-12-26 (second pass): the leaderboards stand clear of the cave pier, the rebirth kiosk faces the stairs, and vines hang only on measured cliff faces.** Boards at x -22.5, -11.5 and 18, turned toward the arriving player. Kiosk at (38.5, 75.2) on the summit. Vines cut from 18 to 8.
  - Also: keepers visible from the player camera (higher awnings and beams at the fish market, surf shack, gift hut, kiosk), no palm in the left staircase, wider cave pier rail, railed landing, tank rocks inside the glass, a second plot sign facing the bridge, a ramp at each bridge end, ramps inside the lanes, whale bones open to ride through, stream lowered onto its rock.
  - One upload of the 39 changed pieces: Model 80481897380711 (`fix-2026-12-26b.glb`). Studio saved as v106.
  - Pictures: ![[map-2026-12-26-boards.jpg]] ![[map-2026-12-26-kiosk.jpg]] ![[map-2026-12-26-vines.jpg]] ![[map-2026-12-26-island.jpg]]
  - **Why:** Kiel found a board blocking the way to the cave keeper, a badly placed kiosk and floating vines after the first pass was reported as done. Kiel approved the upload ("ok").

- **2026-12-19: The plaza waterfall is moving water, not a painted mesh.** Scrolling Beam ribbons in two layers (blue body, white streaks) pour over the lip, with foam, spray and mist particles and terrain water in the stream above (`tools/forge/waterfall.luau`). The painted Waterfall and Foam meshes are no longer placed.
  **Why:** the user said "the waterfall aint real" and was not satisfied with the first fix.

- **2026-12-19: Bridges have walkable floors, stairs are kept clear of rock, and the island tank is 1.5x bigger.**
  **Why:** the user found the bridges unwalkable, rocks blocking the lighthouse stairs, and the aquarium "too small".

- **2026-12-17: Map models are made at painted quality with shared ChatGPT texture sheets; the flat-colour map is dropped.** **Why:** the user rejected the partial Studio build and its plain models, and asked for something better than the mock map. Method: [[Painted 3D models]].

- **2026-12-17: Map models are made with Baku (headless Blender), and the map is built by script.** Baku 0.7.2 is in `C:/Users/titus/Tools/baku`; Blender 4.5 in the same Tools folder is the backup. The first piece is the hub, plot 1 and one sea lane; the other seven plots, lanes and the Party Pier follow once the user has walked around it. See [[Building the map]].
  **Why:** the user asked for "that better headless connection to blender" and chose "Yes, use Baku" when shown the options. A script lets one plot become eight without hand placing.

- **2026-12-17: The repo keeps finished art, approved mockups and design boards, not the raw material.** Generation sheets, board cut-outs, concept renders, check pictures, retired icons and one-off scripts were deleted (about 700 MB). Committed ones can be restored from `7294ea7`.
  **Why:** the user asked to "clean the project, everything that is not needed", and approved the list.

- **2026-12-17: The HUD uses its mock's art, with the game's own layout.** Signs, slots, hotbar, bag plank, hook button, clock, Store icon and alert badge come from the mock's layers. Different from the mock on purpose: the hook is centred and replaces the hotbar at the throwing line, and Draws and pearls stay. Weather other than sunny keeps its own icon.
  **Why:** the audit found the HUD used none of its mock's layers; the user approved swapping the pictures only.

- **2026-12-17: A red "!" only shows when there is something to collect.** Daily: the day's reward, a finished bounty or the bounty chest. Rewards: the group reward (off until `Config.GROUP_ID` is set). Rebirth: every requirement met. Index, Draws and Store never show one.
  **Why:** the badges were built but nothing ever switched them on.

- **2026-12-17: Every board hangs from the very top of the screen,** so the title sign's ropes run off the edge as on the mocks (`Ui/Router.luau`). The free space sits below the board.
  **Why:** the user flagged ropes ending in mid-air ("ropes?") when the board was placed under Roblox's top bar.

- **2026-12-17: The golden light behind Claim and Reveal moves.** The soft glow stays still, the rays turn slowly (one turn in 40 seconds) and the sparkles pulse out of step. It holds still for players who use Roblox's reduced motion setting.
  **Why:** the user asked "why the gold effect is static".

- **2026-12-17: A ride has the same rarity on every screen: the Surf Shack mock's.** Bodyboard Common, Skimboard Uncommon, Surfboard Rare, Paddleboard Epic, Wakeboard and Water Skis Legendary, Jet Board and Hydrofoil Mythic. The Shop's Rides tab and the Bag follow it.
  **Why:** the Shop showed other rarities for seven of the eight rides; the Surf Shack mock is the approved one.

- **2026-12-15: The hook button only shows at the throwing line, in the hotbar's place.** The line is any part tagged `CastZone` (`shared/CastZone.luau`); the server checks it too. A place with no tagged parts allows casting anywhere. Both the hook and the hotbar are centred at the bottom.
  **Why:** the user said the hook "should only appear if the player is near to the throwing line, and the inventory would go invisible and the hook will replace it".

- **2026-12-15: Screens are drawn from the approved mocks' own layers, at the mocks' numbers.** A screen with `canvas = true` draws on a 1672x941 board with `Ui/Canvas.luau`, which has the same helpers as `tools/ui-match/mock-lib.ps1`. Done: Claim, Shop, Surf, Store, Bag, Index, Rebirth, Daily, Rewards, Reveal. The HUD and Leaderboards followed on 2026-12-17, Tank on 2026-12-26.
  **Why:** the user asked to "check if ure even really using the assets in the mockups"; the game used 1 of about 220.

- **2026-12-14: Leaderboards show the Top 100, not the top 10.** Each board (Heaviest Catch, Robux Spent, Richest Tank) is a scrolling list of 100, and the note reads "Top 100 across all servers, updates every 2 minutes." In the game since 2026-12-17, drawn from the mockup with players' real Roblox headshots. Only about 13 rows per board exist at a time and are reused while scrolling, so 300 rows stay cheap on phones.
  **Why:** the user asked for it ("should be top 100") while reviewing the Leaderboards mock.

- **2026-12-14: The aquarium is one tank that grows, not a row of 1-by-1 jar slots.** Early sizes are bought with coins; the biggest ones also need rebirths. The page shows one big painted tank with the placed fish swimming inside, a strip of small fish cards under it, and an "Upgrade tank" plank with the next size and its price. The tank on the player's plot is swapped for the bigger model at each upgrade, so other players see it.
  First proposal for the sizes (numbers to tune): Fishbowl 3 fish (start), Small tank 5 (5K coins), Big tank 8 (250K), Reef tank 12 (Rebirth 1 + 25M), Deep tank 16 (Rebirth 3 + 100M), Ocean dome 24 (Rebirth 5 + 1B). This replaces the 8 base slots plus single rebirth slots in `Rebirth.slotUnlocks`.
  **Why:** the user asked for "a better aquarium, starting with a small one but progressively getting bigger, not 1 by 1 slots", then chose coins-then-rebirth growth, the tank scene with a fish strip, and the same sizes in the world.

- **2026-12-13: The Bag reuses the Shop panel (`shop-panel.png`),** drawn about 15% wider to fit the Bag board's shape, instead of the Bag board's own panel. The Bag also keeps the plain title sign and the Shop's tab size, and shows the game's five tabs (Fish, Rods, Bait, Rides, Spirits), where the board has four.
  The Bag has no grid tray behind the cards and no roped panel behind the detail column; both sit straight on the panel (user, 2026-12-13: "remove the board behind this and this").
  The mock shows the game's rarities rather than the board's: Butterflyfish is Common in `Fish.luau`, and the board labels it Uncommon. Header bars exist for all 8 rarities (`ui/layers/bar-<rarity>.png`).
  **Why:** the user chose "Reuse Shop panel" after seeing both side by side; the pages stay consistent.

- **2026-12-13: Store tabs other than Passes have no hero card.** Their items sit in one centred row of the same 282×286 cards, in the middle of the grid area, as the game's Store screen already centres short tabs.
  **Why:** the user chose "Keep one row" after seeing all four tabs. The board draws only the Passes tab, and only VIP has hero art; keeping the card size the same keeps the page steady when switching tabs.

- **2026-12-13: The Store card grid is even, like the Shop's.** 282×286 cards, 16 px between columns and 8 px between rows, so the two rows span the VIP hero card exactly. The board's rows differ by about 12 px in height. Card text keeps the Shop's ink rather than this board's darker brown, so the pages match each other.
  **Why:** the user asked for even card spacing on the Shop ("still no, also the size of the empty one is off"); the same rule keeps the Store consistent with it.

- **2026-12-13: Pearls can be bought with Robux but never sold.** The Store keeps its Pearls tab, so the Store page has four tabs: Passes, Boosts, Coins and Pearls. The board shows three.
  **Why:** the user said "u cant sell pearls, only buy em, coz they are prem currencies".

- **2026-12-13: Page tabs are all the same size** (246×80 at y 166 on the 1672×941 board, 5 px clear of the title sign), active or not. Each has the icon and label centred together, at the same icon and text size. The board draws the active tab larger; this is a deliberate deviation. The Shop card grid is also even (244×276 cards, 8 px gaps) rather than copying the board's uneven columns.
  **Why:** the user said "not the same size" about the Rods/Bait tabs and flagged uneven card spacing.

- **2026-12-13: The Shop's pass-2 layers are accepted as they are,** including the small colour gaps on tab-teal, pill-green, rib-rare, rib-epic and card-paper. No code tinting. They replace the older layers.
  **Why:** the user saw the board-vs-layer review sheet and said "looks fine to me".

- **2026-12-10: The Shop panel is one layer (`shop-panel.png`, frame and floor together), not border-over-wood.** It was regenerated from the board's own panel (isolated on magenta, contents removed) and matches the board: aspect within 1.2%, shape IoU 0.971, rim and floor colour within about 7 levels. The older `panel-border.png` and `panel-wood.png` were orange and thin, and stay only for screens not yet matched. Each screen's panel gets the same treatment when we reach it.
  **Why:** the user asked for 1:1 with the board. A single layer regenerated from the board panel matched it. Splitting it into rim and floor made ChatGPT move the rim again, and the two-layer set never matched the board's colours.

- **2026-12-10: UI work never regenerates fish or item icons.** The hotbar and every other page use the game's existing icons in `assets/art/icons/` (chibi fish, bamboo starter rod), even where a design board draws them differently. Only UI chrome (frames, planks, buttons, HUD icons) is regenerated to match the boards.
  **Why:** the user said "do not regenerate the fish assets" and "we have the assets for that".

- **2026-12-10: UI is rebuilt in React-Lua, from regenerated layers.** Every UI piece is its own ChatGPT generation (blank, no text), in `assets/art/ui/layers/`. Pieces are never cut out of the boards. The panel is two layers, a border with ropes over a wood interior. Pages are rebuilt with jsdotlua React 17 (Wally, `ReplicatedStorage.Packages`). See [[Generating UI layers]].
  **Why:** cut pieces had seams, streaks and clipped outlines however they were patched, and the user asked to "regenerate assets first, layer by layer" and to "use react luau".

- **2026-12-08: Mythic+ fish keep their original designs, redrawn in the house style.** They are premium through pose and elemental fins, with no emblems or gold filigree. 34 off-style icons were redrawn ([[Off-style assets]]).
  **Why:** the user said "use the original design earlier, but make em better". A plain chibi version "feels like a normal fish", and the ornate one did "not fit the current style" ("why did u add like a emblem").

- **2026-12-08: Draw results are a full-screen reveal, not a board card.** Night sky, a shooting star coloured by the best rarity, one-by-one reveals, then a row of tall cards. See [[Gacha reveal references]].
  **Why:** the user said "remove the board here and just the draws" and to use Genshin as the reference.

- **2026-12-08: Draws page added** (Spirits, Limited Rods, Limited Boards; see [[Draws]]). It replaces "no random eggs": the odds are on screen, pity is 60, duplicates refund pearls, and players flagged by PolicyService are blocked. Spirits keep their direct pearl price as the non-random route.
  **Why:** the user asked for "another page for draws, that includes the spirits, limited rods and surf boards".

- **2026-12-08: Type and icon sizes went up about 1.3× on pages and 1.5× on the HUD.** Theme.T is now caption 18 / label 21 / body 23 / title 30 / display 38 / hero 58. Panels fill 90% of the screen (was 84%).
  **Why:** the user said font and icon sizes were "inconsistent and too small compared to the design board". Measured against the boards, HUD text was 1.5–1.8× too small.

- **2026-12-07: Pages are built 1:1 from the section 4 Boardwalk boards** (page-ref-*.png). Shared parts live in Widgets: `pins`, `woodCard` (light rivet board), `tag` (cream name plank), `jar` (Aquarium glass tank), `band`, `ribbonBox`, board-style `badge`, and a `big` card. Tabs are 62 px planks; the tip strip is a light plank.
  **Why:** the user said Studio "is not even the same" as the boards and asked for a 1:1 result, then "some pages still doesnt match the board".

- **2026-12-07: Spirits ship with 7** (the board set), equip 1 (2 at Rebirth 3), bought directly with Pearls. No random eggs.
  **Why:** the user said "spirits too, not many", and direct purchase avoids loot-box rules.

- **2026-12-04 (draft): premium currency = Pearls,** replacing gems. Spent on cosmetics, convenience, timed boosts and rebirth perks, never on fish or rarities. See [[Pearls]].
  **Why:** the user asked for a premium currency and what players buy with it; the existing rule bans selling fish or rarities.

- **2026-12-04: user approved building the Boardwalk kit** ("yes").

- **2026-12-04: HUD + all pages go Boardwalk** (weathered wood planks, rope, brass rivets, driftwood beige / sea teal / buoy red). The cast button has no "CAST" text: an icon-only button with the hook icon.
  **Why:** the user picked reference A and said the label was confusing and the icon was wrong ("consider all pages").

- **2026-12-04: HUD redesign starts with research.** It covers Roblox hits *and* games outside Roblox, with motion counted as part of the design. Codex generates reference images before any code changes.
  **Why:** the user said the HUD "feels AI-ish" and asked for research first and for motion to be considered.

- **2026-12-04: This vault is the project brain.** Research, decisions and lessons go here, not only in chat.
  **Why:** the user asked for it.

- **2026-11-30: One panel size scaled to fit** (1280×762 full, 660×502 small), with deeper padding at the corners.
  **Why:** the old "compact" size made content spill onto the frame on short windows.

- **2026-11-30: Daily and Rewards are separate screens with no tabs.** Rewards has its own HUD button.
  **Why:** matches the board, and everything fits on one page.

- **2026-11-30: Leaderboards open from in-world boards, not the Index.**
  **Why:** the user asked "why is leaderboards in index".

- **2026-11-29: Main HUD = concept F travel bar + concept E numbered hotbar.**
  **Why:** the user picked G first, then switched to this.

- **2026-11-29: The chibi sticker art style was chosen.** See [[Art style]].

- **2026-12-20: No downloaded asset packs; new models come from our own scripts in open-source tools (Baku / Blender).** Free CC0 packs (Quaternius, Kenney) are not used, not even as base shapes. Textures reuse the two painted trim sheets; Roblox AI mesh/texture generators are skipped because every result is a permanent upload.
  **Why:** the user said "I dont want free assets from the net, I want u to utilize tools from open source repos" and chose Baku again on the new laptop.

- **2026-12-20: Map fixes upload only the changed pieces, as one Model asset (136049924448938).** The 44 changed or new pieces went up in `assets/art/models/painted/fix-2026-12-20.glb`; the rest stay from the first upload. Studio place saved as version 84.
  **Why:** uploads are permanent on the user's account, so re-uploading unchanged pieces would only add clutter.

- **2026-12-21: Every plot is the same island.** One `Isle` piece (sand mound, shoreline boulders, shells, tufts) replaces the eight themed islands (boulder steps, arch, ruin, sea claw, volcano, spires, waterfall terraces, turtle). The palms, bushes, boulders, rocky rim and the gap where the bridge lands are the same on all eight plots, drawn from one seeded generator (`layout.js`). Only the bridge length differs, because the hub's front corners are slanted. Uploaded with the flatter grass and rounder bushes as Model 116348450951775 (`fix-2026-12-21.glb`); place saved as version 89.
  **Why:** the user asked "why is there a volcano, I want every plot to be identical". The 2026-12-19 audit's "islands look near-identical" note had been read as a call for more variety; that was wrong.

- **2026-12-21: Plots have no hut; one big aquarium stands in the middle of the island.** The tank is placed at 2.3x (was 1.5x, beside the hut) at the island centre. The Tank prompt and the plot's arrival spot sit in front of it, toward the dock. The fish in the glass scale with the tank (`scale` on the Fish spot). No new upload was needed, because the Hut piece is just no longer placed.
  **Why:** the user said "remove hut and just the aquarium, more bigger aquarium".

- **2026-12-21: The island aquarium is a big glass box tank on a plank plinth, not a fishbowl.** `TankReef` (`tools/forge/lib-tank.js`) is 30 x 18 studs and 20 tall at scale 1: a plank plinth with a rope rim, four chunky posts with brass caps and lanterns, a dark wood frame round the glass, an open plank frame on top so the water shows from above, and inside a sand bed, back rocks, corals, kelp and a small chest. The builder fills it with a tinted water block and a lighter surface (`spots.water`/`waterCorner` in `build.luau`), and three fish float inside. It matches the tank on the Tank page. A tall round tank was also rendered and dropped because it read as the old bowl again. Uploaded as Model 117336458762267 (`tank-2026-12-21.glb`); place saved as version 92.
  ![[tank-reef-render.png]] ![[tank-round-render.png]]
  **Why:** the user said they didn't like the old aquarium ("looks shit") and asked Claude to choose the redesign itself ("u do it urself").

- **2026-12-21: Every hub stall has a keeper you talk to, and the stall's page opens through them.** Six chibi keepers (rod shop, fish market, surf shack, gift hut, lighthouse, crystal cave), modelled in Baku (`lib-npc.js`) and uploaded once as Model 115137375958439. Walking up shows a "Talk" prompt that opens a small speech box with a line and choices such as "Show me rods" or "Sell all fish". The old prompts on the stall spots are off; their teleport tags stay. Where the counter stock hid the keeper (fish market, surf shack, gift hut) they stand out front instead. Place saved as version 94. See [[Stall keepers]].
  **Why:** the user said "every stall should have a npc that we can talk to, like with rod and bait, sell, etc".

- **2026-12-21: Keepers are Roblox R15 characters standing inside their stalls; the stalls were reworked to fit them.** The chibi Baku keepers are gone. Each keeper is built in Studio from a HumanoidDescription with Roblox-made catalog items (hats, hair, beards, classic shirts) and plays Roblox's idle, waving when you talk. Rod shop: the window mullion and middle stock are gone. Fish market: the middle ice table is low and flat. Surf shack: the stock and bunting moved to the right bay. Gift hut: gifts only at the ends. The lighthouse and the cave each got a small kiosk. Stall meshes uploaded as Models 115594724160633 and 73937809811463. See [[Stall keepers]].
  **Why:** the user said "wtf is this? I want them inside every stall and u should use roblox model as base, also redesign the stalls so they can fit inside".

## 2026-12-21: look-check fixes (map side)
- Plot rims are `RimRock1-4` (lib-deco.js): two or three rounded rocks stacked at their own size with a small mossy cap, replacing Cliff blocks stretched into pillars with flat Grass lids.
- Hanging vines are `VinesHang`: uneven strands and leaves. The old `Vines` grid piece is gone.
- Bushes and palms on the boardwalk stand in a `Planter` box. No plant right in front of the leaderboards.
- Island sand round the tank gets lamps, crates, plants, stones and a palm.
- Far peaks are sized and turned differently so the two models don't read as copies. The sea is deeper further out, with sand banks under each island.
- Uploaded as Model 139281363258194. Studio saved as v102.

- **Why:** Kiel's look-check: rims looked like boxes with green lids, vines looked like a grid, plants grew out of the deck, islands were bare.
- Pictures: ![[lookfix-plot.jpg]] ![[lookfix-hub.jpg]] ![[lookfix-vines.jpg]]

- **2026-12-26: Map asset audit: misplaced pieces moved, weak models remade.** Kiel asked to "find off positioned assets and fix em, also assets that looks shit. remake them".
  - Placement (`layout.js`): plot dressing now turns with its plot (`yaw+R()*6`), so all 8 plots match plot 1 to 0.04 studs (they were rotated in world space before). Every bridge has two spans (plot 8 had one). Bushes moved out of the barrel, the plot sign and the tank glass; a doubled flower and boulder dropped; rim bushes lifted off the slope; water-line and back-mountain stones stand on the sand; plaza-edge stones no longer poke through the deck or planters.
  - Remade: cave (stacked-stone walls, roof and cobbled floor, new `CaveSpring` pool, CaveGlow light cut from range 34 to 11 so the shops are no longer lavender), tank reef rocks (stacked rounded stones and a low back wall), waterfall (ragged outer strips, foam over the lip and at the landing), Ferry (painted red and white hull, clean cabin, glass windows), KioskLight (gabled roof, rebirth sign, open front), market fish and NetCrate net, Buoy (painted dome, rarity-coloured glowing lantern), Wreck1-3 (curved lofted hulls), IcePeak1/2 (painted snow), WhaleBones spine, Ramp (framed wave panel, no grey plank).
  - One upload of the 17 changed pieces plus the cave pier: Model 120741866912167 (`fix-2026-12-26.glb`). Studio saved as v103.
  - **Why:** the two audits (one by look, one by measurement) found these; Kiel approved the single upload ("continue brotha").
  - Pictures: ![[assetfix-cave.jpg]] ![[assetfix-ferry.jpg]] ![[assetfix-plot.jpg]]

- **2026-12-27: The gameplay film goes into the game, without arrows, with a tutorial and the film's water.** See [[Gameplay in the game]].
  **Why:** Kiel said "remove the arrow thingy everytime, also make a tutorial at the start of the game. also use the same design of the water and put it in the game, all looks good now, u can put it now in the game".

- **2026-12-27: The server replays every ride instead of steering it.** The client sends its key presses at the end.
  **Why:** steering through the server would lag behind the player's fingers, and trusting the client's result would let cheaters name their own coins.

- **2026-12-27: A jump pays 15% of the fish's base value (times combo, up to 3), a coin on the water 1%.** Claude's numbers, not Kiel's; tune after playtests.
  **Why:** a ride now has two to four jumps and many coins, so each must be worth less than the fish.

- **2027-01-01: The wave follows Kiel's clip in look, not the game's cartoon water.** Realistic navy sea, green crest, low sun; waiting for Kiel's okay. See [[Surf wave]].
  **Why:** Kiel said the first, cartoon wave was "not even remotely close with the reference bro".
- **2027-01-01: The whole catch is built straight into the game, without another film.** Five pulls off the dock at random, one camera behind the player until the fish stops, the distance and a landing ring on a cast, and the fish's weight. See [[Ride and catch]] and [[One whole catch]].
  **Why:** Kiel: "dont make the video, just straight up build it and put it in the game", "maybe remove the sudden camera change while the player is in the ocean before the fish stops moving", "it lacks info on where and how far is the hook is going", "also put info on how heavy that fish is".

- **2027-01-01: The game's sea becomes the film's sea: `client/Sea` with its shape in `shared/SeaShape`.** One calm sea for the whole game with small weak waves at the islands, the big wave only in the ride, the film's sky over each player's own lane. Pictures and meshes are made on the device, so the experience needs "Allow Mesh / Image APIs".
  **Why:** Kiel: "I love the sea", "a mixed style of realistic water and cartoonish other things", "just straight up build it and put it in the game". The flat sea stays as the fallback.

- **2027-01-02: Icons and screens version 2: fish sticker style, loud colours, no wood.** On the board, waiting for Kiel's okay. See [[Icons v2]] and [[Screens v2]].
  **Why:** Kiel on version 1: "should be the same art style as the icons of fishes", "make the weahter much better", "looks redicoulous", "could be better, learn first".
- **2027-01-02: No Sell button on the catch screen.** Only Put in tank and Keep.
  **Why:** Kiel: "remove sell".
- **2027-01-02: The new screens are generated with ChatGPT, not drawn by code.** All in one chat so the icons match; on the board before anything goes into the game.
  **Why:** Kiel on version 2: "Still not good, why not just generate it with a image generation", and "Make sure to generate consistent icons".
- **2027-01-02: Shop, Tank and Sell hang on ropes, and the Index book shows a simple white fish.** Shape of the buttons: Kiel picked A (wide, big icon at the left, two ropes) from three drafts.
  **Why:** Kiel on the generated play screen: "wheres the rope", "put a white fish not a real one".
- **2027-01-02: one coin design in the whole game: the gold coin with a star** (`assets/art/ui/generated/11-coin.png`). Counters, prices, rewards, bags, and the 3D coins on the wave. The star was Claude's pick.
  **Why:** Kiel, on a sheet with an anchor, a star and a crown coin: "only one coin design in the whole game pls".
