# Preview UI without Studio

`tools/ui-preview/` runs the real [[Draws]] code outside Studio and takes pictures of it, for when Studio is busy. It is a rough check of layout, clicks and errors, never a replacement for [[Testing in Studio]].

1. Get the `luau` command line tool from its GitHub releases.
2. In an empty folder: `LUAU=path/luau python3 REPO/tools/ui-preview/run.py`, then `node REPO/tools/ui-preview/shoot.js`. Do it twice the first time: the first run measures the font.
3. `draws.luau` is the script of clicks and moments. For another page, add its modules to the list in `run.py` and write a script like it.

What it does not know: tweens jump to their end, looping tweens stand still, and text widths and outlines are close, not exact.

Related: [[Draws]], [[Testing in Studio]]
