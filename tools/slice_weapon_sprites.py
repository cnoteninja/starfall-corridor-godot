#!/usr/bin/env python3
"""Slice painted weapon/intro sprites (Dec 25, 2026).

Christopher: the earlier weapons update may have hit image-generation
overload; the Hullborer swarm did not look like its description picture.
These painted sprites match each weapon icon and are drawn solid (never
flat stand-ins). Intro also gets an intact sun + Planetfall reactor
station so beat 1 reads before the crack.
"""
import os
import sys

import numpy as np
from scipy import ndimage

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from slice_zone2_sprites import key_alpha, SRC, OUT
from PIL import Image

SHEETS = [
    ("media-generation-create-a-clean-3-column-by-2-r-0-c911722f-82ce-4b1e-a201-2e083a9159a1.webp",
     [("sun_intact", 0, 0, 512), ("planetfall_reactor", 1, 0, 512),
      ("weapon_hullborer", 2, 0, 256), ("weapon_singmine", 0, 1, 256),
      ("weapon_saw", 1, 1, 256), ("weapon_subzero", 2, 1, 256)]),
    ("media-generation-create-a-clean-3-column-by-2-r-0-ca26d174-be1c-4fd5-9b06-6d6b0d3377d1.webp",
     [("weapon_ion", 0, 0, 256), ("weapon_orbital", 1, 0, 256),
      ("weapon_seeker", 2, 0, 256), ("weapon_flak", 0, 1, 256),
      ("weapon_chain", 1, 1, 256), ("weapon_blackhole", 2, 1, 256)]),
]


def main():
    for sheet, cells in SHEETS:
        im = Image.open(os.path.join(SRC, sheet))
        full = Image.fromarray(key_alpha(im), "RGBA")
        cw, ch = im.width // 3, im.height // 2
        for name, cx, cy, target in cells:
            crop = full.crop((cx * cw, cy * ch, (cx + 1) * cw, (cy + 1) * ch))
            arr = np.asarray(crop).copy()
            # Tighten the key: painted glow blended with magenta leaves a
            # pink halo at soft alpha; crush it and despill the edge.
            a = arr[..., 3].astype(np.float32)
            arr[..., 3] = np.clip((a - 120.0) * 2.2, 0, 255).astype(np.uint8)
            if name in ("sun_intact", "weapon_hullborer"):
                # Opaque pink aura painted behind these two: key it out
                # (before despill caps the blue channel).
                orig = arr[..., :3].astype(np.float32)
                pink = (orig[..., 0] - orig[..., 1] > 90.0) \
                    & (orig[..., 0] > 200.0) & (orig[..., 2] > 70.0)
                arr[..., 3] = np.where(pink, 0, arr[..., 3]).astype(np.uint8)
            rgb = arr[..., :3].astype(np.float32)
            cap = rgb[..., 1] + 45.0
            edge = arr[..., 3] < 250
            for chan in (0, 2):
                over = edge & (rgb[..., chan] > cap)
                rgb[..., chan] = np.where(over, cap, rgb[..., chan])
            # Painted warm glow over magenta reads pink at full alpha:
            # warm pixels carry almost no blue, so cap blue there.
            warm = rgb[..., 0] > rgb[..., 1] + 40.0
            rgb[..., 2] = np.where(warm, np.minimum(rgb[..., 2], rgb[..., 1] + 30.0), rgb[..., 2])
            arr[..., :3] = rgb.astype(np.uint8)
            # Erode the outer painted-glow ring (magenta-tinted) entirely.
            dist = ndimage.distance_transform_edt(arr[..., 3] > 40)
            arr[..., 3] = (arr[..., 3].astype(np.float32)
                           * np.clip((dist - 4.0) / 5.0, 0.0, 1.0)).astype(np.uint8)
            # Salmon-key can punch enclosed holes in shell/sun surface.
            filled = ndimage.binary_fill_holes(arr[..., 3] > 40)
            arr[..., 3] = np.where(filled & (arr[..., 3] <= 40), 255, arr[..., 3]).astype(np.uint8)
            lab, n = ndimage.label(arr[..., 3] > 40)
            if n:
                sizes = ndimage.sum(arr[..., 3] > 40, lab, range(1, n + 1))
                biggest = int(np.argmax(sizes)) + 1
                for i in range(1, n + 1):
                    if i != biggest and sizes[i - 1] < 0.08 * sizes[biggest - 1]:
                        arr[lab == i, 3] = 0
            crop = Image.fromarray(arr, "RGBA")
            bbox = crop.getbbox()
            assert bbox, name
            crop = crop.crop(bbox)
            side = max(crop.size)
            sq = Image.new("RGBA", (side, side), (0, 0, 0, 0))
            sq.paste(crop, ((side - crop.width) // 2, (side - crop.height) // 2))
            sq = sq.resize((target, target), Image.LANCZOS)
            sq.save(os.path.join(OUT, name + ".png"), optimize=True)
            print(name, crop.size, "->", sq.size)


if __name__ == "__main__":
    main()
