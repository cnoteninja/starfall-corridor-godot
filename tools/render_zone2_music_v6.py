#!/usr/bin/env python3
"""Starfall Corridor Zone 2 music v6 — 808-level bass.

Christopher, Dec 24, 2026, after hearing v3: "Music needs to be
catchier. research euro club music from the 90s and fuse with the theme
of the level. using the overreaching game theme and the settting of a
haunting space graveyard see what you can create. We want this to be
a banger"

Christopher, Dec 24, 2026, on v5 (approved "sounds good"): "we need
a lil more bass in zone 2. like 808s level". v6 keeps v5 composition/
hook/mix and adds a true 808 stem: long pitch-enveloped sine hits
(root*2.2 -> root) with saturation harmonics + click transient,
tuned to each bar root (D2/Bb1/G1/A1/Eb2), trap/euro pattern
(16ths 0 long, 7, 10, 14 + phrase-end pickup), lightly sidechained
so tails sustain through the kick. Plain sub/kick-deep trimmed so
mids/hook stay unburied. Same filenames/variants, 641455 frames.

Research takeaways (Eurodance / Italo house production guides):
- 126-140 BPM, classic 1993-95 peak at 133-138; straight quantized grid.
- TR-909 frame: four-on-floor kick, snare+clap stack on 2 and 4,
  signature offbeat open hi-hat, 16th closed hats.
- Bass bounces between kicks: offbeat eighth-note bounce or rolling
  Italo octave bass, short saw/organ (Korg M1 Organ 2), root per bar.
- Korg M1 Piano 16' syncopated chord stabs (high-passed, percussive),
  rave stabs / Alpha Juno hoovers, rompler string pads.
- Hook: one simple minor-key synth riff, 5-8 notes, repeating every
  2-4 bars over a 4-chord loop (i-VI-III-VII family), doubled by the
  diva chorus; build/drop arrangement, everything direct and catchy.

Fusion recipe — "dead station rave":
- The overarching theme IS the hook: title/fragment melody stated by a
  supersaw lead over Dm-Bb-Gm-A, second phrase corrupted Bb->Eb, and
  the fragment figure D-F-A-D turned into a repeating 8th-note riff
  (chord-tone call) answered by M1 piano stabs (response).
- Euro engine: 132 BPM four-on-floor, offbeat open hats, clap stack,
  offbeat octave organ/saw bass, sidechain pump on pads/stabs.
- Haunting graveyard kept: broken piano theme in sparse, warped
  detuned choir, abyss reverb, hull groans, shortwave ghosts, sonar,
  tape hiss/crackle, post-Soviet rusted brass / domra seasoning.
- Choir chops stand in for the diva: short formant choir stabs.

Tempo/loop: 132 BPM, 8 bars = 14.545455 s (641455 frames). main.gd
carries per-family timing (FLEET_BAR_DUR/FLEET_LOOP_DUR) so fleet
crossfades stay phase-locked at the new tempo. Same filenames,
variants 7-10, RMS matched (.085/.155/.175/.190).

Usage: python3 tools/render_zone2_music_v6.py
"""
import os
import shutil
import sys
import tempfile

import numpy as np
from scipy import signal

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from render_music import (SR, tarr, lp, hp, bp, saw, sine, env_adsr, noise,
                          microfade, human, vel, kick, hat, clap, tom,
                          crash, timpani, bass_note, string_note, cello_note,
                          pad_note, choir_note, brass_stab, piano_note)
from render_zone2_audio import (metal_hit, chain_rattle, sonar, hull_groan,
                                encode_ogg, decode)
from render_zone2_music_v2 import (broken_piano, warped_choir, rusted_brass,
                                   domra, reed_organ, deep_march_kick,
                                   shortwave, siren)

rng = np.random.default_rng(20261224)

BPM4 = 132.0
BEAT = 60.0 / BPM4
BAR = BEAT * 4
BARS = 8
N = int(round(BAR * BARS * SR))  # 641455 frames = 14.545455 s


def nf(semi_from_a4):
    return 440.0 * 2.0 ** (semi_from_a4 / 12.0)


Bb1, G1, A1, D2, Eb2 = nf(-35), nf(-38), nf(-36), nf(-31), nf(-30)
G3, A3, Bb3, Cs4, D4, Eb4, E4, F4, G4 = (
    nf(-14), nf(-12), nf(-11), nf(-8), nf(-7), nf(-6), nf(-5), nf(-4), nf(-2))
A4, Bb4, Cs5, D5, Eb5, E5, F5, G5, A5, Bb5, D6 = (
    nf(0), nf(1), nf(4), nf(5), nf(6), nf(7), nf(8), nf(10), nf(12),
    nf(13), nf(17))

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

# Exact title signature melody (bar, beat, freq, beats) — the hook.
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

SONAR_ANSWERS = [
    (0, 3.0, A5, 0.070, 0.48), (2, 3.5, D6, 0.058, -0.52),
    (4, 3.0, A5, 0.070, -0.48), (6, 0.5, F5 * 2, 0.048, 0.58),
    (7, 3.5, D6, 0.062, -0.34),
]
PLATES = [146.83, 174.61, 220.0, 130.81, 196.0, 164.81]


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


# ---------------------------------------------------------- Euro voices
def supersaw(freq, dur, gain=1.0):
    """Late-90s supersaw lead: 7 detuned saws, vibrato, bright LP."""
    x = np.zeros(int(dur * SR))
    for cents, g in ((-36, 0.42), (-24, 0.6), (-12, 0.82), (0, 1.0),
                     (12, 0.82), (24, 0.6), (36, 0.42)):
        x += g * saw(freq, dur, cents, vib_hz=5.6, vib_amt=0.004)
    x = lp(x, 5200)
    e = env_adsr(dur, 0.015, decay_tau=dur * 0.7, sustain=0.72, release=0.07)
    return x * e * gain * 0.27


def riff_pluck(freq, gain=1.0):
    """Resonant analog pluck (Mr. Vain-style) for the fragment riff."""
    dur = 0.30
    x = saw(freq, dur, -6) + saw(freq, dur, 6) + 0.5 * np.sign(sine(freq, dur))
    x = bp(x, freq * 0.7, freq * 6.0) + 0.5 * lp(x, 3200)
    return microfade(x * np.exp(-tarr(dur) / 0.085) * gain * 0.5, ms=2.0)


def m1_stab(chord, gain=1.0, detune_cents=0.0):
    """Korg M1 Piano 16' chord stab: glassy, percussive, high-passed."""
    dur = 0.42
    x = np.zeros(int(dur * SR))
    for f in chord:
        f = f * 2.0 ** (detune_cents / 1200.0)
        x += piano_note(f, dur, 0.5)
        hi = piano_note(f * 2, dur * 0.6, 0.16)
        x[:len(hi)] += hi
    x = hp(x, 250)
    return microfade(x * np.exp(-tarr(dur) / 0.16) * gain, ms=2.0)


def organ_bass(freq, dur, gain=1.0):
    """M1 Organ 2 offbeat bass: hollow square+sine, zero tail."""
    t = tarr(dur)
    ph = np.cumsum(np.full(len(t), freq)) / SR
    x = np.tanh(2.0 * np.sin(2 * np.pi * ph)) + 0.6 * sine(freq * 2, dur)
    x = lp(x, 900)
    return x * env_adsr(dur, 0.004, decay_tau=0.09, sustain=0.4,
                        release=0.02) * gain * 0.55


def sub_note(freq, dur, gain=1.0):
    """Sine/triangle sub following the root; mono, tight, ducked later."""
    t = tarr(dur)
    tri = 2.0 / np.pi * np.arcsin(np.sin(2 * np.pi * freq * t))
    x = sine(freq, dur) + 0.35 * tri + 0.18 * sine(freq * 2, dur)
    x = lp(x, 240)
    e = env_adsr(dur, 0.006, decay_tau=dur * 0.55, sustain=0.78,
                 release=0.03)
    return np.tanh(x * 1.25) * e * gain * 0.62


def sub808(freq, dur, gain=1.0):
    """808: long sine, pitch env root*2.2 -> root, saturation harmonics."""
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


def deep_kick(gain=1.0):
    """Kick weight: deep sine pitch drop with a longer tail."""
    dur = 0.46
    t = tarr(dur)
    f = 38.0 + 82.0 * np.exp(-t / 0.028)
    ph = np.cumsum(f) / SR
    x = np.sin(2 * np.pi * ph) * np.exp(-t / 0.16)
    x += 0.35 * sine(55, dur) * np.exp(-t / 0.30)
    click = hp(noise(0.03), 1200) * np.exp(-tarr(0.03) / 0.006)
    x[:len(click)] += click * 0.35
    return microfade(np.tanh(x * 1.35) * gain, ms=2.0)


def circ_hp(stereo, fc):
    """Circular (seam-safe) high-pass to clear mud from non-bass stems."""
    freqs = np.fft.rfftfreq(N, 1 / SR)
    curve = 1.0 - np.exp(-(freqs / fc) ** 2)
    spec = np.fft.rfft(stereo, axis=0)
    return np.fft.irfft(spec * curve[:, None], N, axis=0)


def hoover(freq, dur, gain=1.0):
    """Alpha Juno hoover: detuned saw stack, pitch sag, chorus-y width."""
    t = tarr(dur)
    x = np.zeros(len(t))
    for cents in (-35, -18, 0, 18, 35):
        f = freq * 2.0 ** (cents / 1200.0) * (1.0 - 0.06 * (t / dur) ** 2)
        ph = np.cumsum(f) / SR
        x += 2.0 * (ph - np.floor(ph + 0.5))
    x = lp(x, 2600)
    e = env_adsr(dur, 0.03, decay_tau=dur * 0.6, sustain=0.55, release=0.08)
    return x * e * gain * 0.16


def choir_chop(freq, gain=1.0):
    """Diva substitute: short formant choir stab, pitched like a chop."""
    dur = 0.34
    x = saw(freq, dur, -5, vib_hz=6.0, vib_amt=0.008) \
        + saw(freq, dur, 5, vib_hz=6.3, vib_amt=0.008)
    x = bp(x, 700, 2300) + 0.7 * bp(x, 1150, 2900)
    e = env_adsr(dur, 0.02, decay_tau=0.14, sustain=0.35, release=0.05)
    return microfade(x * e * gain * 0.6, ms=2.0)


def glass_note(freq, dur=1.9, gain=1.0):
    t = tarr(dur)
    x = (sine(freq, dur)
         + 0.42 * sine(freq * 2.01, dur) * np.exp(-t / 0.50)
         + 0.20 * sine(freq * 2.99, dur) * np.exp(-t / 0.28)
         + 0.08 * sine(freq * 4.16, dur) * np.exp(-t / 0.14))
    return x * np.exp(-t / 0.68) * gain


def snare909(gain=1.0):
    dur = 0.22
    body = sine(196, dur, slide_to=120) * np.exp(-tarr(dur) / 0.05)
    wires = hp(noise(dur), 1800) * np.exp(-tarr(dur) / 0.07)
    return microfade(np.tanh((body * 0.8 + wires * 0.7) * 1.4) * gain, ms=2.0)


def pump(depth=0.35):
    """Sidechain pump locked to the four-on-floor kick grid."""
    t = np.arange(N) / SR
    phase = np.mod(t, BEAT)
    dip = (1.0 - np.exp(-phase / 0.004)) * np.exp(-phase / 0.10)
    return (1.0 - depth * dip)[:, None]


def bar_envelope(gains, smooth_sec=0.30):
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


def dotted_delay(send, wet_gain=0.15, feedback=0.42):
    dlen = int(round(BEAT * 0.75 * SR))
    out = np.zeros_like(send)
    ring = np.zeros((dlen, 2))
    pos = 0
    for p in range(3):
        for i in range(N):
            delayed = ring[pos]
            ring[pos] = send[i] + delayed * feedback
            if p == 2:
                out[i] = delayed * wet_gain
            pos = (pos + 1) % dlen
    return out


def circ_reverb(send, wet_gain, decay, fc_lo, fc_hi, tau):
    ir_len = int(decay * SR)
    t = np.arange(ir_len) / SR
    ir = np.column_stack([
        lp(rng.standard_normal(ir_len), fc_lo) * np.exp(-t / tau),
        lp(rng.standard_normal(ir_len), fc_hi) * np.exp(-t / (tau * 1.1)),
    ])
    predelay = int(0.07 * SR)
    ir[:predelay] = 0.0
    atk = int(0.04 * SR)
    ir[predelay:predelay + atk] *= np.linspace(0, 1, atk)[:, None]
    out = np.zeros_like(send)
    for ch in range(2):
        spec = np.fft.rfft(send[:, ch]) * np.fft.rfft(ir[:, ch], N)
        out[:, ch] = np.fft.irfft(spec, N)
    rms = float(np.sqrt(np.mean(out ** 2))) + 1e-9
    return out / rms * wet_gain


def tape_layer_circular():
    noise_bed = rng.standard_normal((N, 2))
    freqs = np.fft.rfftfreq(N, 1 / SR)
    hiss = 1.0 - np.exp(-(freqs / 3400.0) ** 2)
    rumble = np.exp(-(freqs / 420.0) ** 2)
    spec = np.fft.rfft(noise_bed, axis=0)
    x = np.fft.irfft(spec * hiss[:, None], N, axis=0) * 0.009
    x += np.fft.irfft(spec * rumble[:, None], N, axis=0) * 0.005
    for _ in range(300):
        si = int(rng.integers(0, N))
        ln = int(rng.integers(20, 240))
        pop = rng.standard_normal(ln) * np.exp(-np.arange(ln) / (ln * 0.25))
        g = float(rng.uniform(0.02, 0.11))
        ch = int(rng.integers(0, 2))
        idx = (si + np.arange(ln)) % N
        x[idx, ch] += pop * g
        x[idx, 1 - ch] += pop * g * 0.5
    return x


def wow_flutter_periodic(stereo, depth=0.0032, cycles=7, phase=0.0):
    t = np.arange(N) / N
    offset = depth * SR * np.sin(2 * np.pi * cycles * t + phase) \
        + 0.0011 * SR * np.sin(2 * np.pi * 97 * t + 1.3)
    idx = (np.arange(N) + offset) % N
    i0 = np.floor(idx).astype(int)
    frac = (idx - i0)[:, None]
    i1 = (i0 + 1) % N
    return stereo[i0] * (1 - frac) + stereo[i1] * frac


def master_circular(mix, drive=0.98, ceiling=0.90, target_rms=None):
    # Mono lows: side channel fades out below ~120 Hz so bass stays tight.
    freqs0 = np.fft.rfftfreq(N, 1 / SR)
    mid = (mix[:, 0] + mix[:, 1]) * 0.5
    side = (mix[:, 0] - mix[:, 1]) * 0.5
    side_spec = np.fft.rfft(side)
    side = np.fft.irfft(
        side_spec * (1.0 - np.exp(-(freqs0 / 115.0) ** 2)), N)
    mix = np.column_stack([mid + side, mid - side])
    spec = np.fft.rfft(mix, axis=0)
    freqs = np.fft.rfftfreq(N, 1 / SR)

    def shelf(fc, db, kind):
        x = np.log2(np.maximum(freqs, 1.0) / fc)
        curve = 1.0 / (1.0 + np.exp(-x * 2.2))
        if kind == "low":
            curve = 1.0 - curve
        return 10.0 ** (db / 20.0 * curve)

    eq = shelf(62, 1.9, "low") * shelf(170, 1.1, "low") * shelf(420, -0.8, "low")
    eq = eq * shelf(3400, 1.6, "high") * shelf(7600, -1.2, "high")
    eq = eq * (1.0 - np.exp(-(freqs / 24.0) ** 2))
    mix = np.fft.irfft(spec * eq[:, None], N, axis=0)
    level = np.max(np.abs(mix), axis=1)
    triple = np.concatenate([level, level, level])
    a_atk = np.exp(-1.0 / (0.006 * SR))
    a_rel = np.exp(-1.0 / (0.14 * SR))
    env_rel = signal.lfilter([1 - a_rel], [1, -a_rel], triple)[N:2 * N]
    env_atk = signal.lfilter([1 - a_atk], [1, -a_atk], triple)[N:2 * N]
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


# ------------------------------------------------------------- stems
def render_stems():
    S = {k: buf() for k in (
        "kick", "kick_boss", "kick_soft", "hats", "hats16", "claps",
        "bass_off", "bass_roll", "stabs", "stabs_boss", "riff", "riff16",
        "lead", "lead_boss", "chops", "hoovers", "pads", "choir_warped",
        "organ", "strings", "brass_rust", "theme_piano", "theme_glass",
        "counter_domra", "clanks", "timpani", "fx", "groans", "radio",
        "sonar", "siren", "sub", "kick_deep", "choir_clean", "sub808")}

    # Fragment riff: chord-tone call pattern, same shape every bar so it
    # sticks; stabs answer on the syncopated M1 pattern.
    riff_idx = [0, 1, 2, 3, 2, 1, 2, 3]          # 8ths
    riff16_idx = [0, 2, 1, 3, 2, 0, 3, 2, 1, 3, 2, 0, 3, 2, 1, 2]
    stab_steps = [0, 3, 6, 10, 12, 14]            # 16ths, X..X..X..X..X.X.

    for bar in range(BARS):
        name, root, chord = PROG[bar]
        bt = bar * BAR
        second = bar >= 4
        corrupt = name == "Eb"

        # --- 909 Euro frame
        for beat in range(4):
            add(S["kick"], bt + beat * BEAT, kick(0.95))
            add(S["kick_boss"], bt + beat * BEAT, deep_march_kick(0.55))
            add(S["kick_soft"], bt + beat * BEAT,
                lp(kick(0.5), 320))
            add(S["kick_deep"], bt + beat * BEAT, deep_kick(0.95))
            add(S["sub"], bt + beat * BEAT, sub_note(root, BEAT * 0.98, 0.95))
        for beat in (1, 3):  # snare+clap stack on 2 and 4
            add(S["claps"], bt + beat * BEAT, clap(0.62))
            add(S["claps"], bt + beat * BEAT, snare909(0.52))
        for s8 in range(8):
            if s8 % 2 == 1:  # signature offbeat open hat
                add(S["hats"], bt + s8 * BEAT / 2, hat(True, 0.34),
                    pan=0.12 if s8 % 4 == 1 else -0.12)
            else:
                add(S["hats"], bt + s8 * BEAT / 2, hat(False, 0.20))
        for s16 in range(16):
            if s16 % 2 == 1:
                add(S["hats16"], bt + s16 * BEAT / 4, hat(False, 0.13),
                    pan=0.25 if s16 % 4 == 1 else -0.25)
        if bar in (3, 7):  # build: snare roll + crash into phrase top
            for i in range(8):
                add(S["claps"], bt + (3.0 + i / 8) * BEAT,
                    snare909(0.16 + 0.05 * i))
            add(S["fx"], bt + 3.75 * BEAT, crash(0.07), pan=0.2)
        if bar in (0, 4):
            add(S["fx"], bt, crash(0.09), pan=-0.2)

        # --- Offbeat octave bass (organ + saw), root per bar
        for s16 in (2, 6, 10, 14):
            oct_up = 2.0 if s16 == 14 else 1.0
            add(S["bass_off"], bt + s16 * BEAT / 4,
                organ_bass(root * 2 * oct_up, BEAT * 0.42, 0.85))
            add(S["bass_off"], bt + s16 * BEAT / 4,
                bass_note(root * 2 * oct_up, BEAT * 0.42, 0.42))
            add(S["bass_off"], bt + s16 * BEAT / 4,
                organ_bass(root * oct_up, BEAT * 0.42, 0.55))
            add(S["sub"], bt + s16 * BEAT / 4,
                sub_note(root * oct_up, BEAT * 0.40, 0.38))
        # --- 808 hits (trap/euro): long root tails under the Euro frame
        for s16, beats, g in ((0, 1.9, 1.0), (7, 0.85, 0.80),
                              (10, 1.25, 0.95), (14, 0.8, 0.85)):
            add(S["sub808"], bt + s16 * BEAT / 4,
                sub808(root, BEAT * beats, g))
        if bar in (3, 7):  # phrase-end pickup roll into next bar
            add(S["sub808"], bt + 15 * BEAT / 4, sub808(root, BEAT * 0.45, 0.7))
        for s16 in range(16):  # rolling Italo octave bass for surge/boss
            if s16 % 4 == 2:
                continue
            oct_up = 2.0 if s16 % 8 == 4 else 1.0
            add(S["bass_roll"], bt + s16 * BEAT / 4,
                bass_note(root * 2 * oct_up, BEAT * 0.24, 0.30))

        # --- M1 piano stabs answer the riff; Eb bar stabs detuned
        for step in stab_steps:
            det = -38.0 if corrupt else 0.0
            add(S["stabs"], bt + step * BEAT / 4,
                m1_stab(chord, 0.42, detune_cents=det),
                pan=-0.18 if step % 2 == 0 else 0.18)
            add(S["stabs_boss"], bt + step * BEAT / 4,
                m1_stab(chord, 0.30, detune_cents=det - 22.0),
                pan=0.18 if step % 2 == 0 else -0.18)
        # Rave stab / hoover accents at phrase ends
        if bar in (3, 7):
            add(S["hoovers"], bt + 2 * BEAT, hoover(chord[0] / 2, BEAT * 1.8, 0.9),
                pan=-0.2)
            add(S["hoovers"], bt + 3 * BEAT, hoover(chord[2] / 2, BEAT * 0.95, 0.8),
                pan=0.2)
        if bar == 5:  # corrupted hoover under the Eb phrase
            add(S["hoovers"], bt, hoover(Eb4 / 2, BEAT * 3.6, 0.55), pan=0.0)

        # --- Fragment riff (call) + 16th version for surge
        for s8, idx in enumerate(riff_idx):
            f = chord[idx] * 2
            add(S["riff"], bt + s8 * BEAT / 2,
                riff_pluck(f, 0.34 if s8 % 2 == 0 else 0.26),
                pan=-0.30 if s8 % 2 == 0 else 0.30)
        for s16, idx in enumerate(riff16_idx):
            f = chord[idx] * 2
            add(S["riff16"], bt + s16 * BEAT / 4,
                riff_pluck(f, 0.20), pan=0.3 if s16 % 2 else -0.3)

        # --- Diva choir chops on offbeats (surge/boss)
        for s8 in (1, 3, 5, 7):
            f = chord[(s8 // 2) % 4] * 2
            add(S["chops"], bt + s8 * BEAT / 2,
                choir_chop(f, 0.30), pan=0.35 if s8 % 4 == 1 else -0.35)

        # --- Harmony beds: rompler pads, warped choir, reed organ
        for i, fq in enumerate(chord):
            pan = (-0.55, -0.2, 0.2, 0.55)[i]
            add(S["pads"], bt, pad_note(fq / 2, BAR * 1.04, 0.050), pan=pan)
            add(S["choir_warped"], bt, warped_choir(fq / 2, BAR * 1.04, 0.085),
                pan=pan)
            if second:
                add(S["choir_warped"], bt,
                    warped_choir(fq / 2 * 2 ** (1 / 12), BAR * 1.04, 0.024,
                                 cents=-38), pan=-pan * 0.7)
            add(S["organ"], bt, reed_organ(fq / 2, BAR * 1.02, 0.036), pan=-pan)
            add(S["strings"], bt, string_note(fq / 2, BAR * 1.02, 0.050, fc=1700),
                pan=-pan * 0.8)
            add(S["pads"], bt, pad_note(fq, BAR * 1.04, 0.030), pan=-pan)
            add(S["choir_clean"], bt, choir_note(fq, BAR * 1.04, 0.034), pan=pan)
            add(S["strings"], bt, string_note(fq, BAR * 1.02, 0.028, fc=2400),
                pan=pan * 0.8)
        add(S["timpani"], bt, timpani(root * 2, 0.40))
        add(S["timpani"], bt + 2.5 * BEAT, timpani(root * 1.5, 0.30))

        # Rusted brass seasoning (post-Soviet ghost in the club)
        add(S["brass_rust"], bt, rusted_brass(chord[0], BEAT * 1.9, 0.10), pan=-0.15)
        add(S["brass_rust"], bt + 2 * BEAT,
            rusted_brass(chord[2], BEAT * 1.9, 0.09), pan=0.15)
        if bar in (0, 4):
            add(S["brass_rust"], bt,
                brass_stab([chord[0] / 2, chord[2] / 2, chord[0], chord[1]],
                           BEAT * 3.0, 0.05))

        # Crane clanks keep the Baron identity in boss/surge
        for beat in (1, 3):
            add(S["clanks"], bt + beat * BEAT + human(3),
                metal_hit(PLATES[(bar + beat) % len(PLATES)], 0.5, vel(0.26)),
                pan=-0.2 if beat == 1 else 0.2)
        if bar % 2 == 1:
            for i, f in enumerate((146.8, 130.8, 110.0, 87.3)):
                add(S["clanks"], bt + (3.0 + i * 0.25) * BEAT, tom(f, 0.36))
        if bar in (0, 4):
            add(S["siren"], bt + 0.35, siren(BAR * 0.92, 0.050), pan=-0.35)
            add(S["clanks"], bt, chain_rattle(0.4, 0.12), pan=0.25)

        # --- Haunting graveyard ambience
        if bar in (0, 4):
            add(S["groans"], bt + 0.3, hull_groan(2.6, 0.28, f0=73.42))
        if bar in (2, 6):
            add(S["groans"], bt + 1.0, hull_groan(2.2, 0.20, f0=61.74), pan=-0.3)
        if bar in (1, 5):
            add(S["radio"], bt + 2.2 * BEAT, shortwave(0.95, 0.16), pan=0.55)
        if bar == 7:
            add(S["radio"], bt + 0.5 * BEAT, shortwave(1.1, 0.13), pan=-0.5)

    # --- Overarching theme: supersaw hook lead + broken piano ghost
    for bar, beat, f, beats in THEME:
        at = bar * BAR + beat * BEAT
        dur = beats * BEAT * 0.96
        add(S["lead"], at, supersaw(f, dur, 0.85), pan=0.06)
        add(S["lead"], at, supersaw(f / 2, dur, 0.40), pan=-0.10)
        add(S["lead_boss"], at, supersaw(f, dur, 0.55), pan=-0.06)
        add(S["lead_boss"], at, rusted_brass(f / 2, dur, 0.10), pan=0.10)
        wrong = 1.0 if (bar == 5 and beat == 2.0) else 0.0
        add(S["theme_piano"], at, broken_piano(f, beats * BEAT + 0.9, 0.17,
                                                wrong=wrong), pan=-0.14)
        add(S["theme_piano"], at, piano_note(f, beats * BEAT + 0.9, 0.06),
            pan=-0.08)
        if bar in (0, 4, 5):
            add(S["theme_glass"], at, glass_note(f, 2.0, 0.050),
                pan=-0.42 + 0.14 * beat)
    for bar in (0, 4):  # fragment figure D-F-A-D sparkle
        for i, f in enumerate((D5, F5, A5, D6)):
            add(S["theme_glass"], bar * BAR + i * 0.5 * BEAT,
                glass_note(f, 2.2, 0.042), pan=-0.45 + 0.30 * i)
    for bar, beat, f, gain, pan in SONAR_ANSWERS:
        add(S["sonar"], bar * BAR + beat * BEAT, sonar(f, 1.8, gain), pan=pan)

    # Domra counter answers in theme gaps (folk ghost, surge/boss)
    counter = [(1, 2.0, F4), (2, 2.0, Bb3), (4, 2.5, E4),
               (5, 2.0, G4), (6, 2.0, F4), (7, 2.5, F4)]
    for bar, beat, f in counter:
        add(S["counter_domra"], bar * BAR + beat * BEAT,
            domra(f, BEAT * 0.98, 0.070), pan=0.22)

    # Build/drop shape inside the loop: statement, build, strip at bar 7
    # (index 6) to haunted choir, lift into the seam.
    S["riff"] *= bar_envelope([0.85, 1.0, 1.05, 1.1, 1.12, 1.08, 0.55, 1.18])
    S["stabs"] *= bar_envelope([0.8, 1.0, 1.05, 1.1, 1.12, 1.1, 0.5, 1.2])
    S["lead"] *= bar_envelope([1.0, 1.0, 1.02, 1.05, 1.1, 1.08, 0.85, 1.05])
    S["choir_warped"] *= bar_envelope([1.15, 1.0, 0.95, 0.92, 1.0, 1.12, 1.3, 0.98])
    S["chops"] *= bar_envelope([0.4, 0.8, 1.0, 1.1, 1.1, 1.05, 0.4, 1.2])
    return S


def build_variants(S):
    tape = tape_layer_circular()
    S["theme_piano"] = wow_flutter_periodic(S["theme_piano"], 0.0034, 7, 0.0)
    S["choir_warped"] = wow_flutter_periodic(S["choir_warped"], 0.0030, 6, 1.4)
    S["organ"] = wow_flutter_periodic(S["organ"], 0.0032, 7, 2.8)
    S["brass_rust"] = wow_flutter_periodic(S["brass_rust"], 0.0022, 9, 2.1)

    # Sidechain pump: pads/stabs/bass breathe against the kick.
    # Clear mud: high-pass everything that is not kick/sub/bass/timpani.
    for name, fc in (("pads", 110), ("choir_warped", 100),
                     ("choir_clean", 120), ("organ", 95), ("strings", 105),
                     ("stabs", 180), ("stabs_boss", 180), ("riff", 160),
                     ("riff16", 160), ("lead", 130), ("lead_boss", 130),
                     ("brass_rust", 120), ("hoovers", 110),
                     ("theme_piano", 90), ("counter_domra", 140),
                     ("chops", 200)):
        S[name] = circ_hp(S[name], fc)
    S["sub"] = S["sub"] * pump(0.52)
    S["sub808"] = S["sub808"] * pump(0.30)  # light duck: tails sustain  # sidechain-ducked by the kick grid
    pump_g = pump(0.38)
    for name in ("pads", "stabs", "stabs_boss", "organ", "strings",
                 "choir_clean"):
        S[name] = S[name] * pump_g
    S["bass_off"] = S["bass_off"] * pump(0.18)
    S["riff"] = S["riff"] * pump(0.22)

    delay_send = (S["lead"] * 0.7 + S["riff"] * 0.8 + S["theme_piano"] * 0.85
                  + S["theme_glass"] * 0.9 + S["chops"] * 0.6
                  + S["radio"] * 0.6 + S["sonar"] * 0.8)
    wet_delay = dotted_delay(delay_send, wet_gain=0.14, feedback=0.42)
    wet_hall = circ_reverb(S["pads"] * 0.8 + S["lead"] * 0.55
                           + S["stabs"] * 0.5 + S["theme_piano"] * 0.45,
                           wet_gain=0.060, decay=2.4, fc_lo=3600, fc_hi=3200,
                           tau=0.55)
    wet_abyss = circ_reverb(S["choir_warped"] * 0.9 + S["groans"] * 0.7
                            + S["radio"] * 0.5 + S["theme_glass"] * 0.6
                            + S["sonar"] * 0.45 + S["theme_piano"] * 0.4,
                            wet_gain=0.074, decay=4.2, fc_lo=2100, fc_hi=1700,
                            tau=1.1)

    wide = {"pads", "choir_warped", "organ", "strings", "lead", "lead_boss",
            "riff", "riff16", "stabs", "stabs_boss", "chops", "hoovers",
            "theme_piano", "theme_glass", "counter_domra", "sonar", "choir_clean"}

    def mix(layers, delay_g=1.0, hall_g=1.0, abyss_g=1.0, tape_g=1.0,
            target_rms=0.183):
        m = np.zeros((N, 2))
        for name, gain in layers:
            layer = S[name] * gain
            if name in wide:
                mid = (layer[:, 0] + layer[:, 1]) * 0.5
                side = (layer[:, 0] - layer[:, 1]) * 0.5 * 1.85
                layer = np.column_stack([mid + side, mid - side])
            m += layer
        m += wet_delay * delay_g + wet_hall * hall_g + wet_abyss * abyss_g \
            + tape * tape_g
        return master_circular(m, target_rms=target_rms)

    v = {}
    # Sparse: pre-drop dead station — broken piano theme, distant choir,
    # filtered kick pulse, ghost stabs, radio/groans/sonar.
    v["fleet_sparse"] = mix([
        ("theme_piano", 1.18), ("theme_glass", 1.0), ("choir_warped", 1.05),
        ("pads", 0.95), ("organ", 0.8), ("strings", 0.6),
        ("kick_soft", 0.55), ("kick_deep", 0.14), ("sub", 0.22), ("sub808", 0.20),
        ("choir_clean", 0.7), ("stabs", 0.22), ("riff", 0.20),
        ("bass_off", 0.30), ("groans", 1.18), ("radio", 1.18),
        ("sonar", 1.12), ("timpani", 0.30),
    ], delay_g=1.35, hall_g=1.25, abyss_g=1.5, tape_g=1.25, target_rms=0.094)
    # Groove: full Euro engine + theme hook + fragment riff.
    v["fleet_groove"] = mix([
        ("kick", 1.0), ("kick_deep", 0.42), ("sub", 0.34), ("sub808", 1.05),
        ("hats", 1.0), ("claps", 0.95), ("bass_off", 1.08),
        ("choir_clean", 0.8),
        ("stabs", 1.0), ("riff", 1.0), ("lead", 0.95), ("pads", 0.95),
        ("choir_warped", 0.85), ("organ", 0.7), ("strings", 0.75),
        ("theme_piano", 0.45), ("theme_glass", 0.6), ("hoovers", 0.9),
        ("brass_rust", 0.6), ("groans", 0.5), ("radio", 0.65),
        ("sonar", 0.6), ("timpani", 0.55),
    ], target_rms=0.183)
    # Surge: everything + 16th riff/hats, rolling bass, choir chops.
    v["fleet_surge"] = mix([
        ("kick", 1.05), ("kick_deep", 0.48), ("sub", 0.36), ("sub808", 1.18),
        ("hats", 1.05), ("hats16", 1.0), ("claps", 1.05),
        ("bass_off", 1.08), ("bass_roll", 0.95), ("choir_clean", 0.9), ("stabs", 1.1),
        ("riff", 0.85), ("riff16", 0.95), ("lead", 1.05), ("chops", 1.0),
        ("hoovers", 1.1), ("pads", 1.0), ("choir_warped", 0.95),
        ("organ", 0.8), ("strings", 0.9), ("counter_domra", 0.9),
        ("theme_piano", 0.35), ("theme_glass", 0.65), ("brass_rust", 0.8),
        ("clanks", 0.6), ("fx", 1.0), ("groans", 0.42), ("radio", 0.5),
        ("sonar", 0.5), ("timpani", 0.65),
    ], delay_g=0.92, hall_g=1.05, abyss_g=1.0, tape_g=0.9, target_rms=0.204)
    # Boss: heavier kick, corrupted stabs, siren/crane, anthem lead.
    v["fleet_boss"] = mix([
        ("kick", 1.05), ("kick_boss", 1.0), ("kick_deep", 0.52),
        ("sub", 0.38), ("sub808", 1.30), ("hats", 1.0), ("hats16", 0.8),
        ("claps", 1.1), ("bass_off", 1.1), ("bass_roll", 0.9),
        ("choir_clean", 1.0),
        ("stabs", 0.9), ("stabs_boss", 0.9), ("riff", 0.9), ("riff16", 0.7),
        ("lead", 0.8), ("lead_boss", 1.0), ("chops", 0.9),
        ("hoovers", 1.2), ("pads", 1.05), ("choir_warped", 1.15),
        ("organ", 0.9), ("strings", 0.95), ("counter_domra", 0.8),
        ("theme_piano", 0.32), ("theme_glass", 0.55), ("brass_rust", 1.1),
        ("siren", 1.0), ("clanks", 0.95), ("fx", 1.0), ("groans", 0.58),
        ("radio", 0.44), ("sonar", 0.42), ("timpani", 0.85),
    ], delay_g=0.88, hall_g=1.1, abyss_g=1.15, tape_g=1.05, target_rms=0.220)
    return v


def verify_v6(name, path):
    d = decode(path)
    rms = float(np.sqrt(np.mean(d ** 2)))
    peak = float(np.max(np.abs(d)))
    seam = float(np.max(np.abs(d[0] - d[-1])))
    slopes = np.abs(np.diff(d, axis=0))
    p999 = float(np.percentile(slopes, 99.9))
    ratio = seam / max(p999, 1e-9)
    print(f"{name:22s} {len(d)/SR:.6f}s n={len(d)} rms={rms:.4f} "
          f"peak={peak:.3f} seam={seam:.4f} p99.9={p999:.4f} "
          f"ratio={ratio:.2f} {os.path.getsize(path)/1024:.0f} KB")
    assert len(d) == N, f"{name}: decoded {len(d)} frames, want {N}"
    assert peak <= 0.95, f"{name}: peak {peak:.3f} > 0.95"
    assert ratio < 1.0, f"{name}: seam ratio {ratio:.2f} >= 1 (click risk)"


def main():
    here = os.path.dirname(os.path.abspath(__file__))
    assets = os.path.join(os.path.dirname(here), "assets")
    os.makedirs(assets, exist_ok=True)
    print(f"Zone 2 v6 808 bass:  {BARS} bars @ {BPM4} "
          f"BPM = {N/SR:.6f}s loop, {N} frames")
    S = render_stems()
    for name, stem in S.items():
        print(f"  stem {name:14s} rms={np.sqrt(np.mean(stem**2)):.4f} "
              f"peak={np.max(np.abs(stem)):.3f}")
    variants = build_variants(S)
    with tempfile.TemporaryDirectory(prefix="starfall-z2-v6-") as tmp:
        paths = {}
        for name, data in variants.items():
            paths[name] = encode_ogg(tmp, f"music_{name}", data, quality=7)
        print("--- verify (decoded OGG) ---")
        for name, path in paths.items():
            verify_v6(f"music_{name}", path)
        for name, path in paths.items():
            shutil.copyfile(path, os.path.join(assets, f"music_{name}.ogg"))
    print("Zone 2 v6 verified and installed.")


if __name__ == "__main__":
    main()
