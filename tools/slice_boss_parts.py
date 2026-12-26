#!/usr/bin/env python3
"""Slice articulated boss part sheets (Dec 26, 2026 redesign):
Daidara body/arm/plate/crown, Raiju torso/head/leg/tail."""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from slice_boss_attack_sprites import black_key
from PIL import Image
import numpy as np
from scipy import ndimage

PROJ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SHEETS = [
    ("media-generation-painted-space-anime-video-game-0-30ccb6ab-993a-4af6-a70f-ec9dd9739c13.webp",
     ["daidara_body", "daidara_arm", "daidara_plate", "daidara_crown"]),
    ("media-generation-painted-space-anime-video-game-0-1fc2ff52-d68d-48c0-a395-ec7fe13460ef.webp",
     ["raiju_torso", "raiju_head", "raiju_leg", "raiju_tail"]),
]
for src, names in SHEETS:
    im = Image.open(os.path.join(PROJ, "assets_src", src)).convert("RGB")
    cw, ch = im.width // 2, im.height // 2
    for i, name in enumerate(names):
        cx, cy = i % 2, i // 2
        cell = im.crop((cx * cw, cy * ch, (cx + 1) * cw, (cy + 1) * ch))
        arr = black_key(cell)
        lab, n = ndimage.label(arr[..., 3] > 40)
        if n:
            sizes = ndimage.sum(arr[..., 3] > 40, lab, range(1, n + 1))
            big = sizes.max()
            for j in range(1, n + 1):
                if sizes[j - 1] < big * 0.02:
                    arr[..., 3][lab == j] = 0
        out = Image.fromarray(arr)
        ys, xs = np.where(arr[..., 3] > 10)
        box = (max(0, xs.min() - 6), max(0, ys.min() - 6), min(arr.shape[1], xs.max() + 7), min(arr.shape[0], ys.max() + 7))
        out = out.crop(box)
        if max(out.size) > 640:
            r = 640 / max(out.size)
            out = out.resize((round(out.width * r), round(out.height * r)), Image.LANCZOS)
        out.save(os.path.join(PROJ, "assets", name + ".png"))
        print(name, out.size)
