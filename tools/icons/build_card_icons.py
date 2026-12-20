"""REDLINE upgrade card icons -> assets/icons/cards/<id>.png (128 x 128, white glyph with a dark outline,
transparent background; the game puts them on the rarity-coloured square).

    python3 tools/icons/build_card_icons.py

Every card id must be in ICONS (glyph name [, accent colour]). Glyphs are simple vector drawings.
"""
import math
import os
import cairocffi as cairo

OUT = os.path.join(os.path.dirname(__file__), "..", "..", "assets", "icons", "cards")
S = 128
TAU = math.tau


class Pen:
    """Draws every glyph twice: pass 0 = thick dark outline, pass 1 = white (or accent) fill."""
    def __init__(self, ctx, accent):
        self.c = ctx
        self.p = 0
        self.accent = accent

    def col(self, accent=False):
        if self.p == 0:
            self.c.set_source_rgba(0.05, 0.05, 0.06, 0.95)
        elif accent and self.accent:
            self.c.set_source_rgb(*self.accent)
        else:
            self.c.set_source_rgb(1, 1, 1)

    def fill(self, accent=False):
        self.col(accent)
        if self.p == 0:
            self.c.set_line_width(9)
            self.c.set_line_join(cairo.LINE_JOIN_ROUND)
            self.c.fill_preserve()
            self.c.stroke()
        else:
            self.c.fill()

    def stroke(self, w, accent=False):
        self.col(accent)
        self.c.set_line_cap(cairo.LINE_CAP_ROUND)
        self.c.set_line_join(cairo.LINE_JOIN_ROUND)
        self.c.set_line_width(w + (9 if self.p == 0 else 0))
        self.c.stroke()

    # shapes ------------------------------------------------------------
    def circle(self, x, y, r, accent=False, stroke=0):
        self.c.new_path()
        self.c.arc(x, y, r, 0, TAU)
        self.stroke(stroke, accent) if stroke else self.fill(accent)

    def poly(self, pts, accent=False, stroke=0, close=True):
        self.c.new_path()
        self.c.move_to(*pts[0])
        for q in pts[1:]:
            self.c.line_to(*q)
        if close:
            self.c.close_path()
        self.stroke(stroke, accent) if stroke else self.fill(accent)

    def rect(self, x, y, w, h, r=4, accent=False, stroke=0):
        c = self.c
        c.new_path()
        c.arc(x + w - r, y + r, r, -TAU / 4, 0)
        c.arc(x + w - r, y + h - r, r, 0, TAU / 4)
        c.arc(x + r, y + h - r, r, TAU / 4, TAU / 2)
        c.arc(x + r, y + r, r, TAU / 2, TAU * 0.75)
        c.close_path()
        self.stroke(stroke, accent) if stroke else self.fill(accent)

    def line(self, x0, y0, x1, y1, w=8, accent=False):
        self.c.new_path()
        self.c.move_to(x0, y0)
        self.c.line_to(x1, y1)
        self.stroke(w, accent)

    def arc(self, x, y, r, a0, a1, w=8, accent=False):
        self.c.new_path()
        self.c.arc(x, y, r, a0, a1)
        self.stroke(w, accent)

    def star(self, x, y, r0, r1, n=5, rot=-TAU / 4, accent=False):
        pts = []
        for i in range(n * 2):
            r = r0 if i % 2 == 0 else r1
            a = rot + i * TAU / (n * 2)
            pts.append((x + math.cos(a) * r, y + math.sin(a) * r))
        self.poly(pts, accent)


# ------------------------------------------------------------------ glyphs (64,64 = centre)
def g_bullet(p, x=64, y=64, s=1.0, rot=0.0, accent=False):
    c = p.c
    c.save()
    c.translate(x, y)
    c.rotate(rot)
    c.scale(s, s)
    p.c.new_path()
    c.move_to(-12, 34)
    c.line_to(-12, -10)
    c.curve_to(-12, -30, 0, -40, 0, -40)
    c.curve_to(0, -40, 12, -30, 12, -10)
    c.line_to(12, 34)
    c.close_path()
    p.fill(accent)
    p.rect(-14, 22, 28, 12, 2, not accent)
    c.restore()

def g_crosshair(p, accent=False):
    p.circle(64, 64, 34, accent, stroke=8)
    for a in range(4):
        dx, dy = math.cos(a * TAU / 4), math.sin(a * TAU / 4)
        p.line(64 + dx * 18, 64 + dy * 18, 64 + dx * 50, 64 + dy * 50, 8)
    p.circle(64, 64, 6, True)

def g_heart(p, x=64, y=66, s=1.0, accent=False):
    c = p.c
    c.save()
    c.translate(x, y)
    c.scale(s, s)
    c.new_path()
    c.move_to(0, 38)
    c.curve_to(-60, -4, -30, -52, 0, -22)
    c.curve_to(30, -52, 60, -4, 0, 38)
    c.close_path()
    p.fill(accent)
    c.restore()

def g_plus(p, x=64, y=64, s=1.0, accent=False):
    w = 14 * s
    l = 38 * s
    p.rect(x - w, y - l, w * 2, l * 2, 4, accent)
    p.rect(x - l, y - w, l * 2, w * 2, 4, accent)

def g_bolt(p, x=64, y=64, s=1.0, accent=False):
    pts = [(10, -46), (-18, 6), (0, 6), (-10, 46), (20, -8), (2, -8), (14, -46)]
    p.poly([(x + a * s, y + b * s) for a, b in pts], accent)

def g_flame(p, x=64, y=68, s=1.0, accent=False):
    c = p.c
    c.save()
    c.translate(x, y)
    c.scale(s, s)
    c.new_path()
    c.move_to(0, 40)
    c.curve_to(-40, 36, -36, -6, -10, -22)
    c.curve_to(-14, -6, -4, 0, 0, 4)
    c.curve_to(0, -20, 12, -40, 16, -48)
    c.curve_to(24, -22, 44, 0, 34, 22)
    c.curve_to(28, 36, 16, 40, 0, 40)
    c.close_path()
    p.fill(accent)
    c.restore()

def g_shield(p, accent=False, mark=None):
    c = p.c
    c.new_path()
    c.move_to(64, 14)
    c.line_to(106, 28)
    c.curve_to(106, 70, 90, 98, 64, 114)
    c.curve_to(38, 98, 22, 70, 22, 28)
    c.close_path()
    p.fill(accent)
    if mark == "plus":
        g_plus(p, 64, 62, 0.55, True)
    elif mark == "plates":
        for k in range(3):
            p.line(40, 42 + k * 18, 88, 42 + k * 18, 6, True)

def g_skull(p, x=64, y=60, s=1.0, accent=False):
    c = p.c
    c.save()
    c.translate(x, y)
    c.scale(s, s)
    c.new_path()
    c.arc(0, -6, 36, TAU / 2 * 0.95, TAU * 1.025)
    c.line_to(22, 38)
    c.line_to(-22, 38)
    c.close_path()
    p.fill(accent)
    if p.p == 1:
        c.set_source_rgb(0.08, 0.08, 0.09)
        for ex in (-14, 14):
            c.new_path()
            c.arc(ex, 2, 10, 0, TAU)
            c.fill()
        c.new_path()
        c.move_to(0, 14)
        c.line_to(-6, 24)
        c.line_to(6, 24)
        c.close_path()
        c.fill()
    c.restore()

def g_blade(p, x=64, y=64, rot=-TAU / 8, s=1.0, accent=False):
    c = p.c
    c.save()
    c.translate(x, y)
    c.rotate(rot)
    c.scale(s, s)
    p.poly([(0, -52), (10, -36), (10, 20), (-10, 20), (-10, -36)], accent)
    p.rect(-24, 18, 48, 9, 3, True)
    p.rect(-6, 26, 12, 24, 3)
    c.restore()

def g_coin(p, x=64, y=64, r=36, accent=True):
    p.circle(x, y, r, accent)
    if p.p == 1:
        p.c.set_source_rgba(0, 0, 0, 0.35)
        p.c.set_line_width(5)
        p.c.new_path()
        p.c.arc(x, y, r * 0.7, 0, TAU)
        p.c.stroke()

def g_wing(p, x=64, y=64, s=1.0, flip=False, accent=False):
    c = p.c
    c.save()
    c.translate(x, y)
    c.scale(-s if flip else s, s)
    c.new_path()
    c.move_to(-36, 20)
    c.curve_to(-30, -20, 10, -40, 44, -40)
    c.curve_to(30, -26, 34, -16, 22, -10)
    c.curve_to(30, -6, 26, 4, 12, 4)
    c.curve_to(18, 10, 10, 20, -8, 18)
    c.close_path()
    p.fill(accent)
    c.restore()

def g_arrow(p, x0, y0, x1, y1, w=10, accent=False):
    p.line(x0, y0, x1, y1, w, accent)
    a = math.atan2(y1 - y0, x1 - x0)
    h = 22
    p.poly([(x1 + math.cos(a) * 6, y1 + math.sin(a) * 6),
            (x1 - math.cos(a - 0.6) * h, y1 - math.sin(a - 0.6) * h),
            (x1 - math.cos(a + 0.6) * h, y1 - math.sin(a + 0.6) * h)], accent)

def g_gear(p, accent=False):
    pts = []
    for i in range(16):
        r = 44 if (i // 2) % 2 == 0 else 32
        a = i * TAU / 16
        pts.append((64 + math.cos(a) * r, 64 + math.sin(a) * r))
    p.poly(pts, accent)
    p.circle(64, 64, 12, True)

def g_burst(p, x=64, y=64, s=1.0, n=10, accent=False):
    p.star(x, y, 52 * s, 26 * s, n, accent=accent)

def g_drop(p, x=64, y=64, s=1.0, accent=True):
    c = p.c
    c.save()
    c.translate(x, y)
    c.scale(s, s)
    c.new_path()
    c.move_to(0, -46)
    c.curve_to(10, -24, 34, 0, 30, 18)
    c.curve_to(26, 40, -26, 40, -30, 18)
    c.curve_to(-34, 0, -10, -24, 0, -46)
    c.close_path()
    p.fill(accent)
    c.restore()

def g_snow(p, accent=True):
    for k in range(3):
        a = k * TAU / 6
        dx, dy = math.cos(a) * 44, math.sin(a) * 44
        p.line(64 - dx, 64 - dy, 64 + dx, 64 + dy, 9, accent)
    for k in range(6):
        a = k * TAU / 6
        bx, by = 64 + math.cos(a) * 28, 64 + math.sin(a) * 28
        for d in (-0.7, 0.7):
            p.line(bx, by, bx + math.cos(a + d) * 12, by + math.sin(a + d) * 12, 6, accent)

def g_dice(p, accent=False):
    p.rect(24, 24, 80, 80, 14, accent)
    if p.p == 1:
        p.c.set_source_rgb(0.08, 0.08, 0.09)
        for (a, b) in ((44, 44), (84, 44), (64, 64), (44, 84), (84, 84)):
            p.c.new_path()
            p.c.arc(a, b, 7, 0, TAU)
            p.c.fill()

def g_clover(p, accent=True):
    for k in range(4):
        a = k * TAU / 4 + TAU / 8
        g_heart(p, 64 + math.cos(a) * 20, 64 + math.sin(a) * 20, 0.5, accent)
    p.line(64, 70, 80, 108, 8, accent)

def g_rings(p, accent=False):
    for r in (14, 30, 46):
        p.circle(64, 64, r, accent and r == 14, stroke=7)

def g_vortex(p, accent=False):
    for k in range(3):
        p.arc(64, 64, 16 + k * 14, k * 2.0, k * 2.0 + 4.2, 8, accent and k == 0)
    p.circle(64, 64, 8, True)

def g_bomb(p, x=60, y=70, s=1.0, accent=False):
    p.circle(x, y, 34 * s, accent)
    p.line(x + 20 * s, y - 24 * s, x + 34 * s, y - 40 * s, 8)
    g_burst(p, x + 38 * s, y - 46 * s, 0.25 * s, 8, True)

def g_missile(p, accent=False):
    g_bullet(p, 64, 64, 1.0, TAU / 8)
    p.poly([(36, 82), (24, 104), (46, 92)], True)
    p.poly([(46, 92), (24, 104), (36, 82)], True)

def g_drone(p, accent=False):
    p.rect(44, 52, 40, 24, 8, accent)
    for x in (22, 106):
        p.line(64, 60, x, 46, 6)
        p.rect(x - 16, 40, 32, 8, 4, True)
    p.circle(64, 64, 6, True)

def g_prism(p, accent=False):
    p.poly([(64, 18), (106, 100), (22, 100)], accent)
    p.line(6, 70, 52, 62, 6, True)
    for k, col in enumerate(((1, 0.3, 0.3), (0.3, 1, 0.4), (0.4, 0.6, 1))):
        p.line(80, 62, 122, 52 + k * 14, 6, True)

def g_orbit(p, accent=False):
    p.circle(64, 64, 14, True)
    p.circle(64, 64, 40, False, stroke=5)
    for k in range(3):
        a = k * TAU / 3 + 0.4
        g_blade(p, 64 + math.cos(a) * 40, 64 + math.sin(a) * 40, a + TAU / 4, 0.42)

def g_cloud_bolt(p, accent=False):
    for (x, y, r) in ((44, 50, 20), (64, 40, 24), (86, 50, 20)):
        p.circle(x, y, r)
    p.rect(26, 48, 78, 22, 10)
    g_bolt(p, 64, 92, 0.6, True)

def g_axe(p, accent=False):
    p.line(40, 108, 84, 28, 10)
    c = p.c
    c.new_path()
    c.move_to(76, 26)
    c.curve_to(110, 20, 118, 58, 104, 70)
    c.line_to(72, 48)
    c.close_path()
    p.fill(True)

def g_hydra(p, accent=False):
    for k, a in enumerate((-0.5, 0.0, 0.5)):
        g_bullet(p, 64 + math.sin(a) * 30, 60 - math.cos(a) * 8, 0.62, a, k == 1)

def g_gauge(p, accent=False):
    p.arc(64, 74, 44, TAU / 2, TAU, 10)
    for k in range(5):
        a = TAU / 2 + k * TAU / 8
        p.line(64 + math.cos(a) * 30, 74 + math.sin(a) * 30, 64 + math.cos(a) * 40, 74 + math.sin(a) * 40, 5)
    p.line(64, 74, 96, 46, 8, True)
    p.circle(64, 74, 8, True)

def g_ankh(p, accent=False):
    p.circle(64, 38, 18, accent, stroke=10)
    p.line(64, 56, 64, 110, 12, accent)
    p.line(36, 64, 92, 64, 12, accent)

def g_glass(p, accent=False):
    p.poly([(64, 12), (100, 52), (64, 116), (28, 52)], accent)
    p.poly([(64, 30), (56, 58), (70, 70), (60, 96)], True, stroke=4, close=False)

def g_pulse(p, accent=False):
    g_heart(p, 64, 66, 1.0)
    p.poly([(10, 64), (40, 64), (50, 40), (62, 90), (74, 50), (84, 64), (118, 64)], True, stroke=7, close=False)

def g_megaphone(p, accent=False):
    p.poly([(30, 52), (70, 30), (70, 98), (30, 76)], accent)
    p.rect(18, 52, 16, 24, 3)
    for r in (16, 28):
        p.arc(76, 64, r, -0.7, 0.7, 6, True)

def g_fist(p, accent=False):
    p.rect(30, 40, 66, 56, 14, accent)
    for k in range(4):
        p.line(40 + k * 15, 42, 40 + k * 15, 60, 4, True)
    p.rect(22, 58, 22, 30, 8)

def g_fuel(p, accent=False):
    p.rect(30, 30, 66, 80, 8, accent)
    p.rect(70, 16, 20, 18, 4)
    g_flame(p, 63, 76, 0.45, True)

def g_brick(p, accent=False):
    for row in range(4):
        off = 0 if row % 2 == 0 else 18
        for col in range(3):
            x = 16 + off + col * 36 - (18 if off else 0)
            if 8 <= x <= 100:
                p.rect(x, 18 + row * 24, 32, 20, 3, accent and row == 1)
    g_arrow(p, 64, 112, 64, 30, 6, True)

def g_shells(p, accent=False):
    for k in range(3):
        x = 38 + k * 26
        p.rect(x - 10, 38, 20, 52, 4, True)
        p.rect(x - 12, 82, 24, 12, 2)

def g_dash(p, accent=False):
    for k in range(3):
        p.line(14, 46 + k * 18, 54, 46 + k * 18, 7, True)
    g_arrow(p, 50, 64, 104, 64, 12)

def g_pocket(p, accent=False):
    p.poly([(26, 34), (102, 34), (98, 92), (64, 112), (30, 92)], accent)
    p.line(26, 34, 102, 34, 9, True)
    g_coin(p, 64, 66, 14)

def g_meteor(p, accent=False):
    for k in range(3):
        p.line(20 + k * 10, 14, 70 + k * 6, 64, 7, True)
    p.circle(78, 76, 26)

def g_fang(p, accent=False):
    p.poly([(30, 30), (98, 30), (98, 46), (30, 46)])
    p.poly([(38, 46), (52, 46), (45, 96)], True)
    p.poly([(76, 46), (90, 46), (83, 96)], True)
    g_drop(p, 64, 92, 0.35, True)

def g_swords(p, accent=False):
    g_blade(p, 64, 64, -TAU / 8, 0.85)
    g_blade(p, 64, 64, TAU / 8, 0.85, True)

def g_spring(p, accent=False):
    for k in range(5):
        y = 96 - k * 14
        p.line(36, y, 92, y - 7, 7, k == 4)
    g_arrow(p, 64, 40, 64, 10, 6, True)

def g_boot(p, accent=False):
    p.poly([(40, 20), (68, 20), (70, 78), (104, 86), (104, 104), (36, 104)], accent)
    g_wing(p, 34, 58, 0.5, True, True)

def g_slide(p, accent=False):
    p.poly([(14, 100), (114, 100), (114, 108), (14, 108)])
    p.poly([(20, 92), (60, 78), (96, 90), (96, 96), (20, 96)], accent)
    for k in range(3):
        p.line(8, 70 + k * 8, 30, 70 + k * 8, 5, True)

def g_weapon(p, kind, accent=False):
    c = p.c
    if kind == "shotgun":
        p.rect(10, 50, 82, 14, 4)
        p.rect(30, 64, 54, 10, 3, True)
        p.poly([(84, 50), (118, 60), (118, 82), (92, 74)])
    elif kind == "minigun":
        for k in range(3):
            p.rect(10, 44 + k * 12, 60, 8, 3)
        p.rect(66, 38, 40, 48, 8, True)
        p.rect(98, 54, 20, 16, 4)
    elif kind == "railcannon":
        p.rect(10, 48, 96, 12, 3)
        p.rect(10, 70, 96, 12, 3)
        for k in range(4):
            p.rect(26 + k * 18, 42, 8, 46, 3, True)
        p.rect(96, 52, 22, 26, 4)
    elif kind == "rocket":
        p.rect(8, 46, 100, 30, 14)
        p.circle(108, 61, 18, False)
        p.rect(48, 76, 12, 22, 3, True)
    elif kind == "revolver":
        p.rect(16, 48, 62, 12, 3)
        p.rect(64, 44, 26, 26, 6, True)
        p.poly([(84, 64), (104, 64), (112, 98), (92, 98)])

def g_weapon_card(p, kind, extra):
    g_weapon(p, kind)
    if extra == "spark":
        p.star(100, 28, 18, 7, 4, accent=True)
    elif extra == "up":
        g_arrow(p, 100, 46, 100, 12, 6, True)


# ------------------------------------------------------------------ card -> icon
ICONS = {
    "damage": ("bullet", (1.0, 0.75, 0.3)), "firerate": ("bullets3", None), "maxhp": ("heart", None),
    "regen": ("plus", (0.4, 1.0, 0.5)), "speed": ("boot", None), "slide": ("slide", None), "jump": ("spring", None),
    "hemophage": ("drop", (0.9, 0.15, 0.15)), "bang": ("burst", (1.0, 0.6, 0.2)), "killheal": ("heartskull", None),
    "thickskin": ("shieldplus", (0.4, 1.0, 0.5)), "armor": ("shieldplates", (0.55, 0.6, 0.7)), "crit": ("crosshair", (1.0, 0.3, 0.3)),
    "critdmg": ("blade", None), "luck": ("clover", (0.4, 0.95, 0.4)), "greed": ("coin", (1.0, 0.8, 0.3)),
    "vampire": ("fang", (0.9, 0.15, 0.15)), "riposte": ("swords", None), "coinregen": ("coins", (1.0, 0.8, 0.3)),
    "quickswap": ("u:revolver", (1.0, 0.7, 0.9)), "combo": ("bolt", (1.0, 0.6, 0.9)), "armory": ("u:rocket", (1.0, 0.75, 0.9)),
    "stamina": ("gear", None), "walls": ("brick", None), "buckshot": ("shells", (0.9, 0.2, 0.2)), "blink": ("dash", None),
    "spite": ("skull", None), "pockets": ("pocket", (1.0, 0.8, 0.3)), "meteor": ("meteor", (1.0, 0.5, 0.15)),
    "dice": ("dice", None), "tinder": ("flame", (1.0, 0.5, 0.1)), "arc": ("bolt", (0.5, 0.85, 1.0)),
    "gasoline": ("fuel", (1.0, 0.5, 0.1)), "echo": ("rings", (0.7, 0.6, 1.0)), "daggers": ("daggers", (0.7, 0.6, 1.0)),
    "frost": ("snow", (0.6, 0.9, 1.0)), "fireworks": ("fireworks", (1.0, 0.4, 0.7)), "missiles": ("missile", (1.0, 0.4, 0.2)),
    "drones": ("drone", (0.4, 0.9, 1.0)), "cluster": ("bombs", (1.0, 0.5, 0.2)), "prism": ("prism", (1.0, 0.95, 0.5)),
    "singularity": ("vortex", (0.75, 0.4, 1.0)), "frenzy": ("fist", (1.0, 0.25, 0.25)), "secondwind": ("wings", None),
    "glass": ("glass", (0.6, 0.9, 1.0)), "adrenaline": ("pulse", (1.0, 0.3, 0.3)), "overkill": ("skullburst", (1.0, 0.4, 0.2)),
    "warcry": ("megaphone", (1.0, 0.6, 0.2)), "orbit": ("orbit", None), "nova": ("nova", (1.0, 0.5, 0.2)),
    "skyfury": ("cloudbolt", (1.0, 0.95, 0.4)), "executioner": ("axe", (0.9, 0.15, 0.15)), "hydra": ("hydra", (1.0, 0.75, 0.3)),
    "overdrive": ("gauge", (1.0, 0.35, 0.25)), "undying": ("ankh", (1.0, 0.85, 0.4)),
    "unlock_shotgun": ("w:shotgun", (1.0, 0.75, 0.3)), "unlock_minigun": ("w:minigun", (1.0, 0.75, 0.3)),
    "unlock_railcannon": ("w:railcannon", (0.4, 1.0, 0.9)), "unlock_rocket": ("w:rocket", (1.0, 0.5, 0.2)),
    "var_revolver_1": ("v:revolver", (1.0, 0.3, 0.45)), "var_shotgun_1": ("v:shotgun", (1.0, 0.55, 0.1)),
    "var_minigun_1": ("v:minigun", (1.0, 0.35, 0.05)), "var_railcannon_1": ("v:railcannon", (1.0, 0.85, 0.3)),
    "var_rocket_1": ("v:rocket", (1.0, 0.5, 0.15)),
    "rev_quickdraw": ("u:revolver", (1.0, 0.8, 0.3)), "rev_splitcoin": ("coins", (1.0, 0.8, 0.3)), "rev_bankshot": ("coinbolt", (1.0, 0.8, 0.3)),
    "rev_deadeye": ("bullet", (1.0, 0.85, 0.3)), "rev_marked": ("coinbolt", (1.0, 0.3, 0.2)), "rev_twin": ("u:revolver", (0.9, 0.9, 1.0)),
    "sg_dragon": ("flame", (1.0, 0.5, 0.1)), "sg_double": ("u:shotgun", (1.0, 0.85, 0.3)), "sg_kickback": ("burst", (0.9, 0.9, 1.0)),
    "rc_overcharge": ("bolt", (1.0, 0.85, 0.3)), "rc_refund": ("u:railcannon", (0.4, 1.0, 0.9)), "rc_aftershock": ("bolt", (0.6, 0.85, 1.0)),
    "sg_ricochet": ("u:shotgun", (0.5, 0.85, 1.0)), "sg_bigcore": ("bomb", (0.3, 1.0, 0.4)), "sg_choke": ("bullet", (0.9, 0.2, 0.2)),
    "mg_rounds": ("bullets3", (0.9, 0.9, 1.0)), "mg_barrels": ("u:minigun", (1.0, 0.6, 0.2)),
    "mg_shredder": ("fang", (1.0, 0.3, 0.2)), "mg_explosive": ("bombs", (1.0, 0.6, 0.15)), "mg_fever": ("flame", (1.0, 0.45, 0.1)),
    "mg_juggernaut": ("shieldplates", (0.9, 0.75, 0.3)), "mg_storm": ("bullets3", (1.0, 0.85, 0.2)),
    "rc_capacitor": ("bolt", (0.4, 1.0, 0.9)), "rc_shrapnel": ("burst", (0.4, 1.0, 0.9)),
    "rk_payload": ("bomb", (1.0, 0.5, 0.2)), "rk_autoloader": ("u:rocket", (1.0, 0.6, 0.2)), "rk_cryo": ("snow", (0.6, 0.9, 1.0)),
}


def draw(p, name):
    if name.startswith("w:"):
        g_weapon_card(p, name[2:], None)
    elif name.startswith("v:"):
        g_weapon_card(p, name[2:], "spark")
    elif name.startswith("u:"):
        g_weapon_card(p, name[2:], "up")
    elif name == "bullet":
        g_bullet(p, accent=True)
    elif name == "bullets3":
        for k in range(3):
            g_bullet(p, 34 + k * 30, 64, 0.7, 0, k == 1)
    elif name == "heart":
        g_heart(p, accent=True)
    elif name == "plus":
        g_plus(p, accent=True)
    elif name == "boot":
        g_boot(p)
    elif name == "slide":
        g_slide(p)
    elif name == "spring":
        g_spring(p)
    elif name == "drop":
        g_drop(p)
    elif name == "burst":
        g_burst(p, accent=True)
    elif name == "heartskull":
        g_skull(p, 50, 58, 0.8)
        g_heart(p, 90, 86, 0.45, True)
    elif name == "shieldplus":
        g_shield(p, mark="plus")
    elif name == "shieldplates":
        g_shield(p, mark="plates")
    elif name == "crosshair":
        g_crosshair(p)
    elif name == "blade":
        g_blade(p, accent=False)
        p.star(96, 30, 16, 6, 4, accent=True)
    elif name == "clover":
        g_clover(p)
    elif name == "coin":
        g_coin(p)
    elif name == "coins":
        g_coin(p, 46, 72, 26)
        g_coin(p, 82, 52, 26)
    elif name == "coinbolt":
        g_coin(p, 50, 72, 30)
        g_bolt(p, 92, 46, 0.55, False)
    elif name == "fang":
        g_fang(p)
    elif name == "swords":
        g_swords(p)
    elif name == "gear":
        g_gear(p)
    elif name == "brick":
        g_brick(p)
    elif name == "shells":
        g_shells(p)
    elif name == "dash":
        g_dash(p)
    elif name == "skull":
        g_skull(p)
    elif name == "pocket":
        g_pocket(p)
    elif name == "meteor":
        g_meteor(p)
    elif name == "dice":
        g_dice(p)
    elif name == "flame":
        g_flame(p, accent=True)
    elif name == "bolt":
        g_bolt(p, accent=True)
    elif name == "fuel":
        g_fuel(p)
    elif name == "rings":
        g_rings(p, True)
    elif name == "daggers":
        for k, a in enumerate((-0.45, 0.0, 0.45)):
            g_blade(p, 64 + math.sin(a) * 34, 66, a, 0.6, k == 1)
    elif name == "snow":
        g_snow(p)
    elif name == "fireworks":
        g_burst(p, 44, 44, 0.45, 8, True)
        g_burst(p, 88, 52, 0.38, 8, False)
        g_burst(p, 60, 90, 0.32, 8, True)
    elif name == "missile":
        g_missile(p)
    elif name == "drone":
        g_drone(p)
    elif name == "bombs":
        g_bomb(p, 44, 80, 0.6)
        g_bomb(p, 84, 60, 0.6, True)
    elif name == "bomb":
        g_bomb(p, accent=True)
    elif name == "prism":
        g_prism(p)
    elif name == "vortex":
        g_vortex(p, True)
    elif name == "fist":
        g_fist(p, True)
    elif name == "wings":
        g_wing(p, 44, 64, 0.8)
        g_wing(p, 84, 64, 0.8, True)
        g_heart(p, 64, 70, 0.35, True)
    elif name == "glass":
        g_glass(p, True)
    elif name == "pulse":
        g_pulse(p)
    elif name == "skullburst":
        g_burst(p, 64, 64, 1.05, 12, True)
        g_skull(p, 64, 62, 0.6)
    elif name == "megaphone":
        g_megaphone(p)
    elif name == "orbit":
        g_orbit(p)
    elif name == "nova":
        p.circle(64, 64, 18, True)
        for k in range(12):
            a = k * TAU / 12
            p.line(64 + math.cos(a) * 28, 64 + math.sin(a) * 28, 64 + math.cos(a) * 50, 64 + math.sin(a) * 50, 6)
    elif name == "cloudbolt":
        g_cloud_bolt(p)
    elif name == "axe":
        g_axe(p)
    elif name == "hydra":
        g_hydra(p)
    elif name == "gauge":
        g_gauge(p)
    elif name == "ankh":
        g_ankh(p, True)
    else:
        raise KeyError(name)


def render(card, glyph, accent, path):
    surf = cairo.ImageSurface(cairo.FORMAT_ARGB32, S, S)
    ctx = cairo.Context(surf)
    # keep a margin so the outline never clips
    ctx.translate(S * 0.06, S * 0.06)
    ctx.scale(0.88, 0.88)
    p = Pen(ctx, accent)
    for p.p in (0, 1):
        draw(p, glyph)
    surf.write_to_png(path)


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    for card, (glyph, accent) in ICONS.items():
        render(card, glyph, accent, os.path.join(OUT, card + ".png"))
    print("icons:", len(ICONS))
