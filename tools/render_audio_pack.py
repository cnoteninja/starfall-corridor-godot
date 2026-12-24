#!/usr/bin/env python3
"""Starfall Corridor audio pack (Dec 23, 2026 evening).

Boss stingers + per-ship special-weapon sounds, rendered with the same
synthesis family as render_music.py / render_sfx.py (Dm, 124 BPM grid,
shared hall) so they sit in the same space as the loops. Writes stereo
OGG one-shots to assets/sfx_*.ogg via ffmpeg, same as render_sfx.py.

Usage: python3 tools/render_audio_pack.py
"""
import os
import subprocess
import sys

import numpy as np
from scipy import signal

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from render_music import (SR, BEAT, saw, sine, noise, lp, hp, bp, env_adsr,
                          tarr, microfade, choir_note, brass_stab, piano_note,
                          string_note, timpani, crash, riser, write_wav)
from render_sfx import buf, add, finish, sweep_saw, boom, rng

DM = [293.66, 349.23, 440.0, 587.33]
A_DOM = [220.0, 277.18, 329.63, 440.0]


def sub(x, at, f0, f1, dur, gain):
    add(x, at, sine(f0, dur, slide_to=f1) * np.exp(-tarr(dur) / (dur * 0.32)),
        gain=gain)


# ---------------------------------------------------------------- stingers
def sting_boss_intro():
    # Boulder King arrival: riser into a low Dm brass/choir hit on the beat,
    # timpani + sub drop. ~2 bars at 124 BPM.
    x = buf(3.4)
    add(x, 0, riser(0.7), gain=0.5)
    add(x, 0, sweep_saw(73.42, 146.83, BEAT * 2, 500, 1600)
        * env_adsr(BEAT * 2, 0.08, decay_tau=0.5, sustain=0.6), gain=0.22)
    hit = BEAT * 2
    add(x, hit, brass_stab([146.83, 220.0, 293.66, 349.23], 1.6, 0.16))
    add(x, hit, brass_stab([293.66, 440.0, 587.33], 1.3, 0.10))
    for i, f in enumerate((146.83, 220.0, 293.66, 349.23)):
        add(x, hit, choir_note(f, 1.9, 0.13), pan=-0.45 + 0.3 * i)
    add(x, hit, timpani(73.42, 1.0), gain=0.8)
    add(x, hit + BEAT, timpani(73.42, 0.8), gain=0.6)
    add(x, hit + BEAT * 1.5, timpani(98.0, 0.7), gain=0.5)
    sub(x, hit, 110, 36.7, 1.4, 0.75)
    add(x, hit, crash(0.55), gain=0.4)
    return finish(np.tanh(x * 1.15), 0.92, wet=0.38, max_dur=3.6)


def sting_boss_death():
    # Kill confirmed: descending brass (Dm -> Bb) resolving up to a bright
    # D-major sunrise chord over the boom tail. Victory, not just noise.
    x = buf(3.6)
    add(x, 0, boom(True), gain=0.9)
    add(x, 0.32, brass_stab([293.66, 349.23, 440.0], 0.7, 0.13))
    add(x, 0.32 + BEAT, brass_stab([233.08, 293.66, 349.23], 0.7, 0.13))
    rise = 0.32 + BEAT * 2
    for i, f in enumerate((293.66, 369.99, 440.0, 587.33)):  # D major
        add(x, rise + i * 0.06, brass_stab([f], 1.5, 0.11), pan=-0.36 + 0.24 * i)
        add(x, rise + i * 0.06, choir_note(f, 1.9, 0.12), pan=0.36 - 0.24 * i)
        add(x, rise + i * 0.06, piano_note(f * 2, 1.2, 0.07), pan=-0.3 + 0.2 * i)
    sub(x, rise, 73.42, 146.83, 1.5, 0.4)
    add(x, rise, crash(0.5), gain=0.35)
    return finish(x, 0.92, wet=0.38, max_dur=3.9)


def sting_armor_break():
    # Plate shatter: metallic inharmonic crack + short Dm brass bark.
    # Audio only — phase changes stay unannounced (Christopher's rule).
    x = buf(1.5)
    add(x, 0, microfade(bp(noise(0.16), 900, 6500) * np.exp(-tarr(0.16) / 0.035),
                        ms=2.0), gain=0.75)
    for f, g in ((587.33, 0.20), (880.0, 0.14), (1174.7, 0.10), (1567.98, 0.06),
                 (739.99, 0.08)):
        add(x, 0, sine(f, 0.8, slide_to=f * 0.97) * np.exp(-tarr(0.8) / 0.16),
            pan=float(rng.uniform(-0.5, 0.5)), gain=g)
    for _ in range(10):  # debris shards
        at = float(rng.uniform(0.03, 0.55))
        add(x, at, microfade(bp(noise(0.05), 1600, 7000)
                             * np.exp(-tarr(0.05) / 0.012)),
            pan=float(rng.uniform(-0.8, 0.8)), gain=float(rng.uniform(0.05, 0.16)))
    add(x, 0.02, brass_stab([146.83, 293.66, 440.0], 0.55, 0.13))
    sub(x, 0, 130, 41, 0.8, 0.65)
    return finish(np.tanh(x * 1.2), 0.9, wet=0.3, max_dur=1.7)


# ---------------------------------------------------------------- specials
def special_nova():
    # Ember Runner: charge whine into the biggest boom on the roster.
    x = buf(1.9)
    add(x, 0, sweep_saw(220, 1760, 0.22, 1200, 6000)
        * env_adsr(0.22, 0.03, decay_tau=0.12, sustain=0.7), gain=0.16)
    add(x, 0.2, boom(True), gain=1.05)
    sub(x, 0.2, 150, 29, 1.3, 0.85)
    add(x, 0.22, sweep_saw(2400, 240, 0.8, 7000, 700)
        * np.exp(-tarr(0.8) / 0.22), gain=0.16)
    return finish(np.tanh(x * 1.2), 0.95, wet=0.3, max_dur=2.1)


def special_cryobomb():
    # Lancer CRYO BOMB (Dec 24, replaces Lancefall): deep freeze crack
    # and sub drop on detonation, crystal shatter burst at the 0.55s
    # shatter beat, glassy partials ringing out over the weaken window.
    x = buf(2.2)
    # Detonation: low crack + ice whoosh + sub
    add(x, 0, microfade(bp(noise(0.22), 500, 5200) * np.exp(-tarr(0.22) / 0.045)),
        gain=0.8)
    add(x, 0, sweep_saw(2600, 320, 0.5, 7000, 700)
        * np.exp(-tarr(0.5) / 0.16), gain=0.16)
    sub(x, 0, 140, 32, 1.1, 0.8)
    for f, g in ((1174.7, 0.10), (1567.98, 0.08), (2349.3, 0.05)):
        add(x, 0.02, sine(f, 0.9, slide_to=f * 0.96) * np.exp(-tarr(0.9) / 0.2),
            pan=float(rng.uniform(-0.5, 0.5)), gain=g)
    # Freeze creep: crackling ticks while the dome holds
    for _ in range(14):
        at = float(rng.uniform(0.05, 0.52))
        add(x, at, microfade(bp(noise(0.04), 2200, 8000)
                             * np.exp(-tarr(0.04) / 0.01)),
            pan=float(rng.uniform(-0.8, 0.8)),
            gain=float(rng.uniform(0.05, 0.13)))
    # Shatter beat at 0.55s: bright crystal burst + debris rain
    add(x, 0.55, microfade(bp(noise(0.3), 1400, 9000)
                           * np.exp(-tarr(0.3) / 0.07)), gain=0.85)
    for f, g in ((1760.0, 0.14), (2349.3, 0.11), (3135.96, 0.08),
                 (4186.0, 0.05), (1318.5, 0.09)):
        add(x, 0.55, sine(f, 1.2, slide_to=f * 0.94) * np.exp(-tarr(1.2) / 0.3),
            pan=float(rng.uniform(-0.7, 0.7)), gain=g)
    for _ in range(22):
        at = 0.55 + float(rng.uniform(0.0, 0.7))
        add(x, at, microfade(bp(noise(0.05), 2400, 9000)
                             * np.exp(-tarr(0.05) / 0.012)),
            pan=float(rng.uniform(-0.9, 0.9)),
            gain=float(rng.uniform(0.04, 0.15)))
    sub(x, 0.55, 110, 36.7, 0.8, 0.5)
    return finish(np.tanh(x * 1.2), 0.92, wet=0.3, max_dur=2.4)


def special_cathedral():
    # Bastion: deep D bell toll (inharmonic partials, long decay) +
    # shockwave sub + choir swell. The cathedral in the dark.
    x = buf(3.0)
    f0 = 146.83  # D3
    for ratio, g, tau in ((0.5, 0.5, 1.4), (1.0, 0.55, 1.2), (1.19, 0.22, 0.7),
                          (1.5, 0.26, 0.85), (2.0, 0.3, 0.65), (2.74, 0.13, 0.4),
                          (3.36, 0.09, 0.3), (4.07, 0.06, 0.22)):
        add(x, 0, sine(f0 * ratio, 2.6) * np.exp(-tarr(2.6) / tau), gain=g)
    add(x, 0, microfade(bp(noise(0.09), 700, 4200) * np.exp(-tarr(0.09) / 0.02)),
        gain=0.4)  # clapper strike
    sub(x, 0.02, 98, 36.7, 1.2, 0.7)  # shockwave body
    add(x, 0.05, microfade(lp(noise(0.8), 800) * np.exp(-tarr(0.8) / 0.25)),
        gain=0.4)
    for i, f in enumerate(DM):
        add(x, 0.12, choir_note(f, 2.0, 0.10), pan=-0.45 + 0.3 * i)
    return finish(x, 0.92, wet=0.42, max_dur=3.2)


def special_void():
    # Wraith: blink-strike chain — 10 short chirps teleporting across the
    # stereo field, pitch climbing, void swell underneath.
    x = buf(1.5)
    add(x, 0, sine(196, 1.2, slide_to=49)
        * (np.sin(np.pi * np.clip(tarr(1.2) / 1.2, 0, 1)) ** 1.3), gain=0.4)
    add(x, 0, sweep_saw(392, 98, 1.1, 1400, 300)
        * env_adsr(1.1, 0.1, decay_tau=0.5, sustain=0.4), gain=0.12)
    for i in range(10):
        at = 0.05 + i * 0.075
        f = 880 * (1.09 ** i)
        pan = float(rng.uniform(-0.9, 0.9))
        add(x, at, sine(f, 0.14, slide_to=f * 1.9)
            * env_adsr(0.14, 0.008, decay_tau=0.05, sustain=0.3), pan=pan, gain=0.17)
        add(x, at, microfade(bp(noise(0.07), 2400, 9000)
                             * np.exp(-tarr(0.07) / 0.018)), pan=pan, gain=0.12)
    add(x, 0.85, sine(1174.7, 0.6, slide_to=587.33)
        * env_adsr(0.6, 0.02, decay_tau=0.3, sustain=0.35), gain=0.14)
    return finish(x, 0.88, wet=0.34, max_dur=1.7)


def special_wingmate():
    # Carrier: swarm launch — staggered drone whooshes + rapid pew ticks
    # + a buzzing saw chord as the wing forms up.
    x = buf(1.7)
    for i in range(9):
        at = i * 0.055
        pan = -0.8 + 1.6 * i / 8.0
        add(x, at, sweep_saw(500 + i * 60, 1900, 0.3, 1600, 5200)
            * env_adsr(0.3, 0.02, decay_tau=0.14, sustain=0.4), pan=pan, gain=0.10)
    for i in range(16):
        at = 0.35 + i * 0.045
        pan = float(rng.uniform(-0.85, 0.85))
        add(x, at, sweep_saw(2100, 700, 0.09, 6500, 1600)
            * np.exp(-tarr(0.09) / 0.028), pan=pan, gain=0.09)
    for cents in (-14, 0, 14):
        f = 293.66 * 2 ** (cents / 1200)
        add(x, 0.3, lp(saw(f, 1.0), 1800)
            * env_adsr(1.0, 0.08, decay_tau=0.5, sustain=0.45), gain=0.07)
    sub(x, 0, 110, 44, 0.6, 0.4)
    return finish(np.tanh(x * 1.2), 0.88, wet=0.22, max_dur=1.9)


def special_solar():
    # Pyre: ignition — fire whoosh swelling to a roar, crackle, brass Dm
    # bark, heat sub. The screen catches fire.
    x = buf(2.0)
    t = tarr(1.7)
    swell = np.clip(t / 0.28, 0, 1) ** 1.5 * np.exp(-np.maximum(t - 0.28, 0) / 0.55)
    n = noise(1.7)
    fire = lp(n, 2400) * 0.75 + hp(n, 3200) * 0.35
    add(x, 0, fire * swell, gain=0.85)
    for _ in range(26):  # crackle pops
        at = float(rng.uniform(0.08, 1.35))
        add(x, at, microfade(bp(noise(0.035), 1400, 6500)
                             * np.exp(-tarr(0.035) / 0.009)),
            pan=float(rng.uniform(-0.8, 0.8)), gain=float(rng.uniform(0.05, 0.18)))
    add(x, 0.24, brass_stab([146.83, 220.0, 293.66], 0.8, 0.13))
    sub(x, 0.2, 130, 33, 1.2, 0.7)
    add(x, 0, sweep_saw(180, 1440, 0.3, 900, 4200)
        * env_adsr(0.3, 0.04, decay_tau=0.16, sustain=0.5), gain=0.13)
    return finish(np.tanh(x * 1.2), 0.92, wet=0.26, max_dur=2.2)


def special_scrap():
    # Jackal: vortex suction (noise band sweeping down, rotating pan)
    # then metallic shredding clanks as the scrap pays out.
    dur = 1.8
    x = buf(dur)
    t = tarr(1.05)
    n = noise(1.05)
    lo = bp(n, 220, 900)
    hi = bp(n, 1400, 5200)
    blend = np.clip(1.0 - t / 1.05, 0, 1) ** 1.2  # band collapses inward
    mono = (lo * (1 - blend) + hi * blend) * (0.35 + 0.65 * np.clip(t / 0.5, 0, 1))
    rot = np.sin(2 * np.pi * 2.6 * t)  # vortex rotation
    sig = np.column_stack([mono * np.sqrt(0.5 * (1 - rot)),
                           mono * np.sqrt(0.5 * (1 + rot))])
    add(x, 0, sig, gain=0.8)
    add(x, 0, sine(320, 1.0, slide_to=55)
        * env_adsr(1.0, 0.06, decay_tau=0.45, sustain=0.5), gain=0.3)
    for i in range(14):  # shred clanks
        at = 0.55 + i * 0.055 + float(rng.uniform(0, 0.03))
        f = float(rng.uniform(700, 2600))
        add(x, at, sine(f, 0.16, slide_to=f * 0.93) * np.exp(-tarr(0.16) / 0.04),
            pan=float(rng.uniform(-0.85, 0.85)), gain=float(rng.uniform(0.05, 0.15)))
        add(x, at, microfade(bp(noise(0.05), 900, 5000)
                             * np.exp(-tarr(0.05) / 0.013)),
            pan=float(rng.uniform(-0.85, 0.85)), gain=0.12)
    sub(x, 0.95, 110, 38, 0.7, 0.5)
    return finish(np.tanh(x * 1.25), 0.9, wet=0.2, max_dur=2.0)


def special_scream():
    # Glasswing: the Listener screams — detuned alien shriek glissing
    # down with throat flutter, choir dissonance, freeze shimmer tail.
    dur = 2.0
    x = buf(dur)
    t = tarr(1.25)
    am = 0.7 + 0.3 * np.sin(2 * np.pi * (17 + 9 * t) * t)
    env = env_adsr(1.25, 0.05, decay_tau=0.55, sustain=0.5, release=0.3)
    for cents, g in ((-38, 0.13), (0, 0.18), (31, 0.13)):
        f0 = 1567.98 * 2 ** (cents / 1200)
        add(x, 0, sweep_saw(f0, f0 * 0.24, 1.25, 7500, 900) * env * am, gain=g)
        add(x, 0, sine(f0 * 0.5, 1.25, slide_to=f0 * 0.12) * env * am, gain=g * 0.8)
    for i, f in enumerate((293.66, 311.13, 440.0, 466.16)):  # Dm + semitone rub
        add(x, 0.08, choir_note(f, 1.7, 0.09), pan=-0.45 + 0.3 * i)
    for f, g in ((2349.3, 0.07), (3135.96, 0.05), (4186.0, 0.035)):
        add(x, 0.7, sine(f, 1.1) * np.exp(-tarr(1.1) / 0.34),
            pan=float(rng.uniform(-0.6, 0.6)), gain=g)  # freeze shimmer
    sub(x, 0.05, 98, 33, 1.1, 0.55)
    return finish(np.tanh(x * 1.15), 0.9, wet=0.4, max_dur=2.2)


def main():
    here = os.path.dirname(os.path.abspath(__file__))
    assets = os.path.join(os.path.dirname(here), "assets")
    os.makedirs(assets, exist_ok=True)
    sounds = {
        "sting_boss_intro": sting_boss_intro(),
        "sting_boss_death": sting_boss_death(),
        "sting_armor_break": sting_armor_break(),
        "special_nova": special_nova(),
        "special_cryobomb": special_cryobomb(),
        "special_cathedral": special_cathedral(),
        "special_void": special_void(),
        "special_wingmate": special_wingmate(),
        "special_solar": special_solar(),
        "special_scrap": special_scrap(),
        "special_scream": special_scream(),
    }
    total = 0
    for name, data in sorted(sounds.items()):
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
    print(f"{len(sounds)} audio-pack sounds, {total/1e6:.2f} MB total")


if __name__ == "__main__":
    main()
