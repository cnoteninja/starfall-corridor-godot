#!/usr/bin/env python3
"""Slice simple painted-anime faction logos (Dec 24 redesign).

Christopher: old medallions "overdone and not on theme"; new logos are
simple hull decals, display size in code unchanged. Sheet is 4 top /
3 bottom on magenta; slice by cell (logos have detached parts:
chevrons, sun rays, broken ring) and pad to square so the in-game
52px*scale sizing reads the same as before.
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from slice_zone2_sprites import key_alpha, SRC, OUT
from PIL import Image

SHEET = "media-generation-wide-landscape-video-game-pain-0-206571e2-9b0b-4fcf-8b5e-0a45e36a92b3.webp"
CELLS = [
    ("emblem_iron", (0, 0, 480, 544)),
    ("emblem_dawn", (480, 0, 960, 544)),
    ("emblem_wakeborn", (960, 0, 1440, 544)),
    ("emblem_helion", (1440, 0, 1920, 544)),
    ("emblem_merc", (0, 544, 640, 1088)),
    ("emblem_listener", (640, 544, 1280, 1088)),
    ("emblem_planetfall", (1280, 544, 1920, 1088)),
]


def main():
    im = Image.open(os.path.join(SRC, SHEET))
    rgba = key_alpha(im)
    full = Image.fromarray(rgba, "RGBA")
    for name, box in CELLS:
        crop = full.crop(box)
        bbox = crop.getbbox()
        assert bbox, name
        crop = crop.crop(bbox)
        # pad to square, then cap at 384 like the old emblems
        side = max(crop.size)
        sq = Image.new("RGBA", (side, side), (0, 0, 0, 0))
        sq.paste(crop, ((side - crop.width) // 2, (side - crop.height) // 2))
        sq = sq.resize((384, 384), Image.LANCZOS)
        sq.save(os.path.join(OUT, name + ".png"), optimize=True)
        print(name, sq.size)
    # Planetfall contract seal = same simple shard logo
    seal = Image.open(os.path.join(OUT, "emblem_planetfall.png"))
    seal.save(os.path.join(OUT, "seal_planetfall.png"), optimize=True)
    print("seal_planetfall", seal.size)


if __name__ == "__main__":
    main()
