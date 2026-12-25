#!/usr/bin/env python3
"""Slice painted Dawnbound/Planetfall logos + 8 fragment icons (Dec 24).

Christopher flagged the Dawnbound sun as flat; image generation had
recovered, so Dawnbound, Planetfall and all fragment icons were
regenerated as painted anime originals on one 5x2 magenta sheet,
matching the simple faction-logo style. Display sizes in code are
unchanged; every icon is padded square and capped at 384 like before.
"""
import os
import sys

import numpy as np
from scipy import ndimage

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from slice_zone2_sprites import key_alpha, SRC, OUT
from PIL import Image

SHEET = "media-generation-video-game-painted-sprite-asse-0-4de33b76-c374-4b31-bae7-a0998ae667e3.webp"
CELLS = [
    ("emblem_dawn", 0, 0),
    ("emblem_planetfall", 1, 0),
    ("fragment_emberheart", 2, 0),
    ("fragment_keelstar", 3, 0),
    ("fragment_veilfire", 4, 0),
    ("fragment_palecrown", 0, 1),
    ("fragment_forgeheart", 1, 1),
    ("fragment_gildedseed", 2, 1),
    ("fragment_widowseye", 3, 1),
    ("fragment_firstlight", 4, 1),
]
CELL_W, CELL_H = 384, 544


def main():
    im = Image.open(os.path.join(SRC, SHEET))
    assert im.size == (1920, 1088), im.size
    full = Image.fromarray(key_alpha(im), "RGBA")
    for name, cx, cy in CELLS:
        crop = full.crop((cx * CELL_W, cy * CELL_H,
                          (cx + 1) * CELL_W, (cy + 1) * CELL_H))
        # drop stray specks from neighbouring cells (keep real detached
        # parts like Planetfall's chevron/stars, all far larger)
        arr = np.asarray(crop).copy()
        lab, n = ndimage.label(arr[..., 3] > 40)
        for i in range(1, n + 1):
            if (lab == i).sum() < 1500:
                arr[lab == i, 3] = 0
        crop = Image.fromarray(arr, "RGBA")
        bbox = crop.getbbox()
        assert bbox, name
        crop = crop.crop(bbox)
        side = max(crop.size)
        sq = Image.new("RGBA", (side, side), (0, 0, 0, 0))
        sq.paste(crop, ((side - crop.width) // 2, (side - crop.height) // 2))
        sq = sq.resize((384, 384), Image.LANCZOS)
        sq.save(os.path.join(OUT, name + ".png"), optimize=True)
        print(name, crop.size, "->", sq.size)
    # Planetfall contract seal = same painted logo
    seal = Image.open(os.path.join(OUT, "emblem_planetfall.png"))
    seal.save(os.path.join(OUT, "seal_planetfall.png"), optimize=True)
    print("seal_planetfall", seal.size)


if __name__ == "__main__":
    main()
