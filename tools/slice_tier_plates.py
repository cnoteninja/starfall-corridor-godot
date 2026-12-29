#!/usr/bin/env python3
"""Slice the per-zone Elite / Rear Guard ladder plates (Dec 29, 2026).

Two AI-painted 2x2 sheets on magenta (Elite crests, Rear Guard mantles),
one cell per corridor zone: TL=Z1 Asteroid Belt, TR=Z2 Derelict Fleet,
BL=Z3 Nebula Shallows, BR=Z4 Ice Ring. Same magenta chroma pipeline as
slice_zone2_sprites.py. Each plate is fitted onto a 256x256 transparent
canvas (the retired generic plates' exact footprint) so the in-game
draw size is unchanged.
"""
import numpy as np
from PIL import Image
from scipy import ndimage
import os, sys

PROJ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC = os.path.join(PROJ, "assets_src")
OUT = os.path.join(PROJ, "assets")

ELITE_SHEET = "media-generation-a-clean-2-column-by-2-row-spri-0-beb084a6-0b98-4371-9f98-605e9b67b6c3.webp"
REARGUARD_SHEET = "media-generation-a-clean-2-column-by-2-row-spri-0-fc4b4195-a746-4936-b303-72be25ffbe2d.webp"
ZONES = ["z1", "z2", "z3", "z4"]  # TL, TR, BL, BR reading order


def key_alpha(im):
    """Magenta chroma key with soft edge + despill (from slice_zone2_sprites)."""
    a = np.asarray(im.convert("RGB")).astype(np.float32)
    r, g, b = a[..., 0], a[..., 1], a[..., 2]
    m = np.minimum(r, b) - g
    alpha = np.clip(1.0 - (m - 40.0) / 120.0, 0.0, 1.0)
    spill = np.clip((m - 20.0) / 160.0, 0.0, 1.0)
    cap = g + 60.0
    r = np.where(r > cap, r + (cap - r) * spill, r)
    b = np.where(b > cap, b + (cap - b) * spill, b)
    return np.dstack([r, g, b, alpha * 255.0]).astype(np.uint8)


def largest_component(rgba, min_area=2000):
    mask = rgba[..., 3] > 40
    lab, n = ndimage.label(mask)
    best, best_area = None, 0
    for i in range(1, n + 1):
        ys, xs = np.where(lab == i)
        if len(xs) >= min_area and len(xs) > best_area:
            best, best_area = i, len(xs)
            box = (xs.min(), ys.min(), xs.max() + 1, ys.max() + 1)
    assert best is not None, "no component found"
    keep = lab == best
    out = rgba.copy()
    out[..., 3] = np.where(keep, out[..., 3], 0)
    x0, y0, x1, y1 = box
    return out[y0:y1, x0:x1]


def fit_canvas(rgba, size=256, fill=248):
    im = Image.fromarray(rgba, "RGBA")
    bbox = im.getbbox()
    if bbox:
        im = im.crop(bbox)
    scale = fill / max(im.width, im.height)
    im = im.resize((round(im.width * scale), round(im.height * scale)), Image.LANCZOS)
    canvas = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    canvas.paste(im, ((size - im.width) // 2, (size - im.height) // 2), im)
    return canvas


def slice_sheet(sheet, kind):
    im = Image.open(os.path.join(SRC, sheet))
    rgba = key_alpha(im)
    W, H = im.size
    for i, zone in enumerate(ZONES):
        cx, cy = i % 2, i // 2
        cell = rgba[cy * H // 2:(cy + 1) * H // 2, cx * W // 2:(cx + 1) * W // 2]
        plate = fit_canvas(largest_component(cell))
        name = "%s_%s_plate" % (zone, kind)
        path = os.path.join(OUT, name + ".png")
        plate.save(path, optimize=True)
        print(name, plate.size, os.path.getsize(path))


if __name__ == "__main__":
    slice_sheet(ELITE_SHEET, "elite")
    slice_sheet(REARGUARD_SHEET, "rearguard")
