#!/usr/bin/env python3
"""Slice Zone 3 + Zone 2 capacitor painted sprites (magenta chroma).

Same pipeline as Zones 1-2: AI-painted sheet -> chroma-key alpha ->
trim -> assets/. Enemy sheet is a 3x3 grid (row-major names below);
boss / capacitor / wave-orb are single centered sprites.
"""
import numpy as np
from PIL import Image
from scipy import ndimage
import os

PROJ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC = os.path.join(PROJ, "assets_src")
OUT = os.path.join(PROJ, "assets")

SHEET = "media-generation-video-game-sprite-sheet-exactl-0-15032971-ade1-4f52-8b6b-475ab811d7c7.webp"
GRID_NAMES = ["z3_mistwraith", "z3_skimmer", "z3_drowner",
              "z3_siren", "z3_belldiver", "z3_geyser",
              "z3_lantern", "z3_tidecaller", "z3_tidemine"]
SINGLES = [
    ("media-generation-a-single-top-down-spaceship-sp-0-24396f08-34e6-4206-993e-af991258dc4c.webp", "z2_capacitor", 384),
    ("media-generation-a-single-top-down-boss-charact-0-153508f6-ce3c-486c-8a27-4b2dbcc08028.webp", "boss_veilmother", 640),
    ("media-generation-a-single-game-projectile-sprit-0-c94f8deb-0a9f-4030-a448-bdd7e59adb0c.webp", "boss_wave_orb", 256),
]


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


def finish(im, name, max_h):
    if im.height > max_h:
        w = round(im.width * max_h / im.height)
        im = im.resize((w, max_h), Image.LANCZOS)
    path = os.path.join(OUT, name + ".png")
    im.save(path, optimize=True)
    print(name, im.size, os.path.getsize(path))


def main():
    sheet = Image.open(os.path.join(SRC, SHEET))
    W, H = sheet.size
    cw, ch = W // 3, H // 3
    for i, name in enumerate(GRID_NAMES):
        cx, cy = (i % 3) * cw, (i // 3) * ch
        cell = sheet.crop((cx, cy, cx + cw, cy + ch))
        rgba = key_alpha(cell)
        im = largest_component_crop(rgba)
        if im is None:
            print("FAIL", name)
            continue
        finish(im, name, 384)
    for fname, name, max_h in SINGLES:
        im0 = Image.open(os.path.join(SRC, fname))
        rgba = key_alpha(im0)
        im = largest_component_crop(rgba)
        if im is None:
            print("FAIL", name)
            continue
        finish(im, name, max_h)


if __name__ == "__main__":
    main()
