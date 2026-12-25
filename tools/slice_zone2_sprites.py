#!/usr/bin/env python3
"""Slice Zone 2 painted sprite sheets (magenta chroma) into assets/*.png.

Same pipeline as Zone 1: AI-painted sheet -> chroma-key alpha -> trim ->
assets/. Enemy sheet is a 3x3 grid; boss sheet is 1 hull + 4 parts.
"""
import numpy as np
from PIL import Image
from scipy import ndimage
import os

PROJ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC = os.path.join(PROJ, "assets_src")
OUT = os.path.join(PROJ, "assets")
ENEMY_SHEET = "media-generation-video-game-sprite-sheet-exactl-0-cad77829-b49f-4851-b7ae-8a415f0d28bc.webp"
BOSS_SHEET = "media-generation-video-game-boss-sprite-sheet-o-0-89984a29-db43-4c93-be61-9f8587f4c847.webp"
ENEMIES = ["z2_scrap", "z2_boarder", "z2_welder",
           "z2_sniper", "z2_tug", "z2_minelayer",
           "z2_magnet", "z2_fuelpod", "z2_scrapmine"]


def key_alpha(im):
    """Magenta chroma key with soft edge + despill. Returns RGBA array."""
    a = np.asarray(im.convert("RGB")).astype(np.float32)
    r, g, b = a[..., 0], a[..., 1], a[..., 2]
    # magenta-ness: min(r,b) far above g
    m = np.minimum(r, b) - g
    alpha = np.clip(1.0 - (m - 40.0) / 120.0, 0.0, 1.0)
    # despill: pull r/b down toward g where magenta fringe remains
    spill = np.clip((m - 20.0) / 160.0, 0.0, 1.0)
    cap = g + 60.0
    r = np.where(r > cap, r + (cap - r) * spill, r)
    b = np.where(b > cap, b + (cap - b) * spill, b)
    out = np.dstack([r, g, b, alpha * 255.0]).astype(np.uint8)
    return out


def components(rgba, min_area=4000):
    mask = rgba[..., 3] > 40
    lab, n = ndimage.label(mask)
    boxes = []
    for i in range(1, n + 1):
        ys, xs = np.where(lab == i)
        if len(xs) < min_area:
            continue
        boxes.append((xs.min(), ys.min(), xs.max() + 1, ys.max() + 1, len(xs), i))
    return lab, boxes


def extract(rgba, lab, box, pad=6, max_h=384):
    x0, y0, x1, y1, _, idx = box
    x0, y0 = max(0, x0 - pad), max(0, y0 - pad)
    x1, y1 = min(rgba.shape[1], x1 + pad), min(rgba.shape[0], y1 + pad)
    crop = rgba[y0:y1, x0:x1].copy()
    keep = lab[y0:y1, x0:x1] == idx
    crop[..., 3] = np.where(keep, crop[..., 3], 0)
    im = Image.fromarray(crop, "RGBA")
    bbox = im.getbbox()
    if bbox:
        im = im.crop(bbox)
    if im.height > max_h:
        w = round(im.width * max_h / im.height)
        im = im.resize((w, max_h), Image.LANCZOS)
    return im


def save(im, name):
    path = os.path.join(OUT, name + ".png")
    im.save(path, optimize=True)
    print(name, im.size, os.path.getsize(path))


def main():
    # --- enemies: 3x3 grid, sort components into reading order ---
    im = Image.open(os.path.join(SRC, ENEMY_SHEET))
    rgba = key_alpha(im)
    lab, boxes = components(rgba)
    assert len(boxes) == 9, f"enemy components: {len(boxes)}"
    rows = sorted(boxes, key=lambda bx: (bx[1] + bx[3]) / 2)
    ordered = []
    for r_i in range(3):
        row = sorted(rows[r_i * 3:(r_i + 1) * 3], key=lambda bx: (bx[0] + bx[2]) / 2)
        ordered.extend(row)
    for name, box in zip(ENEMIES, ordered):
        save(extract(rgba, lab, box), name)

    # --- boss: big hull top, 4 parts bottom row ---
    im = Image.open(os.path.join(SRC, BOSS_SHEET))
    rgba = key_alpha(im)
    lab, boxes = components(rgba, min_area=8000)
    assert len(boxes) == 5, f"boss components: {len(boxes)}"
    hull = max(boxes, key=lambda bx: bx[4])
    parts = sorted([b for b in boxes if b is not hull],
                   key=lambda bx: (bx[0] + bx[2]) / 2)
    save(extract(rgba, lab, hull, max_h=640), "z2_baron")
    for name, box in zip(["z2_pod", "z2_cranehead", "z2_weldarm", "z2_tank"], parts):
        save(extract(rgba, lab, box, max_h=320), name)


def main_all():
    """Full-game painted art (Dec 24 art SOP): Z2 enemies/boss, ships,
    upgrade icons, zone medallions, pickups/emblems, menu key art."""
    main()
    slice_grid("media-generation-video-game-sprite-sheet-exactl-0-7e4b4d62-5c67-4862-9c1c-59b5c1f3416b.webp",
        ["ship_lancer", "ship_bastion", "ship_wraith", "ship_carrier",
         "ship_pyre", "ship_scavenger_ship", "ship_glasswing", "ship_standard07"], 4, 2)
    slice_grid("media-generation-video-game-weapon-icon-sprite-0-307f6d71-2f61-481e-a5e7-4d0f1b9541b0.webp",
        ["icon_" + n for n in ["ion", "railgun", "seeker", "tesla", "chain", "flak",
         "saw", "singmines", "hullborer", "blackhole", "subzero", "rapid", "split",
         "ricochet", "drone", "reactor", "crit", "scavenger", "detonator",
         "magnet", "dash", "repulser"]], 6, 4, max_h=256)
    slice_grid("media-generation-video-game-sprite-sheet-exactl-0-6b267272-f0e8-453e-bec8-06138e9179b1.webp",
        ["zone%d" % i for i in range(8)], 4, 2)
    slice_grid("media-generation-video-game-sprite-sheet-exactl-0-05080b7d-a716-444b-a260-13b727eb5588.webp",
        ["pickup_shard", "pickup_medkit", "pickup_reactor", "fragment",
         "emblem_agency", "emblem_trails", "emblem_weapons",
         "emblem_accessories", "emblem_protocols"], 3, 3, max_h=256)
    ka = Image.open(os.path.join(SRC,
        "media-generation-wide-cinematic-painted-key-art-0-a3170e34-d56d-4161-bdab-2421a0e065cf.webp")).convert("RGB")
    ka.resize((1280, 720), Image.LANCZOS).save(os.path.join(OUT, "menu_keyart.jpg"), quality=88)
    print("menu_keyart.jpg")


if __name__ == "__main__":
    main_all()


def slice_grid(sheet, names, cols, rows, max_h=384):
    im = Image.open(os.path.join(SRC, sheet))
    rgba = key_alpha(im)
    W, H = im.size
    for i, name in enumerate(names):
        cx, cy = i % cols, i // cols
        x0, x1 = cx * W // cols, (cx + 1) * W // cols
        y0, y1 = cy * H // rows, (cy + 1) * H // rows
        crop = Image.fromarray(rgba[y0:y1, x0:x1], "RGBA")
        # drop tiny detached specks: keep largest component + near parts
        a = np.asarray(crop)
        lab, boxes = components(a, min_area=300)
        if boxes:
            big = max(boxes, key=lambda b: b[4])
            keep_ids = {b[5] for b in boxes if b[4] > big[4] * 0.02}
            mask = np.isin(lab, list(keep_ids))
            a = a.copy(); a[..., 3] = np.where(mask, a[..., 3], 0)
            crop = Image.fromarray(a, "RGBA")
        bbox = crop.getbbox()
        if bbox:
            crop = crop.crop(bbox)
        if crop.height > max_h:
            crop = crop.resize((round(crop.width * max_h / crop.height), max_h), Image.LANCZOS)
        save(crop, name)
