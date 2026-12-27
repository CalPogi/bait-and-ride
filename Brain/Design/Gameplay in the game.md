# Gameplay in the game

How the approved [[Ride and catch]] film is built in `game/`. Written 2026-12-27.

- **Who decides:** the ride is played on the player's own screen, so it answers at once. At the end every key press goes to the server, which plays the same ride again from the same seed (`shared/Fight.replay`) and pays only what that ride did.
- **Rules:** `shared/Fight.luau`, 120 steps a second, the same numbers as the mockup. Check with `luau tools/studio-tests/fight_test.luau`.
- **What is seen:** `client/Ride/`. `Show` is the timeline, camera and poses, `Stage` the spray and rings, `Props` board, rod, light and water ball, `Course` ramps, coins and obstacles, `Doll` the posed copy of the player, `RideHud` the words and bars. `Controllers/Ride` starts it, reads the keys and gives the character back.
- **No uploads:** everything is plain parts, or pieces the map already has. `ReplicatedStorage.RideKit` holds those: run `tools/forge/make-ride-kit.py`, then its output in Studio in Edit mode, and save. Run it again when a map rebuild changed a ramp, buoy or obstacle.
- **Server secrets:** the client learns the rarity when hooked (it sets the length and the light), never the kind.
- **HUD cards** listen to `State.Landed`, not `State.Caught`: the server knows the fish before the player should.

## Water
`Controllers/Water.luau` lays the mockup's flat blue and drifting web of light over the terrain water. The web is drawn by the game (EditableImage). In a published game that needs **Mesh / Image APIs** switched on in the Creator Dashboard; without it the sea is the plain blue.

## Tutorial
`Controllers/Tutorial.luau`, for players who have never caught anything: claim the island, walk to the golden light, cast, hook, ride, put the fish in the tank. During the first ride time stops while a card explains reeling, the gold, the red, a dash, an obstacle and a ramp, and runs on once the player does it. "Skip tutorial" ends it for good.

## Testing in Studio
Player attributes, read only in Studio: `TestRarity` (set on the server, for example "Legendary") picks what bites; `TestPilot` (true) rides by itself. Set the workspace attribute `TestSave` in Edit mode before Play to test as a new player without touching the real save (Studio playtests otherwise run on Kiel's own save); remove it before saving the place.
