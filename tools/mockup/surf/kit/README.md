# Wave ride kit
Order: three.min.js, fish-motion.js, `world.js` (yours plus a darker sea uniform and 1600 puffs), `wave.js`, `wave-ride.js`, then your stage. `demo.html` shows it (serve this folder).

    const from = V(), to = V();             // world.js reads `from`; your stage has both already
    const ride = WaveRide(cam);            // once, after world.js; hidden until used
    ride.begin({ r, T, x, y, cam: { from, to, fov }, tubeAt: 5.2 }); // when the drag starts
    // r: studs out (z = -r). T: your clock. x, y: where the player is. cam: your camera now; both blend in over 0.9 s
    ride.step(steer, auto);                // every 1/60 s. steer -1 left (climb), 0, 1 right (drop); auto = plays itself
    puffN = 0; ringN = 0; rings hidden     // you reset these each frame, as you already do
    const now = ride.draw(rise, shot);     // every frame. rise 0..1: ease(0, 1.2, ride.sim.t), the wave rolls in from the left and lifts the rider
    // ... then your puffs.count / needsUpdate, and renderer.render(scene, cam)
    ride.hide();                           // after the ride

**The end:** go straight from the full wave (rise 1) into the fish's leap: `now.pos` and `now.fish` are where rider and fish are, and the wave can stay behind them as the backdrop. Sinking it takes 1 s and looks weaker (the crest passes over the rider's place). Call `ride.hide()` when the scene cuts.

`draw` places me, board, rod, line, the dark fish shape, trail, coins, spray and the camera, so skip your own code for those while it runs. It returns `pos` and `fish` (for the leap at the end), `tube` (seconds, 0 outside), `lastTube`, `coins`, `pop` ({t, n, text}), `air`, `down`, `phase`.
`shot`: undefined = game camera behind the rider; for the film also 'sea', 'air', 'ahead', 'low'.

Numbers: 46 studs/s; crest 24 high, at x = 0, wall on the player's left; fish ~30 ahead. Off the lip 1.35 s, +25 coins. Tube 6.4 s, 10 coins/s. With `auto` and tubeAt 5.2: lip launch about 2 s in, tube from about 6.5 s to 13 s, so the whole ride is about 14 s. The rider stands the whole time (POSES in wave-ride.js); only a missed tube makes a 1.2 s wobble.
Checked in a browser only, in `demo.html`: `run(seconds)` plays up to that second; no page errors, about 150,000 triangles in my own scene.
No buttons. No obstacles while on the wave: whatever is at x < 12 would be inside it.
