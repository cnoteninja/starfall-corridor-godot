#!/usr/bin/env python3
"""Starfall Corridor Zone 2 — DERELICT FLEET audio (Dec 24, 2026).

Graveyard of dead ships: teal/rust industrial. Same synthesis family,
tempo, key and mastering chain as render_music.py (124 BPM, Dm-Bb-Gm-A,
8-bar loops, wrap-rendered tails/delay/reverb, FFT EQ + bus compression
+ tanh + RMS target), re-voiced for the fleet:

  music_fleet_sparse.ogg  calm: sonar pings, hull groans, detuned piano
                          "derelict motif" (descending A-F-E-D, distinct
                          from Zone 1's rising fragment figure), low
                          string drone. RMS matched to music_intro.wav.
  music_fleet_groove.ogg  combat groove: industrial clank percussion
                          (inharmonic hull-plate hits), detuned string
                          ostinato, sonar, low pulse bass, sparse motif.
                          RMS matched to music_groove.wav.
  music_fleet_surge.ogg   full/surge: denser metallic drums, 16th bass,
                          brass stabs, choir tension (semitone rub),
                          16th subdivision feel. RMS = music_full.wav.
  music_fleet_boss.ogg    Salvage Baron: magnet-crane industrial rhythm
                          (offbeat double-kick + crane clanks), alarm
                          tritone motif, dissonant brass, driving 16ths.
                          RMS matched to music_boss.wav.

Plus Zone 2 SFX one-shots (sfx_z2_*.ogg) built with the render_sfx.py
layered transient/body/tail + shared hall approach.

All music loops are exactly N=682839 frames (15.483871 s) so they phase-
lock with the Zone 1 loops for bar-boundary crossfades. Verification
(decode length / RMS / peak / loop seam vs p99.9 slope) runs at the end
of main() and asserts peak <= 0.95 and seam ratio < 1.

Usage: python3 tools/render_zone2_audio.py
"""
import os
import subprocess
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from render_music import (SR, BPM, BEAT, BAR, BARS, N, CHORDS, ROOTS,
                          buf, add as add_wrap, tarr, lp, hp, bp, saw, sine,
                          env_adsr, noise, microfade, human, vel,
                          kick, hat, clap, tom, crash, riser, timpani,
                          bass_note, string_note, cello_note, pad_note,
                          choir_note, brass_stab, piano_note, arp_pluck,
                          pump_env, dotted_delay, reverb, master, write_wav)
from render_sfx import buf as sfx_buf, add as sfx_add, finish, sweep_saw, boom

rng = np.random.default_rng(20261224)

# Note frequencies (equal temperament, A4=440)
def nf(semi_from_a4):
    return 440.0 * 2.0 ** (semi_from_a4 / 12.0)

D3, Eb3, E3, F3, G3, A3, Bb3, C4 = (nf(-19), nf(-18), nf(-17), nf(-16),
                                    nf(-14), nf(-12), nf(-11), nf(-9))
Cs4, D4, E4, F4, G4, A4, Bb4, C5 = (nf(-8), nf(-7), nf(-5), nf(-4),
                                    nf(-2), nf(0), nf(1), nf(3))
Cs5, D5, Eb5, E5, F5, G5, A5, Bb5, D6 = (nf(4), nf(5), nf(6), nf(7), nf(8),
                                         nf(10), nf(12), nf(13), nf(17))


# ------------------------------------------------------------------ voices
def metal_hit(base=196.0, dur=0.55, gain=1.0, bright=1.0):
    """Hull-plate clank: inharmonic partials sagging slightly + noise bite
    + low thump. The Zone 2 percussion voice (plates, clamps, crane)."""
    t = tarr(dur)
    x = np.zeros(len(t))
    for ratio, g, tau in ((1.0, 0.55, 0.16), (1.48, 0.34, 0.11),
                          (2.09, 0.30, 0.09), (2.94, 0.20, 0.06),
                          (4.21, 0.13, 0.04), (5.83, 0.07, 0.025)):
        f = base * ratio
        x += g * sine(f, dur, slide_to=f * 0.965) * np.exp(-t / tau)
    bite = bp(noise(min(dur, 0.14)), 700 * bright, 5200 * bright)
    x[:len(bite)] += microfade(bite, ms=2.0) * np.exp(-tarr(len(bite) / SR) / 0.02) * 0.55
    x += 0.5 * sine(base * 0.5, dur, slide_to=base * 0.34) * np.exp(-t / 0.11)
    return microfade(np.tanh(x * 1.35), ms=2.5) * gain


def chain_rattle(dur=0.4, gain=1.0, rate=26.0):
    """Loose chain / debris rattle: jittered micro clanks."""
    x = np.zeros(int(dur * SR))
    n_hits = max(3, int(dur * rate))
    for i in range(n_hits):
        at = (i + float(rng.uniform(0.0, 0.8))) / rate
        if at >= dur - 0.05:
            break
        f = float(rng.uniform(1500, 4200))
        seg = sine(f, 0.07, slide_to=f * 0.92) * np.exp(-tarr(0.07) / 0.016)
        bite = microfade(bp(noise(0.04), 1800, 7500)
                         * np.exp(-tarr(0.04) / 0.009), ms=1.5) * 0.7
        seg[:len(bite)] += bite
        si = int(at * SR)
        end = min(len(x), si + len(seg))
        x[si:end] += seg[:end - si] * float(rng.uniform(0.35, 1.0))
    return x * np.exp(-tarr(dur) / (dur * 0.75)) * gain


def sonar(freq=880.0, dur=1.5, gain=1.0):
    """Sonar ping: pure sine + faint octave, long clean decay (delay-fed)."""
    t = tarr(dur)
    x = sine(freq, dur) + 0.22 * sine(freq * 2.005, dur) * np.exp(-t / 0.4)
    x = x + 0.08 * sine(freq * 0.5, dur) * np.exp(-t / 0.8)
    return x * np.exp(-t / 0.42) * gain


def detuned_string(freq, dur, gain=1.0, fc=1500):
    """String ostinato voice, wider detune (+-14 cents) than Zone 1: the
    fleet's strings are out of tune because nobody maintains them."""
    x = (saw(freq, dur, -14, vib_hz=4.7, vib_amt=0.004)
         + saw(freq, dur, +11, vib_hz=5.3, vib_amt=0.004)
         + 0.5 * saw(freq, dur, -3, vib_hz=5.0, vib_amt=0.003))
    x = lp(x, fc)
    e = env_adsr(dur, 0.03, decay_tau=0.20, sustain=0.38, release=0.05)
    return x * e * gain


def detuned_piano(freq, dur=1.6, gain=1.0):
    """Piano with a +9-cent ghost string: derelict upright in a dead hull."""
    return piano_note(freq, dur, gain) + piano_note(freq * 2 ** (9 / 1200),
                                                    dur, gain * 0.45)


def hull_groan(dur=2.2, gain=1.0, f0=78.0):
    """Stressed hull metal: low pitch sag + irregular creak AM + band noise."""
    t = tarr(dur)
    swell = np.sin(np.pi * np.clip(t / dur, 0, 1)) ** 1.5
    creak = 0.65 + 0.35 * np.sin(2 * np.pi * (2.1 * t + 0.6 * np.sin(2 * np.pi * 0.43 * t)))
    body = sine(f0, dur, slide_to=f0 * 0.64) * 0.8
    body = body + lp(saw(f0 * 1.5, dur, -18) + saw(f0 * 1.5, dur, +15), 420) * 0.35
    body = body + bp(noise(dur), 240, 1100) * 0.16
    return body * swell * creak * gain


def alarm_note(freq, dur=0.34, gain=1.0):
    """Boss alarm voice: bandpassed detuned saws + sine core, bark envelope.
    Musical (Dm tritone pair), not a raw klaxon square."""
    x = (saw(freq, dur, -8) + saw(freq, dur, +8) + 0.8 * sine(freq, dur))
    x = bp(x, 650, 2600) + 0.5 * lp(x, 900)
    e = env_adsr(dur, 0.012, decay_tau=0.13, sustain=0.35, release=0.05)
    return microfade(x * e, ms=3.0) * gain


def servo(dur=0.4, f0=320.0, f1=760.0, gain=1.0):
    """Servo whir: sweeping saw with gear-tooth AM + band noise."""
    t = tarr(dur)
    am = 0.72 + 0.28 * np.sin(2 * np.pi * 47 * t)
    x = sweep_saw(f0, f1, dur, 1400, 3200) * am
    x = x + bp(noise(dur), 900, 3800) * 0.35
    return x * env_adsr(dur, 0.03, decay_tau=dur * 0.7, sustain=0.55,
                        release=0.06) * gain


# ------------------------------------------------------------------ stems
# Derelict motif: descending, hollow (bar, beat, freq). Zone 1's fragment
# figure rises D-F-A; the fleet answers A-F-E-D and never resolves upward.
MOTIF = [
    (0, 1.0, A4), (0, 2.5, F4), (0, 3.5, E4),
    (1, 1.0, D4), (1, 3.0, F4),
    (2, 1.0, G4), (2, 2.5, Bb4), (2, 3.5, A4),
    (3, 1.0, E4), (3, 3.0, Cs4),
    (4, 1.0, A4), (4, 2.5, D5), (4, 3.5, C5),
    (5, 1.0, Bb4), (5, 3.0, A4),
    (6, 1.0, G4), (6, 2.5, F4), (6, 3.5, E4),
    (7, 1.0, E4), (7, 2.5, A4),
]
# Sonar answers in the gaps (bar, beat, freq, gain, pan)
SONAR = [
    (0, 3.0, A5, 0.085, 0.45), (2, 3.0, D6, 0.07, -0.5),
    (3, 3.5, A5, 0.08, 0.3), (4, 3.0, A5, 0.085, -0.45),
    (6, 0.5, F5 * 2, 0.06, 0.55), (7, 3.5, D6, 0.075, -0.3),
]
# Plate pitches for clank percussion (Dm family, detuned by metal_hit sag)
PLATES = [146.83, 174.61, 220.0, 130.81, 196.0, 164.81]


def render_stems():
    S = {k: buf() for k in (
        "drums_groove", "drums_surge", "drums_boss", "clanks", "bass_pulse",
        "bass16", "strings", "pads", "brass", "motif", "sonar", "groans",
        "timpani", "alarm", "fx", "arp")}
    ost = [0, 2, 0, 1, 0, 2, 3, 2]           # distinct from Zone 1 ostinato
    bass_pat = [0, -1, 0, 12, -1, 0, 10, -1]  # pulse with holes (8ths)
    bass16_pat = [0, 0, 12, 0, 0, 0, 12, 0, 0, 0, 12, 0, 10, 0, 12, 15]
    bass16_pat2 = [0, 0, 12, 0, 0, 3, 12, 0, 0, 0, 12, 0, 8, 10, 12, 12]

    for bar in range(BARS):
        ci = bar % 4
        chord = CHORDS[ci]
        root = ROOTS[ci]
        bt = bar * BAR
        second = bar >= 4

        # --- drums groove: four-on-floor kick, plate clanks on 2 & 4,
        #     metallic ghost ticks, chain rattle tail on bar 4/8
        for beat in range(4):
            add_wrap(S["drums_groove"], bt + beat * BEAT, kick(0.80))
            add_wrap(S["drums_groove"], bt + (beat + 0.5) * BEAT + human(3),
                     hat(True, vel(0.11)), pan=0.14)
        for beat in (1, 3):
            plate = PLATES[(bar * 2 + beat) % len(PLATES)]
            add_wrap(S["clanks"], bt + beat * BEAT + human(2),
                     metal_hit(plate, 0.5, vel(0.34)), pan=-0.18 if beat == 1 else 0.18)
            add_wrap(S["drums_groove"], bt + beat * BEAT, clap(vel(0.16)), pan=0.05)
        for s16 in (3, 7, 11, 14):  # ghost plate ticks between beats
            add_wrap(S["clanks"], bt + s16 * BEAT / 4 + human(4),
                     metal_hit(PLATES[(bar + s16) % len(PLATES)] * 2, 0.22,
                               vel(0.10, 0.3), bright=1.4),
                     pan=float(rng.uniform(-0.5, 0.5)))
        if bar in (3, 7):
            add_wrap(S["clanks"], bt + 3.5 * BEAT, chain_rattle(0.45, 0.16),
                     pan=0.3)

        # --- drums surge: denser — 8th metallic hats, claps, extra clanks,
        #     16th ghost kicks in second pass (faster-feeling subdivision)
        for beat in (1, 3):
            add_wrap(S["drums_surge"], bt + beat * BEAT + human(2),
                     clap(vel(0.30)), pan=0.05)
        for s8 in range(8):
            add_wrap(S["drums_surge"], bt + s8 * BEAT / 2 + human(3),
                     hat(False, vel(0.10, 0.2)), pan=-0.12)
            if s8 % 2 == 1:
                add_wrap(S["drums_surge"], bt + s8 * BEAT / 2,
                         metal_hit(PLATES[(bar + s8) % len(PLATES)] * 2, 0.3,
                                   vel(0.13, 0.25), bright=1.3),
                         pan=0.35 if s8 % 4 == 1 else -0.35)
        if second:
            for s16 in (6, 14):
                add_wrap(S["drums_surge"], bt + s16 * BEAT / 4, kick(0.45))
        if bar == 7:  # ratchet fill into the loop top
            for i in range(8):
                add_wrap(S["drums_surge"], bt + (3.0 + i * 0.125) * BEAT,
                         metal_hit(293.66 * (1.0 + 0.06 * i), 0.2,
                                   0.10 + 0.022 * i, bright=1.5),
                         pan=-0.4 + 0.11 * i)
            add_wrap(S["fx"], bt + 2 * BEAT, riser(0.18))

        # --- drums boss: magnet-crane rhythm — offbeat double-kick, crane
        #     grab clanks on the 'and' of 2 and 4, tom-like hull booms
        for beat in range(4):
            add_wrap(S["drums_boss"], bt + (beat + 0.5) * BEAT, kick(0.60))
        for beat in (1.5, 3.5):
            add_wrap(S["drums_boss"], bt + beat * BEAT,
                     metal_hit(98.0, 0.7, 0.42, bright=0.8),
                     pan=-0.25 if beat < 2 else 0.25)
            add_wrap(S["drums_boss"], bt + beat * BEAT,
                     chain_rattle(0.35, 0.13, rate=32.0), pan=0.2)
        if bar % 2 == 1:
            for i, f in enumerate((146.8, 130.8, 110.0, 98.0)):
                add_wrap(S["drums_boss"], bt + (3.0 + i * 0.25) * BEAT,
                         tom(f, 0.42))

        if bar in (0, 4):
            add_wrap(S["fx"], bt, crash(0.11), pan=0.25)
            add_wrap(S["fx"], bt, metal_hit(73.42, 1.1, 0.30, bright=0.7))

        # --- bass: low pulse (groove/sparse) / driving 16ths (surge/boss)
        for s8 in range(8):
            semi = bass_pat[s8]
            if semi >= 0:
                add_wrap(S["bass_pulse"], bt + s8 * BEAT / 2,
                         bass_note(root * 2 ** (semi / 12), BEAT / 2 * 0.95, 0.26))
        pat = bass16_pat2 if second else bass16_pat
        for s16 in range(16):
            add_wrap(S["bass16"], bt + s16 * BEAT / 4,
                     bass_note(root * 2 ** (pat[s16] / 12), BEAT / 4 * 0.94, 0.215))
        for stem in ("bass_pulse", "bass16"):  # sustained sub root
            add_wrap(S[stem], bt,
                     sine(root, BAR) * env_adsr(BAR, 0.05, release=0.1),
                     gain=0.11)

        # --- detuned string ostinato (8ths + off-16th ghost) + cellos
        for s8 in range(8):
            of = chord[ost[s8]] * 2
            pan = -0.28 if s8 % 2 == 0 else 0.28
            add_wrap(S["strings"], bt + s8 * BEAT / 2 + human(3),
                     detuned_string(of, 0.22, vel(0.10)), pan=pan)
            add_wrap(S["strings"], bt + (s8 + 0.5) * BEAT / 2 + human(3),
                     detuned_string(of, 0.18, vel(0.068)), pan=-pan)
        for s8 in range(0, 8, 2):
            add_wrap(S["strings"], bt + s8 * BEAT / 2,
                     cello_note(root * 2, 0.44, 0.19))
        add_wrap(S["strings"], bt + 3 * BEAT, cello_note(root * 3, 0.4, 0.14))

        # --- pads: dark string pad + choir (octave-down weight), whole bar.
        #     Choir tension rub (semitone above root) baked into pads at low
        #     gain; surge/boss mixes raise pads so the rub bites there.
        for i, fq in enumerate(chord):
            pan = (-0.55, -0.2, 0.2, 0.55)[i]
            add_wrap(S["pads"], bt, pad_note(fq / 2, BAR * 1.02, 0.062), pan=pan)
            add_wrap(S["pads"], bt, choir_note(fq / 2, BAR * 1.02, 0.085), pan=-pan)
            if second:
                add_wrap(S["pads"], bt, choir_note(fq, BAR * 1.02, 0.040),
                         pan=pan * 0.6)
        add_wrap(S["pads"], bt, choir_note(chord[0] * 2 ** (1 / 12), BAR * 1.02,
                                           0.030), pan=0.0)

        # --- brass stabs: syncopated, heavier in second pass
        stab_beats = (0.0, 2.5) if not second else (0.0, 1.5, 2.5, 3.5)
        for sb in stab_beats:
            freqs = [chord[0], chord[1], chord[2], chord[3], chord[0] * 2]
            add_wrap(S["brass"], bt + sb * BEAT, brass_stab(freqs, 0.55, 0.10))
        # dissonant brass (tritone stack) — surge/boss colour, bar 4 & 8
        if bar in (3, 7):
            add_wrap(S["brass"], bt + 2 * BEAT,
                     brass_stab([f * 2 * 1.414 for f in chord], 0.7, 0.06))

        # --- timpani march (same family, sparser than Zone 1)
        add_wrap(S["timpani"], bt, timpani(73.4, 0.44))
        add_wrap(S["timpani"], bt + 2 * BEAT, timpani(65.4, 0.36))
        if second:
            add_wrap(S["timpani"], bt + 3.5 * BEAT, timpani(49.0, 0.34))

        # --- arp: sparse metallic plucks (surge subdivision sparkle)
        arp_notes = [chord[3] * 4, chord[2] * 4, chord[1] * 4, chord[2] * 4]
        for s16 in range(0, 16, 2):
            f = arp_notes[(s16 // 2) % len(arp_notes)]
            add_wrap(S["arp"], bt + s16 * BEAT / 4 + human(2),
                     arp_pluck(f, vel(0.040, 0.2)),
                     pan=-0.45 if s16 % 4 == 0 else 0.45)

        # --- boss alarm motif: tritone pair Eb5/A4 on offbeats, bars 2/4/6/8
        #     full pattern; single warning bark on other bars' beat 4.5
        if bar % 2 == 1:
            for i, (beat, f) in enumerate(((0.5, Eb5), (1.5, A4),
                                           (2.5, Eb5), (3.5, A4))):
                add_wrap(S["alarm"], bt + beat * BEAT,
                         alarm_note(f, 0.36, 0.16),
                         pan=-0.3 if i % 2 == 0 else 0.3)
        else:
            add_wrap(S["alarm"], bt + 3.5 * BEAT, alarm_note(Eb5, 0.36, 0.13),
                     pan=0.25)

        # --- hull groans under the sparse/groove layers
        if bar in (0, 4):
            add_wrap(S["groans"], bt + 0.2, hull_groan(2.4, 0.30, f0=82.4))
        if bar in (2, 6):
            add_wrap(S["groans"], bt + 1.0, hull_groan(2.0, 0.22, f0=65.4),
                     pan=-0.3)

    # --- derelict motif (detuned piano, delay-fed in the mix)
    for bar, beat, f in MOTIF:
        add_wrap(S["motif"], bar * BAR + beat * BEAT,
                 detuned_piano(f, 1.7, 0.15), pan=-0.14)
    # --- sonar pings in the gaps
    for bar, beat, f, g, pan in SONAR:
        add_wrap(S["sonar"], bar * BAR + beat * BEAT, sonar(f, 1.6, g), pan=pan)
    return S


def build_variants(S):
    delay_send = (S["motif"] * 0.9 + S["sonar"] * 1.1 + S["pads"] * 0.30
                  + S["brass"] * 0.18)
    wet_delay = dotted_delay(delay_send)
    wet_verb = reverb(S["pads"] * 0.8 + S["brass"] * 0.7 + S["motif"] * 0.6
                      + S["sonar"] * 0.8 + S["clanks"] * 0.35,
                      wet_gain=0.055)

    def mix(layers, pump_depth=0.0, kicks=1, delay_g=1.0, verb_g=1.0,
            target_rms=0.155):
        m = np.zeros((N, 2))
        env = pump_env(pump_depth, kicks) if pump_depth > 0 else None
        for name, gain, pumped in layers:
            layer = S[name] * gain
            if name in ("pads", "strings", "arp", "brass", "motif", "sonar"):
                mid = (layer[:, 0] + layer[:, 1]) * 0.5
                side = (layer[:, 0] - layer[:, 1]) * 0.5 * 1.75
                layer = np.column_stack([mid + side, mid - side])
            if pumped and env is not None:
                layer = layer * env
            m += layer
        m += wet_delay * delay_g + wet_verb * verb_g
        return master(m, target_rms=target_rms)

    variants = {}
    # RMS targets measured from the Zone 1 loops (intro/groove/full/boss).
    variants["fleet_sparse"] = mix([
        ("pads", 1.0, False), ("motif", 1.05, False), ("sonar", 1.15, False),
        ("groans", 1.0, False), ("strings", 0.32, False),
        ("bass_pulse", 0.30, False), ("timpani", 0.40, False),
        ("clanks", 0.22, False),
    ], delay_g=1.2, verb_g=1.2, target_rms=0.085)
    variants["fleet_groove"] = mix([
        ("drums_groove", 1.0, False), ("clanks", 1.0, False),
        ("bass_pulse", 1.05, True), ("strings", 0.95, True),
        ("pads", 1.0, True), ("brass", 0.55, True), ("timpani", 0.45, False),
        ("motif", 0.55, False), ("sonar", 0.9, False), ("groans", 0.5, False),
    ], pump_depth=0.34, target_rms=0.155)
    variants["fleet_surge"] = mix([
        ("drums_groove", 1.0, False), ("drums_surge", 1.0, False),
        ("clanks", 1.05, False), ("bass16", 1.0, True),
        ("strings", 1.05, True), ("pads", 1.15, True), ("brass", 1.0, True),
        ("timpani", 0.5, False), ("arp", 1.0, True), ("fx", 1.0, False),
        ("sonar", 0.6, False),
    ], pump_depth=0.40, target_rms=0.175)
    variants["fleet_boss"] = mix([
        ("drums_groove", 1.05, False), ("drums_boss", 1.0, False),
        ("drums_surge", 0.8, False), ("clanks", 1.1, False),
        ("bass16", 1.12, True), ("strings", 1.05, True), ("pads", 1.25, True),
        ("brass", 1.05, True), ("alarm", 1.0, False), ("timpani", 0.65, False),
        ("fx", 1.0, False), ("groans", 0.6, False),
    ], pump_depth=0.44, kicks=2, verb_g=1.1, target_rms=0.190)
    return variants


# ------------------------------------------------------------------ SFX
def z2_latch():
    """Scrap drone latch-on: servo approach, magnetic clank, lock whir."""
    x = sfx_buf(0.85)
    sfx_add(x, 0.0, servo(0.30, 420, 980, 0.30), pan=-0.2)
    sfx_add(x, 0.26, metal_hit(220.0, 0.55, 0.85), pan=0.1)
    sfx_add(x, 0.26, chain_rattle(0.30, 0.22), pan=0.3)
    sfx_add(x, 0.34, servo(0.28, 760, 420, 0.22), pan=0.2)
    sfx_add(x, 0.58, metal_hit(329.63, 0.35, 0.45, bright=1.3), pan=-0.15)
    return finish(np.tanh(x * 1.2), 0.74, wet=0.20, max_dur=1.05)


def z2_welder():
    """Cutting beam: ignition zap, crackling arc buzz, sizzle cut-off."""
    dur = 0.95
    x = sfx_buf(dur)
    t = tarr(dur)
    sfx_add(x, 0.0, sweep_saw(3400, 700, 0.16, 8000, 1600)
            * np.exp(-tarr(0.16) / 0.05), gain=0.30)
    arc_env = env_adsr(dur, 0.02, decay_tau=0.8, sustain=0.75, release=0.10)
    buzz = sweep_saw(118, 96, dur, 2400, 1500) * (0.7 + 0.3 * np.sin(2 * np.pi * 91 * t))
    sfx_add(x, 0.03, buzz * arc_env, gain=0.20)
    sfx_add(x, 0.03, hp(noise(dur - 0.05), 4200) * arc_env[:int((dur - 0.05) * SR)],
            gain=0.16)
    for _ in range(42):  # arc crackle pops
        at = float(rng.uniform(0.04, 0.82))
        sfx_add(x, at, microfade(bp(noise(0.03), 2200, 9000)
                                 * np.exp(-tarr(0.03) / 0.007), ms=1.2),
                pan=float(rng.uniform(-0.6, 0.6)),
                gain=float(rng.uniform(0.08, 0.30)))
    sfx_add(x, 0.80, sweep_saw(900, 240, 0.14, 4000, 700)
            * np.exp(-tarr(0.14) / 0.045), gain=0.18)
    return finish(np.tanh(x * 1.25), 0.78, wet=0.12, max_dur=1.15)


def z2_magnet():
    """Magnet hauler pull: mains hum swell, strain creaks, capture clunk."""
    dur = 1.15
    x = sfx_buf(dur)
    t = tarr(dur)
    swell = np.clip(t / 0.55, 0, 1) ** 1.4 * np.exp(-np.maximum(t - 0.72, 0) / 0.18)
    hum = (sine(50, dur) * 0.55 + sine(100, dur) * 0.34 + sine(150, dur) * 0.16
           + sine(200, dur) * 0.07) * (0.82 + 0.18 * np.sin(2 * np.pi * 7.3 * t))
    sfx_add(x, 0.0, hum * swell, gain=0.62)
    sfx_add(x, 0.0, sweep_saw(66, 148, 0.8, 500, 1300)
            * env_adsr(0.8, 0.25, decay_tau=0.6, sustain=0.6, release=0.12),
            gain=0.16)
    sfx_add(x, 0.30, hull_groan(0.55, 0.20, f0=110.0), pan=-0.25)
    sfx_add(x, 0.74, metal_hit(110.0, 0.65, 0.95, bright=0.8))  # capture clunk
    sfx_add(x, 0.74, chain_rattle(0.35, 0.20), pan=0.3)
    return finish(np.tanh(x * 1.2), 0.82, wet=0.22, max_dur=1.4)


def z2_mine_arm():
    """Mine arming: clamp clunk + two low chirps + final arm tick.
    Distinct from sfx_mine_beep (bare 2093/2637 Hz sine pair)."""
    x = sfx_buf(0.75)
    sfx_add(x, 0.0, metal_hit(164.81, 0.4, 0.65, bright=1.1), pan=-0.1)
    for at, f in ((0.16, 740.0), (0.32, 988.0)):
        chirp = (sine(f, 0.10, slide_to=f * 1.12)
                 + 0.35 * np.sign(sine(f, 0.10, slide_to=f * 1.12)))
        sfx_add(x, at, lp(chirp, 3400) * env_adsr(0.10, 0.005, release=0.025),
                pan=0.15, gain=0.30)
    sfx_add(x, 0.50, servo(0.14, 520, 1040, 0.20), pan=0.2)
    sfx_add(x, 0.62, sine(1568, 0.06) * env_adsr(0.06, 0.003, release=0.02),
            pan=0.15, gain=0.22)
    return finish(x, 0.56, wet=0.10, max_dur=0.95)


def z2_board():
    """Boarding pod clamp: approach whoosh, hull thud, clamp bite, hiss."""
    x = sfx_buf(1.05)
    dur = 0.42
    n = noise(dur)
    t = tarr(dur)
    blend = np.clip(t / dur, 0, 1) ** 1.3
    whoosh = (bp(n, 300, 1100) * (1 - blend) + bp(n, 1100, 4200) * blend)
    sfx_add(x, 0.0, whoosh * np.clip(t / dur, 0, 1) ** 1.6, gain=0.55)
    sfx_add(x, 0.40, metal_hit(87.31, 0.8, 1.0, bright=0.75))   # clamp thud
    sfx_add(x, 0.40, sine(120, 0.7, slide_to=34) * np.exp(-tarr(0.7) / 0.2),
            gain=0.55)
    sfx_add(x, 0.52, metal_hit(246.94, 0.45, 0.55, bright=1.2), pan=0.3)
    sfx_add(x, 0.60, hp(noise(0.4), 3800)
            * env_adsr(0.4, 0.02, decay_tau=0.16, sustain=0.25, release=0.08),
            pan=-0.25, gain=0.14)  # pressure hiss
    sfx_add(x, 0.72, servo(0.25, 380, 640, 0.18), pan=0.15)
    return finish(np.tanh(x * 1.2), 0.88, wet=0.24, max_dur=1.3)


def z2_sniper():
    """Sniper skiff rail shot: thin supersonic crack + metallic echo ping.
    Distinct from rail_fire (big 2600->110 sweep over a sub boom)."""
    x = sfx_buf(0.85)
    sfx_add(x, 0.0, sine(2093, 0.04) * env_adsr(0.04, 0.003, release=0.012),
            pan=-0.3, gain=0.10)  # targeting tick
    sfx_add(x, 0.06, microfade(lp(hp(noise(0.07), 1800), 9500)
                               * np.exp(-tarr(0.07) / 0.014), ms=2.0), gain=0.55)
    sfx_add(x, 0.06, sweep_saw(5200, 880, 0.20, 9000, 2200)
            * np.exp(-tarr(0.20) / 0.055), pan=0.15, gain=0.30)
    sfx_add(x, 0.06, sine(196, 0.35, slide_to=58) * np.exp(-tarr(0.35) / 0.11),
            gain=0.42)
    sfx_add(x, 0.30, metal_hit(587.33, 0.5, 0.30, bright=1.6), pan=0.45)
    sfx_add(x, 0.48, metal_hit(440.0, 0.45, 0.16, bright=1.5), pan=-0.4)
    return finish(np.tanh(x * 1.25), 0.88, wet=0.26, max_dur=1.05)


def z2_fuel():
    """Fuel pod explosion: ignition whoosh, tank rupture, secondary
    detonation, burning crackle tail. Distinct from the kill boom."""
    x = sfx_buf(1.9)
    dur = 0.5
    t = tarr(dur)
    fire = lp(noise(dur), 2600) * 0.7 + hp(noise(dur), 3400) * 0.3
    sfx_add(x, 0.0, fire * np.clip(t / 0.16, 0, 1) ** 1.5
            * np.exp(-np.maximum(t - 0.16, 0) / 0.3), gain=0.7)
    sfx_add(x, 0.05, boom(True), gain=0.95)
    sfx_add(x, 0.05, metal_hit(130.81, 0.9, 0.55, bright=0.9), pan=-0.2)
    sfx_add(x, 0.38, boom(False), gain=0.55)  # secondary tank cooks off
    for _ in range(30):  # burning fuel crackle
        at = float(rng.uniform(0.25, 1.55))
        sfx_add(x, at, microfade(bp(noise(0.04), 1300, 6800)
                                 * np.exp(-tarr(0.04) / 0.010), ms=1.2),
                pan=float(rng.uniform(-0.8, 0.8)),
                gain=float(rng.uniform(0.04, 0.16)))
    sfx_add(x, 0.9, hull_groan(0.9, 0.16, f0=73.42), pan=0.25)
    return finish(np.tanh(x * 1.15), 0.92, wet=0.30, max_dur=2.15)


def z2_baron_clank():
    """Salvage Baron crane grab: chain drop, giant grab clank, servo strain."""
    x = sfx_buf(1.35)
    sfx_add(x, 0.0, chain_rattle(0.42, 0.34, rate=34.0), pan=-0.3)
    sfx_add(x, 0.34, metal_hit(73.42, 1.0, 1.05, bright=0.7))
    sfx_add(x, 0.34, sine(98, 0.9, slide_to=30) * np.exp(-tarr(0.9) / 0.26),
            gain=0.6)
    sfx_add(x, 0.52, metal_hit(146.83, 0.6, 0.55, bright=1.0), pan=0.3)
    sfx_add(x, 0.62, servo(0.55, 240, 520, 0.24), pan=0.15)
    sfx_add(x, 0.95, chain_rattle(0.35, 0.20, rate=28.0), pan=0.35)
    return finish(np.tanh(x * 1.2), 0.90, wet=0.30, max_dur=1.6)


def z2_baron_throw():
    """Debris throw: rotating whoosh, tumbling scrap rattles, distant clank."""
    dur = 1.15
    x = sfx_buf(dur)
    t = tarr(0.85)
    n = noise(0.85)
    blend = np.sin(np.pi * np.clip(t / 0.85, 0, 1)) ** 1.2
    mono = (bp(n, 260, 900) * (1 - blend) + bp(n, 1200, 4800) * blend) * blend
    rot = np.sin(2 * np.pi * 1.7 * t - 0.6)  # debris tumbles across field
    sig = np.column_stack([mono * np.sqrt(0.5 * (1 - rot)),
                           mono * np.sqrt(0.5 * (1 + rot))])
    sfx_add(x, 0.0, sig, gain=0.85)
    sfx_add(x, 0.0, sweep_saw(620, 180, 0.8, 2600, 600)
            * env_adsr(0.8, 0.12, decay_tau=0.5, sustain=0.4, release=0.15),
            gain=0.14)
    for i in range(9):
        at = 0.12 + i * 0.085 + float(rng.uniform(0, 0.03))
        sfx_add(x, at, metal_hit(float(rng.uniform(300, 900)), 0.25,
                                 float(rng.uniform(0.08, 0.20)), bright=1.4),
                pan=float(np.sin(2 * np.pi * 1.7 * at - 0.6)) * 0.8)
    sfx_add(x, 0.88, metal_hit(110.0, 0.5, 0.38, bright=0.9), pan=0.4)
    return finish(np.tanh(x * 1.2), 0.78, wet=0.24, max_dur=1.4)


def z2_hull_groan():
    """Ambient derelict hull groan (~2.8 s, quiet): stress creaks + pings."""
    x = sfx_buf(3.0)
    sfx_add(x, 0.0, hull_groan(2.8, 0.55, f0=69.3))
    sfx_add(x, 0.7, hull_groan(1.9, 0.30, f0=98.0), pan=0.35)
    for at, f, g in ((0.9, 1174.7, 0.05), (1.7, 880.0, 0.04), (2.3, 1568.0, 0.03)):
        sfx_add(x, at, sine(f, 0.7, slide_to=f * 0.985) * np.exp(-tarr(0.7) / 0.22),
                pan=float(rng.uniform(-0.6, 0.6)), gain=g)
    sfx_add(x, 1.25, chain_rattle(0.5, 0.07, rate=18.0), pan=-0.4)
    return finish(x, 0.34, wet=0.45, trim_db=-52.0, max_dur=3.0)


def z2_tug():
    """Tug drone shield clank: bright plate hit + Dm shield shimmer + blip."""
    x = sfx_buf(0.8)
    sfx_add(x, 0.0, metal_hit(293.66, 0.6, 0.80, bright=1.35))
    for f, g in ((659.25, 0.16), (987.77, 0.12), (1318.5, 0.09)):
        sfx_add(x, 0.01, sine(f, 0.55) * np.exp(-tarr(0.55) / 0.20),
                pan=float(rng.uniform(-0.3, 0.3)), gain=g)
    sfx_add(x, 0.30, servo(0.22, 880, 1320, 0.16), pan=0.25)
    sfx_add(x, 0.52, metal_hit(440.0, 0.35, 0.35, bright=1.4), pan=-0.2)
    return finish(np.tanh(x * 1.2), 0.74, wet=0.22, max_dur=1.0)


SFX = {
    "z2_latch": z2_latch,
    "z2_welder": z2_welder,
    "z2_magnet": z2_magnet,
    "z2_mine_arm": z2_mine_arm,
    "z2_board": z2_board,
    "z2_sniper": z2_sniper,
    "z2_fuel": z2_fuel,
    "z2_baron_clank": z2_baron_clank,
    "z2_baron_throw": z2_baron_throw,
    "z2_hull_groan": z2_hull_groan,
    "z2_tug": z2_tug,
}


# ------------------------------------------------------------------ encode
def encode_ogg(assets, name, data, quality):
    tmp = os.path.join(assets, f"{name}.tmp.wav")
    path = os.path.join(assets, f"{name}.ogg")
    write_wav(tmp, data)
    subprocess.run(["ffmpeg", "-y", "-v", "error", "-i", tmp,
                    "-c:a", "libvorbis", "-q:a", str(quality), path], check=True)
    os.remove(tmp)
    return path


def decode(path):
    raw = subprocess.check_output(
        ["ffmpeg", "-v", "error", "-i", path, "-f", "f32le",
         "-ac", "2", "-ar", str(SR), "-"])
    return np.frombuffer(raw, dtype=np.float32).reshape(-1, 2).astype(np.float64)


def verify_music(name, path):
    d = decode(path)
    rms = float(np.sqrt(np.mean(d ** 2)))
    peak = float(np.max(np.abs(d)))
    seam = float(np.max(np.abs(d[0] - d[-1])))
    slopes = np.abs(np.diff(d, axis=0))
    p999 = float(np.percentile(slopes, 99.9))
    ratio = seam / max(p999, 1e-9)
    mono = d.mean(axis=1)
    spec = np.abs(np.fft.rfft(mono * np.hanning(len(d)))) ** 2
    freqs = np.fft.rfftfreq(len(d), 1 / SR)
    bands = []
    for lo, hi, label in ((20, 80, "sub"), (80, 250, "low"), (250, 2000, "mid"),
                          (2000, 8000, "high"), (8000, 20000, "air")):
        m = (freqs >= lo) & (freqs < hi)
        bands.append(f"{label}={spec[m].sum() / spec.sum():.2f}")
    print(f"{name:22s} {len(d)/SR:.6f}s n={len(d)} rms={rms:.4f} "
          f"({20*np.log10(rms):6.1f} dBFS) peak={peak:.3f} "
          f"seam={seam:.4f} p99.9={p999:.4f} ratio={ratio:.2f} "
          f"{os.path.getsize(path)/1024:.0f} KB " + " ".join(bands))
    assert len(d) == N, f"{name}: decoded {len(d)} frames, want {N}"
    assert peak <= 0.95, f"{name}: peak {peak:.3f} > 0.95"
    assert ratio < 1.0, f"{name}: seam ratio {ratio:.2f} >= 1 (click risk)"


def verify_sfx(name, path):
    d = decode(path)
    rms = float(np.sqrt(np.mean(d ** 2)))
    peak = float(np.max(np.abs(d)))
    print(f"{name:22s} {len(d)/SR:6.3f}s rms={rms:.4f} peak={peak:.3f} "
          f"{os.path.getsize(path)/1024:.0f} KB")
    assert peak <= 0.95, f"{name}: peak {peak:.3f} > 0.95"


def main():
    here = os.path.dirname(os.path.abspath(__file__))
    assets = os.path.join(os.path.dirname(here), "assets")
    os.makedirs(assets, exist_ok=True)
    print(f"Zone 2 fleet: {BARS} bars @ {BPM} BPM = {N/SR:.6f}s loop, {N} frames")
    S = render_stems()
    for name, stem in S.items():
        r = float(np.sqrt(np.mean(stem ** 2)))
        print(f"  stem {name:14s} rms={r:.4f} peak={np.max(np.abs(stem)):.3f}")
    variants = build_variants(S)
    music_paths = {}
    for name, data in variants.items():
        music_paths[name] = encode_ogg(assets, f"music_{name}", data, quality=7)
    sfx_paths = {}
    for name, fn in SFX.items():
        sfx_paths[name] = encode_ogg(assets, f"sfx_{name}", fn(), quality=6)
    print("--- verify (decoded OGG) ---")
    for name, path in music_paths.items():
        verify_music(f"music_{name}", path)
    for name, path in sfx_paths.items():
        verify_sfx(f"sfx_{name}", path)
    print("All Zone 2 audio verified: exact loop length, peak <= 0.95, "
          "seam ratio < 1.")


if __name__ == "__main__":
    main()
