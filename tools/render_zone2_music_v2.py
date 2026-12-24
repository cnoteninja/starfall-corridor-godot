#!/usr/bin/env python3
"""Starfall Corridor Zone 2 music v2 — POST-SOVIET BROKEN/CORRUPTION.

Christopher Dec 24, 2026 playtest: Zone 2 enemies liked, but music
"sounds like the main theme we have been using and I really wanted
something different. I think we take post soviet sounding music similar
to our theme but the sound of broken and corruption like that era."

Diagnosis of v1: it kept Zone 1's engine (four-on-floor trance kick,
16th synth bass, arp plucks, clean string ostinato, Dm-Bb-Gm-A) and
only re-voiced it industrial — so it read as the main theme.

v2 drops that engine entirely. Decayed state grandeur:
  - half-time heavy march (field drum + timpani + plate), no trance kick
  - Slavic folk-tinged melody in D harmonic minor (augmented 2nd
    Bb->C#), domra-style tremolo plucks, reed-organ drone
  - fragment motif (D-F-A-D) present but CORRUPTED: broken piano,
    wrong/detuned notes, notes missing, tape wow/flutter
  - warped detuned choir, rusted brass fanfares that sag in pitch
  - tape hiss, vinyl crackle, shortwave static blips, hull groans
  - harmony Dm-Gm-A-Dm / Eb-Bb-Gm-A (Neapolitan Eb), not Zone 1's loop

Same filenames (music_fleet_*.ogg, variants 7-10 unchanged), same
124 BPM / 8-bar / 682839-frame phase-locked loops, RMS matched to
Zone 1 (sparse .085 / groove .155 / surge .175 / boss .190).

Usage: python3 tools/render_zone2_music_v2.py
"""
import os
import subprocess
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from render_music import (SR, BPM, BEAT, BAR, BARS, N,
                          buf, add as add_wrap, tarr, lp, hp, bp, saw, sine,
                          env_adsr, noise, microfade, human, vel,
                          kick, hat, tom, crash, riser, timpani,
                          cello_note, piano_note, dotted_delay, reverb,
                          master, write_wav)
from render_zone2_audio import metal_hit, chain_rattle, hull_groan, encode_ogg, verify_music

rng = np.random.default_rng(19911226)  # dissolution day; deterministic


def nf(semi_from_a4):
    return 440.0 * 2.0 ** (semi_from_a4 / 12.0)


# D harmonic minor world
D2, Eb2, F2, G2, A2, Bb2 = nf(-31), nf(-30), nf(-28), nf(-26), nf(-24), nf(-23)
D3, Eb3, E3, F3, G3, A3, Bb3, C4, Cs4 = (nf(-19), nf(-18), nf(-17),
    nf(-16), nf(-14), nf(-12), nf(-11), nf(-9), nf(-8))
D4, Eb4, F4, G4, A4, Bb4, C5, Cs5, D5, F5, A5 = (nf(-7), nf(-6), nf(-4),
    nf(-2), nf(0), nf(1), nf(3), nf(4), nf(5), nf(8), nf(12))

# Harmony per bar: (root, chord tones) Dm Dm Gm A | Dm Eb Gm A
PROG = [
    (D2,  [D3, F3, A3, D4]),
    (D2,  [D3, F3, A3, D4]),
    (G2,  [G3, Bb3, D4, G4]),
    (A2,  [A3, Cs4, E3 * 2, A4]),
    (D2,  [D3, F3, A3, D4]),
    (Eb2, [Eb3, G3, Bb3, Eb4]),
    (G2,  [G3, Bb3, D4, G4]),
    (A2,  [A3, Cs4, E3 * 2, A4]),
]

# Folk melody (bar, beat, freq, beats) — long, mournful, augmented 2nd.
# Fragment motif D-F-A-D is buried/corrupted inside bars 0 and 4.
MELODY = [
    (0, 0.0, D4, 1.5), (0, 1.5, F4, 0.5), (0, 2.0, A4, 1.0), (0, 3.0, G4, 1.0),
    (1, 0.0, F4, 1.5), (1, 1.5, E3 * 2, 0.5), (1, 2.0, D4, 2.0),
    (2, 0.0, Bb3, 1.0), (2, 1.0, D4, 1.0), (2, 2.0, G4, 1.5), (2, 3.5, F4, 0.5),
    (3, 0.0, E3 * 2, 1.0), (3, 1.0, Cs4, 1.0), (3, 2.0, A3, 2.0),
    (4, 0.0, D4, 1.5), (4, 1.5, F4, 0.5), (4, 2.0, A4, 1.0), (4, 3.0, D5, 1.0),
    (5, 0.0, C5, 1.0), (5, 1.0, Bb4, 1.0), (5, 2.0, G4, 1.0), (5, 3.0, Eb4, 1.0),
    (6, 0.0, F4, 1.5), (6, 1.5, G4, 0.5), (6, 2.0, Bb4, 1.0), (6, 3.0, A4, 1.0),
    (7, 0.0, G4, 1.0), (7, 1.0, F4, 1.0), (7, 2.0, E3 * 2, 1.0), (7, 3.0, Cs4, 1.0),
]


# ------------------------------------------------------------------ voices
def broken_piano(freq, dur=1.9, gain=1.0, wrong=0.0):
    """Honky-tonk derelict upright: two strings badly out (+22/-14 cents),
    thuddy hammer, short decay, occasional wrong-note ghost."""
    x = (piano_note(freq * 2 ** (22 / 1200), dur, 0.62)
         + piano_note(freq * 2 ** (-14 / 1200), dur, 0.55))
    low = piano_note(freq * 0.5, dur * 0.7, 0.20)
    x[:len(low)] += low
    if wrong:
        ghost = piano_note(freq * 2 ** (wrong / 12), dur * 0.8, 0.30)
        x[:len(ghost)] += ghost
    thud = lp(noise(0.07), 900) * np.exp(-tarr(0.07) / 0.018)
    x[:len(thud)] += thud * 0.35
    return x * gain


def warped_choir(freq, dur, gain=1.0, cents=-26):
    """State choir off a warped tape: detuned, slow pitch wander, dark."""
    t = tarr(dur)
    wander = 1.0 + 0.004 * np.sin(2 * np.pi * 0.37 * t + freq) \
        + 0.0025 * np.sin(2 * np.pi * 1.13 * t)
    x = np.zeros(len(t))
    for c, g in ((cents, 1.0), (cents + 17, 0.8), (cents - 13, 0.7)):
        f = freq * 2 ** (c / 1200) * wander
        ph = np.cumsum(f) / SR
        x += g * (2.0 * (ph - np.floor(ph + 0.5)))
    x = bp(x, 380, 1500) + 0.55 * bp(x, 750, 1900)
    e = env_adsr(dur, 0.55, sustain=1.0, release=0.55)
    return x * e * gain


def rusted_brass(freq, dur, gain=1.0, sag=0.035):
    """Fanfare brass that cannot hold pitch: sags flat, breathy, dark."""
    t = tarr(dur)
    x = np.zeros(len(t))
    for c, g in ((-9, 1.0), (7, 0.85), (-21, 0.6)):
        f = freq * 2 ** (c / 1200) * (1.0 - sag * np.clip(t / dur, 0, 1) ** 1.6)
        ph = np.cumsum(f) / SR
        x += g * (2.0 * (ph - np.floor(ph + 0.5)))
    x = lp(x, 1250)
    breath = bp(noise(dur), 500, 2400) * 0.10
    e = env_adsr(dur, 0.06, decay_tau=dur * 0.8, sustain=0.62, release=0.09)
    return (x + breath * e) * e * gain


def domra(freq, dur, gain=1.0):
    """Tremolo-plucked folk strings: rapid re-plucks, bright, brittle."""
    x = np.zeros(int(dur * SR))
    step = 1.0 / 13.0
    t0 = 0.0
    while t0 < dur - 0.03:
        seg = sine(freq, 0.14) + 0.4 * sine(freq * 2.003, 0.14)
        hi = 0.15 * sine(freq * 3.01, 0.10)
        seg[:len(hi)] += hi
        seg = seg * np.exp(-tarr(0.14) / 0.045)
        si = int(t0 * SR)
        end = min(len(x), si + len(seg))
        x[si:end] += seg[:end - si]
        t0 += step * float(rng.uniform(0.94, 1.06))
    e = env_adsr(dur, 0.02, decay_tau=dur, sustain=0.8, release=0.05)
    return hp(x, 500) * e * gain


def reed_organ(freq, dur, gain=1.0):
    """Detuned reed organ / bayan drone: square-ish, wheezy."""
    t = tarr(dur)
    x = np.zeros(len(t))
    for c, g in ((-11, 1.0), (9, 0.8)):
        f = freq * 2 ** (c / 1200)
        ph = np.cumsum(np.full(len(t), f)) / SR
        x += g * np.tanh(2.2 * np.sin(2 * np.pi * ph))
    x = lp(x, 1600)
    wheeze = 0.9 + 0.1 * np.sin(2 * np.pi * 0.5 * t)
    return x * env_adsr(dur, 0.3, sustain=1.0, release=0.35) * wheeze * gain


def field_drum(gain=1.0, deep=False):
    """Marching field drum: skin body + snare wires, no dance clap."""
    dur = 0.42 if deep else 0.30
    body = sine(196 if not deep else 128, dur,
                slide_to=88 if not deep else 58) * np.exp(-tarr(dur) / 0.085)
    wires = bp(noise(dur), 1800, 6500) * np.exp(-tarr(dur) / 0.055)
    return microfade(np.tanh((body * 0.9 + wires * 0.55) * 1.3), ms=2.5) * gain


def deep_march_kick(gain=1.0):
    dur = 0.55
    x = sine(112, dur, slide_to=38) * np.exp(-tarr(dur) / 0.16)
    x += lp(noise(0.05), 700) * np.exp(-tarr(0.05) / 0.012) * 0.3 \
        if False else 0
    th = lp(noise(0.05), 700) * np.exp(-tarr(0.05) / 0.012) * 0.3
    x[:len(th)] += th
    return microfade(np.tanh(x * 1.5), ms=4.0) * gain


def shortwave(dur=0.8, gain=1.0):
    """Distant shortwave: static wash + wandering heterodyne whistle +
    muffled Morse-ish blips. The empire's radio, still transmitting."""
    t = tarr(dur)
    x = bp(noise(dur), 700, 2800) * 0.5
    f = 1400 + 700 * np.sin(2 * np.pi * 0.6 * t)
    x += 0.16 * np.sin(2 * np.pi * np.cumsum(f) / SR)
    for at in (0.12, 0.30, 0.52):
        seg = sine(880, 0.09) * env_adsr(0.09, 0.008, release=0.02)
        si = int(at * SR)
        if si + len(seg) <= len(x):
            x[si:si + len(seg)] += seg * 0.35
    return x * env_adsr(dur, 0.12, sustain=0.8, release=0.18) * gain


def siren(dur=3.4, gain=1.0):
    """Air-raid siren swell, far away, detuned pair."""
    t = tarr(dur)
    f = 620 + 330 * np.sin(2 * np.pi * t / dur - np.pi / 2)
    x = np.sin(2 * np.pi * np.cumsum(f) / SR) \
        + 0.6 * np.sin(2 * np.pi * np.cumsum(f * 1.007) / SR)
    x = bp(x, 350, 2200)
    return x * (np.sin(np.pi * np.clip(t / dur, 0, 1)) ** 1.4) * gain


def tape_layer():
    """Full-loop hiss + crackle bed (wrap-safe: generated circular)."""
    x = hp(rng.standard_normal((N, 2)), 3200) * 0.010
    x += lp(rng.standard_normal((N, 2)), 420) * 0.006
    for _ in range(340):  # vinyl pops
        si = int(rng.integers(0, N - 400))
        ln = int(rng.integers(20, 260))
        pop = rng.standard_normal(ln) * np.exp(-np.arange(ln) / (ln * 0.25))
        g = float(rng.uniform(0.02, 0.13))
        ch = int(rng.integers(0, 2))
        x[si:si + ln, ch] += pop * g
        x[si:si + ln, 1 - ch] += pop * g * 0.5
    return x


def wow_flutter(stereo, depth=0.0035, rate=0.53, flutter=0.0012):
    """Tape speed wobble via circular resampling (seamless)."""
    t = np.arange(N) / SR
    offset = depth * SR * np.sin(2 * np.pi * rate * t) \
        + flutter * SR * np.sin(2 * np.pi * 6.7 * t + 1.3)
    idx = (np.arange(N) + offset) % N
    i0 = np.floor(idx).astype(int)
    frac = (idx - i0)[:, None]
    i1 = (i0 + 1) % N
    return stereo[i0] * (1 - frac) + stereo[i1] * frac


# ------------------------------------------------------------------ stems
def render_stems():
    S = {k: buf() for k in (
        "march", "march_surge", "march_boss", "clanks", "bass_drone",
        "melody_piano", "melody_domra", "choir", "brass", "organ",
        "timpani", "groans", "radio", "siren", "fx")}
    plates = [146.83, 110.0, 87.31, 130.81]

    for bar in range(BARS):
        root, chord = PROG[bar]
        bt = bar * BAR
        second = bar >= 4

        # --- half-time march: deep kick 1 & 3.5, field drum 3, timpani.
        #     No four-on-floor, no offbeat hats — a funeral procession
        #     that learned to fight.
        add_wrap(S["march"], bt, deep_march_kick(0.95))
        add_wrap(S["march"], bt + 2 * BEAT, field_drum(0.62, deep=True))
        add_wrap(S["march"], bt + 3.5 * BEAT, deep_march_kick(0.55))
        add_wrap(S["march"], bt + 1 * BEAT, field_drum(0.30))
        for s16 in (6, 14):  # dragging ghost strokes
            add_wrap(S["march"], bt + s16 * BEAT / 4 + 0.012,
                     field_drum(vel(0.16, 0.25)))
        add_wrap(S["timpani"], bt, timpani(root, 0.52))
        add_wrap(S["timpani"], bt + 2.5 * BEAT, timpani(root * 0.75, 0.40))
        if bar in (3, 7):
            for i in range(6):  # drum roll collapsing into next phrase
                add_wrap(S["march"], bt + (3.0 + i / 6) * BEAT,
                         field_drum(0.18 + 0.07 * i))
            add_wrap(S["clanks"], bt + 3.5 * BEAT, chain_rattle(0.45, 0.15),
                     pan=0.3)

        # --- surge: march doubles its step (8th field drum), plate hits
        for s8 in range(8):
            if s8 % 2 == 1:
                add_wrap(S["march_surge"], bt + s8 * BEAT / 2 + human(4),
                         field_drum(vel(0.34, 0.2)))
        add_wrap(S["march_surge"], bt + 1.5 * BEAT, deep_march_kick(0.5))
        for beat in (1, 3):
            add_wrap(S["clanks"], bt + beat * BEAT + human(3),
                     metal_hit(plates[(bar + beat) % 4], 0.5, vel(0.30)),
                     pan=-0.2 if beat == 1 else 0.2)

        # --- boss march: crane-grab offbeats kept (Baron identity) but
        #     under anthem; siren every 4 bars
        for beat in (1.5, 3.5):
            add_wrap(S["march_boss"], bt + beat * BEAT,
                     metal_hit(73.42, 0.8, 0.46, bright=0.75),
                     pan=-0.25 if beat < 2 else 0.25)
            add_wrap(S["march_boss"], bt + beat * BEAT,
                     chain_rattle(0.35, 0.12, rate=30.0), pan=0.2)
        add_wrap(S["march_boss"], bt + 0.5 * BEAT, deep_march_kick(0.6))
        if bar % 2 == 1:
            for i, f in enumerate((146.8, 130.8, 110.0, 87.3)):
                add_wrap(S["march_boss"], bt + (3.0 + i * 0.25) * BEAT,
                         tom(f, 0.42))
        if bar in (0, 4):
            add_wrap(S["siren"], bt + 0.4, siren(BAR * 0.92, 0.055), pan=-0.35)
            add_wrap(S["fx"], bt, crash(0.09), pan=0.25)

        # --- bass: sustained drone + slow fifth, no synth drive
        add_wrap(S["bass_drone"], bt,
                 sine(root, BAR * 1.02) * env_adsr(BAR * 1.02, 0.08,
                                                    release=0.12), gain=0.20)
        add_wrap(S["bass_drone"], bt, cello_note(root * 2, BAR * 0.96, 0.30))
        add_wrap(S["bass_drone"], bt + 2 * BEAT,
                 cello_note(root * 3, BEAT * 1.9, 0.20))
        add_wrap(S["bass_drone"], bt + 3 * BEAT,
                 cello_note(root * 2, BEAT * 0.95, 0.22))

        # --- warped choir + reed organ harmony (whole bar, sagging)
        for i, fq in enumerate(chord):
            pan = (-0.55, -0.2, 0.2, 0.55)[i]
            add_wrap(S["choir"], bt, warped_choir(fq, BAR * 1.03, 0.105),
                     pan=pan)
            if second:  # choir a semitone wrong, quietly — corruption
                add_wrap(S["choir"], bt,
                         warped_choir(fq * 2 ** (1 / 12), BAR * 1.03, 0.032,
                                      cents=-38), pan=-pan * 0.7)
            add_wrap(S["organ"], bt, reed_organ(fq / 2, BAR * 1.02, 0.045),
                     pan=-pan)

        # --- rusted brass: long fanfare tones on 1 and 3, sagging;
        #     second pass adds a collapsing stab figure
        for beat, idx in ((0.0, 3), (2.0, 2)):
            add_wrap(S["brass"], bt + beat * BEAT,
                     rusted_brass(chord[idx], BEAT * 1.9, 0.16),
                     pan=-0.15 if beat == 0 else 0.15)
        add_wrap(S["brass"], bt, rusted_brass(chord[0], BEAT * 1.9, 0.13),
                 pan=0.0)
        if second:
            for beat in (1.5, 3.5):
                for fq in chord:
                    add_wrap(S["brass"], bt + beat * BEAT,
                             rusted_brass(fq * 2, 0.42, 0.075, sag=0.07))

        # --- ambience: hull groans + shortwave ghosts
        if bar in (0, 4):
            add_wrap(S["groans"], bt + 0.3, hull_groan(2.4, 0.28, f0=73.42))
        if bar in (2, 6):
            add_wrap(S["groans"], bt + 1.1, hull_groan(2.0, 0.20, f0=61.74),
                     pan=-0.3)
        if bar in (1, 5):
            add_wrap(S["radio"], bt + 2.2 * BEAT, shortwave(0.9, 0.16),
                     pan=0.55)
        if bar == 7:
            add_wrap(S["radio"], bt + 0.5 * BEAT, shortwave(1.1, 0.13),
                     pan=-0.5)
            add_wrap(S["fx"], bt + 2 * BEAT, riser(0.12))

    # --- folk melody: broken piano (sparse/groove), domra (surge/boss).
    #     Corruption: bar 4 motif note wrong, bar 6 note missing,
    #     timing drags late in second pass.
    for bar, beat, f, beats in MELODY:
        if bar == 6 and beat == 2.0:
            continue  # missing note — the tape ate it
        wrong = 1.0 if (bar == 4 and beat == 3.0) else 0.0  # D5 ghost Eb
        drag = 0.018 if bar >= 4 else 0.0
        at = bar * BAR + beat * BEAT + drag + human(5)
        add_wrap(S["melody_piano"], at,
                 broken_piano(f, 1.9, 0.20, wrong=wrong), pan=-0.12)
        add_wrap(S["melody_domra"], at,
                 domra(f * 2, beats * BEAT * 0.98, 0.11), pan=0.18)
    # low piano tolling under sparse (funeral bell, detuned)
    for bar in (0, 2, 4, 6):
        add_wrap(S["melody_piano"], bar * BAR,
                 broken_piano(PROG[bar][0] * 4, 2.6, 0.16), pan=0.1)
    return S


def build_variants(S):
    tape = tape_layer()
    # melodic stems get tape wow/flutter; drums stay solid (march anchor)
    S["melody_piano"] = wow_flutter(S["melody_piano"], 0.0042, 0.47)
    S["choir"] = wow_flutter(S["choir"], 0.0032, 0.39)
    S["brass"] = wow_flutter(S["brass"], 0.0026, 0.61)
    S["organ"] = wow_flutter(S["organ"], 0.0038, 0.43)
    S["melody_domra"] = wow_flutter(S["melody_domra"], 0.0018, 0.71)

    delay_send = S["melody_piano"] * 0.8 + S["radio"] * 0.7
    wet_delay = dotted_delay(delay_send, wet_gain=0.11, feedback=0.38)
    wet_verb = reverb(S["choir"] * 0.9 + S["brass"] * 0.7
                      + S["melody_piano"] * 0.5 + S["organ"] * 0.6,
                      wet_gain=0.060, decay=2.1)

    def mix(layers, delay_g=1.0, verb_g=1.0, tape_g=1.0, target_rms=0.155):
        m = np.zeros((N, 2))
        for name, gain in layers:
            layer = S[name] * gain
            if name in ("choir", "brass", "organ", "melody_piano",
                        "melody_domra"):
                mid = (layer[:, 0] + layer[:, 1]) * 0.5
                side = (layer[:, 0] - layer[:, 1]) * 0.5 * 1.6
                layer = np.column_stack([mid + side, mid - side])
            m += layer
        m += wet_delay * delay_g + wet_verb * verb_g + tape * tape_g
        return master(m, target_rms=target_rms)

    v = {}
    v["fleet_sparse"] = mix([
        ("melody_piano", 1.15), ("choir", 0.85), ("organ", 0.9),
        ("bass_drone", 0.55), ("groans", 1.0), ("radio", 1.1),
        ("timpani", 0.35), ("march", 0.22),
    ], delay_g=1.25, verb_g=1.25, tape_g=1.35, target_rms=0.085)
    v["fleet_groove"] = mix([
        ("march", 1.0), ("timpani", 0.7), ("bass_drone", 1.0),
        ("melody_piano", 0.85), ("melody_domra", 0.55), ("choir", 0.95),
        ("organ", 0.8), ("brass", 0.8), ("groans", 0.45), ("radio", 0.7),
        ("clanks", 0.35),
    ], tape_g=1.0, target_rms=0.155)
    v["fleet_surge"] = mix([
        ("march", 1.05), ("march_surge", 1.0), ("timpani", 0.8),
        ("bass_drone", 1.05), ("melody_domra", 1.0), ("melody_piano", 0.55),
        ("choir", 1.15), ("organ", 0.9), ("brass", 1.1), ("clanks", 0.8),
        ("fx", 1.0), ("radio", 0.5),
    ], verb_g=1.05, tape_g=0.9, target_rms=0.175)
    v["fleet_boss"] = mix([
        ("march", 1.1), ("march_surge", 0.85), ("march_boss", 1.0),
        ("timpani", 0.95), ("bass_drone", 1.15), ("brass", 1.35),
        ("choir", 1.3), ("organ", 1.0), ("melody_domra", 0.8),
        ("melody_piano", 0.6), ("siren", 1.0), ("clanks", 0.9),
        ("groans", 0.55), ("fx", 1.0),
    ], verb_g=1.15, tape_g=1.1, target_rms=0.190)
    return v


def main():
    here = os.path.dirname(os.path.abspath(__file__))
    assets = os.path.join(os.path.dirname(here), "assets")
    print(f"Zone 2 v2 post-Soviet broken/corruption: {BARS} bars @ {BPM} "
          f"BPM = {N/SR:.6f}s loop, {N} frames")
    S = render_stems()
    for name, stem in S.items():
        print(f"  stem {name:14s} rms={np.sqrt(np.mean(stem**2)):.4f} "
              f"peak={np.max(np.abs(stem)):.3f}")
    variants = build_variants(S)
    paths = {}
    for name, data in variants.items():
        paths[name] = encode_ogg(assets, f"music_{name}", data, quality=7)
    print("--- verify (decoded OGG) ---")
    for name, path in paths.items():
        verify_music(f"music_{name}", path)
    print("Zone 2 v2 verified: exact loop length, peak <= 0.95, seam < 1.")


if __name__ == "__main__":
    main()
