#!/usr/bin/env python3
"""Slice painted boss-attack sprites (Dec 26, 2026 flat-attack audit).

Christopher saw a flat image in a Baron attack. Audit found Baron's junk
plate/engine/container/shard, debris shield chunks, fuel pool, generic
boss plasma orbs and lightning were procedural polygons/discs/lines.
This sheet replaces those bodies with painted sprites matching Zone 1/2.
"""
import os

import numpy as np
from PIL import Image
from scipy import ndimage

PROJ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC = os.path.join(PROJ, "assets_src")
OUT = os.path.join(PROJ, "assets")
SHEET = "media-generation-create-a-3x3-painted-game-spri-0-56b6cd42-4e8c-4157-94a1-cef3583197ae.webp"
NAMES = [
    "boss_junk_plate", "boss_junk_engine", "boss_junk_container",
    "boss_junk_shard", "boss_plasma", "boss_lightning",
    "boss_fuel_pool", "boss_debris", "boss_chevron",
]


def black_key(cell):
    """Alpha from border-connected near-black only; painted dark detail
    enclosed by the object stays opaque. Softens the outer 3px."""
    rgb = np.asarray(cell.convert("RGB")).astype(np.float32)
    lum = rgb.max(axis=2)
    dark = lum < 34.0
    lab, _ = ndimage.label(dark)
    border = set(np.unique(np.concatenate([
        lab[0, :], lab[-1, :], lab[:, 0], lab[:, -1]])))
    border.discard(0)
    bg = np.isin(lab, list(border))
    alpha = np.where(bg, 0.0, 255.0)
    # Feather only into the background so glow edges do not halo.
    dist = ndimage.distance_transform_edt(~bg)
    alpha *= np.clip(dist / 3.0, 0.0, 1.0)
    # Very faint painted glow touching black: fade by luminance there.
    glow_edge = (~bg) & (dist < 8.0) & (lum < 90.0)
    alpha = np.where(glow_edge, np.minimum(alpha, lum * 2.6), alpha)
    return np.dstack([rgb, alpha]).astype(np.uint8)


def main():
    im = Image.open(os.path.join(SRC, SHEET))
    cw, ch = im.width // 3, im.height // 3
    for i, name in enumerate(NAMES):
        cx, cy = i % 3, i // 3
        cell = im.crop((cx * cw, cy * ch, (cx + 1) * cw, (cy + 1) * ch))
        arr = black_key(cell)
        # Remove detached specks far smaller than the main object, while
        # keeping lightning branches / flame embers that are substantial.
        lab, n = ndimage.label(arr[..., 3] > 40)
        if n:
            sizes = ndimage.sum(arr[..., 3] > 40, lab, range(1, n + 1))
            biggest = sizes.max()
            for j in range(1, n + 1):
                if sizes[j - 1] < biggest * 0.012:
                    arr[lab == j, 3] = 0
        crop = Image.fromarray(arr, "RGBA")
        bbox = crop.getbbox()
        assert bbox, name
        crop = crop.crop(bbox)
        side = max(crop.size)
        sq = Image.new("RGBA", (side, side), (0, 0, 0, 0))
        sq.paste(crop, ((side - crop.width) // 2, (side - crop.height) // 2))
        sq = sq.resize((384, 384), Image.LANCZOS)
        path = os.path.join(OUT, name + ".png")
        sq.save(path, optimize=True)
        print(name, crop.size, "->", sq.size, os.path.getsize(path))


if __name__ == "__main__":
    main()
