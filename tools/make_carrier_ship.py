#!/usr/bin/env python3
"""Key the healing SUPPLY SHIP sprite (Dec 26, 2026).

Christopher: level repair pickups removed; healing now comes from a
chance-based neutral supply ship. Art generated into assets_src in the
game's painted style (white medical hull, big red cross), black-keyed
here with the same border-connected keyer as redo_arc_orb.py so the
white hull (enclosed, not border-connected) survives intact.
"""
import os

import numpy as np
from PIL import Image
from scipy import ndimage

PROJ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC = os.path.join(PROJ, "assets_src",
                   "media-generation-a-single-top-down-painted-vide-0-2eb3c28d-c36e-486b-8d31-8ec43d133e2c.webp")
OUT = os.path.join(PROJ, "assets", "carrier_ship.png")
SIZE = 512


def black_key(cell):
    """Alpha from border-connected near-black only; painted detail
    enclosed by the object stays opaque. Softens the outer 3px."""
    rgb = np.asarray(cell.convert("RGB")).astype(np.float32)
    lum = rgb.max(axis=2)
    dark = lum < 34.0
    lab, _ = ndimage.label(dark)
    border = set(np.unique(np.concatenate([
        lab[0, :], lab[-1, :], lab[:, 0], lab[:, -1]])))
    border.discard(0)
    bg = np.isin(lab, list(border))
    alpha = np.where(bg, 0.0, 255.0)
    dist = ndimage.distance_transform_edt(~bg)
    alpha *= np.clip(dist / 3.0, 0.0, 1.0)
    glow_edge = (~bg) & (dist < 8.0) & (lum < 90.0)
    alpha = np.where(glow_edge, np.minimum(alpha, lum * 2.6), alpha)
    return np.dstack([rgb, alpha]).astype(np.uint8)


def main():
    im = Image.open(SRC)
    arr = black_key(im)
    ys, xs = np.where(arr[..., 3] > 12)
    y0, y1, x0, x1 = ys.min(), ys.max() + 1, xs.min(), xs.max() + 1
    side = max(y1 - y0, x1 - x0)
    cy, cx = (y0 + y1) // 2, (x0 + x1) // 2
    half = side // 2 + 8
    crop = arr[max(cy - half, 0):cy + half, max(cx - half, 0):cx + half]
    out = Image.fromarray(crop).resize((SIZE, SIZE), Image.LANCZOS)
    out.save(OUT)
    print("wrote", OUT, out.size)


if __name__ == "__main__":
    main()
