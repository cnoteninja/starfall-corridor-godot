# AUDIO-FIXES — Zone 2 audio pass (Dec 26, 2026)

Christopher's reports: (1) no Ion Cannon SFX in Level 2 (Derelict Fleet);
(2) Zone-2-only volume fluctuations and the beat "messing up sometimes".
Zone 1 audio is fine and is the control case throughout. Method: two
instrumented headless harnesses — `trailer/audio_audit_check.gd` (counts
every play_sfx/play_sfx_at call per stream, per weapon, per zone, and
samples the dedicated ion player) and `trailer/audio_music_check.gd`
(drives music_intensity across the variant thresholds and logs every
music variant switch + fade volume behaviour).

## Fixed in code (this pass)

**Fleet music variant flapping — `desired_music_variant()`.**
Zone 1's intensity branch has keep-bands (motif hold, "stay at 2 while
i > 0.24"); the Zone 2 branch flipped purely on the instantaneous
smoothed intensity at 0.16 / 0.55. When combat density held intensity
near a threshold, Zone 2 re-switched variants every few bars. Every
switch is a 1–2 bar equal-power crossfade between two *different* club
arrangements whose 808 patterns sum (beat smear), plus a pre-bar
lowpass riser sweep on up-switches — together: perceived volume
fluctuation + beat disruption, Zone 2 only. Scripted-threshold audit
before the fix showed the churn sequence 7→10→8→7→8 inside ~25 s.
Fix: hysteresis mirroring Zone 1 — surge enters at i ≥ 0.58, exits
below 0.46; groove enters at i ≥ 0.19, exits below 0.11. After the fix
the same audit shows single decisive switches (7→10, later 10→7,
7→8), no mid-tier dithering. Zone 1 logic untouched (control re-run:
scheduler behaviour unchanged, no errors).

## Verified NOT broken (headless evidence)

- **Ion Cannon trigger/playback in Zone 2.** The beam's sound is the
  dedicated `ion_player` loop (assets/sfx_ion_loop.wav), not the
  pooled SFX. In a live Zone 2 run (music on, variant 7) it played
  150/150 frames while firing at −19 dB (LV2), stream loaded, Muffle
  bus at 0 dB, lowpass open, sfx_on true. There is **no**
  zone-conditional anywhere in the ion path, and no bus mute/solo
  calls exist in the codebase. All 12 weapons' SFX triggers fire in
  Zone 2 with call counts matching Zone 1 (audit table in the
  harness logs). The loop file itself is healthy (peak −2.9 dBFS,
  RMS −12.1 dBFS, broad spectrum).
- **Fleet loop integrity.** All four fleet OGGs are exactly
  14.545465 s = FLEET_LOOP_DUR; kick grid is on-phase at t=0 in
  groove/boss (the +0.22 s broadband reading is the offbeat open
  hats, by design). Zone 1 WAVs likewise match LOOP_DUR. No loop
  trim/seam defect found; seam discontinuity is the same class as
  Zone 1's.
- **No dynamic bus-volume writers** other than the documented ones
  (music volume ride = user volume + duck + pause; low-hull muffle
  lowpass at ≤25% hull, both zones). duck_music callers are generic
  (boss intro/phase/death, big booms, railgun, black hole, reactor).

## Needs Christopher's ears (not reproducible headless)

1. **Ion loop audibility vs the fleet mix (the likely "no ion SFX"
   mechanism).** Headless proves the loop *plays*; it cannot prove
   it is *audible* on speakers. Numbers: ion loop leaves at
   −24 + 2.5/level dB (≈ −19 dB at LV2) with file RMS −12.1 dBFS →
   ≈ −31 dBFS effective. Fleet groove/boss RMS is −11.8/−10.2 dBFS
   at music base −2.5 dB → ≈ −14/−13 dBFS, i.e. the music sits
   ~17 dB over the beam loop, and the fleet tracks are 1.4–1.6 dB
   hotter than their Zone 1 counterparts while sharing the Muffle
   bus limiter (threshold −6 dB) with every SFX — sustained club
   density keeps that limiter working, and the quietest continuous
   sound on the bus is the first thing it buries. Zone 1's sparser
   march leaves the same loop audible.
   **Listen for:** in Zone 2, draft Ion Cannon, hold fire with no
   enemies near — is the beam hum there under the groove? Does it
   reappear in sparse (quiet) sections or when music is toggled off?
   **Candidate remedies (pick after listening):** (a) raise ion base
   −24 → −20 dB and scale per level; (b) trim the fleet family
   −1.5 dB into the limiter (per-family gain in the music ride);
   (c) move the ion player to the Master side of the limiter.
   (a) is the smallest change and my recommendation if masking is
   confirmed.
2. **Limiter pumping on the whole mix in Zone 2.** Same mechanism
   as (1) applied to everything: if the *overall* level (not just
   music) breathes with the kick/808 in Zone 2, that's the Muffle
   limiter riding the hotter fleet RMS. Remedy (b) above addresses
   it; alternatively raise the limiter threshold −6 → −4 dB (would
   also touch Zone 1, which is currently fine — avoid unless
   needed).
3. **Zone 2 SFX loudness spread.** The snd_z2 set deviates from its
   Zone 1 counterparts by −4.5…+4.4 dB RMS (welder +4.4 hot,
   baron_throw −4.5 and baron_clank −4.1 quiet, tug +3.0). Call-site
   volumes were not re-tuned per file. If individual Zone 2 sounds
   feel uneven against Zone 1 equivalents, normalize the z2 set to
   its fallbacks' RMS in tools/render_zone2_audio.py and re-render.
   Hull groan is intentionally quiet (ambient, −13 dB at call site).

## Constraints respected

No new beeps (BEEP-AUDIT.md). No changes to Zone 1 audio behaviour,
the fade/crossfade system, ducking, or the low-hull muffle.
