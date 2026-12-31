# Game page

Icon, thumbnails and trailer for the Roblox page. **Status 2026-12-31: paused.** Kiel wants the fishing gameplay and the wave first. The first drafts are made, not yet on the design board, and Kiel has not seen them. Nothing is uploaded to Roblox.

## Roblox's rules (checked 2026-12-31)
- **Icon:** square, at least 512x512. It also shows at about 150x150, so check it small. One per language.
- **Thumbnails:** 16:9, 1920x1080, under 3 MB for the Home page. Up to 10 on the game's page; Home tests 2 to 5 active ones against each other. Keep text away from the bottom, where the player count may cover it.
- **Trailer:** real gameplay only, with graphics as in the game. The logo and in-game text are fine. No voice, no lyrics, no claims such as "free" or "best"; music from Roblox's catalog. 3 uploads a month, rejected ones count too. Not shown on Xbox, PlayStation or VR.
- **Length is unclear:** Roblox's help page says 30 seconds, a third-party guide says 60. The storyboard is 25 seconds, so it fits both.
- Sources: [Thumbnails](https://create.roblox.com/docs/production/publishing/thumbnails), [Icons](https://create.roblox.com/docs/production/publishing/experience-icons), [Help page](https://en.help.roblox.com/hc/en-us/articles/203314060-Experience-Thumbnails-Videos-and-Icons), [third-party guide](https://clipclip.io/guides/game-page-video)

## Drafts
Pictures are in the project files, folder `game-page`. Flaws below are the makers' own notes; the final pictures still need a critical look before Kiel sees them.
- **Icon A** hooked Phoenix Fish; the wave barely reads. **B** clownfish held overhead; arms too long. **C** great white behind the rider; it stands in front of the wave instead of bursting out.
- **Thumbnail 1** the ride in a barrel wave. **2** "What's on your line?", a whale under the rider; the line is partly hidden. **3** "Fill your aquarium!"; the tank is drawn wider and lower than the real one, so fix that. **4** 1 kg against 10,000 kg.
- **Storyboard,** 9 shots: hook 0:00, cast 0:02.5, bite 0:05, pulled off the dock 0:06.5, wave 0:09, ramp jump 0:12.5, leap 0:16, catch 0:19, aquarium and logo 0:22.

## Next
1. Wait for the new wave and fishing screens; redraw the wave to match.
2. Fix the flaws, then add a section to the design board for Kiel to choose from.
3. Record the trailer in the game once the new look is in.

## Rebuild
`tools/gamepage/kit.py` is the shared Blender scene (needs `bpy`, numpy, Pillow, fonttools, brotli). `icons/`, `thumbs/` and `story/` hold one script a picture; they were written in `/tmp/w`, so change their output paths. `BRIEF.md` is the brief for helpers.

See also [[Art style]], [[Fish models]] and [[Ride and catch]].
