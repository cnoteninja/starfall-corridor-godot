#!/usr/bin/env python3
"""Reactor carrier painted sprites, composited from existing painted
Zone 1/2 artwork (same painted texture family) — image-gen was
overloaded Dec 24, 2026, so the barge is built from painted parts:
hull (bulwark gold / z2_tug rust-teal) + side tanks (z2_tank) +
core housing (z2_pod, hue-shifted purple) + asteroid clamps (Z1) /
crane head boom (Z2). Rotating containment rings + core pulse stay
as code FX over the sprite center.
"""
import colorsys
import os
import numpy as np
from PIL import Image, ImageFilter

PROJ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
A = os.path.join(PROJ, "assets")


def load(name):
    return Image.open(os.path.join(A, name + ".png")).convert("RGBA")


def hue_shift(im, fn):
    """fn(h,s,v)->(h,s,v) per pixel, alpha preserved."""
    a = np.asarray(im).astype(np.float32) / 255.0
    rgb, alpha = a[..., :3], a[..., 3]
    mx, mn = rgb.max(-1), rgb.min(-1)
    d = mx - mn
    h = np.zeros_like(mx)
    m = d > 1e-6
    r, g, b = rgb[..., 0], rgb[..., 1], rgb[..., 2]
    idx = m & (mx == r); h[idx] = ((g - b)[idx] / d[idx]) % 6
    idx = m & (mx == g); h[idx] = (b - r)[idx] / d[idx] + 2
    idx = m & (mx == b); h[idx] = (r - g)[idx] / d[idx] + 4
    h /= 6.0
    s = np.where(mx > 0, d / np.maximum(mx, 1e-6), 0)
    v = mx
    h2, s2, v2 = fn(h, s, v)
    h2 = h2 % 1.0
    i = (h2 * 6).astype(int) % 6
    f = h2 * 6 - np.floor(h2 * 6)
    p, q, t = v2 * (1 - s2), v2 * (1 - s2 * f), v2 * (1 - s2 * (1 - f))
    out = np.zeros_like(rgb)
    for k, (rr, gg, bb) in enumerate([(v2, t, p), (q, v2, p), (p, v2, t),
                                      (p, q, v2), (t, p, v2), (v2, p, q)]):
        sel = i == k
        out[..., 0][sel], out[..., 1][sel], out[..., 2][sel] = rr[sel], gg[sel], bb[sel]
    res = np.dstack([out, alpha]) * 255
    return Image.fromarray(np.clip(res, 0, 255).astype(np.uint8), "RGBA")


def goldify(im):
    # push hue toward gold/bronze (0.11), keep value shading, boost sat a touch
    def fn(h, s, v):
        # rotate cool hues (purple/blue/teal) around to gold; warm stays
        cool = (h > 0.35) & (h < 0.95)
        h2 = np.where(cool, h - 0.64, h + (0.11 - h) * 0.5)
        return h2, np.clip(s * 0.95 + 0.05, 0, 1), np.clip(v * 1.05, 0, 1)
    return hue_shift(im, fn)


def purple_core(im):
    # teal/cyan glow (h~0.5) -> violet (h~0.78); rust shell -> dark bronze
    def fn(h, s, v):
        glow = (h > 0.38) & (h < 0.62) & (s > 0.25)
        h2 = np.where(glow, 0.78, h + (0.10 - h) * 0.55)
        s2 = np.where(glow, np.clip(s * 1.1, 0, 1), s * 0.85)
        return h2, s2, v
    return hue_shift(im, fn)


def fit(im, w=None, h=None):
    if w:
        return im.resize((w, round(im.height * w / im.width)), Image.LANCZOS)
    return im.resize((round(im.width * h / im.height), h), Image.LANCZOS)


def paste(canvas, im, cx, cy):
    canvas.alpha_composite(im, (round(cx - im.width / 2), round(cy - im.height / 2)))


def outline(canvas, px=5):
    alpha = canvas.split()[3]
    dil = alpha.filter(ImageFilter.MaxFilter(px * 2 + 1))
    shadow = Image.new("RGBA", canvas.size, (8, 6, 10, 255))
    shadow.putalpha(dil.point(lambda a: int(a * 0.9)))
    shadow.alpha_composite(canvas)
    return shadow


def build(z2):
    S = 720
    c = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    cx = S / 2
    # side tanks first (behind hull edges), vertical
    tank = load("z2_tank").rotate(90, expand=True)  # nose-up vertical
    if not z2:
        tank = goldify(tank)
    tank = hue_shift(tank, lambda h,s,v: (h, s*0.62, v*0.82))
    tank = fit(tank, h=470)
    tank = tank.resize((round(tank.width*0.52), tank.height), Image.LANCZOS)
    paste(c, tank, cx - 215, 390)
    paste(c, tank.transpose(Image.FLIP_LEFT_RIGHT), cx + 215, 390)
    # main hull
    hull = load("z2_tug") if z2 else goldify(load("bulwark"))
    hull = fit(hull, h=640)
    paste(c, hull, cx, 360)
    # zone flavour
    if z2:
        crane = fit(load("wreck"), w=230).rotate(18, expand=True, resample=Image.BICUBIC)
        paste(c, crane, cx + 238, 138)
    else:
        for sd, nm in [(-1, "asteroid1"), (1, "asteroid1")]:
            rock = fit(load(nm), w=170)
            paste(c, rock, cx + sd * 252, 168)
    # purple core housing dead center
    core = fit(purple_core(load("z2_pod")), w=300)
    paste(c, core, cx, 372)
    c = outline(c)
    bbox = c.getbbox()
    c = c.crop(bbox)
    # cap height 640 like baron
    if c.height > 640:
        c = fit(c, h=640)
    name = "reactor_barge_z2" if z2 else "reactor_barge"
    c.save(os.path.join(A, name + ".png"), optimize=True)
    print(name, c.size, os.path.getsize(os.path.join(A, name + ".png")))


if __name__ == "__main__":
    build(False)
    build(True)
