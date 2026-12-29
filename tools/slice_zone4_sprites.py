#!/usr/bin/env python3
"""Slice Zone 4 (ICE RING) painted sprites (magenta chroma).

Same pipeline as Zones 1-3 (slice_zone3_sprites.py): AI-painted sheet ->
chroma-key alpha -> largest-component trim -> assets/. Two 3x3 sheets
(row-major names below), singles trimmed to content, plus the painted
backdrop (no magenta) converted to assets/ice_ring.jpg, and contact /
silhouette sheets in trailer/.
"""
import numpy as np
from PIL import Image
from scipy import ndimage
import os

PROJ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC = os.path.join(PROJ, "assets_src")
OUT = os.path.join(PROJ, "assets")
TRAILER = os.path.join(PROJ, "trailer")

SHEET_A = "media-generation-create-a-clean-3-column-by-3-r-0-aaf18203-a9ab-4ba8-b71c-4122589ed1f7.webp"
GRID_A = ["z4_skater", "z4_lancer", "z4_floebreaker",
          "z4_wisp", "z4_calfberg", "z4_berglet",
          "z4_bearer", "z4_bearer_center", "z4_floe"]

SHEET_B = "media-generation-create-a-clean-3-column-by-3-r-0-4b5406e5-142d-4a92-8a28-4dbe973a7c11.webp"
GRID_B = ["admiral_icicle", "admiral_crownshard", "admiral_bladearc",
          "admiral_star", "z4_geyser_flame", "z4_standard",
          "z4prop_crystal", "z4prop_floe", "z4prop_spire"]

# (source file, output name, max height, max width or None)
SINGLES = [
    ("media-generation-single-top-down-painted-video-0-2a394902-f388-48e3-bf1c-19c8e8b27e55.webp", "z4_colourguard", 512, None),
    ("media-generation-single-top-down-painted-video-0-87565159-7727-4a36-b168-e8ee7a79a744.webp", "z4_floemother", 512, None),
    ("media-generation-single-top-down-painted-video-0-06223b4d-3896-4a4d-983d-94c8902e857c.webp", "admiral_platform", 384, None),
    ("media-generation-single-painted-video-game-spri-0-c33a276c-bead-4e78-9a38-a82dadcd96c2.webp", "admiral_squall", 512, 768),
    ("media-generation-use-the-first-image-as-the-cha-0-0cf53149-410a-414b-8c95-6d186a555031.webp", "admiral_body", 640, None),
    ("media-generation-use-the-first-image-as-the-des-0-12a3833f-ec10-4423-a027-74fb9ad95afd.webp", "admiral_arm", 512, None),
    ("media-generation-single-painted-video-game-spri-0-8b9e319c-c018-4f89-a993-a9e97ae5e867.webp", "admiral_halo", 512, None),
    ("media-generation-single-front-view-painted-vide-0-f7c299eb-e174-4de0-b79d-7d2f996c7ab2.webp", "admiral_cloak", 512, None),
]

BACKDROP_SRC = "media-generation-full-painted-landscape-video-g-0-16a49d69-bd93-4377-91d3-9d861d63b1ae.webp"

ALL_NAMES = GRID_A + GRID_B + [s[1] for s in SINGLES]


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


def largest_component_crop(rgba, pad=6):
    mask = rgba[..., 3] > 40
    lab, n = ndimage.label(mask)
    if n == 0:
        return None
    sizes = ndimage.sum(mask, lab, range(1, n + 1))
    idx = int(np.argmax(sizes)) + 1
    ys, xs = np.where(lab == idx)
    x0, y0 = max(0, xs.min() - pad), max(0, ys.min() - pad)
    x1, y1 = min(rgba.shape[1], xs.max() + 1 + pad), min(rgba.shape[0], ys.max() + 1 + pad)
    crop = rgba[y0:y1, x0:x1].copy()
    keep = lab[y0:y1, x0:x1] == idx
    crop[..., 3] = np.where(keep, crop[..., 3], 0)
    im = Image.fromarray(crop, "RGBA")
    bbox = im.getbbox()
    if bbox:
        im = im.crop(bbox)
    return im


def finish(im, name, max_h, max_w=None):
    scale = 1.0
    if im.height > max_h:
        scale = min(scale, max_h / im.height)
    if max_w and im.width > max_w:
        scale = min(scale, max_w / im.width)
    if scale < 1.0:
        im = im.resize((round(im.width * scale), round(im.height * scale)), Image.LANCZOS)
    path = os.path.join(OUT, name + ".png")
    im.save(path, optimize=True)
    print(name, im.size, os.path.getsize(path))


def slice_sheet(fname, names):
    sheet = Image.open(os.path.join(SRC, fname))
    W, H = sheet.size
    cw, ch = W // 3, H // 3
    for i, name in enumerate(names):
        cx, cy = (i % 3) * cw, (i // 3) * ch
        cell = sheet.crop((cx, cy, cx + cw, cy + ch))
        rgba = key_alpha(cell)
        im = largest_component_crop(rgba)
        if im is None:
            print("FAIL", name)
            continue
        finish(im, name, 384)


def make_contact():
    os.makedirs(TRAILER, exist_ok=True)
    cols, cell, pad = 5, 260, 24
    rows = (len(ALL_NAMES) + cols - 1) // cols
    W = cols * cell + (cols + 1) * pad
    H = rows * cell + (rows + 1) * pad
    contact = Image.new("RGB", (W, H), (10, 16, 38))  # dark navy
    sil = Image.new("RGB", (W, H), (255, 255, 255))
    for i, name in enumerate(ALL_NAMES):
        p = os.path.join(OUT, name + ".png")
        if not os.path.exists(p):
            print("contact missing", name)
            continue
        im = Image.open(p).convert("RGBA")
        im.thumbnail((cell, cell), Image.LANCZOS)
        x = pad + (i % cols) * (cell + pad) + (cell - im.width) // 2
        y = pad + (i // cols) * (cell + pad) + (cell - im.height) // 2
        contact.paste(im, (x, y), im)
        # silhouette: solid black where alpha > 40
        a = np.asarray(im)[..., 3] > 40
        black = Image.new("RGBA", im.size, (0, 0, 0, 255))
        black.putalpha(Image.fromarray((a * 255).astype(np.uint8)))
        sil.paste(black, (x, y), black)
    cp = os.path.join(TRAILER, "z4_contact.png")
    sp = os.path.join(TRAILER, "z4_silhouette.png")
    contact.save(cp, optimize=True)
    sil.save(sp, optimize=True)
    print("contact", cp, contact.size)
    print("silhouette", sp, sil.size)


def main():
    slice_sheet(SHEET_A, GRID_A)
    slice_sheet(SHEET_B, GRID_B)
    for fname, name, max_h, max_w in SINGLES:
        im0 = Image.open(os.path.join(SRC, fname))
        rgba = key_alpha(im0)
        im = largest_component_crop(rgba)
        if im is None:
            print("FAIL", name)
            continue
        finish(im, name, max_h, max_w)
    # Backdrop: no magenta keying, straight convert + resize
    bd = Image.open(os.path.join(SRC, BACKDROP_SRC)).convert("RGB")
    bd = bd.resize((1600, 896), Image.LANCZOS)
    bp = os.path.join(OUT, "ice_ring.jpg")
    bd.save(bp, quality=88, optimize=True)
    print("ice_ring.jpg", bd.size, os.path.getsize(bp))
    make_contact()


if __name__ == "__main__":
    main()
