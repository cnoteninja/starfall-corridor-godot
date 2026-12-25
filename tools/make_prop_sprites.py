#!/usr/bin/env python3
"""Painted scenery props, composited from existing painted artwork
(Dec 24, 2026: "This is still flat in both levels"). Dimmed by value
so scenery stays behind gameplay. Code flips/tints per hash for
variants; procedural drawing remains fallback.
"""
import os
import sys
import numpy as np
from PIL import Image, ImageEnhance

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from make_reactor_sprites import load, fit, paste, outline, hue_shift, A


def dim(im, f=0.74, sat=0.82):
    rgb = im.convert("RGB")
    rgb = ImageEnhance.Brightness(rgb).enhance(f)
    rgb = ImageEnhance.Color(rgb).enhance(sat)
    out = rgb.convert("RGBA")
    out.putalpha(im.split()[3])
    return out


def save(c, name, max_h=560):
    c = outline(c, 4)
    c = c.crop(c.getbbox())
    if c.height > max_h:
        c = fit(c, h=max_h)
    c.save(os.path.join(A, name + ".png"), optimize=True)
    print(name, c.size, os.path.getsize(os.path.join(A, name + ".png")))


def canvas():
    return Image.new("RGBA", (720, 720), (0, 0, 0, 0))


# Zone 1 mining rig: asteroid + gate platform + tank + drill arm
c = canvas()
paste(c, fit(load("asteroid1"), w=560), 360, 430)
paste(c, fit(load("z2_tank"), w=300), 215, 250)
paste(c, fit(load("gate"), w=430), 375, 330)
paste(c, fit(load("z2_weldarm"), w=250).rotate(35, expand=True, resample=Image.BICUBIC), 545, 300)
save(dim(c), "prop_rig")

# Zone 1 warning buoy: painted mine body + tank base + pod beacon
c = canvas()
paste(c, fit(load("z2_fuelpod"), h=330), 360, 470)
paste(c, fit(load("mine"), w=380), 360, 285)
paste(c, fit(load("z2_pod"), w=170), 360, 120)
save(dim(c), "prop_buoy")

# Zone 1 crystal rock: asteroid + embedded fragment crystals
c = canvas()
paste(c, fit(load("asteroid2"), w=540), 360, 400)
frag = fit(load("fragment"), w=250)
paste(c, frag, 300, 300)
paste(c, fit(load("fragment"), w=150).rotate(40, expand=True, resample=Image.BICUBIC), 480, 430)
save(dim(c, 0.8), "prop_crystal")

# Zone 2 deck wreck: wreck hull + tank + crane magnet
c = canvas()
paste(c, fit(load("wreck"), w=640).rotate(-8, expand=True, resample=Image.BICUBIC), 360, 400)
paste(c, fit(load("z2_tank"), w=280), 250, 255)
paste(c, fit(load("z2_cranehead"), w=210).rotate(15, expand=True, resample=Image.BICUBIC), 540, 240)
save(dim(c), "prop_deck")

# Zone 2 container stack: painted tanks/fuelpods stacked
c = canvas()
paste(c, fit(load("z2_tank"), w=430), 330, 500)
paste(c, fit(load("z2_tank"), w=400).transpose(Image.FLIP_LEFT_RIGHT), 390, 345)
paste(c, fit(load("z2_fuelpod"), h=300), 545, 330)
paste(c, fit(load("z2_fuelpod"), h=260), 180, 360)
save(dim(c), "prop_containers")

# Zone 2 frozen shuttle: scavenger hull, frost tint, tilted
sh = load("ship_scavenger_ship")
sh = hue_shift(sh, lambda h, s, v: (np.where((h > 0.15) & (h < 0.45), 0.52, h), s * 0.55, np.clip(v * 1.12 + 0.08, 0, 1)))
c = canvas()
paste(c, fit(sh, h=560).rotate(24, expand=True, resample=Image.BICUBIC), 360, 360)
paste(c, fit(load("asteroid3"), w=220), 545, 520)
save(dim(c, 0.82), "prop_shuttle")

# Derelict margin hull: wreck + core pod, broken
c = canvas()
paste(c, fit(load("wreck"), w=620).rotate(12, expand=True, resample=Image.BICUBIC), 350, 380)
paste(c, fit(load("z2_pod"), w=230), 520, 250)
paste(c, fit(load("z2_weldarm"), w=220).rotate(-30, expand=True, resample=Image.BICUBIC), 190, 500)
save(dim(c, 0.7), "prop_derelict")

# Rail sign plate backing: gate chunk cropped as painted plate
gate = load("gate")
w, h = gate.size
plate = gate.crop((int(w * 0.06), int(h * 0.1), int(w * 0.94), int(h * 0.62)))
save(dim(plate, 0.85), "prop_sign", max_h=300)
