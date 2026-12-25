#!/usr/bin/env python3
"""Slice the realistic shattered-sun sprite (Dec 24).

Christopher: "If this is supposed to be the sun that explodes, it needs
to look like a sun like the planet looks like a planet." The narrative
sun (intro beat 0, meta core) was the stylized First Light fragment
icon. Generated a realistic plasma sun cracking apart on magenta,
matching Vespera/key-art realism; chroma-keyed with the standard
pipeline. Fragment/faction icons stay stylized.
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from slice_zone2_sprites import SRC, OUT
import numpy as np
from scipy import ndimage
from PIL import Image

SHEET = "media-generation-single-video-game-painted-spri-0-3567d0ba-2b23-4ee5-be14-1fb402aab744.webp"


def main():
    im = Image.open(os.path.join(SRC, SHEET)).convert("RGB")
    # Stronger despill + alpha erosion than the standard key: the
    # bright corona picks up a magenta rim otherwise.
    a = np.asarray(im).astype(np.float32)
    r, g, b = a[..., 0], a[..., 1], a[..., 2]
    m = np.minimum(r, b) - g
    alpha = np.clip(1.0 - (m - 25.0) / 70.0, 0, 1)
    alpha = ndimage.gaussian_filter(ndimage.grey_erosion(alpha, size=(3, 3)), 0.7)
    spill = np.clip((m - 5.0) / 80.0, 0, 1)
    cap = g + 35.0
    r = np.where(r > cap, r + (cap - r) * spill, r)
    b = np.where(b > cap, b + (cap - b) * spill, b)
    full = Image.fromarray(
        np.dstack([r, g, b, alpha * 255]).astype(np.uint8), "RGBA")
    bbox = full.getbbox()
    assert bbox
    crop = full.crop(bbox)
    side = max(crop.size)
    sq = Image.new("RGBA", (side, side), (0, 0, 0, 0))
    sq.paste(crop, ((side - crop.width) // 2, (side - crop.height) // 2))
    sq = sq.resize((640, 640), Image.LANCZOS)
    sq.save(os.path.join(OUT, "shattered_sun.png"), optimize=True)
    print("shattered_sun", crop.size, "->", sq.size)


if __name__ == "__main__":
    main()
