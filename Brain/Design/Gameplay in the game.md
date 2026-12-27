# Gameplay in the game

How the approved [[Ride and catch]] film is built in `game/`. Written 2026-12-27.

- **Who decides:** the ride is played on the player's own screen, so it answers at once. At the end every key press goes to the server, which plays the same ride again from the same seed (`shared/Fight.replay`) and pays only what that ride did.
- **Rules:** `shared/Fight.luau`, 120 steps a second, the same numbers as the mockup. Check with `luau tools/studio-tests/fight_test.luau`.
- **What is seen:** `client/Ride/`. `Show` is the timeline, camera and poses, `Stage` the spray and rings, `Props` board, rod, light and water ball, `Course` ramps, coins and obstacles, `Doll` the posed copy of the player, `RideHud` the words and bars. `Controllers/Ride` starts it, reads the keys and gives the character back.
- **No uploads:** everything is plain parts, or pieces the map already has. `ReplicatedStorage.RideKit` holds those: run `tools/forge/make-ride-kit.py`, then its output in Studio in Edit mode, and save. Run it again when a map rebuild changed a ramp, buoy or obstacle.
- **Server secrets:** the client learns the rarity when hooked (it sets the length and the light), never the kind.
- **Fish pictures** are fetched during the fight (`FishModel.preload`, the whole rarity, so nothing gives the kind away). Without it the fish is grey when it bursts out.
- **Spray** is flat white, and no drop looks bigger than about 1% of its distance (`NEAR` in `Stage`), or near ones look like glass balls.
- **HUD cards** listen to `State.Landed`, not `State.Caught`: the server knows the fish before the player should.

## Water
`Controllers/Water.luau` lays the mockup's flat blue and drifting web of light over the terrain water. The web is drawn with curves (Path2D) on one square that follows the camera, so it needs no upload and no permission. Do not go back to EditableImage: this experience has no permission for it, and it then draws a pink and blue checkerboard over the sea.

## Tutorial
`Controllers/Tutorial.luau`, for players who have never caught anything: claim the island, walk to the golden light, cast, hook, ride, put the fish in the tank. During the first ride time stops while a card explains reeling, the gold, the red, a dash, an obstacle and a ramp, and runs on once the player does it. "Skip tutorial" ends it for good.

## Testing in Studio
Player attributes, read only in Studio: `TestRarity` (set on the server, for example "Legendary") picks what bites; `TestPilot` (true) rides by itself. Set the workspace attribute `TestSave` in Edit mode before Play to test as a new player without touching the real save (Studio playtests otherwise run on Kiel's own save); remove it before saving the place.

## Look rules found in testing (2026-12-27)
- Neon parts push colours: give them `Stage.neon(colour)`, or gold turns lemon and green.
- The caught fish stays under the sea while the "?" ball hangs, so a long fish does not stick out of it.
- On a phone the line bar fills the room between the thumbstick and Reel; it never lies under Reel.
- The cast power bar has the same pale track as the line bar.
- The "Fishing spot" card shows only while its place is well inside the view, and steps aside for an interact card or the tutorial.
- The test rider landed 4 of 7 Legendaries (2 snapped lines, 1 reached deep water). Difficulty was not changed.

![[gameplay-game-ball.jpg]]
![[gameplay-game-burst.jpg]]
![[gameplay-game-phone.jpg]]
