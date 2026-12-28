#!/usr/bin/env python3
"""Starfall Corridor music renderer.

Evangelion-style orchestral march (Dm-Bb-Gm-A, strings/brass/choir/timpani,
lonely piano motif) fused with a Ball x Pit-style trance rhythm section:
four-on-floor kick, offbeat hats, driving synth bass, sidechain pumping.

Renders five seamless 8-bar stereo loops at 124 BPM as 16-bit WAVs into
assets/: intro / groove / full / motif / boss. The game crossfades between
them at bar boundaries as run intensity rises. All rendering wraps around
the loop point (tails, delay and reverb included) so loops are click-free.

Usage: python3 tools/render_music.py
"""
import os
import wave

import numpy as np
from scipy import signal

SR = 44100
BPM = 124.0
BEAT = 60.0 / BPM
BAR = BEAT * 4
BARS = 8
N = int(round(BAR * BARS * SR))
rng = np.random.default_rng(20261223)

# Dm - Bb - Gm - A (same progression as the procedural march)
CHORDS = [
    [293.66, 349.23, 440.0, 587.33],
    [233.08, 293.66, 349.23, 466.16],
    [196.0, 233.08, 293.66, 392.0],
    [220.0, 277.18, 329.63, 440.0],
]
ROOTS = [73.42, 58.27, 49.0, 55.0]  # D2 Bb1 G1 A1


def buf():
    return np.zeros((N, 2), dtype=np.float64)


def add(dst, start_sec, sig, pan=0.0, gain=1.0):
    """Add mono (or stereo) signal at start_sec, wrapping around the loop."""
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
        # tails longer than the loop wrap repeatedly (reverb-ish safety)
        while rest > 0:
            take = min(rest, N)
            dst[:take] += sig[first:first + take]
            first += take
            rest -= take


def tarr(dur):
    return np.arange(int(dur * SR)) / SR


def lp(x, fc, order=2):
    sos = signal.butter(order, fc, btype="low", fs=SR, output="sos")
    return signal.sosfilt(sos, x)


def hp(x, fc, order=2):
    sos = signal.butter(order, fc, btype="high", fs=SR, output="sos")
    return signal.sosfilt(sos, x)


def bp(x, lo, hi, order=2):
    sos = signal.butter(order, [lo, hi], btype="band", fs=SR, output="sos")
    return signal.sosfilt(sos, x)


def saw(freq, dur, detune_cents=0.0, vib_hz=0.0, vib_amt=0.0):
    t = tarr(dur)
    f = np.full(len(t), freq * 2.0 ** (detune_cents / 1200.0))
    if vib_hz:
        f = f * (1.0 + vib_amt * np.sin(2 * np.pi * vib_hz * t))
    phase = np.cumsum(f) / SR
    return 2.0 * (phase - np.floor(phase + 0.5))


def sine(freq, dur, slide_to=None):
    t = tarr(dur)
    if slide_to is None:
        f = np.full(len(t), float(freq))
    else:
        f = freq * (slide_to / freq) ** (t / dur)
    return np.sin(2 * np.pi * np.cumsum(f) / SR)


def env_adsr(dur, attack, decay_tau=None, sustain=1.0, release=0.05):
    t = tarr(dur)
    e = np.minimum(1.0, t / max(attack, 1e-4))
    if decay_tau:
        e = e * (sustain + (1.0 - sustain) * np.exp(-t / decay_tau))
    rel = int(release * SR)
    if rel > 0 and len(e) > rel:
        e[-rel:] *= np.linspace(1.0, 0.0, rel) ** 1.5
    return e


def noise(dur):
    return rng.standard_normal(int(dur * SR))


def microfade(x, ms=2.5):
    n = min(len(x), int(ms / 1000 * SR))
    if n > 1:
        x = x.copy()
        x[:n] *= np.linspace(0.0, 1.0, n) ** 1.5
    return x


def human(ms=4.0):
    return float(rng.normal(0.0, ms / 1000.0))


def vel(base, spread=0.14):
    return base * float(rng.uniform(1.0 - spread, 1.0 + spread))


# ------------------------------------------------------------------ drums
def kick(gain=1.0):
    dur = 0.34
    t = tarr(dur)
    body = sine(158.0, dur, slide_to=43.0) * np.exp(-t / 0.085)
    click = lp(hp(noise(0.03), 1200), 6500) * np.exp(-tarr(0.03) / 0.006) * 0.20
    sig = body.copy()
    sig[:len(click)] += click
    return microfade(np.tanh(sig * 1.6) * gain, ms=4.0)


def hat(open_=False, gain=1.0):
    dur = 0.38 if open_ else 0.07
    tau = 0.11 if open_ else 0.02
    x = lp(hp(noise(dur), 7200), 12500)
    # metallic partials
    for f in (8370, 11240, 14890):
        x = x + 0.12 * sine(f, dur) * np.exp(-tarr(dur) / tau)
    return microfade(np.tanh(x * 1.3) * np.exp(-tarr(dur) / tau) * gain * 0.62, ms=3.0)


def clap(gain=1.0):
    dur = 0.28
    x = bp(noise(dur), 1100, 3200)
    t = tarr(dur)
    e = np.exp(-t / 0.09)
    for p in (0.012, 0.024):  # pre-bursts
        e = e + 0.7 * np.exp(-np.abs(t - p) / 0.004)
    return microfade(x * e * gain)


def tom(freq, gain=1.0):
    dur = 0.3
    return sine(freq, dur, slide_to=freq * 0.55) * np.exp(-tarr(dur) / 0.09) * gain


def crash(gain=1.0):
    dur = 1.6
    x = lp(hp(noise(dur), 5600), 12000)
    return microfade(np.tanh(x * 1.2) * np.exp(-tarr(dur) / 0.45) * gain * 0.7, ms=4.0)


def riser(gain=1.0):
    dur = BEAT * 2
    x = bp(noise(dur), 500, 6000)
    ramp = np.linspace(0, 1, len(x)) ** 2
    return x * ramp * gain


def timpani(freq, gain=1.0):
    dur = 0.85
    body = sine(freq, dur, slide_to=freq * 0.5) * np.exp(-tarr(dur) / 0.28)
    tick = hp(noise(0.05), 900) * np.exp(-tarr(0.05) / 0.01) * 0.25
    sig = body.copy()
    sig[:len(tick)] += tick
    return sig * gain


# ------------------------------------------------------------------ tonal
def bass_note(freq, dur, gain=1.0):
    x = saw(freq, dur)
    # filter envelope: bright attack, darker sustain (acid-ish drive)
    bright = lp(x, 1500)
    dark = lp(x, 420)
    t = tarr(dur)
    blend = np.exp(-t / 0.07)
    sig = dark + (bright - dark) * blend
    sig = sig + 0.85 * sine(freq, dur) + 0.35 * sine(freq * 2, dur)
    e = env_adsr(dur, 0.004, decay_tau=0.16, sustain=0.55, release=0.03)
    return np.tanh(sig * e * 1.5) * gain


def string_note(freq, dur, gain=1.0, fc=1900):
    x = saw(freq, dur, -5, vib_hz=5.4, vib_amt=0.003) + saw(freq, dur, +5, vib_hz=5.1, vib_amt=0.003)
    x = lp(x, fc)
    e = env_adsr(dur, 0.012, decay_tau=0.22, sustain=0.35, release=0.04)
    return x * e * gain


def cello_note(freq, dur, gain=1.0):
    x = lp(saw(freq, dur, -3) + saw(freq, dur, +3), 750)
    x = x + 0.7 * sine(freq, dur)
    e = env_adsr(dur, 0.02, decay_tau=0.3, sustain=0.5, release=0.05)
    return x * e * gain


def pad_note(freq, dur, gain=1.0):
    x = (saw(freq, dur, -7, vib_hz=4.6, vib_amt=0.002)
         + saw(freq, dur, 0, vib_hz=5.0, vib_amt=0.002)
         + saw(freq, dur, +7, vib_hz=5.3, vib_amt=0.002))
    x = lp(x, 1150)
    e = env_adsr(dur, 0.38, decay_tau=None, sustain=1.0, release=0.42)
    return x * e * gain


def choir_note(freq, dur, gain=1.0):
    x = saw(freq, dur, -4, vib_hz=5.2, vib_amt=0.006) + saw(freq, dur, +4, vib_hz=5.5, vib_amt=0.006)
    x = bp(x, 620, 2100) + 0.6 * bp(x, 1050, 2600)
    e = env_adsr(dur, 0.3, decay_tau=None, sustain=1.0, release=0.4)
    return x * e * gain


def brass_stab(freqs, dur, gain=1.0):
    sig = None
    for f in freqs:
        x = saw(f, dur, -4) + saw(f, dur, +4) + 0.5 * np.sign(sine(f, dur))
        sig = x if sig is None else sig + x
    sig = lp(sig, 1750)
    e = env_adsr(dur, 0.018, decay_tau=0.16, sustain=0.3, release=0.06)
    return sig * e * gain


def piano_note(freq, dur=1.4, gain=1.0):
    t = tarr(dur)
    x = (sine(freq, dur) + 0.45 * sine(freq * 2, dur) * np.exp(-t / 0.5)
         + 0.18 * sine(freq * 3.01, dur) * np.exp(-t / 0.25)
         + 0.07 * sine(freq * 4.16, dur) * np.exp(-t / 0.12))
    return x * np.exp(-t / 0.55) * gain


def arp_pluck(freq, gain=1.0):
    dur = 0.22
    x = lp(saw(freq, dur, -6) + saw(freq, dur, +6), 2600)
    return x * np.exp(-tarr(dur) / 0.06) * gain


# ------------------------------------------------------------------ stems
def render_stems():
    S = {k: buf() for k in (
        "drums_groove", "drums_full", "drums_boss", "bass8", "bass16",
        "strings", "pads", "brass", "motif", "timpani", "boss", "fx", "arp", "counter")}
    ost = [0, 0, 2, 0, 0, 3, 2, 1]
    motif_pat = [-1, 3, -1, 2, -1, 1, 2, -1]
    motif_pat2 = [-1, 2, -1, 3, 2, -1, 1, 0]
    bass16_pat = [0, 0, 12, 0, 0, 0, 12, 0, 0, 0, 12, 0, 10, 0, 12, 15]
    bass16_pat2 = [0, 0, 12, 0, 0, 3, 12, 0, 0, 0, 12, 0, 8, 10, 12, 12]

    for bar in range(BARS):
        ci = bar % 4
        chord = CHORDS[ci]
        root = ROOTS[ci]
        bt = bar * BAR
        second = bar >= 4

        # --- drums: four on the floor + offbeat hats
        for beat in range(4):
            add(S["drums_groove"], bt + beat * BEAT, kick(0.80))
            add(S["drums_groove"], bt + (beat + 0.5) * BEAT + human(3), hat(True, vel(0.15)), pan=0.12)
        for s16 in range(16):
            if s16 % 2 == 1 and s16 % 4 != 2:  # ghost 16ths around offbeats
                add(S["drums_groove"], bt + s16 * BEAT / 4 + human(4), hat(False, vel(0.065, 0.25)), pan=-0.15)
        # full: claps on 2 & 4, driving closed hats every 8th
        for beat in (1, 3):
            add(S["drums_full"], bt + beat * BEAT + human(2.5), clap(vel(0.30)), pan=0.05)
        for s8 in range(8):
            add(S["drums_full"], bt + s8 * BEAT / 2 + human(3), hat(False, vel(0.10, 0.2)), pan=-0.1)
        # boss: double-kick 8ths + tom accents
        for beat in range(4):
            add(S["drums_boss"], bt + (beat + 0.5) * BEAT, kick(0.62))
        if bar % 2 == 1:
            for i, f in enumerate((146.8, 130.8, 110.0, 98.0)):
                add(S["drums_boss"], bt + (3.0 + i * 0.25) * BEAT, tom(f, 0.4))
        # bar-8 fill + riser into the loop top
        if bar == 7:
            for i in range(8):
                add(S["drums_full"], bt + (2.0 + i * 0.25) * BEAT,
                    clap(0.16 + 0.035 * i), pan=-0.3 + 0.085 * i)
            add(S["fx"], bt + 2 * BEAT, riser(0.20))
        if bar in (0, 4):
            add(S["fx"], bt, crash(0.13), pan=0.25)
            add(S["fx"], bt, crash(0.10), pan=-0.25)

        # --- bass: 8th drive (groove) / 16th drive (full, boss)
        for s8 in range(8):
            semi = 12 if s8 % 2 == 1 else 0
            if s8 == 7:
                semi = 10
            add(S["bass8"], bt + s8 * BEAT / 2,
                bass_note(root * 2 ** (semi / 12), BEAT / 2 * 0.96, 0.24))
        pat = bass16_pat2 if second else bass16_pat
        for s16 in range(16):
            add(S["bass16"], bt + s16 * BEAT / 4,
                bass_note(root * 2 ** (pat[s16] / 12), BEAT / 4 * 0.94, 0.215))
        # sustained sub root under everything
        add(S["bass8"], bt, sine(root, BAR) * env_adsr(BAR, 0.05, release=0.1), gain=0.11)
        add(S["bass16"], bt, sine(root, BAR) * env_adsr(BAR, 0.05, release=0.1), gain=0.11)

        # --- strings: 16th ostinato (detuned pair inside string_note) + cellos
        for s8 in range(8):
            of = chord[ost[s8]] * 2
            pan = -0.25 if s8 % 2 == 0 else 0.25
            add(S["strings"], bt + s8 * BEAT / 2 + human(3), string_note(of, 0.20, vel(0.105)), pan=pan)
            add(S["strings"], bt + (s8 + 0.5) * BEAT / 2 + human(3), string_note(of, 0.17, vel(0.078)), pan=-pan)
            if s8 % 2 == 1:  # high tremolo shimmer
                add(S["strings"], bt + s8 * BEAT / 2,
                    sine(chord[3] * 4, 0.24) * env_adsr(0.24, 0.03, decay_tau=0.1, sustain=0.4),
                    pan=0.35, gain=0.020)
        for s8 in range(0, 8, 2):
            add(S["strings"], bt + s8 * BEAT / 2, cello_note(root * 2, 0.44, 0.20))
        add(S["strings"], bt + 3 * BEAT, cello_note(root * 3, 0.4, 0.15))
        add(S["strings"], bt + 3.5 * BEAT, cello_note(root * 2 * 1.5, 0.36, 0.14))

        # --- pads: string pad + choir, whole bar, stereo spread per note
        for i, fq in enumerate(chord):
            pan = (-0.55, -0.2, 0.2, 0.55)[i]
            add(S["pads"], bt, pad_note(fq, BAR * 1.02, 0.055), pan=pan)
            add(S["pads"], bt, choir_note(fq, BAR * 1.02, 0.10), pan=-pan)
            if second:  # octave-up choir in second pass: lift
                add(S["pads"], bt, choir_note(fq * 2, BAR * 1.02, 0.045), pan=pan * 0.6)

        # --- brass stabs on accents (syncopated second pass)
        stab_beats = (0.0, 2.5) if not second else (0.0, 1.5, 3.0)
        for sb in stab_beats:
            freqs = [chord[0], chord[1], chord[2], chord[3], chord[0] * 2]
            add(S["brass"], bt + sb * BEAT, brass_stab(freqs, 0.55, 0.10))
        add(S["brass"], bt + 3.5 * BEAT,
            brass_stab([chord[2] * 2, chord[3] * 2], 0.3, 0.05), pan=0.2)

        # --- timpani march
        add(S["timpani"], bt, timpani(73.4, 0.46))
        add(S["timpani"], bt + 2 * BEAT, timpani(65.4, 0.38))
        add(S["timpani"], bt + 3 * BEAT, timpani(58.3, 0.32))
        if second:
            add(S["timpani"], bt + 3.5 * BEAT, timpani(49.0, 0.36))

        # --- piano motif (lonely, delay-fed later)
        pat_m = motif_pat2 if second else motif_pat
        for s8 in range(8):
            if pat_m[s8] >= 0:
                f = chord[pat_m[s8]] * 2
                add(S["motif"], bt + s8 * BEAT / 2, piano_note(f, 1.4, 0.16), pan=-0.15)

        # --- trance arp: 16th plucks cycling chord tones, ping-pong
        arp_notes = [chord[0] * 4, chord[1] * 4, chord[2] * 4, chord[3] * 4,
                     chord[2] * 4, chord[1] * 4]
        for s16 in range(16):
            f = arp_notes[s16 % len(arp_notes)]
            pan = -0.45 if s16 % 2 == 0 else 0.45
            add(S["arp"], bt + s16 * BEAT / 4 + human(2), arp_pluck(f, vel(0.052, 0.18)), pan=pan)

        # --- counter-melody: viola line answering the motif, 2nd pass
        if second:
            counter_pat = [2, -1, 1, -1, 0, -1, 1, 2]
            for s8 in range(8):
                if counter_pat[s8] >= 0:
                    f = chord[counter_pat[s8]]
                    add(S["counter"], bt + s8 * BEAT / 2 + human(4),
                        string_note(f, BEAT * 0.95, vel(0.085), fc=1300), pan=0.3)
            # string run up into the next 2-bar phrase
            if bar in (5, 7):
                scale = [chord[0], chord[1], chord[2], chord[3],
                         chord[0] * 2, chord[1] * 2, chord[2] * 2, chord[3] * 2]
                for i, f in enumerate(scale):
                    add(S["counter"], bt + (3.0 + i * 0.125) * BEAT,
                        string_note(f, 0.16, 0.05 + 0.008 * i, fc=2200),
                        pan=-0.4 + 0.11 * i)

        # --- boss layer: tritone brass, minor-2nd ostinato, heartbeat
        for s8 in range(8):
            of = chord[ost[s8]] * 2 * 2 ** (1 / 12)
            add(S["boss"], bt + (s8 + 0.5) * BEAT / 2,
                string_note(of, 0.16, 0.055, fc=1500), pan=0.3 if s8 % 2 else -0.3)
        add(S["boss"], bt + 2 * BEAT,
            brass_stab([f * 2 * 1.414 for f in chord], 0.7, 0.065))
        for beat in range(4):
            add(S["boss"], bt + beat * BEAT, timpani(49.0, 0.40))
            add(S["boss"], bt + (beat + 0.28) * BEAT, timpani(43.7, 0.26))
    return S


def pump_env(depth, kicks_per_beat=1):
    """Sidechain gain envelope: dips on each kick, recovers over ~110ms."""
    t = np.arange(N) / SR
    period = BEAT / kicks_per_beat
    phase = np.mod(t, period)
    dip = (1.0 - np.exp(-phase / 0.005)) * np.exp(-phase / 0.11)
    return (1.0 - depth * dip)[:, None]


def dotted_delay(send, wet_gain=0.16, feedback=0.32):
    dlen = int(round(BEAT * 0.75 * SR))
    out = np.zeros_like(send)
    buf = np.zeros((dlen, 2))
    pos = 0
    # three passes so the feedback tail settles across the loop seam
    for p in range(3):
        for i in range(N):
            delayed = buf[pos]
            buf[pos] = send[i] + delayed * feedback
            if p == 2:
                out[i] = delayed * wet_gain
            pos += 1
            if pos >= dlen:
                pos = 0
    return out


def reverb(send, wet_gain=0.30, decay=1.7):
    """Circular convolution with a synthetic stereo hall IR (seamless loop)."""
    ir_len = int(decay * SR)
    t = np.arange(ir_len) / SR
    ir = np.column_stack([
        lp(rng.standard_normal(ir_len), 3800) * np.exp(-t / 0.55),
        lp(rng.standard_normal(ir_len), 3400) * np.exp(-t / 0.62),
    ])
    ir[:int(0.012 * SR)] *= np.linspace(0, 1, int(0.012 * SR))[:, None]
    out = np.zeros_like(send)
    for ch in range(2):
        spec = np.fft.rfft(send[:, ch]) * np.fft.rfft(ir[:, ch], N)
        out[:, ch] = np.fft.irfft(spec, N)
    rms = float(np.sqrt(np.mean(out ** 2))) + 1e-9
    return out / rms * wet_gain


def master(mix, drive=0.85, ceiling=0.89, target_rms=None):
    # FFT EQ (circular = seamless): sub control, mud cut, presence, de-harsh
    spec = np.fft.rfft(mix, axis=0)
    freqs = np.fft.rfftfreq(N, 1 / SR)
    def shelf(fc, db, kind):
        x = np.log2(np.maximum(freqs, 1.0) / fc)
        s_curve = 1.0 / (1.0 + np.exp(-x * 2.2))
        if kind == "low":
            s_curve = 1.0 - s_curve
        return 10.0 ** (db / 20.0 * s_curve)
    eq = shelf(55, -2.5, "low") * shelf(320, -1.2, "low")
    eq = eq * shelf(3400, 1.4, "high") * shelf(7200, -1.6, "high")
    eq = eq * (1.0 - np.exp(-(freqs / 28.0) ** 2))  # subsonic highpass
    mix = np.fft.irfft(spec * eq[:, None], N, axis=0)
    # gentle bus compression: linked envelope, ~2:1 above -14 dBFS
    level = np.max(np.abs(mix), axis=1)
    a_atk = np.exp(-1.0 / (0.008 * SR))
    a_rel = np.exp(-1.0 / (0.16 * SR))
    env = signal.lfilter([1 - a_rel], [1, -a_rel], level)
    env = np.maximum(env, signal.lfilter([1 - a_atk], [1, -a_atk], level) * 0.85)
    thresh = 0.20
    over = np.maximum(env / thresh, 1.0)
    gain = (over ** -0.5)[:, None]  # 2:1
    mix = mix * gain * 1.35  # makeup
    y = np.tanh(mix * drive) / np.tanh(drive)
    if target_rms:
        rms = float(np.sqrt(np.mean(y ** 2)))
        y = y * (target_rms / max(rms, 1e-9))
    peak = np.max(np.abs(y))
    if peak > ceiling:
        y = y * (ceiling / peak)
    return y


def build_variants(S):
    delay_send = S["motif"] * 0.9 + S["pads"] * 0.35 + S["brass"] * 0.2
    wet_delay = dotted_delay(delay_send)
    wet_verb = reverb(S["pads"] * 0.8 + S["brass"] * 0.7 + S["motif"] * 0.6
                      + S["timpani"] * 0.4, wet_gain=0.055)

    def mix(layers, pump_depth=0.0, kicks=1, delay_g=1.0, verb_g=1.0, target_rms=0.16):
        m = np.zeros((N, 2))
        env = pump_env(pump_depth, kicks) if pump_depth > 0 else None
        for name, gain, pumped in layers:
            layer = S[name] * gain
            if name in ("pads", "strings", "arp", "counter", "brass", "motif"):
                # mid/side widening for orchestral sections (drums/bass stay mono-solid)
                mid = (layer[:, 0] + layer[:, 1]) * 0.5
                side = (layer[:, 0] - layer[:, 1]) * 0.5 * 1.75
                layer = np.column_stack([mid + side, mid - side])
            if pumped and env is not None:
                layer = layer * env
            m += layer
        m += wet_delay * delay_g + wet_verb * verb_g
        return master(m, target_rms=target_rms)

    variants = {}
    variants["intro"] = mix([
        ("timpani", 0.65, False), ("strings", 0.55, False), ("pads", 0.95, False),
        ("motif", 1.0, False), ("bass8", 0.28, False),
    ], delay_g=1.1, verb_g=1.15, target_rms=0.085)
    variants["groove"] = mix([
        ("drums_groove", 1.0, False), ("bass8", 1.0, True), ("strings", 0.95, True),
        ("pads", 1.0, True), ("brass", 0.65, True), ("timpani", 0.45, False),
        ("arp", 0.7, True),
    ], pump_depth=0.34, target_rms=0.155)
    variants["full"] = mix([
        ("drums_groove", 1.0, False), ("drums_full", 1.0, False), ("bass16", 1.0, True),
        ("strings", 1.05, True), ("pads", 1.05, True), ("brass", 1.0, True),
        ("timpani", 0.5, False), ("arp", 1.0, True), ("fx", 1.0, False), ("counter", 0.9, True),
    ], pump_depth=0.40, target_rms=0.175)
    variants["motif"] = mix([
        ("drums_groove", 1.0, False), ("drums_full", 0.9, False), ("bass16", 1.0, True),
        ("strings", 1.0, True), ("pads", 1.05, True), ("brass", 0.8, True),
        ("timpani", 0.5, False), ("arp", 0.85, True), ("fx", 1.0, False),
        ("motif", 0.95, False), ("counter", 1.0, True),
    ], pump_depth=0.40, delay_g=1.15, target_rms=0.175)
    variants["boss"] = mix([
        ("drums_groove", 1.05, False), ("drums_boss", 1.0, False),
        ("drums_full", 0.85, False), ("bass16", 1.12, True), ("strings", 1.05, True),
        ("pads", 1.2, True), ("brass", 1.05, True), ("boss", 1.0, False),
        ("timpani", 0.65, False), ("arp", 0.8, True), ("fx", 1.0, False), ("counter", 0.7, True),
    ], pump_depth=0.44, kicks=2, verb_g=1.1, target_rms=0.19)
    # FINALE (corridor pilot, Dec 28, 2026): the final-30-seconds
    # approach swell — the motif mix at full stretch plus doubled
    # timpani/brass/fx weight, so the road into the boss audibly
    # leans forward. Same stems, same loop grid: the switch lands on
    # the shared bar boundary like every other variant change.
    variants["finale"] = mix([
        ("drums_groove", 1.0, False), ("drums_full", 1.0, False), ("bass16", 1.05, True),
        ("strings", 1.1, True), ("pads", 1.1, True), ("brass", 1.15, True),
        ("timpani", 0.85, False), ("arp", 0.95, True), ("fx", 1.25, False),
        ("motif", 1.0, False), ("counter", 1.05, True),
    ], pump_depth=0.42, delay_g=1.2, verb_g=1.1, target_rms=0.185)
    return variants


def write_wav(path, data):
    pcm = np.clip(data, -1.0, 1.0)
    ints = (pcm * 32767.0).astype("<i2")
    with wave.open(path, "wb") as w:
        w.setnchannels(2)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(ints.tobytes())


def stats(name, data):
    rms = float(np.sqrt(np.mean(data ** 2)))
    peak = float(np.max(np.abs(data)))
    mono = data.mean(axis=1)
    spec = np.abs(np.fft.rfft(mono * np.hanning(N))) ** 2
    freqs = np.fft.rfftfreq(N, 1 / SR)
    bands = {}
    for lo, hi, label in ((20, 80, "sub"), (80, 250, "low"), (250, 2000, "mid"),
                          (2000, 8000, "high"), (8000, 20000, "air")):
        m = (freqs >= lo) & (freqs < hi)
        bands[label] = float(spec[m].sum() / spec.sum())
    seam = float(np.max(np.abs(data[0] - data[-1])))
    print(f"{name:7s} rms={rms:.4f} ({20*np.log10(rms):6.1f} dBFS) peak={peak:.3f} "
          f"crest={peak/max(rms,1e-9):.1f} seam_jump={seam:.4f} "
          + " ".join(f"{k}={v:.2f}" for k, v in bands.items()))


def main():
    import sys
    only = None
    if "--only" in sys.argv:
        only = sys.argv[sys.argv.index("--only") + 1]
    here = os.path.dirname(os.path.abspath(__file__))
    assets = os.path.join(os.path.dirname(here), "assets")
    os.makedirs(assets, exist_ok=True)
    print(f"Rendering {BARS} bars @ {BPM} BPM = {N/SR:.3f}s loop, {N} frames")
    S = render_stems()
    for name, stem in S.items():
        r = float(np.sqrt(np.mean(stem ** 2)))
        print(f"  stem {name:14s} rms={r:.4f} peak={np.max(np.abs(stem)):.3f}")
    variants = build_variants(S)
    for name, data in variants.items():
        if only is not None and name != only:
            continue # stem humanization is unseeded per-call: never re-render shipped loops
        path = os.path.join(assets, f"music_{name}.wav")
        write_wav(path, data)
        stats(name, data)
        print(f"  -> {path} ({os.path.getsize(path)/1e6:.2f} MB)")


if __name__ == "__main__":
    main()
