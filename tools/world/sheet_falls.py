"""The scrolling waterfall streaks (256 x 512, see-through, repeats both ways). python sheet_falls.py OUT.png"""
import random
import sys

from svgkit import Sheet, stroke

s = Sheet(256, 512, clear=True)
r = s.row("falls", 0, 512)
R = random.Random(5)
for i in range(11):  # wide pale ribbons first, then thin white ones; rounded ends, no blur
    wide = i < 5
    x, y, L = (i if wide else i - 5) * (51 if wide else 42.6) + R.uniform(-5, 5), R.uniform(0, 512), R.uniform(230, 380) if wide else R.uniform(120, 260)
    for dx in (-256, 0, 256):
        for dy in (-512, 0, 512):
            r.raw(stroke(f"M{x + dx:.1f} {y + dy:.1f}v{L:.1f}", "#a5ecfb" if wide else "#ffffff", 34 if wide else 13, .75 if wide else .95))

if __name__ == "__main__":
    s.save(sys.argv[1])
