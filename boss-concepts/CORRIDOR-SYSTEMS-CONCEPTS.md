# STARFALL CORRIDOR — CORRIDOR SYSTEMS CONCEPTS

**Status: REVIEW MATERIAL ONLY. Nothing here is in the game. This doc extends CORRIDOR-STRUCTURE-CONCEPTS.md (the structure doc) and covers the five system questions Christopher left open in his Dec 28, 2026 decisions round. Only the picks get built.**

**Already settled — not re-opened anywhere in this doc:** Structure C "The Convoy Road"; Zones 4–8 durations grow BxP-style toward ~18:00 by Zone 8; harder tiers named **Turbo** (9:00) and **Light Speed** (7:00); harder tiers pay more (banked-shard multiplier); attunement costs mirror Ball x Pit 2,2,2,3,4,4,5 = 22; first-clear bonus 150◆ with draft-pool additions deferred; attunements count only toward the immediately next zone; when the new system ships, progression starts **fresh** (no save migration).

**The five items here:** (1) ship unlock pacing, (2) ship leveling, (3) failed-runs-pay-nothing, (4) Shardworks improvement, (5) the attunement name. "Kindling" is out (Christopher: "Not a fan of the name") — §6 is a fresh shortlist.

---

## 0. Ball x Pit — the facts this doc rests on

Researched Dec 28, 2026. Sources cited inline and listed in the Appendix.

### 0.1 How Ball x Pit unlocks characters

- You start with **exactly one character** (The Warrior / Knight). Everyone else is locked.
- Each locked character has a **house**. The house's **blueprint drops inside one specific level** — bosses drop blueprints; regular enemies very rarely do. Each level holds a fixed set of blueprints, and the level-select screen tells you how many remain undiscovered in that level. Blueprint order is effectively fixed: a character's blueprint lives in a specific biome, so the roster opens in campaign order. *(thegamer.com, screenrant.com, gamerant.com)*
- Picking up the blueprint is not the unlock. Back in town you **build the house**: it costs resources (trivial early — 5 Wood, 20 Wheat + 5 Food, 10 Stone; steep late — the Mansion costs 500 Gold + 30 Wood + 10 Stone), and construction finishes by having your workers bounce into it during harvest mode, some houses needing many bounces. When the house stands, the character joins the roster. *(dexerto.com, playerecho.com, thegamer.com)*
- There is **no shop where characters are bought with a grind currency**. The gate is: clear/reach the right level → get the drop → pay a (mostly modest) build cost → character. The first new characters are available after clearing the *first* biome (three houses' blueprints are tied to Bone x Yard clears) — i.e., **a new character is realistically unlockable after your first successful level**, and several more queue up right behind it.

**The takeaway for Starfall:** Ball x Pit never makes you save up for a character across many runs. Characters arrive as *drops plus a small build fee*, gated by which level you've reached — not by a wallet. That is the design Christopher half-remembered, and §2 prices Starfall against it.

### 0.2 How Ball x Pit levels characters

- **1 kill = 1 XP**, credited permanently to the character who made the kill, banked between runs. All characters share **one XP scale** (same costs for everyone). *(teemo.dev, playerecho.com)*
- The mid-run XP gems are a **separate track** — they level you up inside the run for draft picks and reset at run end. (Starfall's upgrade bar already mirrors this track; it is not what this section is about.)
- **The cost curve** (cumulative kills to reach the level):

| Level | 2 | 3 | 4 | 5 | 6 | 7 | 8 | 9 | 10 | 12 | 15 |
|---|---|---|---|---|---|---|---|---|---|---|---|
| Total kills | 400 | 857 | 1,472 | 2,344 | 3,574 | 5,262 | 7,507 | 10,409 | 14,069 | 24,062 | 47,232 |

Past 10, only stats remain and each level costs roughly a fifth more (×~1.2) than the last.
- **Every level grants permanent points to 2–3 of six statistics, rolled randomly** — not fixed per character or per level; two players' same character at the same level will differ. The six stats: Endurance (health), Strength (base damage), Leadership (baby balls), Speed (movement + ball speed), Dexterity (crit chance + fire rate), Intelligence (area / status / passive power). A stat's effect = points × a rank multiplier.
- **Milestones on top of the stats:** a **harvest upgrade** (pick 1 of 2 from a character-dependent pool) at levels **3, 6, 10** — these are town/harvest powers, not combat powers. A **house ability** — a passive that benefits the whole base/roster — **unlocks at level 4 and improves at 7 and 9**. Example: The Embedded's house gives nearby houses +20% XP at 4, +25% at 7, +30% at 9.
- A character's **first clear of a level also grants bonus XP**, tracked separately per speed tier.
- Design commentary in the sources is blunt about the shape: a character is worth raising to 4 (house ability) and to 9–10 (the rest of the milestones); after that, someone else is a better use of your kills. **Leveling itself pushes roster rotation**, same as gears do.

### 0.3 What Ball x Pit does when you die — the fact-check

Christopher's recollection was: *"If you don't complete a run you don't get anything. Ball x Pit I believe did the same."*

**That is not what Ball x Pit does.** The sources are explicit:

> "Gold, wheat, wood and stone dropped by enemies are yours whether you win or not, **and so is the experience. Only the clear is lost**: the gear, the first-clear unlocks and the trophy point." — teemo.dev, *Progression and gears*

Ball x Pit is deliberately generous on death: everything you picked up and every kill's XP stays; you lose only the *clear* and what hangs off it. §4 designs Christopher's harsher rule anyway — his call governs his game — but it is designed as **Starfall's own rule, stricter than the model**, not as an imitation of Ball x Pit. Nobody should approve §4 believing it's "what BxP does."

---

## 1. The Starfall economy as it actually is (code audit)

Everything in §2–§5 prices against these numbers, so they are stated first, from the current build (HEAD `967e871`).

### 1.1 How ◆ banking works today

On run end — **win or lose** — `save_best()` banks:

```
banked ◆ = ( run_kills + collected_shards ÷ 2 + (250 if win) ) × ship_salvage_mult
           + auto-convert ◆ + graze ◆ (+ daily contract bonus on a win)
```

- Every kill also adds directly to the shard counter (1 per kill, 8 per "big" enemy), on top of collected pickups — so the `collected_shards` term in a full clear is at least the kill count.
- `ship_salvage_mult` is 1.0 for most ships; Jackal runs 1.35 (her perk); the Scavenger crew node multiplies a further ×1.15.
- The in-run upgrade bar spends *progress*, not the bank — collecting shards fills the bar **and** banks. There is no either/or.

### 1.2 What one clear actually banks

Derived from the formula above and the structure doc's measured pacing data (Zone 1 today: 920 kills, ~13 choices, ~482 shards of bar progress consumed; corridor Zone 1: ~1,650 kills). Ranges, Ember Runner (mult 1.0), no daily contract:

| Run | Kills | Banked ◆ (approx.) |
|---|---|---|
| Zone 1 clear, today's length (400s) | ~920 | **~1,650–1,900** |
| Zone 1 clear, corridor length (12:00) | ~1,650 | **~2,800–3,300** |
| Zone 1 death at the boss, today's rules | ~900 | ~1,400–1,600 (no win bonus) |
| Zone 1 death at the boss, §4's new rule | ~900 | **0** |

**Correction to the structure doc, on the record:** §5.4 of CORRIDOR-STRUCTURE-CONCEPTS guessed a Zone 1 clear banks "~300–400◆" and worried Lancer (600◆) might take two clears. That guess was wrong — it did not account for the 1◆-per-kill term in the banking formula. At real rates, **one clear at today's length already buys any single ship in the game, and one corridor-length clear buys the two cheapest ships plus change.** The affordability trap the structure doc warned about does not exist. The real problem is the opposite one, and §2 is about that.

### 1.3 Current prices, for reference

Ships: Lancer 600 · Jackal 700 · Bastion 800 · Wraith 900 · Carrier 1,000 · Pyre 1,100 · Glasswing 1,200 — **roster total 6,300◆.**
Shardworks: 15 nodes, 240–900 each — **shop total 8,490◆.** Everything purchasable in the game today: **14,790◆**, against a 22-clear attunement campaign whose clears alone pay roughly **60,000–70,000◆** at corridor rates (before Turbo/Light Speed multipliers and before any repeat farming). The current economy's sinks are sized for the old 7-minute game. The corridor game floods them.

---

## 2. Item 1 — Ship unlock pacing

**Christopher's rule:** *"Ships need to be unlockable after one run."*

### 2.1 What the rule has to mean in numbers

After **one successful Zone 1 clear** (the first clear of the campaign, Ember Runner, Normal), the player must be able to unlock **a new ship** — not save toward one. With the settled 150◆ first-clear bonus added, one corridor-length Zone 1 clear banks roughly **2,950–3,450◆**. Any option below is judged against that wallet.

### 2.2 Option A — Reprice to the corridor economy ⭐ RECOMMENDED

Keep the system exactly as it is (ships bought with ◆ at ship select) and reprice so the ladder matches corridor income:

| Ship | Now | Proposed | Cumulative ◆ | Affordable after |
|---|---|---|---|---|
| Lancer | 600 | **1,400** | 1,400 | Clear #1 (~40–45% of it) |
| Jackal | 700 | **1,800** | 3,200 | Clear #2 |
| Bastion | 800 | **2,400** | 5,600 | Clear #2–3 |
| Wraith | 900 | **3,200** | 8,800 | Clear #3–4 |
| Carrier | 1,000 | **4,200** | 13,000 | Clear #4–5 |
| Pyre | 1,100 | **5,400** | 18,400 | Clear #6 |
| Glasswing | 1,200 | **7,000** | 25,400 | Clear #8–9 |

- **His rule, satisfied exactly:** clear #1 banks ~3,000◆+ → Lancer (1,400) is bought on the spot, with ~1,600◆ still in hand toward Jackal or the Shardworks. Ship #2 costs one run. Not two, not "most of one."
- Ships #3 and #4 land across clears #2–4; the full roster completes around clear #8–9 *if every ◆ goes to ships* — comfortably inside the 22-clear attunement campaign, so attunement (which needs 2 kindled ships on Zone 1 before Zone 2 even opens) is never blocked waiting on a wallet: by the time a player has 2 clears they own 3 ships.
- Shardworks spending competes honestly: a player who funds nodes first delays ships by a clear or two. That's a real choice, not a trap — both tracks are visible and both are priced in the same currency.
- **Cost of this option:** prices are the whole change. No new systems, no new UI. The numbers above assume Ember income; Jackal's 1.35× and the Turbo (×1.25) / Light Speed (×1.5) multipliers only accelerate the ladder.

### 2.3 Option B — Ship Contracts (the Ball x Pit blueprint analog)

The BxP-faithful route: ships are not primarily bought — they're **dropped**.

- Each zone's **Gate 2 mini-boss drops a named Ship Contract** (fixed order, zone-tied, exactly like blueprints living in specific biomes). Gate 1 of the *next* zone drops the next one, and so on — one contract per zone clear-path, order fixed so the roster opens in campaign order.
- A contract is signed at the Shardworks (one menu line — this is the town's "build the house" step, compressed into a click) for a **modest signing fee** (~15% of Option A's price), and the ship joins the roster.
- Ships can still be bought outright at Option A prices without the contract — the contract is the fast lane, cash is the grind lane.
- **His rule, satisfied literally:** your first Zone 1 clear kills both gates → you walk out holding the Surveyor's dropped contract → one signing fee (~210◆ against a ~3,000◆ bank) → **new ship after one run**, earned by the run, not by saving.
- **Costs of this option:** a drop table, a contract inventory in the save, Shardworks signing UI, and a decision about what a duplicate contract (re-clearing a zone whose contract you already signed) pays — suggested: it converts to ◆ at the signing fee's value, so repeat clears aren't dead drops. More build than Option A; more *game* than Option A, too — the unlock becomes an event with a name on it, not a shopping trip.

### 2.4 Option C — Keep today's prices

At 600–1,200◆ against ~3,000◆ per clear, the rule is satisfied trivially — clear #1 buys Lancer *and* Jackal. Stated for completeness, **not recommended**: the roster is fully bought by clear #4–5, ship select stops being a campaign decision, and the ◆ flood (§1.3) gets worse — the entire meta-shop is exhausted inside the first third of the attunement campaign. Attunement would carry rotation alone, with the economy contributing nothing.

### 2.5 Recommendation

**Option A.** It satisfies the rule with the least new machinery, keeps one currency and one shop, and re-sizes the ladder to the game Starfall actually is now. Option B is the better *fiction* and the closer BxP imitation — if Christopher wants unlocks to feel like events rather than purchases, B is the pick and A becomes its cash lane. A and B also combine cleanly (B's contracts at A's prices as the buyout), but the doc does not recommend building both lanes on day one: pick the primary, ship it, add the other later if the first feels thin.

One interaction to state whichever option wins: **the 150◆ first-clear bonus is already counted** in the §2.1 wallet. It is a small part of a ~3,000◆ clear — it matters to a *death-shortened* economy (§4) not at all, and to ship #2's price only at the margins. Its real job stays what the structure doc said: it makes a first clear *feel* paid.

---

## 3. Item 2 — Ship leveling

**Christopher's rule:** *"Ships can now level up — use Ball x Pit again for that system."*

### 3.1 The Ball x Pit system, translated term by term

| Ball x Pit | Starfall |
|---|---|
| Character | Ship (the merc) |
| 1 kill = 1 XP, to the killer, permanent | **1 kill = 1 XP, to the ship flown, permanent** |
| One shared XP scale for all characters | **One shared scale for all 8 ships** (BxP's exact curve, §0.2) |
| Every level: +points to 2–3 of 6 stats, rolled | Every level: **+2 stat steps from a 6-stat pool, rolled** (§3.2) |
| House ability at 4 / 7 / 9 | **Perk sharpening at 4 / 7 / 9** (§3.3) |
| Harvest upgrade choice at 3 / 6 / 10 | **Nothing** — Starfall has no town/harvest layer; the Shardworks is the town (§5) and it is bought, not leveled. The 3/6/10 milestones are not imported. |
| First-clear XP bonus per tier | First clear of a zone by a ship pays its kills as usual; no separate bonus (the 150◆ is the first-clear reward — don't pay the same event twice in two currencies) |
| Levels are per-character and permanent | **Levels are per-ship and permanent**, stored in the save beside the ship records |

### 3.2 What a level grants — the stat pool

Each level-up rolls **2 distinct stats** from this pool and applies one step of each. Steps are small on purpose; caps are hard:

| Stat | Per step | Cap (all levels combined) | Reads as |
|---|---|---|---|
| Damage | +1.5% main damage | +15% | hits harder |
| Hull | +4 max hull | +40 | takes one more hit |
| Speed | +1.5% move speed | +12% | flies quicker |
| Crit | +0.8% crit chance | +6% | crits more |
| Fire rate | +1.5% | +12% | shoots faster |
| Magnet | +5 pickup radius | +50 | greedier scoop |

- **The roll is shown, always.** Ship select displays each ship's level and its cumulative line ("LV 6 — +7.5% DMG · +12 HULL · +3% SPD · +1.6% CRIT"). A system the player can't see is a system that doesn't exist; BxP hides its rolls in a stats screen and Starfall should not copy that part.
- Rolls are seeded per ship per level at level-up time and stored — no save-scumming a re-roll, no two saves diverging on reload.

### 3.3 Perk sharpening — the milestone that does something visible

At levels **4, 7, and 9**, the ship's faction perk sharpens one tier. This is the house-ability slot: the reward a player can *feel*, on a schedule they can aim at. Examples (each ship's three tiers designed at build time; the pattern is what matters here):

- **Lancer** (crit/speed ship): crit +10% → +13% → +16% → +20%
- **Jackal** (salvage ship): shard payout +35% → +42% → +50% → +60%
- **Bastion** (tank): Dawnlight heal-on-kill +0.25 → +0.32 → +0.40 → +0.50 hull

Sharpening numbers are bounded by the same discipline as §3.2's caps: a fully sharpened perk is a better version of the perk, never a second perk.

### 3.4 The curve, fitted to Starfall's actual kill counts

BxP's curve against corridor kill rates (Zone 1 clear ≈ 1,650 kills; later zones more):

- **One Zone 1 clear ≈ level 4** (1,472 kills) — a ship earns its first perk sharpening on its first clear. Same one-run payoff rhythm as §2.
- A ship flown for ~3 clears sits at **level 5–6**. A ship flown for the whole 22-clear campaign (36,000+ kills) reaches **~level 13–14**.
- **Cap: level 15** (47,232 kills, BxP's last documented milestone). Past it, XP stops accumulating. The cap exists so the power model in §3.5 has a ceiling that tuning can trust.

### 3.5 Power creep — modeled honestly

Worst realistic case, a level-15 ship flown by a player who got lucky rolls: damage and fire rate both near cap → **~+29% effective DPS**, +40 hull, +12% speed versus level 1. Average level-15: roughly **+15–20% DPS**, +20 hull. Level 10 (a campaign main): **~+12–18% DPS**.

Why this doesn't break the game:

1. **Bosses run on the armor-DPS budget** — past the budget, extra DPS is throttled by design; the 57.9s infinite-DPS TTK floor from the fusion checks is a *cap on what power can buy against a boss*, and levels feed into the same capped pipe as fusions do. Levels make the trash fight faster and the road safer; they do not melt shard bosses.
2. **Gates are tuned to the level band that will actually fly them.** Attunement forces rotation, and rotation means gate fights are usually flown by *low-level* ships (a ship's first or second clear of that zone). Mini-boss budgets (§4.3 of the structure doc) are set against checkpoint-expected builds — the leveling design rule that keeps this honest is: **all content is tuned assuming level 1; levels are gravy, never a requirement.** A gate that needs a level-8 ship is a bug, not a goal.
3. **The heal economy is untouched** — no level stat pays hull per kill or raises drop rates (Bastion's sharpening is his authored perk, capped at +0.50, and it predates leveling).

The honest cost, stated: a level-15 main ship re-clearing Zone 1 for attunement support will feel *strong* — roughly a difficulty tier easier than a fresh ship on the same content. That is the BxP shape too (its high-level characters farm early layers), and rotation means the campaign still forces fresh ships into every new zone's first clears. Accepted, not hidden.

### 3.6 Leveling × attunement × death

- **Levels never substitute for a clear.** A level-15 ship's first clear of a zone counts exactly one attunement — the same as a level-1 ship's. (BxP: a gear is a gear, any tier, any level.)
- **Levels never gate content.** No zone, gate, or price checks a ship's level.
- **Death:** under §4's rule, **XP earned in a failed run is lost with everything else** — the run's kills never reach the ship. This is the single largest divergence from Ball x Pit in the whole design (BxP banks XP on death; §0.3) and it is flagged again in §4.3 as the consequence Christopher is most likely to feel. A pressure valve for exactly this is Decision D3.

---

## 4. Item 3 — Failed runs pay nothing

**Christopher's rule:** *"If you don't complete a run you don't get anything from what you earned during the run."*

**The fact-check (from §0.3): Ball x Pit does the opposite.** It keeps your resources and XP on death and takes only the clear. This section designs Christopher's rule as Starfall's own — stricter than the model — with its consequences on the table.

### 4.1 The rule, defined exactly

A **run** = one zone attempt, launch to boss kill or death. (In a CONTINUE chain, each zone is its own run: banking locks per zone cleared, and dying in Zone 2 of a chain keeps Zone 1's locked bank — Zone 1 *was* completed. This matches the existing per-segment delta banking in `save_best()`.)

**On death, the run pays nothing.** Specifically:

| Lost on death | Never lost, ever |
|---|---|
| All ◆ the run would have banked (kills + shards/2 + multipliers) | ◆ already banked from previous clears |
| All XP the ship earned that run (§3.6) | Ship levels already banked |
| The 150◆ first-clear bonus (no clear happened) | Ships already purchased |
| Attunement / fragment (no clear happened) | Attunements and fragments already earned |
| Daily contract bonus | Shardworks nodes owned and loadout |
| The run's records chase (best score/kills stay as they are — records are history, not earnings)* | Endings unlocked, settings |

\* One carve-out recommended: **records** (best score / best kills) are not earnings — they're a log of what happened. Keeping them costs the rule nothing and a death at 1,600 kills still happened. If Christopher wants the rule absolute, records freeze too — it's a one-line difference, noted here rather than decided silently.

**What does NOT change:** everything *inside* the run works exactly as now. Shards collected during the run still fill the upgrade bar and buy draft choices in that run; heal cells drop; the siege trickle at a gate still feeds a stuck player's build. The rule is about what crosses the run's border into the save. A failed run is a full experience — it just pays like it never happened.

### 4.2 What this replaces

Today's canon is the opposite and says so in the code: `salvage` is "banked win or lose," and STORY.md's faction material leans on rescue/insurance fiction. The new rule deletes the win-or-lose line. The fiction can carry it without a rewrite — a merc who doesn't come back doesn't get paid is *more* mercenary, not less — but the TESTER-GUIDE and the save comment must stop promising win-or-lose banking the day this ships.

### 4.3 The consequences, honestly

1. **The 12-minute sting.** A death at 11:30 in Act III — or at the boss, ~14 minutes in — pays zero. Ball x Pit's generosity exists precisely because its runs are this long; Starfall is adopting BxP's run length with the opposite death rule. Expect the boss door and Gate 2 to become emotional events in a way they aren't at 400 seconds. This is the intended weight — and it is the risk in the whole package most likely to need a valve after playtest.
2. **The siege trickle's job narrows.** The structure doc designed the gate trickle partly as an economy feed ("a stuck player literally levels up during the fight"). Under this rule the trickle still does its *in-run* job — draft choices keep arriving, the build keeps growing, the gate stays passable — but none of it banks if the player dies later in the zone. The trickle remains a pressure valve for *passing*; it is no longer a consolation for *failing*. The gate design survives; one of its two stated purposes doesn't.
3. **Turbo / Light Speed expected value.** Tier multipliers (×1.25 / ×1.5 on banked ◆) multiply a payout that death zeroes. EV per attempt = clear rate × payout. A player who clears Normal 90% of the time and Light Speed 50% earns *more per hour on Normal* despite the ×1.5. The tiers stay worth it for attunement speed (a clear is a clear, faster) and for strong players — but the doc will not pretend the multiplier alone makes hard tiers the smart farm. If Christopher wants tiers to be the farm, the multiplier has to beat the death-rate gap (×1.75 / ×2.25 territory) — that's Decision D6, with this math attached.
4. **New-player morale.** Run #1 ends in death at minute 4 (a new player, a front-loaded corridor): bank 0, XP 0, ships owned still 1. Under §2 the *second* ship needs a clear; under this rule a struggling player's first three runs can net literally nothing while they learn. The corridor's front-load makes early death *likely*, not rare. Mitigations that don't touch the rule: the tutorial-weight of Zone 1 Act I, and Decision D3's valves. Stated plainly because this is where the rule bites hardest — not on veterans, on the first evening.
5. **Gate behavior changes.** Rational play under total loss: at Gate 2 with a shaky build, the correct move is to farm the siege trickle until the build is safe, however long that takes — the trickle becomes an infinite, if slow, in-run farm, and long gate camps become optimal instead of shameful. The structure doc accepted the trickle as a valve; under this rule expect players to *live* in it. A trickle that decays after ~90 seconds (shards thin out; heals keep coming) is the standard answer — flagged here as a tuning note for the build, not a decision.

### 4.4 Pressure valves — DECISIONS, not defaults

None of these are in the design unless Christopher picks them:

- **V1 — Gate escrow.** Banking locks in at each gate passed (Act I's value at Gate 1, Act II's at Gate 2). Death in Act III keeps two-thirds of the run. The rule becomes "you keep what you *carried past a gate*" — still harsh, but a 14-minute death is no longer a zero. Weakens the rule's purity; strengthens its fairness feel.
- **V2 — XP-only consolation (Ball x Pit's actual compromise).** ◆ pays nothing on death, but ship XP banks win or lose. A failed run still grows the ship that flew it. This is the valve BxP itself chose for the exact sting in §4.3.1, applied to the one currency that is pure time.
- **V3 — Wreck insurance (a Shardworks node, §5.3).** The rule stays absolute — but a purchasable node pays back 25% of a failed run's would-have-banked ◆. Helion sells insurance in the fiction already; the harshness becomes a *product* the player opts into, priced as a sink. The rule keeps its teeth for everyone who didn't buy cover.
- **V4 — None.** The rule as written, unsoftened. Death pays nothing, full stop.

**Recommendation: V2.** It is the model's own answer, it costs the rule the least (◆ — the spendable power — still zeroes), and it removes the worst interaction in the package: a ship that flies and dies repeatedly *never growing*, in a game whose other two systems (attunement, leveling) both demand that ships fly a lot. V1 is the runner-up if Christopher wants the ◆ itself to feel less binary.

---

## 5. Item 4 — Shardworks improvement

**Christopher's framing:** *"The Shardworks is our way around building the town in the game. Maybe look into improving that system."* Right — no town gets built. The question is which of the town's *jobs* the menu should absorb.

### 5.1 Audit — the current Shardworks vs. what Ball x Pit's town does

Current Shardworks (code audit): **15 nodes**, three branches (Captain implants / Ship mods / Crew contracts), 240–900◆ each, **8,490◆ total**, buy any in any order, **equip 5** in the loadout. Every node is a permanent stat or utility mod. Nothing unlocks content, nothing generates income, nothing touches another system, and once all 15 are bought the shop is *done* — against ~60,000–70,000◆ of campaign clear income (§1.3), the Shardworks as it stands is a ~3-clear errand in a 22-clear campaign.

Ball x Pit's town does six jobs. The Shardworks does one of them:

| Town job (Ball x Pit) | In Starfall today |
|---|---|
| Unlock characters (houses + blueprints) | ✗ — ships unlock at ship select |
| Roster-wide passives (house abilities, stat buildings + rank buildings) | ✗ — nodes affect only the equipped loadout |
| Resource generation (harvest: characters gather while you play/plan) | ✗ |
| Idle income (War Room: send a character to auto-clear a level over real time for gold + resources) | ✗ |
| XP support (Veteran's Hut: bonus XP to nearby houses) | ✗ (no XP exists yet — §3 adds it) |
| Permanent stat/utility mods for the runner | ✓ — this is the current 15 nodes |

### 5.2 The improvement package — four node packs, all menu, no town

Each pack is independently buildable. Costs assume Option A income (§2.2); all are one-time purchases unless stated.

**Pack 1 — STANDING ORDERS (the War Room analog).** *Idle ships earn.*
- **Standing Orders** (1,200◆): unlock the orders board. Send any ship you're not flying on an auto-contract: it returns after **12 real minutes** with ◆ (base ~350◆, scaled by the ship's level — a level-10 ship earns roughly double a level-1). One ship out at a time.
- **Second Berth** (2,000◆) / **Third Berth** (3,500◆): two / three ships out at once.
- Why it earns its place: it gives the *roster* a job between runs (BxP's harvest/War Room insight — idle characters shouldn't be dead weight), it makes ship levels pay outside combat (§3 synergy), and it's the only ◆ source that isn't a run — which matters under §4, where a failed evening otherwise nets zero. It stays a menu: pick ship, pick contract, timer runs, collect on return. No bouncing workers, no buildings.

**Pack 2 — FLEET HALLS (the stat-building analog).** *Roster-wide ranks, the campaign's long sink.*
- A fourth branch, **FLEET**, with 4 halls × 3 ranks each. Ranks apply to **every ship, equipped or not** (that's what makes them halls and not nodes): Gunnery Range (+2% damage/rank), Plating Yard (+10 hull/rank), Engine Court (+2% speed/rank), Salvage Exchange (+5% banked ◆/rank).
- Costs escalate per hall: rank 1 = 1,500◆, rank 2 = 3,000◆, rank 3 = 5,500◆ → **40,000◆ for the full branch** — sized against the campaign's ~66,000◆ clear income so the halls are the thing the campaign's money is *for*.
- Power discipline: full halls ≈ +6% damage / +30 hull / +6% speed roster-wide, *inside* the creep budget §3.5 already modeled (levels + halls together stay under the boss budget's ability to matter, and gate tuning still assumes neither exists).

**Pack 3 — CREW DESK extensions (systems the new design created).**
- **Mentor Program** (900◆, Crew): ships below the roster's median level gain **+25% XP**. The Veteran's Hut analog — it exists because attunement + leveling both push rotation, and rotation without catch-up means every new zone's first clears are flown by your weakest ships. This node is the grind-softener for the whole roster system.
- **Wreck Insurance** (1,500◆, Crew): valve **V3** from §4.4 — a failed run pays back **25%** of what it would have banked. Only exists if Christopher wants the death rule to have a purchasable softener; listed here so the decision (D3) and the node stay in one place.

**Pack 4 — CONTRACT DESK (only if §2 Option B wins).** If ships unlock by contract drops, the signing desk lives here: contracts held, signing fees, duplicate conversion. Not a power pack — the town's "housing tab," compressed into the menu that already exists. Skip entirely under Option A.

### 5.3 What is deliberately NOT proposed

- **No attunement for sale.** Not a node, not a contract, not at any price. The structure doc's "Contract Kindling" escape hatch stays dead — Christopher chose the BxP mirror costs with no softening beyond ship affordability, and a purchasable attunement would quietly delete the roster system the whole redesign is built on. (If he ever reopens it, it belongs in a decisions round, not smuggled into a shop pack.)
- **No node that pays ◆ for ◆** (interest, investment, exchange arbitrage). Standing Orders pays for *time and roster*, which are real costs; a money-printer node is not.
- **No fifth loadout slot, no equip-rule changes.** The buy-many/equip-5 tension is the current shop's best feature. The packs above mostly live *outside* the loadout (halls and orders are standing effects, not equipped mods) — stated explicitly so the equip-5 cap isn't silently diluted: **Pack 3's two nodes ARE loadout nodes** (they compete for the 5 slots, as crew should); Packs 1 and 2 are infrastructure and never equip.

### 5.4 Recommendation

Build **Pack 1 + Pack 2 + Mentor Program** as the improvement; hold Wreck Insurance hostage to Decision D3; Pack 4 only under Option B. That package gives the Shardworks the town's three missing jobs that matter — idle-roster income, a roster-wide long sink, and rotation support — while keeping it a single menu screen. Total new sink: ~48,600◆ of nodes against ~66,000◆ of campaign income, which finally makes the campaign economy and the campaign shop the same size.

---

## 6. Item 5 — The attunement name

"Kindling" is out. "Shardmark" was not picked. Requirements: blunt, one word if possible, fits the fiction (a merc who carried a sun shard home is *bound* to it), and impossible to confuse with **Power Shards ◆** when spoken, read, or abbreviated in UI ("KINDLED 1/2 ON DERELICT FLEET" is the test sentence).

| # | Name | Rationale |
|---|---|---|
| 1 | **SUNBOUND** | The ship is bound to that shard of the sun. Says the fiction in one word, contains no "shard," and reads clean in every UI line: "SUNBOUND 1/2," "Jackal is Sunbound to Veilfire." |
| 2 | **PROVEN** | Bluntest option on the list. The ship has proven itself on that zone — no mysticism, pure record. "PROVEN ON ZONE 1: 2 SHIPS." Loses the sun fiction; wins on plainness. |
| 3 | **OATHED** | Mercs run on contracts; a cleared zone is an oath sworn to that shard's faction war. Contract language fits the game's merc framing better than fire language does. |
| 4 | **SUNSWORN** | Oathed's sibling with the sun put back in. Slightly more ceremonial; slightly less blunt. |
| 5 | **BRANDED** | The shard marks what carries it. Hard, short, memorable — but the mark reads as punishment, not achievement; the tone is a half-step darker than the system feels. |
| 6 | **SHARDBOUND** | The most literal description — included so it can be rejected on the record: it puts "shard" in the word, and every UI line using it sits one glance away from the ◆ currency. Fails the confusion test the others pass. |

**Ranking: SUNBOUND first**, PROVEN second, OATHED third. SUNBOUND is the only candidate that carries the sun, the binding, and the achievement in one word without touching "shard."

---

## 7. Decisions for Christopher (the short list)

Most of the system is settled. What remains:

- **D1 — Ship unlocks:** Option A reprice (recommended) / Option B Ship Contracts / A+B combined later. If A: confirm the §2.2 ladder (Lancer 1,400 → Glasswing 7,000).
- **D2 — Attunement name:** **DECIDED (Christopher, Dec 28, 2026): CHARTED.** A ship's first clear of a zone means that ship has CHARTED that zone. UI forms: "CHARTED 1/2" (star map, locked zones), ship cards list charted zones per ship, win screen notes a first clear as a new charting. The term lives in one centralized constants spot in code. SUNBOUND / PROVEN / OATHED / SUNSWORN / BRANDED and the earlier Kindling / Shardmark are all superseded.
- **D3 — Death-rule valve:** V2 XP-only consolation (recommended) / V1 gate escrow / V3 wreck insurance node / V4 none. (V3 can stack with V2 if he wants both.)
- **D4 — Ship leveling shape:** stat rolls as designed (BxP-faithful, shown on the card) — or fixed per-ship packages instead of rolls? And confirm the level-15 cap.
- **D5 — Shardworks package:** Packs 1 + 2 + Mentor (recommended) / some subset / defer the whole item.
- **D6 — Tier multipliers under the death rule:** keep ×1.25 Turbo / ×1.5 Light Speed (structure doc values) — or raise toward ×1.75 / ×2.25 so the hard tiers beat Normal on expected value despite total loss (§4.3.3).

---

## Appendix — Sources

Ball x Pit systems research, Dec 28, 2026:

- Progression, gears, character levels, death rules — teemo.dev, *Progression and gears*: https://teemo.dev/game-design/ballxpit/systems/overview-iv/
- Character XP curve, milestone levels, first-clear XP — playerecho.com, *Ball X Pit Character XP: Levels, Perks and Farming*: https://playerecho.com/ball-x-pit/character-xp-and-levels
- Statistics, stat-per-level rolls — teemo.dev, *Statistics and damage*: https://teemo.dev/game-design/ballxpit/systems/stats-and-damage/
- Character unlocks (blueprints → houses) — thegamer.com, *How To Unlock Every Character In Ball x Pit*: https://www.thegamer.com/ball-x-pit-how-to-unlock-all-characters-guide/
- Character unlocks (blueprint drops, build costs) — screenrant.com, *Ball x Pit: Every Character & How To Unlock Them*: https://screenrant.com/ball-x-pit-characters-list-unlock/
- Character roster and house requirements — dexerto.com, *All Ball x Pit characters & how to unlock them*: https://www.dexerto.com/wikis/ball-x-pit/all-characters-how-to-unlock-them-2/
- Character houses per biome — playerecho.com, *Ball X Pit Characters: All 23 and How to Unlock Them*: https://playerecho.com/ball-x-pit/characters
- Character/stage list cross-check — gamerant.com, *How to Unlock All 22 Characters in Ball x Pit*: https://gamerant.com/ball-x-pit-all-characters-stage-list-unlocks/

Starfall numbers are from the current build's code (`scripts/main.gd`: `save_best()` banking formula, `META_NODES`, `SHIPS`) and the measured pacing data in CORRIDOR-STRUCTURE-CONCEPTS.md §2. Where a figure is derived rather than measured (banked ◆ per clear), the doc says so and shows the formula it came from.
