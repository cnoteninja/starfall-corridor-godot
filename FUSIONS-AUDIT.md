# Starfall Corridor — Fusions Audit

Audit only, no code changed. Source: `scripts/main.gd` at commit `03c5154`
(roster `UPGRADES`, `EVOLUTIONS`, `TRIPLE_ASCENSIONS`, `OVERCLOCK_DESC`,
`ASC_PLAIN_DESC`, `apply_upgrade`, `apply_fusion`, `apply_overclock`,
`apply_ascension_surge`, reactor/draft code). Power ratings are code-read
judgments (bonus package + merged LV3s + tier scaling), not playtest DPS.

## Verdict in one paragraph

The authored menu is **24 pair Ascensions (12 weapon + 12 accessory) +
10 Triples (5 + 5)**, plus generic **Fuse** (any two LV3+ powers) and
**Overclock** (22 LV3→LV4 forms, plus Ascended III→IV). Coverage is
lopsided: Ion Cannon, Tesla Shield and Overclocked Cannons each appear in
6 recipes, while **Black Hole, Sub-Zero and Repulser Shield appear in
exactly 1 pair and 0 Triples** — the three newest powers are the three
least connected. The biggest balance issue is not any single recipe: it is
that **drafting Ascension II and III re-applies the whole bonus package
again** on top of the tier surge, so recipes whose bonus is a stat
multiplier (Glass Cannon/GLASS STAR, Pinball, Bullet Storm) scale
multiplicatively while flag-only recipes (Overdrive, Storm Field,
Minefield, Shockwave) barely scale at all. Two naming traps:
**ABSOLUTE ZERO does not contain Sub-Zero**, and **Carrier Wing vs Hive
Carrier** are near-duplicates. Two exploits: sacrificing/fusing an
Ascension does not remove its bonus fields, and Overclocking an Ascended
III re-applies its bonus a fourth time.

## How the system actually works (from code)

- **Slots:** 3 weapons + 3 accessories. An Ascension, Triple or hybrid
  occupies **one** slot in its category (`owned_count`). Ascending
  consumes both/all LV3 components and frees their slots; consumed powers
  can never be re-drafted (`ascended_components`).
- **Separate tracks:** pair/Triple Ascensions are weapon+weapon or
  accessory+accessory only. Generic Fuse is the only cross-category route.
- **Reactors:** 6 per run (barges ~0:40/1:10/2:20/3:30, mini-boss
  squadrons ~1:45/2:55; kill gates pull them forward; REACTOR RUSH adds 2).
  Reactor menu: Triple Ascend → Weapon Ascend → Accessory Ascend → Fuse →
  Overclock → Surge. A reactor with no meaningful choice auto-converts to
  salvage instead of pausing.
- **Draft economy:** ~11 draft picks per zone. A pair Ascension costs
  6 picks (two LV3s), a Triple costs 9 picks — i.e. a Triple is nearly the
  whole zone's draft budget on one track, before any accessory/weapon
  support on the other track. Triples are therefore *late, rare* by
  construction; pair Ascensions are the realistic payoff.
- **Tier scaling (the big one):** Ascensions/Triples draft I→II→III
  (cap 3). Each tier draft calls `apply_upgrade(id)` again, which
  **re-applies the full bonus package** and then the surge:
  - Pair II/III surge each: damage ×1.5, fire rate ×1.14, +0.8 bullet
    radius, +5% crit; II unlocks Ascension Nova, III adds chain-nova
    arcs, +1 projectile, +1 chain jump.
  - Triple II/III surge each: damage ×1.85, fire rate ×1.22, +1.2 bullet
    radius, +8% crit, +1 chain; Nova starts stronger.
  - So by III, surge alone is ×2.25 damage (pair) / ×3.42 (Triple),
    **before** the bonus package having been applied three times.
  - Overclocking an Ascended III→IV applies the bonus a **fourth** time,
    a surge at ×1.35, plus damage ×1.25 / fire rate ×1.10.
- **Ascension Nova** (all Ascensions II+, Triples effectively from I):
  periodic gold nova, radius ~235–370, damage 4–8.5× player damage,
  chain arcs at Nova level 3+. This is shared, so it does not
  differentiate recipes — it raises all of them.
- **Boss caveat:** boss armor DPS budget (see `BOSS-WEAPONS-AUDIT.md`)
  caps sustained boss DPS, so the wildest multipliers mostly show against
  trash/elites, not boss TTK.

## Coverage: who is in how many recipes

| Power | Track | Pairs | Triples | Total |
|---|---|---:|---:|---:|
| Ion Cannon | Weapon | 3 | 3 | **6** |
| Tesla Shield | Weapon | 3 | 3 | **6** |
| Nova Blaster | Weapon | 3 | 2 | 5 |
| Chain Lightning | Weapon | 2 | 2 | 4 |
| Flak Cannon | Weapon | 2 | 2 | 4 |
| Hullborer Hive | Weapon | 2 | 2 | 4 |
| Seeker Missiles | Weapon | 2 | 1 | 3 |
| Singularity Mines | Weapon | 3 | 0 | 3 |
| Plasma Saw | Weapon | 2 | 0 | 2 |
| Black Hole | Weapon | 1 | 0 | **1** |
| Sub-Zero | Weapon | 1 | 0 | **1** |
| Overclocked Cannons | Accessory | 3 | 3 | **6** |
| Split Shot | Accessory | 3 | 1 | 4 |
| Orbit Drone | Accessory | 3 | 1 | 4 |
| Reactor Core | Accessory | 3 | 1 | 4 |
| Dash Capacitor | Accessory | 3 | 1 | 4 |
| Salvage Collector | Accessory | 2 | 2 | 4 |
| Ricochet Rounds | Accessory | 2 | 1 | 3 |
| Crit Core | Accessory | 2 | 1 | 3 |
| Scavenger Core | Accessory | 1 | 2 | 3 |
| Detonator Rounds | Accessory | 1 | 2 | 3 |
| Repulser Shield | Accessory | 1 | 0 | **1** |

Authored pairs are 12 of 55 possible per track; Triples 5 of 165 per
track. That selectivity is fine — the problem is distribution, not count.
Every power has at least one pair (no true orphans), but Black Hole,
Sub-Zero and Repulser each have exactly one door, and none of the three
can ever be part of a Triple. Plasma Saw and Singularity Mines also have
no Triple.

## Weapon pair Ascensions, ranked

All keep both merged LV3 effects; "bonus" is the extra package applied at
I, and re-applied at II and III.

| Rank | Name | Ingredients | Plain effect | Bonus package (per tier) | Notes |
|---|---|---|---|---|---|
| S | Lance of Dawn | Ion + Nova Blaster | Max beam and max orb, crits 5x | Ion LV4, Orb LV4, crit_mult ≥5, damage ×1.25 | Only pair that LV4s two weapons. Best boss pair on paper. |
| S | Homing Sun | Nova Blaster + Seekers | Huge always-crit orb, +2 stronger missiles | Seekers +2, crit_mult ≥6, damage ×1.2; seeker cooldown ×0.7, seeker damage ×1.3 | Orb itself is not LV4 (Lance/Solar do that); always-crit + 6x carries it. |
| A | Tempest Beam | Ion + Chain Lightning | Max beam, beam hits arc lightning | Ion LV4, chain +2, tempest flag, damage ×1.15 | Chain +2 re-applies per tier (+6 by III). |
| A | Cluster Sun | Nova Blaster + Flak | Orb crits 5x, flak bomblets re-detonate | crit_mult ≥5, damage ×1.2, bomblet flag | Bomblets are flag-only; tiers only add ×1.2 damage + surge. |
| A | Locust Escort | Seekers + Hullborer Hive | +3 missiles, +2 bugs per volley | Seekers +3, damage ×1.15, seeker cooldown ×0.7, +2 bugs | Seekers +3 per tier = +9 by III. Swarm scaling. |
| A | Twin Singularities | Black Hole + Singularity Mines | Faster/wider singularities, hotter crush, bigger collapse; mines pull harder | Damage ×1.12, faster Black Hole timer, mine/blackhole params | Black Hole's only recipe. Strong control, weaker raw DPS. (Updated Dec 26, 2026 for the Crush Core redesign — no more deletion.) |
| B | Storm Field | Ion + Tesla Shield | Max beam inside huge electric bubble | Ion LV4, damage ×1.1, Tesla radius ×1.7 | Radius flag does not stack per tier; weakest Ion pair. |
| B | Razor Storm | Tesla Shield + Plasma Saw | Extra faster blade in stronger bubble | Damage ×1.1, Tesla radius ×1.7, tick damage ×1.6, extra blade | Same radius flag as Storm Field; defensive melee. |
| B | Cryo Storm | Sub-Zero + Tesla Shield | +2 faster ice shards, frost-nova shatters, harder bubble | Damage ×1.12, faster Sub-Zero timer, Tesla radius ×1.3, tick ×1.4 | Sub-Zero's only recipe. Control > damage. |
| B | Static Brood | Chain Lightning + Hullborer Hive | Bugs hunt elites/boss parts, chew harder there; arcs jump further | Chain +2, crit +5%, judge flag | Name in code id is `judgementstorm`; display name is clear. Boss-part niche. |
| C | Minefield Barrage | Flak + Singularity Mines | Bomblet flak over armored creeping mines | Damage ×1.15, bomblet + creeping-mine flags | Flag-only bonus; tiers add little beyond surge. |
| C | Grinder Field | Plasma Saw + Singularity Mines | Faster saw halo, mines pull enemies in | Damage ×1.15, creeping-mine flag | Near-twin of Minefield (same mines, saw instead of flak). |

## Accessory pair Ascensions, ranked

| Rank | Name | Ingredients | Plain effect | Bonus package (per tier) | Notes |
|---|---|---|---|---|---|
| S | Glass Cannon | Reactor Core + Crit Core | Much more damage/crit, max hull capped low | Damage ×1.6, crit +20%, crit_mult +1.5, fire ×1.15, hull cap −40 (min 60) | By III: damage ×4.1 from bonus alone, crit +60%. Hull cap is the only brake. |
| S | Pinball Barrage | Split Shot + Ricochet Rounds | Shots bounce enemy-to-enemy, gaining damage | Ricochet +3, damage ×1.4 | By III: +9 bounces, damage ×2.74 from bonus. |
| A | Bullet Storm | Overclocked Cannons + Ricochet | +35% fire rate, +2 bounces, bounces harder | Fire ×1.35, ricochet +2, damage ×1.2 | Everything stacks per tier. |
| A | Hive Carrier | Orbit Drone + Reactor Core | +2 drones, split drone shots, +15% fire rate | Drones +2, drone_split, fire ×1.15 | See duplicate note vs Carrier Wing. |
| A | Carrier Wing | Split Shot + Orbit Drone | +2 drones firing split shots | Drones +2, drone_split | Same drone package as Hive Carrier; kept Split LV3 (+3 projectiles) is its edge. |
| A | Phase Assassin | Dash Capacitor + Crit Core | Dash-through heavy damage, post-dash shots always crit | Crit +15%, crit_mult +1.0, dash damage ×1.8 | Crit stacks per tier; playstyle-gated. |
| B | Cluster Rounds | Detonator Rounds + Split Shot | +1 projectile, bigger shrapnel kill explosions | Projectiles +1, damage ×1.1, explosion flag | Detonator's only pair. |
| B | Slipstream | Dash Capacitor + Overclocked Cannons | Dash far faster/harder, cannons +15% | Dash cooldown ×0.7, fire ×1.15 | Mobility, modest damage. |
| B | Harvest Field | Salvage Collector + Scavenger Core | Huge pickup field, kills heal more, overheal shield | Magnet +220, damage ×1.1, overheal/repair flags | Sustain; overheal cap flag does not stack. |
| B | Tractor Wing | Salvage Collector + Orbit Drone | +1 drone, huge collector field | Drones +1, magnet +200, damage ×1.1 | Strictly smaller drone package than Carrier/Hive; QoL pick. |
| C | Shockwave Protocol | Repulser Shield + Dash Capacitor | Bigger damaging shockwave, dash resets cooldown | Damage ×1.1, repulser params, dash-reset flag | Repulser's only recipe. Defensive; bonus barely stacks. |
| C | Overdrive | Overclocked Cannons + Reactor Core | Holding fire builds heat; every 10th shot a huge slug | Heat flag only (slug + heat damage scaling in firing code) | Only pair whose bonus package is a pure flag with **zero** stat — II/III add surge only. Weakest scaling in the game. |

## Triples, ranked

| Rank | Name | Ingredients | Plain effect | Bonus package (per tier) | Notes |
|---|---|---|---|---|---|
| S | GLASS STAR | Reactor + Crit + Rapid | Huge damage/crit/fire rate, hull capped 70 | Damage ×2.0, crit +25%, crit_mult +2.0, fire ×1.5, bullet +2, hull cap 70 | By III bonus alone: damage ×8, fire ×3.375 — ×27 damage with surge. Strongest thing in the game vs trash; hull 70 + boss armor cap are the brakes. |
| S | ZEUS PROTOCOL | Ion + Chain + Tesla | Max beam, huge bubble, screen lightning strikes | Ion LV4, chain +4, damage ×1.25; strikes: 6 targets × 7x damage every 0.65s; Tesla radius ×1.6, tick ×2.2 | Strike DPS alone is enormous and auto-aimed. |
| S | SOLAR ECLIPSE | Nova Blaster + Seekers + Flak | Giant always-crit exploding orb, missile swarm, bomblet flak | Orb LV4, seekers +3, crit_mult ≥6, damage ×1.3, seeker cooldown ×0.55, seeker damage ×1.5 | Best boss-flavored Triple. |
| A | EVENT HORIZON | Ion + Nova Blaster + Tesla | Max beam/orb, gravity pulses pull and crush | Ion LV4, Orb LV4, damage ×1.3, magnet +240; pulse 10x damage, 320 radius, every 2.0s, drags enemies | Pull moves enemies, never the player (rule-safe). |
| A | SWARM SOVEREIGN | Drone + Split + Ricochet | Drone fleet, split ricochet shots everywhere | Drones +4, drone_split, projectiles +2, ricochet +3, damage ×1.2 | All stacks per tier: +12 drones by III. |
| A | HULLBREAKER PROTOCOL | Ion + Flak + Hullborer | Max beam, rapid bomblet flak, bug barrages | Ion LV4, damage ×1.25, bomblets, 6 bugs every 2.4s | Only weapon Triple containing no pair Ascension as a subset. |
| B | BLOOD ENGINE | Scavenger + Rapid + Detonator | Kill chains heal, explode, speed cannons | Damage ×1.25, blood-heat momentum (fire scaling), explosion flag | Momentum-gated; no subset pair either. |
| B | CARRION GOD | Scavenger + Detonator + Salvage Collector | Kills heal/explode/overheal shield, pickups fly in | Magnet +260, damage ×1.15, overheal/explosion flags | Sustain Triple; damage package is small. |
| B | SLIPSTREAM SOVEREIGN | Dash + Salvage Collector + Rapid | Near-constant shockwave dash, vacuum field, faster cannons | Dash cooldown ×0.45, magnet +320, fire ×1.35, damage ×1.2, dash damage ×2.2 | Mobility fantasy; dash cooldown ×0.09 by III. |
| C | ABSOLUTE ZERO | Tesla + Chain + Hullborer | Max bubble, bugs slow hosts, frost novas slow nearby | Tesla LV4, chain +3, damage ×1.2; frost nova 3x damage/310 radius/3.0s, slow 0.35 | **Contains no Sub-Zero** — name promises ice, recipe is storm+bugs. Weakest Triple package; control only. |

Triple subset overlap: 8 of 10 Triples contain one or two pair Ascensions
as subsets (e.g. ZEUS = Tempest Beam/Storm Field ingredients +1). That
creates a real decision trap: ascending the pair first **locks** those
components, so the Triple becomes unreachable that run. Only HULLBREAKER
and BLOOD ENGINE have no subset pair. The draft cards label partners, but
nothing warns "ascending this pair kills your Triple."

## Overclock (LV3 → LV4, sacrifice another LV3+)

All 22 base powers have an authored LV4. Ranked by delta size:

| Tier | Power | LV4 delta |
|---|---|---|
| Huge | Overclocked Cannons | Fire rate ×1.9 again (on top of LV3's ×3.72) |
| Huge | Black Hole | Round every ~4s, huge pull, deletes 3 ships |
| Huge | Sub-Zero | 6 shards ~every second, longer freeze, +28% hull damage taken |
| Huge | Hullborer Hive | 6 bugs/volley, faster chew, 8-bug host cap |
| Huge | Split Shot | +2 projectiles (5 total before other sources) |
| Huge | Orbit Drone | +2 drones |
| Strong | Ion Cannon | LV4 unstable beam, arcs to nearby rogue |
| Strong | Nova Blaster | LV4 faster charge, massive orb |
| Strong | Tesla Shield | LV4 huge bubble (235 radius), heavy tick |
| Strong | Flak Cannon | Triple shells, huge blast, shrapnel storm |
| Strong | Plasma Saw | Dual huge blades, wide fast orbit |
| Strong | Singularity Mines | Rapid drops, enormous pull, crushing blasts |
| Strong | Seeker Missiles | +2 missiles, huge splash |
| Strong | Chain Lightning | +2 jumps, thicker branching arcs |
| Strong | Ricochet Rounds | +2 bounces, +70% damage per bounce |
| Strong | Crit Core | Crit +15%, crit_mult +1.2 |
| Strong | Dash Capacitor | Cooldown ×0.55, lance dash damage |
| Strong | Repulser Shield | 3s cooldown, huge bullet-clearing shockwave |
| Modest | Reactor Core | Damage ×1.30, fire ×1.10 |
| Modest | Detonator Rounds | Huge chaining kill explosions |
| Modest | Scavenger Core | 1.5 hull/kill, up to 8 hull/sec |
| Modest | Salvage Collector | Enormous field, bonus shard every 2, repairs +120% |

Overclock cost is steep: sacrifice a whole LV3 (3 draft picks) to push
another. It competes with Ascend (keeps both) and Fuse (keeps both,
restarts). Overclock is only clearly correct when the sacrifice is a
dead-end power (Black Hole/Sub-Zero/Repulser builds, or a power with no
available partner) or late-run when slots are full. **Ascended III→IV
Overclock is the strongest single reactor pick in the game** (bonus
re-applied a 4th time + ×1.35 surge + ×1.25 damage) — and the sacrifice
can be another Ascension whose bonus fields are not actually removed
(see exploits).

## Generic Fuse (hybrid)

- Any two LV3+ entries: plain powers (cross-category allowed), LV3
  hybrids (chain fusion), or Ascensions/Triples at tier III+.
- Plain pair: restarts at **LV1** in one slot, drafts to LV5. Each hybrid
  level re-applies every component once, so hybrid LV3 = both powers at
  LV3 in one slot; LV4/LV5 add a surge each (damage ×1.16, fire ×1.05,
  +0.4 bullet, +2% crit, Ascension Nova). Name is literally
  "Power A + Power B" — clear, zero flavor.
- Category: WEAPON if any component is a weapon, else accessory. A
  weapon+accessory fuse eats a weapon slot and frees an accessory slot.
- Ascended+Ascended (4–6 components) starts at LV3 with two hybrid
  surges, and **ascension bonus fields carry over** (they are never
  stripped). But components are re-applied only once, so stat-style
  components (projectiles, fire rate multipliers, drones) sit at LV1
  strength while parameter-table weapons read effective level 3 — an
  inconsistent hybrid strength depending on component type.
- Fuse vs Ascend: Fuse is the universal fallback (any pair works), so no
  LV3 pair is ever truly dead. But plain Fuse's LV1 restart makes it feel
  like a downgrade next to Ascend's "already beyond LV3" — by design, but
  it means Fuse is mostly a slot-fixing tool, not a power fantasy, until
  LV4–5.

## Duplicates and overlap

1. **Carrier Wing vs Hive Carrier** — same +2 drones + split drone shots.
   Difference is only the kept component (Split LV3 vs Reactor LV3) and
   Hive's +15% fire rate. Two names, one fantasy. Tractor Wing is the
   same fantasy smaller (+1 drone).
2. **Minefield Barrage vs Grinder Field** — same armored creeping mines,
   flak vs saw on top. Both C-tier.
3. **Storm Field vs Razor Storm** — same Tesla radius ×1.7 flag.
4. **Glass Cannon → GLASS STAR** — intentional escalation, but GLASS STAR
   contains Glass Cannon's ingredients; ascending Glass Cannon first
   locks GLASS STAR out.
5. **Slipstream → SLIPSTREAM SOVEREIGN**, **Harvest Field → CARRION GOD**,
   **Pinball/Carrier → SWARM SOVEREIGN** — same subset-lock trap.
6. Drone fantasy appears 4 times (Carrier, Hive, Tractor, SWARM
   SOVEREIGN); dash fantasy 3 times (Slipstream, Phase Assassin,
   SLIPSTREAM SOVEREIGN) plus Shockwave; magnet/sustain 4 times
   (Harvest, Tractor, CARRION GOD, SLIPSTREAM SOVEREIGN).

## Naming clarity

- **ABSOLUTE ZERO** (Tesla+Chain+Hullborer) — worst offender. No ice
  power in it; icon is even the Sub-Zero icon. Either rename (e.g.
  STATIC BROOD's bigger sibling) or change recipe to include Sub-Zero.
- **Locust Escort** / **Static Brood** — display names are fine; internal
  ids (`skyfallswarm`, `judgementstorm`) are stale but invisible.
- **Carrier Wing vs Hive Carrier** — indistinguishable at a glance.
- **Overdrive vs Overclocked Cannons vs Overclock** — three similar words
  for a pair Ascension, a base accessory, and a reactor verb. Confusing
  on cards.
- **HULLBREAKER PROTOCOL / ZEUS PROTOCOL** vs plain names elsewhere —
  inconsistent casing is deliberate Triple flavor; fine.
- Generic hybrids ("Ion Cannon + Dash Capacitor") — plain and clear,
  matches Christopher's plain-language rule, but no payoff name.
- Header comment in code says "11 weapon+weapon" — actually 12. Stale
  comment only.

## Unreachable / too strong / too weak

**Effectively unreachable in a normal zone:**
- Any Triple + meaningful support: 9 of ~11 picks on one track.
- Ascended+Ascended Fuse and Ascended III→IV Overclock: need a tier-III
  Ascension (6 picks + 2 tier drafts) plus a second LV3+/Ascension to
  fuse/sacrifice, inside one zone. These are continue-to-next-zone /
  endless content, not zone-1 content. (Upgrades do not carry between
  zones, so currently they are near-unreachable, period.)
- Hybrid LV5: Fuse (2 LV3s) + 4 more drafts of the same hybrid.

**Too strong (code-read):**
- GLASS STAR III (×27 damage from bonus+surge, fire ×5) and Glass
  Cannon III (crit +60% from bonus alone).
- ZEUS PROTOCOL strikes (6×7x auto-aimed every 0.65s, before beam/bubble).
- Ascended III→IV Overclock, especially on Glass/Pinball/Bullet Storm.
- Pinball III (+9 bounces, ×2.74 bonus damage) with Split projectiles.

**Too weak (code-read):**
- Overdrive (flag-only bonus; tiers add nothing of its own).
- Minefield/Grinder (flag-only, C-tier, duplicate mines).
- ABSOLUTE ZERO (weakest Triple; control package, misleading name).
- Tractor Wing and Shockwave Protocol (small packages, QoL/defense).
- Plain Fuse at LV1–2 (restart cost) vs Ascend.

**Exploits / inconsistencies to decide on:**
1. Sacrificing an Ascension for Overclock removes its components but
   **not its bonus fields** (damage multipliers, +drones, crit, magnet
   stay forever). Same when fusing an Ascension — there it is documented
   "bonus carries," but for sacrifice it reads as a bug.
2. Tier drafts re-applying the bonus package makes stat-bonus recipes
   scale ~3x faster than flag-bonus recipes. If intended, flag recipes
   need per-tier growth; if not intended, bonus should apply once and
   surge carries tiers.
3. Ascended+Ascended hybrid: stat components re-applied once (LV1
   strength), table-driven weapons read LV3. Inconsistent.
4. Ascending a subset pair silently locks the Triple; no warning.

## Missing combos worth adding (recommendations, not in code)

Priority is giving Black Hole, Sub-Zero and Repulser a second door and a
Triple route, and giving Plasma Saw/Singularity Mines a Triple:

1. **Black Hole + Sub-Zero** pair — freeze-then-delete / frozen singularity.
   Fixes both 1-door weapons at once.
2. **Sub-Zero + Chain Lightning** or **Sub-Zero + Hullborer** — and/or
   rebuild **ABSOLUTE ZERO as Sub-Zero + Tesla + Chain** so the name is
   true and Sub-Zero gets a Triple.
3. **Black Hole + Ion** or **Black Hole + Nova Blaster** Triple route
   (gravity + beam/orb), e.g. Black Hole + Singularity Mines + Sub-Zero
   as a control Triple.
4. **Repulser + Tesla** is cross-track (not allowed); within accessories:
   **Repulser + Scavenger** (thorns sustain) or **Repulser + Detonator**
   (shockwave detonates kills), plus a Repulser Triple
   (Repulser + Dash + Scavenger).
5. **Plasma Saw + Hullborer** pair (blades + bugs, both orbit/latch) and a
   Saw/Mines Triple (Saw + Singularity Mines + Tesla).
6. **Detonator + Ricochet** and **Scavenger + Dash** — both currently
   1-pair accessories on the pair track (their Triples save them).
7. A **Seeker Triple alternative** not requiring Nova Blaster
   (Seeker + Hullborer + Chain) — Seeker has only 1 Triple and it shares
   ingredients with two pairs.

## Recommendations, ranked

1. **Decide the tier-scaling rule.** Either bonus applies once (surge
   carries II/III) or flag-bonus recipes (Overdrive, Storm Field,
   Minefield, Grinder, Shockwave, Cluster Sun) get per-tier growth.
   This one decision fixes most of the S-vs-C spread.
2. **Fix ABSOLUTE ZERO** — put Sub-Zero in it or rename it. Cheapest
   clarity win in the system.
3. **Give Black Hole / Sub-Zero / Repulser a second pair each** (above),
   and at least one Triple route each.
4. **Warn on subset lock:** when a pair Ascension would lock a Triple
   whose third ingredient is owned/draftable, say so on the card.
5. **Merge or differentiate Carrier Wing / Hive Carrier** (e.g. Carrier =
   more drones, Hive = drones inherit your crit/detonator).
6. **Strip ascension bonus fields on sacrifice** (keep "bonus carries"
   only for Fuse, where it is the advertised deal).
7. **Rename Overdrive** to break the Overdrive/Overclocked/Overclock
   pile-up, and give it a stat so its tiers matter.
8. **Make Fuse LV1 restart gentler or clearer** — e.g. start plain hybrids
   at LV2, or label the card "restarts LV1, drafts to LV5" (currently
   only "drafts to LV5" is on the reactor card).
9. Update the stale header comment (12 weapon pairs, not 11).


## Resolution (Dec 25, 2026 — Christopher: all fusions must work)

Implemented: generic Fuse is separate from Ascension — ANY two fused
powers interact via trait delivery (periodic combined pulse + every
8th hit carries both effects; Chain+Hullborer bugs arc lightning
between latched ships even without the recipe). Every authored pair
(28) and Triple (14) has a distinct visible combined mechanic.
ABSOLUTE ZERO is now Sub-Zero+Tesla+Chain. New routes: Frozen
Singularity (Black Hole+Sub-Zero), Brood Lightning (Chain+Saw),
Blastwave (Repulser+Detonator), Thorn Harvest (Repulser+Scavenger);
Triples FROZEN HORIZON, GRINDER CATHEDRAL, STATIC SWARM, THORN
SOVEREIGN. Tier bonus applies once (II/III/IV surge only), subset-lock
warning on pair cards, sacrificing an Ascension strips bonus+surges,
Overdrive renamed Heat Slug. Verified by trailer/fusion_check.gd:
all 42 authored forms, all 55 weapon-pair generic fuses, accessory/
cross samples, on-hit carry, tier/sacrifice/subset checks — 0 failures.

## Accessory fusion resolution (Dec 25, 2026)
Generic accessory fuses now interact by partner modification, not just
two traits firing side by side: split widens rapid volleys, ricochet
makes fusion shots bounce, crit makes them always crit, reactor heats
them, detonator makes fusion shots explode on hit (splash-on-hit added
to bullet handling), magnet drags ships into the partner's blast and
pulls pickups, scavenger heals (thorn pulse with repulser/dash),
dash/repulser pulses gain rings/clusters/crit arcs, drone volleys arc
with chain/tesla and crit-strike with crit. synergy_desc names the
accessory side in plain words. Verified trailer/acc_fusion_check.gd:
204 PASS, 0 failures — all 55 accessory pairs (36 distinct observable
signatures), all 121 accessory×weapon cross pairs, 14 authored
accessory Ascensions + 6 accessory Triples, partner-modifier asserts.
Original fusion_check regression: 114 PASS.

## Superweapon resolution (Dec 25, 2026 — Christopher)
Fused = SUPERWEAPON at level 1 like Ascensions. LV1 carries BOTH powers'
LV3 abilities full (fields preserved exactly, effective level LV3 for every
component at any tier, card: "SUPERWEAPON LV1: both LV3 abilities full").
LV2-5 are surge tiers only (damage x1.18, fire rate x1.06, crit +0.02,
nova per tier; components do not re-apply/grow past LV3). Chain-fusing a
LV3+ superweapon/Ascension keeps its tier so surges cannot be farmed.
Verified trailer/fusion_lv3_check.gd: all 55 weapon + 55 accessory + 121
cross pairs fuse to LV1 with both components effective LV3 and every
numeric player field unchanged; surge tiers via real draft picks
(LV5 = damage x1.94, fire x1.26); boss TTK floor 48.6s even at infinite
raw DPS (armor DPS budget + shells), so no instant boss melt.

## Superweapon cap resolution (Dec 25, 2026 — Christopher)
Superweapon cap is now LV3 like Ascensions (LV1 both LV3 abilities full
+ surge tiers LV2-3 only). Draft and SURGE/fission stop at LV3; LV4 is
Overclock-only, by sacrificing a different LV3+ power (plain, Ascended
III, or another LV3 superweapon — superweapons can also be the
sacrifice, stripping components + surges). Old LV4-5 superweapons
normalize down to LV3 with excess surge stats reversed. Cards/pips
read LV x / 3 (LV4 / 4 when overclocked).

## Improvement pass (Dec 26, 2026 — Christopher: "take a look and improving all fusions and ascensions and overclocks")

Full re-audit of all 30 authored pairs, 15 Triples, generic Fuse and all
24 Overclock IVs against the CURRENT game (longer levels, boss HP +50%,
Crush Core Black Hole). The Dec 25 resolutions held up: every authored
form has a distinct visible mechanic, tier bonuses apply once, sacrifice
strips cleanly, ABSOLUTE ZERO contains Sub-Zero. What was actually
wrong this time: dead description text left over from the repair-pickup
removal, one flag-only bonus package, several thin stat packages on the
QoL/defense end, the weakest Overclock IV, and the generic Black Hole
fusion trait still speaking the old pull-only language after the Crush
Core redesign. Changes:

### Descriptions fixed (text claimed effects that no longer exist)
- **Salvage Collector** draft text and **LV4 Overclock** text promised
  "repair pickups restore more" — level repair pickups were removed the
  same day (supply-ship healing replaced them), so the clause was inert.
  Replaced with a REAL effect (below); text now says supply ships
  restore +5% more hull per collector level (LV4: +20%).
- **Harvest Field** (card + plain desc): "repairs restore much more" →
  "supply ships restore much more" (now mechanically true, below).
- **Tractor Wing** plain desc: dropped the dead "and repairs" wording.

### New mechanic — Collector/Harvest supply scaling
- `supply_heal_frac()`: supply ship restores 30% of max hull base,
  +5% per Salvage Collector level (LV3 45%, LV4 50%), +10% more with
  Harvest Field (max 60% with both). Gives the magnet track a real
  late-game payoff tied to the only in-level heal source, and makes
  Harvest Field's sustain identity concrete again.

### Ascension packages buffed (bonus at tier I; remove_ascension updated
in exact symmetry for every one)
- **Heat Slug** (was Overdrive): the ONLY remaining flag-only package —
  ascending granted the heat/slug mechanic but zero stats, so its tiers
  and its sacrifice value lagged every other pair. Now also +15%
  damage, +10% fire rate.
- **Storm Field**: damage ×1.1 → ×1.20, and the bubble now shocks
  harder — `tesla_tick_damage()` ×1.5 with Storm Field owned (was no
  tick bonus at all; Razor Storm had ×1.6, Cryo Storm ×1.4). Its
  identity is the bubble; the bubble is now the weapon.
- **Static Brood**: +10% damage added (was chain +2 / crit +5% only).
- **Grinder Field**: damage ×1.15 → ×1.20 (Minefield keeps ×1.15 — it
  also speeds Flak cadence ×0.75, Grinder had no second lever).
- **Cluster Rounds**: damage ×1.10 → ×1.15.
- **Tractor Wing**: damage ×1.10 → ×1.20, magnet +200 → +260. It was
  the weakest drone package AND pure QoL; now it at least pays rent.
- **Shockwave Protocol**: damage ×1.10 → ×1.20 (its repulser params —
  cd ×0.65, +30 radius, 3.0× push damage — were already real).
- **CARRION GOD**: damage ×1.15 → ×1.25. A Triple whose damage package
  was smaller than several pairs'.

### Overclock
- **Reactor Core IV**: damage ×1.30 / fire ×1.10 → **×1.45 / ×1.15**.
  It was the weakest IV in the game relative to its cost (sacrifice a
  whole LV3); Reactor's identity is raw damage focus, so its IV is now
  the biggest single-stat IV. Desc updated to match.
- All other IVs re-verified against code (Scavenger 1.5/kill at 8/s
  budget, Split +2, Sub-Zero LV4 params, Afterburner LV4 params,
  Repulser 30s cd, etc. — all match their OVERCLOCK_DESC text).

### Black Hole — Crush Core (verified against the final Dec 26 build,
per Christopher's explicit instruction)
- **Base/IV params**: crush DPS base/ramp/cap 4.0/2.7/16 at LV3,
  5.6/3.6/22 at LV4; collapse 14× LV3 / 20× LV4; boss crush and boss
  burst tables present. OVERCLOCK_DESC text matches.
- **Twin Singularities**: already crush-aware in params (interval
  ×0.75, pull +60, crush cap ×1.25, collapse ×1.3). Its periodic twin
  pulses now also HOLD what they pull (slow factor 0.5) — the pulses
  read as mini crush cores, not just tugs.
- **Frozen Singularity**: crush core chills held ships (in
  `update_black_holes`) — verified, unchanged.
- **FROZEN HORIZON / EVENT HORIZON**: pulses pull + crush (10×) —
  verified, unchanged.
- **Generic Fuse trait (blackhole)**: was pull + flat 1.4× — the last
  pull-only BH behavior left. Now a PACK CRUSH: ships in radius are
  dragged to one point, each takes 1.4× + 0.35× per additional packed
  ship, and all are held (slow 0.45 for 1.0s). Same design language as
  the weapon: pack them, crush them, hold them.

### Verified, deliberately unchanged
- Tier scaling (bonus once, surge carries II/III, IV via Overclock),
  subset-lock warnings, sacrifice stripping, hybrid LV1 = both LV3s
  full with LV3 cap / IV by sacrifice — all re-checked in code.
- Glass Cannon / GLASS STAR / ZEUS / Pinball-class top end: strong but
  gated by hull caps, draft cost and the boss armor DPS budget; the
  Dec 25 verdict stands.
- Carrier Wing vs Hive Carrier: still near-identical drone packages —
  flagged again, not merged; they differ in kept component (Split LV3
  vs Reactor LV3) and Hive's +15% fire rate. Christopher's call.

### Verification
- New `trailer/improve_check.gd`: 40/40 PASS — package ratios and exact
  strip symmetry for every changed Ascension, Storm Field tick ratios
  (idle ×1.8 total, beam-fed ×2.64), Reactor IV ratios, supply-heal
  fractions (0.30/0.45/0.55), Crush Core params plain/Twin/IV,
  twin-pulse hold, BH trait pack crush + hold, Homing Sun flare weaken,
  Carrier focus strike, Tractor collapse, Glass shard fan, and the
  Fuse-menu authored-pair exclusion.
- Regressions: `fusion_check` FAILURES=0 (128 PASS lines),
  `acc_fusion_check` ALL PASS / FAILURES=0, `fusion_lv3_check`
  1299 PASS / FAILURES=0. `ascension_sim_check` runs error-free but
  its RESULT is "NO ASCENSION BEFORE BOSS" (seeds 1–2) — verified
  IDENTICAL on the pristine pre-pass code (31a6236), so it is a
  pre-existing sim-autopilot limitation (its damage-throttled
  autopilot under-kills reactor carriers; the post-pass run actually
  got further, both LV3 at t=163.6 vs never on baseline), not a
  regression from this pass. This pass changed no draft/reactor
  pacing; carrier-hunting realism in that harness is a separate job.
- Harness fix (not a game change): `fusion_lv3_check`'s boss-TTK sim
  never ticked the Dec 26 boss status timers, so phase-break RAGE made
  the boss invulnerable forever in the sim (300s cap, 1 failure). The
  sim now calls `status_tick` like a real fight; TTK floor at infinite
  raw DPS is 57.9s (band 25–120s) with boss HP 2100. The failure
  predated this pass (statuses landed after the check's Dec 25 run).

## Evolution rule pass (Dec 26, 2026 — Christopher's design rule)

**ASCENSIONS AND FUSIONS ARE DIFFERENT SYSTEMS.** Fuse = two powers
combined, both abilities side by side in one slot (generic superweapon
— unchanged). Ascend = the two powers EVOLVE into a new, distinct power
with its own core behavior — not both parents at once, not a stat bump.
Applied across the whole authored menu:

### Availability rule (UI-enforced)
- A pair WITH an authored Ascension no longer appears in the Fuse
  menu: at the second pick, authored partners of the first pick are
  hidden (`authored_pair_id()` + filter in `overclock_options()`).
  Those pairs EVOLVE via ASCEND. Pairs without an authored Ascension
  fuse freely, as do cross-track pairs, chain fusions and
  Ascension/superweapon onward-fusions. Reactor card and list headers
  now say so in plain words: FUSE = "COMBINE … both abilities together
  in one slot", ASCEND = "EVOLVE … a brand-new power — more than both
  together", ascend header: "Components are CONSUMED and EVOLVE into a
  new power — greater than the sum of its parts."

### Reworked into true evolutions (were "both parents at once")
- **Storm Field** — was LV4 beam + bigger bubble. Now the beam FEEDS
  the dome: Tesla tick ×1.5 idle, **×2.2 while the ion beam is
  firing**. The dome is the weapon; the beam is its fuel.
- **Homing Sun** — was always-crit orb + more seekers. Now it
  periodically **SOLAR FLARES**: a blast at the densest target that
  softens everything caught (+25% damage taken, 3s) — a blinding sun,
  not just a bigger orb. Seekers kept as the escort.
- **Carrier Wing** — was drones + split volleys (= Hive Carrier).
  Now the wing **converges**: periodic SQUADRON STRIKE, every drone
  arcs into the toughest ship in range at once (damage scales with
  drone count). Hive Carrier keeps the split-shot volleys — the two
  drone evolutions are finally different systems.
- **Tractor Wing** — was +1 drone and a bigger magnet (pure QoL).
  Now the field itself fights: periodic **TRACTOR COLLAPSE** drags
  ships toward the player while the drone fires.
- **Slipstream** — was pure stats (dash cd, fire rate). Now momentum
  is ammunition: **cannons cycle 45% faster while dashing**
  (SLIPSTREAM SOVEREIGN: 60%), on top of the stat package.
- **Glass Cannon / GLASS STAR** — were pure stat packages with a
  radial crit ring. Their delivery is now an **aimed fan of
  forced-crit glass shards** at the nearest ship — the build hunts
  like glass: fragile, aimed, lethal.
- **Locust Escort** — reframed honestly: missiles and bugs volley
  together in combined strikes, a delivery neither parent has.

### Already true evolutions (verified, unchanged)
Tempest Beam (beam arcs), Heat Slug (heat/slug), Cryo Storm (frost
nova), Frozen Singularity + FROZEN HORIZON (freezing crush), Twin
Singularities (twin crush cores), Static Brood (hunting arc-bugs),
Brood Lightning (arcing blades), Minefield/Grinder (creeping armored
mines), Corrosion Barrage / Melting Brood / MELTDOWN (acid systems),
Harvest Field + CARRION GOD (overheal shield), Phase Assassin
(dash-crit), Shockwave/Blastwave/Thorn Harvest + THORN SOVEREIGN
(reflect-bubble weapons), Blood Engine (momentum heat), ZEUS /
EVENT HORIZON / ABSOLUTE ZERO / GRINDER CATHEDRAL / STATIC SWARM
(screen systems), Lance of Dawn (dual-LV4 line-breaker), Solar
Eclipse (detonating sun). Stat packages remain only as seasoning on
top of a behavior, never as the whole Ascension.

## Afterburner resolution (Dec 25, 2026 — Christopher)
Ricochet Rounds replaced by Afterburner: dash faster/farther per level
(speed x1.18/1.32/1.5, dash time 0.21/0.24/0.28s, recharge x0.88/level;
LV4 overclock x1.75 / 0.34s / x0.75 recharge), leaving a solar fire
trail (life 1.6/2.2/3.0s, radius 34/42/52, burn DPS x2.2/3.2/4.6 of
player.damage, tick 0.25s + lingering burn). Recipes updated: Solar Fan
(Split+Afterburner), Afterburn Storm (Rapid+Afterburner), SWARM
SOVEREIGN (Drone+Split+Afterburner). Generic fusion trait lays solar
fire + recharges dash; Rapid/Split partner volleys ignite on hit.
Painted icon assets/icon_afterburner.png. Bullet 'ricochet' field is now
inert (always 0; parked bounce code unreachable).

## Removal resolution (Dec 28, 2026 — Christopher)

The audit tables and Dec 25–26 resolutions above are the pre-removal
record at their commits; the following supersedes them as current state:

- **Ion Cannon removed entirely.** Its pair Ascensions **Tempest Beam**,
  **Storm Field** and **Lance of Dawn**, and its Triple Ascensions
  **ZEUS PROTOCOL**, **EVENT HORIZON** and **HULLBREAKER PROTOCOL**,
  are removed with it.
- **Soul Steal Rounds removed entirely**, including its Hollowing effect
  and its four Ascensions: **Hollow Hive**, **Sun Eater**, **Cold Light**
  and **Light Siphon**.
- **Overclocked Cannons replaced by Kill Circuit** in the same accessory
  slot: kills grant a stacking fire-rate surge that decays over time —
  the buff must be fed by killing, and its ceiling is a stack cap (no
  longer a flat +55% fire rate). Its Ascension pairings carry over with
  Kill Circuit as the component: **Heat Slug**, **Slipstream**,
  **Afterburn Storm**, **GLASS STAR**, **SLIPSTREAM SOVEREIGN** and
  **BLOOD ENGINE** all remain.
- Roster is now **11 weapons / 12 accessories**.

---

## Addendum — Dec 28, 2026 (Christopher): Onslaught, Deadeye/Giantslayer renames, Ricochet

- **Tribute Core REMOVED entirely** (id `scavenger`). Its mechanic —
  kills minting extra special uses — is abolished: specials are a
  fixed run resource, nothing mints more. All 7 Tribute fusion pairs
  removed (Tribute Circuit/Fan/Wing/Vent/Dash, Chain Tribute,
  Collector Wing); Ascensions Harvest Field and Thornharvest removed;
  triple THORN SOVEREIGN removed. The proposed "Tribute-family hybrid
  renames" (Harvest Circuit etc.) are CANCELLED, never applied.
- **ONSLAUGHT added** (fresh id `onslaught`, PASSIVE): kills build a
  permanent-for-the-run main-gun damage bonus — LV1 +5%, LV2 +10%,
  LV3 +15%, LV4 +20%, NO decay (Kill Circuit keeps the decaying
  surge). Tuning: charge per kill 1.0 trash / 2.0 elite / 4.0
  mini-boss / 8.0 boss-part (Kill Circuit weights); kills-to-full
  60 / 90 / 120 / 160 (elite counts double, so ~30/45/60/80 elite-
  equivalents). Readout: HUD text "ONSLAUGHT +N%" under the special
  line (Kill Circuit pips precedent). Death wipes it with the build.
  Pairs authored (sense gate — axis: main-gun DPS fed by kills):
  Kill Engine (rapid), Full Broadside (split), Reaper Wing (drone —
  drone kills already feed it via kill_enemy). Rejected: magnet
  (no kill/main-gun link), dash/afterburner/repulser/giantslayer/
  detonator/crit as pairs (no main-gun-specific feed; detonator and
  crit instead meet Onslaught inside BLOOD ENGINE).
- **BLOOD ENGINE triple added**: Onslaught + Kill Circuit + Detonator
  Rounds — the kill-economy triple that replaces THORN SOVEREIGN's
  slot. THORN SOVEREIGN's old components keep Shockwave Protocol and
  Blastwave Protocol.
- **Orphans**: Salvage Collector — Cluster Harvest (with Detonator)
  authored as its replacement Ascension (collector drags ships into
  a pack; pack kills explode through the pack; every scrap flies
  home). Repulser Shield — NO honest replacement: its remaining
  designed pairs are the Shockwave/Blastwave fusions; reported as
  an orphan by design, not by oversight.
- **Renames (display only)**: Crit Core → **Deadeye**, Giantslayer
  Core → **Giantslayer**. Ids unchanged. Reactor Core was NOT
  renamed in this pass — see next bullet.
- **Reactor Core REMOVED entirely** (id `reactor`): THE VENT (heat
  store, vent pulse, glow, HUD bar) is gone. **RICOCHET added**
  (fresh id `ricochet_acc`, PASSIVE): main-gun hits chain to the
  nearest enemy in range at reduced damage — LV1 1 bounce / 60%
  carry / 300px; LV2 2 / 65% / 320; LV3 3 / 70% / 340; LV4 4 / 80% /
  380. Gold tracer hop + the painted shot itself carry the read.
  Carrier-ship missile pellets excluded (they explode instead).
  Pairs removed: Detonator Vent, Fan Vent. Pairs authored:
  Crossfire Fan (split), Circuit Bounce (rapid), Killing Angles
  (onslaught). Rejected: detonator/drone/magnet/dash/afterburner/
  repulser/giantslayer (no main-gun interaction); crit — it EVOLVES
  instead (below).
- **Ascension fallout (Reactor)**: Glass Cannon RE-AUTHORED on
  Ricochet + Deadeye (stat package + glass-shard fans never touched
  the Vent; desc rewritten). GLASS STAR triple RE-AUTHORED on
  Ricochet + Deadeye + Kill Circuit. **Heat Slug CUT** — its
  identity was heat/vent, Reactor's axis; Kill Circuit keeps
  Slipstream, Afterburn Storm, GLASS STAR, SLIPSTREAM SOVEREIGN,
  BLOOD ENGINE. **Hive Carrier CUT** — a drone evolution does not
  survive a main-gun swap; Orbit Drone keeps Carrier Wing, Tractor
  Wing, SWARM SOVEREIGN. The overdrive heat/slug plumbing in the
  firing code is now unreachable and parked in place.
- Accessory roster stays **12**: crit→Deadeye, rapid, split, drone,
  magnet, dash, detonator, onslaught, ricochet_acc, afterburner,
  repulser, giantslayer. Fusion pairs: **34** (21 weapon + 13
  accessory). Accessory Ascensions: **11**; accessory triples: **5**.

## Addendum 2 — Dec 28, 2026 (Christopher): three new weapons, all with fusions + ascensions

Weapon roster 11 → **14**. Fusion pairs 34 → **40** (27 weapon + 13
accessory). Ascensions 24 → **28** (16 weapon + 12 accessory).

- **PARASITE** (drain; the Soul Steal replacement): anchor bolt
  latches a host, visible green tether drains life-force into the
  hull. CD 2.4/2.2/2.0/1.7s; tether range 400/450/500/560; drain
  1.8/2.4/3.2/4.4× player.damage per sec; heal 2.5/3.5/4.5/6.0 HP/s;
  LV4 = two hosts. Link breaks past range or on host death; no
  auto-jump. Fusions: **Dissolution Tether** (Acid Bomb — melted
  hulls drain ×1.5), **Conductive Tether** (Chain Lightning — arcs
  leap off the host every 0.5s). Ascension: **Brood Leech**
  (+ Hullborer Hive: +1 link at every level, drain/heal ×1.3,
  +10% damage). Rejected: Tesla Shield (bubble has no tether
  interaction), Seeker Missiles (no host relationship).
- **BEAM SCYTHE** (beam; renamed from The Cutter at Christopher's
  pick): cycle CD 3.6/3.2/2.8/2.2s, burn 0.9/1.05/1.2/1.5s, width
  26/34/44/58, DPS 6/8/11/15× player.damage along a 920px line,
  pierces everything, sweeps with the aim. It never touches the
  cannon cycle (structural Ion Cannon check). Painted beam texture
  stretched along the line. Fusions: **Dawnlance** (Nova Blaster —
  one shared firing line), **Crush Line** (Black Hole — wells hold
  ships in the burn). Ascension: **Tempest Scythe** (+ Chain
  Lightning: burns +25% longer, arcs leap off the beam every
  0.25s, +15% damage). Rejected: Plasma Saw (orbit vs line — no
  shared axis), Tesla Shield (bubble doesn't extend a line).
- **SCATTERGUN** (close range): CD 1.15/1.05/0.95/0.8s; pellets
  7/9/11/14; cone 0.62/0.56/0.50/0.44 rad; pellet damage
  0.85/0.9/0.95/1.05× player.damage decaying to 22% at max range
  (0.42s pellet life, ~340px); point-blank (<190px) pellets shove
  standard enemies (kb 300). Fusions: **Shredder Cone** (Plasma
  Saw — knockback feeds ships into the blade orbit), **Crush
  Point** (Black Hole — wells drag ships into point-blank).
  Ascension: **Broadside** (+ Flak Cannon: +4 pellets, cone ×0.8,
  knockback reach 260, +12% damage). Rejected: Singularity Mines
  (static traps don't serve a point-blank gun), Seeker Missiles
  (homing is the opposite of a cone).
- **Onslaught** also gained its pair Ascension this pass:
  **Slaughter Engine** (+ Detonator Rounds: kill explosions
  inherit the full Onslaught bonus and grow ×1.3 wider; kills feed
  the Onslaught at double rate; +15% damage). Ricochet's
  ascensions were already authored (Glass Cannon / GLASS STAR).
  Every Dec 28 item now has ≥2 authored fusions and ≥1 authored
  ascension; no fusion pair is also an ascension pair.
- New painted sprites: proj_parasite (barbed anchor dart),
  beamscythe_beam (plasma beam texture), proj_pellet (molten
  slug) — generated this pass, alpha-processed, wired into the
  sprite loader. No flat stand-ins.

---

## Addendum — Playtest Notebook Fix Pass (Dec 28, 2026, evening)

Christopher's live playtest notebook, all items approved and shipped:

- **Carrier shield 300 → 900** ("200 percent stronger" = triple).
  Gate-clear restore held at a **flat +90** (was 30% of max = 90 at
  the old max; it does NOT scale to 270).
- **Orbit Drone re-ruled**: the drone no longer fires a generic bolt.
  It fires the flown ship's OWN main-cannon pattern (same
  `ship_gun_pellets`, same projectile bodies/effects — carrier
  missiles splash, wraith needles delete, prism pulses tower, pyre
  rounds burn) at **0.5× damage** (`DRONE_CANNON_FRAC`), 0.85× body
  size, volley every 0.4s (0.28s under SWARM SOVEREIGN). Not the main
  gun: no Onslaught multiplier, no Ricochet bounce, no Split Shot
  multiplication. Carrier Wing's split shots fire a second copy of
  the pattern; SWARM SOVEREIGN keeps its ×1.4 and burning shots.
  Fusion-delivered drone volleys (`fusion_drone_volley`, non-arc
  mode) follow the same rule. Drone-pair descs re-checked — Drone
  Circuit / Reaper Wing / Detonator Wing / Carrier Wing / Tractor
  Wing / SWARM SOVEREIGN all key off drone KILLS or drone count,
  which the new pattern preserves; no pair text needed changes. The
  base Orbit Drone card now states the rule plainly.
- **THE FORGE PRESS replaces the swirl ceremony** (Christopher: the
  Ball x Pit spiral merge was "stolen — we need our own thing").
  FUSE: both items slide into the carrier forge press, slam, seam
  light, lift, reveal card. EVOLVE: same press, heavier (double
  strike, longer beat). OVERCLOCK: the sacrifice is pressed INTO the
  target. SURGE: mechanics unchanged (full random, BxP rules), but
  the reveal is a press sequence — each affected power pressed once
  per level gained, its level stamping up per slam — ending on a
  summary panel (name, old → new level, plain text).
- **Card clarity**: every power card shows its CURRENT level big
  (with the target level the pick grants, e.g. LV2 → LV3; NEW —
  LV1 ON PICK for fresh powers). Fused/ascended cards state FUSED /
  ASCENDED on the banner and NAME their parents (draft-card descs,
  reactor list details, ceremony result lines, loadout footer). The
  build display (loadout slots) tags every entry LV n / FUSED · LV n
  / ASCENDED tier.
- **Front-only arrivals (corridor)**: `spawn_point()` in corridor
  mode now ALWAYS enters from the open far end. The old edge roll's
  "behind" band (43%) was being y-clamped into mid-screen pop-ins
  beside the player — the side entries Christopher saw. Audit of all
  entry points: director batches/packs/floor refill/trickle (via
  spawn_point) ✓ front; spawn surges (corridor branch) ✓ front;
  obstacles ✓ ahead (480–680px); gate mini-bosses ✓ ahead (430px);
  boss ✓ ahead (430px); reactor barge ✓ ahead (460px, lateral
  offset inside the field); corridor props ✓ ahead. In-field
  deployments are not arrivals and are unchanged: minelayer/
  tidecaller mines, Surveyor stakes, Siren-spawned mistwraiths, boss
  adds shed around the boss, rodwrecks. Legacy arena zones 2–3 keep
  their ring entry until their corridor conversion.
- Totals unchanged: 26 powers / 40 fusion pairs / 28 evolutions /
  11 triples.

---

## Addendum — Corridor Redesign #2 (Dec 28, 2026, Christopher's playtest verdicts)

- **Levels are 5:00.** Zone 1 corridor journey 720s → 300s on every tier
  (gates ~1:40 / ~3:20, boss at 5:00). The spawn/ramp curves stay
  fraction-keyed on a virtual 720s road, so the whole escalation arc
  compresses proportionally. Roster totals unchanged (26 / 40 / 28 / 11).
- **Tiers are INTENSITY, not clocks.** Normal spawn_mult 1.0 / Turbo
  0.78 / Light Speed 0.60 (director interval), elite_bonus +0 / +0.03 /
  +0.06, dart_bonus +0 / +6 / +12 weight. Reward multipliers unchanged
  (×1.25 / ×1.5). Star-map chips and TESTER-GUIDE rewritten to match.
- **Carrier defense REMOVED.** The carrier is transport: deck launch,
  departs, returns for a ~3.4s extraction on boss death, then the win
  screen. Deleted: shield/hull pools, leaks, kamikaze carrier impacts,
  gate maul, gate shield-restore, barrier band + player floor,
  carrier-hunter dart strain (darts are fast player-hunters now),
  CARRIER DESTROYED outcome. Mini-bosses press to 460px above the
  player and hold at fighting range. Lose = SHIP DESTROYED only.
- **3-lives system REMOVED** (same day, addendum): no spare lives,
  respawn, build-wipe-continue, HUD icons, or refills. One ship, one
  life; XP banks on a loss, shards bank nothing.
- **Mini-boss anchor (addendum 2):** adaptive DPS×TTK gate sizing is
  superseded. Gravehauler and The Surveyor sit at 1,050 HP = 50% of
  Stoneheart's 2,100, with damage in the same proportion (fan bullets
  3.5 vs boss 7; slam 7 vs charge 14; stake/contact 5 vs contact 10).
- **12 zones (addendum 3):** STAGES extended to 12 slots; Zones 9–12
  are unnamed TBD locked previews (no content built). CHART_COSTS
  extended to 11 transitions: 2,2,2,3,3,4,4,4,5,5,6 = 40 first-clears
  (Nyx's extension, pending Christopher's veto). Load-bearing 8s left
  untouched for the parked story session: campaign_complete() counts
  8 recovered fragments; the ending screen prints (%d/8 recovered);
  zone_fragment_id() is hardcoded for zones 1–3 only.
- **Economy re-tune (same pass):** ZONE1_KILL_BUDGET 1650 -> 880. The
  1,650 was the 720s budget; on the 5:00 clock at the measured human
  pace (~2.3 kills/s) a run lands ~850 kills, so floors are now
  249 / 499 / 748 and the upgrade curve pays ~11-12 draft choices by
  the boss (build completes at the boss). The verification bot (perfect
  aim, invulnerable) kills ~26/s and is NOT the pacing reference.
- **Rulings pass (Dec 28, 2026, late — Christopher's audit-flag
  rulings):** (1) **Extra Cell REMOVED** from the Shardworks — specials
  are fixed at 3/run, no exceptions, no mint path; owners refunded
  700◆ via META_RETIRED. Sibling audit: no other node/contract touches
  special charges (the NO SPECIAL daily contract only ever sets them
  to 0). (2) **Renames:** Snare Dome -> **Snare Field**, Tempest Dome
  -> **Tempest Cage** (Tesla Shield parentage; fusion table only —
  nothing was keyed on the name strings). (3) **Corridor narrowing
  REMOVED**: full width the entire run; runs are **4:00** (gates
  1:20 / 2:40). (4) **Zones 2-3 converted** to the corridor package
  with their own gate mini-bosses at 50% of the zone boss (Galvanizer
  / Rodkeeper at 1,238 HP; Tollkeeper / Mistprowler at 1,425 HP).
  (5) **Back to 8 zones**: TBD slots 9-12 removed; CHART_COSTS back to
  2,2,2,3,4,4,5 = 22. (6) Stoneheart phase 1 gained the TRACKING
  Strata Stomp (camp-spot fix). Kill budgets re-derived for 4:00:
  Z1 560 / Z2 640 / Z3 720.

## Dec 29, 2026 — Ricochet removal + Parasite/Scattergun overhaul (Christopher)

- **Ricochet accessory REMOVED entirely** (Christopher: "a useless
  skill"). Gone: the accessory and its draft entry, its procedural
  icon glyph, `ricochet_params()` and the rbounce chain-bounce
  (stamps + bullet consumer), the HUD readout, and every recipe
  touching it — fusion pairs **Crossfire Fan** (Split), **Circuit
  Bounce** (Rapid) and **Killing Angles** (Onslaught); the **Glass
  Cannon** Ascension (Ricochet + Deadeye) and the **GLASS STAR**
  Triple (Ricochet + Deadeye + Kill Circuit), including their
  shard-fan delivery and hull-cap stat packages; and the Ricochet
  partner bonuses inside other hybrids' trait hits (Rapid/Split
  volleys, Afterburner wake scale, Deadeye trait crit). The generic
  bullet `ricochet` field (wall-bounce for Pinball etc.) is a
  separate mechanic and stays. Ricochet joins Ion Cannon and Soul
  Steal on the removed ledger — never re-pitch it.
- **New totals: 25 powers (14 weapons / 11 accessories) / 37 fusion
  pairs / 27 evolutions / 10 triples.** Combination matrix
  re-verified from code: no recipe references a removed id, no
  orphaned Ascension/Triple components remain.
- **Flag — Deadeye (crit) is now the thinnest accessory:** the
  removal took its only Triple and its headline Ascension. It keeps
  the **Executioner** Ascension, but it has **zero authored fusion
  pairs** (it never had any) and zero Triples. Not fixed here —
  flagged for Christopher rather than inventing a replacement.
  (Pre-existing, unrelated: Giantslayer has no pairs/Ascensions/
  Triples at all; Magnet has no authored pairs.)
- **Parasite icon + FX overhaul:** new painted icon
  (assets/icon_parasite.png — fanged anchor maw gripping a glowing
  life-orb, tether-tendril curling away; it previously fell back to
  a procedural glyph). The tether is now drawn as a living strand —
  thick undulating cord, traveling life-force pulses, the painted
  anchor maw at the host, intake glow at the ship — replacing the
  1-frame beam. Tethered hosts **wither**: desaturated pallor veil,
  a dark rim that closes in (shrink read), drip motes, drain-tick
  bursts every 0.34s. A host that dies on the tether pays off with
  a life-force rush to the ship and a DRAINED floater. Drain/heal
  numbers unchanged (parasite_params untouched).
- **Scattergun icon + FX overhaul:** new painted icon
  (assets/icon_scattergun.png — riveted double-barrel mid-blast).
  The pellet sprite was repainted MOLTEN (assets/proj_pellet.png —
  the old one was a blue-white dart that clashed with the weapon's
  molten fiction). Firing now lands: muzzle flash + blast tongue +
  embers + shock ring + a kick of shake; pellets fly with hot
  tracer streaks and glow scaled by remaining bite; impacts shred
  — spark bursts scale with the pellet's damage fraction, and
  point-blank hits (frac > 0.72) throw debris and a starburst.
  Pellet count/spread/damage/falloff numbers unchanged.

## Dec 29, 2026 — ASCENSION REWORK (Christopher's ruling; ASCENSION-REWORK-CONCEPTS.md)

The combination ladder is now one clean line: **regular → fused →
ascended → grand ascended.**

- **Fusion-lock:** a fused weapon can never be a fusion ingredient
  again — not with a regular power, not with another fused weapon,
  not with an ascension. The chain-fusion / three-weapon blob
  mechanic is deleted. Ascended items are fusion-locked too: nothing
  above base tier is ever fusion material. Fused weapons level and
  overclock as themselves, or ascend.
- **Ascension = two fused weapons** (authored recipe) consumed into
  one ascended item. **Grand ascension = two fused weapons + one
  regular LV3.** The old three-regulars Triple mechanic is retired;
  the 10 surviving Triple items live on as grand ascensions.
- **Fused weapons cannot be sacrificed** to overclock another power
  (they remain valid overclock targets). Regular LV3s and ascended
  items stay sacrifice-legal.
- **Economy: prestige pricing, accepted as designed (doc K1).** A
  normal ascension costs 12 draft picks of material, a grand 15. No
  compensation knobs were added.
- **New totals:** 25 powers (14 weapons / 11 accessories), **37
  fusion pairs**, **37 ascension-tier items: 20 normal ascensions +
  17 grand ascensions** (7 grands from the old Evolutions table, 10
  from the retired Triples). Recipes live in `ASCENSION_RECIPES`
  (main.gd); every recipe's fused pairs are authored FUSION_PAIRS
  and every recipe's base powers are disjoint — machine-checked.
- **Ricochet reconciliation (the doc was written pre-removal):**
  - **Glass Cannon ★GRAND — void.** The item and its recipe were
    Ricochet-built (Killing Angles = Onslaught+Ricochet); both were
    removed with Ricochet. Nothing to build.
  - **GLASS STAR — retired, flagged for Christopher.** Its doc grand
    sketch (Killing Angles + Fan Circuit + Deadeye) was identical
    to Glass Cannon's recipe — the collision the doc flagged — and
    its identity was Ricochet's bounce. No Ricochet-free pair
    carries it, so it stays removed rather than being silently
    re-skinned. If Christopher wants it back, it needs a new
    identity, not a substitute recipe.
  - **Blastwave Protocol ★GRAND — repaired.** Doc recipe used
    Crossfire Fan (Split Shot + Ricochet, removed). Substituted
    **Fan Circuit (Kill Circuit + Split Shot)** — the same Split-fan
    identity the recipe's own rationale cites ("the fan spreads the
    chain to the whole pack"), fully disjoint from Detonator Trail +
    Repulser Shield. No collision: Thorn Sovereign uses Detonator
    Dash + Fan Circuit, not Detonator Trail.
  - All other doc recipes verified Ricochet-free and built exactly
    as written (name mapping confirmed against the game's display
    names: Locust Escort = skyfallswarm, Static Brood =
    judgementstorm, Brood Lightning = staticbrood2, Solar Fan =
    pinball, Afterburn Storm = bulletstorm).
- **One doc inconsistency, flagged:** STATIC SWARM's grand sketch
  (Arc Well + Brood Snare + Tesla Shield) does not contain Seeker
  Missiles, one of its three original base powers — the only recipe
  where the doc's "contains the original bases" rule breaks. Built
  as written; the sketch is disjoint and sense-checked, and the
  item's effect is unchanged.
- **Design pattern to know:** five grands extend a normal ascension's
  exact parent pair with a third ingredient (Slipstream → Slipstream
  Sovereign, Slaughter Engine → Blood Engine, Carrier Wing → Tractor
  Wing, Cryo Storm → Absolute Zero, Static Brood → Static Swarm).
  When the ingredients are complete, both offers appear; picking one
  consumes the shared parents and closes the other. A real choice,
  not a collision.
- **Judgment call (doc rule 8 was undecided):** a fused weapon may
  ascend at ANY level (LV1–LV3, even overclocked); the ascension
  starts at tier I and no surge levels carry over. Requiring LV3
  parents would have raised the accepted 12-pick price to ~16–20,
  contradicting the prestige-pricing ruling. One-line gate change
  if Christopher rules otherwise.
- **Deadeye / Salvage Collector / Repulser Shield** still have no
  fusion pairs (by design): their ascensions (Phase Assassin,
  Cluster Harvest, Tractor Wing, Shockwave Protocol, Blastwave
  Protocol) are reachable only through the grand slot, where the
  power enters as the regular third ingredient. No new fusions were
  authored in this pass.
- Non-ingredient fused weapons (Storm Well, Dissolution Well,
  Conductive Tether, Crush Point, Drone Circuit) remain full
  endgame superweapons — nothing is orphaned.
