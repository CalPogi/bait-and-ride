# Icons in the fish style

Kiel, 2027-01-02: rods, bait, boards and tanks "should be the same art style as the icons of fishes", and "improve icon" on Run and Jump. So every icon is redrawn as a sibling of the fish icons (`assets/art/icons/clownfish.png`, `blue-tang.png`, `pufferfish.png`, `orca.png`).

`paint.py` is the kit (read its docstrings), `rods.py bait.py boards.py weather.py menu.py money.py` hold the icons. `python3 rods.py [names]` writes `out/NAME.png` (512 px) and `out/_rods.png`, a sheet with each icon also at phone size.

What the fish look like, and so what every icon must look like
- Simple, chubby, rounded shapes: 3 to 7 big pieces, not 20 small ones. Exaggerate what makes the thing recognisable. It must read at 44 px.
- Bright, full colours that deepen downward. A darker crescent on the lower edge and a thin light rim on top (`part` does both). One or two pale oval shines near the top left, never more.
- One thick even outline (13) in a very dark shade of the icon's main colour (the `ink` of `@icon`): dark brown-red for warm icons, navy for blue, dark green-brown for green. Inner lines thinner (6 to 9).
- White sticker border: added by itself. No sparkles, splashes, glows, shadows on the ground or text.
- Fill the 512 canvas: draw between about 30 and 482. Roughly square, slightly turned objects look livelier than flat front views.
- Living things and lures shaped like a fish get the fish's face (`face`) or its eye and blush. Tools and plain objects get no face.
- Curves: use `blob`, `Limb`, `poly` instead of hand-typed straight edges. Parts must touch or overlap: nothing floats unless it does in real life.
