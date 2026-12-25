#!/usr/bin/env python3
"""Slice painted guardian boss sheet (Dec 25, 2026) into assets/*.png.

Christopher: intro guardians beat must show ALL bosses, shadowed and
mysterious. Boulder King + Salvage Baron already have painted art; this
sheet adds the six unbuilt bosses (Nebula Witch, Frost Admiral, Forge
Tyrant, Dockmaster, Void Reaper, Listener) in the same painted style,
so their zones can reuse the sprites later.
"""
import os
import sys

import numpy as np
from scipy import ndimage

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from slice_zone2_sprites import key_alpha, SRC, OUT
from PIL import Image

SHEET = ("media-generation-create-a-clean-3-column-by-2-r-0-"
         "b0de2225-72ee-4d44-ac26-40fff7b2d111.webp")
CELLS = [("boss_witch", 0, 0), ("boss_admiral", 1, 0),
         ("boss_tyrant", 2, 0), ("boss_dockmaster", 0, 1),
         ("boss_reaper", 1, 1), ("boss_listener", 2, 1)]


def main():
    im = Image.open(os.path.join(SRC, SHEET))
    full = Image.fromarray(key_alpha(im), "RGBA")
    cw, ch = im.width // 3, im.height // 2
    for name, cx, cy in CELLS:
        crop = full.crop((cx * cw, cy * ch, (cx + 1) * cw, (cy + 1) * ch))
        arr = np.asarray(crop).copy()
        # Drop stray specks, keep real detached detail (crane hooks, wisps).
        lab, n = ndimage.label(arr[..., 3] > 40)
        if n:
            sizes = ndimage.sum(arr[..., 3] > 40, lab, range(1, n + 1))
            biggest = sizes.max()
            for i in range(1, n + 1):
                if sizes[i - 1] < 0.002 * biggest:
                    arr[lab == i, 3] = 0
        # Shave the magenta fringe ring without eating wispy edges.
        dist = ndimage.distance_transform_edt(arr[..., 3] > 40)
        arr[..., 3] = (arr[..., 3].astype(np.float32)
                       * np.clip((dist - 1.0) / 2.0, 0.0, 1.0)).astype(np.uint8)
        # Hard despill on the outer edge ring only, so violet cores and
        # nebula veils keep their color but no pink fringe survives.
        rgb = arr[..., :3].astype(np.float32)
        edge = (dist <= 3.0) & (arr[..., 3] > 0)
        cap = rgb[..., 1] + 25.0
        for chan in (0, 2):
            rgb[..., chan] = np.where(
                edge & (rgb[..., chan] > cap), cap, rgb[..., chan])
        arr[..., :3] = rgb.astype(np.uint8)
        crop = Image.fromarray(arr, "RGBA")
        bbox = crop.getbbox()
        assert bbox, name
        crop = crop.crop(bbox)
        side = max(crop.size)
        if side > 512:
            k = 512 / side
            crop = crop.resize((round(crop.width * k),
                                round(crop.height * k)), Image.LANCZOS)
        path = os.path.join(OUT, name + ".png")
        crop.save(path, optimize=True)
        print(name, crop.size, os.path.getsize(path))


if __name__ == "__main__":
    main()
