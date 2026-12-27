#!/usr/bin/env python3
"""Re-key Tempest Fang's charged arc orb (Dec 26, 2026).

Christopher's screenshot (image-8bf71f57): the charged orbs read cheap —
a spiky clip-art electric ball plus two flat draw_line "motion streaks"
that render as gray rectangular tabs. The sprite half of the fix is a
new painted orb in the game's style (dark indigo rim, arcs contained on
the surface, white-hot core), generated into assets_src and black-keyed
here with the same border-connected keyer as slice_boss_attack_sprites.
The streak half of the fix lives in draw_ebullet (painted afterimages).
"""
import os

import numpy as np
from PIL import Image
from scipy import ndimage

PROJ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC = os.path.join(PROJ, "assets_src",
                   "media-generation-create-a-single-game-projectil-0-de08935c-3dad-4e92-9db0-1cdbe3741192.webp")
OUT = os.path.join(PROJ, "assets", "boss_arc_orb.png")
SIZE = 512


def black_key(cell):
    """Alpha from border-connected near-black only; painted dark detail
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
    half = side // 2 + 6
    out = Image.fromarray(arr).crop((cx - half, cy - half, cx + half, cy + half))
    out = out.resize((SIZE, SIZE), Image.LANCZOS)
    out.save(OUT)
    print("wrote", OUT, out.size)


if __name__ == "__main__":
    main()
