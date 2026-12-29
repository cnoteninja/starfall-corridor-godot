#!/usr/bin/env python3
"""Starfall Corridor Zone 4 music — Ice Ring.

Zone 4's own score (ZONE4-CONCEPTS.md): a frozen naval hymn —
Iron Concord brass, glockenspiel ice notes, fleet horns. A hymn
progression in F (F - Bb - F - C - Dm - Bb - F - C) carried by
choir and brass pads, low fleet horns swelling under the bar line,
ice-note glockenspiel picking out the hymn's top line, a marching
pulse (not a club kick — this is a blockade fleet, not a rave),
and a wind-and-crackle bed: the ring itself, groaning and splitting.

Same 132 BPM grid as Zones 2-3 so main.gd's fleet-family timing
(FLEET_BAR_DUR / FLEET_LOOP_DUR) keeps crossfades phase-locked.
Variants (main.gd 16-19): sparse / groove / boss / surge.
RMS targets matched to the fleet/shallows sets (.085/.155/.190/.175).

Usage: python3 tools/render_zone4_music.py
"""
import os
import shutil
import sys
import tempfile

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from render_music import (SR, tarr, lp, hp, saw, sine, env_adsr, noise,
                          microfade, kick, hat, clap, bass_note, pad_note,
                          choir_note)
from render_zone2_audio import encode_ogg, decode

rng = np.random.default_rng(20261229)

BPM = 132.0
BEAT = 60.0 / BPM
BAR = BEAT * 4
BARS = 8
N = int(round(BAR * BARS * SR))  # 641455 frames = 14.545455 s


def nf(semi_from_a4):
    return 440.0 * 2.0 ** (semi_from_a4 / 12.0)


# Hymn roots and chord tones. Semitones from A4.
F1, Bb1, C2, D1 = nf(-40), nf(-35), nf(-33), nf(-43)
F3, A3, C4 = nf(-16), nf(-12), nf(-9)
Bb3, D4, F4 = nf(-11), nf(-7), nf(-4)
D3, G3, E4, A4 = nf(-19), nf(-14), nf(-5), nf(0)

# F — F — Bb — F — Dm — Bb — F — C: a hymn, plain and cold.
PROG = [
    (F1, [F3, A3, C4]),
    (F1, [F3, A3, C4]),
    (Bb1, [Bb3, D4, F4]),
    (F1, [F3, A3, C4]),
    (D1, [D3, F3, A3]),
    (Bb1, [Bb3, D4, F4]),
    (F1, [F3, A3, C4]),
    (C2, [G3, C4, E4]),
]

# The hymn's top line (ice notes, one per beat): semitone offsets
# from A4, per bar — a plain naval hymn contour, no ornament.
HYMN_LINE = [
    [-4, -4, -2, 0],    # F4 F4 G4 A4
    [0, -2, -4, -4],    # A4 G4 F4 F4
    [-4, -4, -2, -4],   # (Bb bar) F4 F4 G4 F4
    [-5, -4, -4, -4],   # E4 F4 F4 F4
    [-7, -7, -5, -4],   # D4 D4 E4 F4
    [-4, -2, -4, -7],   # F4 G4 F4 D4
    [-4, -2, 0, -2],    # F4 G4 A4 G4
    [-4, -5, -4, -4],   # F4 E4 F4 F4
]


def buf():
    return np.zeros((N, 2), dtype=np.float64)


def add(dst, start_sec, sig, pan=0.0, gain=1.0):
    if sig.ndim == 1:
        l = np.sqrt(0.5 * (1.0 - pan))
        r = np.sqrt(0.5 * (1.0 + pan))
        sig = np.column_stack([sig * l, sig * r]) * gain
    else:
        sig = sig * gain
    si = int(round(start_sec * SR)) % N
    n = len(sig)
    if si + n <= N:
        dst[si:si + n] += sig
    else:
        first = N - si
        dst[si:] += sig[:first]
        rest = n - first
        while rest > 0:
            take = min(rest, N)
            dst[:take] += sig[first:first + take]
            first += take
            rest -= take


def horn(freq, dur, gain=1.0):
    """Fleet horn: detuned saws through a low pass, slow swell —
    a ship's horn heard across frozen water."""
    t = tarr(dur)
    x = saw(freq, dur) * 0.6 + saw(freq * 1.004, dur) * 0.4 \
        + sine(freq, dur) * 0.5
    swell = (1.0 - np.exp(-t / 0.55)) * np.exp(-t / (dur * 0.85))
    return lp(x, 620) * swell * gain * 0.5


def brass_pad(freq, dur, gain=1.0):
    """Concord brass pad: hymn chords, held, slightly detuned."""
    x = pad_note(freq, dur, 0.5) + saw(freq, dur) * 0.16
    return lp(x, 1050) * gain * 0.5


def ice_note(freq, dur=1.1, gain=1.0):
    """Glockenspiel ice note: bright sine partials, fast chill decay."""
    t = tarr(dur)
    x = (sine(freq, dur) + 0.45 * sine(freq * 3.98, dur) * np.exp(-t / 0.10)
         + 0.22 * sine(freq * 9.2, dur) * np.exp(-t / 0.045))
    return x * np.exp(-t / 0.34) * gain * 0.5


def ice_arp_note(freq, dur=0.16):
    t = tarr(dur)
    x = sine(freq, dur) + 0.4 * sine(freq * 3.98, dur) * np.exp(-t / 0.05)
    return x * np.exp(-t / 0.05) * 0.4


def march_bass(freq, dur, gain=1.0):
    """Hymn bass: round, unhurried — root notes on the march grid."""
    t = tarr(dur)
    x = sine(freq, dur) * 0.8 + saw(freq, dur) * 0.25
    x = np.tanh(x * 1.3)
    e = env_adsr(dur, 0.01, decay_tau=dur * 0.6, sustain=0.5, release=0.04)
    return lp(x, 500) * e * gain * 0.6


def crackle_bed():
    """Wind + ice crackle: looped circularly. The ring groans,
    ticks and splits under the hymn."""
    noise_bed = rng.standard_normal((N, 2))
    freqs = np.fft.rfftfreq(N, 1 / SR)
    spec = np.fft.rfft(noise_bed, axis=0)
    wind = np.exp(-(freqs / 420.0) ** 2) * (1.0 - np.exp(-(freqs / 90.0) ** 2))
    x = np.fft.irfft(spec * wind[:, None], N, axis=0) * 0.030
    hiss = 1.0 - np.exp(-(freqs / 5200.0) ** 2)
    x += np.fft.irfft(spec * hiss[:, None], N, axis=0) * 0.004
    # Ice cracks: short bright pops, sparse, random pans.
    for _ in range(160):
        si = int(rng.integers(0, N))
        ln = int(rng.integers(30, 260))
        pop = rng.standard_normal(ln) * np.exp(-np.arange(ln) / (ln * 0.22))
        idx = (si + np.arange(ln)) % N
        pan = rng.uniform(-0.7, 0.7)
        x[idx, 0] += pop * 0.05 * (1.0 - pan)
        x[idx, 1] += pop * 0.05 * (1.0 + pan)
    # Deep groans: two slow sine sweeps buried in the bed.
    t = np.arange(N) / SR
    for start, f0 in ((2.2, 52.0), (9.6, 46.0)):
        f = f0 * (1.0 + 0.12 * np.sin(2 * np.pi * (t - start) / 3.0))
        ph = np.cumsum(f) / SR * 2.0 * np.pi
        env = np.exp(-np.maximum(t - start, 0.0) / 1.4) * (t >= start)
        x += (np.sin(ph) * env * 0.05)[:, None]
    return x


def master(mix, target_rms):
    y = np.tanh(mix * 0.9) / np.tanh(0.9)
    rms = float(np.sqrt(np.mean(y ** 2)))
    y = y * (target_rms / max(rms, 1e-9))
    peak = float(np.max(np.abs(y)))
    if peak > 0.92:
        y = y * (0.92 / peak)
    return y


def render_stems():
    S = {k: buf() for k in ("pulse", "snare", "hats", "bass", "brass",
                            "choir", "horns", "ice", "arp", "subswell")}
    for bar in range(BARS):
        root, chord = PROG[bar]
        bt = bar * BAR
        # March pulse: soft kick on every beat, snare-drum clap on 2/4.
        for beat in range(4):
            add(S["pulse"], bt + beat * BEAT, kick(0.55))
        for beat in (1, 3):
            add(S["snare"], bt + beat * BEAT, clap(0.30))
        for s8 in range(8):
            add(S["hats"], bt + s8 * BEAT / 2,
                hat(s8 % 2 == 1, 0.10 if s8 % 2 == 1 else 0.06),
                pan=0.08 if s8 % 2 else -0.08)
        # Hymn bass: root on 1 and 3, fifth/octave answers.
        add(S["bass"], bt, march_bass(root, BEAT * 1.8, 0.95))
        add(S["bass"], bt + 2 * BEAT, march_bass(root * 1.5, BEAT * 0.9, 0.7))
        add(S["bass"], bt + 3 * BEAT, march_bass(root * 2.0, BEAT * 0.9, 0.6))
        # Brass + choir carry the hymn chords for the whole bar.
        for i, fq in enumerate(chord):
            pan = (-0.35, 0.0, 0.35)[i]
            add(S["brass"], bt, brass_pad(fq, BAR * 1.03, 0.30), pan=pan)
            add(S["choir"], bt, choir_note(fq, BAR * 1.03, 0.16), pan=-pan)
            add(S["choir"], bt, choir_note(fq * 2, BAR * 1.03, 0.05), pan=pan)
        # Fleet horns: root swells under bars 1/3/5/7, fifth answers.
        if bar % 2 == 0:
            add(S["horns"], bt, horn(root, BAR * 1.6, 0.8), pan=-0.15)
        if bar in (3, 7):
            add(S["horns"], bt + BEAT, horn(root * 1.5, BAR * 1.2, 0.55),
                pan=0.2)
        # Ice notes pick out the hymn's top line, one per beat.
        for beat in range(4):
            semi = HYMN_LINE[bar][beat]
            add(S["ice"], bt + beat * BEAT, ice_note(nf(semi), 1.1, 0.5),
                pan=0.15 if beat % 2 else -0.15)
        # Ice arp: chord tones in 16ths, an octave up — sparse glitter.
        for s16 in range(16):
            if s16 % 2 == 1:
                continue
            idx = (0, 1, 2, 1)[s16 % 4]
            add(S["arp"], bt + s16 * BEAT / 4,
                ice_arp_note(chord[idx] * 4.0) * (0.5 if s16 % 4 else 0.8),
                pan=0.2 if s16 % 4 < 2 else -0.2)
        add(S["subswell"], bt, horn(root / 2.0, BAR, 0.35))
    return S


def build_variants(S):
    bed = crackle_bed()

    def mix(layers, target_rms):
        m = np.zeros((N, 2))
        for name, gain in layers:
            m += S[name] * gain
        m += bed
        return master(m, target_rms)

    return {
        # Sparse: the hymn at a distance — horns, choir, ice line,
        # wind and crackle. No pulse.
        "ring_sparse": mix([
            ("brass", 0.9), ("choir", 1.0), ("horns", 1.0),
            ("ice", 0.9), ("subswell", 0.8), ("bass", 0.3),
        ], 0.085),
        # Groove: the fleet under way — march pulse, hymn full,
        # ice arp glittering over the brass.
        "ring_groove": mix([
            ("pulse", 0.9), ("snare", 0.8), ("hats", 0.8),
            ("bass", 1.0), ("brass", 1.0), ("choir", 0.85),
            ("horns", 0.8), ("ice", 0.85), ("arp", 0.6),
            ("subswell", 0.5),
        ], 0.155),
        # Surge: groove at full press — horns forward, arp dense.
        "ring_surge": mix([
            ("pulse", 1.0), ("snare", 0.95), ("hats", 1.0),
            ("bass", 1.1), ("brass", 1.05), ("choir", 0.9),
            ("horns", 1.0), ("ice", 0.9), ("arp", 1.0),
            ("subswell", 0.6),
        ], 0.175),
        # Boss: the Admiral's hymn — heaviest brass and horns, the
        # ice line tolling over everything.
        "ring_boss": mix([
            ("pulse", 1.1), ("snare", 1.0), ("hats", 0.9),
            ("bass", 1.2), ("brass", 1.15), ("choir", 1.0),
            ("horns", 1.15), ("ice", 1.0), ("arp", 0.85),
            ("subswell", 0.85),
        ], 0.190),
    }


def verify(name, path):
    d = decode(path)
    rms = float(np.sqrt(np.mean(d ** 2)))
    peak = float(np.max(np.abs(d)))
    seam = float(np.max(np.abs(d[0] - d[-1])))
    slopes = np.abs(np.diff(d, axis=0))
    p999 = float(np.percentile(slopes, 99.9))
    ratio = seam / max(p999, 1e-9)
    print(f"{name:22s} {len(d)/SR:.6f}s n={len(d)} rms={rms:.4f} "
          f"peak={peak:.3f} seam-ratio={ratio:.2f} "
          f"{os.path.getsize(path)/1024:.0f} KB")
    assert len(d) == N, f"{name}: decoded {len(d)} frames, want {N}"
    assert peak <= 0.95, f"{name}: peak {peak:.3f} > 0.95"
    assert ratio < 1.0, f"{name}: seam ratio {ratio:.2f} >= 1 (click risk)"


def main():
    here = os.path.dirname(os.path.abspath(__file__))
    assets = os.path.join(os.path.dirname(here), "assets")
    os.makedirs(assets, exist_ok=True)
    print(f"Zone 4 Ice Ring — frozen naval hymn: {BARS} bars "
          f"@ {BPM} BPM = {N/SR:.6f}s loop, {N} frames")
    S = render_stems()
    for name, stem in S.items():
        print(f"  stem {name:10s} rms={np.sqrt(np.mean(stem**2)):.4f} "
              f"peak={np.max(np.abs(stem)):.3f}")
    variants = build_variants(S)
    with tempfile.TemporaryDirectory(prefix="starfall-z4-") as tmp:
        paths = {}
        for name, data in variants.items():
            paths[name] = encode_ogg(tmp, f"music_{name}", data, quality=7)
        print("--- verify (decoded OGG) ---")
        for name, path in paths.items():
            verify(f"music_{name}", path)
        for name, path in paths.items():
            shutil.copyfile(path, os.path.join(assets, f"music_{name}.ogg"))
    print("Zone 4 music verified and installed.")


if __name__ == "__main__":
    main()
