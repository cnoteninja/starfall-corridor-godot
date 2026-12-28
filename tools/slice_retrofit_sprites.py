#!/usr/bin/env python3
"""Epic-retrofit sprite slicer: magenta chroma-key -> assets/*.png.

Uses the EXACT keying from slice_zone3_sprites.py (inverted alpha +
magenta spill suppression): alpha = clip(1 - (m-40)/120) where
m = min(r,b) - g measures magenta-ness.
"""
from PIL import Image
import numpy as np
from scipy import ndimage
import os

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC = os.path.join(ROOT, "assets_src")
OUT = os.path.join(ROOT, "assets")


def key_alpha(im):
    a = np.asarray(im.convert("RGB")).astype(np.float32)
    r, g, b = a[..., 0], a[..., 1], a[..., 2]
    m = np.minimum(r, b) - g
    alpha = np.clip(1.0 - (m - 40.0) / 120.0, 0.0, 1.0)
    spill = np.clip((m - 20.0) / 160.0, 0.0, 1.0)
    cap = g + 60.0
    r = np.where(r > cap, r + (cap - r) * spill, r)
    b = np.where(b > cap, b + (cap - b) * spill, b)
    return np.dstack([r, g, b, alpha * 255.0]).astype(np.uint8)


def process(src_name, out_name, size):
    rgba = key_alpha(Image.open(os.path.join(SRC, src_name)))
    mask = rgba[..., 3] > 40
    lab, n = ndimage.label(mask)
    if n > 1:
        sizes = ndimage.sum(mask, lab, range(1, n + 1))
        keep = lab == (int(np.argmax(sizes)) + 1)
        rgba[..., 3] = np.where(keep, rgba[..., 3], 0).astype(np.uint8)
    img = Image.fromarray(rgba, "RGBA")
    bbox = img.getchannel("A").getbbox()
    if bbox:
        img = img.crop(bbox)
    img = img.resize((size, size), Image.LANCZOS)
    img.save(os.path.join(OUT, out_name))
    print(out_name, img.size)


process("media-generation-painted-video-game-boss-sprite-0-a87cf60d-f780-4326-b712-3c455948e171.webp",
        "boss_veilmother_vortex.png", 640)
process("media-generation-painted-video-game-sprite-fron-0-7eb1a47a-e8a2-4b12-928d-993582614c13.webp",
        "veil_wreck_bell.png", 384)
process("media-generation-painted-video-game-sprite-fron-0-109df0b9-b40c-4c89-a322-278ce1b80497.webp",
        "veil_wreck_chapel.png", 384)
process("media-generation-painted-video-game-sprite-fron-0-17918f60-3f3e-4cd0-a55c-7829accf0f57.webp",
        "veil_wreck_hulls.png", 384)
process("media-generation-painted-video-game-ground-deca-0-04d82f50-ffe8-44d7-b916-043a3f312b85.webp",
        "boss_scorch.png", 256)
print("done")
