#!/usr/bin/env python3
"""Slice the Zone 4 FROZEN debris sheet (Dec 29, 2026 fix pass).

Christopher's playtest note: Zone 4 debris was Zone 1 Belt junk
(prop_rig / prop_buoy / prop_crystal mid-scenery, blue-tinted
asteroid1-3 near-debris and corridor props). One painted 3x2 sheet
on magenta chroma -> key -> largest-component trim -> assets/, same
pipeline as slice_zone4_sprites.py. Row-major names:
  z4_frozen_rock1/2/3 — ice-crusted asteroids (near debris + props)
  z4_frozen_rig       — mining rig frozen into its asteroid
  z4_frozen_buoy      — warning buoy frozen inside an ice block
  z4_frozen_crystal   — rimed crystal cluster in an ice floe
Also writes a dark-backdrop contact sheet to trailer/ for the
acceptance check (every piece visibly frozen, alpha edges clean).
"""
import os

import numpy as np
from PIL import Image
from scipy import ndimage

PROJ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC = os.path.join(PROJ, "assets_src")
OUT = os.path.join(PROJ, "assets")
TRAILER = os.path.join(PROJ, "trailer")

SHEET = "media-generation-a-clean-3-column-by-2-row-grid-0-4fb59a41-3310-4e14-8bd2-5df64ecfa7d6.webp"
GRID = ["z4_frozen_rock1", "z4_frozen_rock2", "z4_frozen_rock3",
        "z4_frozen_rig", "z4_frozen_buoy", "z4_frozen_crystal"]


def key_alpha(im):
    a = np.asarray(im.convert("RGB")).astype(np.float32)
    r, g, b = a[..., 0], a[..., 1], a[..., 2]
    m = np.minimum(r, b) - g
    alpha = np.clip(1.0 - (m - 40.0) / 120.0, 0.0, 1.0)
    spill = np.clip((m - 20.0) / 160.0, 0.0, 1.0)
    cap = g + 60.0
    r = np.where(r > cap, r + (cap - r) * spill, r)
    b = np.where(b > cap, b + (cap - b) * spill, b)
    return np.dstack([r, g, b, alpha * 255.0]).astype(np.uint8)


def largest_component_crop(rgba, pad=6):
    mask = rgba[..., 3] > 40
    lab, n = ndimage.label(mask)
    if n == 0:
        return None
    sizes = ndimage.sum(mask, lab, range(1, n + 1))
    idx = int(np.argmax(sizes)) + 1
    ys, xs = np.where(lab == idx)
    x0, y0 = max(0, xs.min() - pad), max(0, ys.min() - pad)
    x1, y1 = min(rgba.shape[1], xs.max() + 1 + pad), min(rgba.shape[0], ys.max() + 1 + pad)
    crop = rgba[y0:y1, x0:x1].copy()
    keep = lab[y0:y1, x0:x1] == idx
    crop[..., 3] = np.where(keep, crop[..., 3], 0)
    im = Image.fromarray(crop, "RGBA")
    bbox = im.getbbox()
    if bbox:
        im = im.crop(bbox)
    return im


def finish(im, name, max_h=512):
    # Edge despill: the chroma key leaves magenta in the semi-
    # transparent silhouette band. Pull min(r,b) back toward g on
    # edge pixels only — interior lavender ice shading is painted
    # and stays untouched.
    a = np.asarray(im).astype(np.float32)
    alpha = a[..., 3]
    edge = (alpha > 0.0) & (alpha < 250.0)
    m = np.minimum(a[..., 0], a[..., 2]) - a[..., 1]
    cut = np.clip(m - 10.0, 0.0, None) * 0.85
    cut = np.where(edge, cut, 0.0)
    a[..., 0] -= cut
    a[..., 2] -= cut
    im = Image.fromarray(np.clip(a, 0, 255).astype(np.uint8), "RGBA")
    scale = 1.0
    if im.height > max_h:
        scale = min(scale, max_h / im.height)
    if scale < 1.0:
        im = im.resize((round(im.width * scale), round(im.height * scale)), Image.LANCZOS)
    path = os.path.join(OUT, name + ".png")
    im.save(path, optimize=True)
    print(name, im.size, os.path.getsize(path))


def main():
    sheet = Image.open(os.path.join(SRC, SHEET))
    W, H = sheet.size
    cw, ch = W // 3, H // 2
    for i, name in enumerate(GRID):
        cx, cy = (i % 3) * cw, (i // 3) * ch
        cell = sheet.crop((cx, cy, cx + cw, cy + ch))
        im = largest_component_crop(key_alpha(cell))
        if im is None:
            print("FAIL", name)
            continue
        finish(im, name)
    # contact sheet on dark navy (play backdrop) for the frozen check
    cols, cell, pad = 3, 300, 24
    rows = 2
    contact = Image.new("RGB", (cols * cell + (cols + 1) * pad,
                                rows * cell + (rows + 1) * pad), (10, 16, 38))
    for i, name in enumerate(GRID):
        im = Image.open(os.path.join(OUT, name + ".png")).convert("RGBA")
        im.thumbnail((cell, cell), Image.LANCZOS)
        x = pad + (i % cols) * (cell + pad) + (cell - im.width) // 2
        y = pad + (i // cols) * (cell + pad) + (cell - im.height) // 2
        contact.paste(im, (x, y), im)
    cp = os.path.join(TRAILER, "z4_frozen_contact.png")
    contact.save(cp, optimize=True)
    print("contact", cp, contact.size)


if __name__ == "__main__":
    main()
