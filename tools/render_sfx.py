#!/usr/bin/env python3
"""Starfall Corridor SFX renderer (OGG one-shots; ion loop stays WAV) — same bar as the music.

Layered synthesis (transient + body + tail), round-robin variants for
repeated sounds, shared hall reverb so SFX sit in the same space as the
music. Writes stereo 16-bit WAVs to assets/sfx_*.wav. The game loads these
and falls back to its procedural bakes if a file is missing.

Usage: python3 tools/render_sfx.py
"""
import os
import subprocess
import sys

import numpy as np
from scipy import signal

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from render_music import (SR, saw, sine, noise, lp, hp, bp, env_adsr, tarr,
                          microfade, choir_note, brass_stab, piano_note,
                          string_note, write_wav)

rng = np.random.default_rng(777)


def buf(dur):
    return np.zeros((int(dur * SR), 2), dtype=np.float64)


def add(dst, start, sig, pan=0.0, gain=1.0):
    if sig.ndim == 1:
        l = np.sqrt(0.5 * (1.0 - pan))
        r = np.sqrt(0.5 * (1.0 + pan))
        sig = np.column_stack([sig * l, sig * r]) * gain
    else:
        sig = sig * gain
    si = int(start * SR)
    end = min(len(dst), si + len(sig))
    if end > si:
        dst[si:end] += sig[:end - si]


_ir = None


def hall(x, wet=0.22, decay=1.25):
    """Shared hall: same family as music reverb, non-circular tail."""
    global _ir
    if _ir is None:
        ir_len = int(decay * SR)
        t = np.arange(ir_len) / SR
        _ir = np.column_stack([
            lp(rng.standard_normal(ir_len), 3600) * np.exp(-t / 0.42),
            lp(rng.standard_normal(ir_len), 3200) * np.exp(-t / 0.48),
        ])
        _ir[:int(0.01 * SR)] *= np.linspace(0, 1, int(0.01 * SR))[:, None]
        _ir /= np.sqrt(np.mean(_ir ** 2))
    out = np.zeros((len(x) + len(_ir), 2))
    out[:len(x)] += x
    for ch in range(2):
        conv = signal.fftconvolve(x[:, ch], _ir[:, ch])
        conv = np.pad(conv, (0, max(0, len(out) - len(conv))))[:len(out)]
        out[:, ch] += conv * wet * 0.06
    return out


def finish(x, peak_target=0.8, wet=0.0, trim_db=-46.0, max_dur=None):
    if wet > 0:
        x = hall(x, wet=wet)
    # trim trailing near-silence
    mono = np.max(np.abs(x), axis=1)
    thresh = 10 ** (trim_db / 20)
    idx = np.where(mono > thresh)[0]
    if len(idx):
        x = x[:idx[-1] + int(0.03 * SR)]
    if max_dur:
        x = x[:int(max_dur * SR)]
    fade = min(len(x), int(0.035 * SR))
    if fade > 1:
        x = x.copy()
        x[-fade:] *= np.linspace(1.0, 0.0, fade)[:, None] ** 1.5
    peak = np.max(np.abs(x)) + 1e-9
    return x * (peak_target / peak)


def sweep_saw(f0, f1, dur, fc0=3200, fc1=700):
    t = tarr(dur)
    f = f0 * (f1 / f0) ** (t / dur)
    x = 2.0 * (np.cumsum(f) / SR - np.floor(np.cumsum(f) / SR + 0.5))
    bright = lp(x, fc0)
    dark = lp(x, fc1)
    blend = np.exp(-t / (dur * 0.45))
    return dark + (bright - dark) * blend


def boom(big=False, seed=0):
    dur = 1.25 if big else 0.8
    x = buf(dur)
    v = 1.0 if big else 0.78
    # crack transient
    add(x, 0, microfade(lp(hp(noise(0.06), 1400), 7000) * np.exp(-tarr(0.06) / 0.012), ms=3.5), gain=0.34 * v)
    # two swept-lowpass noise layers (chunky RTS body, no musical tone)
    for start, ldur, fc0, fc1, peak in (
            (0.0, dur, 1000 if big else 1250, 85, 0.95),
            (0.07, dur * 0.72, 620, 65, 0.6)):
        n = noise(ldur)
        bright = lp(n, fc0)
        dark = lp(n, fc1)
        blend = np.exp(-tarr(ldur) / (ldur * 0.4))
        layer = (dark + (bright - dark) * blend) * np.exp(-tarr(ldur) / (ldur * 0.34))
        add(x, start, microfade(layer), gain=peak * v)
    # sub thump + debris rattles in the tail
    add(x, 0, sine(125 if big else 145, 0.7, slide_to=31) * np.exp(-tarr(0.7) / 0.2), gain=0.62 * v)
    add(x, 0.04, sine(72, 0.55, slide_to=34) * np.exp(-tarr(0.55) / 0.22), gain=0.3 * v)
    for _ in range(14 if big else 8):
        at = float(rng.uniform(0.08, dur * 0.75))
        add(x, at, microfade(bp(noise(0.05), 700, 3400) * np.exp(-tarr(0.05) / 0.014)),
            pan=float(rng.uniform(-0.7, 0.7)), gain=float(rng.uniform(0.04, 0.13)) * v)
    return finish(np.tanh(x * 1.25), 0.92 if big else 0.85, wet=0.30 if big else 0.18, max_dur=1.55 if big else 1.1)


def shoot(variant=0, drone=False):
    dur = 0.2
    x = buf(dur)
    base = (1650 if drone else 1320) * (0.94 + 0.045 * variant)
    add(x, 0, microfade(hp(noise(0.03), 2200) * np.exp(-tarr(0.03) / 0.006)), gain=0.30)
    add(x, 0, sweep_saw(base, base * 0.27, 0.14, 3600, 800)
        * np.exp(-tarr(0.14) / 0.045), gain=0.34)
    add(x, 0, sine(base * 0.5, 0.1, slide_to=base * 0.16) * np.exp(-tarr(0.1) / 0.035), gain=0.30)
    add(x, 0.005, sweep_saw(base * 1.5, base * 0.42, 0.09, 5200, 1400)
        * np.exp(-tarr(0.09) / 0.03), pan=0.15, gain=0.14)
    return finish(x, 0.62, wet=0.05, max_dur=0.42)


def enemy_shot():
    x = buf(0.3)
    add(x, 0, sweep_saw(760, 235, 0.24, 1800, 500) * np.exp(-tarr(0.24) / 0.09), gain=0.4)
    add(x, 0, np.sign(sine(380, 0.2, slide_to=150)) * 0.12 * np.exp(-tarr(0.2) / 0.08), gain=0.5)
    add(x, 0, microfade(bp(noise(0.08), 500, 2400) * np.exp(-tarr(0.08) / 0.025)), gain=0.2)
    return finish(x, 0.58, wet=0.10, max_dur=0.7)


def zap(variant=0):
    dur = 0.2
    x = buf(dur)
    # arc crackle: random burst train
    for _ in range(9):
        at = float(rng.uniform(0, 0.11))
        add(x, at, microfade(hp(noise(0.025), 3200) * np.exp(-tarr(0.025) / 0.005)),
            pan=float(rng.uniform(-0.5, 0.5)), gain=float(rng.uniform(0.12, 0.3)))
    f0 = 2100 * (0.92 + 0.07 * variant)
    add(x, 0, sweep_saw(f0, 520, 0.13, 6000, 1600) * np.exp(-tarr(0.13) / 0.04), gain=0.22)
    add(x, 0.01, sine(f0 * 0.5, 0.1, slide_to=300) * np.exp(-tarr(0.1) / 0.035), gain=0.18)
    return finish(x, 0.66, wet=0.08, max_dur=0.45)


def ping(freq):
    # Shard pickup: soft low tick/thock. Was a 13-step crystalline bell
    # ladder (to 3322 Hz, long hall tail) that rang constantly when shards
    # vacuumed in after mass kills — removed Dec 23, 2026 at Christopher's
    # word. Short, dark, narrow pitch range, no reverb tail.
    dur = 0.12
    x = buf(dur)
    add(x, 0, sine(freq, 0.09, slide_to=freq * 0.72) * np.exp(-tarr(0.09) / 0.022), gain=0.5)
    add(x, 0, sine(freq * 0.5, 0.07, slide_to=freq * 0.38) * np.exp(-tarr(0.07) / 0.016), gain=0.28)
    add(x, 0, microfade(bp(noise(0.035), 500, 1800) * np.exp(-tarr(0.035) / 0.008)), gain=0.16)
    return finish(x, 0.38, wet=0.0, max_dur=0.14)


def enemy_hit(variant=0):
    x = buf(0.14)
    f = 330 * (0.93 + 0.06 * variant)
    add(x, 0, sine(f, 0.1, slide_to=f * 0.45) * np.exp(-tarr(0.1) / 0.03), gain=0.5)
    add(x, 0, microfade(bp(noise(0.05), 900, 4200) * np.exp(-tarr(0.05) / 0.012)), gain=0.32)
    add(x, 0, sine(2050 * (1 + 0.05 * variant), 0.06) * np.exp(-tarr(0.06) / 0.018), gain=0.10)
    return finish(x, 0.6, wet=0.04, max_dur=0.4)


def crit():
    # Low-mid crunch/thock. Was a 1568-4186 Hz piano arpeggio bell with a
    # hall tail that rang nonstop at high crit rates — Christopher Dec 23,
    # 2026: "the noise was coming from crits". Body 200-600 Hz, short,
    # no tail, still meatier/distinct from the normal enemy hit.
    x = buf(0.18)
    add(x, 0, sine(540, 0.11, slide_to=170) * np.exp(-tarr(0.11) / 0.032), gain=0.55)
    add(x, 0, sine(210, 0.14, slide_to=72) * np.exp(-tarr(0.14) / 0.045), gain=0.6)
    add(x, 0, microfade(bp(noise(0.07), 350, 1600) * np.exp(-tarr(0.07) / 0.016)), gain=0.42)
    add(x, 0.012, microfade(bp(noise(0.04), 800, 2400) * np.exp(-tarr(0.04) / 0.010)), gain=0.18)
    return finish(np.tanh(x * 1.4), 0.62, wet=0.0, max_dur=0.18)


def player_hit():
    x = buf(0.55)
    add(x, 0, sine(150, 0.4, slide_to=42) * np.exp(-tarr(0.4) / 0.13), gain=0.75)
    add(x, 0, sweep_saw(210, 58, 0.34, 1200, 300) * np.exp(-tarr(0.34) / 0.11), gain=0.4)
    add(x, 0, microfade(lp(noise(0.26), 900) * np.exp(-tarr(0.26) / 0.08)), gain=0.45)
    for at in (0.06, 0.22):  # alarm layer
        add(x, at, np.sign(sine(880, 0.11)) * 0.07 * env_adsr(0.11, 0.005, release=0.02), gain=0.7)
    return finish(np.tanh(x * 1.3), 0.88, wet=0.12, max_dur=0.85)


def shield():
    x = buf(0.8)
    for i, f in enumerate((659.25, 987.77, 1318.5, 1975.5)):
        add(x, i * 0.03, sine(f, 0.6) * np.exp(-tarr(0.6) / 0.2), pan=-0.3 + 0.2 * i, gain=0.16)
    add(x, 0, microfade(bp(noise(0.2), 2400, 7200) * np.exp(-tarr(0.2) / 0.06)), gain=0.14)
    add(x, 0.04, sweep_saw(1318, 2637, 0.4, 6000, 3000) * np.exp(-tarr(0.4) / 0.16), gain=0.07)
    return finish(x, 0.66, wet=0.24, max_dur=0.95)


def dash():
    dur = 0.45
    x = buf(dur)
    n = noise(dur)
    # bandpass sweep up then down (whoosh)
    lo = bp(n, 350, 1400)
    hi = bp(n, 1400, 5200)
    t = tarr(dur)
    blend = np.sin(np.pi * np.clip(t / dur, 0, 1)) ** 1.5
    sig = (lo * (1 - blend) + hi * blend) * blend
    add(x, 0, sig, gain=0.5)
    add(x, 0, sine(240, 0.3, slide_to=1240) * env_adsr(0.3, 0.05, decay_tau=0.12, sustain=0.3), gain=0.10)
    return finish(x, 0.66, wet=0.10, max_dur=0.75)


def warn(low=False):
    x = buf(1.7)
    f_hi, f_lo = (554, 415) if low else (740, 554)
    for c in range(3):
        for at, f, d in ((c * 0.46, f_hi, 0.30), (c * 0.46 + 0.32, f_lo, 0.14)):
            sig = np.sign(sine(f, d)) * 0.6 + saw(f, d) * 0.25 + sine(f * 2, d) * 0.15
            add(x, at, lp(sig, 2600) * env_adsr(d, 0.008, release=0.03), gain=0.20)
    return finish(x, 0.72, wet=0.20, max_dur=1.85)


def arp_chime(notes, step=0.08, gain=0.16, dur=1.0):
    x = buf(dur)
    for i, f in enumerate(notes):
        add(x, i * step, piano_note(f, 0.7, gain), pan=-0.35 + 0.7 * i / max(1, len(notes) - 1))
        add(x, i * step, string_note(f, 0.5, gain * 0.5, fc=2400), pan=0.3 - 0.6 * i / max(1, len(notes) - 1))
    return x


def upgrade():
    x = arp_chime([523.25, 659.25, 783.99, 1046.5], dur=1.0)
    add(x, 0, sine(261.63, 0.8) * np.exp(-tarr(0.8) / 0.3), gain=0.10)
    return finish(x, 0.68, wet=0.26, max_dur=1.35)


def ceremony(kind):
    dur = 2.2
    x = buf(dur)
    chord = [293.66, 349.23, 440.0, 587.33]
    if kind == "overclock":
        add(x, 0, sweep_saw(110, 880, 0.7, 900, 3600) * env_adsr(0.7, 0.05, decay_tau=0.4, sustain=0.5), gain=0.30)
        add(x, 0.55, sine(90, 0.9, slide_to=34) * np.exp(-tarr(0.9) / 0.28), gain=0.7)
        add(x, 0.55, microfade(lp(noise(0.7), 1600) * np.exp(-tarr(0.7) / 0.22)), gain=0.5)
        for i, f in enumerate(chord):
            add(x, 0.6 + i * 0.05, brass_stab([f * 2], 0.9, 0.10), pan=-0.3 + 0.2 * i)
    elif kind == "fusion":
        add(x, 0, sine(440, 0.8, slide_to=587.33) * env_adsr(0.8, 0.08, decay_tau=0.5, sustain=0.6), pan=-0.4, gain=0.18)
        add(x, 0, sine(880, 0.8, slide_to=587.33) * env_adsr(0.8, 0.08, decay_tau=0.5, sustain=0.6), pan=0.4, gain=0.18)
        add(x, 0.62, sine(73.42, 1.1, slide_to=36.7) * np.exp(-tarr(1.1) / 0.35), gain=0.6)
        for i, f in enumerate(chord):
            add(x, 0.65, choir_note(f, 1.4, 0.13), pan=-0.45 + 0.3 * i)
    else:  # ascension
        add(x, 0, sine(65.4, 1.4, slide_to=130.8) * env_adsr(1.4, 0.1, decay_tau=0.8, sustain=0.5), gain=0.35)
        for i, f in enumerate(chord):
            add(x, 0.05, choir_note(f, 1.8, 0.15), pan=-0.5 + 0.33 * i)
            add(x, 0.05, choir_note(f * 2, 1.8, 0.06), pan=0.5 - 0.33 * i)
        add(x, 0.1, brass_stab([f * 2 for f in chord], 1.1, 0.09))
    arp = arp_chime([587.33, 739.99, 880.0, 1174.7, 1479.98], step=0.07, gain=0.12, dur=dur)
    x[:len(arp)] += arp * (0.7 if kind != "overclock" else 0.4)
    return finish(x, 0.88, wet=0.34, max_dur=2.45)


def reactor_pickup():
    x = buf(1.1)
    add(x, 0, sweep_saw(220, 1760, 0.55, 1400, 5200) * env_adsr(0.55, 0.04, decay_tau=0.35, sustain=0.5), gain=0.16)
    for i, f in enumerate((293.66, 440.0, 587.33)):
        add(x, 0.4, choir_note(f, 0.65, 0.14), pan=-0.35 + 0.35 * i)
    add(x, 0.4, sine(73.42, 0.6, slide_to=146.83) * np.exp(-tarr(0.6) / 0.25), gain=0.3)
    return finish(x, 0.8, wet=0.3, max_dur=1.45)


def ui(kind):
    if kind == "hover":
        x = buf(0.09)
        add(x, 0, sine(1568, 0.07) * np.exp(-tarr(0.07) / 0.02), gain=0.16)
        add(x, 0, microfade(hp(noise(0.02), 5000) * np.exp(-tarr(0.02) / 0.005)), gain=0.05)
        return finish(x, 0.42, wet=0.05, max_dur=0.3)
    if kind == "reroll":
        x = buf(0.4)
        for i in range(5):
            add(x, i * 0.045, microfade(bp(noise(0.06), 1200, 5200) * np.exp(-tarr(0.06) / 0.018)),
                pan=-0.4 + 0.2 * i, gain=0.22)
        add(x, 0.24, piano_note(1046.5, 0.25, 0.14))
        return finish(x, 0.58, wet=0.12, max_dur=0.75)
    if kind == "banish":
        x = buf(0.45)
        add(x, 0, sweep_saw(880, 220, 0.3, 2600, 600) * np.exp(-tarr(0.3) / 0.1), gain=0.2)
        add(x, 0.05, microfade(lp(noise(0.3), 1100) * np.exp(-tarr(0.3) / 0.09)), gain=0.3)
        return finish(x, 0.6, wet=0.12, max_dur=0.8)
    if kind == "buy":
        x = arp_chime([987.77, 1318.5, 1975.5], step=0.06, gain=0.15, dur=0.8)
        add(x, 0, sine(493.88, 0.5) * np.exp(-tarr(0.5) / 0.2), gain=0.1)
        return finish(x, 0.62, wet=0.2, max_dur=1.0)
    # confirm / title
    x = arp_chime([587.33, 880.0], step=0.07, gain=0.16, dur=0.7)
    add(x, 0, sine(293.66, 0.55) * np.exp(-tarr(0.55) / 0.22), gain=0.12)
    return finish(x, 0.62, wet=0.2, max_dur=1.0)


def streak():
    # Low-mid rising thock sting (G3-B3-D4). Was a 523-1046 Hz chime
    # arpeggio + brass with a hall tail — Christopher Dec 23, 2026 flagged
    # kill-streak sound alongside crits. No bell partials, short, dry.
    x = buf(0.45)
    for i, f in enumerate((196.0, 246.94, 293.66)):
        at = i * 0.085
        add(x, at, sine(f * 1.6, 0.16, slide_to=f) * np.exp(-tarr(0.16) / 0.05), gain=0.5)
        add(x, at, sine(f * 0.5, 0.18, slide_to=f * 0.42) * np.exp(-tarr(0.18) / 0.06), gain=0.35)
        add(x, at, microfade(bp(noise(0.05), 300, 1400) * np.exp(-tarr(0.05) / 0.014)), gain=0.22)
    add(x, 0.17, sweep_saw(146.83, 146.83, 0.24, 900, 500) * np.exp(-tarr(0.24) / 0.09), gain=0.16)
    return finish(np.tanh(x * 1.3), 0.62, wet=0.0, max_dur=0.45)


def rail_charge():
    dur = 1.05
    x = buf(dur)
    t = tarr(dur)
    rise = (t / dur) ** 1.6
    add(x, 0, sweep_saw(160, 1980, dur, 1100, 5200) * (0.25 + 0.75 * rise), gain=0.20)
    add(x, 0, sine(80, dur, slide_to=990) * (0.3 + 0.7 * rise), gain=0.22)
    add(x, 0, sweep_saw(320, 3960, dur, 2400, 8000) * rise ** 2, pan=0.2, gain=0.08)
    # accelerating pulse ticks = rising tension
    at = 0.0
    gap = 0.16
    while at < dur - 0.03:
        add(x, at, sine(1568, 0.05) * np.exp(-tarr(0.05) / 0.014), gain=0.05 + 0.1 * at / dur)
        at += gap
        gap = max(gap * 0.82, 0.028)
    add(x, 0.3, microfade(hp(noise(0.7), 3000)) * np.linspace(0, 1, int(0.7 * SR)) ** 2, gain=0.05)
    return finish(x, 0.72, wet=0.14, max_dur=1.25)


def rail_fire():
    x = buf(1.3)
    add(x, 0, microfade(lp(hp(noise(0.09), 900), 7500) * np.exp(-tarr(0.09) / 0.02), ms=3.5), gain=0.45)
    add(x, 0, sweep_saw(2600, 110, 0.55, 7000, 500) * np.exp(-tarr(0.55) / 0.16), gain=0.34)
    add(x, 0, sine(120, 0.95, slide_to=30) * np.exp(-tarr(0.95) / 0.3), gain=0.8)
    add(x, 0.02, lp(noise(0.9), 900) * np.exp(-tarr(0.9) / 0.3), gain=0.55)
    add(x, 0.1, sine(3200, 0.5, slide_to=900) * np.exp(-tarr(0.5) / 0.18), pan=-0.3, gain=0.07)
    return finish(np.tanh(x * 1.3), 0.94, wet=0.3, max_dur=1.45)


def launch():
    dur = 0.55
    x = buf(dur)
    add(x, 0, microfade(bp(noise(0.12), 400, 1800) * np.exp(-tarr(0.12) / 0.04)), gain=0.4)
    n = noise(dur)
    lo = bp(n, 300, 1200)
    hi = bp(n, 1200, 4600)
    t = tarr(dur)
    blend = np.clip(t / dur, 0, 1) ** 1.3
    add(x, 0, (lo * (1 - blend) + hi * blend) * env_adsr(dur, 0.03, decay_tau=0.3, sustain=0.35), gain=0.42)
    add(x, 0, sine(180, 0.4, slide_to=720) * env_adsr(0.4, 0.02, decay_tau=0.2, sustain=0.3), gain=0.14)
    return finish(x, 0.7, wet=0.12, max_dur=0.9)


def nova():
    x = boom(False)
    y = buf(0.9)
    add(y, 0, x, gain=0.85)
    add(y, 0.02, sweep_saw(1500, 300, 0.4, 5200, 900) * np.exp(-tarr(0.4) / 0.13), gain=0.14)
    return finish(y, 0.86, wet=0.16, max_dur=1.2)


def ricochet():
    x = buf(0.22)
    for f, g in ((2489, 0.2), (3729, 0.1), (4978, 0.06)):
        add(x, 0, sine(f, 0.18, slide_to=f * 0.94) * np.exp(-tarr(0.18) / 0.045), gain=g)
    add(x, 0, microfade(hp(noise(0.03), 6000) * np.exp(-tarr(0.03) / 0.007)), gain=0.1)
    return finish(x, 0.55, wet=0.14, max_dur=0.5)


def gravity():
    dur = 1.1
    x = buf(dur)
    t = tarr(dur)
    swell = np.sin(np.pi * np.clip(t / dur, 0, 1)) ** 1.4
    add(x, 0, sine(170, dur, slide_to=38) * swell, gain=0.55)
    add(x, 0, sweep_saw(340, 76, dur, 900, 300) * swell, gain=0.16)
    add(x, 0, lp(noise(dur), 500) * swell, gain=0.2)
    return finish(x, 0.82, wet=0.2, max_dur=1.5)


def boss_down():
    x = buf(2.6)
    add(x, 0, boom(True), gain=1.0)
    chords = [[392.0, 493.88, 587.33], [523.25, 659.25, 783.99],
              [659.25, 783.99, 987.77], [783.99, 987.77, 1174.7]]
    for c, chord in enumerate(chords):
        at = 0.4 + c * 0.19
        add(x, at, brass_stab(chord, 0.85, 0.10))
        for i, f in enumerate(chord):
            add(x, at, choir_note(f, 1.1, 0.10), pan=-0.4 + 0.4 * i)
    add(x, 1.15, sine(98, 1.2, slide_to=196) * env_adsr(1.2, 0.08, decay_tau=0.7, sustain=0.4), gain=0.25)
    return finish(x, 0.92, wet=0.36, max_dur=2.9)


def boss_roar():
    dur = 1.9
    x = buf(dur)
    t = tarr(dur)
    growl_env = env_adsr(dur, 0.22, decay_tau=0.9, sustain=0.45, release=0.35)
    am = 0.72 + 0.28 * np.sin(2 * np.pi * 13 * t)  # throat flutter
    for cents in (-35, -12, 0, 14, 38):
        f0 = 82.4 * 2 ** (cents / 1200)
        add(x, 0, sweep_saw(f0 * 1.35, f0 * 0.72, dur, 700, 260) * growl_env * am, gain=0.20)
    add(x, 0, sine(55, dur, slide_to=33) * growl_env, gain=0.55)
    add(x, 0.05, bp(noise(dur - 0.1), 300, 1600) * growl_env[:int((dur - 0.1) * SR)] * am[:int((dur - 0.1) * SR)], gain=0.22)
    add(x, 0, brass_stab([164.8, 233.1], 1.2, 0.08))  # tritone dread
    return finish(np.tanh(x * 1.2), 0.9, wet=0.4, max_dur=2.3)


def mine_beep():
    x = buf(0.24)
    for at, f in ((0.0, 2093), (0.11, 2637)):
        add(x, at, sine(f, 0.07) * env_adsr(0.07, 0.004, release=0.015), gain=0.16)
    return finish(x, 0.5, wet=0.06, max_dur=0.45)


def low_hull():
    x = buf(0.6)
    for at in (0.0, 0.24):
        add(x, at, np.sign(sine(659, 0.14)) * 0.05 * env_adsr(0.14, 0.006, release=0.03), gain=0.8)
        add(x, at, sine(1318, 0.14) * env_adsr(0.14, 0.006, release=0.03), gain=0.05)
    return finish(x, 0.52, wet=0.08, max_dur=0.85)


def ion_loop():
    dur = 2.0
    n = int(dur * SR)
    t = np.arange(n) / SR
    # harmonic stack, slow chorus beating; integer cycles of 55Hz in 2s = seamless
    sig = np.zeros((n, 2))
    for ch, det in enumerate((-4, 4)):
        x = (lp(saw(110, dur, det), 950) * 0.5 + lp(saw(220, dur, -det), 1600) * 0.26
             + sine(55, dur) * 0.42 + sine(330, dur) * 0.07
             + lp(saw(440, dur, det * 2), 2400) * 0.10)
        sig[:, ch] = x
    # crackle: random micro-bursts, crossfaded at seam
    crack = hp(rng.standard_normal(n), 3400)
    gate = (rng.random(n) > 0.9985).astype(float)
    gate = signal.lfilter([1.0], [1.0, -0.92], gate)
    gate = np.clip(gate, 0, 1)
    sig[:, 0] += crack * gate * 0.16
    sig[:, 1] += np.roll(crack, 977) * np.roll(gate, 977) * 0.16
    # seam crossfade
    fade = int(0.08 * SR)
    w = np.linspace(0, 1, fade)[:, None]
    sig[:fade] = sig[:fade] * w + sig[-fade:] * (1 - w)
    sig = sig[:-fade]
    peak = np.max(np.abs(sig))
    return sig * (0.72 / peak)


# --- roster rework Dec 23, 2026: low thock/crunch only, NO bells/high partials
def _thock(f0, f1, dur, noise_fc=700, noise_gain=0.35, sub_gain=0.5,
           peak=0.68, wet=0.08):
    # Audit Dec 23: first renders were peak 0.82 / RMS ~-14dB, 99% energy
    # under 250Hz, tails to 0.65s — louder, longer and muddier than the
    # library bar (shoot/enemy_hit/zap RMS -20..-23, launch -17). Now:
    # mid transient for definition, shorter tail, library-level peak.
    x = buf(dur + 0.12)
    add(x, 0, microfade(lp(noise(0.05), noise_fc) * np.exp(-tarr(0.05) / 0.012)), gain=noise_gain)
    add(x, 0, microfade(bp(noise(0.045), 350, 1700) * np.exp(-tarr(0.045) / 0.011)), gain=0.20)
    add(x, 0, sine(f0, dur, slide_to=f1) * np.exp(-tarr(dur) / (dur * 0.36)), gain=0.58)
    add(x, 0, sine(f0 * 0.5, dur, slide_to=f1 * 0.7) * np.exp(-tarr(dur) / (dur * 0.42)), gain=sub_gain)
    add(x, 0.01, lp(noise(dur), 480) * np.exp(-tarr(dur) / (dur * 0.28)), gain=0.22)
    return finish(np.tanh(x * 1.2), peak, wet=wet, max_dur=dur + 0.18)


def flak():
    # lobbed shell launch: deep mortar thock
    return _thock(185, 62, 0.26, noise_fc=650, noise_gain=0.42, sub_gain=0.55, peak=0.68)


def saw_grind():
    # blade contact grind: short low crunch, throttled in game
    # Audit Dec 23: was RMS -12.4dB (loudest short SFX), centroid 156Hz —
    # a dense thud, throttled 0.2s in game so tails stacked. Now a gritty
    # mid grind at library level (enemy_hit/zap RMS ~-20dB), dry/short.
    x = buf(0.16)
    add(x, 0, microfade(bp(noise(0.09), 400, 2400) * np.exp(-tarr(0.09) / 0.028)), gain=0.42)
    add(x, 0, sweep_saw(420, 160, 0.14, 1600, 500) * np.exp(-tarr(0.14) / 0.05), gain=0.26)
    add(x, 0, sine(140, 0.14, slide_to=70) * np.exp(-tarr(0.14) / 0.055), gain=0.32)
    return finish(np.tanh(x * 1.2), 0.62, wet=0.04, max_dur=0.26)


def mine_drop():
    # singularity mine clunk as it leaves the ship
    return _thock(145, 52, 0.20, noise_fc=520, noise_gain=0.3, sub_gain=0.5, peak=0.62, wet=0.06)


def meteor():
    # impact: big boom body + falling rumble tail, all low
    # Audit Dec 23: near boom_big bar but hotter/longer (peak 0.90,
    # RMS -14.6, 1.5s) and meteors stack up to 5 at once. Trimmed to
    # boom_big level (peak ~0.86, RMS ~-16, 1.35s).
    x = buf(1.05)
    add(x, 0, boom(True), gain=0.85)
    add(x, 0, sine(95, 0.8, slide_to=30) * np.exp(-tarr(0.8) / 0.3), gain=0.4)
    add(x, 0.03, lp(noise(0.7), 420) * np.exp(-tarr(0.7) / 0.28), gain=0.3)
    return finish(np.tanh(x * 1.2), 0.86, wet=0.18, max_dur=1.35)


def spite():
    # reflected-hit thock: armor ringing low, no bell partials
    return _thock(255, 88, 0.20, noise_fc=800, noise_gain=0.38, sub_gain=0.42, peak=0.68)


PING_SCALE = [392.0, 415.3, 440.0, 466.16, 493.88, 523.25]  # G4-C5, narrow


def main():
    here = os.path.dirname(os.path.abspath(__file__))
    assets = os.path.join(os.path.dirname(here), "assets")
    os.makedirs(assets, exist_ok=True)
    sounds = {}
    for i in range(4):
        sounds[f"shoot{i + 1}"] = shoot(i)
        sounds[f"boom{i + 1}"] = boom(False, i)
    for i in range(3):
        sounds[f"boom_big{i + 1}"] = boom(True, i)
        sounds[f"enemy_hit{i + 1}"] = enemy_hit(i)
        sounds[f"zap{i + 1}"] = zap(i)
    for i, f in enumerate(PING_SCALE):
        sounds[f"ping{i}"] = ping(f)
    sounds.update({
        "drone_shot": shoot(1, drone=True),
        "enemy_shot": enemy_shot(),
        "crit": crit(),
        "player_hit": player_hit(),
        "shield": shield(),
        "dash": dash(),
        "warn": warn(),
        "surge_warn": warn(low=True),
        "upgrade": upgrade(),
        "ceremony_ascension": ceremony("ascension"),
        "ceremony_fusion": ceremony("fusion"),
        "ceremony_overclock": ceremony("overclock"),
        "reactor_pickup": reactor_pickup(),
        "ui_hover": ui("hover"),
        "ui_confirm": ui("confirm"),
        "reroll": ui("reroll"),
        "banish": ui("banish"),
        "meta_buy": ui("buy"),
        "streak": streak(),
        "rail_charge": rail_charge(),
        "rail_fire": rail_fire(),
        "launch": launch(),
        "nova": nova(),
        "ricochet": ricochet(),
        "gravity": gravity(),
        "boss_down": boss_down(),
        "boss_roar": boss_roar(),
        "mine_beep": mine_beep(),
        "low_hull": low_hull(),
        "ion_loop": ion_loop(),
        "flak": flak(),
        "saw": saw_grind(),
        "mine_drop": mine_drop(),
        "meteor": meteor(),
        "spite": spite(),
    })
    # optional argv filter: render only named sounds (e.g. new roster SFX)
    only = set(sys.argv[1:])
    if only:
        sounds = {k: v for k, v in sounds.items() if k in only}
    total = 0
    for name, data in sorted(sounds.items()):
        if name == "ion_loop":
            path = os.path.join(assets, f"sfx_{name}.wav")
            write_wav(path, data)
        else:
            # OGG one-shots: ~8x smaller than WAV, no loop seam to protect
            tmp = os.path.join(assets, f"sfx_{name}.tmp.wav")
            path = os.path.join(assets, f"sfx_{name}.ogg")
            write_wav(tmp, data)
            subprocess.run(["ffmpeg", "-y", "-v", "error", "-i", tmp,
                            "-c:a", "libvorbis", "-q:a", "6", path], check=True)
            os.remove(tmp)
        size = os.path.getsize(path)
        total += size
        rms = float(np.sqrt(np.mean(data ** 2)))
        print(f"{name:22s} {len(data)/SR:5.2f}s rms={rms:.3f} "
              f"peak={np.max(np.abs(data)):.2f} {size/1024:.0f} KB")
    print(f"{len(sounds)} SFX, {total/1e6:.2f} MB total")


if __name__ == "__main__":
    main()
