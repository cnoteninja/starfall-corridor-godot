# STARFALL CORRIDOR — SOUL STEAL ROUNDS: ASCENSION CONCEPTS

**Status: REVIEW MATERIAL ONLY. Nothing here is in the game. Christopher picks the pairings (e.g. "build A1 and A3") and only the picks get built.**

**Where Soul Steal stands today:** Weapon #13 shipped Dec 27, 2026 with generic Fusion only — it is the **only weapon in the game with zero authored Ascensions** (verified in the EVOLUTIONS table: every other weapon has 2–3 pairs; Soul Steal has 0, and appears in 0 Triple Ascensions). This doc fixes the pair gap. Triples are a separate later decision — noted at the end, not designed here.

**The weapon, in numbers (from code, `soul_params()`):**

| | LV1 | LV2 | LV3 | IV (Overclock) |
|---|---|---|---|---|
| Bolt interval | 0.36s | 0.32s | 0.28s | 0.22s |
| Bolts per volley | 1 | 2 | 2 | 3 |
| Steal chance / hit | 4.5% | 6% | 6% | 8% |
| Hull per wisp | 1 | 1 | 2 | 2 |

- Bolts deal 0.85× player damage; LV3 raw output ≈ 11.5 DPS.
- **Hollowing:** each steal dims the enemy one step; 3 steals = **HOLLOW** — moves 25% slower, weapons cycle ~25% slower, and its death bursts exactly **3 wisps × 1 hull**. Bosses never hollow and never stack.
- **Boss rule (already in code, `soul_on_boss_hit()`):** boss steal chance is **halved** — ~0.43 hull/s at LV3 against a lone boss. Unhalved it would be ~0.86 hull/s, roughly **99 hull across a long boss fight**. That is a fountain, not a trickle, and it is why the halving exists. Every option below is judged against the halved rate.
- **The scarcity standard:** healing in this game is enemy heal drops — a Zone 1 run puts ~14 cells × 6 hull ≈ **84 hull on the field** (~60–70 realistically collected), heals cap at max hull, and there is no regen. Soul Steal is allowed to be a second, thinner stream on top of that. It is not allowed to become the river.

**Standing rules for every option below:**

1. **Hollowing must evolve, not just scale.** Bigger steal chance on the same 3-stack effect is not an Ascension. Each option changes what Hollowing *does*.
2. **The boss ceiling is ~0.43 hull/s** from all soul-proc sources combined (bolts, arcs, bugs, beams — one pool). Any option whose partner raises hit rate must name its governor.
3. **Canon:** the bolts steal *light* — life force, stolen light from the shattered sun. No blood language, no vampire language, anywhere. (The mechanical reference was another game's lifesteal ball; the fiction here is light leaving a ship.)
4. **House Ascension rules:** ascending consumes both LV3 weapons, the evolved form keeps the merged LV3 effects plus its new identity, tiers run I / II / III (Ascended I ≈ both LV3s + the identity at base strength; II deepens it; III adds the capstone). A pair with an authored Ascension can no longer generic-Fuse — picking a pair below *removes* that Fusion, which is part of the cost.

---

# THE SHORTLIST — 6 PAIRINGS

## A1 — Soul Steal + Hullborer Hive → **HOLLOW HIVE**

**One blunt line:** The bugs stop chewing armor. They drink the light out of a ship until it's hollow, then they carry the light home.

**What it becomes:** Hullborer bugs latch as they do today, but each bug is a drain, not a bite. A latched bug rolls steals against its host on its chew ticks and stacks Hollowing far faster than bolts ever could — the host visibly dims under its own swarm. When the host goes HOLLOW, the bugs finish the job differently: on the hollow host's death, the latched bugs detach carrying light — each bug that was latched becomes a wisp in flight (on top of the normal 3-wisp hollow burst, capped — see guardrail). Bugs that outlive a *non-hollow* host spread to a new ship as today, but now they **carry one dimming stack with them** — the new host starts at 1 stack. Hollowing stops being something that happens to a ship and becomes something that *spreads through the fleet, one carrier at a time*.

- **Tier I:** Merged LV3s. Bugs drain (steal chance per chew tick, see guardrail), hosts hollow at 3 stacks, bugs spread carrying 1 stack.
- **Tier II:** +2 bugs per volley, faster chew. A hollow host's death releases its latched bugs as wisps (1 hull each, max +3 per host).
- **Tier III:** **The brood remembers.** Bugs prefer already-dimmed targets — they path to the enemy with the most stacks in range. A ship that goes hollow with 4+ bugs latched bursts immediately into its full wisp value (the swarm strips it bare on the spot).

**Steal economy:** Hull income shifts from per-hit luck to per-kill payout — bounded by how fast hosts actually die, which is the healthiest shape a heal source can have in this game. The bolt stream keeps its base values underneath.

**Boss math:** Bugs already hunt boss parts in this roster's language. Here, boss-latched bugs roll steals at the **halved** boss chance and draw from the same combined pool as the bolts — total boss income stays ≈ **0.43 hull/s, ~49 hull across a ~115s fight**. No stacks, no hollowing, no exceptions.

**Guardrail:** Bug chew ticks are high-frequency, so bug steals use a **per-host steal cooldown** (a host can only be stolen from by its swarm once per 0.4s, no matter how many bugs ride it). Without this, six bugs on one elite is a slot machine. With it, the swarm's value is *stacks*, not hull spam — the hull still mostly arrives when things die.

---

## A2 — Soul Steal + Black Hole → **SUN EATER**

**One blunt line:** The hole doesn't just crush ships. It eats their light — and the only light that ever gets out is yours.

**What it becomes:** The Crush Core keeps its pull and crush. Now, every enemy *held in the core* is drained: while a ship is trapped in the pull, it takes steal ticks and dims fast — a packed crowd goes hollow together. And Hollowing evolves into the hole's kill rule: **a HOLLOW enemy held in the core collapses early** — the crush finishes it ahead of schedule and its 3 wisps are flung out of the hole toward you (the visual sells itself: light escaping a black hole, aimed at your ship). Ships that die in the core *without* going hollow give no wisps — the hole keeps that light. The player learns the rhythm: pack them, drain them, *then* let it crush.

- **Tier I:** Merged LV3s. Core-held enemies take drain ticks (steal roll + 1 stack per successful tick, per-enemy cooldown — see guardrail). Hollow-in-core collapses at the normal crush pace but releases its wisps.
- **Tier II:** Wider pull, hotter crush (merged-form scaling). Hollow enemies in the core collapse at **half** the normal time-to-crush.
- **Tier III:** **Nothing wasted.** When a hollow enemy collapses in the core, it knocks one stack off every other enemy held with it — one collapse starts the next. A full pack can chain-hollow off a single drained ship.

**Steal economy:** This is the crowd ascension. Its hull income is real but *earned in the open*: it only pays on enemies you caught, held, and drained — and it pays nothing on anything that dies outside the hole. Trash phases feed you; empty space doesn't.

**Boss math:** The boss is never pulled (existing rule) and never enters the drain. Boss income is the bolt stream alone, halved: ≈ **0.43 hull/s, ~49 hull per long fight** — this form is deliberately *not* a boss tool. During boss fights it earns only off the adds the boss brings with it, at the normal add rate. That trade is the identity: best trash sustain in the shortlist, nothing extra when the big ship is alone.

**Guardrail:** Drain ticks roll at a reduced chance with a **per-enemy 0.5s steal cooldown** inside the core — a 20-ship pack must not become 20 simultaneous slot machines. Expected core income is bounded by pack size × tick rate × the cooldown, and the collapse rule means drained ships die and stop paying. The fountain shuts itself off.

---

## A3 — Soul Steal + Chain Lightning → **TITHE STORM**

**One blunt line:** Every ship pays its light. The bolt collects, the arcs collect from its friends.

**What it becomes:** Soul bolts arc. When a soul bolt hits, it jumps to +2 nearby enemies the way Chain Lightning does — and the arcs are collection agents: each arc hit can steal (reduced chance) and applies dimming. Hollowing evolves into **contagion**: when an enemy goes HOLLOW, it immediately arcs **one dimming stack to the nearest non-hollow enemy** — the light leaving one ship knocks the light loose in the next. In a packed formation, hollowing walks through the group ship by ship while you watch.

- **Tier I:** Merged LV3s. Bolts arc +2. Arc hits steal at half the bolt chance and apply stacks. Hollow contagion: 1 stack to nearest neighbor on hollow.
- **Tier II:** Arcs jump +3, arc steal chance rises (still below bolt chance). Contagion range up.
- **Tier III:** **The tithe comes due.** A hollow enemy that dies arcs its death-stacks: 1 stack to *two* nearest enemies. Chains of hollow become self-sustaining in dense packs — your job shifts from draining ships to *starting* drains.

**Steal economy:** The most reliable crowd income in the shortlist, because arcs find targets the bolts never aimed at. Wisp volume is still gated by the 80-wisp field cap and by heals capping at max hull — overflow light is wasted light, which is the game's built-in governor working as intended.

**Boss math:** A lone boss has nothing to arc to. Primary bolts only, halved: ≈ **0.43 hull/s, ~49 hull per long fight**. Contagion never touches the boss (bosses can't hold stacks). In boss fights with adds, arcs off the adds pay at add rates — same as A2.

**Guardrail:** Arc steals at **half chance** and arc hits never roll twice on the same enemy from one bolt. The contagion moves *stacks*, not hull — hull still only arrives via steals and hollow deaths, so the chain can set up a harvest but can't counterfeit one.

---

## A4 — Soul Steal + Ion Cannon → **LIGHT SIPHON**

**One blunt line:** A beam that pours a ship's light out of it and into you.

**What it becomes:** The ion beam *is* the drain. While the beam holds on a target, the target dims continuously — roughly a second and a half of contact takes a ship to HOLLOW. And Hollowing evolves into a choice the other options don't offer: **a HOLLOW target under the beam keeps paying** — the beam draws wisps out of it steadily instead of just killing it. Do you burn the hollow ship down for damage, or hold the beam on it and drink? Greed vs. speed, decided second by second, in the middle of a fight. The beam keeps its merged LV4 width and damage — but a hollow target under drain takes reduced beam damage (the light's already leaving; there's less ship to burn). The weapon argues with itself, on purpose.

- **Tier I:** Merged LV3s (beam at LV4 profile). Beam contact drains: stacks accrue over ~1.5s of held contact; hollow targets under the beam shed wisps on a governed tick.
- **Tier II:** Faster drain (~1.1s to hollow). Beam holds its target preference — it *wants* to stay on the dimmest ship in its line.
- **Tier III:** **Forked siphon.** The beam splits to a second target in range at half drain rate. Two ships dimming, one choice doubled.

**Steal economy:** The strongest single-target sustain in the shortlist and the most dangerous — see the math. This is the option for a player who wants Soul Steal to be their *main* weapon, not a side stream.

**Boss math — the honest problem:** a beam ticks constantly. Ungoverned, at an effective 10 rolls/s × 6% × 2 hull, the beam alone would pay **~1.2 hull/s — ~138 hull across a long boss fight**, worse than the unhalved bolt fountain that was already rejected. **The governor is not optional:** beam drain rolls are capped per target (max 1 steal roll per 0.25s per target), and against the boss the drain runs at the halved rate under the shared boss pool — total boss income lands at ≈ **0.43 hull/s, ~49 hull per fight**, identical to every other option here. On trash, the per-target cap still allows ~0.5–0.8 hull/s against a held target — strong, but it costs you your aim and your positioning to keep it.

**Guardrail:** The per-target steal-roll cap (0.25s) is the whole ballgame for this option. It converts the beam from a slot machine into a siphon with a fixed flow rate. If playtesting shows the flow still runs hot, the dial is the cap interval, not the fantasy.

---

## A5 — Soul Steal + Plasma Saw → **WISP BLADES**

**One blunt line:** Soul Steal was safe — it hunted from across the screen. The blades make you come and take the light yourself.

**What it becomes:** The orbiting saw blades steal on the cut. Every blade pass over an enemy can steal and dim, and dashing — which already spins the blades faster and harder — spins the drain faster too. Hollowing evolves into **harvesting**: a blade hit on a HOLLOW enemy knocks **one of its death wisps loose early** (up to its 3), and the wisp flies home immediately. You don't have to kill the hollow ship to get paid — you carve the light out of it and leave it flying dark and empty. A ship harvested of all 3 wisps is **SPENT**: it gives nothing when it dies. The skill is knowing when to harvest and when to kill.

- **Tier I:** Merged LV3s. Blade passes steal at base chance (per-enemy cooldown — see guardrail) and apply stacks. Harvesting live: hollow + blade hit = 1 wisp loose.
- **Tier II:** +1 blade, wider orbit. Harvested wisps are worth the LV3 value (2 hull) — the blades take bigger pieces.
- **Tier III:** **The halo provides.** Dashing through a hollow enemy harvests *all* its remaining wisps at once and refunds a sliver of dash — the dive-harvest becomes the build's core move.

**Steal economy:** Income is gated by *proximity and nerve*, the only option here that pays you for being in danger. Per-second income at full contact is comparable to A4's governed beam, but it can never be collected from a safe distance — the moment you retreat, the income stops.

**Boss math:** Blades only touch the boss when you're orbiting inside his silhouette — intermittent by nature. At full contact, governed blade steals (halved boss chance, shared pool) plus the bolt stream are capped at ≈ **0.43 hull/s combined, ~49 hull per long fight**. Realistically you will not hold full contact on a boss for two minutes, so the practical number is lower. This is the one option whose boss sustain is self-limiting through risk.

**Guardrail:** Blades tick contact constantly, so blade steals use a **per-enemy 0.3s steal cooldown** — a ship can only be cut for light three times a second no matter how many blades cross it. Harvesting is self-limiting by design: a hollow ship only ever holds 3 wisps, and SPENT ships pay nothing — you cannot farm one ship forever.

---

## A6 — Soul Steal + Sub-Zero → **COLD LIGHT**

**One blunt line:** Freeze a ship and its light can't run. Shatter it hollow and all the light comes out at once.

**What it becomes:** Sub-Zero shards chill and steal together — every shard hit rolls the steal and applies dimming alongside the chill. Frozen enemies are the perfect victims: they sit still, they can't kill the wisp clock by dying fast or fleeing, and the bolts keep finding them. Hollowing evolves through the freeze: a ship that is **frozen while HOLLOW is BRITTLE** — and brittle is a promise. When a brittle ship shatters, it doesn't trickle its 3 wisps out over a death — it gives up **all of its light in one burst**: the full wisp value at once, and the shatter itself hits harder for every stack the ship was carrying. Dim them, freeze them, break them open.

- **Tier I:** Merged LV3s. Shards steal and stack on hit. Frozen + hollow = brittle; brittle shatter pays the full 3-wisp burst immediately and adds stack-scaled shatter damage.
- **Tier II:** +2 shards, longer freezes (merged-form scaling). Stacks accrue faster on already-chilled targets — cold ships dim quicker.
- **Tier III:** **The cold spreads the dark.** A brittle shatter throws a frost nova that chills nearby ships *and knocks one dimming stack into each of them* — one good shatter starts the next three.

**Steal economy:** The burst is the point and the risk: income arrives in lumps at shatter moments rather than as a stream. Total light per ship is unchanged (a hollow ship is worth 3 wisps whether they trickle or burst) — this option changes *when* you get paid, not *how much exists*. That makes it the easiest economy in the shortlist to keep honest.

**Boss math:** Bosses resist freeze and only stop briefly (existing rule), so brittle never applies to the boss. Shards and bolts both roll at the halved boss rate under the shared pool: ≈ **0.43 hull/s, ~49 hull per long fight**. The boss fight this enables is about the adds freezing mid-screen while you work — control, not sustain.

**Guardrail:** No new light is created — the brittle burst is the same 3 wisps a hollow death already pays, delivered early and together. The only true addition is Tier III's stack-knock, which moves stacks (setup), not hull (payout). If any option here is safe to ship first and tune later, it's this one.

---

# CUT — THE OTHER SIX, AND WHY

- **Nova Blaster (railgun):** The steal is a per-hit lottery and the orb fires a handful of times a minute — a 6% chance on rare hits feels like nothing, and "fixing" it with guaranteed steals per orb turns every orb into a heal button, the hardest possible hit against the scarcity standard. The big-orb fantasy is also already owned by Homing Sun and Cluster Sun.
- **Seeker Missiles:** Steals smeared across a dozen homing hits all over the screen read as noise — you'd heal without ever seeing why. The swarm identity is already covered (Locust Escort, Homing Sun), and per-missile steal math spikes unpredictably with target count.
- **Tesla Shield:** The worst economy risk in the roster — a passive bubble that steals from everything near you pays you for *standing still*, and Tesla is already the most-paired weapon in the game (3 pairs, 4 triples). Nothing about the pairing creates a decision.
- **Flak Cannon:** Chain Lightning does multi-target stealing with control and identity (A3); flak's clusters would make the same idea spikier and unreadable — heals arriving in random lumps from shells you didn't aim.
- **Singularity Mines:** No shared verb. Mines wait; Soul Steal hunts. The pair would be two weapons stapled together, each ignoring the other — the definition of a Fusion, not an Ascension.
- **Acid Bomb:** Corrosion is about armor and melt, not light. No mechanical handshake with stealing or dimming, and the cloud's slow ticks would need the same governor machinery as A4/A5 with none of their fantasy payoff.

---

# RANKING AND RECOMMENDATION

**How many to pick: 3.** The roster convention is 2–3 authored pairs per weapon — the floor is 2 (Seeker, Black Hole, Sub-Zero, Acid Bomb), the top end is 3 (Ion, Tesla, Chain, Flak, Saw, Singmines, Hullborer, Nova Blaster). Soul Steal is a headline weapon — Christopher designed and named it himself — and it currently sits at 0. Picking **3** puts it level with the roster's best-supported weapons and gives it a real build space: one single-target form, one crowd form, one flex form. Picking 2 is respectable; picking 1 leaves it the poorest-supported weapon in the game. (Remember the cost: each picked pair leaves the generic Fusion pool.)

**The ranking:**

1. **A1 — HOLLOW HIVE (Hullborer Hive).** The mechanical soulmate. Hullborer is the only other weapon in the game built around *attaching to one enemy over time* — it and Soul Steal were always doing the same job in different clothes. Hollowing becomes the main loop instead of a side effect, the income is bounded by kill rate (the safest shape there is), and "the swarm carries the dimming to the next ship" is a true evolution of the effect, not a bigger number. Build this one first.
2. **A2 — SUN EATER (Black Hole).** The spectacle pick and the clearest trade in the set: the best trash sustain on offer, deliberately worth nothing extra against a lone boss. The image of wisps escaping a black hole toward your ship is the strongest single visual in this doc, and the pack-drain-collapse rhythm gives Soul Steal a play pattern nothing else in the game has.
3. **A3 — TITHE STORM (Chain Lightning).** The reliable crowd form. Contagious hollowing is the cleanest evolution of the effect on paper — simple to read, simple to tune, and it rewards exactly the packed formations Zones 2 and 3 now throw at the player. Less flashy than A2, more dependable.
4. **A6 — COLD LIGHT (Sub-Zero).** The safest economy in the shortlist (it moves payment timing, not payment amount) and a genuine control build. It ranks fourth only because its fantasy is quieter — it's the pick if the third slot should be the *tuning-proof* one.
5. **A4 — LIGHT SIPHON (Ion Cannon).** The best fantasy per word — drinking a ship dry through your beam, choosing greed over damage — and the worst governor burden in the set. It works only if the per-target cap is treated as sacred. Worth building, but build it knowing it's the one that will need playtest tuning.
6. **A5 — WISP BLADES (Plasma Saw).** The risk/reward pick: the only form that pays for proximity and nerve, with the elegant harvest/SPENT mechanic. It ranks last because it asks the most new tuning (blade contact rates, harvest pacing, dash refund) for the narrowest audience — a saw player already committed to close range.

**Recommended set: A1 + A2 + A3** — drain-over-time, crowd-collapse, and contagion. Three different play patterns, three different evolutions of Hollowing, and not one of them touches the boss ceiling. If a fourth is ever wanted, A6 is the add.

**Not designed here, flagged for later:** Soul Steal also appears in **zero Triple Ascensions** (every other weapon appears in at least one). A triple is a bigger commitment than a pair and deserves its own pass once the pairs are picked — the winning pairs will say a lot about what the triple should be.

---

*All numbers above are design targets derived from the shipped code (`soul_params()`, `soul_on_hit()`, `soul_on_boss_hit()`, heal-drop constants) and are subject to the usual sim-and-playtest verification before anything is called final. No code was changed for this document.*
