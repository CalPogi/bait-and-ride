# Wave ride kit, second version (2027-01-01)
The wave that was matched frame by frame to Kiel's clip. Same calls as the first kit, so copy the files over the old ones. Order: three.min.js, fish-motion.js, `world.js`, `wave.js`, `wave-ride.js`, then your stage. `demo.html` shows it (serve this folder).

    const ride = WaveRide(cam);
    ride.begin({ r, T, x, y, cam: { from, to, fov }, tubeAt });
    ride.step(steer, auto);              // every 1/60 s: -1 climb, 1 drop; auto plays itself
    const now = ride.draw(rise, shot);   // rise 0..1 at any time; the realistic sea and sky fade in over the first third
    ride.hide();                         // also puts your lights, fog, board and outlines back
    ride.wave.set(x, z, t) / surf(z, k) / spray(a) / mist(a) / mesh / fog / at

Already built in: the wave can rise at any time, `RD.tube` sets the tube's length (seconds, default 6.4), climbing over the top launches the rider. `kit.sh` from the catch mockup runs on it unchanged.

## What is different, so check your own cameras
- The wave is 60 studs high (was 24), the ride is 78 studs/s (was 46). `RD.h` and `RD.speed` hold both.
- The rider in the tube is at about 42 studs behind the throwing lip, on the open wall about 92 in front of it. To keep the wave behind a falling rider use `ride.wave.set(0, R.z + 90, t)` rather than `R.z - 26`.
- The foot of the wave reaches about x = 200. A landing on flat water needs x of 200 or more, or use `ride.wave.surf(z, k).p.y` as the water height.
- Any camera with fixed numbers (x = 47, y = 17) ends up under the wave. Place it from `now.pos`. Built-in shots: 'sea', 'air', 'ahead', 'low'; no shot = the chase camera, which looks best.
- During the ride the board is dark with cyan light and the outlines are off, as in the clip.
- Far plane of the camera: 5200 or more.
Checked in a browser only: the demo and the whole catch mockup run without page errors. About 39,000 triangles for the sea. Slow in software rendering (0.3 to 0.7 s a picture); not measured on a graphics card.

`pack.py SURF_SRC OUT` rebuilds wave.js and wave-ride.js from `tools/mockup/surf/` (ocean.js, ride2.js, ride-kit.js).
