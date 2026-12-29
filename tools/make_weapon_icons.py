#!/usr/bin/env python3
"""Key the generated Parasite / Scattergun icon emblems off magenta and
fit them onto 256x256 transparent canvases, matching the shipped icon
set's footprint (~256px, transparent corners).

Keying is FLOOD-FILL based (Dec 29, 2026): only magenta connected to
the image border is background. The plain chroma keyer eats dark
subjects with magenta rim light (the Scattergun's steel body went
translucent); interior magenta-lit pixels belong to the subject.
Edge pixels still get the standard despill."""
import os, sys
import numpy as np
from PIL import Image
from scipy import ndimage

JOBS = [
    ("/home/hatch/workspace/imagine_media/media-generation-hand-painted-video-game-weapon-0-c6c336e9-d4b0-42f8-98b2-16a196a4f44f.webp", "icon_parasite"),
    ("/home/hatch/workspace/imagine_media/media-generation-hand-painted-video-game-weapon-0-59e81492-40fc-44c2-b2db-78c69bffaca9.webp", "icon_scattergun"),
]
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets")


def flood_key(im):
    a = np.asarray(im.convert("RGB")).astype(np.float32)
    r, g, b = a[..., 0], a[..., 1], a[..., 2]
    m = np.minimum(r, b) - g  # magenta-ness
    cand = m > 30.0
    lab, _n = ndimage.label(cand)
    border = set(np.unique(np.concatenate([lab[0, :], lab[-1, :], lab[:, 0], lab[:, -1]]))) - {0}
    bg = np.isin(lab, list(border))
    # Border-connected background goes transparent fast (the generated
    # backdrop vignettes to dark purple in the corners, m only ~50).
    alpha = np.where(bg, np.clip(1.0 - (m - 8.0) / 36.0, 0.0, 1.0), 1.0)
    # Enclosed background pockets the flood cannot reach (the notch
    # between barrel and grip): DARK magenta is never subject — bright
    # pink rim highlights on a body are luminous, backdrop pockets are
    # not (the generated backdrop vignettes dark in enclosed gaps too).
    lum = 0.299 * r + 0.587 * g + 0.114 * b
    pocket = (~bg) & (m > 45.0) & (lum < 110.0)
    alpha = np.where(pocket, alpha * np.clip(1.0 - (m - 45.0) / 45.0, 0.0, 1.0), alpha)
    # despill everywhere magenta fringe remains
    spill = np.clip((m - 20.0) / 160.0, 0.0, 1.0)
    cap = g + 60.0
    r = np.where(r > cap, r + (cap - r) * spill, r)
    b = np.where(b > cap, b + (cap - b) * spill, b)
    return Image.fromarray(np.dstack([r, g, b, alpha * 255.0]).astype(np.uint8), "RGBA")


for src, name in JOBS:
    rgba = flood_key(Image.open(src))
    bbox = rgba.split()[3].getbbox()
    crop = rgba.crop(bbox)
    scale = min(248 / crop.width, 248 / crop.height)
    crop = crop.resize((max(1, round(crop.width * scale)), max(1, round(crop.height * scale))), Image.LANCZOS)
    canvas = Image.new("RGBA", (256, 256), (0, 0, 0, 0))
    canvas.alpha_composite(crop, ((256 - crop.width) // 2, (256 - crop.height) // 2))
    path = os.path.join(OUT, name + ".png")
    canvas.save(path)
    print(name, canvas.size, "->", path)
