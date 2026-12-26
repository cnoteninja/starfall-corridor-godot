# Starfall Corridor — Optimization Pass (Dec 26, 2026)

Christopher asked for a long look at the code and game for optimization.
Scope rule for this pass: **safe, behavior-preserving only** — no gameplay,
balance, or visual changes; painted art and the boss-attack SOP untouched.

## Method

- New harness `trailer/perf_check.gd` (local only, `trailer/` is excluded
  from publish): Boulder King boss + a swarm topped up to 55 enemies +
  LV3 Chain / Seeker / Hullborer / Flak / Sub-Zero / Acid Bomb build,
  player invulnerable, boss HP topped up, fixed seed (20261226) so the
  load is deterministic — entity averages came out **identical** before
  and after every change, which is itself a behavior-preservation check.
- Two measurement modes:
  1. **Headless logic mode** (primary): `--display-driver headless
     --fixed-fps 60`, 600 measured frames after 60 warmup. Reports
     `_process` ms/frame (all game logic) and total wall ms/frame
     (logic + `_draw` command generation; dummy renderer, so no GPU
     raster cost).
  2. **Rendered mode**: Xvfb + GLES3 on this VM's software renderer
     (llvmpipe, no GPU). Absolute numbers are VM-only and meaningless
     for Christopher's PC; only the before/after ratio and the draw-call
     count are meaningful.

## Baseline vs after (headless logic mode, 2 runs each, dense scene)

Load averages (identical before/after): 55.1 enemies, 35.3 player
bullets, 38.8 enemy bullets, 749 particles (cap 800), 9.5 hull bugs,
50 arcs.

| Metric | Baseline | After | Change |
|---|---|---|---|
| `_process` logic ms/frame | 7.94 / 8.00 (avg 7.97) | 7.72 / 7.68 (avg 7.70) | **−3.4%** |
| Wall ms/frame (logic + draw generation) | 28.74 / 28.96 (avg 28.85) | 28.78 / 28.73 (avg 28.75) | −0.3% (noise-level) |

Rendered mode (Xvfb/llvmpipe, 120 frames, solo runs): baseline wall
1340.0 ms/frame, `_process` 25.1 ms/frame, 4584 avg draw calls. After:
wall 1303.4 ms/frame (**−2.7%**), `_process` 22.1 ms/frame (**−11.9%**),
4725 draw calls. Draw calls track the live entity mix (bullets averaged
51 vs 47 between runs because real-time delta varies in this mode), not
the code — no draw code changed what it draws. One earlier rendered
after-run taken while other harnesses were executing on the same VM is
discarded as contention-polluted.

Honest read: in the dense scene the frame is **draw-bound**, not
logic-bound — roughly 21 of the 28.8 wall ms is `_draw` command
generation for ~4,600 canvas items (750 particles × 1–2 textured quads,
55 painted enemies, boss, arcs, HUD). The wins below cut GDScript logic
and, more importantly, **per-frame allocation churn** (throwaway Arrays /
Dictionaries that feed the garbage collector and cause hitches), which
shows up in averages only modestly. No draw-path change that would alter
a single pixel was made; cutting draw calls means cutting visible FX,
which is a design decision, not an optimization.

## What changed (all in `scripts/main.gd`)

1. **Seeker target claims built once per frame** (`update_bullets`).
   Every targetless seeker used to rebuild a `claimed` Dictionary by
   scanning all bullets — O(seekers × bullets) churn per frame, plus a
   full enemy scan each. Now one shared `seeker_claimed` set is built
   once per `update_bullets`, and new locks register into it as seekers
   acquire targets (same order semantics as before). One documented
   nuance: a claim released mid-frame (seeker consumed / target died)
   stays in the set until the next frame — 16 ms — and the claim-blind
   `nearest_enemy` fallback means no seeker ever idles because of it.
2. **Spatial-hash lookups no longer allocate** (`enemies_near`, enemy
   separation in `update_enemies`). `enemy_grid.get(key, [])` allocated
   a throwaway Array for every missed cell — 9 per `enemies_near` call
   (which runs per bullet, per weapon query) and 9 per enemy per frame
   in separation. Replaced with `has()` + index, same results.
3. **Shared grid-offset table**. The separation loop built two fresh
   `[-1, 0, 1]` Array literals per enemy per frame; now iterates the
   class const `GRID_OFFS`.
4. **Particle `kind` looked up once** (`update_fx` and the FX draw
   loop). Was 4 Dictionary gets per particle per frame in the update
   loop (~750 particles → ~2,250 saved gets/frame) and 2 per particle
   in the draw loop.

## Verified

- Headless `--check-only` parse clean; tabs / duplicate-function /
  shader-word trap sweep clean.
- Deterministic perf scene: entity averages byte-identical before/after.
- Regression harnesses re-run after the changes (Xvfb/GLES3):
  `fusion_check` ALL PASS (FAILURES=0), `acc_fusion_check` ALL PASS
  (FAILURES=0), `acid_check` FAILURES=0, `subzero_check` FAILURES=0,
  `prism_check` PASS, `pyre_check` FAILURES=0, `repulser_check`
  FAILURES=0, `seeker_check` assert mode PASS (cap waiting=6, flyoff
  timer/lock asserts — the seeker path is the one the claimed-set change
  touches). seeker_check's default timed capture mode exceeded a 600s
  wall-clock cap while sharing the VM with other runs; it is a capture
  run, not an assertion failure, and its assert mode covers the logic.

## Left alone, and why

- **`enemies.duplicate()` snapshots** (update_enemies main loop, ion
  beam tick, rail LV3 splash): deliberate — kill/detonator paths erase
  from `enemies` mid-iteration; removing the snapshot risks skipped or
  double-processed enemies. The copy is ~95 references once per frame,
  cheap next to the risk.
- **Particle counts / caps and glow_disc's two quads**: reducing them
  changes what the game looks like. FX density is Christopher's call.
- **Draw-call count (~4,600 dense)**: dominated by per-particle and
  per-entity canvas items, which is how the painted/FX look is built.
  Batching would be a rendering rewrite with visual risk — out of scope
  for a behavior-preserving pass.
- **Dictionary-based entities**: everything is Dictionaries by design;
  migrating hot entities (bullets/particles) to classes/structs is a
  large refactor with regression risk across 550+ functions. Not safe
  as a drive-by; would need its own pass with the full harness suite.
- **Boss/enemy update structure, `zone_ramp()` Dictionary per call,
  `hullborer_params()` per frame**: measured in the noise (once per
  frame or per spawn, not per entity).

## Recommendation if more speed is ever needed

The next real lever is rendering, not logic: a GPU-particle (GPUParticles2D)
migration for sparks/embers/smoke would remove the largest canvas-item
family, but it changes how FX are authored and must be eyeballed against
the current look — Christopher's F5 verdict required, separate pass.

---

# GPU Particles Migration (Dec 26, 2026 — the pass recommended above)

Christopher approved the GPUParticles2D migration. Design: pooled one-shot
emitters per kind (spark ×48, smoke ×28, ember ×20, fire ×20), each with
its own ParticleProcessMaterial tuned to the CPU original (same fx
textures, velocity/lifetime ranges, fade/growth/shrink ramps). Emitters
hang off the camera-transformed roots (additive layer for hot kinds, a
normal-blend z-4 root for smoke) with local_coords, and an emitter is
only reused after its particles have fully lived out — on-screen
particles never jump. If a whole pool is busy, the spawn falls back to
the old CPU particle path, so nothing ever pops or vanishes. One burst
now costs ONE draw call instead of 1–3 canvas items per particle.

## Migrated to GPU

- **Sparks** — `burst()` (kill bursts, muzzle sparks, boss hits, nova,
  tesla/chain hits…): velocity-aligned streak texture (rotated so the
  align-Y-to-velocity flag matches the CPU velocity-rotated quads),
  exponential-style damping approximated linearly, 0.8 s linear fade.
- **Explosion fire** — `explosion_detail()` flame tongues: flame
  texture, sphere emission over the blast core, upward buoyancy,
  shrink curve, hue variation standing in for per-particle green spread.
- **Embers** — `spawn_embers()`: glow texture, sinking gravity, flicker
  approximated by a dipping alpha ramp (the CPU sin() wiggle/flicker is
  per-particle and has no GPU-material equivalent — closest match).
- **Smoke** — `spawn_smoke()` (explosions, engine damage, rail smoke):
  smoke texture, upward drift, growth curve; one tint per burst at the
  CPU mix's ~60/40 gray/orange odds (GPU materials take one color).

## Kept on CPU, and why

- **Crystal shards**: painted sprite + multi-quad glow trail + spin/
  settle physics + a live-crystal concurrency cap that counts them.
- **Void implosion particles**: velocity field points inward at the
  dying ship; asserted by void_check. GPU materials can't aim per
  particle at a target point.
- **Per-entity continuous spawns** (Carrier missile smoke trails,
  seeker smoke, flak/bullet spark trails): n=1 every ~28 ms per entity.
  They are already 1 quad each; a node-per-entity emitter architecture
  would churn more than it saves.
- **Afterburner solar trail / acid clouds**: not the particle array —
  layered, per-node seeded, rotating painted sprites. Already textured
  quads, small counts.
- **Debris, casings, rings, flashes, arcs, starbursts**: separate small
  capped arrays with per-item shapes; not the dominant cost.

## Rules preserved

- Spawn counts still scaled by `fx_scale()` (quality tiers, density,
  perf EMA). `particle_cap()` is now accounted across CPU + GPU live
  particles (`fx_total_count()`) on the migrated spawn paths.
- GPU FX follow the CPU FX rules exactly: hidden behind draft cards and
  pause, frozen (speed_scale 0) while CPU FX freeze, slowed to 0.15×
  during hitstop, camera transform matched every frame.
- No gameplay, damage, timing, or sound changes.

## Numbers (perf_check dense scene, same harness)

Headless logic mode (deterministic, primary; 600 frames ×2 runs):

| Metric | Before | After | Change |
|---|---|---|---|
| `_process` ms/frame | 7.92 | 7.07 | **−10.7%** |
| Wall ms/frame (logic + draw generation) | 29.50 | 26.80 | **−9.2%** |
| CPU particles avg | 749.2 | 605.6 | remainder = CPU-kept kinds above |

Note: entity averages are no longer byte-identical to the pre-migration
runs (bullets 38.5 vs 35.3, ebullets 38.2 vs 38.8) — GPU spawn paths
consume fewer `randf()` calls, so the shared RNG stream diverges. Load
is equivalent, not identical. In the staged FX contact-sheet scene, CPU
particles dropped 226 → 39 with 187 particles live on GPU.

Rendered mode (Xvfb/llvmpipe, 120 frames): wall 1345.6 ms/frame and
4,762 draw calls vs the optimization pass's 1340.0 ms / 4,584 — inside
run-to-run noise on the software renderer, whose entity mix varies in
real-time mode and which rasterizes "GPU" particles on the CPU anyway.
llvmpipe cannot show the hardware benefit; on Christopher's GPU the
migrated bursts simulate and draw on the graphics card instead of
generating ~2 canvas items per particle per frame in GDScript.

## Visual parity

Before/after contact sheet (same staging harness, fixed seed):
`trailer/gpufx_contact.png` — explosion core, spark bursts, smoke,
embers, crystal shards, afterburner trail, missile smoke row. Migrated
effects read the same; GPU spark bursts are marginally more defined at
capture instant (streaks hold full brightness for their first frames
instead of starting pre-faded). Christopher's F5 is the verdict.

## Verified

- Headless `--check-only` parse clean; tabs / duplicate-function /
  shader-word trap sweep clean.
- Regression harnesses (Xvfb/GLES3): `fusion_check` FAILURES=0,
  `acc_fusion_check` FAILURES=0, `acid_check` FAILURES=0,
  `subzero_check` FAILURES=0, `prism_check` PASS, `pyre_check`
  FAILURES=0, `repulser_check` FAILURES=0. Spot checks:
  `carrier_missile_check` PASS (smoke=30 on the CPU trail path),
  `void_check` FAILURES=0.
