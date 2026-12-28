#!/usr/bin/env python3
"""Slice the four Soul Steal Ascension icons (Dec 27, 2026).

Sources are the painted magenta-background generations in assets_src/;
outputs are 256px-tall RGBA icons in assets/ using the shared
key/crop/finish helpers from slice_zone3_sprites (same pipeline as
slice_soul_sprites.py).
"""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from slice_zone3_sprites import key_alpha, largest_component_crop, finish  # noqa: E402
from PIL import Image  # noqa: E402

ROOT = Path(__file__).resolve().parent.parent
SRC = ROOT / "assets_src"

JOBS = {
    "icon_hollowhive": "media-generation-video-game-upgrade-icon-on-a-s-0-8f8bf795-c107-4060-a4b0-8f7e49b9ccf8.webp",
    "icon_suneater": "media-generation-video-game-upgrade-icon-on-a-s-0-4aadf794-3d33-4120-81d4-1f98a1e18daa.webp",
    "icon_lightsiphon": "media-generation-video-game-upgrade-icon-on-a-s-0-fac22dcb-be60-470e-aa7c-a880d6b6cf97.webp",
    "icon_coldlight": "media-generation-video-game-upgrade-icon-on-a-s-0-f85e3190-4be9-4a60-952a-274c01a9c0fc.webp",
}

for name, src_name in JOBS.items():
    im = Image.open(SRC / src_name)
    im = key_alpha(im)
    im = largest_component_crop(im)
    finish(im, name, 256)
    print("sliced", name)
