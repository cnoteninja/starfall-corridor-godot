# Starfall Corridor — Audio Spec: HTML (WebAudio) vs Godot (AudioStreamWAV)

Source of truth: `~/workspace/games/starfall-corridor/index.html` lines 72–247 (synth +
scheduler), 275–500 (call sites), 341–345 (upgrade arpeggio), 1357–1360 (low hull, visual
only). Godot port: `~/workspace/games/starfall-corridor-godot/scripts/main.gd` lines 93–113
(state), 919–1073 (all audio), call sites at 279, 485, 520, 637, 684, 713.
This file is a spec only — `main.gd` was not edited.

Design rules (non-negotiable):
- **Kill = chunky 90s RTS boom**: low-passed noise + sub thump, NO musical tone, NO TV-static crackle.
- **Shard = crystalline space ping**: detuned sine partials gliding up, shimmering tail.
- **Music = Evangelion-style orchestral march, 116 BPM**: timpani, string ostinato, choir pads,
  brass stabs, lonely piano motif. No club kick/hats.

---

## 0. Ranked gaps (summary)

1. **Music arrangement is ~15% ported.** Godot has a static 8-bar (really 2× identical 4-bar)
   sine-pad loop. Missing: 128-bar section structure (sparse intro → full), 16th-note sawtooth
   ostinato (Godot plays a wrong-pattern 8th-note sine arpeggio), cello/sub bass line, choir
   bandpass pads with detune pairs, brass stabs, tritone boss brass, minor-2nd boss ostinato,
   boss heartbeat timpani, cymbal swells, high string tremolo, piano motif pattern, feedback
   delay, and every pitch sweep on the timpani. See §4.
2. **Five SFX missing entirely in Godot**: dash, shield (Aegis), enemy hit, crit, upgrade/
   evolution arpeggio. Boss death has only the big boom — the 4-chord fanfare is missing.
3. **Phase-math bug in every Godot sweep**: `sin(TAU * f(t) * t)` with time-varying `f` does not
   produce frequency `f(t)`; instantaneous frequency is `f + t·f′`. Shoot sweep crosses 0 Hz and
   goes negative; boom sub ends at −14 Hz; ping overshoots to 2640 Hz then drops. All sweeps must
   integrate phase (§1.3). This alone makes shoot/boom/ping sound wrong vs HTML.
4. **Boom is too clean/pitched and too short**: single fixed noise burst, constant ~293 Hz
   one-pole, dominant pure sub sine (0.9) — reads as a musical tone, violating the design rule.
   HTML: two noise layers with sweeping lowpass (1100→90 Hz, then 600→70 Hz collapse at +70 ms),
   random playback rate 0.72–0.86, sub 140→30 Hz at lower relative level, 0.60/0.95 s tails.
   Godot: 0.45/0.80 s, identical sample every kill, no throttle (HTML throttles small booms to
   70 ms), played ~8 dB quieter.
5. **Ping lost its crystal**: Godot = 2 sines, fixed 1320 Hz start. HTML = 5 gliding layers on a
   13-step combo scale (E5→E7, ratio up to 5.04×). Godot combo pitch_scale caps at 1.72× and
   starts at 1.06× on the *first* pickup (HTML starts at scale[0]).
6. **Warning klaxon wrong notes/waveform/rhythm**: Godot continuous sine 440/587 Hz, no gaps,
   phase clicks at switches. HTML: square 740 Hz (0.30 s) / 554 Hz (0.18 s) alternating with
   gaps, 3 cycles over 1.23 s.
7. **Player-hit sound conflated**: Godot `snd_hit` (noise + 160 Hz sine) is used *only* for
   player damage; enemy hits/crits are silent. HTML player hit is a distinct saw/square dive +
   noise + double 880 Hz alarm beep.
8. **Balance/buses**: HTML music bus 0.5, SFX bus 0.85 (persisted, `,`/`.` volume keys). Godot
   music −13 dB (0.224, ≈7 dB under HTML), per-sound dB values that invert several relative
   levels (warn and player-hit too loud, boom/shoot too quiet — see per-sound tables).
9. **No per-trigger variation**: HTML randomizes shoot base pitch, hit pitch, boom noise offset +
   playback rate. Godot bakes one sample at startup; every kill/shoot is bit-identical.
10. **22050 Hz sample rate** caps ping top partial (up to 17.6 kHz in HTML) and cymbal/snare air;
    use 44100 Hz (§1.4).

Sounds silent in **both** versions (parity, not gaps — §3.14): UI click/start, game over, win
sting (beyond boss fanfare), low-hull alarm, streak banner, mini-boss spawn, and every weapon
except the main cannon (ion beam, tesla, seekers, gravity, drones, chain, nova splash,
ricochet, enemy/boss fire). Optional new-sound designs are given, clearly marked non-parity.

---

## 1. Global architecture

### 1.1 HTML buses and routing

| Bus | Default gain | Persisted | Carries |
|---|---|---|---|
| `AC._master` | 0.5 (`localStorage starfallVol`, `,`/`.` ±0.1, clamp 0–1) | yes | all music voices, delay return, **upgrade arpeggio** (quirk: gated by `musicOn`, not `sfxOn`) |
| `AC._sfx` | 0.85 (`starfallSfxVol`, clamp 0–1.2) | yes | every `sfx*` function |
| `AC._delay` | feedback 0.32, wet 0.18 → master | — | delay time 0.75 beat = **0.38793 s**; fed by `vocalChop` (choir) and piano motif only |

All sources mono. No limiter/compressor; boom layer sum can exceed 1.0 in float and clip at the
destination — in Godot, bake with headroom or soft-clip (§1.5).

Music scheduler: `setInterval(scheduleMusic, 80 ms)`, schedules 0.22 s ahead, 8th-note steps.
Starts on first `initAudio()` (pointer down / Enter / HUD button), then runs in **every** state
(title, upgrade, dead, win) while `musicOn`. Toggling music off freezes `step`; already-scheduled
notes ring out; toggling on resumes from the frozen step. SFX require `AC.state==='running'`.

Godot current: one `music_player` at −13 dB, started in `start_run()`, never stopped on
dead/win/upgrade; M toggles `play()`/`stop()` (restarts loop from 0). Pool of 10
`AudioStreamPlayer`s, round-robin (steals the 11th concurrent sound, whatever it is). No volume
keys, no persistence, no delay, no buses. `play_sfx(stream, vol_db, pitch)` is the only entry.

**Recommended Godot structure**: bake each SFX at HTML *raw* gains (tables below), play SFX at
−1.4 dB (=0.85) and music at −6.0 dB (=0.5) to reproduce bus balance; or bake effective gains
(raw × bus) and play at 0 dB. Per-sound `volume_db` then only carries intentional variation
(e.g. boom pitch jitter). Add throttles (§3) and 4–8 baked variants for boom/shoot/hit, or
`pitch_scale = randf_range(0.94, 1.06)` per trigger (note: pitch_scale also scales duration —
acceptable for boom/shoot, matches HTML playback-rate behaviour).

### 1.2 The three HTML voice primitives (everything is built from these)

**`tone(freq, t, dur, type='sine', vol=0.15, slideTo=null, dest=master)`** (L92–101)
- Oscillator `type` ∈ sine/square/sawtooth/triangle.
- Frequency: `freq` at `t`; if `slideTo`, **exponential** ramp to `slideTo` at `t+dur`:
  `f(τ) = freq · (slideTo/freq)^(τ/dur)`, τ = time since note start.
- Filter: biquad **lowpass, 900 Hz if sawtooth else 3200 Hz**, Q default (1.0), fixed (no sweep).
- Gain envelope: linear attack 0 → `vol` in **0.012 s**, then exponential decay `vol` → 0.0001
  at `t+dur`: `env(τ) = vol · (0.0001/vol)^((τ−0.012)/(dur−0.012))` for τ > 0.012.
  Oscillator stops at `t+dur+0.05` (inaudible tail).
- Returns the gain node (piano motif additionally connects it to the delay).

**`vocalChop(freq, t, dur=0.42)`** (L102–111) — choir pad voice
- Sawtooth at `freq`, vibrato LFO **5.2 Hz**, depth **±0.6% of freq** (`lg.gain = freq*0.006`).
- **Bandpass 950 Hz, Q 1.1** (the vowel/formant colour).
- Envelope: linear attack 0 → **0.055** in 0.05 s, **hold 0.055 until 0.55·dur**, exponential
  decay → 0.0001 at `dur`. Peak is hard-coded 0.055 regardless of caller.
- Routed to master **and** delay.

**`noiseHit(t, dur, vol, highpass, dest=master)`** (L112–119) — drums/dash/hurt noise
- Shared 1 s white-noise buffer (uniform −1..1), looped, random start offset 0–0.5 s.
- **Highpass** at `highpass` Hz, Q default. Gain is **constant `vol`** (rectangular envelope —
  no attack/decay; source stops at `t+dur+0.05`, so audible length is dur+0.05 with an abrupt
  cut). The highpass + short dur is what makes it a tick/snare rather than static.

**`supersaw(freq,t,dur,vol)`** (L182–192) is **dead code** — defined, never called. Ignore
(3 saws detuned ±11 cents, lowpass sweep 1700→420 Hz, peak vol·1.7, into master+delay).

### 1.3 GDScript WAV-synthesis toolkit (concrete formulas)

Render at `RATE = 44100`. For every voice, integrate phase — never `sin(TAU*f(t)*t)`:

```gdscript
# waveform from phase in cycles
func wave(kind: int, ph: float) -> float:
    var p = ph - floor(ph)
    match kind:
        0: return sin(TAU * p)                                   # sine
        1: return 1.0 if p < 0.5 else -1.0                       # square
        2: return 2.0 * p - 1.0                                  # sawtooth
        3: return 2.0 * absf(2.0 * p - 1.0) - 1.0                # triangle (starts -1; HTML osc starts 0 rising: use 1.0-2.0*absf(2.0*p-1.0) shifted, or ph+0.25)
    return 0.0

# per-voice render loop skeleton (add into a PackedFloat32Array mix buffer)
var ph = 0.0
for i in n:
    var tau = float(i) / RATE
    var f = f0 * pow(f1 / f0, tau / dur)        # exponential slide; f1==f0 for steady
    ph += f / RATE
    var env = vol * (tau / 0.012) if tau < 0.012 else vol * pow(0.0001 / vol, (tau - 0.012) / (dur - 0.012))
    mix[start + i] += lp_step(wave(kind, ph)) * env
```

Notes:
- Naive square/saw alias. The HTML `tone()` lowpass (900 Hz saw / 3200 Hz other) hides most of
  it; replicate with a one-pole lowpass per voice (below) and/or PolyBLEP. At 44100 Hz with the
  900 Hz saw filter, naive + one-pole is close enough.
- One-pole lowpass, time-varying cutoff (boom sweep): state `y`;
  `a = 1.0 - exp(-TAU * fc / RATE)`; `y += a * (x - y)`. At 22050 Hz Godot's current boom
  `a=0.08` ≈ fc 293 Hz constant; hit `a=0.25` ≈ fc 1010 Hz.
- One-pole highpass (noiseHit): `a = exp(-TAU * fc / RATE)`; `y = a * (y + x - x_prev)`.
- Bandpass (choir): two one-poles in series (HP then LP) or RBJ biquad with fc 950, Q 1.1 —
  biquad coefficients are a few lines and match WebAudio exactly; prefer RBJ for bandpass and
  for the boom lowpass (Q 0.6).
- Exponential envelope as above; do **not** substitute `exp(-k·t)` with a guessed k unless
  `k = ln(vol/0.0001)/(dur−0.012)`. (Godot's current `exp(-9t)` boom is still at 1.7% at its
  0.45 s end vs HTML's 0.0001 floor — and has no 12 ms attack shaping on the noise.)
- Noise: `randf()*2.0-1.0` white, generated fresh per baked variant. HTML reuses one 1 s buffer
  with random offset and (boom) playbackRate 0.72–0.86 — equivalent to resampling noise at
  0.72–0.86×, which also darkens it. Bake 6 boom variants with noise pre-filtered accordingly,
  or bake 1 and use `pitch_scale` 0.92–1.08 (less darkening, acceptable).

### 1.4 Sample rate / format

Godot currently: 22050 Hz, 16-bit mono, hard clamp in `_wav()` (L951–966). HTML runs at the
device rate (typically 44100/48000). Ping top partial reaches 3322.4·5.3 ≈ **17.6 kHz**;
cymbal highpass is 6800 Hz; shoot square harmonics exceed 11 kHz. **Use 44100 Hz for all SFX
and music.** Memory: music section loops §4.6; SFX are all < 2 s (≈176 KB each at 44100/16-bit).

### 1.5 Clipping / headroom

HTML float mix can exceed 1.0 (boom raw layer peaks sum to 0.85+0.5+0.4+0.22 ≈ 1.97 before the
0.85 bus; in practice noise peaks rarely align with sub peak). Godot `_wav()` hard-clamps —
audible crunch on boom/big-boom and music accents. Bake with a soft clip
`y = tanh(x)` or scale boom mix by 0.65 and music by 0.8, then set player dB to restore level.
Tanh on the boom actually helps the chunky sampled feel; keep it off the ping (crystal = clean).


---

## 2. Relative level map (HTML, effective = raw × bus)

| Sound | Loudest layer (raw) | Bus | Effective peak | Character |
|---|---|---|---|---|
| Kill boom (small) | noise 0.6375 | 0.85 | 0.54 | loudest routine SFX |
| Kill boom (big) | noise 0.85 | 0.85 | 0.72 | |
| Boss down | big boom + fanfare 0.045×3 | 0.85 | 0.72 + 0.11 | |
| Player hit | saw 0.17 | 0.85 | 0.145 | |
| Warning klaxon | square 0.085 | 0.85 | 0.072 | |
| Shard ping | sine 0.085 (+4 layers) | 0.85 | ≈0.16 summed | |
| Crit hit | triangle 0.075 ×4 staggered | 0.85 | 0.064/note | |
| Dash | noise 0.11 | 0.85 | 0.094 | |
| Shield | sine 0.055×3 + tri 0.05 | 0.85 | ≈0.18 summed | |
| Upgrade arp | saw 0.05 + tri 0.04 | **0.5** | 0.045/note | quiet, under music |
| Shoot | saw 0.030 | 0.85 | 0.026 | quietest, high rate |
| Enemy hit | square 0.026 | 0.85 | 0.022 | |
| Music timpani | sine 0.62 | 0.5 | 0.31 | loudest music layer |
| Music sub bass | sine 0.26 | 0.5 | 0.13 | every 8th |
| Music cello | saw 0.16 (LP 900) | 0.5 | 0.08 | |
| Music choir | 0.055 ×8 voices | 0.5 | ≈0.22 summed | + delay |
| Music ostinato | saw 0.045/0.036 | 0.5 | 0.023 | 16ths |
| Music brass | saw 0.045 + sq 0.02, ×4 | 0.5 | ≈0.13 summed | |
| Music piano | tri 0.075 + sine 0.028 | 0.5 | 0.05 | + delay |

Godot current effective peaks for contrast: boom small ≈0.18·(noise sd) + sub 0.9·0.8·0.224 ≈
0.16 sub-dominated; boom big ≈0.29; ping ≈0.09; shoot 0.044 (sine — louder but duller than
HTML); player hit ≈0.40 (far too loud); warn ≈0.15 (2× HTML); music pad ≈0.065 summed,
timpani 0.076 (4× under HTML). Fix via §1.1 bus scheme.

---

## 3. SFX, sound by sound

Conventions: "HTML" = exact parameters; all `tone()` layers use §1.2 envelope (12 ms linear
attack, exp decay to 0.0001 at dur) and filter (saw LP 900 Hz, else LP 3200 Hz) unless noted.
Volumes are raw (pre-bus). "Bake" = concrete Godot WAV parameters to match.

### 3.1 Kill boom — small (normal enemy) and big (bulwark / mini-boss) — `sfxExplode(big)` L132–153

Trigger: `killEnemy()`; `big = (type==='bulwark')` — includes gold mini-boss squadron ships.
Throttle: small booms max 1 per **70 ms** (big never throttled, but updates the timer).
`v = big ? 1.0 : 0.75`. Four layers:

| # | Layer | Start | Dur | Peak (raw) | Pitch / filter |
|---|---|---|---|---|---|
| 1 | Noise boom A | 0 | big 0.95 / small 0.60 s | 0.85·v (0.85 / 0.6375) | white noise, playbackRate 0.72+rand·0.14, **lowpass Q 0.6 sweeping exp (big 900 / small 1100) → 90 Hz** over dur; gain exp attack 0.0001→peak in 0.012 s, exp decay →0.0001 at dur |
| 2 | Noise collapse B | +0.07 s | big 0.70 / small 0.45 s | 0.5·v (0.5 / 0.375) | same noise/rate, lowpass **600 → 70 Hz**, same envelope shape |
| 3 | Sub thump | 0 | big 0.80 / small 0.50 s | 0.4·v (0.4 / 0.3) | sine **(big 110 / small 140) → 30 Hz** exp slide |
| 4 | Body | +0.05 s | 0.55 s | 0.22·v (0.22 / 0.165) | triangle **72 → 34 Hz** exp slide |

Total tail ≈0.95 s (big) / 0.60 s (small). No musical pitch: sub/body are below/at the bottom
of pitch perception and buried under swept noise; the *sweeping* lowpass (bright crack →
muffled thud in ~100 ms) is the 90s RTS sample character. No highpassed/static component at all.

**Godot current** (`_make_boom(dur,gain)`, L1011–1023; small 0.45 s/gain 0.8 @ −13 dB, big
0.80 s/gain 1.0 @ −8 dB, L637): one noise source through constant one-pole `a=0.08` (≈293 Hz),
`lp*1.6` (noise sd ≈0.19 after gain — much weaker than the sub), plus sine sub
`sin(TAU·lerp(90,38,t/dur)·t)·0.9` — phase bug: instantaneous freq = 90 − 104·(t/dur), crosses
0 at 86% and ends −14 Hz; amplitude 0.9 dominates the mix → **pitched musical hum**, exactly
what the design rule forbids. Envelope `exp(−9t)`, no attack, no second collapse, no cutoff
sweep, no random rate, identical every kill, no throttle, ~8 dB quiet, hard-clamp risk
(`lp*1.6 + 0.9` can exceed 1.0 before gain).

**Bake (per size, 6 variants each or 1 + pitch jitter 0.92–1.08):**
- Buffer 0.65 s (small) / 1.0 s (big) @44100.
- Noise A: white noise resampled at rate r = 0.72+rand·0.14 (linear interp), RBJ lowpass Q 0.6,
  fc(τ) = cut0·(90/cut0)^(τ/dur), cut0 = 1100/900; env exp-attack 12 ms to 0.85·v, exp decay
  to 0.0001 at dur (0.60/0.95).
- Noise B: independent noise, start sample 0.07·RATE, dur 0.45/0.70, fc 600→70 exp, peak 0.5·v.
- Sub: sine phase-integrated f(τ)=(140 or 110)·(30/f0)^(τ/dur), dur 0.50/0.80, peak 0.4·v,
  §1.2 envelope. Body: triangle 72→34, start +0.05, dur 0.55, peak 0.22·v.
- Sum, soft-clip `tanh(0.9·x)`, play at −1.4 dB. Throttle small to 70 ms in `kill_enemy`.

### 3.2 Explosion size variants (mine / nova splash / player death / boss)

HTML has exactly **two** explosion sizes (small/big above) plus boss-down (§3.10). Mine death =
small boom. Nova/Torpedo splash detonation = **silent** (only the kill boom if something dies).
Chain lightning, gravity pulse, tesla zap, ion beam: silent. Player death: no boom at all —
only the player-hit sound (§3.6) then silence + music. Godot matches this structure (small/big
only; boss = big boom alone). Parity except boss fanfare. Optional non-parity additions in §3.14.

### 3.3 Shard ping (pickup, incl. Fusion Reactor pickup) — `sfxPickup()` L164–173

Combo: if last pickup < **900 ms** ago, `combo = min(combo+1, 12)`, else combo = 0. Base freq
from a 13-note scale (whole-tone-ish climb, E5→E7):

`[659.25, 739.99, 830.61, 987.77, 1108.7, 1318.5, 1479.98, 1661.2, 1975.5, 2217.5, 2637, 2959.96, 3322.4]`
(ratios to first: 1.0, 1.122, 1.26, 1.498, 1.682, 2.0, 2.245, 2.52, 2.997, 3.364, 4.0, 4.49, 5.04)

Five layers, all sine except #4, all gliding **up** exponentially (crystalline FM-ish chirp):

| # | Start | Freq sweep | Dur | Peak |
|---|---|---|---|---|
| 1 sub sweep | 0 | f·0.5 → f·1.5 | 0.34 | 0.050 |
| 2 main crystal | 0 | f → f·1.335 (up a fourth) | 0.30 | 0.085 |
| 3 detuned shimmer | +0.015 | f·2.02 → f·2.7 | 0.22 | 0.040 |
| 4 glassy sparkle | 0 | f·3.98 → f·5.3 (triangle) | 0.12 | 0.022 |
| 5 echoing fifth | +0.07 | f·1.5 → f·2.0 | 0.26 | 0.030 |

No throttle (every shard rings; overlaps build the shimmer). Reactor pickup plays the same ping,
then opens the upgrade screen. Note layer 4 at combo 12 sweeps 13.2→17.6 kHz.

**Godot current** (`_make_ping`, L1026–1035; played −16 dB, pitch 1+min(combo,12)·0.06, L713):
0.5 s, two sines `sin(TAU·f·t)·0.4 + sin(TAU·1.5f·t)·0.18`, f = lerp 1320→1980 over 0.167 s
then constant — phase bug makes instantaneous f climb 1320→2640 then snap to 1980. No sub
sweep, no detuned 2.02× shimmer, no sparkle, no echo fifth, envelope `exp(−7t)` (no attack
shaping), base pitch 2× HTML's combo-0, combo pitch caps 1.72× vs HTML 5.04×, first pickup
already pitch 1.06 (combo pre-incremented, L711) vs HTML scale[0], combo window 1.2 s vs
0.9 s, reactor pickup **silent** (L707–708: only shards ping).

**Bake:** one WAV per combo step is cleanest (13 × 0.4 s) — or bake combo-0 and use
`pitch_scale = scale[combo]/scale[0]` (duration shrinks at high combo; HTML keeps duration —
prefer 13 bakes, trivial cost). Each: 5 phase-integrated sine/triangle layers per table,
§1.2 envelopes, LP 3200 on all (layer 4 triangle through LP 3200 in HTML — mostly fundamental
survives; keep filter for parity). Play −1.4 dB, no throttle. Fix combo: window 0.9 s, combo
starts 0, reactor also pings.

### 3.4 Shooting — main cannon only — `sfxShoot()` L123–126

Throttle **50 ms**. `base = 1180 + rand·220 + projectiles·45` Hz (more barrels = higher pitch).
Two layers, both diving exponentially:
- sawtooth base → base·0.28, dur 0.13, peak 0.030 (LP 900)
- square base·1.5 → base·0.63, dur 0.10, peak 0.016 (LP 3200)

**No distinct sounds per weapon in either version.** Drones firing, seeker launch, gravity
pulse, tesla zap, ion beam (constant — silent), chain arc, ricochet bounce, enemy/boss shots:
all silent in HTML and Godot. Split Shot only raises `base` via projectiles count.

**Godot current** (`_make_shoot`, L1038–1047; −18 dB, throttle 90 ms, L277–279): single sine,
f = lerp 1500→420 over 0.14 s with phase bug (instantaneous f = 1500 − 15428·t, crosses 0 at
97 ms, ends −660 Hz — a weird downward chirp-then-reverse), `exp(−18t)`, peak 0.35·0.126 =
0.044. Duller (sine vs saw+square), fixed pitch, slower throttle (audible gaps at high fire
rate), no projectile-count pitch.

**Bake:** 0.14 s buffer; saw base 1250→350 (0.28×) peak 0.030 LP900 + square 1875→788 peak
0.016 LP3200, §1.2 envelopes; per trigger `pitch_scale = (1180+rand·220+projectiles·45)/1250`;
throttle 50 ms; play −1.4 dB. (Baking at base 1250 and pitch-scaling ±10% is inaudibly
different from HTML's fresh oscillators.)

### 3.5 Enemy hit + crit — `sfxHit(crit)` L128–131 — **missing in Godot**

Non-crit (throttle 55 ms; crit bypasses throttle but resets timer):
- square f → f·0.6, dur 0.07, peak 0.026, f = 620+rand·260
- sine f·2.76 steady, dur 0.05, peak 0.020 (inharmonic metallic clang partial)
Crit: triangle arpeggio **[1568, 2093, 2637, 3136]** (G6 C7 E7 G7), staggered **35 ms**,
each dur 0.18, peak 0.075, no slide. Boss bullet hits: silent in HTML (only enemy hits call
`sfxHit`, L429; boss branch L442 has no sound) — Godot also silent there.

**Godot:** nothing. `hit_enemy`/`damage_enemy` (L581–626) play no sound; `snd_hit` is
player-damage only. Combat therefore has shoot + boom but no impact tick — biggest moment-to-
moment feedback gap after music.

**Bake:** hit = 0.08 s: square 750→450 peak 0.026 + sine 2070 peak 0.020 dur 0.05, pitch jitter
0.83–1.17 per trigger (≈620–880 base), throttle 55 ms. Crit = 0.30 s buffer, 4 triangles at
0/35/70/105 ms, freqs above, dur 0.18 each, peak 0.075, §1.2 envelope, LP 3200. Play −1.4 dB.

### 3.6 Player hit / hurt — `sfxPlayerHit()` L154–157

Four layers (no throttle; invuln 0.8 s gates repeats):
- sawtooth 196 → 65 Hz, dur 0.32, peak 0.17 (LP 900)
- square 147 → 55 Hz, start +0.02, dur 0.30, peak 0.10
- noiseHit dur 0.24, vol 0.16, **highpass 420 Hz** (rectangular env, +0.05 tail)
- alarm: square 880 Hz steady ×2, starts +0.05 and +0.20, dur 0.12 each, peak 0.05
  (slideTo = 880 = no slide; §1.2 envelope makes them beeps, overlapping the dive)

**Godot current:** `snd_hit` (`_make_hit`, L1050–1060) @ −8 dB: noise through one-pole a=0.25
(≈1010 Hz lowpass — opposite filter direction vs HTML highpass) ×0.9 + sine 160 Hz ×0.5,
`exp(−11t)`, 0.3 s, effective peak ≈0.40 — nearly 3× HTML level, no pitch dive, no alarm
beeps, reads as a thud not a hull-breach alarm.

**Bake:** 0.40 s buffer, 4 layers per table (noise: white → one-pole HP 420, constant gain
0.16, cut at 0.29 s; add 3 ms fade at cut to avoid click — HTML clicks slightly, parity
optional). Play −1.4 dB.

### 3.7 Shield (Aegis block) — `sfxShield()` L158–160 — **missing in Godot**

- sines **[659.25, 987.77, 1318.5]** (E5 B5 E6) simultaneous, dur 0.45, peak 0.055 each
- triangle 1318.5 → 1975.5, start +0.04, dur 0.40, peak 0.05
Bright major chime, no noise. Godot shield branch (L676–683) is silent.
**Bake:** 0.5 s, layers as table, §1.2 envelopes, −1.4 dB.

### 3.8 Dash — `sfxDash()` L161–163 — **missing in Godot**

- noiseHit dur 0.26, vol 0.11, **highpass 900 Hz** (whoosh; rectangular env +0.05 tail)
- sine 240 → 1240 Hz, dur 0.24, peak 0.06
- triangle 480 → 1860 Hz, start +0.03, dur 0.20, peak 0.035
Upward sweep = acceleration. Godot dash (L258–261) silent.
**Bake:** 0.32 s, layers as table, −1.4 dB. (Optional improvement, non-parity: bandpass-sweep
the noise 900→3000 Hz for a real whoosh; HTML is static HP.)

### 3.9 Boss warning klaxon — `sfxWarning()` L174–176

3 cycles, period 0.42 s: square **740 Hz** dur 0.30 peak 0.085 at t = 0, 0.42, 0.84; square
**554 Hz** dur 0.18 peak 0.07 at t = 0.21, 0.63, 1.05. Last note ends 1.23 s. Notes overlap
(740 note still decaying when 554 starts) — two-tone klaxon with §1.2 exp envelopes, LP 3200.
Trigger: `spawnBoss()`, warning banner 2.6 s; boss state (and boss music layers) start
immediately in HTML.

**Godot current** (`_make_warn`, L1063–1072) @ −6 dB: 1.6 s continuous sine+octave
(`sin + 0.4·sin2f`) alternating 440/587.33 every 0.2 s, no gaps, attack `min(1,8t)` (125 ms),
decay only after 1.2 s, phase clicks at each switch (`sin(TAU·f·t)` with jumping f), peak
≈0.15 effective (2× HTML), wrong pitches (A4/D5 vs F#5/C#5), sine vs square. Warning state
2.6 s exists in Godot (L484) but music doesn't react.
**Bake:** 1.3 s buffer, 6 square notes per table, §1.2 envelopes, LP 3200 (one-pole), −1.4 dB.

### 3.10 Boss death — `sfxBossDown()` L177–180

`sfxExplode(true)` (§3.1 big) + fanfare: 4 major triads, sawtooth, peak 0.045/note, dur 0.62,
starts +0.35 s, staggered 0.17 s (last chord ends ≈1.48 s):
`[392, 493.88, 587.33]` G4 B4 D5 → `[523.25, 659.25, 783.99]` C5 E5 G5 →
`[659.25, 783.99, 987.77]` E5 G5 B5 → `[783.99, 987.77, 1174.7]` G5 B5 D6.
LP 900 (saw rule) keeps it brassy-mellow under the boom tail.
**Godot:** only `snd_boom_big @ −2 dB` (L520) — fanfare missing; win screen follows in silence.
**Bake:** big boom (§3.1) + separate 1.55 s fanfare WAV (12 saw voices per table) played
simultaneously, both −1.4 dB; or one combined 1.6 s bake. Combined is simpler and guarantees
sync.

### 3.11 Upgrade pick — L345 (inline in `chooseUpgrade`)

Arpeggio **[523.25, 659.25, 783.99, 1046.5]** (C5 E5 G5 C6), stagger **80 ms**, each note:
sawtooth peak 0.05 + triangle f·1.5 peak 0.04, dur 0.42, no slide. Routed to **master bus**
(0.5) and gated by `musicOn` — so it vanishes if music is off even with SFX on (quirk; decide
whether to preserve — recommend routing to SFX bus in Godot, note the deviation).
**Godot:** silent (`choose_upgrade` L770–784).
**Bake:** 0.75 s buffer, 8 voices per table; play −6 dB for parity level (or −1.4 dB on SFX bus
≈2.4× louder — choose deliberately).

### 3.12 Evolution / Fusion pick

HTML: **identical** to upgrade pick (§3.11) — no distinct evolution sound, even though
`evoCount`/banner differ. Reactor pickup = shard ping (§3.3), then the pick arpeggio.
Godot: silent, same as upgrade. Parity = use §3.11 bake for both. Optional non-parity: add a
sub sine 65.4→130.8 swell + choir chord under the arpeggio for evolutions only.

### 3.13 Mini-boss squadron spawn / streak banner

Both **silent in HTML and Godot** (banner text only: MINI-BOSS SQUADRON 1.6 s every 100 kills;
RAMPAGE/MASSACRE/UNSTOPPABLE/GATEKEEPER BAIT/CORRIDOR LEGEND at streak 25/50/100/150/200).
Parity = silence. Optional non-parity designs in §3.14.

### 3.14 Silent-in-both inventory + optional new sounds (non-parity)

| Event | HTML | Godot | Optional design if wanted |
|---|---|---|---|
| UI click / start / restart | silent (music just starts) | silent | short square 880→1320, 0.06 s, peak 0.04 |
| Game over (ship destroyed) | player-hit sound only, no boom/sting | `snd_hit` only | big boom §3.1 + descending triad Dm (587/440/293) saw 0.9 s |
| Win | boss fanfare §3.10 only | big boom only | §3.10 fanfare covers it |
| Low hull (≤30%) | visual pulse only (L1357) | no visual or audio | soft square 880 beep 0.09 s every 1.2 s, peak 0.03, only while ≤30% |
| Streak banner | silent | silent | rising triad per tier (base 523·2^(tier/6)) |
| Mini-boss spawn | silent | silent | 2 klaxon notes (554/740) quieter, peak 0.05 |
| Ion beam loop | silent | silent | looped saw 110 Hz + HP noise, gain ∝ ion level — needs loop player |
| Tesla zap / chain arc | silent | silent | noise burst HP 3000, 0.05 s, peak 0.05 + square 1800→600 |
| Seeker launch | silent | silent | noise HP 600 swell 0.3 s + sine 300→900 |
| Gravity pulse | silent | silent | sine 160→40, 0.8 s, peak 0.12 |
| Drone shots | silent | silent | reuse shoot bake at −12 dB, pitch 1.3 |
| Enemy/boss fire | silent | silent | keep silent (clarity) |
| Ricochet bounce | silent | silent | sine 2400, 0.04 s, peak 0.02 |
| Nova splash | silent | silent | small boom at −10 dB, pitch 1.4, throttled 90 ms |
| Pause / toggles | silent | silent | UI click above |


---

## 4. Music — full arrangement (HTML `scheduleMusic` L193–238)

### 4.1 Tempo, grid, harmony

- **116 BPM**, 4/4. Scheduler step = 8th note = **0.258621 s**; 16th = 0.129310 s;
  bar = **2.068966 s**; 4-bar chord loop = 8.2759 s.
- Chord loop (1 bar each, repeating): **Dm – B♭ – Gm – A** (harmonic-minor pull, A major is the
  dominant). Voicings are root-position stacks of 4 notes, used by choir/brass/ostinato/motif:

| Bar | Chord | `CHORDS[bar]` Hz (notes) | `BASS[bar]` Hz | Cello root (BASS·4) | Sub (BASS·2) |
|---|---|---|---|---|---|
| 0 | Dm | 293.66 D4, 349.23 F4, 440.00 A4, 587.33 D5 | 36.71 D1 | 146.84 D3 | 73.42 D2 |
| 1 | B♭ | 233.08 B♭3, 293.66 D4, 349.23 F4, 466.16 B♭4 | 29.14 B♭0 | 116.56 B♭2 | 58.28 B♭1 |
| 2 | Gm | 196.00 G3, 233.08 B♭3, 293.66 D4, 392.00 G4 | 24.50 G0 | 98.00 G2 | 49.00 G1 |
| 3 | A | 220.00 A3, 277.18 C#4, 329.63 E4, 440.00 A4 | 27.50 A0 | 110.00 A2 | 55.00 A1 |

- **Section structure**: `section = floor((totalBar % 128)/16)` — 8 sections × 16 bars =
  **128 bars = 264.83 s (4:25)** full cycle. `sparse = section 0`; `full = !sparse`;
  `build` (sections 1,5) is computed but **never used** — arrangement is effectively:
  - §0 (bars 0–15): sparse — no snare, no brass, no tremolo, choir one octave down single
    voices, ostinato quieter, piano motif on. (Intro)
  - §1,3,5,7: full + cymbal swell on last 8th of every bar.
  - §2,6: full, no cymbal, no motif.
  - §4: full + piano motif.
- **Boss mode** (`state==='boss'`, includes the 2.6 s warning in HTML) overlays on any section:
  heartbeat timpani, minor-2nd ostinato bite, tritone brass. No tempo/key change.

### 4.2 Layers (exact; all `tone()` = §1.2 envelope + filter, master bus 0.5)

`s8` = 8th-note index in bar (0–7). Beats: s8 0=beat1, 2=beat2, 4=beat3, 6=beat4.

**A. Timpani + marching kick** (sine pitch-dives, no club click except a noise tick):
| When | Voice | Peak |
|---|---|---|
| s8=0 | sine 73.4→36.7 Hz, dur 0.85 + noiseHit 0.05 s vol 0.06 HP 900 | 0.62 |
| s8=4 | sine 65.4→32.7, dur 0.70 + noiseHit 0.04 vol 0.05 HP 900 | 0.50 |
| full, s8=3 or 6 | sine 58.3→29.1, dur 0.40 | 0.34 |
| boss, every even s8 | sine 49→26, dur 0.50 ("heartbeat") | 0.42 |
Note timpani pitches are **fixed** (D2/C2/B♭1/G1 dives), not chord-rooted.

**B. Snare march + cymbal**: full only, s8=2 and 6: noiseHit 0.13 s vol 0.13 HP 1800 +
noiseHit at +0.02, 0.08 s vol 0.07 HP 3200. Cymbal: s8=7 in odd sections: noiseHit 0.70 s
vol 0.045 HP 6800 (rectangular env — a hiss shelf into the next bar, not a swell shape).

**C. String ostinato** (the tension engine): pattern of chord-tone indices per 8th
`ost = [0,0,2,0,0,3,2,1]`, freq = `chord[ost[s8]]·2`, played as **16ths**: on the 8th
(dur 0.16, peak full 0.045 / sparse 0.030) and again at +STEP/2 (dur 0.14, peak 0.036/0.024),
sawtooth LP 900. Per-bar freqs (Hz, 8ths; each repeated as 16th pair):

| Chord | s8: 0 | 1 | 2 | 3 | 4 | 5 | 6 | 7 |
|---|---|---|---|---|---|---|---|---|
| Dm | 587.32 | 587.32 | 880.00 | 587.32 | 587.32 | 1174.66 | 880.00 | 698.46 |
| B♭ | 466.16 | 466.16 | 698.46 | 466.16 | 466.16 | 932.32 | 698.46 | 587.32 |
| Gm | 392.00 | 392.00 | 587.32 | 392.00 | 392.00 | 784.00 | 587.32 | 466.16 |
| A | 440.00 | 440.00 | 659.26 | 440.00 | 440.00 | 880.00 | 659.26 | 554.36 |

Boss: extra saw at freq·1.059 (minor 2nd up) on the off-16th, dur 0.14, peak 0.024.

**D. Cellos/basses**: root = BASS·4 (table §4.1). Sawtooth root, dur 0.42, peak 0.16, on even
s8 (beats 1–4); sawtooth root·1.5 (fifth), dur 0.36, peak 0.13 at s8=6. **Sub sine root/2**
(= BASS·2), dur 0.50, peak 0.26, on **every** s8. LP 900 on saws.

**E. Choir pads**: at s8=0, dur STEP·7.6 = **1.9655 s** (≈whole bar).
Full: for each chord freq fq: `vocalChop(fq)` + `vocalChop(fq·1.003)` — 8 voices, sawtooth,
bandpass 950 Q1.1, vibrato 5.2 Hz ±0.6%, peak 0.055 each, attack 50 ms, hold to 55%, exp
release, into master + delay. Sparse: 4 voices at fq/2, no detune pair.

**F. Brass stabs**: full only, s8=0 and s8=5: per chord freq: sawtooth fq·2 dur 0.50 peak
0.045 + square fq·2.003 dur 0.50 peak 0.02 (8 voices). Boss extra: s8=4, sawtooth
fq·2·1.414 (tritone) dur 0.65 peak 0.04 ×4.

**G. Piano motif** (sparse or section 4): indices `motif = [null,3,null,2,null,1,2,null]` —
notes at s8 = 1,3,5,6, freq chord[idx]·2: triangle dur 1.3 peak 0.075 + sine freq·2 dur 0.7
peak 0.028, both also into delay (0.38793 s, fb 0.32, wet 0.18). Per chord: Dm 1174.66,
880, 698.46, 880; B♭ 932.32, 698.46, 587.32, 698.46; Gm 784, 587.32, 466.16, 587.32;
A 880, 659.26, 554.36, 659.26.

**H. High string tremolo**: full only, odd s8: sine chord[3]·4 → ·4.02 (slight upward drift),
dur 0.24, peak 0.016. (Dm 2349.32, B♭ 1864.64, Gm 1568, A 1760 Hz.)

**Delay**: choir + piano only; 0.38793 s (dotted-8th at 116 BPM), feedback 0.32, wet 0.18.
Everything else dry. No reverb.

### 4.3 One full bar, timeline (s8 grid; 16th ostinato implied)

| s8 | 0 | 1 | 2 | 3 | 4 | 5 | 6 | 7 |
|---|---|---|---|---|---|---|---|---|
| Timpani | 73.4 dive + tick | | | 58.3 dive | 65.4 dive + tick | | 58.3 dive | |
| Snare | | | HP1800+3200 | | | | HP1800+3200 | cymbal* |
| Ostinato idx | 0 | 0 | 2 | 0 | 0 | 3 | 2 | 1 |
| Cello | root | | root | | root | | root + fifth | |
| Sub | ● | ● | ● | ● | ● | ● | ● | ● |
| Choir | chord pad starts (1.97 s) | | | | | | | |
| Brass | stab | | | | (boss tritone) | stab | | |
| Piano† | | idx3 | | idx2 | | idx1 | idx2 | |
| Tremolo | | ● | | ● | | ● | | ● |

\* odd sections only. † sparse/section 4 only. Boss heartbeat on even s8, boss ostinato bite on
every off-16th.

### 4.4 Godot current music (`_make_music_loop` L969–1008) vs HTML

Godot: 22050 Hz, 8 bars = 16.55 s loop (364,965 samples), but `bar = int(t/(beat·4)) % 4`, so
it's **2 identical repeats of a 4-bar loop**; −13 dB. Per sample:
- Pad: per chord freq `sin(f)·0.055 + sin(2f)·0.018` — pure sines, **no envelope** (constant
  through the bar, hard switch at chord change = click/phase jump), no bandpass, no vibrato,
  no detune pair, no delay. HTML choir is 8 detuned bandpassed saws with swell envelope.
- Ostinato: `chord[step%4]·2` sine 8ths, `0.05·exp(−9·ost_t)` — **wrong pattern** (ascending
  arpeggio 0,1,2,3,0,1,2,3 vs HTML [0,0,2,0,0,3,2,1]), half the note rate (8ths vs 16ths),
  sine vs saw LP900, no boss minor-2nd.
- Timpani: beats 1,3 only, sine at chord root (73.42/58.27/49/55) **fixed pitch** (no dive),
  0.34·exp(−7t). No s8=3/6 pickups, no tick, no boss heartbeat. ≈4× quieter than HTML after bus.
- Snare: beats 2,4 white noise **unfiltered** 0.05·exp(−22t) — raw static tick, the exact
  TV-static character the design rules reject; HTML is double highpassed (1800+3200).
- Piano: single sine 587.33, bar 0 beat 1 only, 0.09·exp(−2.5t). HTML motif is 4 notes/bar in
  sparse/§4 with octave layer + delay.
- Missing entirely: cello root/fifth, sub bass every 8th, brass stabs, tritone brass, cymbal,
  tremolo, sections (sparse intro/full), boss overlay, delay.
- Loop seam: voices are `sin(TAU·f·t)` on global t; at loop end most freqs are mid-cycle →
  click each 16.55 s. Chord switches similarly discontinuous.
- Music state handling: starts on `start_run`, plays through upgrade/dead/win, M restarts from
  loop start; HTML runs from first interaction incl. title, resumes mid-phrase.

### 4.5 Bake plan for Godot music (concrete)

Render offline into `PackedFloat32Array` by **voice events** (schedule like HTML, add each voice
into the buffer with wraparound for tails/delay), not per-sample layer evaluation. Voices per
16-bar section ≈ 16 bars × (16 ostinato + 8 sub + 5 cello + 8 choir + 16 brass + ~6 drums +
4 tremolo) ≈ 1000 short renders — fast in GDScript if each voice loops only its own samples.

Options:
- **A. Four 16-bar section loops** (33.10 s each @44100 = 1.46M samples = 2.9 MB 16-bit each):
  `sparse`, `full`, `full+cymbal`, `full+motif`, plus `boss` (full+boss overlay, 4 bars enough
  since boss overlay is bar-periodic; 8.28 s). Sequence sections 0→1→2→… with a scheduler that
  queues the next `AudioStreamPlayer` at the section boundary (use `get_playback_position()` /
  `finished` signal with two alternating players; pre-render all at startup or lazy-render the
  next section during the current). Boss: crossfade/switch to boss loop at next bar boundary
  (track bar phase from playback position), back after boss death. This reproduces the 128-bar
  arc exactly (sections repeat content: §1=§3=§5=§7=cymbal variant, §2=§6=plain full).
- **B. One 128-bar render** (264.83 s @44100 = 11.68M samples = 23.4 MB) + separate boss loop.
  Simplest playback, heavy memory/startup; boss switch still needs bar tracking. Not recommended.
- **C. 4-bar loops per variant** (8.28 s): sparse/full/cymbal/motif/boss; cymbal variant differs
  only in last 8th of each bar, motif is bar-periodic — both work at 4-bar granularity. Smallest
  memory (5 × 0.73 MB), scheduler counts bars to pick variant (16 bars sparse, then rotate).
  **Recommended.**

Per-voice bake parameters = §4.2 tables verbatim, with:
- `tone()` envelope/filter per §1.2 (saw LP 900 one-pole a = 1−exp(−TAU·900/44100) ≈ 0.120;
  other LP 3200 a ≈ 0.366; RBJ biquad if exactness wanted).
- Choir: RBJ bandpass 950/Q1.1, vibrato f·(1+0.006·sin(TAU·5.2·τ)), envelope attack 0.05 →
  0.055, hold to 0.55·1.9655=1.081 s, exp →0.0001 at 1.9655 s. Two voices fq and fq·1.003.
- Noise hits: white noise → one-pole HP (a = exp(−TAU·fc/RATE)), constant gain, length dur+0.05,
  2–3 ms end fade to kill the rectangular click (HTML clicks; inaudible either way under mix).
- Delay: circular buffer 0.38793 s (17,108 samples @44100), feedback 0.32, wet 0.18, fed only
  by choir + piano voices; pre-roll one loop iteration so the seam has correct tails; wrap all
  voice tails around the loop end.
- Mix scale 0.8 + `tanh` soft clip, play at −6 dB (HTML master 0.5). Check peak: timpani 0.62
  + sub 0.26 + cello 0.16 + choir/brass sums can reach ~1.3 raw on s8=0 accents.
- Boss loop = full variant + heartbeat (even s8 sine 49→26, 0.5 s, 0.42), ostinato minor-2nd
  off-16ths (0.024), tritone brass s8=4 (0.04×4). Switch at bar boundary on warning start
  (HTML boss layers begin with the warning), back to section rotation on boss death.

---

## 5. Implementation checklist (for whoever edits main.gd)

1. Raise all bakes to 44100 Hz; phase-integrate every sweep (§1.3); soft-clip in `_wav`.
2. Bus levels: SFX players −1.4 dB, music −6 dB; remove per-sound dB fudges (boom −13/−8,
   ping −16, shoot −18, hit −8, warn −6, boss −2). Optional: `,`/`.` volume + persistence.
3. Re-bake boom (2 sizes × variants), ping (13 combo steps), shoot, warn; add hit, crit, dash,
   shield, upgrade arp, boss fanfare. Throttles: shoot 50 ms, hit 55 ms, small boom 70 ms.
4. Fix pickup combo (0.9 s window, start at scale[0], reactor pings).
5. Music: 4-bar variant loops (sparse/full/cymbal/motif/boss) + bar-counting scheduler +
   boss switch at bar boundary; delay baked in; tails wrapped.
6. Verify by ear against HTML side by side: kill boom (muffled, no pitch, no static), shard
   combo climb to E7, ostinato 16ths + timpani dives, choir swell, boss heartbeat/tritone.
   Watch pool stealing: 10 players with unthrottled ping+boom+hit at high kill rates — raise
   pool to 16 and/or prioritize (never steal warn/fanfare/player-hit).

## 6. Parity quirks worth a deliberate decision

- Upgrade arpeggio gated by music toggle + master bus in HTML (§3.11).
- Boss music layers start during the 2.6 s warning in HTML (state set to boss immediately);
  Godot has a separate warning state — start boss loop at warning for parity.
- HTML music plays on title/dead/win screens once audio is initialized; Godot only after start.
- HTML `build` section variable is dead code; sections 1/5 sound identical to 3/7.
- `supersaw` is dead code in HTML; do not port.
- Enemy/boss gunfire, ion, tesla, seekers, gravity, drones, chain, nova: silent in both —
  adding sounds (§3.14) is new design, not parity.
