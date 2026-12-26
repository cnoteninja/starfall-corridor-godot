#!/usr/bin/env python3
"""Slice the 8 magic-type great shards (Dec 25, Christopher).

Each shard redesigned around its type of magic: Stoneheart earth,
Keelstar lightning/storm, Veilfire water/mist/tide, Pale Crown ice,
Forgeheart fire, Gilded Seed time, Widow's Eye death/void,
First Light light. (Metal/arcane/forge/gold replaced same day.) One painted 4x2
magenta sheet; stricter key than slice_zone2 so violet arcane art
is not eaten (background magenta is far more saturated than art).
"""
import os

import numpy as np
from PIL import Image
from scipy import ndimage

PROJ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC = os.path.join(PROJ, "assets_src")
OUT = os.path.join(PROJ, "assets")
SHEET = ("media-generation-video-game-painted-sprite-asse-0-"
         "821381fc-8a24-4ae8-8bdb-5d9b695e35d9.webp")
NAMES = ["fragment_emberheart", "fragment_keelstar",
         "fragment_veilfire", "fragment_palecrown",
         "fragment_forgeheart", "fragment_gildedseed",
         "fragment_widowseye", "fragment_firstlight"]


def key_alpha(im):
    a = np.asarray(im.convert("RGB")).astype(np.float32)
    r, g, b = a[..., 0], a[..., 1], a[..., 2]
    m = np.minimum(r, b) - g  # magenta-ness; bg ~255, violet art <130
    alpha = np.clip(1.0 - (m - 75.0) / 85.0, 0.0, 1.0)
    spill = np.clip((m - 45.0) / 110.0, 0.0, 1.0)
    cap = g + 75.0
    r = np.where(r > cap, r + (cap - r) * spill, r)
    b = np.where(b > cap, b + (cap - b) * spill, b)
    # Baked magenta glow (r and b both high and close) -> warm it and
    # fade it; true violet/blue art has b far above r and survives.
    pink = (np.clip((m - 55.0) / 95.0, 0.0, 1.0)
            * np.clip(1.0 - np.abs(r - b) / 130.0, 0.0, 1.0))
    b = b + (g + 35.0 - b) * pink * 0.92
    g = g + (r * 0.74 - g) * pink * 0.85
    alpha = alpha * (1.0 - pink * 0.38)
    return np.dstack([r, g, b, alpha * 255.0]).astype(np.uint8)


def main():
    im = Image.open(os.path.join(SRC, SHEET))
    assert im.size == (2048, 1024), im.size
    full = Image.fromarray(key_alpha(im), "RGBA")
    for i, name in enumerate(NAMES):
        cx, cy = i % 4, i // 4
        crop = full.crop((cx * 512, cy * 512, (cx + 1) * 512,
                          (cy + 1) * 512))
        arr = np.asarray(crop).copy()
        lab, n = ndimage.label(arr[..., 3] > 40)
        for j in range(1, n + 1):
            if (lab == j).sum() < 300:
                arr[lab == j, 3] = 0
        if name == "fragment_firstlight":
            # Baked pale-pink halo in the source -> warm gold light.
            warm = (arr[..., 3] > 0) & (arr[..., 0] > 115) & (arr[..., 2] > arr[..., 0] - 55)
            arr[..., 2] = np.where(warm, (arr[..., 2] * 0.80).astype(np.uint8), arr[..., 2])
            arr[..., 1] = np.where(warm, np.minimum(255, arr[..., 1] * 1.02).astype(np.uint8), arr[..., 1])
        crop = Image.fromarray(arr, "RGBA")
        bbox = crop.getbbox()
        assert bbox, name
        crop = crop.crop(bbox)
        side = max(crop.size)
        sq = Image.new("RGBA", (side, side), (0, 0, 0, 0))
        sq.paste(crop, ((side - crop.width) // 2,
                        (side - crop.height) // 2))
        sq = sq.resize((384, 384), Image.LANCZOS)
        sq.save(os.path.join(OUT, name + ".png"), optimize=True)
        print(name, crop.size, "->", sq.size)
    # Second sheet (2x2): lightning, dream, earth, nature overrides.
    sheet2 = ("media-generation-video-game-painted-sprite-asse-0-"
              "ff86a230-61d3-47d2-80f1-e20df7fa0b14.webp")
    im2 = Image.open(os.path.join(SRC, sheet2))
    assert im2.size == (1536, 1536), im2.size
    full2 = Image.fromarray(key_alpha(im2), "RGBA")
    for i, name in enumerate(["fragment_keelstar", "fragment_veilfire",
                              "fragment_forgeheart",
                              "fragment_gildedseed"]):
        cx, cy = i % 2, i // 2
        crop = full2.crop((cx * 768, cy * 768, (cx + 1) * 768,
                           (cy + 1) * 768))
        arr = np.asarray(crop).copy()
        lab, n = ndimage.label(arr[..., 3] > 40)
        for j in range(1, n + 1):
            if (lab == j).sum() < 300:
                arr[lab == j, 3] = 0
        crop = Image.fromarray(arr, "RGBA").crop(
            Image.fromarray(arr, "RGBA").getbbox())
        side = max(crop.size)
        sq = Image.new("RGBA", (side, side), (0, 0, 0, 0))
        sq.paste(crop, ((side - crop.width) // 2,
                        (side - crop.height) // 2))
        sq.resize((384, 384), Image.LANCZOS).save(
            os.path.join(OUT, name + ".png"), optimize=True)
        print(name, "override", crop.size)
    # Single-shard overrides: water, time, light (final magic list:
    # fire, lightning, water, ice, earth, time, death, light).
    singles = [
        ("fragment_veilfire",
         "media-generation-video-game-painted-sprite-exac-0-"
         "b9098df8-c371-4f49-8759-c9e11865d628.webp"),
        ("fragment_gildedseed",
         "media-generation-video-game-painted-sprite-exac-0-"
         "10b5d1e2-417b-49a1-979d-0cb24dbf9144.webp"),
        ("fragment_firstlight",
         "media-generation-video-game-painted-sprite-exac-0-"
         "d2958415-e31f-42d7-8894-586ed320ea55.webp"),
    ]
    for name, sheet in singles:
        im3 = Image.open(os.path.join(SRC, sheet))
        arr = key_alpha(im3)
        lab, n = ndimage.label(arr[..., 3] > 40)
        for j in range(1, n + 1):
            if (lab == j).sum() < 300:
                arr[lab == j, 3] = 0
        if name == "fragment_gildedseed":
            warm = (arr[..., 3] > 0) & (arr[..., 0] > 115) & (arr[..., 2] > arr[..., 0] - 55)
            arr[..., 2] = np.where(warm, (arr[..., 2] * 0.72).astype(np.uint8), arr[..., 2])
        crop = Image.fromarray(arr, "RGBA")
        crop = crop.crop(crop.getbbox())
        side = max(crop.size)
        sq = Image.new("RGBA", (side, side), (0, 0, 0, 0))
        sq.paste(crop, ((side - crop.width) // 2,
                        (side - crop.height) // 2))
        sq.resize((384, 384), Image.LANCZOS).save(
            os.path.join(OUT, name + ".png"), optimize=True)
        print(name, "single override", crop.size)
    # Boss remap (Dec 25): Boulder King = earth, Forge Tyrant = fire.
    # Earth design was sliced as forgeheart, fire as emberheart: swap
    # contents, Zone 1 shard renamed Stoneheart.
    import shutil
    tmp = os.path.join(OUT, "_swap_tmp.png")
    shutil.copy(os.path.join(OUT, "fragment_emberheart.png"), tmp)
    shutil.copy(os.path.join(OUT, "fragment_forgeheart.png"),
                os.path.join(OUT, "fragment_stoneheart.png"))
    shutil.copy(tmp, os.path.join(OUT, "fragment_forgeheart.png"))
    os.remove(tmp)
    old_ember = os.path.join(OUT, "fragment_emberheart.png")
    if os.path.exists(old_ember):
        os.remove(old_ember)
    print("stoneheart=earth forgeheart=fire")
    # Generic fragment sprite (ascend/surge icons) = Emberheart now,
    # no more generic rock anywhere.
    Image.open(os.path.join(OUT, "fragment_stoneheart.png")).save(
        os.path.join(OUT, "fragment.png"), optimize=True)
    print("fragment = stoneheart")


if __name__ == "__main__":
    main()
