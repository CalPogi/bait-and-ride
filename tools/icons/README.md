# Icons v2: how to draw one

**Version 1, no longer used. The icons now come from `fishstyle/`.**

Read `iconkit.py` (the docstring and the helpers) and `sample.py` (four finished examples) first.

**Goal:** one family. Kiel, the owner: "the icons aren't consistent enough so I need a redesign for all except fish". Every icon is a chunky toy that reads at 40 px on a phone.

Rules
- Build only with the kit, never change `iconkit.py`, never set your own light, camera, outline or background. Keep the default view; a tilt goes into the parts (`rot`, `spin`).
- Palette constants first. At most 3 or 4 colours an icon. Saturated and cheerful, not brown mush.
- **Few, fat shapes.** 4 to 14 parts. Thinnest bar about 0.12 when the icon is about 2 units wide. If a detail disappears at 40 px, leave it out.
- One clear silhouette that fills the square. Long things (rods, boards) stand diagonally, bottom left to top right.
- Exaggerate: big heads, short handles, thick rims. Bevels generous (0.08 to 0.2).
- No sparkles, no motion lines, no floating bits, no white border, no text or letters.
- Details sit ON the surface: sink them a little into the body so nothing floats, and look for bits hidden inside or poking out of the back.
- Parts with the same `group` have no dark line between them. Use it for bits that belong together; leave it off where a line helps to read the shape.
- Use the old picture (named below, in `assets/art/icons/`) for WHAT the thing is and its colours, not for its amount of detail.

Loop: `python3 set_X.py --draft NAME NAME` draws those into `out/` and writes a sheet with each icon large and at 40 px (copy `out/_sheet.png` at once to your own name, other people draw into the same folder; or call `sheet([...], path=...)`). LOOK at it with the Read tool and be harsh: would a kid name the object at 40 px in half a second? Is it as clean as the samples? Fix and draw again, only the ones you changed. At the end draw your whole set without `--draft`. The computer is shared: never run two draws at once.
