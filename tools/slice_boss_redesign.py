#!/usr/bin/env python3
"""Slice Daidara + Raiju-9 boss sprites (Dec 26, 2026 redesign).
Reuses black_key from the boss-attack slice tool: alpha from
border-connected near-black only, painted dark detail stays opaque."""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from slice_boss_attack_sprites import black_key
from PIL import Image
import numpy as np
from scipy import ndimage

PROJ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
JOBS = [
    ("media-generation-painted-space-anime-video-game-0-340c6a92-4617-43c0-8da3-57ce4b11713f.webp", "boss_daidara"),
    ("media-generation-painted-space-anime-video-game-0-85e4c047-b9e1-4b2a-afe1-725d22d63d10.webp", "boss_raiju"),
]
for src, name in JOBS:
    im = Image.open(os.path.join(PROJ, "assets_src", src)).convert("RGB")
    arr = black_key(im)
    # drop detached specks much smaller than main body
    lab, n = ndimage.label(arr[..., 3] > 40)
    if n:
        sizes = ndimage.sum(arr[..., 3] > 40, lab, range(1, n + 1))
        big = sizes.max()
        for j in range(1, n + 1):
            if sizes[j - 1] < big * 0.01:
                arr[..., 3][lab == j] = 0
    out = Image.fromarray(arr)
    # trim to content bbox, pad 8px, downscale to 768 max
    ys, xs = np.where(arr[..., 3] > 10)
    box = (max(0, xs.min() - 8), max(0, ys.min() - 8), min(arr.shape[1], xs.max() + 9), min(arr.shape[0], ys.max() + 9))
    out = out.crop(box)
    if max(out.size) > 768:
        r = 768 / max(out.size)
        out = out.resize((round(out.width * r), round(out.height * r)), Image.LANCZOS)
    out.save(os.path.join(PROJ, "assets", name + ".png"))
    print(name, out.size)
