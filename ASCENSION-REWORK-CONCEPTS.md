# ASCENSION REWORK — Concepts for Christopher's Review

*Design doc only — no code changed. Built from `scripts/main.gd` at HEAD
`a34e956` (FUSION_PAIRS, EVOLUTIONS, TRIPLE_ASCENSIONS) and
FUSIONS-AUDIT.md. Christopher reviews, picks, and edits before any build.*

## Why this exists (Christopher's ruling, Dec 29, 2026)

Today, fusing an already-fused weapon with a new weapon splits it back
into its components and makes a "three weapons fused" blob. The first
fused weapon's unique identity is destroyed. His fix:

- A weapon that is already **FUSED cannot be fused into a new thing.**
  It can only be **ascended** (or leveled / overclocked as itself).
- **Ascension is redefined:** ascended items are created by combining
  **two fused weapons** — and in some cases **two fused weapons + one
  regular weapon**. That is how ascensions should work.

One hard fact from the code shapes every recipe below: **a base power
consumed into a fusion can never be re-drafted** (`draft_pool()` skips
fused components, and `apply_fusion` rejects shared components). So the
two fused ingredients of a recipe must share **no base components** —
four different base powers — or the recipe could never be built in one
run. Every recipe in this book was checked against that rule.

---

## 1. The new rules (approve line by line)

1. **FUSION** = two regular LV3 powers (authored pair, same category)
   → one **fused weapon** (superweapon). Unchanged from today: LV1
   carries both LV3 abilities full, drafts to LV3, Overclock to LV4
   by sacrifice. The 40 authored pairs and the Fusion Sense Gate are
   untouched.
2. **Fused weapons are fusion-locked.** A fused weapon can never be a
   fusion ingredient again — not with a regular power, not with
   another fused weapon, not with an ascension. No chain fusion, no
   three-weapon blobs. The blob mechanic is deleted, not renamed.
3. **ASCENSION** = two **fused weapons** (authored recipe, same
   category) are consumed and **evolve** into one ascended item.
   Ascension keeps its current meaning after creation: its own power,
   drafts I → II → III, Overclock to IV by sacrifice.
4. **GRAND ASCENSION** = two fused weapons **+ one regular LV3 power**
   (authored recipe) → the top items. 8 of the 28 ascensions are
   grand (Section 2). The regular ingredient must not be a component
   of either fused weapon.
5. **Ascended items are terminal too** *(recommended — needs your
   yes)*: today an Ascension at III can fuse onward into a
   superweapon, which is the same blob disease one level up. Under
   this rework, ascended items can only level and overclock, never
   fuse. This also retires the ascended+ascended superweapon.
6. **Leveling fused weapons:** unchanged. Drafts take a fused weapon
   LV1 → LV3 (surge tiers). SURGE still levels fused and ascended
   items as themselves — it never creates a fusion or ascension.
7. **Overclock:** a fused weapon can still be the **target** (LV3 →
   LV4 by sacrificing a different LV3+ power) — that is "overclocked
   as itself," inside the ruling. **FLAGGED, not decided:** today a
   fused weapon can also be the **sacrifice**. Sacrificing destroys
   the fused weapon to feed another item, which is against the spirit
   of the ruling. Recommendation: fused weapons leave the sacrifice
   pool (regular LV3s and ascended items stay sacrifice-legal). Your
   call.
8. **Open question (flagged):** at what level may a fused weapon
   ascend — LV1, or must it be LV3 first? And if it ascends at LV2–3,
   does its surge investment carry into the ascension's tier?
   Options in Section 5. Not decided here.

---

## 2. The recipe book — all 28 ascensions, new recipes

Ascension names and effects are unchanged. "Recipe" names the fused
weapons by their fused names; base components are listed so the
disjointness check is visible. Every recipe's two fused ingredients
contain the ascension's original two base powers between them, unless
flagged.

### Weapon track (16)

| Ascension | Recipe | Why it makes sense |
|---|---|---|
| **Homing Sun** ★GRAND | Meltdown Lance (Nova Blaster+Acid Bomb) + Arc Swarm (Seeker+Chain Lightning) **+ Flak Cannon** | The orb arrives pre-melted (acid is the flare's soften), the swarm arcs like flare radiation, and Flak is solar ejecta — the sun throws fragments. |
| **Cluster Sun** | Storm Lance (Nova Blaster+Chain Lightning) + Gravity Burst (Flak Cannon+Black Hole) | The well packs a cluster, the airburst bursts it, the piercing orb spears the line through it — bomblets re-detonate inside the pack. |
| **Locust Escort** | Gravity Swarm (Seeker+Black Hole) + Brood Snare (Singularity Mines+Hullborer Hive) | Wells and mines bunch ships together so the joint missile/bug volleys land on the whole pack at once. |
| **Razor Storm** | Snare Field (Tesla Shield+Singularity Mines) + Caustic Halo (Plasma Saw+Acid Bomb) | The snare holds ships inside the bubble; acid-softened hulls meet the orbiting halo — the bubble is the room, the blades are the furniture. |
| **Static Brood** | Arc Well (Chain Lightning+Black Hole) + Brood Snare (Singularity Mines+Hullborer Hive) | Wells bunch the hosts, arcs jump through the bunch, and latched bugs spread ship-to-ship inside it. |
| **Minefield Barrage** | Gravity Burst (Flak Cannon+Black Hole) + Snare Field (Tesla Shield+Singularity Mines) | Two drag-and-burst systems: wells bunch them under the airburst, mines creep and hold them for the bomblets. |
| **Grinder Field** | Gravity Grinder (Plasma Saw+Black Hole) + Brood Snare (Singularity Mines+Hullborer Hive) | Gravity and mines both feed ships into the saw halo; bugs chew whatever the blades pin. |
| **Twin Singularities** | Singularity Nova (Nova Blaster+Black Hole) + Arc Snare (Chain Lightning+Singularity Mines) | Two gravity sources (well + mines) plus the bunching that makes arcs jump the whole group — the second singularity was always the mines. |
| **Cryo Storm** | Tempest Cage (Tesla Shield+Chain Lightning) + Frost Grinder (Plasma Saw+Sub-Zero) | The cage supplies the storm, the grinder supplies the frost: frozen ships shatter inside the storm bubble. ⚠ Weakest recipe in the book — see flags. |
| **Frozen Singularity** ★GRAND | Crush Line (Beam Scythe+Black Hole) + Frost Grinder (Plasma Saw+Sub-Zero) **+ Singularity Mines** | One fused weapon holds them (the crush well), one freezes them, and the mines plant the second frozen core — the ascension's own periodic singularity. |
| **Brood Lightning** | Venom Arc (Chain Lightning+Acid Bomb) + Shredder Cone (Scattergun+Plasma Saw) | The cone shoves ships into the blade orbit (its own text: "the cone feeds the grinder"), and the arcs leap between the melted ships the blades cut. |
| **Corrosion Barrage** | Gravity Burst (Flak Cannon+Black Hole) + Caustic Swarm (Seeker+Acid Bomb) | Wells pack them; then every piece of ordnance — shells and seekers alike — hunts the melt. A barrage where everything homes on softened hulls. |
| **Melting Brood** | Corrosion Field (Tesla Shield+Acid Bomb) + Brood Snare (Singularity Mines+Hullborer Hive) | The field is the acid cloud grown up, held open around the ship; the snare packs hosts so hatching bugs spread through the melt. |
| **Brood Leech** | Dissolution Tether (Parasite+Acid Bomb) + Gravity Brood (Hullborer Hive+Black Hole) | Melted hosts drain half again as fast (the tether's own rule), wells keep the host inside tether range so the link never snaps, bugs spread the feast. |
| **Tempest Scythe** | Dawnlance (Beam Scythe+Nova Blaster) + Tempest Cage (Tesla Shield+Chain Lightning) | Dawnlance is the beam's firing line; Tempest Cage is the storm system. Beam + storm = arcs leaping off the burn. |
| **Broadside** | Shredder Cone (Scattergun+Plasma Saw) + Gravity Burst (Flak Cannon+Black Hole) | The whole close-range ordnance family in one evolution: cone, blades at the rim, airburst — and wells hold ships at point-blank, where a broadside deletes them. |

### Accessory track (12)

| Ascension | Recipe | Why it makes sense |
|---|---|---|
| **Glass Cannon** ★GRAND | Killing Angles (Onslaught+Ricochet) + Fan Circuit (Kill Circuit+Split Shot) **+ Deadeye** | Every fan shot bounces and bounce kills feed the guns — the shard fan is the delivery; Deadeye, which has no fused form, supplies the crit itself through the grand slot. |
| **Cluster Harvest** ★GRAND | Detonator Wing (Orbit Drone+Detonator Rounds) + Fan Circuit (Kill Circuit+Split Shot) **+ Salvage Collector** | Drone kills explode and the fan multiplies the carriers; the Collector — no fused form exists — supplies the pack-drag that packs the cluster. |
| **Slaughter Engine** | Kill Engine (Kill Circuit+Onslaught) + Detonator Wing (Orbit Drone+Detonator Rounds) | Kill Engine is one kill feed driving both engines; Detonator Wing makes drone kills explode — explosions inherit the bonus, and every kill feeds it twice. |
| **Solar Fan** | Fan Circuit (Kill Circuit+Split Shot) + Dash Engine (Afterburner+Dash Capacitor) | Dash Engine already *is* one unified dash system with the longer, harder trail — Solar Fan is that trail grown; the circuit adds the projectile fan. |
| **Carrier Wing** | Fan Circuit (Kill Circuit+Split Shot) + Reaper Wing (Orbit Drone+Onslaught) | The fan gives every drone the split volley; the reaper wing's self-hunting becomes the squadron strike on the toughest ship. |
| **Slipstream** | Dash Engine (Afterburner+Dash Capacitor) + Kill Engine (Kill Circuit+Onslaught) | The dash engine supplies the momentum, the kill engine supplies cannons that grow as you kill — dashing through kills spins the guns. Momentum is ammunition. |
| **Afterburn Storm** | Kill Engine (Kill Circuit+Onslaught) + Detonator Trail (Afterburner+Detonator Rounds) | Ships that die in the trail explode and feed the engine; the storm's fire rate is fed by the burning trail behind you. |
| **Cluster Rounds** | Chain Circuit (Kill Circuit+Detonator Rounds) + Full Broadside (Split Shot+Onslaught) | More projectiles, and every projectile's kills explode — chain-kills keep feeding the circuit. Projectiles × explosions = cluster rounds. |
| **Phase Assassin** ★GRAND | Dash Engine (Afterburner+Dash Capacitor) + Chain Circuit (Kill Circuit+Detonator Rounds) **+ Deadeye** | The dash engine supplies the lance-dash; the circuit's kill-surge arms the post-dash window; Deadeye — no fused form — supplies the always-crit through the grand slot. |
| **Tractor Wing** ★GRAND | Reaper Wing (Orbit Drone+Onslaught) + Fan Circuit (Kill Circuit+Split Shot) **+ Salvage Collector** | The wing hunts on its own and the circuit feeds its rate; the Collector — no fused form — supplies the collapsing field that drags ships in. |
| **Shockwave Protocol** ★GRAND | Dash Engine (Afterburner+Dash Capacitor) + Chain Circuit (Kill Circuit+Detonator Rounds) **+ Repulser Shield** | The dash engine's harder through-hits and faster recharge become the shockwave's damage and cooldown; Repulser — no fused form — supplies the bubble itself. |
| **Blastwave Protocol** ★GRAND | Detonator Trail (Afterburner+Detonator Rounds) + Crossfire Fan (Split Shot+Ricochet) **+ Repulser Shield** | Trail kills explode, the fan and the bounce spread the chain to the whole pack; Repulser's push is what lines them up to be chained. |

**Split: 20 ascensions at 2 fused weapons, 8 grand ascensions at
2 fused + 1 regular.** Grand set: Homing Sun, Frozen Singularity,
Glass Cannon, Phase Assassin (prestige — the run-defining items) and
Cluster Harvest, Tractor Wing, Shockwave Protocol, Blastwave Protocol
(structural — see flags).

### Flags on the recipe book

- **Three base powers have NO authored fusion pair at all: Deadeye,
  Salvage Collector, Repulser Shield.** Their ascensions (Glass
  Cannon, Phase Assassin, Cluster Harvest, Tractor Wing, Shockwave
  Protocol, Blastwave Protocol) can only be built through the grand
  slot, where the power enters as the regular third ingredient. That
  is this design's answer, and it works — but it is the only reason
  four of the eight grands are grand. **Remedy if you don't like it:**
  author fusion pairs for Deadeye / Salvage Collector / Repulser
  Shield first (the Fusions Audit already recommended giving
  Repulser more doors), and those six ascensions drop back to normal
  2-fused recipes.
- **Cryo Storm is the weakest recipe in the book.** Sub-Zero has
  exactly one fused form — Frost Grinder — so the saw is a passenger
  in a frost/storm item. Both halves of Cryo Storm's identity (storm,
  frost) are honestly present, but the blade isn't. Remedy: author a
  second Sub-Zero fusion (e.g. Sub-Zero + Tesla Shield) and rebuild
  this recipe on it.
- **Thin doors:** Flak Cannon has exactly one fusion (Gravity Burst)
  and it is load-bearing in four recipes (Cluster Sun, Minefield
  Barrage, Corrosion Barrage, Broadside). Sub-Zero has one (Frost
  Grinder, two recipes), Parasite has two. If a fusion pair is ever
  cut, check this book before shipping the cut.
- **Not ingredients, not orphans:** Storm Well, Dissolution Well,
  Conductive Tether, Crush Point, Drone Circuit, and Circuit Bounce
  appear in no ascension recipe above. They stay full endgame fused
  weapons (LV3 + Overclock IV) — nothing becomes unusable; they just
  aren't on an ascension path. (Circuit Bounce does appear in the
  GLASS STAR sketch in Section 3.)
- **No ascension was left unreachable and none needed a rename or an
  effect change.** All 28 recipes pass the disjointness check.

---

## 3. The 11 Triples — three fates, pick one

Today a Triple consumes three regular LV3s (9 draft picks) into a
run-defining form. Under the new model that price is upside-down: a
Triple would cost **less** than a normal ascension (9 picks vs 12)
while being stronger. Something has to give.

**Option A — Fold the Triples into the grand set (RECOMMENDED).**
The Triple *items* live on as grand ascensions (2 fused + 1 regular,
15 picks); the Triple *mechanic* (three regulars) dies. The ladder
becomes one clean line: regular → fused → ascended → grand ascended,
and the grand tier holds the 8 above plus these 11 = 19 top items.
Cost: the "three-base" identity is gone, and the old subset-lock
drama (ascending a pair kills your Triple) disappears with it —
which most players experienced as a trap, not a decision. Sketches
(all disjoint-checked):

| Triple | Grand recipe sketch |
|---|---|
| SOLAR ECLIPSE | Gravity Burst + Arc Swarm + Nova Blaster |
| ABSOLUTE ZERO | Tempest Cage + Frost Grinder + Hullborer Hive |
| FROZEN HORIZON | Dissolver Snare + Frost Grinder + Black Hole |
| GRINDER CATHEDRAL | Tempest Cage + Gravity Grinder + Singularity Mines |
| STATIC SWARM | Arc Well + Brood Snare + Tesla Shield *(fits a normal 2-fused recipe just as well — your call)* |
| MELTDOWN PROTOCOL | Gravity Burst + Dissolver Snare + Seeker Missiles |
| GLASS STAR | Killing Angles + Fan Circuit + Deadeye |
| SLIPSTREAM SOVEREIGN | Dash Engine + Kill Engine + Salvage Collector |
| SWARM SOVEREIGN | Reaper Wing + Fan Circuit + Afterburner |
| BLOOD ENGINE | Kill Engine + Detonator Wing + Split Shot |
| THORN SOVEREIGN | Detonator Dash + Fan Circuit + Repulser Shield |

⚠ Recipe collisions must be re-checked at build time: THORN
SOVEREIGN's sketch is why Blastwave Protocol's recipe above uses
Detonator Trail instead of Detonator Dash.

**Option B — Triples stay as a parallel path.** Three regular LV3s →
Triple, exactly as today, alongside the new ascension ladder. Cost:
the price inversion is permanent — the strongest items in the game
are cheaper than mid-tier ascensions, and every run's correct play
is "skip ascensions, rush a Triple." The rework's whole point
(ascension = the deep path) is undercut.

**Option C — Retire the Triples.** Delete all 11; the 28 ascensions
(8 grand) are the whole top end. Cost: the game loses its most
famous items (GLASS STAR, SOLAR ECLIPSE, ZEUS-class moments) and
~19 items of already-built, already-tested content value. Cheapest
to build, most expensive in content.

**Recommendation: Option A.** One ladder, no price inversion, no
content lost — the Triples were always the grand tier in everything
but name.

---

## 4. Economy — what an ascension costs now

Draft picks are the currency (3 picks = one LV3 base power). Reactor
events are the second currency: 10 per run, and each fusion and each
ascension is one reactor action.

| | Today | New: ascension | New: grand ascension |
|---|---|---|---|
| Base LV3s consumed | 2 | 4 | 5 |
| Draft picks | 6 | **12** | **15** |
| Reactor actions | 1 | 3 (fuse, fuse, ascend) | 3 |
| Tier II + III afterwards | +2 picks | +2 picks | +2 picks |

Slot math also forces the path: with 3 slots per track you can never
hold four unfused bases at once — you must fuse the first pair before
drafting the second, so a build chasing an ascension runs lopsided
(one strong fused weapon + babies) for most of the run.

Against the new soft draft cap (knee at draft 18, +15 per draft past
it, ceiling 100):

- **Normal run (11–15 picks):** one ascension is 80–100% of *every
  pick in the run, both tracks included*. In Zones 1–2 (11–12 picks)
  an ascension literally cannot be completed. In Zone 4 it completes
  around 80% of the run with a naked other track. A grand ascension
  (15 picks) is impossible on every Normal run.
- **Christopher's pace (~37 picks):** two normal ascensions (24
  picks), or one grand + one normal (27), with change for tiers.
  Ascensions go from "max everything" to "pick two."
- **Reactor budget:** one ascension spends 3 of 10 reactor events;
  two ascensions spend 6 — before any Overclock or Surge use.

**Verdict: yes — as priced here, ascensions become whale-only.**
A normal player's endgame becomes fused weapons at LV3 plus one
Overclock IV, and ascensions turn into a Light Speed / high-pace
chase reward. That may be exactly right (fusions were always the
more interesting verb) — but it should be a chosen design, not an
accident. Compensation knobs, flagged for your pick:

- **K1 — Accept it.** Ascensions are the prestige chase; fused
  weapons are the normal endgame. Zero extra changes. Honest cost:
  most players never see an ascension in Zones 1–3.
- **K2 — Reactor relief.** More reactor events, or one free fusion
  per run. Weak knob: reactor actions are not the binding
  constraint — picks are. Helps the whale, not the normal player.
- **K3 — Fusion-gate relief.** Allow fusion from LV2 bases (a fused
  weapon carrying LV2-strength abilities, topping up as it drafts
  to LV3). Saves ~2 picks per ascension (12 → 10). Cost: breaks the
  "fused LV1 = both LV3 abilities full" invariant every card and
  harness currently states. Muddy but real.
- **K4 — Ascensions ship at tier I only** under the new cost (no
  II/III drafts). Doesn't cut the 12-pick entry price, but stops
  ascensions from competing with everything else for late picks.
- **K5 — Curve relief.** Revisit the soft cap itself (later knee,
  gentler slope). You just set +15 today; listed for completeness,
  not recommended as part of this rework.

---

## 5. Migration notes (what changes when this is built)

- **Fusion Sense Gate:** unchanged for fusion itself — the 40
  authored pairs remain the only fusions, same-category only. A new
  **Ascension Sense Gate** sits on top: an ascension is offered only
  when both authored fused ingredients are owned. The existing
  Fuse-menu rule (a base pair with an authored Ascension can't
  generic-fuse) survives untouched — ascension ingredients come from
  *other* pairs, never from the ascension's own base pair.
- **New traps need the old warning treatment:** the subset-lock
  warning system (ascending a pair kills your Triple) is replaced
  by ingredient warnings — fusing is one-way, so cards for a fused
  weapon should read "ASCENSION INGREDIENT FOR: X" (the synergy-note
  pattern already exists on draft cards), and the Overclock menu
  must warn before you *sacrifice* a fused weapon that is an
  ingredient of an ascension whose other ingredient you own.
- **Forge Press ceremony:** FUSE press unchanged. The ASCEND press
  now takes two fused weapons — the heavier double-strike variant
  already fits. GRAND ASCENSION gets the third beat: the regular
  power is fed into the press between the two fused weapons.
  Ceremony text must name the fused parents, per the existing
  card-clarity rule.
- **Card text:** ascended cards already name their parents; the
  parents are now fused names ("ASCENDED — evolved from Meltdown
  Lance + Arc Swarm"). Reactor list headers need one plain sentence
  each: ASCEND = "EVOLVE two fused weapons into a new power,"
  GRAND = "EVOLVE two fused weapons + one power into a top-tier
  power." The reactor menu's dead-offer behaviour (Power Shards
  card) already covers reactors where no ascension is buildable.
- **TESTER-GUIDE wording:** the fusion/ascension paragraphs rewrite
  to the one-sentence model: *"Fuse two powers into a superweapon.
  Superweapons can't fuse further — two superweapons ascend into an
  evolved power, and two superweapons plus one power make a grand
  ascension."*
- **Nothing is orphaned:** every base power still drafts, every
  fusion pair still fuses, every ascension is reachable, and the six
  non-ingredient fused weapons remain endgame items in their own
  right.
- **Open questions carried forward:** (a) fused weapon's level
  requirement at ascension, and whether its surge levels carry into
  the ascension's tier [Section 1, rule 8]; (b) fused weapons as
  Overclock sacrifices [rule 7]; (c) ascended items fusion-locked
  [rule 5]; (d) Triple fate [Section 3]; (e) economy knob
  [Section 4]. No code should be written until (a)–(e) are ruled.
