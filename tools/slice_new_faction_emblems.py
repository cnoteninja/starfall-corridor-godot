#!/usr/bin/env python3
"""Slice painted Cartel + Machine Collective emblems (Dec 25, 2026).

The story rework gives each of the 8 ships its own faction. These two
painted emblems complete the set for the intro's eight-faction beat.
Source sheet is two icons on magenta; output is square 384px PNGs like
the other faction emblems.
"""
import os
import sys

import numpy as np
from scipy import ndimage

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from slice_zone2_sprites import key_alpha, SRC, OUT
from PIL import Image

SHEET = "media-generation-create-a-sprite-sheet-with-exa-0-31aeeab5-efca-406b-a3fd-ee493b1cd21d.webp"
CELLS = [
    ("emblem_cartel", (0, 0, 800, 1600)),
    ("emblem_machine", (800, 0, 1600, 1600)),
]


def main():
    im = Image.open(os.path.join(SRC, SHEET))
    assert im.size == (1600, 1600), im.size
    full = Image.fromarray(key_alpha(im), "RGBA")
    for name, box in CELLS:
        crop = full.crop(box)
        arr = np.asarray(crop).copy()
        arr[arr[..., 3] < 48, 3] = 0
        lab, n = ndimage.label(arr[..., 3] > 40)
        for i in range(1, n + 1):
            if (lab == i).sum() < 1200:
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


if __name__ == "__main__":
    main()
