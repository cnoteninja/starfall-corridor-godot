#!/usr/bin/env python3
"""Slice Zone 3 scenery props (magenta chroma) + convert the Shallows matte.

Dec 27, 2026 Zone 3 visual-identity pass: Zone 3 gets its OWN painted
environment (violet/magenta nebula shallows, teal pools, golden light)
instead of borrowing Zone 1 asteroids / Zone 2 derelict props / the
shared nebula.jpg matte. Sheet is a 2x2 grid (row-major):
spire, coral, hulk, rock.
"""
import numpy as np
from PIL import Image
from scipy import ndimage
import os

PROJ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC = os.path.join(PROJ, "assets_src")
OUT = os.path.join(PROJ, "assets")

SHEET = "media-generation-create-a-clean-2-column-by-2-r-0-0704560a-00d8-4cf2-965d-4545b4a7f71b.webp"
MATTE = "media-generation-a-painted-deep-space-nebula-ba-0-e89bbdd0-0175-4b59-993a-fc33ce195f4c.webp"  # Dec 27 pure-nebula redo per Christopher: gas, dust lanes, stars ONLY — no horizon/terrain/wrecks (landscape versions rejected twice); brightness-normalized to the verified ~82 mean, source webp overwritten with the normalized pixels so a re-slice reproduces this matte
GRID_NAMES = ["z3prop_spire", "z3prop_coral", "z3prop_hulk", "z3prop_rock"]
MAX_H = {"z3prop_spire": 560, "z3prop_coral": 420, "z3prop_hulk": 480, "z3prop_rock": 420}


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
    cw, ch = W // 2, H // 2
    for i, name in enumerate(GRID_NAMES):
        cx, cy = (i % 2) * cw, (i // 2) * ch
        cell = sheet.crop((cx, cy, cx + cw, cy + ch))
        rgba = key_alpha(cell)
        im = largest_component_crop(rgba)
        if im is None:
            print("FAIL", name)
            continue
        finish(im, name, MAX_H[name])
    matte = Image.open(os.path.join(SRC, MATTE)).convert("RGB")
    mpath = os.path.join(OUT, "nebula_shallows.jpg")
    matte.save(mpath, quality=88, optimize=True)
    print("nebula_shallows", matte.size, os.path.getsize(mpath))


if __name__ == "__main__":
    main()
