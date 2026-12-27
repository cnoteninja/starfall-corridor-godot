#!/usr/bin/env python3
"""Starfall Corridor Zone 3 music — Nebula Shallows.

Christopher, Dec 27, 2026: "lets get dark with this one, moody,
aggressive, pumping bass." So: the bass DRIVES. A distorted sub/saw
bass pumps against a four-on-floor kick in D minor; dark detuned pads
sit low; the drowned texture (sonar, hull groans, a tolling bell, tape
murk) hangs underneath; the choir is texture only — warped swells at
the back of the mix, never the lead. Distinct from Zone 1 (124 BPM
orchestral) and Zone 2 (132 BPM Euro club banger): this is the same
132 BPM grid (so main.gd's >= 7 fleet-family timing keeps crossfades
phase-locked) but industrial-dark instead of euphoric.

Variants (main.gd 11-14): sparse / groove / boss / surge.
RMS targets matched to the fleet set (.085/.155/.190/.175).

Usage: python3 tools/render_zone3_music.py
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
from render_zone2_audio import sonar, hull_groan, encode_ogg, decode
from render_zone2_music_v2 import warped_choir

rng = np.random.default_rng(20261227)

BPM = 132.0
BEAT = 60.0 / BPM
BAR = BEAT * 4
BARS = 8
N = int(round(BAR * BARS * SR))  # 641455 frames = 14.545455 s


def nf(semi_from_a4):
    return 440.0 * 2.0 ** (semi_from_a4 / 12.0)


D1, F1, G1, A1, Bb1, C2, D2, Eb2 = (nf(-43), nf(-40), nf(-38), nf(-36),
                                   nf(-35), nf(-33), nf(-31), nf(-30))
D3, F3, G3, A3, Bb3, C4, D4, F4, A4 = (nf(-19), nf(-16), nf(-14), nf(-12),
                                       nf(-11), nf(-9), nf(-7), nf(-4), nf(0))

# i — VI — iv — V in D minor, kept low and mean.
PROG = [
    (D1, [D3, F3, A3]),
    (D1, [D3, F3, A3]),
    (Bb1, [Bb3, D4, F4]),
    (G1, [G3, Bb3, D4]),
    (D1, [D3, F3, A3]),
    (Eb2, [Eb2 * 4, G3, Bb3]),
    (G1, [G3, Bb3, D4]),
    (A1, [A3, nf(-8), nf(-5)]),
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


def pump(depth=0.42):
    """Hard sidechain pump on the kick grid — the bass breathes."""
    t = np.arange(N) / SR
    phase = np.mod(t, BEAT)
    dip = (1.0 - np.exp(-phase / 0.003)) * np.exp(-phase / 0.09)
    return (1.0 - depth * dip)[:, None]


def drive_bass(freq, dur, gain=1.0):
    """The driver: distorted saw + square sub, short and punchy."""
    t = tarr(dur)
    x = saw(freq, dur) * 0.8 + np.sign(sine(freq / 2, dur)) * 0.5 \
        + sine(freq, dur) * 0.7
    x = np.tanh(x * 1.9)
    x = lp(x, 700)
    e = env_adsr(dur, 0.004, decay_tau=dur * 0.5, sustain=0.55, release=0.03)
    return x * e * gain * 0.6


def dark_pad(freq, dur, gain=1.0):
    x = pad_note(freq, dur, 0.5) + pad_note(freq * 1.003, dur, 0.4)
    return lp(x, 900) * gain * 0.5


def drowned_bell(freq, dur=3.2, gain=1.0):
    """A bell heard through fathoms of water: detuned partials, slow
    swell, long drowned decay."""
    t = tarr(dur)
    x = (sine(freq, dur) + 0.5 * sine(freq * 2.02, dur) * np.exp(-t / 0.9)
         + 0.3 * sine(freq * 2.94, dur) * np.exp(-t / 0.5)
         + 0.16 * sine(freq * 4.2, dur) * np.exp(-t / 0.25))
    swell = 1.0 - np.exp(-t / 0.06)
    return lp(x * swell * np.exp(-t / 1.5), 1200) * gain


def murk_layer():
    """Tape hiss + deep rumble + sparse pops, looped circularly."""
    noise_bed = rng.standard_normal((N, 2))
    freqs = np.fft.rfftfreq(N, 1 / SR)
    spec = np.fft.rfft(noise_bed, axis=0)
    hiss = 1.0 - np.exp(-(freqs / 2600.0) ** 2)
    rumble = np.exp(-(freqs / 300.0) ** 2)
    x = np.fft.irfft(spec * hiss[:, None], N, axis=0) * 0.007
    x += np.fft.irfft(spec * rumble[:, None], N, axis=0) * 0.010
    for _ in range(220):
        si = int(rng.integers(0, N))
        ln = int(rng.integers(20, 200))
        pop = rng.standard_normal(ln) * np.exp(-np.arange(ln) / (ln * 0.25))
        idx = (si + np.arange(ln)) % N
        x[idx, 0] += pop * 0.05
        x[idx, 1] += pop * 0.03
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
    S = {k: buf() for k in ("kick", "kick_half", "hats", "hats16", "clap",
                            "bass8", "bass16", "pads", "choir", "bell",
                            "groans", "sonar", "pluck")}
    # Driving bass pattern (8ths): root-root-octave-root, root-fifth-
    # octave-root — relentless, minimal, mean.
    pat8 = [1.0, 1.0, 2.0, 1.0, 1.0, 1.0, 1.5, 2.0]
    pat16_skip = {2, 6, 10, 14}  # kick slots stay clean
    for bar in range(BARS):
        root, chord = PROG[bar]
        bt = bar * BAR
        for beat in range(4):
            add(S["kick"], bt + beat * BEAT, kick(1.0))
        for beat in (0, 2):
            add(S["kick_half"], bt + beat * BEAT, lp(kick(0.8), 300))
        for beat in (1, 3):
            add(S["clap"], bt + beat * BEAT, clap(0.55))
        for s8 in range(8):
            add(S["hats"], bt + s8 * BEAT / 2,
                hat(s8 % 2 == 1, 0.30 if s8 % 2 == 1 else 0.18),
                pan=0.1 if s8 % 2 else -0.1)
        for s16 in range(16):
            if s16 % 2 == 1:
                add(S["hats16"], bt + s16 * BEAT / 4, hat(False, 0.12))
        for s8, mult in enumerate(pat8):
            add(S["bass8"], bt + s8 * BEAT / 2,
                drive_bass(root * mult, BEAT * 0.46, 0.95))
        for s16 in range(16):
            if s16 in pat16_skip:
                continue
            mult = 2.0 if s16 % 8 == 7 else 1.0
            add(S["bass16"], bt + s16 * BEAT / 4,
                drive_bass(root * mult, BEAT * 0.22, 0.55))
        for i, fq in enumerate(chord):
            pan = (-0.4, 0.0, 0.4)[i]
            add(S["pads"], bt, dark_pad(fq, BAR * 1.03, 0.30), pan=pan)
            # Choir = TEXTURE only: warped swells under the pads.
            add(S["choir"], bt, warped_choir(fq, BAR * 1.03, 0.045), pan=-pan)
            add(S["choir"], bt, choir_note(fq * 2, BAR * 1.03, 0.012), pan=pan)
        # Dark pluck figure: chord tones, sparse, minor, no bounce.
        for s8, idx in enumerate((0, 2, 1, 2, 0, 1, 2, 1)):
            f = chord[idx] * 2
            x = saw(f, 0.22) * np.exp(-tarr(0.22) / 0.06)
            add(S["pluck"], bt + s8 * BEAT / 2, lp(x, 2400) * 0.20,
                pan=-0.3 if s8 % 2 else 0.3)
        if bar in (0, 4):
            add(S["bell"], bt, drowned_bell(root * 4, 3.4, 0.5))
            add(S["groans"], bt + 0.4, hull_groan(2.8, 0.30, f0=55.0))
        if bar in (2, 6):
            add(S["groans"], bt + 1.2, hull_groan(2.4, 0.22, f0=49.0), pan=-0.3)
            add(S["sonar"], bt + 2.0 * BEAT, sonar(A4, 1.8, 0.05), pan=0.45)
        if bar in (1, 5):
            add(S["sonar"], bt + 3.0 * BEAT, sonar(nf(12), 1.6, 0.04), pan=-0.45)
    # The pump is printed into the beds/bass so sparse still breathes.
    S["pads"] = S["pads"] * pump(0.40)
    S["choir"] = S["choir"] * pump(0.40)
    S["pluck"] = S["pluck"] * pump(0.25)
    return S


def build_variants(S):
    murk = murk_layer()

    def mix(layers, target_rms):
        m = np.zeros((N, 2))
        for name, gain in layers:
            m += S[name] * gain
        m += murk
        return master(m, target_rms)

    return {
        # Sparse: pressure, not drive — half-time pulse, sub swells,
        # bell, groans, sonar, choir texture in the murk.
        "shallows_sparse": mix([
            ("kick_half", 0.8), ("bass8", 0.35), ("pads", 1.1),
            ("choir", 1.0), ("bell", 1.0), ("groans", 1.2),
            ("sonar", 1.1), ("pluck", 0.3),
        ], 0.085),
        # Groove: the full dark engine — pumping bass up front.
        "shallows_groove": mix([
            ("kick", 1.0), ("hats", 1.0), ("clap", 0.9), ("bass8", 1.15),
            ("pads", 1.0), ("choir", 0.7), ("pluck", 0.9), ("bell", 0.5),
            ("groans", 0.5), ("sonar", 0.5),
        ], 0.155),
        # Surge: 16th bass gallop + 16th hats over the groove.
        "shallows_surge": mix([
            ("kick", 1.05), ("hats", 1.05), ("hats16", 1.0), ("clap", 1.0),
            ("bass8", 1.1), ("bass16", 0.95), ("pads", 1.0), ("choir", 0.75),
            ("pluck", 1.0), ("bell", 0.45), ("groans", 0.4), ("sonar", 0.4),
        ], 0.175),
        # Boss: heaviest — full gallop, bell tolls forward, choir
        # pressed down to a whisper of texture.
        "shallows_boss": mix([
            ("kick", 1.1), ("hats", 1.0), ("hats16", 0.85), ("clap", 1.05),
            ("bass8", 1.2), ("bass16", 1.0), ("pads", 1.05), ("choir", 0.55),
            ("pluck", 1.05), ("bell", 0.95), ("groans", 0.6), ("sonar", 0.35),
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
    print(f"Zone 3 Shallows — dark / moody / pumping bass: {BARS} bars "
          f"@ {BPM} BPM = {N/SR:.6f}s loop, {N} frames")
    S = render_stems()
    for name, stem in S.items():
        print(f"  stem {name:10s} rms={np.sqrt(np.mean(stem**2)):.4f} "
              f"peak={np.max(np.abs(stem)):.3f}")
    variants = build_variants(S)
    with tempfile.TemporaryDirectory(prefix="starfall-z3-") as tmp:
        paths = {}
        for name, data in variants.items():
            paths[name] = encode_ogg(tmp, f"music_{name}", data, quality=7)
        print("--- verify (decoded OGG) ---")
        for name, path in paths.items():
            verify(f"music_{name}", path)
        for name, path in paths.items():
            shutil.copyfile(path, os.path.join(assets, f"music_{name}.ogg"))
    print("Zone 3 music verified and installed.")


if __name__ == "__main__":
    main()
