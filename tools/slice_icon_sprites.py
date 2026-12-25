#!/usr/bin/env python3
"""Slice painted planet/seal + faction emblem sheets (magenta chroma)."""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from slice_zone2_sprites import key_alpha, components, extract, SRC, OUT
from PIL import Image

def slice_sheet(fname, names, sort_key):
    im = Image.open(os.path.join(SRC, fname))
    rgba = key_alpha(im)
    lab, boxes = components(rgba, min_area=8000)
    boxes = sorted(boxes, key=sort_key)[:len(names)]
    assert len(boxes) == len(names), (fname, len(boxes))
    for name, box in zip(names, boxes):
        extract(rgba, lab, box).save(os.path.join(OUT, name + ".png"))
        print(name, box)

if __name__ == "__main__":
    slice_sheet("media-generation-video-game-painted-sprite-asse-0-6f286666-dbe4-4363-a4ba-68aefde7947c.webp",
                ["vespera", "seal_planetfall"], lambda b: b[0])
    # 4 top row, 3 bottom row: sort by row band then x
    slice_sheet("media-generation-video-game-painted-faction-emb-0-c96e2c9b-1e7a-423a-8da0-a02fd612cf5e.webp",
                ["emblem_iron", "emblem_dawn", "emblem_wakeborn", "emblem_helion",
                 "emblem_merc", "emblem_listener", "emblem_planetfall"],
                lambda b: (0 if b[1] < 700 else 1, b[0]))
