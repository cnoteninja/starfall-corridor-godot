#!/usr/bin/env python3
"""Planetfall Command logo + 8 fragment icons (Dec 24, 2026).

Christopher: Planetfall "lost their logo and was replaced with this
[gold shard]. Bring back a logo"; fragment shards "not on theme and
overdone just like the old logos".

Simple painted-anime decals matching the other faction logos: bold
silhouette, cel shading, dark outline, one simple motif each.
Drawn supersampled (4x) with PIL; image generation was overloaded.
Outputs 384x384 alpha PNGs to assets/.
"""
import math
import os
from PIL import Image, ImageDraw, ImageFilter

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets")
S = 4            # supersample
W = 384 * S
INK = (18, 22, 34, 255)


def canvas():
    return Image.new("RGBA", (W, W), (0, 0, 0, 0))


def grad_mask(mask, top, bottom):
    """Vertical gradient clipped by mask."""
    g = Image.new("RGBA", (W, W))
    px = g.load()
    for y in range(W):
        t = y / W
        c = tuple(int(top[i] + (bottom[i] - top[i]) * t) for i in range(3)) + (255,)
        for x in range(0, W, 8):
            for dx in range(8):
                if x + dx < W:
                    px[x + dx, y] = c
    g.putalpha(mask)
    return g


def shape(draw_fn, top, bottom, outline=10):
    """Render a filled shape: dark outline (dilated mask) + gradient fill."""
    mask = Image.new("L", (W, W), 0)
    draw_fn(ImageDraw.Draw(mask), 255)
    img = canvas()
    dil = mask.filter(ImageFilter.MaxFilter(outline * 2 + 1))
    ink = Image.new("RGBA", (W, W), INK)
    ink.putalpha(dil)
    img.alpha_composite(ink)
    img.alpha_composite(grad_mask(mask, top, bottom))
    return img, mask


def highlight(img, mask, box, alpha=90):
    hi = Image.new("RGBA", (W, W), (0, 0, 0, 0))
    d = ImageDraw.Draw(hi)
    d.ellipse([b * S for b in box], fill=(255, 255, 255, alpha))
    hi = hi.filter(ImageFilter.GaussianBlur(18 * S))
    a = hi.split()[3].point(lambda v: v)
    # clip to shape
    from PIL import ImageChops
    hi.putalpha(ImageChops.multiply(a, mask))
    img.alpha_composite(hi)
    return img


def finish(img, name):
    img = img.resize((384, 384), Image.LANCZOS)
    img.save(os.path.join(OUT, name + ".png"), optimize=True)
    print(name)


def P(*pts):
    return [(x * S, y * S) for x, y in pts]


def heart_pts(cx=192, cy=200, r=118):
    pts = []
    for i in range(121):
        t = i / 120 * 2 * math.pi
        x = 16 * math.sin(t) ** 3
        y = 13 * math.cos(t) - 5 * math.cos(2 * t) - 2 * math.cos(3 * t) - math.cos(4 * t)
        pts.append((cx + x * r / 17, cy - y * r / 17))
    return pts


# ---------- Planetfall Command logo ----------
def planetfall():
    img = canvas()
    # rising sun behind horizon
    sun, sm = shape(lambda d, f: d.ellipse([122 * S, 96 * S, 262 * S, 236 * S], fill=f),
                    (255, 214, 120), (240, 120, 40))
    img.alpha_composite(sun)
    # planet horizon arc (thick crescent band)
    def horizon(d, f):
        d.pieslice([-40 * S, 120 * S, 424 * S, 470 * S], 180, 360, fill=f)
        d.pieslice([-16 * S, 146 * S, 400 * S, 452 * S], 180, 360, fill=0)
    hor, hm = shape(horizon, (120, 220, 230), (30, 110, 150))
    img.alpha_composite(hor)
    # white ice cap line on horizon
    d = ImageDraw.Draw(img)
    d.arc([-28 * S, 132 * S, 412 * S, 460 * S], 195, 345, fill=(240, 250, 255, 255), width=9 * S)
    # gold command chevron descending
    def chev(d, f):
        d.polygon(P((92, 66), (192, 158), (292, 66), (292, 122), (192, 214), (92, 122)), fill=f)
    ch, cm = shape(chev, (255, 220, 130), (225, 150, 40))
    img.alpha_composite(highlight(ch, cm, (110, 60, 240, 130), 70))
    # small star pip above chevron tip sides
    d = ImageDraw.Draw(img)
    for sx in (66, 318):
        d.polygon(P((sx, 52), (sx + 9, 78), (sx + 35, 78), (sx + 14, 94),
                    (sx + 22, 120), (sx, 104), (sx - 22, 120), (sx - 14, 94),
                    (sx - 35, 78), (sx - 9, 78)), fill=(255, 240, 200, 255))
    finish(img, "emblem_planetfall")
    finish(img, "seal_planetfall")


# ---------- Fragments ----------
def emberheart():
    img, m = shape(lambda d, f: d.polygon(P(*heart_pts()), fill=f),
                   (255, 170, 80), (200, 60, 30))
    img = highlight(img, m, (110, 110, 220, 200), 110)
    d = ImageDraw.Draw(img)
    d.ellipse([164 * S, 168 * S, 220 * S, 224 * S], fill=(255, 230, 160, 255))
    finish(img, "fragment_emberheart")


def keelstar():
    img = canvas()
    # keel fin
    fin, m = shape(lambda d, f: d.polygon(P((120, 70), (230, 70), (268, 250), (192, 322), (140, 250)), fill=f),
                   (90, 210, 215), (25, 110, 130))
    img.alpha_composite(highlight(fin, m, (130, 80, 220, 220), 70))
    d = ImageDraw.Draw(img)
    d.polygon(P((140, 196), (252, 196), (262, 232), (148, 232)), fill=(230, 120, 50, 255))
    # star at tip
    cx, cy, r = 192, 96, 44
    pts = []
    for i in range(10):
        a = -math.pi / 2 + i * math.pi / 5
        rr = r if i % 2 == 0 else r * 0.45
        pts.append((cx + rr * math.cos(a), cy + rr * math.sin(a)))
    star, sm = shape(lambda d2, f: d2.polygon(P(*pts), fill=f), (255, 250, 220), (240, 200, 110))
    img.alpha_composite(star)
    finish(img, "fragment_keelstar")


def veilfire():
    img = canvas()
    # flame teardrop
    def flame(d, f):
        pts = []
        for i in range(61):
            t = i / 60
            a = t * 2 * math.pi
            r = 92 * (1 - 0.55 * max(0.0, -math.sin(a))) * (0.75 + 0.25 * math.cos(a))
            pts.append((192 + r * math.cos(a) * 0.82, 205 + r * math.sin(a) - 46 * max(0.0, -math.sin(a))))
        d.polygon(P(*pts), fill=f)
    fl, m = shape(flame, (210, 150, 255), (110, 50, 200))
    img.alpha_composite(fl)
    d = ImageDraw.Draw(img)
    d.ellipse([158 * S, 196 * S, 226 * S, 282 * S], fill=(245, 220, 255, 255))
    # veil ribbon arc
    d.arc([66 * S, 92 * S, 318 * S, 330 * S], 300, 150, fill=(190, 160, 255, 200), width=16 * S)
    finish(img, "fragment_veilfire")


def pale_crown():
    img, m = shape(lambda d, f: d.polygon(
        P((82, 286), (82, 150), (140, 222), (192, 118), (244, 222), (302, 150), (302, 286)), fill=f),
        (225, 245, 255), (140, 190, 225))
    img = highlight(img, m, (100, 140, 230, 240), 80)
    d = ImageDraw.Draw(img)
    d.rectangle([82 * S, 252 * S, 302 * S, 286 * S], fill=(170, 215, 245, 255))
    for cx in (82, 192, 302):
        d.ellipse([(cx - 17) * S, 96 * S if cx == 192 else 128 * S,
                   (cx + 17) * S, 130 * S if cx == 192 else 162 * S],
                  fill=(240, 252, 255, 255), outline=INK, width=5 * S)
    d.polygon(P((192, 208), (214, 238), (192, 268), (170, 238)), fill=(120, 200, 240, 255))
    finish(img, "fragment_palecrown")


def forgeheart():
    img, m = shape(lambda d, f: d.polygon(P(*heart_pts(cy=214, r=108)), fill=f),
                   (110, 118, 135), (45, 50, 66))
    d = ImageDraw.Draw(img)
    # glowing forge crack
    d.line(P((192, 150), (176, 196), (204, 232), (188, 292)),
           fill=(255, 140, 40, 255), width=13 * S, joint="curve")
    d.line(P((192, 150), (176, 196), (204, 232), (188, 292)),
           fill=(255, 220, 150, 255), width=5 * S, joint="curve")
    # hammer above
    ham, hm = shape(lambda d2, f: (d2.rectangle([128 * S, 52 * S, 256 * S, 104 * S], fill=f),
                                   d2.rectangle([180 * S, 100 * S, 204 * S, 158 * S], fill=f)),
                    (200, 170, 130), (130, 95, 60))
    img.alpha_composite(ham)
    finish(img, "fragment_forgeheart")


def gilded_seed():
    img = canvas()
    seed, m = shape(lambda d, f: d.ellipse([118 * S, 150 * S, 266 * S, 330 * S], fill=f),
                    (255, 222, 130), (215, 155, 45))
    img.alpha_composite(highlight(seed, m, (140, 170, 230, 260), 100))
    d = ImageDraw.Draw(img)
    d.arc([140 * S, 170 * S, 244 * S, 310 * S], 100, 260, fill=(190, 130, 40, 255), width=8 * S)
    # sprout
    d.line(P((192, 158), (192, 104)), fill=(70, 170, 90, 255), width=13 * S)
    leaf, lm = shape(lambda d2, f: d2.polygon(
        P((192, 112), (238, 58), (292, 62), (262, 122), (210, 128)), fill=f),
        (140, 230, 150), (60, 165, 85))
    img.alpha_composite(leaf)
    leaf2, _ = shape(lambda d2, f: d2.polygon(
        P((192, 122), (152, 76), (104, 84), (130, 138), (178, 140)), fill=f),
        (120, 215, 135), (50, 150, 75))
    img.alpha_composite(leaf2)
    finish(img, "fragment_gildedseed")


def widows_eye():
    img = canvas()
    # vertical eye almond
    def eye(d, f):
        pts = []
        for i in range(61):
            t = i / 60 * 2 * math.pi
            pts.append((192 + 78 * math.sin(t), 182 + 118 * math.cos(t) * (1 - 0.18 * abs(math.sin(t)))))
        d.polygon(P(*pts), fill=f)
    ey, m = shape(eye, (245, 240, 255), (195, 180, 230))
    img.alpha_composite(ey)
    d = ImageDraw.Draw(img)
    d.ellipse([146 * S, 136 * S, 238 * S, 228 * S], fill=(95, 55, 160, 255), outline=INK, width=6 * S)
    d.ellipse([172 * S, 162 * S, 212 * S, 202 * S], fill=(25, 18, 45, 255))
    d.ellipse([178 * S, 150 * S, 198 * S, 170 * S], fill=(255, 255, 255, 255))
    # tear
    tear, tm = shape(lambda d2, f: d2.polygon(
        P((192, 306), (216, 348), (192, 372), (168, 348)), fill=f),
        (190, 170, 255), (120, 85, 210))
    img.alpha_composite(tear)
    finish(img, "fragment_widowseye")


def first_light():
    img = canvas()
    d0 = ImageDraw.Draw(img)
    # rays
    for i in range(7):
        a = math.pi + i * math.pi / 6
        x1, y1 = 192 + 118 * math.cos(a), 252 + 118 * math.sin(a)
        x2, y2 = 192 + 158 * math.cos(a), 252 + 158 * math.sin(a)
        d0.line([(x1 * S, y1 * S), (x2 * S, y2 * S)], fill=(255, 205, 100, 255), width=17 * S)
    sun, m = shape(lambda d, f: d.pieslice([92 * S, 152 * S, 292 * S, 352 * S], 180, 360, fill=f),
                   (255, 244, 200), (250, 185, 80))
    img.alpha_composite(highlight(sun, m, (130, 170, 240, 250), 90))
    d = ImageDraw.Draw(img)
    d.line(P((62, 252), (322, 252)), fill=(255, 220, 150, 255), width=13 * S)
    finish(img, "fragment_firstlight")


if __name__ == "__main__":
    planetfall()
    emberheart(); keelstar(); veilfire(); pale_crown()
    forgeheart(); gilded_seed(); widows_eye(); first_light()
