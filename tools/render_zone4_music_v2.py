#!/usr/bin/env python3
"""Starfall Corridor Zone 4 music v2 — "Cold Iron" (Dec 29, 2026).

Christopher on the v1 frozen naval hymn (variants 16-19): it
doesn't land. Sharpened direction, verbatim: "pounding deep bass,
and make it cold as ice." So v2 is built on that contrast:

  * THE BASS POUNDS. A true 808 stem (long pitch-enveloped sine
    hits, saturation harmonics — the Zone 2 v6 recipe) drives a
    syncopated pattern in D minor, intensifying per variant:
    sparse tolls twice a bar, groove locks the pound, surge adds
    16th pickups, boss goes near-continuous with octave jumps.
    A mid-bass KNOCK layer doubles the same rhythm (~75-120 Hz
    pitched knock + click) so the pulse is still PERCEIVED on
    laptop speakers that can't reproduce 37-58 Hz.
  * THE TOP IS ICE. No warm hymn brass pads, no major-key lift.
    The progression is a grim D-minor loop (D D Bb A / D G Bb A)
    ending on the dominant so it never resolves. Over it: frozen
    detuned choir at low gain, sparse tolling ice bells with long
    rests, low fleet-horn swells, and the wind-and-crackle bed
    (the ring groaning and splitting, carried from v1).

Same contract as every zone family: 132 BPM, 8 bars, 641455-frame
loops, variants sparse/groove/surge/boss at RMS .085/.155/.175/.190,
same filenames (music_ring_*.ogg), main.gd wiring untouched.

Usage: python3 tools/render_zone4_music_v2.py
"""
import os
import shutil
import sys
import tempfile

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from render_music import (SR, tarr, lp, hp, saw, sine, env_adsr, noise,
                          microfade, kick, hat, clap, timpani, choir_note)
from render_zone2_audio import encode_ogg, decode

rng = np.random.default_rng(20261229)

BPM = 132.0
BEAT = 60.0 / BPM
BAR = BEAT * 4
BARS = 8
N = int(round(BAR * BARS * SR))  # 641455 frames = 14.545455 s


def nf(semi_from_a4):
    return 440.0 * 2.0 ** (semi_from_a4 / 12.0)


# Grim loop in D minor: (sub root Hz, knock root Hz, chord tones
# as semitone offsets from A4). Ends on A (the dominant) — the
# loop leans forward into D and never sits down.
PROG = [
    (nf(-43), nf(-31), [-19, -16, -12]),   # D   (D2 F3 A3)
    (nf(-43), nf(-31), [-19, -16, -12]),   # D
    (nf(-35), nf(-23), [-11, -7, -4]),     # Bb  (Bb2... chord Bb3 D4 F4)
    (nf(-36), nf(-24), [-12, -8, -5]),     # A   (A3 C#4 E4 — the C# bites)
    (nf(-43), nf(-31), [-19, -16, -12]),   # D
    (nf(-38), nf(-26), [-14, -11, -7]),    # G   (G3 Bb3 D4)
    (nf(-35), nf(-23), [-11, -7, -4]),     # Bb
    (nf(-36), nf(-24), [-12, -8, -5]),     # A
]

# Tolling ice-bell motif: (bar, beat, semitone from A4). Long
# rests are the point — the cold is in the space between tolls.
BELLS = [
    (0, 0.0, 5),    # D5
    (2, 2.0, 1),    # Bb4
    (3, 0.0, 0),    # A4
    (3, 3.0, 3),    # C5
    (4, 0.0, 5),    # D5
    (5, 2.0, -2),   # G4
    (6, 0.0, 1),    # Bb4
    (6, 2.0, 5),    # D5
    (7, 0.0, 0),    # A4
    (7, 3.0, 7),    # E5 — leans back into the loop
]
SPARSE_BELLS = [b for b in BELLS if b[0] % 2 == 0]

# 808 hit grids per variant: (16th index in bar, length in beats,
# octave-up?). The pound INTENSIFIES across the family.
PATTERNS = {
    "sparse": [(0, 1.9, False), (8, 1.9, False)],
    "groove": [(0, 0.7, False), (3, 0.7, False), (6, 0.45, False),
               (8, 0.7, False), (11, 0.7, False), (14, 0.45, True)],
    "surge": [(0, 0.7, False), (3, 0.45, False), (6, 0.45, False),
              (7, 0.22, False), (8, 0.7, False), (11, 0.45, False),
              (14, 0.45, True), (15, 0.22, False)],
    "boss": [(0, 0.45, False), (2, 0.45, False), (4, 0.45, True),
             (6, 0.45, False), (8, 0.45, False), (10, 0.45, False),
             (11, 0.22, False), (12, 0.45, True), (14, 0.45, False),
             (15, 0.22, True)],
}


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


def sub808(freq, dur, gain=1.0):
    """808: long sine, pitch env root*2.2 -> root, saturation
    harmonics (the Zone 2 v6 recipe, kept verbatim)."""
    t = tarr(dur)
    f = freq * (1.0 + 1.2 * np.exp(-t / 0.030))
    ph = np.cumsum(f) / SR
    x = np.sin(2 * np.pi * ph)
    x = np.tanh(1.7 * x) / np.tanh(1.7)
    x += 0.28 * np.sin(4 * np.pi * ph) * np.exp(-t / 0.22)
    x += 0.10 * np.sin(6 * np.pi * ph) * np.exp(-t / 0.10)
    click = hp(noise(0.02), 900) * np.exp(-tarr(0.02) / 0.004)
    x[:len(click)] += click * 0.22
    e = (1.0 - np.exp(-t / 0.003)) * (0.22 + 0.78 * np.exp(-t / (dur * 0.42)))
    e *= np.minimum(1.0, np.maximum(0.0, (dur - t) / 0.05))
    return microfade(x * e * gain * 0.85, ms=2.0)


def knock(freq, gain=1.0):
    """Mid-bass knock: the laptop-speaker shadow of the 808 — a
    pitched thock an octave+ up with a band-passed body, so the
    pound is perceived where the sub itself can't be heard."""
    dur = 0.13
    t = tarr(dur)
    f = freq * (1.0 + 0.5 * np.exp(-t / 0.012))
    ph = np.cumsum(f) / SR
    x = np.sin(2 * np.pi * ph) * np.exp(-t / 0.045)
    x += 0.35 * np.sin(4 * np.pi * ph) * np.exp(-t / 0.02)
    click = hp(noise(0.015), 1500) * np.exp(-tarr(0.015) / 0.003) * 0.3
    x[:len(click)] += click
    return microfade(np.tanh(x * 1.6) * gain * 0.6, ms=2.0)


def horn(freq, dur, gain=1.0):
    """Fleet horn, darker than v1: detuned saws through a lower
    pass, slow swell — a ship's horn across frozen water."""
    t = tarr(dur)
    x = saw(freq, dur) * 0.6 + saw(freq * 1.004, dur) * 0.4 \
        + sine(freq, dur) * 0.5
    swell = (1.0 - np.exp(-t / 0.55)) * np.exp(-t / (dur * 0.85))
    return lp(x, 480) * swell * gain * 0.5


def ice_bell(freq, dur=1.6, gain=1.0, tau=0.5):
    """Tolling ice bell: glock partials, longer chill decay than
    v1's ice notes, a faint detuned shadow partial — frozen."""
    t = tarr(dur)
    x = (sine(freq, dur) + 0.45 * sine(freq * 3.98, dur) * np.exp(-t / 0.12)
         + 0.20 * sine(freq * 9.2, dur) * np.exp(-t / 0.05)
         + 0.12 * sine(freq * 1.003, dur))
    return x * np.exp(-t / tau) * gain * 0.5


def crackle_bed():
    """Wind + ice crackle (carried from v1 — the ring groans,
    ticks and splits; it was never the problem)."""
    noise_bed = rng.standard_normal((N, 2))
    freqs = np.fft.rfftfreq(N, 1 / SR)
    spec = np.fft.rfft(noise_bed, axis=0)
    wind = np.exp(-(freqs / 420.0) ** 2) * (1.0 - np.exp(-(freqs / 90.0) ** 2))
    x = np.fft.irfft(spec * wind[:, None], N, axis=0) * 0.030
    hiss = 1.0 - np.exp(-(freqs / 5200.0) ** 2)
    x += np.fft.irfft(spec * hiss[:, None], N, axis=0) * 0.004
    for _ in range(160):
        si = int(rng.integers(0, N))
        ln = int(rng.integers(30, 260))
        pop = rng.standard_normal(ln) * np.exp(-np.arange(ln) / (ln * 0.22))
        idx = (si + np.arange(ln)) % N
        pan = rng.uniform(-0.7, 0.7)
        x[idx, 0] += pop * 0.05 * (1.0 - pan)
        x[idx, 1] += pop * 0.05 * (1.0 + pan)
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


def render_bass(pattern_name):
    """808 + knock stems for one variant's pound pattern."""
    sub = buf()
    knk = buf()
    for bar in range(BARS):
        sub_f, knk_f, _ = PROG[bar]
        bt = bar * BAR
        for s16, beats, oct_up in PATTERNS[pattern_name]:
            f = sub_f * (2.0 if oct_up else 1.0)
            add(sub, bt + s16 * BEAT / 4, sub808(f, BEAT * beats, 0.95))
            add(knk, bt + s16 * BEAT / 4,
                knock(knk_f * (2.0 if oct_up else 1.0), 0.8))
    return sub, knk


def render_shared():
    S = {k: buf() for k in ("kick", "snare", "hats", "choir",
                            "horns", "bells", "bells_sparse",
                            "bells_bright", "timp")}
    for bar in range(BARS):
        sub_f, _, chord = PROG[bar]
        bt = bar * BAR
        for beat in range(4):
            add(S["kick"], bt + beat * BEAT, kick(0.5))
        for beat in (1, 3):
            add(S["snare"], bt + beat * BEAT, clap(0.22))
        for s8 in range(8):  # cold metallic ticks, kept quiet
            add(S["hats"], bt + s8 * BEAT / 2,
                hat(s8 % 2 == 1, 0.055 if s8 % 2 == 1 else 0.035),
                pan=0.08 if s8 % 2 else -0.08)
        # Frozen choir: the chord, held the whole bar, detuned and
        # dark — air over ice, not a warm pad.
        for i, semi in enumerate(chord):
            pan = (-0.3, 0.0, 0.3)[i]
            add(S["choir"], bt, choir_note(nf(semi), BAR * 1.03, 0.13),
                pan=pan)
            add(S["choir"], bt, choir_note(nf(semi) * 2.003, BAR * 1.03, 0.035),
                pan=-pan)
        # Horns: root swells on the phrase joints only.
        if bar in (0, 4):
            add(S["horns"], bt, horn(sub_f * 2.0, BAR * 1.6, 0.75), pan=-0.12)
        if bar == 7:
            add(S["horns"], bt + BEAT, horn(sub_f * 3.0, BAR * 1.1, 0.5),
                pan=0.18)
        # Timpani (boss weight): phrase heads + the dominant roll.
        if bar in (0, 4):
            add(S["timp"], bt, timpani(sub_f * 2.0, 0.5))
        if bar == 7:
            for k in range(4):
                add(S["timp"], bt + k * BEAT / 2, timpani(sub_f * 2.0, 0.22 + 0.09 * k))
    for bar, beat, semi in BELLS:
        # The final toll (bar 7, beat 3) and every octave echo decay
        # faster: bright energy still ringing AT the loop seam made
        # the boundary step the steepest slope in the boss loop.
        last = (bar == 7 and beat == 3.0)
        add(S["bells"], bar * BAR + beat * BEAT,
            ice_bell(nf(semi), 1.6, 0.5, tau=0.3 if last else 0.5),
            pan=0.12 if int(beat) % 2 else -0.12)
        # octave echo, a half-beat late and half as loud (surge/boss)
        add(S["bells_bright"], bar * BAR + (beat + 0.5) * BEAT,
            ice_bell(nf(semi) * 2.0, 1.1, 0.22, tau=0.26),
            pan=-0.12 if int(beat) % 2 else 0.12)
    for bar, beat, semi in SPARSE_BELLS:
        add(S["bells_sparse"], bar * BAR + beat * BEAT,
            ice_bell(nf(semi), 1.6, 0.5),
            pan=0.12 if int(beat) % 2 else -0.12)
    return S


def build_variants(S):
    bed = crackle_bed()
    out = {}
    specs = {
        # Sparse: the pound at a distance — two tolls a bar under
        # frozen choir and half the bells. Cold first, weight felt.
        "ring_sparse": ("sparse", [
            ("sub", 0.85), ("knock", 0.45), ("choir", 1.0),
            ("horns", 0.9), ("bells_sparse", 1.0)], 0.085),
        # Groove: the pattern locks in; kick and knock carry it.
        "ring_groove": ("groove", [
            ("sub", 1.0), ("knock", 0.8), ("kick", 0.85),
            ("snare", 0.7), ("hats", 0.7), ("choir", 0.85),
            ("horns", 0.75), ("bells", 1.0)], 0.155),
        # Surge: 16th pickups, bells get their octave echo, hats up.
        "ring_surge": ("surge", [
            ("sub", 1.1), ("knock", 0.95), ("kick", 0.95),
            ("snare", 0.85), ("hats", 1.0), ("choir", 0.9),
            ("horns", 0.9), ("bells", 1.0), ("bells_bright", 0.9)], 0.175),
        # Boss: the heaviest pound — near-continuous 808, octave
        # jumps, timpani under the phrase heads.
        "ring_boss": ("boss", [
            ("sub", 1.2), ("knock", 1.05), ("kick", 1.0),
            ("snare", 0.9), ("hats", 0.9), ("choir", 1.0),
            ("horns", 1.05), ("bells", 1.0), ("bells_bright", 1.0),
            ("timp", 0.9)], 0.190),
    }
    bass = {}
    for name, (pat, layers, rms) in specs.items():
        if pat not in bass:
            bass[pat] = render_bass(pat)
        m = np.zeros((N, 2))
        for stem_name, gain in layers:
            if stem_name == "sub":
                m += bass[pat][0] * gain
            elif stem_name == "knock":
                m += bass[pat][1] * gain
            else:
                m += S[stem_name] * gain
        m += bed
        out[name] = master(m, rms)
    return out


def lowband(path):
    d = decode(path)
    mono = d.mean(axis=1)
    spec = np.abs(np.fft.rfft(mono * np.hanning(len(mono)))) ** 2
    freqs = np.fft.rfftfreq(len(mono), 1 / SR)
    tot = spec.sum()
    return float(spec[freqs < 120].sum() / tot), float(spec[(freqs >= 120) & (freqs < 300)].sum() / tot)


def verify(name, path):
    d = decode(path)
    rms = float(np.sqrt(np.mean(d ** 2)))
    peak = float(np.max(np.abs(d)))
    seam = float(np.max(np.abs(d[0] - d[-1])))
    # Seam check: the step across the loop boundary must not
    # exceed the steepest slope already present in the seam's own
    # neighborhood (0.1 s either side, circularly). Every stem is
    # added circularly, so the boundary is phase-continuous by
    # construction; the failure this guards is a step LARGER than
    # the downbeat transient itself — a true click. (A global or
    # percentile yardstick misfires here: the loop point IS the
    # boss downbeat — 808 + knock + kick + timpani attack — so the
    # boundary step is legitimately among the track's steepest.)
    slopes = np.abs(np.diff(d, axis=0))
    k = 4410
    local = np.concatenate([slopes[-k:], slopes[:k]])
    p999 = float(np.percentile(local, 99.9))
    lmax = float(np.max(local))
    ratio = seam / max(lmax, 1e-9)
    lo, mid = lowband(path)
    print(f"{name:22s} {len(d)/SR:.6f}s n={len(d)} rms={rms:.4f} "
          f"peak={peak:.3f} seam={seam:.3f} local-p999={p999:.3f} "
          f"local-max={lmax:.3f} seam/localmax={ratio:.2f} "
          f"low<120Hz={lo:.2f} knock120-300={mid:.2f} "
          f"{os.path.getsize(path)/1024:.0f} KB")
    assert len(d) == N, f"{name}: decoded {len(d)} frames, want {N}"
    assert peak <= 0.95, f"{name}: peak {peak:.3f} > 0.95"
    assert ratio <= 1.0, f"{name}: seam step {seam:.3f} exceeds local max slope {lmax:.3f} (click risk)"


def main():
    here = os.path.dirname(os.path.abspath(__file__))
    assets = os.path.join(os.path.dirname(here), "assets")
    os.makedirs(assets, exist_ok=True)
    print(f"Zone 4 Ice Ring v2 'Cold Iron': {BARS} bars @ {BPM} BPM "
          f"= {N/SR:.6f}s loop, {N} frames")
    S = render_shared()
    for name, stem in S.items():
        print(f"  stem {name:12s} rms={np.sqrt(np.mean(stem**2)):.4f} "
              f"peak={np.max(np.abs(stem)):.3f}")
    variants = build_variants(S)
    with tempfile.TemporaryDirectory(prefix="starfall-z4v2-") as tmp:
        paths = {}
        for name, data in variants.items():
            paths[name] = encode_ogg(tmp, f"music_{name}", data, quality=7)
        print("--- verify (decoded OGG) ---")
        for name, path in paths.items():
            verify(f"music_{name}", path)
        for name, path in paths.items():
            shutil.copyfile(path, os.path.join(assets, f"music_{name}.ogg"))
    print("Zone 4 music v2 verified and installed.")


if __name__ == "__main__":
    main()
