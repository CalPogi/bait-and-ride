# Sharp pictures

An icon cut from a sheet is only as big as it was there. Drawn larger on a page it blurs, and Kiel sees it at once.

- Check before use: the picture's own pixels should be at least as many as the largest size it is drawn at on a 1080p screen. Window icons are about 200 px, tab icons about 110.
- `tools/sharpen_icons.py` redraws small ones with Real-ESRGAN (anime model). One process at a time, it uses a lot of memory. Look at every result.
- `tools/solid_icons.py` fills fish that are see-through inside. Run it once, on the originals.
- A changed picture gets a new name (`hd-...`) in `layers-manifest.json`, and the old names point to it with `"from"`. The upload script skips names it knows, and the old asset id stays on record.
- Better still: make each icon as its own large picture.

Related: [[Screens v2]], [[Icons v2]]
