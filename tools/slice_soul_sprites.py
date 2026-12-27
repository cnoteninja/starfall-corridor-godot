#!/usr/bin/env python3
"""Slice Soul Steal Rounds art (bolt + icon) off magenta sheets."""
import os, sys
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__))))
from PIL import Image
from slice_zone3_sprites import key_alpha, largest_component_crop, finish, SRC

JOBS = [
    ("media-generation-video-game-sprite-on-a-solid-f-0-e92e6471-d903-4657-b2a0-4475a7e82c2f.webp", "soul_bolt", 160),
    ("media-generation-video-game-upgrade-icon-on-a-s-0-aec50e1b-42cb-4512-8c8a-ac4ecb1b3b39.webp", "icon_soulsteal", 256),
]

def main():
    import numpy as np
    for fn, name, cap in JOBS:
        rgba = key_alpha(Image.open(os.path.join(SRC, fn)))
        im = largest_component_crop(rgba)
        finish(im, name, cap)
    print("SLICE SOUL DONE")

if __name__ == "__main__":
    main()
