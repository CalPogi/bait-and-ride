"""Screen mockups for the design board. Every screen is 1600 x 720: a 20:9 phone (800 x 360 points) at twice its size.

    from kit import *
    screen("Rebirth", "15.9 · Rebirth", phone("bg-dock", panel(...)))
    python3 file.py   ->  out/Rebirth.dc.html   (python3 shoot.py Rebirth  ->  out/Rebirth.png)

Sizes below are board pixels: 24 px is 12 points, the smallest text allowed. A touch target is at least 88 px.
Everything flat is a plain rounded box with a border, so Roblox draws it with UICorner and UIStroke and loads no picture for it.
"""
import os, json, html as _h
INK, CREAM, PAPER, LINE = "#3B2314", "#FFF3DA", "#FFFAEE", "#E3CDA2"
WOOD, WOOD2 = "#C4793B", "#8F5226"
GREEN, GREEN2, ORANGE, ORANGE2, TEAL, TEAL2, RED, RED2, BLUE, BLUE2, PURPLE, PURPLE2, GREY, GREY2, YELLOW = "#55C93F", "#2F8F22", "#FF9A2E", "#C9650C", "#1DB5AE", "#0E7D78", "#F04438", "#A8231A", "#3C93F5", "#1E5FB5", "#9B5CF0", "#6531B3", "#A9A096", "#736A60", "#FFD23F"
RARITY = {"Common": "#8C99A6", "Uncommon": "#4BB543", "Rare": "#2F8CE8", "Epic": "#9B5CF0", "Legendary": "#F2A30F", "Mythic": "#F0549A"}
FONT = "'Fredoka One', Fredoka, sans-serif"
HERE = os.path.dirname(os.path.abspath(__file__))

def st(**k): return "; ".join(f"{a.replace('_', '-')}: {v}px" if isinstance(v, (int, float)) and a not in ("z_index", "opacity", "flex", "line_height", "flex_shrink", "flex_grow", "font_weight") else f"{a.replace('_', '-')}: {v}" for a, v in k.items())
def at(x, y, inner, w=None, h=None, **k):
    """Places inner at x, y."""
    s = dict(position="absolute", left=x, top=y)
    if w is not None: s["width"] = w
    if h is not None: s["height"] = h
    return f'<div style="{st(**s, **k)}">{inner}</div>'
def box(inner="", **k): return f'<div style="{st(box_sizing="border-box", **k)}">{inner}</div>'
def row(*kids, gap=12, align_items="center", **k): return box("".join(kids), display="flex", align_items=align_items, gap=gap, **k)
def col(*kids, gap=12, **k): return box("".join(kids), display="flex", flex_direction="column", gap=gap, **k)
def icon(name, s=64, **k):
    """A picture from img/: icons by name (ui-daily), fish as fish-orca."""
    return f'<img src="img/{name}.png" alt="" style="{st(display="block", width=s, height=s, object_fit="contain", flex_shrink=0, **k)}">'
def text(t, s=28, c=INK, **k):
    """Plain text on a light ground."""
    return f'<span style="{st(font_size=s, line_height=1.15, color=c, white_space="nowrap", **k)}">{t}</span>'
def big(t, s=40, c="#FFFFFF", o=INK, w=None, **k):
    """Game text: light letters with a dark outline, for use over the world, on wood and on buttons."""
    w = w or max(6, round(s * .2))
    return f'<span style="{st(font_size=s, line_height=1.15, color=c, white_space="nowrap", _webkit_text_stroke=f"{w}px {o}", paint_order="stroke fill", **k)}">{t}</span>'
def button(label, c=GREEN, d=GREEN2, pic=None, w=None, h=88, s=36, **k):
    """A thick pressable button, darker along the bottom."""
    inner = (icon(pic, round(s * 1.35)) if pic else "") + (big(label, s, o=INK) if label else "")
    z = dict(width=w) if w else dict(padding="0 28px")
    return f'<button style="{st(font_family="inherit", box_sizing="border-box", height=h, display="flex", align_items="center", justify_content="center", gap=10, background=c, border=f"5px solid {INK}", border_radius=24, box_shadow=f"inset 0 -9px 0 {d}", flex_shrink=0, **z, **k)}">{inner}</button>'
def chip(t, bg, c="#FFFFFF", s=24, **k): return f'<span style="{st(font_size=s, line_height=1.2, color=c, background=bg, border_radius=12, padding="4px 14px", white_space="nowrap", flex_shrink=0, **k)}">{t}</span>'
def rarity(r, s=24): return chip(r, {"Common": "#5F6B77", "Uncommon": "#2C7F26", "Rare": "#1D6CC0", "Epic": "#7A3FD1", "Legendary": "#9A6200", "Mythic": "#C22D74"}[r], s=s)
def badge(t="!", **k): return f'<span style="{st(position="absolute", min_width=34, height=34, box_sizing="border-box", border_radius=17, background=RED, border=f"4px solid {INK}", color="#FFFFFF", font_size=22, line_height=1.15, text_align="center", **k)}">{t}</span>'
def bar(part, w=300, h=30, c=GREEN, label=None, **k):
    l = at(0, 0, big(label, round(h * .8), w=6), w=w - 8, h=h - 8, display="flex", align_items="center", justify_content="center") if label else ""
    return f'<div style="{st(position="relative", width=w, height=h, box_sizing="border-box", background="#D9C7A4", border=f"4px solid {INK}", border_radius=h / 2, flex_shrink=0, **k)}"><div style="{st(width=f"{part * 100:g}%", height="100%", background=c, border_radius=h / 2)}"></div>{l}</div>'
def roundbtn(pic, s=150, p=.66, c="rgba(255,250,238,.82)", label="", **k):
    return f'<button aria-label="{label}" style="{st(font_family="inherit", box_sizing="border-box", width=s, height=s, border_radius="50%", padding=0, background=c, border=f"6px solid {INK}", display="flex", align_items="center", justify_content="center", flex_shrink=0, **k)}">{icon(pic, round(s * p))}</button>'

def panel(title, pic, inner, w=900, h=660, x=None, y=None, right="", tabs="", pad=24):
    """A page: cream body, one wooden header with the picture, the title, something on the right (timer, money) and the close button.
    tabs: a column standing left of the page (see tab). inner sits under the header, inside w - 2 * pad - 12, h - 112 - pad."""
    x = (1600 - w) // 2 if x is None else x; y = (720 - h) // 2 + 8 if y is None else y
    head = row(icon(pic, 112, margin="-26px 0 -14px -14px"), big(title, 54), box(flex=1), right, f'<button aria-label="Close" style="{st(font_family="inherit", width=84, height=84, padding=0, border_radius=22, background=RED, border=f"5px solid {INK}", box_shadow=f"inset 0 -8px 0 {RED2}", flex_shrink=0)}">{big("X", 44)}</button>',
               gap=16, height=100, padding="0 10px 0 24px", background=f"linear-gradient({WOOD} 0 47%, {WOOD2} 47% 50%, {WOOD} 50% 100%)", border_bottom=f"6px solid {INK}", border_radius="30px 30px 0 0")
    body = box(inner, position="relative", height=h - 112, padding=pad, overflow="hidden", border_radius="0 0 30px 30px")
    return at(x, y, head + body, w=w, h=h, box_sizing="border-box", background=CREAM, border=f"6px solid {INK}", border_radius=36) + (at(x - 150, y + 130, tabs, w=150, display="flex", flex_direction="column", gap=12) if tabs else "")
def tab(pic, label, on=False, note=""):
    """One tab of the column left of a page."""
    return f'<button style="{st(position="relative", font_family="inherit", box_sizing="border-box", width=150, height=132, padding=0, display="flex", flex_direction="column", align_items="center", justify_content="center", gap=0, background=CREAM if on else "#D8B98A", border=f"6px solid {INK}", border_right="0" if on else f"6px solid {INK}", border_radius="28px 0 0 28px", margin_right=-6 if on else 0)}">{icon(pic, 76)}{text(label, 26)}{badge(note, left=-8, top=-8) if note else ""}</button>'
def scroll(part=.35, pos=0, h=480):
    """The scroll bar at the right of a list."""
    return box(box(height=round(h * part), margin_top=round(h * pos), background=INK, border_radius=8), width=16, height=h, background="#E3CDA2", border_radius=8, flex_shrink=0)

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
