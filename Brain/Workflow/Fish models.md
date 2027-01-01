# Fish models

How the 3D fish are made. Scripts are in `tools/fish/`. Status on 2026-12-26: all 64 base game fish are on the design board and wait for Kiel's approval. Since 2026-12-27 all 66 are uploaded and in the game (see the end of this note). Each model beside its icon: ![[fish-all-64-2026-12-26.jpg]]

## Order of work
1. Model from the painted icon in `assets/art/icons/`.
2. Put the models and their animation on the design board, section 6 of [Bait & Ride Concepts](https://claude.ai/artifact/1YmpfBMHSMyYhpsT4GqkBQ).
3. Wait for approval. Only then upload (each upload needs its own yes) and touch the game.

## Sculpted fish
Kiel rejected the parts-built models ("unsatisfactory like 99% of em all") and wants them 1 to 1 with the icons, mouth included. Not with the icon picture pasted on ("well not exactly like that bro"): **a real 3D sculpt with its own paint, the icon as the reference, and you judge the quality before showing it.** 47 are done: the six main ones (clownfish, great white, salmon, octopus, moray eel, phoenix), the other 17 Commons, the other 12 Uncommons the other 11 Rares and the Crystal Marlin. They wait for Kiel's look; the other 17 (Epic and higher) are still parts-built. ![[fish-rares-2026-12-27.jpg]] ![[fish-uncommons-2026-12-27.jpg]] ![[fish-commons-2026-12-27.jpg]] ![[fish-sculpted-six-2026-12-27.jpg]] Swimming: ![[fish-swimming-2026-12-27.jpg]]
- `tools/fish/commons.py` holds the Commons and is the quickest way to add a normal fish: `Icon` reads the outline and fins from `trace/icons.json`, so a fish needs only its colours, markings (drawn in icon pixels), widths, mouth, eyes and beat.
  - A fish drawn turned towards you is really longer than its outline: set `long` (about 1.1) and `push`, which moves the markings forward so the face is not too big. Keep it narrow (`ROUND`, `PLUMP`), or the head becomes a ball.
  - A side mouth is drawn smaller than on the icon (`small`), since it goes round the snout; `seam` bends the shut line into a smile. A thin lower jaw needs a flatter one, or the chin folds (wrasse).
  - Paint no dark edge where a fin grows out of the body; `Icon.fin` does this.
- `tools/fish/uncommons.py` holds the Uncommons and adds to `SCULPTED`. For an animal that is not shaped like a fish:
  - `Free` takes any distance function as its body (puffer ball, stingray, jelly bell, seahorse). `put` places a traced fin by hand. `stalk` makes round arms, tentacles and lures.
  - **A tube mouth is the only mouth.** Cowfish, seahorse and pipefish have an open hole at the end of the tube (`hole`) and no smile line, even where an icon shows one. `shell` keeps the outline out of the hole.
  - A thin body that bends (pipefish) needs slight ring ridges along it, or its long triangles break the outline in the bend.
  - **Nothing may look stuck on.** Kiel spotted a crest with a gap behind the head, feelers standing off the face, folded tentacles and a lantern swinging into the head. Start feelers and fins inside the skin (`feeler` in the lionfish finds the nearest skin), and look at each fish close up from the side, front and back at several moments of its swim, not only in its still picture.
  - A curled tail or tentacle: arms that touch at rest share one outline, which tears into dark webs when they move. Space them out. A curl needs a real gap between its loops too; closing it and painting the spiral on looked like one lump (seahorse; Kiel: "why is this part fully attached"). Bend the root little and the tip a lot.
  - Look at every mouth open, half open and shut. Dark flakes on the snout are outline triangles that turn over: raise `Mouth.steep`, set `half_way`, or draw the open mouth less high (grouper). A dark mark under the shut lip is the painted mouth edge: make `edge` thinner (frogfish).
- `tools/fish/mythics.py` holds the Crystal Marlin and ends with `SCULPTED`, the list the builds use. Its crystals are real six-sided prisms, one bone each; its panes are straight-edged areas in icon pixels.
- `tools/fish/rares.py` holds the Rares.
  - `Arc` is for a fish that its icon shows bent (sailfish, swordfish, dolphin). Give it the middle line of the body in icon pixels. It models the fish nearly straight, still painted in icon pixels, and bends it back for its picture. `up=True` beats the tail up and down. In `looks.json`, lean it by the angle the icon's head points up.
  - Give a fish with an open mouth its own `outline` with a closed, rounded nose. The traced one follows the open jaws and makes a flat, cut-off snout.
  - Where the lower jaw is shorter than a bill, let the lower lip meet the bill at a flat angle, or the shut mouth leaves a gap at its tip (sailfish).
  - Eyes on a round or wide head (turtle, manta, hammerhead): sink the rim into the skin (`rise` below 0, more `bulge`), or the far one shows as a black slab from the icon's angle. Do not turn them all the way forward: from the side, as in a tank, the fish then has no eye.
  - Teeth that point up (`Sculpt.teeth`) belong to the lower jaw and stand in front of the shut lip (anglerfish).
- `tools/fish/epics.py` holds the Epics. `whale()` is the shared body of the orca, narwhal and beluga. `eel_spine()` gives a long fish (oarfish, sea serpent) its travelling wave: it is modelled straight and only coils up on its picture. `grow_arms()`, `arm_bones()`, `arm_skin()` and `suckers()` make the arms of the giant squid and the kraken.
- `tools/fish/legends.py` holds the Legendaries: `gold()` for carved gold fins, `gem()` for crystals, `web()` for a dragon's ribbed fins.
- Teeth in a side mouth: find the front of the head at the height of the lip first, then place them just inside it. Measured from the snout, the front ones hang in the open water.
- Icons draw a fish that swims at you with a short tail and a big head. Give the model the real stem and head size, and turn it on its picture instead.
  - Set whale flukes deep into a thick tail stem, or they look joined by a stick. Flat tails vanish from the side: a `"<name> swims"` entry in `looks.json` opens the close-up from a little higher.
  - A very long tail (thresher) trails back while swimming and curls only in its picture. A fish that swims with its icon's curl looks like it carries a pole.
  - On a long body that coils (oarfish), long thin outline triangles turn over and leave dark streaks. Give the outline its own tube (`rim_from`) and cut long edges (`longest`).
  - A tail with two lobes is one fin, never two parts that meet (thresher). `Sculpt.fin` takes `along`, the line its bones follow, and `pull`, which keeps the short lobe at the root while the long one curls. A wide box on the sheet keeps a long fin sharp.
  - Check the real animal's build, not only the icon: suckers go on the under side of the arms, a whale shark is broad and flat, and orcas and belugas are long. Icons shorten bodies.
  - A squid needs its mantle open over the head with a collar, or it reads as an octopus.
  - A red outline must use `ink_box(2)`; the build only knows that patch as outline and otherwise reports the fish as inside out.
- `tools/fish/sculpt.py` is the tool, `sculpted.py` the fish. The body is a distance field made into one smooth mesh, mirrored, with its own 1024 px sheet (`fish-sheet-<name>.webp`). `DRAFT=1` builds faster with softer paint; build the final without it.
- `Trace` turns icon pixels into fish space, so outlines are read straight off the icon. `trace/icons.json` has rough outlines, view and mouth for all 64.
- **Mouths are cut into the head** (`Mouth`), with lips, tongue and teeth: `side` for an open jaw, `front` for a smile. **Shut, the head is the uncut head again** (`Mouth.moves`): both lips slide along the skin until they touch on one smooth line (`seam`, or `meet`), the inside goes behind them, and a dark line (`Sculpt.lips`) covers the join. Moving the lips straight up and down instead gave a loose chin, folds and red gaps. **The mouth rests shut in a smile** and opens softly about once in 12 seconds (`rest`); Kiel: "they dont need to constantly open and close it". `gum` keeps the red inside from showing under the snout. Teeth fold away as it shuts.
- **Keep snouts blunt.** End the body curve early and let the rounded cap close it. A curve that runs to a point leaves a dark spike.
- **Each side of a fin needs its own rim.** With a shared rim, a tip triangle exists twice, Blender drops one, and the fin looks cut off from one side.
- The dark outline is a coarse shell round the body only; fins have a painted rim.
- Check each fish from the icon's angle, the front, above and the other side, with the mouth shut and mid-blink.
- **Model a long, bending fish straight.** The moray is a straight body with 15 spine bones; the icon's coil is only the `still` pose for its picture. A fish modelled coiled cannot swim. `ripple()` sends a wave from head to tail, for the eel, the octopus's arms and the phoenix's fins: each bone gets only the difference from the bone before it.
- `live` adds degrees to a bone while swimming, `still` in its picture. `pose` in the exported file is the box that frames the picture.
- They cost 4,900 to 12,800 triangles each (pipefish, cuttlefish and moon jelly are over 10,000), against 2,100 to 6,000 before. Not tested for lag in Studio.
- A jaw that runs into a bill: let the lower lip line end where the upper one does and set `Mouth.ends`, so the lip line and the red fade out. Otherwise a dark patch shows from below (Sailfish, 2026-12-27). Look at every mouth from below and at every tail from behind.
- 12 icons have see-through holes in the animal (octopus and kraken worst). The icons still need repair.

## Looking like the icon
Kiel must recognise every fish from its icon at a glance. Put the model beside its icon, at the icon's angle, and fix whatever differs before showing it.
- **Shape and pose first**, then colour, then pattern. A straight, stiff fish does not read as a curled icon.
- `Rig.arch(turns)` curls the finished straight fish in side view, from (x, degrees) points. Every fish has a gentle resting curl; the whales, eels and billfish have a strong one. Fins turn with their root (`rooted`, `rig.hold`, `rig.at`).
- **Dark outline**: `build.py` adds a slightly larger, inside-out copy of the mesh, coloured from the fish's own hue (`rig.ink` overrides it, `rig.rim` sets the thickness). It is part of the same mesh, needs back faces hidden (Roblox's default), and doubles the triangles.
- Face: small eyes well forward, big cheeks, a high bright smile.
- `board/looks.json` holds each fish's icon angle (`yaw, pitch, lean, still`). The stills use it, and the close-up opens at it.

## Shells, gold and long fins
- `legends.py` has `Shell` (raised plates on a turtle's back), `Gilt` (gold lines that lie on the skin and move with its bones) and `horn`. Use them for any armour or crown, so that nothing floats off the body.
- Draw a long fin on the straight, swimming body, never on the coiled picture pose. The Sea Serpent's fins were first drawn on the coil and bunched up small as soon as it swam. `Sculpt.fin(place=...)` gives such a fin a long foot that bends with the body.
- Compare each part with a large crop of the icon (crown, face, fins), not the whole fish at a glance. The whale's crown was wrong for two rounds because it was judged small.
- A crown is one solid piece (`cast`, `whale_crown`), not a row of spikes.
- Paint and gold on the front of a fish carry on round its back.
- `looks.json` takes a fifth number: how wide the mouth is on the picture (1 is fully open).
- Judge the swimming view as well as the picture. A fish can match its icon and still look wrong in the tank.
- Several fish at once: one git worktree and one copy of the scratch files for each helper. Merge function by function, not by patch.

## What makes a fish feel alive
- The eyes blink at uneven times and look around. The mouth moves all the time, with a big gulp now and then.
- The body bends along a spine. Fins and tips follow late, so nothing swings as a stiff plate.
- Speed comes in bursts and glides, and the body curves into turns.
- **Fins and tail follow the real swimming speed.** They beat faster and wider when the fish speeds up and slow down when it coasts or turns. Never run them on the clock.
- A Mythic has to look special in its shape, not only its colour: layered fins, a crown, plumes, a glow.

## How it is built
- `fishkit.py` has the shape, bone and paint helpers, `parts.py` the shared face, fins and tails, `species.py`, `reef.py`, `sea.py` and `giants.py` the fish, and `build.py` builds and exports them. It needs Python 3.13 with `bpy`, numpy, scipy and Pillow.
- `python build.py OUT [--fish a,b] [--glb NAME] [--board FILE]`. It stops on faces that point inward. `build_all.py OUT` builds all 64, four parts at once, in about five minutes.
- Each fish is one mesh with bones, 1 unit to a stud, +x forward. Each has a 256 px cell, 15 fish to a 1024 px sheet, so five sheets hold all 64.
- Bones only turn and slide, never scale, so a script can set the same motion through `Bone.Transform` with no animation upload.
- Each bone carries its motion as numbers (`swing`, `slide`, `fold`, `shut`). `pose()` in `board/engine.js` turns them into movement and is the reference for the Luau version.
- `Rig(beat, cruise)`: tail beats a second at a cruising speed in studs a second. `pose()` takes the distance swum (in seconds of cruising) and the pace now, so studs per beat stay the same at any speed. In the game, feed it the distance the fish really moved.
- The eyeball stays still; only its highlights slide.
- A blink folds the eye itself into a curved line on the skin: `LidT` pulls the top down, `LidB` the bottom up, `LidS` sinks the bulge. **Do not use a separate eyelid ball.** It popped out of the head and its lash line floated like an eyebrow.
- The parts-built fish close the same way: each point of the mouth goes exactly onto the upper lip, leaving a thin smile line. These still open and shut all the time; Kiel wants them left alone until each is sculpted.
- The mouth lies flush on the skin, just under the nose, on a fine grid. Closing also pulls the lip inward by as much as the skin bulges, or it stands off the face.

## Mythic fire
The phoenix's fire is drawn by `mythicFire` (flames and wings, before the fish) and `embers` (after it) in `board/engine.js`, not modelled. The fish is `phoenix_fish()` in `mythics.py`. ![[phoenix-2026-12-27.jpg]]
- Each fin tip leaves a true trail (`flames` in the fish file lists the tips), plus one from the root of the tail. The flame starts inside the tip, swells and thins out. It stays in the water where the fin was and does not swing along with it. Up close the fish swims in place, so the water carries the fire back at the speed the fins beat for.
- Every seven seconds the fire swells and two wings of fire open from the shoulders.
- **The fire never covers the fish.** It is drawn first, so fins and face stand in front of it. Each flame is cut at a longest distance, not only by time; otherwise it bunches up when the fish slows into its glide.
- Yellow turns mustard in the shade. The phoenix is tinted warmer when it is drawn, as if lit by its own fire; Roblox will need the same through its light or colour.
- Judge a shut mouth from the side and from straight ahead. A line that curves up in side view can look like a frown from the front.
- Up close it is shown in deep dark water, because glow hardly shows on light blue.
- **Do not use flame-shaped pictures, sun wheels or rings.** The first version did, and Kiel called it "fire emojis". The second had strips along the fins, and Kiel saw that "the fire follows" the fins.
- In Roblox this is the plan: a Trail on each fin's last bone and Beams for the wings, with a scrolling fire texture, one spark emitter and one PointLight. Not tried there yet.

## Size in the world
A model's size comes from its weight alone: `studs()` and `grown()` in `board/engine.js`, `Shared/FishSize.luau` in the game. The longest side follows the weight, because that is what one sees as size:
- up to 1,000 kg: 2.46 x kg^0.2 studs, so twice the weight is about 15% longer
- over it: 9.8 x (kg / 1000)^0.03, because about 11 studs is the most that can turn round in a tank 13.2 deep
- its bulk counts for a tenth, so a long thin fish is only a little longer than a round one

A seahorse is about 3.9 studs long, a clownfish 4.4, a bluefin tuna 7.5, an orca 10.2, a Starcrown Whale 11.3. A player is about 5 high. ![[fish-sizes-bigger-2026-12-28.jpg]]

The tank decides the top end. A deeper and longer tank alone does not help, because fish swim one above the other and the height runs out: it has to grow in all three directions. ![[fish-bigger-options-2026-12-28.jpg]]

In the tank (24.8 x 13.2 x 25 studs, `lanes()` and `TankLanes.luau`; the two must stay the same):
- A fish swims with its middle on the oval, not its model's origin. A whale's origin is near its nose, which cost it a third of its size before.
- The oval is narrow for up to 6 fish, so the largest can turn, and wider for more.
- There can be a row for every fish, 6 rows at most, and the number of rows that keeps the fish largest wins. In random tanks fish keep about 95% of their size with 5 of them, 80% with 12 and half with 24.
- When it still gets full, size becomes size / (1 + press x size), with the smallest `press` that fits, counted from the size the weight gives. A fish the glass holds back also caps every lighter fish.

The catch scene uses the same size, so a fish looks the same in the hand and in a tank that isn't full. `board/sizes.js` draws the charts.

## Triangles
With the outline a fish has about 2,050 to 7,250 triangles and 16 to 61 bones. The plan was 1,500 for a normal fish and 3,000 for a Legendary or Mythic, so most are over. If full tanks lag in Roblox, drop the outline there first: that halves the count.

## Not proven yet
- The frame rate on a phone, and with several full tanks in view.

## Board tools
- `board/make.py OUT_DIR urls.json` writes the three board pages, and `board/shots.js BOARD_JSON OUT_DIR` takes the still pictures.
- The board calls `componentDidUpdate` with the old props only, never the old state. Code that compared the old state never switched fish. Test clicks with the board's own runtime (`artifact-type/dc-runtime.js` served as `support.js`), not a stand-in: click every fish and check that the picture changes, not only the name.
- Read the board's live version just before saving, because other work edits the same board.

See also [[Painted 3D models]], [[Asset pipeline]] and [[Art style]].

## Glow and rarity
- Glow colours are in `GLOWS` in `board/engine.js`: gold for every Legendary, one of its own for each Mythic. A Mythic's effect goes by its id (`EFFECTS`). The board blurs the fish's outline. In Roblox, make the rim one more inside-out copy of the fish in gold Neon and let Bloom make the halo; not tested in Studio yet.
- To change a rarity, move the row in `Fish.luau`, then change it in the board's `fish-core.json` and draw the pictures again. `PLACES` in `build.py` keeps each fish in its own file and sheet.
- A strong swimmer moves its tail, not its nose: measure how far the nose, body and tail tip swing. The phoenix looked wrong because its nose swung twice as far as its tail.
- Trails need body. Thin lines that cross the fish look like wires.

## In the game
- `client/Fish/FishPose.luau` is the board's `pose()` in Luau. Change the motion in `board/engine.js` first, then there. `FishModel.luau` makes one fish and moves it, `FishGlow.luau` holds the first cheap glow, `TankLanes.luau` plans who swims where, and the controller `TankFish.luau` fills everyone's tank.
- The tank is the map's part `Water` in `Map.Plot<n>`; its size is the room for the fish, so the map and the code can't disagree.
- The server writes each tank as a short text in the player attribute `TankFish` (`Shared/TankCode.luau`). **Why:** everyone has to see everyone's fish, and only kind, weight and mutation can be seen.
- At most 480 bones move a frame, over all tanks. **Why:** a full tank has about 900, and bones are what costs.
- An attachment inside a bone stays at the bone's rest (Roblox docs), so the phoenix's trails hang on attachments that the code carries to the fin tips.

- After adding or changing a fish model, run `python tools/fish/carry.py`. It writes `Shared/Data/FishCarry.luau`, where the hands hold each fish. See [[Gameplay in the game]].

## What the first upload taught us (2026-12-27)

- The clownfish's bones, texture and size survive a GLB upload through Open Cloud.
- Roblox leaves out a bone whose strongest weight is too small: 0.008 was dropped, 0.031 stayed. `roblox.py` now gives weak jaw and eyelid bones more weight and a shorter slide, so the corners move the same. The clownfish keeps its first version (`AS_UPLOADED`); its two lost jaw bones moved the mouth 0.02 studs at most.
- An uploaded fish comes in facing the other way round (180 degrees). `FishPose` and `stock.luau` find that turn themselves, so nothing needs turning by hand.

## All 66 in Studio (2026-12-27)
![[fish-in-studio-closeups-2026-12-27.jpg]] ![[fish-in-studio-tank-24-2026-12-27.jpg]] ![[fish-in-studio-tank-6-2026-12-27.jpg]]
- All 66 pass `stock.luau`. Ids are in `assets/art/fish-model-ids.json`. The outline looks right under the game's light.
- **Lag:** `Script_Client` is 0.4 to 0.7 ms a frame with an empty tank, 1.2 to 1.9 with 6 fish and 2.7 to 3.8 with 24; `updateBones` adds 0.1 to 0.4. One tank, on the laptop. Samples of 12 to 60 frames, so rough.
- 24 fish in the present tank (24.8 x 12.4 x 13.2 studs) are drawn at about half the size their kg gives. Six fit at full size.
- **Phoenix trail:** the first one was pale and blocky against the sky. Now it is solid colour (`LightEmission` 0.1), 1.3 seconds long, and narrow at both ends; a trail that starts at full width has a square end at the fin. ![[phoenix-trail-in-studio-2026-12-27.jpg]]
- "No asset content representation found" for a texture is Studio's output soon after an upload. The fish still show, and it fades: about 40 minutes later only 4 of 24 fish still gave it.
- An upload can end in "Unknown Error" (tiger shark). List `/cloud/v2/users/<id>/inventory-items?filter=inventoryItemAssetTypes=MODEL`: if no asset was made at that time, uploading again is safe.
- The first Play after inserting the models had only 1 of 66 in it. Stop and start Play again, and count `FishModels` before testing.
- To test a tank without touching a save, set the player attributes `Plot` and `TankFish` on the server in Play. A profile change writes `TankFish` again.
