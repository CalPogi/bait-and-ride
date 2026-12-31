# Brief for the art helpers
Game: Bait & Ride, a Roblox fishing game. You cast from your own dock, a fish bites, it drags you over the sea on a surfboard, you steer
through waves and ramps, land it, and keep it in your island's big glass aquarium where it earns coins. Fish go from a 1 kg clownfish to a
10,000 kg Mythic (phoenix-fish, sakura-bream, sea-serpent, storm-swordfish).

Art kit: /home/user/bait-and-ride/tools/gamepage/kit.py (read it whole first). Working example: /tmp/w/example.py, its output /tmp/w/t2.jpg.
Run with: `KIT_THREADS=2 /tmp/v/bin/python yourscript.py 2>&1 | grep -v INFO | tail -20`
- Do NOT edit kit.py (others use it at the same time). Override or add helpers in your own script. Write only in your own folder.
- Machine has 4 cores shared by three helpers. Compose with small previews: about 480 px wide, samples=8 (10 to 20 s). Only the final is big. Run one render at a time.
- After each preview LOOK at it with the Read tool and fix it. Expect 5 to 8 rounds for each picture. Judge it like a picky art director.
- No web, no downloads, no uploads, no Roblox, no git, no subagents. Nothing leaves this machine.

Facts about the kit: t2.jpg shows how fish look: turn=0 swims along +y, turn=-1.3 swims to the right. The rider faces +y at turn=0, turn=math.pi faces a camera
that stands at -y. `look` turns the head, `nod` lifts the face (radians). The wave's hollow side looks along its own +y, so wave(turn=math.pi) opens towards a camera at -y.
Deck of the board is about .25 above the board's `at`. Limbs are short and blocky; hands reach about 1.9 from the shoulder. Pose values can be overridden, e.g. rider(pose="tow", R=(.6,1.3,3.4)).
Rider with hat and board is about 7 studs tall.

Rules of the picture
- Bright, saturated, chunky, cheerful. One clear idea, one hero, readable at a tiny size. Big faces: the player's face and the fish's face must be visible to the camera wherever possible, eyes visible under the hat.
- The surfer and fish must overlap the frame boldly: fill the picture, no small figures in the middle of empty water. Strong diagonal. Clean dark-to-light contrast behind the hero (use glow(), a wave wall, or a darker sky).
- Colours must not clip to white or flat cyan; the foam should look like soft foam, not scattered ping-pong balls (use fewer, bigger, overlapping blobs, and small drops only near the splash).
- Things must touch properly: hands on the rod, feet on the board, board on the water, the line from rod tip to the fish's mouth. No floating or cut-through parts.
- Not allowed (rules by Roblox, or parts of the game that are going away): blood, scary faces, weapons, prices, "free", any HUD or buttons, spirits/ghost companions, stall keepers, real brands, other games' look-alikes.
- Fish are only the real models from the kit; never paint icons in.
- Text only where asked for, in the kit's font, and never in the bottom 18% of a wide picture.
