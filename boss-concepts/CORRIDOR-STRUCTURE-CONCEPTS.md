# STARFALL CORRIDOR — CORRIDOR STRUCTURE CONCEPTS

> **SUPERSEDED IN PART (Dec 28, 2026, redesign #2 — Christopher's playtest verdict: "The level feels too long"):** Option C shipped, then the numbers changed. **Levels are 5:00, not 12:00** (gates at ~1:40 / ~3:20). **Tiers are INTENSITY, not clocks** — Turbo/Light Speed keep the same 5:00 and raise spawn rate + disruptive composition instead of compressing time (Fixed Rule 1 below is replaced). **Carrier defense was removed** — the carrier is launch/extraction transport only. **The 3-lives system was removed** — one ship, one life. **Mini-bosses anchor at ~50% of the zone boss's HP/damage.** **The game is now 12 ZONES, not 8** (Christopher's pick, Dec 28, 2026): Zones 9–12 exist on the star map as unnamed TBD locked previews, and the CHARTED ladder extends across 11 transitions (2,2,2,3,3,4,4,4,5,5,6 = 40 first-clears; Nyx's extension, pending Christopher's veto). Everything below is the original design record; where it conflicts with this note, this note wins.

**Status: REVIEW MATERIAL ONLY. Nothing here is in the game. Christopher picks a structure option (A / B / C) plus the numbered decisions at the end. Only the picks get built.**

**The direction (Christopher, Dec 28, 2026):** "Even with the future 8 levels we are building, I feel like the levels aren't long enough and designed to function how I planned originally. It should feel like we are moving down a corridor in space, or moving at all really. Enemies are coming in hot from all over. And maybe we need to take the time dynamic from Ball x Pit and add the two mini bosses in each level — mini bosses need to have some challenge and have to be taken out. We are attacking and on our way to the shard boss — it needs to feel that way."

## Fixed rules (Christopher, Dec 28, 2026 — these bind every option below)

1. **Normal mode takes 12 minutes.** A harder mode takes LESS time with the SAME load of enemies. This is Ball x Pit's speed-tier model: same level, compressed clock.
2. **Two mini-bosses per zone, mandatory.** At roughly the 1/3 and 2/3 marks. The journey does not proceed until each is taken out.
3. **Progression between zones is Ball x Pit's gear system, done with the shards.** A zone unlocks when enough *different ships* have cleared the zone before it. (This replaces the earlier "ships passing" idea — that reading was corrected by Christopher and is dead. What he meant was gears.)

**Standing rules that still bind:** a mini-boss may borrow its zone boss's POWERS only — never its design or silhouette (no scaled-down bosses); nothing interferes with player flight (no drags, no forced movement); a boss never fights in the corridor — the warning comes, the boss destroys the corridor in its signature way, the camera pulls back (STORY.md canon); phases/mechanics are never announced in text; every attack forces movement; no red rings or circle telegraphs.

---

## 0. What the game does today (the honest diagnosis)

Grounded in the current build (HEAD `967e871`):

- A zone is a **box**: a world 960 wide × 2000 tall — about 3 screens. You roam it in any direction for the whole run. The camera follows you. Enemies that fall 1500px behind are silently recycled to a fresh edge, which is why the run feels stationary even though you can move: the world never goes anywhere.
- The boss arrives on **whichever comes first**: the kill gate (920 / 1030 / 1150 kills) or the clock (400 / 425 / 450s). Two triggers racing means neither one is the design — fast killers get a short zone, slow killers get a long one, and the "journey" is just a timer with a body count attached.
- Spawning already has the *vocabulary* of travel — `spawn_point()` literally labels its edges "ahead (top of view)", "behind", "left/right rail" — but because the arena doesn't move, all four edges read the same: stuff appears around a box.
- There is **no mid-zone structure**. The ramp (`zone_ramp`) is one smooth curve from trickle to flood. The only beats are the 8 reactor carrier events (fractions 0.11–0.76 of the run) — and those are delivery fights, not walls.
- The game already has a "mini" enemy class (reactor carriers, heal-drop table) but **no mini-bosses**: nothing in a zone *must* die before you can finish it.
- Zones unlock the moment you beat the previous boss once, with any ship. The save records fragments per zone and best-run records per ship — but **not** which ships have cleared which zones. That tracking does not exist yet and the attunement system (§5) needs it added.

**The one-line version:** today a zone is a room you survive in. The redesign makes it a road you fight down.

---

## 1. The corridor journey (shared by all three options)

This layer is the same in every option. The options in §6 differ on what *drives* progress, not on what the journey looks like.

### 1.1 The world moves

- The corridor becomes a **distance**, not a taller box. Each zone has a length in kilometers (flavor number, tuned to the clock: at Normal speed the counter reaches zero at 12:00). The HUD shows **distance-to-boss counting down** — the shard boss is a place you are going, and you can watch yourself get there.
- **Scroll language:** parallax layers stream past continuously — near-layer painted props (asteroids in Z1, wreck hulks in Z2, mist banks in Z3) spawn ahead, drift down past the camera, and despawn behind. Distant matte layers crawl; near props move fast. Your ship's engine trail, the prop stream, and the distance counter all say the same thing: *forward*.
- **You still free-fly.** The arena window works exactly as it does now — same flight, same dash, nothing pushes or drags the ship (standing rule). What changes is that the world flows through the window instead of sitting still. You are a ship at full burn holding station in a moving corridor, fighting what's in it.
- **At a gate (§4), the scroll slows and stops** as the corridor seals. In the boss arena, the scroll is dead — canon: the boss destroyed the corridor to make the arena.

### 1.2 Enemies come in hot — three vectors

Today's spawn edges get names, distinct behavior, and distinct silhouettes of approach:

| Vector | Where | Behavior | Reads as |
|---|---|---|---|
| **HEAD-ON** | Ahead, up-corridor | Fast closing speed, aimed at your position — they are flying *at* you down the corridor | Interceptors. The road is defended. |
| **CUT-IN** | The rails, both sides | Packs angle in from the side walls at a diagonal, trying to cross your line | Ambush from the corridor walls. |
| **PURSUIT** | Behind, down-corridor | Slower to arrive but *faster than the scroll* — they catch up from behind and keep coming | You are being chased. Camping the bottom of the screen stops being safe. |

Mix shifts by act (§1.3): Act I leans head-on (the road ahead), Act II mixes all three, Act III leans pursuit + head-on together (closing jaws). Elites lean cut-in. This replaces "ambient spawning in a box" with traffic that has intent.

### 1.3 Three acts per zone

| Act | Span | Job |
|---|---|---|
| **Act I — The Run In** | 0:00–4:00 | The Dec 27 front-load arrival stays — big groups right away, you're already moving. New enemy types introduce one at a time. Ends at **Gate 1**. |
| **Act II — The Thick Of It** | 4:00–8:00 | Full ramp. Most reactor events live here. All three spawn vectors live. Ends at **Gate 2**. |
| **Act III — The Door** | 8:00–12:00 | Peak density (the current late-run thickening maps here). In the last ~30 seconds the **fragment's glow grows ahead of you** down-corridor — canon says a burning fragment's glow seeps; you see the boss's light before you reach it. The corridor opens into the arena. |

### 1.4 The boss arrival (existing work integrates, nothing discarded)

Journey complete → the scroll decelerates → the glow ahead resolves → **warning** → the boss destroys the corridor in its signature way (Stoneheart bursts up through the belt rock, Tempest Fang tears through the wreck wall, the Veilmother rises) → `boss_clear_field` wipes the trash in the boss's style → camera pulls back to the arena → the `BOSS_INTROS` title card lands (commit `93656bc`, untouched). The only change is the trigger: **journey complete** replaces "timer OR kills, whichever first."

### 1.5 HUD

The current HUD line ("ZONE by M:SS") is replaced by a **journey bar**: a corridor strip with your ship icon moving along it, two gate ticks at the thirds, the boss's shard icon at the end, and the distance counter (km) beside it. Kills and shard counts stay where they are. The bar is the run's spine — every system below hangs off it.

---

## 2. The 12-minute zone — the numbers

### 2.1 Durations

**Normal = 12:00 of journey + the boss fight** (~2–4 min) ≈ 14–16 min per clear attempt. That matches Ball x Pit's early levels (12–15 min) — deliberately. Ball x Pit stretches to 30 min by its last biome; **Christopher's rule says 12, so 12 is the default for all eight zones.** Whether Zones 4–8 grow BxP-style is Decision 2 — it is NOT assumed anywhere in this doc.

| Zone | Journey (Normal) | Kill budget* | Gates at |
|---|---|---|---|
| 1 Asteroid Belt | 12:00 | ~1,650 | 4:00 / 8:00 |
| 2 Derelict Fleet | 12:00 | ~1,750 | 4:00 / 8:00 |
| 3 Nebula Shallows | 12:00 | ~1,850 | 4:00 / 8:00 |
| 4–8 | 12:00 (Decision 2) | scale by zone density scalar, ~1,950 → ~2,300 | thirds |

\* Kill *budget*, not a kill *gate* (except in Option B). Derived by stretching the measured current curves — Z1 today: 920 kills in 400s (2.30/s); Z2: 1030/425 (2.42/s); Z3: 1150/450 (2.56/s) — across 720s at the same per-second density. **Density per second does not rise. Duration does.** The enemy HP curve already scales as a fraction of zone length (`t / zone_boss_time()`), so it stretches automatically.

### 2.2 What fills the time (so it isn't padding)

Three things that don't exist today, plus the things that do, retimed:

1. **The two gates** (§4) — roughly 1–2.5 min of the 12 is mini-boss fights.
2. **Acts with different spawn grammar** (§1.2–1.3) — the run has a shape, not one long ramp.
3. **Reactor events: 8 → 10**, spread on journey fractions, none inside a gate fight (held by the existing owed-event rule), none after 85% (the boss runway stays clean, as today): `0.08, 0.165, 0.25 | 0.335, 0.42, 0.505 | 0.59, 0.675, 0.76, 0.845` — three in Act I/II boundary country, three mid, four late. A longer run needs more fusion beats or the back half starves.

### 2.3 Upgrade pacing — the model

Current economy, unchanged rates: shard costs run 10, then 18 + 4 per earned choice, capped at 56. A current Zone 1 run (~920 kills) earns **~13 choices** (pacing-sim measured), which costs ~482 collected shards cumulatively.

Stretch the same income across 1,650 kills (~1.8× the shards) and the same cost curve pays out **~20 choices** (cumulative cost of 20 choices ≈ 874 shards ≈ 1.8× today's take — the math lands almost exactly). Add the two mini-boss paydays (§4.4) and the honest range is **20–23 choices per 12-minute run**.

That is the right number. Ball x Pit's 12–15 minute levels are built around finishing a build — fusions done, an Ascension online — before the boss. Today Starfall's ~13 choices mean most runs reach the boss with the build half-cooked (this is exactly why zone length was raised 33% in December and still felt short). At 20+ choices, a normal run completes one Ascension line and starts a second. **No economy retune is needed for length — the cost curve was already sized for a longer game than the zones were.**

### 2.4 Heal economy — the model

Current rates (Dec 27 Ball x Pit standard): 1.5% normal / 6% elite / 25% mini-class heal-cell drops, 6 hull per cell. Zone 1 today: ~84 hull *on the field* per run, ~60–70 actually collected.

The scarcity that matters is **per minute, not per run**: today ≈ 12.5 hull/minute on the field. Hold the drop rates and stretch the clock and the per-minute rate is *unchanged* (~12.5/min, ~150 hull on the field across 12 min, ~110–125 collected) — the run is twice as long and so is the damage coming in. **Recommendation: hold the drop rates exactly.** The two mini-boss guaranteed heal bursts (§4.4) add two reliable top-ups at the two moments a run is most likely to be bleeding — that's the only heal change proposed, and it's a structure change, not a rate change. If playtest says the long run feels starved, the dial is the normal drop chance (1.5% → 1.8%), not a redesign.

---

## 3. Speed tiers — the compressed harder mode

Christopher's rule, Ball x Pit's model: **same level, same total load, less time.** BxP's ladder is Normal / Fast / Fast+ with par times stepping down (~15 / ~12 / ~10). Starfall's proposed ladder:

| Tier | Journey | Compression | Gates at | Boss fight |
|---|---|---|---|---|
| **Normal** | 12:00 | ×1.00 | 4:00 / 8:00 | unchanged |
| **Fast** | 9:00 | ×0.75 | 3:00 / 6:00 | unchanged |
| **Fast+** | 7:00 | ×0.58 | 2:20 / 4:40 | unchanged |

(One tier instead of two is Decision 3.)

### 3.1 What compression actually does — mechanically

Everything scales off one number, the compression factor. Because **totals hold and only the clock shrinks**, the design has one clean property: *your build state at each gate is roughly the same on every tier.* Income per minute rises (×1.33 on Fast, ×1.71 on Fast+), but so does spending pressure — you reach Gate 1 at 3:00 on Fast with about the same choices earned as 4:00 on Normal. The tiers test execution, not build luck.

- **Spawn intervals** × factor. Same total spawns, delivered faster.
- **Scroll speed** ÷ factor. The distance counter runs down faster; the road feels faster because it is.
- **Reactor events** stay on the same journey *fractions* — they arrive closer together in wall-clock time. The 25s minimum spawn gap between events must scale by the factor too (floor 15s), or events bunch at Fast+.
- **Enemy and bullet speeds do NOT scale.** Reaction windows, telegraph timings, dash distance — all untouched. Only delivery and travel compress. (This is also what BxP does: the pit scrolls faster; the balls don't.)
- **Mini-boss and boss fights do not compress.** Their HP, patterns, and TTK are identical on every tier.

### 3.2 Where compression strains — and the handling

1. **Peak density.** Same spawns in less time at the same kill rate means the field runs hotter. The existing concurrency cap becomes the governor: at Fast+, Act III sits near the cap almost full-time and excess spawns effectively queue. That *is* the difficulty — but it pushes on the known performance ceiling (§7.3). Handling: the cap stays hard; Fast+ difficulty comes from a permanently full field, not from raising the cap.
2. **The boss becomes a bigger share of the run.** Journey 7:00 + a ~3:00 boss = the boss is ~30–40% of a Fast+ attempt vs ~20% on Normal. That's fine — arguably good; the boss is the point — but it's stated so nobody's surprised.
3. **Gate fights eat the segment.** A 75-second Gate 1 fight is 19% of Act I on Normal and 32% of Act I on Fast+. Combined with §3.1's build-invariance, this is survivable — but mini-boss TTK targets (§4.3) are set on Normal and must be playtested at Fast+, not assumed.
4. **Heal per minute rises with everything else** (×1.71 at Fast+) — totals hold, so a Fast+ run has the same ~150 hull on the field compressed into 7 minutes. The pressure is density, not starvation. Correct per the rule; stated so it's a choice, not a surprise.

### 3.3 Reward for the harder tiers

Ball x Pit pays the same gear on any tier — and under §5, **attunement is identical on every tier** (a first clear is a first clear). The open question is only the shard payout. **Proposal: mission pay multiplier — banked Power Shards ×1.25 on Fast, ×1.5 on Fast+.** Shardworks prices are the campaign's long grind; tier play should feed it, and a multiplier on *banked* shards changes nothing inside the run's balance (upgrade income is from pickups, which are totals-held). The purist alternative — no bonus at all, tiers are for pride and records — is Decision 4. Recommendation: take the multiplier; without it, Fast+ has no reason to exist after attunement except a leaderboard nobody sees.

---

## 4. Mini-bosses — the gates

### 4.1 The gate

At 1/3 and 2/3 of the journey, the corridor **seals**: a wreck-wall slams across in Z2, a rockfall chokes the belt in Z1, a living veil of water closes in Z3 — each zone seals in its own material. The scroll stops. Forward progress is frozen. The mini-boss comes in through the seal or rises from the field, and **the seal does not open until it dies.** (This is stricter than Ball x Pit, whose mini-bosses are just large enemies on the road. Christopher's rule — "have to be taken out" — is the design, so the gate is hard.)

While a gate fight runs:

- The spawn director drops to a **siege trickle** — a thin stream of the zone's basic trash, enough to feed shard drops and heal cells, never a flood. The mini-boss is the fight; the trickle is the economy.
- That trickle is also the **pressure valve for weak builds**: shards keep dropping during a long gate fight, choices keep arriving, and a player who is stuck literally builds power until they pass. A gate can be *hard*; it cannot be a dead end. This is deliberate and it is the answer to "what if my build is bad" — your build stops being bad if you survive.
- Reactor events that come due during a gate are held (existing owed-event machinery) and fire after the seal opens.

### 4.2 Design framework (all zones)

Every mini-boss, in every zone, is built to this frame:

1. **Powers borrowed, body its own** (standing SOP). Each mini-boss takes **one or two of its zone boss's powers** and re-expresses them through a completely different creature/machine. Silhouette test against the boss, blacked-out, before build — same audit as the mob rosters.
2. **One gimmick, readable in five seconds.** A breakable part, a charge-up you must interrupt, a lens to break, a state that changes how it takes damage. One — not three.
3. **2–3 attacks**, all elementally in-zone, all forcing movement, all telegraphed by charge-gathering (never rings).
4. **A name from the zone's fiction, not the boss's body.** The boss's name, epithet, and body plan are off-limits.
5. **Two per zone, different jobs:** the first is a **machine/construct** (the zone's infrastructure turned hostile); the second is a **creature/claimed thing** (a lesser local power that wants the shard too). Different silhouettes, different ranges, different questions.

### 4.3 Difficulty framework — a fight-check, not a card-check

Mini-bosses are tuned against the build the economy *guarantees* at their checkpoint, not against an optimal draft:

- At Gate 1 (4:00), a fighting player has ~6–7 choices. At Gate 2 (8:00), ~13. Mini-boss HP runs through the same armor-DPS budget system the bosses use, set to the *expected* DPS at that checkpoint — so any reasonable draft passes and a pure-dodge turtle fails.
- **TTK targets:** Gate 1 ≈ 45–75 seconds; Gate 2 ≈ 60–90 seconds, at checkpoint-typical DPS.
- Damage: contact/bullet damage in line with zone elites ×~1.5. They should threaten a careless player and respect a careful one.
- They do **not** get boss systems: no Rage/Defensive cycle, no habit-tracking, no transformations. One phase, one gimmick, honest patterns. The epic standard is for shard bosses; mini-bosses are *serious*, not epic.

### 4.4 Rewards

Killing a mini-boss pays: a **guaranteed heal-cell burst** (2–3 cells), a **fat shard payout** (the run's mid-point payday — this is priced into the §2.3 model), and the seal opening with a short clear-road beat — a few seconds of empty corridor at full scroll so the player *feels* the road reopen. No draft is forced; the payout is pickups, like everything else.

### 4.5 Zone 1 concepts — Asteroid Belt (earth · Stoneheart Titan's powers)

**Gate 1 — GRAVEHAULER** *(machine)*. A belt-mining hauler rig — conveyor spine, ore bucket, grapple arms — that grew around the rocks it was eating and never stopped. A truck, not a mountain: zero silhouette overlap with Stoneheart.
- *Ore Slam* — swings its loaded bucket overhead and drops it: a painted rock burst where it lands (the Meteor Fan's earth logic, thrown by a machine).
- *Gravel Fan* — the conveyor reverses and sprays mined gravel in a wide fan. Forces a move, every time.
- *Gimmick:* the **ore bucket is breakable**. Break it and Ore Slam dies with it — the fight gets simpler and meaner (Gravel Fan speeds up).

**Gate 2 — THE SURVEYOR** *(creature/claimed thing)*. A tripod prospecting rig on three stilt legs, half machine, half claimed by the belt — it walks the corridor marking claims, and you are standing on one. Tall and thin; Stoneheart is wide and low.
- *Survey Mark* — plants glowing claim stakes (charge-gathering light at each stake), then spikes erupt from the marked ground (Strata Stomp's power, surveyed instead of stomped).
- *Core Sample* — rears back and lunges with its drill. A line you must not be on.
- *Gimmick:* shoot a stake before it fires and that spike never erupts — the fight rewards shooting the *ground game*, not just the boss.

### 4.6 Zone 2 concepts — Derelict Fleet (lightning · Tempest Fang's powers)

**Gate 1 — GALVANIC TUG** *(machine)*. A salvage tug wrapped in live cable, two mast-pylons on its spine. Boxy, industrial, all right angles — the Fang is an animal.
- *Arc Web* — plants its two pylons wide and chains lightning between them; the web is a moving wall of arc you must not cross while it lasts (Pack Voltage's arc logic, industrial delivery).
- *Tow Swing* — hauls a wreck chunk up on its cable and swings it through the corridor in a slow arc. Big painted wreck, big dodge.
- *Gimmick:* the **pylons are breakable**. Kill one and the web can never form again.

**Gate 2 — THE DEAD BUS** *(creature/claimed thing)*. A derelict power-distribution hulk — a floating electrical bus station that drifted into the fleet graveyard and woke up hungry. It is the Storm Capacitor Hulk's *idea* grown into a boss-class hull (§4.8) — a building-sized slab of switchgear, nothing like a wolf.
- *Overcharge Fan* — charges visibly (light climbing its switch rows), then discharges a radial arc fan (Ribcage Overcharge's power, from a building instead of a ribcage).
- *Whelp Shed* — periodically sheds 2–3 cable-whelps that hunt you (Pack Voltage's power).
- *Gimmick:* **it charges as it takes fire** (the Capacitor Hulk's seed mechanic, boss-scale). The more you pour in, the sooner the fan comes — burst it down between discharges or manage your fire. Shooting it is a decision, not a reflex.

### 4.7 Zone 3 concepts — Nebula Shallows (water · the Veilmother's powers)

**Gate 1 — TIDEWARDEN** *(machine)*. A drowned harbor gate-machine: twin floodgate doors on a barnacled frame, built to hold back a sea that isn't there anymore. Doors and frame — the Veilmother is a bell of living water.
- *Floodgate Fan* — both doors open and release a fan of water orbs (Veil Sweeps' power, plumbed through a gate).
- *Anchor Slam* — a painted anchor drops from above on a chain, charge-gathering light climbing the chain first; splash burst where it lands.
- *Gimmick:* **one door is breakable**. Break it and the fan comes out lopsided — half the orbs, all from one side, and a safe lane opens on the other.

**Gate 2 — THE LIGHTKEEPER** *(creature/claimed thing)*. A drowned lighthouse-machine whose lamp is a lesser light that the Shallows grew around — a tower that tends a light that isn't a sun. Vertical tower; she is a bell. No overlap.
- *Lamp Sweep* — its lamp throws a rotating beam lane across the corridor; the lane is damage, the gaps are the fight (her light language, mechanized).
- *Faces Volley* — exhales a small pack of mist-forms (Faces in the Water's power, capped at 3, trash-class).
- *Gimmick:* the **lamp lens is breakable** — but the Keeper veils itself in fog while the lens is intact (reduced damage taken). Break the lens and the fog dies with it: a short fight done clever, or a long fight done stubborn.

### 4.8 The honest verdict on existing enemies

**Can the reactor carriers anchor a gate? No.** A reactor carrier is ~70 HP + 15 per event (×zone scalar), radius 30, slow, escorted — and it is a *delivery*: killing it is a reward event that opens the fusion menu. A gate needs roughly 10–20× that HP band, patterns, and menace. Worse, carriers are load-bearing for the fusion economy (one-at-a-time rule, owed events) — gating the journey on them would tangle progression with fusion access. **What survives:** the carrier's *scaffolding* — big-ship warp-in, escort composition, the owed-event scheduler — is reusable code for gate spawns.

**Can the Storm Capacitor Hulk anchor a gate? No.** It is a 10 HP trash elite with one gimmick (charge → discharge fan). It is not a mini-boss in any stat. **What survives:** its charge-as-it-takes-fire mechanic is a genuinely good idea at the wrong scale — it becomes the Dead Bus's gimmick (§4.6), scaled up honestly.

**Conclusion: all six mini-bosses for Zones 1–3 are new builds** — new painted bodies, new kits on the §4.2 frame. Two systems are reused (carrier spawn scaffolding, capacitor charge seed). Anyone who tells you the cheap version exists is selling you a 10 HP gate.

### 4.9 Zones 4–8 framework

No concepts yet — zones 4–8 bosses are themselves concept-stage. The frame travels: per zone, one machine + one claimed thing, one or two borrowed boss powers each, one gimmick each, names from the zone's fiction (Ice Ring: the Concord's infrastructure and something that lives in the cold fire; Solar Flare Run: forge machinery and a flare-rider; Black Market Port: port machinery and a debtor-thing; Dead Star: machine-graveyard constructs and whatever buries them; Gatekeeper Door: the framework bends — Zone 8's "mini-bosses" are a finale design question for when Zone 8 is designed, and this doc does not pretend otherwise).

---

## 5. Attunement — the gear system, done with the shards

Ball x Pit's gears, translated: **a ship's first clear of a zone earns that ship's attunement to that zone's sun shard. The next zone opens when enough different ships are attuned to the current one.** Progression is roster rotation. You do not grind one favorite ship upward — you fly the roster through.

### 5.1 The name (keep it un-confusable)

Two different things must never share a word:

- **Power Shards (◆)** — the currency. Drops in runs, banks, spends in the Merc Shardworks. Unchanged, untouched, same name as today.
- **Attunement** — the meta-key. Proposed in-fiction term: **KINDLING**. A ship that has cleared the Nebula Shallows is *Kindled to Veilfire*. The shard is a piece of a dead sun; a merc who has carried it home once is kindled to it — the word is fire, not currency, and it cannot be confused with ◆ at a glance, in text, or out loud. (Alternative if he hates it: **Shardmark** — Decision 7.)

Rules, mirroring Ball x Pit exactly unless noted:

- A kindling is earned by a ship's **first clear of a zone, on any tier** — Normal, Fast, or Fast+ pay the same (BxP rule, and Christopher's mode rule).
- Repeat clears by the same ship pay **nothing** toward unlocks. Ever.
- Kindlings count **only toward the immediately next zone**. No banking, no skipping: kindlings on Zone 1 open Zone 2 and nothing else.
- The zone's *fragment* (story) is still recovered on the first clear by **any** ship — story progression and attunement are separate ledgers, as they are in the save today.

### 5.2 Costs — the curve

Ball x Pit's costs across its 8 levels: 2, 2, 2, 3, 4, 4, 5 = **22 gears**. Mirror it exactly as the starting proposal:

| Unlock | Requires | Cost |
|---|---|---|
| Zone 2 | Kindled ships on Zone 1 | **2** |
| Zone 3 | Kindled ships on Zone 2 | **2** |
| Zone 4 | Kindled ships on Zone 3 | **2** |
| Zone 5 | Kindled ships on Zone 4 | **3** |
| Zone 6 | Kindled ships on Zone 5 | **4** |
| Zone 7 | Kindled ships on Zone 6 | **4** |
| Zone 8 | Kindled ships on Zone 7 | **5** |
| **Total** | | **22 first clears** |

**Roster math check:** Starfall has 8 ships; a zone can earn at most 8 kindlings. The top cost (5, for Zone 8) is feasible with 3 ships to spare. A gentler curve (2,2,2,2,3,3,4 = 19) is Decision 5.

**Campaign math, stated plainly:** 22 first clears × ~15 min per successful attempt ≈ **5.5 hours of perfect play** just to *open* Zone 8 — realistically 8–12 hours with deaths, learning runs, and repeat clears for Shardworks money. That is Ball x Pit's campaign shape (its 22 gears sit inside a ~15–20 hour game). Nobody should approve this system without seeing that number: **the campaign becomes a roster campaign, measured in evenings, not in one sitting.** That is the intent of the BxP design — and it is a real change in what kind of game Starfall is.

### 5.3 What it replaces, and what it touches

- **Unlock rule:** `zone_unlocked()` today = "previous fragment recovered." New rule = "kindled count on the previous zone ≥ that zone's cost." One function changes; everything downstream (star map, ship select) reads it.
- **Save data:** one new dictionary — `attunements = { zone_index: { ship_id: true } }` — stored under the existing `story` section of the save. Small, additive, no migration of existing fields. Per-ship *records* already exist (best score/kills per ship) but hold no per-zone clear flags, so this is genuinely new tracking, not a rename.
- **Star map UI:** a locked zone shows its price in kindlings — "KINDLED 1 / 2 ON DERELICT FLEET" — and an unlocked zone shows the shard icons of the ships kindled to it. The map becomes the campaign board: you can see the roster's progress at a glance.
- **Ship select:** each ship shows its kindling pips — which zones it's kindled to, which it isn't. Picking a ship for a run becomes a campaign decision ("Jackal still needs Zone 2"), which is the entire point.
- **Migration for existing saves (testers have real progress):** existing saves prove a zone was cleared but not by whom. Proposal: on first load under the new system, each recovered fragment grants one kindling on its zone to the player's **most-flown ship** (by existing records; fallback: Ember Runner). Honest, generous, one-time. The alternative — kindlings start empty and testers re-clear — is Decision 8.

### 5.4 The one-ship player — the honest cost

Say it straight: **a player who only ever flies one ship can never open Zone 3.** Zone 2's gate needs 2 kindled ships on Zone 1; one ship provides 1. They are hard-stopped, forever, two zones into an eight-zone game. Ball x Pit accepts this cost because its roster *is* its progression. Starfall's ships are also its factions — eight mercs, eight plans — so rotation is thematically load-bearing here in a way it isn't in most games. But the cost is real and it is Christopher's to accept or soften. Softenings on the table (Decision 6):

- **None (pure BxP).** The roster is the game. Ship select already pushes variety (each ship is a different faction's mission).
- **Affordability fix only (recommended companion to "none").** Ships are bought with ◆ (Lancer 600, up to Glasswing 1200). A new player owns only Ember Runner — so the *first* gate silently requires earning ~600◆ in Zone 1 before Zone 2 can even be attempted. That coupling must not be a trap: the second ship has to be affordable within ~2 Zone 1 clears at real payout rates (verify against actuals at build time; if a Zone 1 clear banks ~300–400◆, Lancer at 600 is two clears — acceptable; if payouts are lower, Lancer's price or a first-clear bonus absorbs the difference).
- **Mission Kindling (the escape hatch).** A Shardworks purchase: pay a large ◆ sum to kindle one ship to one zone without the clear. This *does* break the roster intent — it converts rotation into grind — which is why it's priced as a decision, not a recommendation. If it exists at all, it should be expensive enough to be the exception (suggested: 2,500◆, per ship per zone, no discounts).

### 5.5 First-clear rewards beyond kindling

Ball x Pit also pays a new ball + passives on a level's first clear. Starfall's draft pool is already complete (11 weapons / 12 accessories, all live from Zone 1), so gating pool content behind zones would *remove* things current players have. **Proposal: defer pool additions.** Ship now: a **one-time mission bonus** on each ship's first clear of a zone (suggested 150◆ — meaningful early, trivial late, and it directly funds the next ship purchase, §5.4). Per-zone draft-pool additions can be designed later as *new* content (a zone-flavored weapon per zone) without taking anything away. Marked as Decision 9.

---

## 6. The three structure options

Everything above (§1 journey, §3 tiers, §4 gates, §5 attunement) is common ground. The options differ on the one question left: **what drives the journey — and how do we roll it out?**

### Option A — THE CLOCK ROAD
*Pure time. Ball x Pit, taken literally.*

- **Driver:** elapsed time. Distance counts down at a fixed rate; gates at 4:00 and 8:00; the boss at 12:00, guaranteed, every run, every build.
- **Kills:** feed the build and nothing else. Kill budget is a pacing target for the director, never a gate.
- **Gates:** hard seal + siege trickle (§4.1), as designed.
- **Rollout:** all three playable zones convert in one build.
- **Strength:** dead simple to understand and to tune; the 12-minute rule is absolute; a run's length is known before it starts — sessions are plannable.
- **Weakness:** a weak or passive build can *turtle* to the boss under-leveled. The economy self-polices this in theory (dodging earns no shards, so the build stays weak and the boss is a wall) — but the wall arrives at minute 14, after the player has invested the whole run. The failure is late and it feels bad.

### Option B — THE KILL ROAD
*Pure kills. The corridor is cleared, not waited out.*

- **Driver:** kills. Journey progress = kills ÷ kill budget (~1,650 / 1,750 / 1,850). Gates at the budget's thirds; the boss when the budget is spent.
- **Clock:** advisory only — shown, never binding. Strong builds arrive in 9–10 minutes; weak builds grind to 14+.
- **Gates:** hard seal + siege trickle.
- **Rollout:** Zone 1 pilots; Zones 2–3 convert after the pilot proves the feel.
- **Strength:** progress is *earned* every second; killing faster literally moves you down the corridor — the strongest version of "attacking and on our way." No turtle can reach the boss.
- **Weakness — and it is disqualifying unless Christopher explicitly overrides his own rule:** "Normal takes 12 minutes" stops being a rule and becomes an average. Run length varies by build and by player, which also wobbles the §3 compression math (the tiers compress a *target*, not a guarantee) and makes gate timing float. This option asks for an exception to a fixed rule. It is presented because the feel argument is real — but it only lives if he grants the exception.

### Option C — THE CONVOY ROAD ⭐ RECOMMENDED
*The clock drives. Kill floors guard the doors.*

- **Driver:** time, exactly as Option A — gates at 4:00 / 8:00, boss at 12:00, distance counting down on schedule.
- **The guard:** each gate and the boss door also check a **kill floor** — roughly 85% of the pro-rata kill budget (≈465 kills by Gate 1, ≈935 by Gate 2, ≈1,400 by the boss door, Zone 1 numbers). A normal fighting run clears every floor *minutes* early — the floors are invisible in real play. They exist for exactly one player: the turtle. If a floor isn't met when the clock arrives, the corridor **holds** — the seal forms (or the boss door stays shut), the siege trickle runs, and the journey resumes the moment the floor is met. In practice: you cannot coast to a shard. You have to fight through, and the game can prove it.
- **Gates:** hard seal + siege trickle, as designed — with the floor, a gate fight and a floor hold can never stack into a dead end, because the trickle feeds both.
- **Rollout:** **Zone 1 pilots.** Build the journey scaffold, gates, and the Z1 mini-boss pair; Christopher plays it; then Zones 2 and 3 convert with the lessons (and their pairs) in a second pass. Attunement (§5) is independent of the pilot and can ship alongside it or right after.
- **Strength:** the 12-minute rule stays absolute (Christopher's number, unbroken), sessions stay plannable, the tiers compress cleanly — *and* the one degenerate strategy A allows is closed. Every other system's math (§2.3, §2.4, §3.1) is identical to A, because in any real run C *is* A.
- **Weakness:** two triggers again — but unlike today, they are not racing: the clock is the trigger and the floor is a guard that only fires off the racing line. The one real cost is a line of HUD honesty: when a hold happens, the journey bar must show *why* ("THE CORRIDOR HOLDS — FIGHT THROUGH") in plain words, or the hold reads as a bug.

**Ranking: C first, A second, B third.** C is A with its one hole plugged, at the price of one guard check and one HUD line. A is the fallback if the guard feels like clutter. B has the best minute-to-minute feel argument and the worst rule problem — it contradicts a decision Christopher made the same day he asked for this doc.

---

## 7. Migration — what survives, what dies, build order, risks

### 7.1 Survives (most of the game)

- **The spawn director's core.** `zone_ramp`'s curve is already shaped in fractions (smoothsteps over zone length); it re-keys from raw seconds to journey fraction with its shape intact. The Dec 27 front-load becomes Act I's arrival language verbatim.
- **Reactor carrier events** — retimed fractions (§2.2), same one-at-a-time and owed rules, same fusion payoff.
- **Progression** — shard-driven draft, costs, fusion/Ascension reactor flow, all untouched. It was already sized for this length (§2.3).
- **Heal drops** — rates untouched (§2.4).
- **All three boss kits, intros, and field-clears** — only their trigger changes.
- **The enemy rosters** — all three zones' mobs keep their jobs; the spawn *vectors* (§1.2) re-aim how they arrive.

### 7.2 Replaced

- **The arena box.** The free-roam 2000px world and the silent enemy-recycle become a scrolling corridor window. This is the biggest single build item — bigger than the mini-bosses.
- **The boss trigger.** "Kills OR time, whichever first" dies in every option.
- **The HUD timer line** → the journey bar (§1.5).
- **The unlock rule** → attunement (§5.3).

### 7.3 Risks, stated plainly

1. **Session length.** A failed run at minute 11 costs ~15 minutes, not ~9. Canon already softens death (salvage banks win or lose; the mission-insurance line exists) and this doc adds nothing worse — but there is no mid-run save, in any option, and there shouldn't be: Ball x Pit doesn't have one either. His playtests are short bursts; full attempts become sittings. That's the trade he asked for — flagged, not hidden.
2. **The mandatory gate vs. the weak build.** Answered structurally (armor-budget tuning to checkpoint-expected DPS, §4.3; the siege trickle that levels you during the fight, §4.1; kill floors that can't dead-end, §6C). Residual risk is tuning, and it's what the Zone 1 pilot is *for*.
3. **Performance.** Peak density doesn't rise (the cap is the cap), but *sustained* density does — a 12-minute run holds near-peak load three times longer than a 400s run, and Fast+ parks at the cap. The known ceiling is architectural: one `_draw()` issuing ~1,700 draw calls, a single `_process` loop, quadratic bullet×enemy collision. On Christopher's PC Zones 1–3 run fine today; the honest statement is that long dense runs plus scroll are the first thing that could change that, and a performance pass (MultiMesh for bullets/minor enemies, spatial grid for collision) is the known unlock if playtest says it's needed. The scroll itself must be built on the existing parallax/pooled-prop systems, not new per-frame allocations.
4. **The roster gate stalls the campaign.** If kindling costs are wrong, Zones 4–8 content gets built for nobody (§5.2's math is the mitigation; tester feedback is the check — there is no telemetry in an offline Godot game).
5. **Scope.** This is the largest single redesign since the progression rework: corridor scaffold + 6 mini-bosses + tiers + attunement + HUD. The pilot-first rollout (Option C) exists precisely so the whole thing is never bet on one unplayed build.

### 7.4 Build order (under the recommended Option C)

1. **Journey scaffold on Zone 1** — distance, scroll, spawn vectors, journey bar, boss trigger swap. Zone 1's numbers only.
2. **Gates + the Zone 1 pair** (Gravehauler, the Surveyor) + siege trickle + kill floors.
3. **Christopher plays it.** Structure verdict before anything else is built on it.
4. **Speed tiers** — mostly one scalar through the director once progress is fraction-driven; cheap at this point, expensive before it.
5. **Attunement** — save dict, unlock rule, star map and ship-select UI. Independent of 1–4; can land in parallel or right after.
6. **Zones 2 and 3 convert** — scaffold already proven; their mini-boss pairs (Galvanic Tug, the Dead Bus, Tidewarden, the Lightkeeper) build here.

---

## 8. Decisions for Christopher

1. **Structure:** Option C (recommended) / A / B (B needs an explicit exception to your 12-minute rule).
2. **Zones 4–8 Normal duration:** flat 12:00 everywhere (your rule, as written) — or BxP-style growth toward ~18:00 by Zone 8?
3. **Harder tiers:** two (Fast 9:00, Fast+ 7:00) or one (Fast 9:00)?
4. **Harder-tier reward:** banked-shard multiplier ×1.25 / ×1.5 (recommended) or no bonus?
5. **Kindling costs:** Ball x Pit mirror 2,2,2,3,4,4,5 = 22 (recommended) or gentler 2,2,2,2,3,3,4 = 19?
6. **One-ship softening:** none + the ship-affordability fix (recommended) — or Mission Kindling (2,500◆ escape hatch) as well?
7. **Name:** ~~Kindling (recommended) or Shardmark?~~ **DECIDED (Christopher, Dec 28, 2026): the system is called CHARTED.** A ship's first clear of a zone means that ship has CHARTED that zone ("Ember Runner has charted Zone 1"). All UI strings use CHARTED: star map shows "CHARTED 1/2" on locked zones, ship cards show which zones each ship has charted, the win screen notes a first clear as a new charting. In code the term lives in ONE centralized constants spot (working label during build), so any future rename is a one-line swap. "Kindling"/"Shardmark"/"Sunbound" are all dead.
8. **Save migration:** existing fragments grant one kindling each to your most-flown ship (recommended) or kindlings start empty?
9. **First-clear bonus:** 150◆ per ship per zone now, draft-pool additions deferred (recommended) — or design pool additions now?
10. **Confirm the attunement reading:** kindlings count only toward the *immediately next* zone (Ball x Pit's rule) — no banking toward later zones. Yes / no.
