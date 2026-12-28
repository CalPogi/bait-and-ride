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

The web costs by its points, not by its number of strokes or draw calls. One Play, switching between variants every 0.7 s on the dock (2026-12-28, laptop, in Studio; 36.1 ms a frame without any web):

| Web | Strokes | Points | Extra a frame |
|---|---|---|---|
| Before | 2188 | 28448 | 8.5 ms |
| Points that hardly bend a line left out | 2188 | 10587 | 3.4 ms |
| The same, and blocks off the screen hidden (in the game) | up to 2188 | up to 10587 | 2.8 ms |
| Lines joined into long strokes | 456 | 17357 | 6.5 ms |

Joined strokes with round handles (Path2D tangents) were far worse, about 25 ms: Roblox cuts them into very many triangles. On a `Top` face the sheet's x runs towards -Z and its y towards X.

## Carrying a fish
`Controllers/Carry.luau`. A fish of 5.2 studs or longer, or more than 2.4 studs tall (fins included), goes over the head (`FishSize.overhead`, the catch uses it too). Slimmer ones lie across the hands with their back under the chin, so they never hide the face. `shared/Data/FishCarry.luau` says where the hands touch the belly, because the lowest fin of a whale hangs far below it: run `python tools/fish/carry.py` again when a fish model is added or changed. Not tried with two players yet.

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
- After a reset during a cast the ride points the camera at the new character itself; Roblox does not while the ride has the camera.
- The test rider landed 4 of 7 Legendaries (2 snapped lines, 1 reached deep water). Difficulty was not changed.

![[gameplay-game-ball.jpg]]
![[gameplay-game-burst.jpg]]
![[gameplay-game-phone.jpg]]
![[gameplay-game-overhead.jpg]]
![[gameplay-game-trail.jpg]]
![[gameplay-game-carry-small.jpg]]
![[gameplay-game-carry-large.jpg]]
![[tank-kg-sizes-studio.jpg]]

## The two-part catch in Studio (2026-12-28)
Tested in Play on a test save: Common, Epic and Legendary catches, a snapped line, a slack line, three hits, and a first catch with the tutorial. After each the player stood on the dock again.
- **Ramps are solid from the side.** A dash used to drag the board through a ramp, and the camera went in after it (67 of 150 Legendary rides without steering). `Fight` now slides the board along the side, and `beside` in `Show` keeps the camera on that side too.
- **Not steering at all still wins often:** 147 of 150 on Rare and Epic, 101 of 150 on Legendary, once the fish is reeled in. Not changed, Kiel's call.
- Tall, round fish held in front hid the face (a 21 kg clownfish, a 32 kg cod). Changed after this test: see carrying, above.

![[two-part-reel.jpg]] ![[two-part-dash.jpg]] ![[two-part-jump.jpg]]
![[two-part-drag.jpg]] ![[two-part-hit.jpg]] ![[two-part-snapped.jpg]] ![[two-part-beside-ramp.jpg]]
