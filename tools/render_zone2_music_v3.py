#!/usr/bin/env python3
"""Starfall Corridor Zone 2 music v3 — fuller haunted theme score.

Christopher, Dec 24, 2026, after hearing the post-Soviet v2:
"Ok It's a good start but it needs more and it needs to kinda have the
overeaching theme we already developed" and "but I like the haunting
sound like a space graveyard".

v3 therefore keeps v2's broken/corruption identity and haunting space,
but makes three structural changes:

1. The overarching theme is stated plainly.  The title theme's exact
   eight-bar signature melody is the lead, over its Dm-Bb-Gm-A harmonic
   DNA.  The second phrase is corrupted by replacing Bb with the Eb
   Neapolitan chord, so the fleet is recognizably playing Starfall's
   theme wrong rather than playing an unrelated folk tune.
2. The arrangement is much fuller: broken/clean piano, string ensemble,
   domra, warped and clean choir, brass choir, sustained strings,
   ostinato, counter-melody, moving cello/sub bass, reed organ, march
   percussion, fills, phrase swells and call-and-response answers.
3. Haunting is a keeper, not seasoning to polish away: vast circular
   abyss reverb, long dotted/long-tap piano and glass echoes, distant
   detuned choir, hull groans, shortwave ghosts, sonar answers, tape
   damage and cold space around the sparse variant's long theme notes.

Same filenames (music_fleet_*.ogg, variants 7-10 unchanged), same
124 BPM / 8-bar / 682839-frame phase-locked loops, RMS matched to
Zone 1 (sparse .085 / groove .155 / surge .175 / boss .190).

Usage: python3 tools/render_zone2_music_v3.py
"""
import os
import shutil
import sys
import tempfile

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from render_music import (SR, BPM, BEAT, BAR, BARS, N,
                          buf, add as add_wrap, tarr, lp, hp, bp, saw, sine,
                          env_adsr, noise, microfade, human, vel,
                          tom, crash, riser, timpani,
                          string_note, cello_note, pad_note, choir_note,
                          brass_stab, piano_note, dotted_delay, reverb)
from render_zone2_audio import (metal_hit, chain_rattle, sonar,
                                detuned_string, hull_groan,
                                encode_ogg, verify_music)
from render_zone2_music_v2 import (broken_piano, warped_choir, rusted_brass,
                                   domra, reed_organ, field_drum,
                                   deep_march_kick, shortwave, siren)

rng = np.random.default_rng(20261224)


def nf(semi_from_a4):
    return 440.0 * 2.0 ** (semi_from_a4 / 12.0)


# Title-theme pitch world.  Eb is the one deliberate harmonic corruption.
Bb1, G1, A1, D2, Eb2 = nf(-35), nf(-38), nf(-36), nf(-31), nf(-30)
G3, A3, Bb3, Cs4, D4, Eb4, E4, F4, G4 = (
    nf(-14), nf(-12), nf(-11), nf(-8), nf(-7), nf(-6), nf(-5), nf(-4), nf(-2))
A4, Bb4, Cs5, D5, Eb5, E5, F5, G5, A5, Bb5, D6 = (
    nf(0), nf(1), nf(4), nf(5), nf(6), nf(7), nf(8), nf(10), nf(12),
    nf(13), nf(17))

# (name, root, title-style chord voicing)
# First phrase is the game's exact Dm-Bb-Gm-A DNA.  In the second phrase
# Eb replaces Bb: the same theme, heard through the derelict fleet.
PROG = [
    ("Dm", D2, [D4, F4, A4, D5]),
    ("Bb", Bb1, [Bb3, D4, F4, Bb4]),
    ("Gm", G1, [G3, Bb3, D4, G4]),
    ("A", A1, [A3, Cs4, E4, A4]),
    ("Dm", D2, [D4, F4, A4, D5]),
    ("Eb", Eb2, [Eb4, G4, Bb4, Eb5]),
    ("Gm", G1, [G3, Bb3, D4, G4]),
    ("A", A1, [A3, Cs4, E4, A4]),
]

# Exact signature melody from render_intro_title.render_title():
# (bar, beat, freq, beats).  At gameplay tempo it becomes the lead line.
THEME = [
    (0, 0.0, D5, 2.0), (0, 2.0, F5, 2.0),
    (1, 0.0, Bb4, 2.0), (1, 2.0, D5, 2.0),
    (2, 0.0, G4, 2.0), (2, 2.0, Bb4, 1.0), (2, 3.0, A4, 1.0),
    (3, 0.0, E5, 3.0), (3, 3.0, Cs5, 1.0),
    (4, 0.0, D5, 1.5), (4, 1.5, F5, 0.5), (4, 2.0, A5, 2.0),
    (5, 0.0, Bb5, 2.0), (5, 2.0, A5, 2.0),
    (6, 0.0, G5, 2.0), (6, 2.0, F5, 1.0), (6, 3.0, E5, 1.0),
    (7, 0.0, Cs5, 2.0), (7, 2.0, E5, 2.0),
]

# The v2 Slavic line survives as an answering counter-voice, mostly in
# the theme's long-note gaps: call-and-response instead of competition.
COUNTER = [
    (1, 2.0, F4, 1.0), (1, 3.0, E4, 0.5), (1, 3.5, D4, 0.5),
    (2, 2.0, Bb3, 1.0), (2, 3.0, D4, 1.0),
    (3, 2.5, Cs4, 1.0), (3, 3.5, E4, 0.5),
    (4, 2.5, E4, 0.5), (4, 3.0, D4, 1.0),
    (5, 2.0, G4, 1.0), (5, 3.0, Eb4, 1.0),
    (6, 2.0, F4, 1.0), (6, 3.0, E4, 1.0),
    (7, 2.5, F4, 0.5), (7, 3.0, E4, 1.0),
]

SONAR_ANSWERS = [
    (0, 3.0, A5, 0.075, 0.48), (2, 3.5, D6, 0.062, -0.52),
    (3, 3.5, A5, 0.070, 0.34), (4, 3.0, A5, 0.075, -0.48),
    (6, 0.5, F5 * 2, 0.052, 0.58), (7, 3.5, D6, 0.066, -0.34),
]

PLATES = [146.83, 174.61, 220.0, 130.81, 196.0, 164.81]


def glass_note(freq, dur=1.9, gain=1.0):
    """Fragment shard voice from the intro score: detuned sine partials."""
    t = tarr(dur)
    x = (sine(freq, dur)
         + 0.42 * sine(freq * 2.01, dur) * np.exp(-t / 0.50)
         + 0.20 * sine(freq * 2.99, dur) * np.exp(-t / 0.28)
         + 0.08 * sine(freq * 4.16, dur) * np.exp(-t / 0.14))
    return x * np.exp(-t / 0.68) * gain


def bar_envelope(gains, smooth_sec=0.38):
    """Circular phrase-swell envelope, one gain per bar, click-free seam."""
    env = np.repeat(np.asarray(gains, dtype=np.float64), int(round(BAR * SR)))
    if len(env) < N:
        env = np.pad(env, (0, N - len(env)), mode="edge")
    env = env[:N]
    width = max(3, int(round(smooth_sec * SR)))
    if width % 2 == 0:
        width += 1
    kernel = np.ones(width) / width
    pad = width // 2
    padded = np.concatenate([env[-pad:], env, env[:pad]])
    return np.convolve(padded, kernel, mode="valid")[:N, None]


def vast_reverb(send, wet_gain=0.075, decay=4.2):
    """Circular abyss hall: darker and slower than the title hall.

    This is the space-graveyard keeper: distant choir, groans, radio and
    glass keep sounding after the note that made them has gone.
    """
    ir_len = int(decay * SR)
    t = np.arange(ir_len) / SR
    ir = np.column_stack([
        lp(rng.standard_normal(ir_len), 2100) * np.exp(-t / 1.08),
        lp(rng.standard_normal(ir_len), 1700) * np.exp(-t / 1.18),
    ])
    predelay = int(0.09 * SR)
    ir[:predelay] = 0.0
    attack = int(0.05 * SR)
    ir[predelay:predelay + attack] *= np.linspace(0, 1, attack)[:, None]
    out = np.zeros_like(send)
    for ch in range(2):
        spec = np.fft.rfft(send[:, ch]) * np.fft.rfft(ir[:, ch], N)
        out[:, ch] = np.fft.irfft(spec, N)
    rms = float(np.sqrt(np.mean(out ** 2))) + 1e-9
    return out / rms * wet_gain


def long_echo(send):
    """Circular long taps under the dotted delay: cold space answering."""
    return (np.roll(send, int(round(1.5 * BEAT * SR)), axis=0) * 0.105
            + np.roll(send, int(round(3.0 * BEAT * SR)), axis=0) * 0.055)


def wow_flutter_periodic(stereo, depth=0.0035, cycles=7, phase=0.0):
    """Tape wobble with integer cycles per loop, so the seam is exact."""
    t = np.arange(N) / N
    offset = depth * SR * np.sin(2 * np.pi * cycles * t + phase) \
        + 0.0012 * SR * np.sin(2 * np.pi * 104 * t + 1.3)
    idx = (np.arange(N) + offset) % N
    i0 = np.floor(idx).astype(int)
    frac = (idx - i0)[:, None]
    i1 = (i0 + 1) % N
    return stereo[i0] * (1 - frac) + stereo[i1] * frac


def tape_layer_circular():
    """Hiss/crackle bed generated circularly (FFT-filtered, wrapped pops)."""
    noise = rng.standard_normal((N, 2))
    freqs = np.fft.rfftfreq(N, 1 / SR)
    hiss_gain = 1.0 - np.exp(-(freqs / 3200.0) ** 2)
    rumble_gain = np.exp(-(freqs / 420.0) ** 2)
    spec = np.fft.rfft(noise, axis=0)
    x = np.fft.irfft(spec * hiss_gain[:, None], N, axis=0) * 0.010
    x += np.fft.irfft(spec * rumble_gain[:, None], N, axis=0) * 0.006
    for _ in range(340):
        si = int(rng.integers(0, N))
        ln = int(rng.integers(20, 260))
        pop = rng.standard_normal(ln) * np.exp(-np.arange(ln) / (ln * 0.25))
        g = float(rng.uniform(0.02, 0.13))
        ch = int(rng.integers(0, 2))
        idx = (si + np.arange(ln)) % N
        x[idx, ch] += pop * g
        x[idx, 1 - ch] += pop * g * 0.5
    return x


def master_circular(mix, drive=0.85, ceiling=0.89, target_rms=None):
    """render_music.master with a periodic compressor envelope.

    The shared master's one-pole envelope starts from zero, which can
    make the first loop sample jump against the settled final sample.
    Running the envelope over three loop copies and taking the middle
    gives the same compression with an exact seam.
    """
    from scipy import signal as _signal
    spec = np.fft.rfft(mix, axis=0)
    freqs = np.fft.rfftfreq(N, 1 / SR)

    def shelf(fc, db, kind):
        x = np.log2(np.maximum(freqs, 1.0) / fc)
        curve = 1.0 / (1.0 + np.exp(-x * 2.2))
        if kind == "low":
            curve = 1.0 - curve
        return 10.0 ** (db / 20.0 * curve)

    eq = shelf(55, -2.5, "low") * shelf(320, -1.2, "low")
    eq = eq * shelf(3400, 1.4, "high") * shelf(7200, -1.6, "high")
    eq = eq * (1.0 - np.exp(-(freqs / 28.0) ** 2))
    mix = np.fft.irfft(spec * eq[:, None], N, axis=0)
    level = np.max(np.abs(mix), axis=1)
    triple = np.concatenate([level, level, level])
    a_atk = np.exp(-1.0 / (0.008 * SR))
    a_rel = np.exp(-1.0 / (0.16 * SR))
    env_rel = _signal.lfilter([1 - a_rel], [1, -a_rel], triple)[N:2 * N]
    env_atk = _signal.lfilter([1 - a_atk], [1, -a_atk], triple)[N:2 * N]
    env = np.maximum(env_rel, env_atk * 0.85)
    over = np.maximum(env / 0.20, 1.0)
    mix = mix * (over ** -0.5)[:, None] * 1.35
    y = np.tanh(mix * drive) / np.tanh(drive)
    if target_rms:
        rms = float(np.sqrt(np.mean(y ** 2)))
        y = y * (target_rms / max(rms, 1e-9))
    peak = np.max(np.abs(y))
    if peak > ceiling:
        y = y * (ceiling / peak)
    return y


def render_stems():
    S = {k: buf() for k in (
        "march", "march_surge", "march_boss", "clanks", "timpani", "fx",
        "bass", "pads", "choir_clean", "choir_warped", "organ",
        "strings_sustain", "strings_ostinato", "brass",
        "theme_piano", "theme_strings", "theme_domra", "theme_choir",
        "theme_brass", "theme_glass", "counter", "groans", "radio",
        "sonar", "siren")}

    ostinato = [0, 2, 1, 2, 0, 3, 2, 1]

    for bar in range(BARS):
        name, root, chord = PROG[bar]
        bt = bar * BAR
        second = bar >= 4
        next_root = PROG[(bar + 1) % BARS][1]

        # --- Half-time post-Soviet march.  Still no Zone 1 dance engine:
        #     deep kick, field drum, timpani, dragging ghost strokes.
        add_wrap(S["march"], bt, deep_march_kick(0.98))
        add_wrap(S["march"], bt + BEAT, field_drum(0.32))
        add_wrap(S["march"], bt + 2 * BEAT, field_drum(0.66, deep=True))
        add_wrap(S["march"], bt + 3.5 * BEAT, deep_march_kick(0.58))
        for s16 in (6, 14):
            add_wrap(S["march"], bt + s16 * BEAT / 4 + 0.012,
                     field_drum(vel(0.17, 0.25)))
        add_wrap(S["timpani"], bt, timpani(root * 2, 0.54))
        add_wrap(S["timpani"], bt + 2.5 * BEAT, timpani(root * 1.5, 0.42))
        if bar in (3, 7):
            for i in range(6):
                add_wrap(S["march"], bt + (3.0 + i / 6) * BEAT,
                         field_drum(0.19 + 0.075 * i))
            add_wrap(S["clanks"], bt + 3.5 * BEAT,
                     chain_rattle(0.45, 0.16), pan=0.3)
            for i in range(4):  # plate ratchet into the next phrase
                add_wrap(S["clanks"], bt + (3.5 + i * 0.125) * BEAT,
                         metal_hit(PLATES[(bar + i) % len(PLATES)] * 2,
                                   0.24, 0.10 + 0.025 * i, bright=1.45),
                         pan=-0.35 + 0.23 * i)

        # --- Surge doubles the march step; boss keeps crane identity.
        for s8 in range(8):
            if s8 % 2 == 1:
                add_wrap(S["march_surge"], bt + s8 * BEAT / 2 + human(4),
                         field_drum(vel(0.36, 0.2)))
        add_wrap(S["march_surge"], bt + 1.5 * BEAT, deep_march_kick(0.52))
        for beat in (1, 3):
            add_wrap(S["clanks"], bt + beat * BEAT + human(3),
                     metal_hit(PLATES[(bar + beat) % len(PLATES)], 0.52,
                               vel(0.32)),
                     pan=-0.2 if beat == 1 else 0.2)
        if second:
            for s16 in (3, 11):
                add_wrap(S["clanks"], bt + s16 * BEAT / 4 + human(4),
                         metal_hit(PLATES[(bar + s16) % len(PLATES)] * 2,
                                   0.24, vel(0.11, 0.3), bright=1.4),
                         pan=float(rng.uniform(-0.5, 0.5)))
        for beat in (1.5, 3.5):
            add_wrap(S["march_boss"], bt + beat * BEAT,
                     metal_hit(73.42, 0.82, 0.47, bright=0.75),
                     pan=-0.25 if beat < 2 else 0.25)
            add_wrap(S["march_boss"], bt + beat * BEAT,
                     chain_rattle(0.35, 0.13, rate=30.0), pan=0.2)
        add_wrap(S["march_boss"], bt + 0.5 * BEAT, deep_march_kick(0.62))
        if bar % 2 == 1:
            for i, f in enumerate((146.8, 130.8, 110.0, 87.3)):
                add_wrap(S["march_boss"], bt + (3.0 + i * 0.25) * BEAT,
                         tom(f, 0.44))
        if bar in (0, 4):
            add_wrap(S["siren"], bt + 0.4, siren(BAR * 0.92, 0.056), pan=-0.35)
            add_wrap(S["fx"], bt, crash(0.10), pan=0.25)
            add_wrap(S["fx"], bt, metal_hit(73.42, 1.1, 0.28, bright=0.7))
        if bar == 7:
            add_wrap(S["fx"], bt + 2 * BEAT, riser(0.13))

        # --- Moving bass: sub root, cello root/fifth, approach note.
        add_wrap(S["bass"], bt,
                 sine(root, BAR * 1.02) * env_adsr(BAR * 1.02, 0.08,
                                                    release=0.12),
                 gain=0.20)
        add_wrap(S["bass"], bt, cello_note(root * 2, BEAT * 1.95, 0.31))
        add_wrap(S["bass"], bt + BEAT, cello_note(root * 2, BEAT * 0.92, 0.19))
        add_wrap(S["bass"], bt + 2 * BEAT, cello_note(root * 3, BEAT * 0.95, 0.23))
        add_wrap(S["bass"], bt + 3 * BEAT, cello_note(root * 2, BEAT * 0.48, 0.21))
        approach = next_root * 2 * 2 ** (-1 / 12)
        add_wrap(S["bass"], bt + 3.5 * BEAT,
                 cello_note(approach, BEAT * 0.48, 0.20))

        # --- Full harmony: title pads/clean choir plus warped choir,
        #     reed organ, sustained strings and brass choir.  The clean
        #     layer carries the game DNA; the warped layer corrupts it.
        for i, fq in enumerate(chord):
            pan = (-0.55, -0.2, 0.2, 0.55)[i]
            add_wrap(S["pads"], bt, pad_note(fq / 2, BAR * 1.04, 0.047), pan=pan)
            add_wrap(S["choir_clean"], bt,
                     choir_note(fq / 2, BAR * 1.04, 0.068), pan=-pan)
            if second:
                add_wrap(S["choir_clean"], bt,
                         choir_note(fq, BAR * 1.04, 0.030), pan=pan * 0.6)
            add_wrap(S["choir_warped"], bt,
                     warped_choir(fq / 2, BAR * 1.04, 0.092), pan=pan)
            if second:  # semitone-wrong state choir, quietly underneath
                add_wrap(S["choir_warped"], bt,
                         warped_choir(fq / 2 * 2 ** (1 / 12), BAR * 1.04,
                                      0.027, cents=-38),
                         pan=-pan * 0.7)
            add_wrap(S["organ"], bt, reed_organ(fq / 2, BAR * 1.02, 0.042),
                     pan=-pan)
            add_wrap(S["strings_sustain"], bt,
                     string_note(fq / 2, BAR * 1.02, 0.056, fc=1500),
                     pan=-pan * 0.8)
        add_wrap(S["organ"], bt, reed_organ(root * 2, BAR * 1.02, 0.050))

        # Brass choir: long sagging chord tones, phrase-top title stabs.
        add_wrap(S["brass"], bt, rusted_brass(chord[0], BEAT * 1.95, 0.135),
                 pan=-0.15)
        add_wrap(S["brass"], bt, rusted_brass(chord[1], BEAT * 1.95, 0.095),
                 pan=0.15)
        add_wrap(S["brass"], bt + 2 * BEAT,
                 rusted_brass(chord[2], BEAT * 1.95, 0.115), pan=0.12)
        if bar in (0, 4):
            add_wrap(S["brass"], bt,
                     brass_stab([chord[0] / 2, chord[2] / 2, chord[0], chord[1]],
                                BEAT * 3.2, 0.062))
        if bar == 7:
            add_wrap(S["brass"], bt + 3 * BEAT,
                     brass_stab([A3, Cs4, E4], BEAT * 1.25, 0.060))
        if second:
            for beat in (1.5, 3.5):
                for fq in chord:
                    add_wrap(S["brass"], bt + beat * BEAT,
                             rusted_brass(fq, 0.42, 0.052, sag=0.07))

        # Slow detuned-string ostinato for surge/boss: movement without
        # returning to Zone 1's clean 16th trance engine.
        for s8, idx in enumerate(ostinato):
            add_wrap(S["strings_ostinato"], bt + s8 * BEAT / 2 + human(3),
                     detuned_string(chord[idx], 0.24, vel(0.047), fc=1450),
                     pan=-0.28 if s8 % 2 == 0 else 0.28)
            if s8 % 2 == 1:
                add_wrap(S["strings_ostinato"], bt + s8 * BEAT / 2,
                         sine(chord[3] * 2, 0.26)
                         * env_adsr(0.26, 0.04, decay_tau=0.11, sustain=0.35),
                         pan=0.38, gain=0.013)

        # --- Haunting graveyard ambience in every variant.
        if bar in (0, 4):
            add_wrap(S["groans"], bt + 0.3, hull_groan(2.6, 0.30, f0=73.42))
        if bar in (2, 6):
            add_wrap(S["groans"], bt + 1.05, hull_groan(2.2, 0.22, f0=61.74),
                     pan=-0.3)
        if bar in (1, 5):
            add_wrap(S["radio"], bt + 2.2 * BEAT, shortwave(0.95, 0.17),
                     pan=0.55)
        if bar == 7:
            add_wrap(S["radio"], bt + 0.5 * BEAT, shortwave(1.15, 0.14),
                     pan=-0.5)

    # --- Overarching theme, stated plainly and in several voices.
    for bar, beat, f, beats in THEME:
        at = bar * BAR + beat * BEAT
        dur = beats * BEAT + 0.95
        # One wrong ghost in the corrupted Eb phrase; the lead note itself
        # is never removed, so the theme remains unmistakable.
        wrong = 1.0 if (bar == 5 and beat == 2.0) else 0.0
        add_wrap(S["theme_piano"], at,
                 broken_piano(f, dur, 0.185, wrong=wrong), pan=-0.12)
        add_wrap(S["theme_piano"], at, piano_note(f, dur, 0.072), pan=-0.08)
        add_wrap(S["theme_strings"], at,
                 string_note(f / 2, beats * BEAT * 0.98, 0.088, fc=1500),
                 pan=0.28)
        add_wrap(S["theme_strings"], at,
                 detuned_string(f, beats * BEAT * 0.92, 0.040, fc=1700),
                 pan=-0.30)
        add_wrap(S["theme_domra"], at,
                 domra(f, beats * BEAT * 0.98, 0.078), pan=0.18)
        add_wrap(S["theme_choir"], at,
                 warped_choir(f / 2, dur, 0.072), pan=0.34)
        add_wrap(S["theme_choir"], at,
                 choir_note(f / 2, dur, 0.042), pan=-0.34)
        add_wrap(S["theme_brass"], at,
                 rusted_brass(f / 2, beats * BEAT * 0.96, 0.082), pan=0.05)
        if bar in (0, 4, 5):
            add_wrap(S["theme_glass"], at, glass_note(f, 2.0, 0.052),
                     pan=-0.42 + 0.14 * beat)

    # Fragment figure sparkle at the two Dm phrase tops: D-F-A-D.
    for bar in (0, 4):
        for i, f in enumerate((D5, F5, A5, D6)):
            add_wrap(S["theme_glass"], bar * BAR + i * 0.5 * BEAT,
                     glass_note(f, 2.2, 0.045), pan=-0.45 + 0.30 * i)

    # --- Counter-melody answers.
    for bar, beat, f, beats in COUNTER:
        at = bar * BAR + beat * BEAT + human(4)
        add_wrap(S["counter"], at, broken_piano(f, 1.55, 0.105), pan=0.16)
        add_wrap(S["counter"], at, domra(f, beats * BEAT * 0.98, 0.064),
                 pan=-0.20)
        add_wrap(S["counter"], at,
                 detuned_string(f / 2, beats * BEAT * 0.95, 0.048, fc=1300),
                 pan=0.30)

    # Funeral tolling and sonar answers leave cold space between notes.
    for bar in (0, 4):
        add_wrap(S["theme_piano"], bar * BAR,
                 broken_piano(PROG[bar][1] * 4, 2.7, 0.145), pan=0.10)
    for bar, beat, f, gain, pan in SONAR_ANSWERS:
        add_wrap(S["sonar"], bar * BAR + beat * BEAT,
                 sonar(f, 1.8, gain), pan=pan)

    # Phrase development inside the loop: statement, build, strip back
    # to the haunted choir in bar 7 (index 6), then lift into the seam.
    S["march"] *= bar_envelope([0.55, 0.82, 1.0, 1.05, 1.10, 1.05, 0.72, 1.16])
    S["march_surge"] *= bar_envelope([0.45, 0.75, 1.0, 1.05, 1.12, 1.08, 0.70, 1.18])
    S["brass"] *= bar_envelope([0.72, 0.82, 0.92, 1.0, 1.16, 1.22, 0.86, 1.28])
    S["counter"] *= bar_envelope([0.30, 0.72, 0.82, 1.0, 0.82, 1.0, 0.68, 1.12])
    S["choir_warped"] *= bar_envelope([1.12, 1.0, 0.96, 0.92, 1.0, 1.12, 1.24, 0.98])
    S["theme_piano"] *= bar_envelope([1.0, 0.96, 1.0, 0.92, 1.06, 1.0, 0.96, 0.92])
    return S


def build_variants(S):
    tape = tape_layer_circular()

    # Tape damage is seasoning over a full score now, not the score.
    S["theme_piano"] = wow_flutter_periodic(S["theme_piano"], 0.0036, 7, 0.0)
    S["counter"] = wow_flutter_periodic(S["counter"], 0.0030, 8, 0.7)
    S["choir_warped"] = wow_flutter_periodic(S["choir_warped"], 0.0032, 6, 1.4)
    S["brass"] = wow_flutter_periodic(S["brass"], 0.0024, 9, 2.1)
    S["organ"] = wow_flutter_periodic(S["organ"], 0.0034, 7, 2.8)
    S["theme_domra"] = wow_flutter_periodic(S["theme_domra"], 0.0016, 11, 0.4)
    S["theme_strings"] = wow_flutter_periodic(S["theme_strings"], 0.0018, 9, 1.1)

    delay_send = (S["theme_piano"] * 0.85 + S["theme_glass"] * 0.90
                  + S["counter"] * 0.45 + S["radio"] * 0.65
                  + S["sonar"] * 0.80)
    wet_delay = dotted_delay(delay_send, wet_gain=0.155, feedback=0.46)
    wet_echo = long_echo(delay_send)
    wet_hall = reverb(S["pads"] * 0.80 + S["choir_clean"] * 0.70
                      + S["theme_strings"] * 0.70 + S["brass"] * 0.62
                      + S["theme_piano"] * 0.45,
                      wet_gain=0.066, decay=2.6)
    wet_abyss = vast_reverb(S["choir_warped"] * 0.90 + S["theme_choir"] * 0.80
                            + S["groans"] * 0.70 + S["radio"] * 0.50
                            + S["theme_glass"] * 0.60 + S["sonar"] * 0.45,
                            wet_gain=0.078)

    wide = {
        "pads", "choir_clean", "choir_warped", "organ", "strings_sustain",
        "strings_ostinato", "brass", "theme_piano", "theme_strings",
        "theme_domra", "theme_choir", "theme_brass", "theme_glass",
        "counter", "sonar",
    }

    def mix(layers, delay_g=1.0, echo_g=1.0, hall_g=1.0, abyss_g=1.0,
            tape_g=1.0, target_rms=0.155):
        m = np.zeros((N, 2))
        for name, gain in layers:
            layer = S[name] * gain
            if name in wide:
                mid = (layer[:, 0] + layer[:, 1]) * 0.5
                side = (layer[:, 0] - layer[:, 1]) * 0.5 * 1.62
                layer = np.column_stack([mid + side, mid - side])
            m += layer
        m += (wet_delay * delay_g + wet_echo * echo_g + wet_hall * hall_g
              + wet_abyss * abyss_g + tape * tape_g)
        return master_circular(m, target_rms=target_rms)

    v = {}
    # Sparse is fuller harmonically than v2, but still cold and spacious:
    # long theme notes, distant choir, groans/radio/sonar, minimal march.
    v["fleet_sparse"] = mix([
        ("theme_piano", 1.16), ("theme_glass", 1.0), ("theme_choir", 0.78),
        ("theme_strings", 0.52), ("pads", 0.96), ("choir_clean", 0.82),
        ("choir_warped", 0.98), ("organ", 0.78), ("strings_sustain", 0.68),
        ("bass", 0.56), ("counter", 0.28), ("groans", 1.16),
        ("radio", 1.16), ("sonar", 1.10), ("timpani", 0.30),
        ("march", 0.16),
    ], delay_g=1.35, echo_g=1.30, hall_g=1.25, abyss_g=1.48,
        tape_g=1.25, target_rms=0.085)
    v["fleet_groove"] = mix([
        ("march", 1.0), ("timpani", 0.76), ("bass", 1.05),
        ("theme_piano", 0.96), ("theme_strings", 0.86),
        ("theme_domra", 0.58), ("theme_choir", 0.66), ("theme_glass", 0.66),
        ("pads", 1.0), ("choir_clean", 0.88), ("choir_warped", 0.96),
        ("organ", 0.82), ("strings_sustain", 0.86), ("brass", 0.82),
        ("counter", 0.56), ("clanks", 0.42), ("groans", 0.56),
        ("radio", 0.72), ("sonar", 0.66),
    ], delay_g=1.0, echo_g=0.92, hall_g=1.0, abyss_g=1.08,
        tape_g=1.0, target_rms=0.155)
    v["fleet_surge"] = mix([
        ("march", 1.05), ("march_surge", 1.0), ("timpani", 0.86),
        ("bass", 1.10), ("theme_piano", 0.72), ("theme_strings", 1.06),
        ("theme_domra", 1.0), ("theme_choir", 0.82), ("theme_brass", 0.72),
        ("theme_glass", 0.70), ("pads", 1.05), ("choir_clean", 0.96),
        ("choir_warped", 1.10), ("organ", 0.90),
        ("strings_sustain", 0.96), ("strings_ostinato", 0.96),
        ("brass", 1.10), ("counter", 0.96), ("clanks", 0.82),
        ("fx", 1.0), ("groans", 0.46), ("radio", 0.56), ("sonar", 0.52),
    ], delay_g=0.90, echo_g=0.82, hall_g=1.06, abyss_g=1.02,
        tape_g=0.90, target_rms=0.175)
    v["fleet_boss"] = mix([
        ("march", 1.10), ("march_surge", 0.86), ("march_boss", 1.06),
        ("timpani", 1.0), ("bass", 1.18), ("theme_piano", 0.66),
        ("theme_strings", 1.0), ("theme_domra", 0.86),
        ("theme_choir", 1.0), ("theme_brass", 1.0), ("theme_glass", 0.56),
        ("pads", 1.10), ("choir_clean", 1.02), ("choir_warped", 1.26),
        ("organ", 1.0), ("strings_sustain", 1.0),
        ("strings_ostinato", 0.86), ("brass", 1.36), ("counter", 0.82),
        ("siren", 1.0), ("clanks", 0.96), ("fx", 1.0),
        ("groans", 0.62), ("radio", 0.46), ("sonar", 0.42),
    ], delay_g=0.86, echo_g=0.78, hall_g=1.12, abyss_g=1.18,
        tape_g=1.05, target_rms=0.190)
    return v


def main():
    here = os.path.dirname(os.path.abspath(__file__))
    assets = os.path.join(os.path.dirname(here), "assets")
    os.makedirs(assets, exist_ok=True)
    print(f"Zone 2 v3 fuller haunted theme score: {BARS} bars @ {BPM} "
          f"BPM = {N/SR:.6f}s loop, {N} frames")
    S = render_stems()
    for name, stem in S.items():
        print(f"  stem {name:18s} rms={np.sqrt(np.mean(stem**2)):.4f} "
              f"peak={np.max(np.abs(stem)):.3f}")
    variants = build_variants(S)

    # Encode and verify in a temp directory first; only replace the game
    # assets after every loop passes length/peak/seam checks.
    with tempfile.TemporaryDirectory(prefix="starfall-z2-v3-") as tmp:
        paths = {}
        for name, data in variants.items():
            paths[name] = encode_ogg(tmp, f"music_{name}", data, quality=7)
        print("--- verify (decoded OGG) ---")
        for name, path in paths.items():
            verify_music(f"music_{name}", path)
        for name, path in paths.items():
            shutil.copyfile(path, os.path.join(assets, f"music_{name}.ogg"))
    print("Zone 2 v3 verified and installed: exact loop length, "
          "peak <= 0.95, seam < 1.")


if __name__ == "__main__":
    main()
