#!/usr/bin/env python3
"""Starfall Corridor intro + title score (Dec 23, 2026 evening).

Christopher: "The story and intro start screen needs it's own musical score"

Renders two stereo OGGs into assets/ with the same synthesis family as
render_music.py (Dm, shared hall, limiter-friendly peaks):

  music_intro_score.ogg  ~32.4 s cinematic arc synced to the 8 intro beats
                         (starts 0 / 3.6 / 7.4 / 11.2 / 15.2 / 19.4 / 23.2 /
                         27.0 s, final beat ends 31.2 s + ignition tail).
                         Shatter boom + glass shards, frozen geothermal
                         piano, low-string contract swell, 8-note fragment
                         figure, four rival-faction hits, choice suspension
                         on the dominant, warm home solo, ignition swell
                         resolving toward the title theme's Dm downbeat.
  music_title_theme.ogg  8-bar loop at 84 BPM (22.857 s) — slower and
                         grander than the 124 BPM gameplay loops, built on
                         the same fragment motif stretched into a signature
                         melody over Dm-Bb-Gm-A. Rendered wrap-around
                         (tails/delay/reverb circular) for a seamless seam;
                         continues across all menu screens in game.

Usage: python3 tools/render_intro_title.py
"""
import os
import subprocess

import numpy as np
from scipy import signal

import sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from render_music import (SR, saw, sine, noise, lp, hp, bp, env_adsr, tarr,
                          microfade, choir_note, brass_stab, piano_note,
                          string_note, cello_note, pad_note, timpani, crash,
                          riser, write_wav)
from render_sfx import hall

rng = np.random.default_rng(20261224)

# Note frequencies (equal temperament, A4=440)
def nf(semi_from_a4):
    return 440.0 * 2.0 ** (semi_from_a4 / 12.0)

D2, E2, F2, G2, A2, Bb2, C3 = nf(-31), nf(-29), nf(-28), nf(-26), nf(-24), nf(-23), nf(-21)
D3, Eb3, E3, F3, G3, A3, Bb3, C4 = nf(-19), nf(-18), nf(-17), nf(-16), nf(-14), nf(-12), nf(-11), nf(-9)
Cs4, D4, E4, F4, G4, A4, Bb4, C5 = nf(-8), nf(-7), nf(-5), nf(-4), nf(-2), nf(0), nf(1), nf(3)
Cs5, D5, Eb5, E5, F5, G5, A5, Bb5 = nf(4), nf(5), nf(6), nf(7), nf(8), nf(10), nf(12), nf(13)
Eb4 = nf(-6)
C6, Cs6, D6, F6, A6 = nf(15), nf(16), nf(17), nf(20), nf(24)

CHORDS = {
    "Dm": [D4, F4, A4, D5],
    "Bb": [Bb3, D4, F4, Bb4],
    "Gm": [G3, Bb3, D4, G4],
    "A": [A3, Cs4, E4, A4],
    "F": [F3, A3, C4, F4],
}
ROOTS = {"Dm": D2, "Bb": Bb2 / 2, "Gm": G2 / 2, "A": A2 / 2, "F": F2}


def buf(dur):
    return np.zeros((int(round(dur * SR)), 2), dtype=np.float64)


def add(dst, start, sig, pan=0.0, gain=1.0, wrap=False):
    if sig.ndim == 1:
        l = np.sqrt(0.5 * (1.0 - pan))
        r = np.sqrt(0.5 * (1.0 + pan))
        sig = np.column_stack([sig * l, sig * r]) * gain
    else:
        sig = sig * gain
    n = len(dst)
    si = int(round(start * SR))
    if wrap:
        si %= n
        end = si + len(sig)
        if end <= n:
            dst[si:end] += sig
        else:
            dst[si:] += sig[:n - si]
            rest = sig[n - si:]
            while len(rest) > 0:
                take = min(len(rest), n)
                dst[:take] += rest[:take]
                rest = rest[take:]
    else:
        end = min(n, si + len(sig))
        if end > si and si < n:
            dst[max(si, 0):end] += sig[max(-si, 0):end - si]


def glass_note(freq, dur=1.6, gain=1.0):
    """Crystalline fragment shard: detuned sine partials, long shimmer."""
    t = tarr(dur)
    x = (sine(freq, dur) + 0.42 * sine(freq * 2.01, dur) * np.exp(-t / 0.5)
         + 0.20 * sine(freq * 2.99, dur) * np.exp(-t / 0.28)
         + 0.08 * sine(freq * 4.16, dur) * np.exp(-t / 0.14))
    return x * np.exp(-t / 0.62) * gain


def drone(freq, dur, gain=1.0, fc=420):
    x = lp(saw(freq, dur, -4) + saw(freq, dur, +4), fc)
    x = x + 1.1 * sine(freq, dur) + 0.35 * sine(freq * 2, dur)
    e = env_adsr(dur, min(1.2, dur * 0.3), sustain=1.0, release=min(1.0, dur * 0.3))
    return x * e * gain


def deep_boom(gain=1.0):
    dur = 2.6
    x = buf(dur)
    t = tarr(dur)
    n = noise(dur)
    body = (lp(n, 900) * np.exp(-t / 0.5) + lp(n, 160) * np.exp(-t / 1.1))
    add(x, 0, microfade(body, ms=4.0), gain=0.85)
    add(x, 0, sine(118, dur, slide_to=29) * np.exp(-t / 0.75), gain=0.85)
    add(x, 0.02, sine(59, dur, slide_to=29.5) * np.exp(-t / 1.0), gain=0.6)
    add(x, 0, microfade(hp(noise(0.25), 2400) * np.exp(-tarr(0.25) / 0.05), ms=2.0),
        gain=0.30)  # shatter crack
    return np.tanh(x * 1.25) * gain


def soft_pulse(freq=49.0, gain=1.0):
    """Geothermal heartbeat: felt more than heard."""
    dur = 0.9
    return sine(freq, dur, slide_to=freq * 0.72) * np.exp(-tarr(dur) / 0.30) * gain


def master(x, target_rms, ceiling=0.88, circular=False, thresh=0.20, comp_exp=-0.5, makeup=1.30, drive=0.85):
    """EQ + gentle compression + tanh, matched to render_music.master."""
    n = len(x)
    if circular:
        spec = np.fft.rfft(x, axis=0)
        freqs = np.fft.rfftfreq(n, 1 / SR)
        def shelf(fc, db, kind):
            xx = np.log2(np.maximum(freqs, 1.0) / fc)
            s = 1.0 / (1.0 + np.exp(-xx * 2.2))
            if kind == "low":
                s = 1.0 - s
            return 10.0 ** (db / 20.0 * s)
        eq = shelf(55, -2.5, "low") * shelf(320, -1.2, "low")
        eq = eq * shelf(3400, 1.4, "high") * shelf(7200, -1.6, "high")
        eq = eq * (1.0 - np.exp(-(freqs / 28.0) ** 2))
        x = np.fft.irfft(spec * eq[:, None], n, axis=0)
    else:
        x = hp(x, 26)
    # Scale into the compressor/tanh instead of slamming it: preserves
    # transient crest (boom, timpani, piano attacks) vs sustained pads.
    pre_peak = float(np.max(np.abs(x))) + 1e-9
    x = x * (0.95 / pre_peak)
    level = np.max(np.abs(x), axis=1)
    a_rel = np.exp(-1.0 / (0.16 * SR))
    env = signal.lfilter([1 - a_rel], [1, -a_rel], level)
    over = np.maximum(env / thresh, 1.0)
    x = x * (over ** comp_exp)[:, None] * makeup
    y = np.tanh(x * drive) / np.tanh(drive)
    rms = float(np.sqrt(np.mean(y ** 2)))
    y = y * (target_rms / max(rms, 1e-9))
    peak = float(np.max(np.abs(y)))
    if peak > ceiling:
        y = y * (ceiling / peak)
    return y


def circular_reverb(send, wet_gain=0.05, decay=1.9):
    n = len(send)
    ir_len = int(decay * SR)
    t = np.arange(ir_len) / SR
    ir = np.column_stack([
        lp(rng.standard_normal(ir_len), 3600) * np.exp(-t / 0.58),
        lp(rng.standard_normal(ir_len), 3200) * np.exp(-t / 0.65),
    ])
    ir[:int(0.012 * SR)] *= np.linspace(0, 1, int(0.012 * SR))[:, None]
    out = np.zeros_like(send)
    for ch in range(2):
        out[:, ch] = np.fft.irfft(np.fft.rfft(send[:, ch]) * np.fft.rfft(ir[:, ch], n), n)
    rms = float(np.sqrt(np.mean(out ** 2))) + 1e-9
    return out / rms * wet_gain


def circular_delay(send, delay_sec, wet_gain=0.14, feedback=0.30):
    n = len(send)
    dlen = int(round(delay_sec * SR))
    out = np.zeros_like(send)
    bufline = np.zeros((dlen, 2))
    pos = 0
    for p in range(3):
        for i in range(n):
            delayed = bufline[pos]
            bufline[pos] = send[i] + delayed * feedback
            if p == 2:
                out[i] = delayed * wet_gain
            pos += 1
            if pos >= dlen:
                pos = 0
    return out


# ---------------------------------------------------------------- intro score
BEAT_STARTS = [0.0, 3.6, 7.4, 11.2, 15.2, 19.4, 23.2, 27.0]
INTRO_DUR = 32.4


def render_intro():
    x = buf(INTRO_DUR)
    wet_send = buf(INTRO_DUR)  # piano/glass/choir feed for the hall

    def A(dst, at, sig, pan=0.0, gain=1.0):
        add(dst, at, sig, pan=pan, gain=gain)

    # Beat 0 — THE STARFALL: frozen drone, shatter boom, glass shards falling
    A(x, 0.0, drone(D2 / 2, 4.4, 0.30, fc=300))
    A(x, 0.0, drone(D2, 4.4, 0.16, fc=520))
    A(x, 0.30, deep_boom(0.95))
    for i, f in enumerate((D6, A5, F5, D5, A4, F4)):
        at = 0.42 + i * 0.34
        pan = -0.6 + 0.24 * i
        A(x, at, glass_note(f, 2.2, 0.13), pan=pan)
        A(wet_send, at, glass_note(f, 2.2, 0.13), pan=pan)
    A(x, 2.7, piano_note(D5, 1.8, 0.10), pan=-0.15)
    A(wet_send, 2.7, piano_note(D5, 1.8, 0.10), pan=-0.15)

    # Beat 1 — THE LONG NIGHT: cold piano motif, geothermal pulse, ice
    b = BEAT_STARTS[1]
    for i, fq in enumerate(CHORDS["Dm"]):
        A(x, b, pad_note(fq / 2, 4.0, 0.045), pan=-0.5 + 0.33 * i)
    for i, (at, f) in enumerate(((0.25, D5), (1.45, F5), (2.65, E5))):
        A(x, b + at, piano_note(f, 2.0, 0.15), pan=-0.18 + 0.16 * i)
        A(wet_send, b + at, piano_note(f, 2.0, 0.15), pan=-0.18 + 0.16 * i)
    for k in range(2):  # core-heat heartbeat under the ice
        A(x, b + 0.1 + k * 1.9, soft_pulse(49.0, 0.5))
        A(x, b + 0.55 + k * 1.9, soft_pulse(43.7, 0.30))
    for _ in range(9):  # ice crackles
        at = b + float(rng.uniform(0.2, 3.6))
        A(x, at, microfade(bp(noise(0.05), 2600, 8000) * np.exp(-tarr(0.05) / 0.012)),
          pan=float(rng.uniform(-0.8, 0.8)), gain=float(rng.uniform(0.02, 0.055)))

    # Beat 2 — THE CONTRACT: low strings swell, mercenary resolve
    b = BEAT_STARTS[2]
    A(x, b, drone(D2 / 2, 4.2, 0.24, fc=340))
    for i, fq in enumerate(CHORDS["Dm"]):
        A(x, b, pad_note(fq / 2, 4.0, 0.05), pan=-0.5 + 0.33 * i)
        A(x, b + 0.4, choir_note(fq / 2, 3.6, 0.055), pan=0.5 - 0.33 * i)
    A(x, b, cello_note(D3, 3.9, 0.30))
    A(x, b + 1.9, cello_note(A2, 1.9, 0.24))
    A(x, b, timpani(73.4, 0.42))
    A(x, b + 1.9, timpani(65.4, 0.34))
    A(x, b + 3.3, timpani(58.3, 0.30))
    for at, f in ((0.5, A4), (1.7, D5), (2.9, F5)):
        A(x, b + at, piano_note(f, 1.9, 0.13), pan=0.12)
        A(wet_send, b + at, piano_note(f, 1.9, 0.13), pan=0.12)

    # Beat 3 — EIGHT FRAGMENTS: the 8-note fragment figure, rising
    b = BEAT_STARTS[3]
    for name, at in (("Gm", 0.0), ("A", 2.0)):
        for i, fq in enumerate(CHORDS[name]):
            A(x, b + at, pad_note(fq / 2, 2.2, 0.042), pan=-0.5 + 0.33 * i)
    A(x, b, cello_note(G2, 2.0, 0.22))
    A(x, b + 2.0, cello_note(A2, 2.0, 0.24))
    frag = [D5, F5, A5, Bb5, A5, G5, F5, E5]
    for i, f in enumerate(frag):
        at = b + 0.15 + i * 0.44
        pan = -0.55 + 0.16 * i
        A(x, at, glass_note(f, 1.7, 0.115), pan=pan)
        A(wet_send, at, glass_note(f, 1.7, 0.115), pan=pan)
        A(x, at, piano_note(f, 1.5, 0.085), pan=pan * 0.6)
        A(x, at, string_note(f / 2, 0.4, 0.05, fc=1600), pan=-pan)
    A(x, b + 3.75, glass_note(D6, 1.6, 0.09), pan=0.3)
    A(wet_send, b + 3.75, glass_note(D6, 1.6, 0.09), pan=0.3)

    # Beat 4 — THE RACE: four rival hits, one per faction
    b = BEAT_STARTS[4]
    A(x, b, drone(D2 / 2, 4.4, 0.20, fc=300))
    hits = [
        # Iron Concord: low brass empire
        lambda at: (A(x, at, brass_stab([D3, A3, D4, F4], 0.95, 0.15)),
                    A(x, at, timpani(73.4, 0.5))),
        # Dawnbound: star-cult choir, semitone rub
        lambda at: [A(x, at, choir_note(f, 1.15, 0.11), pan=-0.45 + 0.3 * i)
                    for i, f in enumerate((D4, Eb4, A4, Bb4))],
        # Helion Combine: corporate metallic arp
        lambda at: [A(x, at + i * 0.11, glass_note(f, 0.8, 0.075), pan=-0.5 + 0.25 * i)
                    for i, f in enumerate((A5, Cs5 * 2, E5 * 2, A5 * 2, Cs6))],
        # Wakeborn: nomad open fifths, strings
        lambda at: (A(x, at, string_note(D4, 1.05, 0.11, fc=1400), pan=-0.35),
                    A(x, at, string_note(A4, 1.05, 0.11, fc=1400), pan=0.35),
                    A(x, at + 0.35, string_note(E5, 0.8, 0.08, fc=1600), pan=0.1)),
    ]
    for i, hit in enumerate(hits):
        hit(b + 0.15 + i * 1.02)
    for k in range(4):  # tension pulse under the race
        A(x, b + 0.15 + k * 1.02, soft_pulse(55.0, 0.42))

    # Beat 5 — THE PRICE: choice suspension on the dominant
    b = BEAT_STARTS[5]
    A(x, b, drone(A2 / 2, 4.1, 0.26, fc=320))
    for i, fq in enumerate(CHORDS["A"]):
        A(x, b, choir_note(fq / 2, 3.9, 0.06), pan=-0.5 + 0.33 * i)
        A(x, b, pad_note(fq / 2, 3.9, 0.038), pan=0.5 - 0.33 * i)
    A(x, b, cello_note(A2, 3.9, 0.26))
    for i, f in enumerate((E5, Cs5, E5, A5)):  # unresolved question figure
        at = b + 0.4 + i * 0.85
        A(x, at, piano_note(f, 1.6, 0.11), pan=-0.2 + 0.13 * i)
        A(wet_send, at, piano_note(f, 1.6, 0.11), pan=-0.2 + 0.13 * i)
    for k in range(2):
        A(x, b + 0.2 + k * 1.9, soft_pulse(49.0, 0.44))
        A(x, b + 0.68 + k * 1.9, soft_pulse(43.7, 0.26))

    # Beat 6 — HOME: warm solo, the only honest offer
    b = BEAT_STARTS[6]
    for i, fq in enumerate(CHORDS["F"]):
        A(x, b, pad_note(fq, 4.0, 0.040), pan=-0.5 + 0.33 * i)
    A(x, b, cello_note(F3, 3.9, 0.24))
    A(x, b + 1.95, cello_note(C3, 1.95, 0.20))
    A(x, b, drone(F2 / 2, 4.0, 0.16, fc=300))
    for i, (at, f) in enumerate(((0.3, A4), (1.15, C5), (2.0, F5), (2.85, E5))):
        A(x, b + at, piano_note(f, 2.1, 0.16), pan=-0.12 + 0.08 * i)
        A(wet_send, b + at, piano_note(f, 2.1, 0.16), pan=-0.12 + 0.08 * i)
    A(x, b + 3.55, piano_note(D5, 1.6, 0.12), pan=0.15)  # turn toward sunrise
    A(wet_send, b + 3.55, piano_note(D5, 1.6, 0.12), pan=0.15)

    # Beat 7 — SUNRISE: ignition swell into the title downbeat
    b = BEAT_STARTS[7]
    A(x, b, riser(0.34))
    A(x, b, drone(D2 / 2, 5.4, 0.26, fc=380))
    for i in range(6):  # timpani roll building
        A(x, b + 0.55 + i * 0.16, timpani(73.4, 0.22 + 0.05 * i))
    hit = b + 1.55
    A(x, hit, deep_boom(0.55))
    A(x, hit, crash(0.34), pan=0.25)
    A(x, hit, crash(0.26), pan=-0.25)
    for i, fq in enumerate(CHORDS["Dm"]):
        A(x, hit, brass_stab([fq], 3.4, 0.105), pan=-0.45 + 0.3 * i)
        A(x, hit, choir_note(fq, 3.7, 0.105), pan=0.45 - 0.3 * i)
        A(wet_send, hit, choir_note(fq, 3.7, 0.105), pan=0.45 - 0.3 * i)
        A(x, hit, pad_note(fq / 2, 3.8, 0.05), pan=-0.5 + 0.33 * i)
    A(x, hit, cello_note(D3, 3.7, 0.30))
    A(x, hit, timpani(73.4, 0.55))
    A(x, hit + 1.43, timpani(73.4, 0.40))  # 84 BPM beat: title pulse begins
    for i, f in enumerate((D5, F5, A5, D6)):  # fragment motif, full voice
        at = hit + 0.08 + i * 0.36
        A(x, at, glass_note(f, 2.4, 0.12), pan=-0.4 + 0.27 * i)
        A(wet_send, at, glass_note(f, 2.4, 0.12), pan=-0.4 + 0.27 * i)
        A(x, at, piano_note(f, 2.0, 0.10), pan=-0.25 + 0.17 * i)

    # Shared hall over the whole arc (non-circular; tail fades into title)
    x = hall(x + wet_send * 0.35, wet=0.34)
    x = x[:int(INTRO_DUR * SR)]
    # gentle head/tail: no click at boot, ignition tail hands off cleanly
    head = int(0.02 * SR)
    x[:head] *= np.linspace(0, 1, head)[:, None]
    tail = int(1.1 * SR)
    x[-tail:] *= (np.linspace(1, 0, tail) ** 1.4)[:, None]
    # Cinematic arc: frozen/home beats sit back, race + ignition push.
    gains = [0.92, 0.75, 0.86, 0.98, 1.04, 0.72, 0.72, 1.30]
    env = np.ones(len(x))
    for i, start in enumerate(BEAT_STARTS):
        end = BEAT_STARTS[i + 1] if i + 1 < len(BEAT_STARTS) else INTRO_DUR
        env[int(start * SR):int(end * SR)] = gains[i]
    smooth = int(0.45 * SR)
    kernel = np.ones(smooth) / smooth
    env = np.convolve(np.pad(env, smooth // 2, mode="edge"), kernel, mode="valid")[:len(x)]
    x = x * env[:, None]
    return master(x, target_rms=0.092, ceiling=0.86, thresh=0.42,
                  comp_exp=-0.22, makeup=1.0, drive=0.55)


# ---------------------------------------------------------------- title theme
TITLE_BPM = 84.0
TITLE_BEAT = 60.0 / TITLE_BPM
TITLE_BAR = TITLE_BEAT * 4
TITLE_BARS = 8
TITLE_DUR = TITLE_BAR * TITLE_BARS  # 22.857 s


def render_title():
    n = int(round(TITLE_DUR * SR))
    x = np.zeros((n, 2))
    wet_send = np.zeros((n, 2))
    prog = ["Dm", "Bb", "Gm", "A", "Dm", "Bb", "Gm", "A"]
    # Signature melody: fragment motif stretched grand (bar, beat, note, beats)
    melody = [
        (0, 0.0, D5, 2.0), (0, 2.0, F5, 2.0),
        (1, 0.0, Bb4, 2.0), (1, 2.0, D5, 2.0),
        (2, 0.0, G4, 2.0), (2, 2.0, Bb4, 1.0), (2, 3.0, A4, 1.0),
        (3, 0.0, E5, 3.0), (3, 3.0, Cs5, 1.0),
        (4, 0.0, D5, 1.5), (4, 1.5, F5, 0.5), (4, 2.0, A5, 2.0),
        (5, 0.0, Bb5, 2.0), (5, 2.0, A5, 2.0),
        (6, 0.0, G5, 2.0), (6, 2.0, F5, 1.0), (6, 3.0, E5, 1.0),
        (7, 0.0, Cs5, 2.0), (7, 2.0, E5, 2.0),  # dominant pull back to Dm
    ]
    for bar in range(TITLE_BARS):
        name = prog[bar]
        chord = CHORDS[name]
        root = ROOTS[name]
        bt = bar * TITLE_BAR
        second = bar >= 4
        # pads + choir whole bar (wrap: tails cross the seam)
        for i, fq in enumerate(chord):
            pan = (-0.55, -0.2, 0.2, 0.55)[i]
            add(x, bt, pad_note(fq / 2, TITLE_BAR * 1.04, 0.052), pan=pan, wrap=True)
            add(x, bt, choir_note(fq / 2, TITLE_BAR * 1.04, 0.075), pan=-pan, wrap=True)
            if second:
                add(x, bt, choir_note(fq, TITLE_BAR * 1.04, 0.038), pan=pan * 0.6, wrap=True)
        # low strings: root / fifth, slow march
        add(x, bt, cello_note(root * 2, TITLE_BEAT * 3.8, 0.26), wrap=True)
        add(x, bt + 2 * TITLE_BEAT, cello_note(root * 3, TITLE_BEAT * 1.8, 0.18), wrap=True)
        add(x, bt, drone(root / 2, TITLE_BAR * 1.02, 0.20, fc=330), wrap=True)
        # timpani heartbeat: beat 1 + the 'and' after 3, grand not driving
        add(x, bt, timpani(73.4 if name == "Dm" else 65.4, 0.40), wrap=True)
        add(x, bt + 2.5 * TITLE_BEAT, timpani(58.3, 0.28), wrap=True)
        if bar in (3, 7):
            add(x, bt + 3.5 * TITLE_BEAT, timpani(49.0, 0.34), wrap=True)
        # soft geothermal pulse on 2 and 4 — sits under menu ticks
        add(x, bt + TITLE_BEAT, soft_pulse(49.0, 0.30), wrap=True)
        add(x, bt + 3 * TITLE_BEAT, soft_pulse(49.0, 0.30), wrap=True)
        # brass swells on phrase tops
        if bar in (0, 4):
            add(x, bt, brass_stab([chord[0] / 2, chord[2] / 2, chord[0], chord[1]],
                                  TITLE_BEAT * 3.4, 0.075), wrap=True)
        if bar == 7:  # lift into the loop top
            add(x, bt + 2 * TITLE_BEAT, riser(0.16), wrap=True)
            add(x, bt + 3 * TITLE_BEAT, brass_stab([A3, Cs4, E4], TITLE_BEAT * 1.4, 0.07),
                wrap=True)
        # sparse glass fragment sparkles, second pass
        if second:
            for i, f in enumerate((chord[3] * 2, chord[2] * 2)):
                at = bt + (0.5 + i * 2.0) * TITLE_BEAT
                add(x, at, glass_note(f, 1.8, 0.045), pan=-0.4 + 0.8 * i, wrap=True)
                add(wet_send, at, glass_note(f, 1.8, 0.045), pan=-0.4 + 0.8 * i, wrap=True)
    # signature melody: piano + string doubling, delay-fed
    for bar, beat, f, beats in melody:
        at = bar * TITLE_BAR + beat * TITLE_BEAT
        dur = beats * TITLE_BEAT + 0.9
        add(x, at, piano_note(f, dur, 0.155), pan=-0.12, wrap=True)
        add(wet_send, at, piano_note(f, dur, 0.155), pan=-0.12, wrap=True)
        add(x, at, string_note(f / 2, beats * TITLE_BEAT * 0.96, 0.085, fc=1500),
            pan=0.28, wrap=True)
    x = x + circular_delay(wet_send, TITLE_BEAT * 0.75, wet_gain=0.13)
    x = x + circular_reverb(x * 0.55 + wet_send * 0.4, wet_gain=0.045)
    return master(x, target_rms=0.102, ceiling=0.80, circular=True, thresh=0.34, comp_exp=-0.34, makeup=1.12, drive=0.68)


def encode_ogg(assets, name, data, quality=7):
    tmp = os.path.join(assets, f"{name}.tmp.wav")
    path = os.path.join(assets, f"{name}.ogg")
    write_wav(tmp, data)
    subprocess.run(["ffmpeg", "-y", "-v", "error", "-i", tmp,
                    "-c:a", "libvorbis", "-q:a", str(quality), path], check=True)
    os.remove(tmp)
    return path


def report(name, data, path):
    rms = float(np.sqrt(np.mean(data ** 2)))
    peak = float(np.max(np.abs(data)))
    seam = float(np.max(np.abs(data[0] - data[-1])))
    print(f"{name:20s} {len(data)/SR:6.3f}s rms={rms:.4f} "
          f"({20*np.log10(rms):6.1f} dBFS) peak={peak:.3f} seam_jump={seam:.4f} "
          f"{os.path.getsize(path)/1024:.0f} KB -> {path}")


def main():
    here = os.path.dirname(os.path.abspath(__file__))
    assets = os.path.join(os.path.dirname(here), "assets")
    os.makedirs(assets, exist_ok=True)
    intro = render_intro()
    # per-beat loudness so the arc is auditable without listening
    for i, start in enumerate(BEAT_STARTS):
        end = BEAT_STARTS[i + 1] if i + 1 < len(BEAT_STARTS) else INTRO_DUR
        seg = intro[int(start * SR):int(end * SR)]
        rms = float(np.sqrt(np.mean(seg ** 2)))
        print(f"  intro beat {i} {start:5.1f}-{end:5.1f}s rms={rms:.4f} "
              f"peak={np.max(np.abs(seg)):.3f}")
    title = render_title()
    report("music_intro_score", intro, encode_ogg(assets, "music_intro_score", intro))
    report("music_title_theme", title, encode_ogg(assets, "music_title_theme", title))


if __name__ == "__main__":
    main()
