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
