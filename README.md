# Starfall Corridor — Godot Edition

90s space-anime twin-stick roguelite. Godot 4 port of the single-file HTML5 demo
(https://cnoteninja.github.io/starfall-corridor/).

## Story

The sun shattered into eight burning core fragments. You are a space merc /
shard-runner hired by freezing **Vespera** (Planetfall Command) to recover
them and bring back a sunrise. Four rival factions race for the same
fragments — the **Iron Concord**, **Dawnbound Covenant**, **Helion Combine**,
and **Wakeborn Fleet** — and later zones force a choice of side. Full canon:
[`STORY.md`](STORY.md).

## How to open and run

1. Open **Godot 4** (4.3 or newer; built/tested against the 4.x line).
2. In the Project Manager, click **Import**, browse to this folder, and select
   **`project.godot`**, then **Import & Edit**.
3. Press **F5** (or the Play button, top right) to run the game.
4. Click or press Enter on the title screen to launch.

No asset downloads or plugins needed. Music/SFX are rendered WAVs in
`assets/` (regenerate with `tools/render_music.py` / `tools/render_sfx.py`);
procedural synthesis remains as fallback if a file is missing.

## Graphics (Dec 23, 2026 pass)

- **Mobile renderer** (GPU pass Dec 24, 2026: Forward+ was CPU-bound for
  this 2D game) with HDR 2D, MSAA 4x at High (adaptive quality drops it),
  and **bloom**. Scenery margin props are pre-rendered once to supersampled
  GPU textures at load (procedural fallback); glow/smoke/sparks/flames/
  explosion fireballs are generated FX textures drawn as single quads.
- **High target (Dec 24, 2026):** locked 60 fps on Christopher's HP OMEN
  NVIDIA card with headroom, sustainable thermals — MSAA 4x (not 8x),
  1100-particle cap, 20 pooled lights, bloom High-only, 2x supersampled
  prop textures. Adaptive quality (Auto) steps down MSAA/bloom/particles/
  lights if frame time climbs, so weaker PCs/testers degrade gracefully.
  Press **F3** in game for FPS / frame ms / quality tier readout.
- **Painted sprites** in `assets/` (hero, 5 enemy types, mini-boss, Boulder
  King, drone, 3 asteroids, corridor gate, wreck, nebula matte) — generated
  sprite sheets sliced + chroma-keyed; procedural `_draw` art remains as
  fallback if an asset is missing. First editor open imports them; the
  embedded-PCK export includes them (~3.4 MB).
- **Pooled 2D point lights** (28 max, no shadows): engine, Tesla bubble, ion
  beam, muzzle/explosion flashes, reactor pickups, boss core, warning pulse,
  overclock flicker. CanvasModulate darkens ambient slightly so lights pop.
- **Hex shield shader** (`assets/shield.gdshader`) for Tesla Shield bubble
  and shield-charge hex; HDR hit-flash tints; death-ghost dissolve sprites.
- **Parallax nebula** background + GPU engine-trail particles.

## Controls

| Input | Action |
|---|---|
| WASD / arrows | Move |
| Mouse | Aim |
| Hold left click | Fire |
| Shift / Space | Dash (i-frames) |
| 1–4 or click | Pick upgrade card |
| R / B (draft) | Reroll / banish selected card |
| S / Y (title) | Ship select |
| U / X (title) | Contract unlocks |
| Controller | Left stick move, right stick aim+fire, A dash/pick, X reroll, Y banish/autofire, Start pause |
| F | Autofire toggle |
| P / Esc | Pause |
| R | Restart (pause / end screens) |
| M / V / X / G | Music / SFX / screen-shake / fullscreen |
| , / . | Music volume down / up |

## The demo

- **One zone:** Asteroid Belt — a long scrolling corridor (2000px, camera
  follows) that starts as a manageable trickle and ramps to a flood of converging
  rogues, packs, ring surges, and elites. **550 kills** summons the fragment holder, the **Boulder King** — and he shows
  up by **4:00** no matter what, so the level always ends. Kill him to
  clear the demo. Enemies warp in just off-screen with brief spawn
  protection, so waves can't be cleared before they appear.
- **Boulder King boss fight (Dec 23 rework):** 1400 HP, 4 phases at
  75/50/25%. Frontal armor plates (gold arc) cut damage from the front —
  flank him; plates crack away each phase. Phase breaks raise an
  invulnerable shell while he summons adds (kill them to break it).
  Per-hit cap 6% max HP, crit bonus cut 60%, tick weapons x0.55, and an
  armor budget caps sustained DPS by phase, so even Triple builds can't
  melt him in seconds. Patterns: aimed spreads, radial bursts with a
  dodge gap (P2+), rotating bullet spirals + telegraphed charge/ram
  (P3+, recovery = EXPOSED, no frontal armor), enrage past 90s.
  Mini-bosses/carriers get the light version: frontal armor, per-hit
  cap, phase 2 at 50% (faster + radial bursts).
- **Ball x Pit power rules:** every power caps at **LV3**, **3 weapon slots +
  3 accessory slots**. Roster (Dec 23, 2026 rework): **13 weapons** (Ion
  Cannon, **Nova Blaster**, Seeker Missiles, Tesla
  Shield, Chain Lightning, **Flak Cannon, Plasma Saw, Singularity Mines,
  Hullborer Hive, Sub-Zero, Black Hole, Acid Bomb, Soul Steal Rounds**) + **12 accessories** (Overclocked Cannons, Split Shot,
  Afterburner, Orbit Drone, Reactor Core, Crit Core,
  **Tribute Core, Detonator Rounds, Salvage Collector, Dash Capacitor,
  Repulser Shield, Giantslayer Core**).
  Dec 27, 2026 accessory rework (Christopher): Reactor Core is **the
  Vent** now — firing stores heat, a full store vents as a damage pulse
  (Overclocked Cannons alone owns damage/fire-rate stats); Afterburner
  owns dash speed/distance + the solar fire trail only, Dash Capacitor
  alone owns dash recharge + dash-through damage; Scavenger Core became
  **Tribute Core** (kills charge an extra special use — no kill healing;
  heal cells + Soul Steal own sustain); new 12th accessory
  **Giantslayer Core** (+damage vs elites/minibosses/bosses only).
  Crit Core covers crit chance + crit damage. Dec 24, 2026 (Christopher):
  Armor Plating / Aegis Shield / Spite Armor removed; Salvage Collector
  (pickup field, bonus shards, stronger repairs) and Dash Capacitor (faster
  dash that damages ships you pass through) added instead; Repulser Shield
  added same day (hull damage fires a knockback shockwave on a cooldown). First draft at 10 kills, then a pick every 30 kills
  (~19 draft picks/run + 6 Reactor choices), drafts weighted hard toward
  finishing LV3s and Ascension partners (synergy labeled on cards),
  1 reroll + 1 banish per run.
- **Fusion Reactors** are spread across the run — gold reactor barges
  (prize ships on a slow route, glowing core, escorts; they boost away
  when hurt) at **~0:40, ~1:10, ~2:20 and ~3:30**, escorted-barge
  mini-boss squadrons at **~1:45 and ~2:55** (kill-count fallbacks),
  6 per run. REACTOR RUSH adds two more early (~0:58, ~2:42). Reactor menu (triples first):
  **★★★ Triple Ascend** (5 weapon forms: ZEUS PROTOCOL Ion+Chain+Tesla,
  SOLAR ECLIPSE Nova Blaster+Seekers+Flak, EVENT HORIZON
  Ion+Nova Blaster+Tesla, HULLBREAKER PROTOCOL Ion+Flak+Hullborer, ABSOLUTE
  ZERO Tesla+Chain+Hullborer; **5 accessory forms**: GLASS STAR
  Reactor+Crit+Rapid, SLIPSTREAM SOVEREIGN Dash+Collector+Rapid, CARRION GOD
  Scavenger+Detonator+Collector, SWARM SOVEREIGN Drone+Split+Afterburner,
  BLOOD ENGINE Scavenger+Rapid+Detonator — consumes all 3),
  **Weapon Ascend** (11 weapon+weapon pairs: Tempest Beam, Storm Field,
  Homing Sun, Cluster Sun, Skyfall Swarm, Razor Storm, Judgement Storm,
  Minefield Barrage, Grinder Field, Lance of Dawn),
  **Accessory Ascend** (12 accessory+accessory pairs: Glass Cannon,
  Harvest Field, Solar Fan, Carrier Wing, Overdrive, Slipstream, Hive
  Carrier, Afterburn Storm, Cluster Rounds, Phase Assassin, Tractor Wing,
  Shockwave Protocol) — **separate tracks, never cross-mixed** (Christopher, Dec 23,
  2026; cross recipes like Godslug/Tempest Engine removed, code parked).
  Ascending **consumes both components**, slots freed, evolved form keeps
  merged effects + bonus; consumed powers can't re-draft.
  **Fuse** any two LV3 powers into a hybrid with both effects (restarts
  LV1, frees a slot, chain-fusable; hybrids cannot
  Ascend/Overclock/be sacrificed — Fuse stays cross-category, it's fusion
  not Ascension), **Overclock** one LV3 to LV4 by sacrificing another
  LV3, or **Surge** (randomly level 1-5 powers).
  Ascend/Fuse/Overclock lists have a **BACK** button (ESC / pad B /
  right-click) returning to the Reactor menu without consuming it.
- **Ship select (title, S / pad Y / click):** 8 hulls with distinct
  silhouettes/tints, starting loadouts, perks, weaknesses, and faction ties —
  **07 Standard** (free, Vespera), **Lancer** ◆600 (Iron Concord, fast/crit,
  hull 75, CRYO BOMB special: screen-wide freeze/shatter blast, tough ships and
  bosses weakened +50% for 6s), **Scavenger** ◆700 (Merc Guild, +35% contract pay/magnet/kills
  charge the special), **Bastion** ◆800 (Dawnbound, hull 150, Aegis + Spite start, slow),
  **Wraith** ◆900 (Wakeborn, cloak dash/backstab crit, hull 70), **Carrier**
  ◆1000 (Helion, Orbit Drone start/+45% drone damage, weak cannons), **Pyre**
  ◆1100 (Dawnbound splinter, Flak start, Flak/Hullborer +35%, heat/FULL BURN),
  **Glasswing** ◆1200 (independent, +55% damage/+15% crit, hull 45).
  Selected ship + unlocks persist in the save; HUD/loadout show the hull.
- **Meta-progression (light):** contract pay (salvage) earned every run win or lose
  (1/kill + shards/2 + 250 boss), persisted in `user://starfall_save.cfg`.
  20-node unlock screen from the title (U / pad X): starting weapon/accessory
  choices, +reroll/banish, slot protocols (4+2 / 2+4), cosmetic trails.
  Variety/agency only, no stat grind.
- Weapons include the constant thick **Ion Cannon** beam, the charged
  piercing **Nova Blaster** orb, purple **Chain Lightning**, the
  **Tesla Shield** shock bubble, seekers, cluster **Flak Cannon** shells
  with shrapnel cones, an orbiting **Plasma Saw**, pull-then-explode
  **Singularity Mines**, and **Hullborer Hive** drone bugs latching hulls for DoT —
  13 weapons, 12 accessories, 30 ascensions (16 weapon + 14 accessory,
  separate tracks), 15 triples (9 weapon + 6 accessory). Overdrive
  (rapid+reactor): heat, every 10th volley an overcharged slug, release
  to vent a shockwave. Salvage Collector widens the pickup field, pays bonus
  shards, and strengthens repair pickups; Dash Capacitor is the
  dash-recharge piece (and damages ships dashed through); Tribute Core
  turns kills into extra special charges; Giantslayer Core adds damage
  vs elites, minibosses and bosses only; Repulser Shield pushes ships away
  when your hull takes damage, on a 6/5/4s cooldown by level.
- Enemies: Drifters, Darts, Weavers (shoot back), Bulwarks, Mines.
- Kill-streak banners, shard pickups with a soft low tick (bell ping removed Dec 23), chunky 90s RTS
  kill boom, Eva-style orchestral march over a driving trance rhythm
  section at 124 BPM (Dm–Bb–Gm–A) with intensity layers that build
  through the run (sparse intro → groove → full → boss), best
  score/kills saved between runs.

## Project layout

- `project.godot` — project settings (960×640, GL Compatibility)
- `main.tscn` — single scene, one Node2D
- `scripts/main.gd` — the whole game: loop, combat, upgrades, procedural
  drawing, synthesized audio
- `icon.svg` — project icon

## Notes / differences from the HTML demo

- Controller supported (twin-stick, menus, rumble); keyboard/mouse live too.
- Art is a procedural approximation of the HTML look (white twin-boom hero
  with red tips and "07", asteroids outside the corridor rails, eclipsed gas
  giant, broken station ring), not a pixel-perfect copy.
- **Audio (Dec 23, 2026 pass):** five rendered 8-bar music loops
  (intro/groove/full/motif/boss) — detuned string ostinato, cellos, choir +
  string pads, brass stabs, timpani, piano motif/counter-melody over
  four-on-floor kick, offbeat hats, claps, driving synth bass, sidechain
  pumping, dotted-8th delay + hall reverb, bus compression/limiting.
  Crossfades at bar boundaries follow run intensity; huge SFX duck the
  music. SFX are layered rendered WAVs with round-robin variants
  (shots/booms/hits/zaps/pings), positional panning + distance attenuation
  for world sounds, shared hall reverb. Procedural bakes remain as fallback.

## Parked

- **Lance Rounds, Heavy Pulse, Nova Rounds + Railstorm/Executioner/Storm Nova ascensions** — parked Dec 23, 2026 at Christopher's word ("lance, heavy and nova rounds can all be removed"). Code left inert in `main.gd`; re-add the UPGRADES/EVOLUTIONS entries to bring them back.

- **Nova Torpedoes + Supernova ascension** — parked Dec 23, 2026 at Christopher's word ("remove 6"). Code left inert in `main.gd`; re-add the UPGRADES/EVOLUTIONS entries to bring them back.
- **Gravity Well + Singularity ascension** — parked Dec 23, 2026 at Christopher's word ("remove this one for now"). Code left inert in `main.gd`; re-add the UPGRADES/EVOLUTIONS entries to bring them back.
- **Shard Vacuum / Ion Thrusters / Targeting Computer / Repair Nanites** — cut Dec 23, 2026. **Armor Plating / Aegis Shield / Spite Armor** — removed Dec 24, 2026 at Christopher's word; Salvage Collector + Dash Capacitor added instead (net 10 accessories). Old meta node ids kept for save compat (`acc_magnet` starts Scavenger Core, `acc_dash` starts Split Shot, `acc_shield` now starts Salvage Collector, `start_drone` is an accessory start). Bastion ship now starts Dash Capacitor + Salvage Collector LV1 (Cathedral Bell special still grants shield charges + repair).


Sub-Zero (Dec 24, 2026): periodic ice shards chill/weaken ships; 3 stacks freeze normal ships (5 for elite/mini/reactor), frozen ships shatter on hard hits/kills. Bosses never freeze — chill slows attack cadence and weakens hull/parts. Ascends with Tesla Shield into Cryo Storm.

Black Hole — CRUSH CORE (redesigned Dec 26, 2026; originally Dec 24 gravity-delete): gravity round every 7/6/5/4s in aim direction flies out, anchors, and pulls enemy ships in (never the player). Ships held at the core are crushed — damage ramps the longer they're trapped (2.2/3.0/4.0/5.6× base DPS, capping at 9/12/16/22×) — and on expiry the singularity collapses, bursting 7/10/14/20× damage at the center (35% at the rim) across its pull radius. Bosses are never pulled but take crush ticks (2.6/3.4/4.4/6.0×/s) and the collapse burst (10/13/18/25×) when caught in the radius. Ascends with Singularity Mines into Twin Singularities; with Sub-Zero into Frozen Singularity (crush also chills).

Soul Steal Rounds (Dec 27, 2026, Christopher: 13th weapon): pale soul-light bolts hunt the nearest rogue; every hit can steal life force (Ball x Pit Vampire values: LV1 4.5%/+1 hull, LV2 6%/+1, LV3 6%/+2, Overclock IV 8%/+2) — a wisp of stolen light flies home and restores hull on arrival, capped at max. Steals DIM the victim; 3 steals leave it HOLLOW (moves 25% slower, weapons cycle slower) and a Hollow death bursts into 3 healing wisps. Bosses can be stolen from at half proc chance but never hollow. No authored Ascensions yet (Christopher's call later); generic Fusion works, its trait fires bonus soul bolts.
Acid Bomb (Dec 25, 2026, Christopher: 12th weapon): lobbed corrosive bombs burst into a lingering acidic aerosol cloud; ships inside melt over time and armor softens (+8% damage taken per melt stack, cap 5; boss +6%). LV3 lobs 2 bombs, Overclock IV 3 huge ones. Ascends with Flak (Corrosion Barrage) and Hullborer (Melting Brood); Triple MELTDOWN PROTOCOL with Flak + Singularity Mines.
