"""Screen mockups for the design board. Every screen is 1600 x 720: a 20:9 phone (800 x 360 points) at twice its size.

    from kit import *
    screen("Rebirth", "15.9 · Rebirth", phone("bg-dock", panel(...)))
    python3 file.py   ->  out/Rebirth.dc.html   (node shoot.js Rebirth  ->  out/Rebirth.png)

Sizes below are board pixels: 24 px is 12 points, the smallest text allowed. A touch target is at least 88 px.
Everything flat is a plain rounded box with a border, so Roblox draws it with UICorner and UIStroke and loads no picture for it.
"""
import os, json, html as _h
INK, WHITE = "#0E1B33", "#FFFFFF"
GREEN, GREEN2, ORANGE, ORANGE2, TEAL, TEAL2, RED, RED2, BLUE, BLUE2, PURPLE, PURPLE2, PINK, PINK2, GREY, GREY2, YELLOW, YELLOW2 = "#3FD13B", "#1F8F27", "#FF9A24", "#C95E08", "#17C6BE", "#0B8480", "#FF4A45", "#B3201F", "#2E9BFF", "#1660C4", "#A457FF", "#6426C4", "#FF5FAE", "#C02B7C", "#8D9BB0", "#56647A", "#FFCB2E", "#DB8B06"
MONEY = "#7CFF5B"
RARITY = {"Common": (GREY, GREY2), "Uncommon": (GREEN, GREEN2), "Rare": (BLUE, BLUE2), "Epic": (PURPLE, PURPLE2), "Legendary": (YELLOW, YELLOW2), "Mythic": (PINK, PINK2)}
FONT = "'Fredoka One', Fredoka, sans-serif"
HERE = os.path.dirname(os.path.abspath(__file__))

def st(**k): return "; ".join(f"{a.replace('_', '-')}: {v}px" if isinstance(v, (int, float)) and a not in ("z_index", "opacity", "flex", "line_height", "flex_shrink", "flex_grow", "font_weight") else f"{a.replace('_', '-')}: {v}" for a, v in k.items())
def at(x, y, inner, w=None, h=None, **k):
    """Places inner at x, y."""
    s = dict(position="absolute", left=x, top=y)
    if w is not None: s["width"] = w
    if h is not None: s["height"] = h
    return f'<div style="{st(**s, **k)}">{inner}</div>'
def box(inner="", **k): return f'<div style="{st(**{"box_sizing": "border-box", **k})}">{inner}</div>'
def row(*kids, gap=12, align_items="center", **k): return box("".join(kids), display="flex", align_items=align_items, gap=gap, **k)
def col(*kids, gap=12, **k): return box("".join(kids), display="flex", flex_direction="column", gap=gap, **k)
def icon(name, s=64, **k):
    """A picture from img/: icons by name (ui-daily), fish as fish-orca."""
    return f'<img src="img/{name}.png" alt="" style="{st(display="block", width=s, height=s, object_fit="contain", flex_shrink=0, **k)}">'
def text(t, s=28, c=WHITE, o=INK, w=None, **k):
    """All words: white letters with a dark outline, like every big Roblox game."""
    w = w or max(6, round(s * .2))
    return f'<span style="{st(font_size=s, line_height=1.12, color=c, white_space="nowrap", _webkit_text_stroke=f"{w}px {o}", paint_order="stroke fill", stroke_linejoin="round", **k)}">{t}</span>'
# fish scales: our answer to the studs of Grow a Garden. In Roblox it is one small see-through picture, tiled.
def scales(s=44, o=.16, c="255,255,255"):
    svg = f"%3Csvg xmlns='http://www.w3.org/2000/svg' width='{s}' height='{s}' viewBox='0 0 44 44' fill='none' stroke='rgba({c},{o})' stroke-width='5'%3E%3Cpath d='M0 0a22 22 0 0 0 44 0M-22 22a22 22 0 0 0 44 0M22 22a22 22 0 0 0 44 0'/%3E%3C/svg%3E"
    return f"url(&quot;data:image/svg+xml,{svg}&quot;)"
def paint(c, d): return f"{scales()}, linear-gradient({c}, color-mix(in srgb, {c} 62%, {d}))"
def slab(inner, c, d, lip=9, r=22, line=6, plain=False, tag="div", **k):
    """A solid coloured block with a thick outline, a darker lip below and a light edge on top: buttons, cards, headers."""
    bg = f"linear-gradient({c}, color-mix(in srgb, {c} 62%, {d}))" if plain else paint(c, d)
    return f'<{tag} style="{st(font_family="inherit", box_sizing="border-box", background=bg, border=f"{line}px solid {INK}", border_radius=r, box_shadow=f"inset 0 -{lip}px 0 {d}, inset 0 4px 0 rgba(255,255,255,.35)", flex_shrink=0, **k)}">{inner}</{tag}>'
def button(label, c=GREEN, d=GREEN2, pic=None, w=None, h=88, s=40, sub="", **k):
    inner = (icon(pic, round(s * 1.35)) if pic else "") + (col(text(label, s), text(sub, 26), gap=0, align_items="center") if sub else text(label, s))
    return slab(inner, c, d, tag="button", plain=True, height=h, display="flex", align_items="center", justify_content="center", gap=10, padding="0 24px 6px", **({"width": w} if w else {}), **k)
def rarity(r, s=26):
    c, d = RARITY[r]; return slab(text(r, s, w=6), c, d, lip=0, r=12, line=4, plain=True, padding="0 12px", display="inline-flex")
def badge(t="!", **k): return f'<span style="{st(position="absolute", min_width=38, height=38, box_sizing="border-box", border_radius=19, background=RED, border=f"4px solid {INK}", color=WHITE, font_size=25, line_height=1.15, text_align="center", **k)}">{t}</span>'
def bar(part, w=300, h=40, c=GREEN, d=GREEN2, label=None, s=None, **k):
    f = f'<div style="{st(width=f"{part * 100:g}%", height="100%", background=f"linear-gradient({c}, {d})", box_shadow="inset 0 5px 0 rgba(255,255,255,.35)", border_radius=h / 4)}"></div>'
    l = at(0, 0, text(label, s or round(h * .72), w=7), w=w - 10, h=h - 10, display="flex", align_items="center", justify_content="center") if label else ""
    return f'<div style="{st(position="relative", width=w, height=h, box_sizing="border-box", background="#0B1730", border=f"5px solid {INK}", border_radius=h / 3, flex_shrink=0, **k)}">{f}{l}</div>'
def tile(pic, s=120, c="#2C6AA8", d="#1D4C80", p=.86, **k):
    """A picture on a coloured square."""
    return slab(icon(pic, round((s - 12) * p)), c, d, lip=0, r=20, line=5, plain=True, width=s, height=s, display="flex", align_items="center", justify_content="center", **k)

def panel(title, pic, inner, c, d, w=900, h=640, x=None, y=None, right="", tabs="", pad=20, body=("#2A78B8", "#174A80")):
    """A window: a blue sea body, a bright header in the page's own colour that is wider than the body, the icon and title breaking out of it."""
    x = (1600 - w) // 2 if x is None else x; y = (720 - h) // 2 + 16 if y is None else y
    shut = slab(text("X", 48), RED, RED2, tag="button", r=20, plain=True, width=84, height=84, padding=0)
    head = at(-14, 0, slab(box(width=118, flex_shrink=0) + text(title, 62, w=14, transform="rotate(-2deg)") + box(flex=1) + right + shut, c, d, r=28, line=7, height=108, display="flex", align_items="center", gap=16, padding="0 10px 6px 10px"), w=w + 28)
    head += at(-34, -34, icon(pic, 150, transform="rotate(-8deg)"))
    b = at(0, 80, box(inner, position="relative", height="100%", box_sizing="border-box", padding=f"{pad + 24}px {pad}px {pad}px", overflow="hidden"), w=w, h=h - 80, box_sizing="border-box", background=f"{scales(44, .05)}, linear-gradient({body[0]}, {body[1]})", border=f"7px solid {INK}", border_radius="0 0 32px 32px")
    t = at(-132, 128, tabs, w=150, display="flex", flex_direction="column", gap=10) if tabs else ""
    return at(x, y, t + b + head, w=w, h=h)
def tab(pic, label, c, d, on=False, note=""):
    return slab(icon(pic, 78) + text(label, 28 if len(label) < 8 else 25, margin_top=-10) + (badge(note, left=-8, top=-10) if note else ""), c if on else "#3A5E86", d if on else "#213C5E", tag="button", r=22, plain=True, lip=7, position="relative", width=138 if on else 124, height=116, margin_left=0 if on else 14, padding=0, display="flex", flex_direction="column", align_items="center", justify_content="center")
def scroll(part=.35, pos=0, h=480): return box(box(height=round(h * part), margin_top=round(h * pos), background="#FFFFFF", border_radius=8), width=16, height=h, background="rgba(8,20,44,.55)", border_radius=8, flex_shrink=0)

def sides():
    """What Roblox itself draws on a phone: keep clear."""
    return at(20, 16, box(width=88, height=88, border_radius=44, background="rgba(20,22,28,.62)") + box(width=230, height=88, border_radius=44, background="rgba(20,22,28,.62)"), display="flex", gap=16)
def phone(bg, *layers, dim=0):
    """The whole picture: a background from img/, a dark veil (dim 0 to 1) and the layers."""
    veil = at(0, 0, "", w=1600, h=720, background=f"rgba(10,30,48,{dim})") if dim else ""
    return f'<div style="{st(position="relative", width=1600, height=720, overflow="hidden", background="#123", color=INK, font_family=FONT)}"><img src="img/{bg}.jpg" alt="The game behind the screen" style="{st(position="absolute", left=0, top=0, width=1600, height=720, object_fit="cover")}">{veil}{"".join(layers)}</div>'

def screen(name, title, inner, w=1600, h=720):
    page = f'''<!doctype html>
<html lang="en">
<head>
<meta charset="utf-8">
<title>{title}</title>
<script src="./support.js"></script>
</head>
<body>
<x-dc>
<helmet>
<link rel="stylesheet" href="https://fonts.googleapis.com/css2?family=Fredoka+One&amp;display=swap">
<style>body{{margin:0}}</style>
</helmet>
{inner}
</x-dc>
<script type="text/x-dc" data-dc-script data-props='{json.dumps({"$preview": {"width": w, "height": h}})}'>
class Component extends DCLogic {{
renderVals() {{ return {{}}; }}
}}
</script>
</body>
</html>
'''
    os.makedirs(f"{HERE}/out", exist_ok=True)
    open(f"{HERE}/out/{name}.dc.html", "w").write(page.replace('src="img/', 'src="../img/'))
    json.dump({"title": title, "w": w, "h": h}, open(f"{HERE}/out/{name}.json", "w"))
