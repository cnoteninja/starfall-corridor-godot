# STARFALL CORRIDOR — ZONE 4 CONCEPTS: ICE RING / THE FROST ADMIRAL

**Status: REVIEW MATERIAL ONLY. Nothing here is in the game. Christopher picks one Admiral option (e.g. "Admiral F2") and only the pick gets built. Roster, gates, and numbers below are the proposed package that goes with any pick.**

**Canon (locked, from STORY.md + in-game stage card):** Zone 4 · **ICE RING** · boss **FROST ADMIRAL** · fragment **PALE CROWN** (ice) · Iron Concord naval blockade around a fragment that radiates cold fire · threat 3 · stage note: *"What Vespera becomes, if you fail."* · taunt: *"Turn back, mercenary. Winter has a fleet now."* · story beat: a preview of Vespera's future — cold fire, Concord blockade, the forge plan with guns; on the win, a heat-ration milestone: a district dims.

**The standard (Christopher, Dec 27, 2026): "the fight should feel epic."**
- **FromSoftware — the duel.** Learnable rhythmic movesets with delays and mixups. The boss reads and punishes player *habits*, not just position. Phase changes are *transformations*, not stat bumps.
- **Contra — the war machine.** Multi-part bosses where destroying a part *changes the fight*. Screen-filling spectacle. The boss is the zone's main event.
- **Metal Gear Solid — the character.** A personality, a signature gimmick with a trick the player figures out, and mid-fight character moments.

**Standing rules binding everything below:** attacks elementally charged (ice/frost, cold fire where noted); every attack forces movement; no red rings, no circle telegraphs (charge-gathering cues instead); painted-sprite bodies for every attack and enemy — no flat polygons/discs/lines as bodies (aim-lane and telegraph overlays excepted); phases never announced; bosses-only Rage/Defensive; nothing interferes with player flight (no pulls, slows, roots — denial is damage and area, never control); boss clears trash on entry behind an epic title-card intro; a boss never fights in the corridor — the warning comes first, the Admiral destroys the corridor in his own way, camera pulls back; no legacy attacks imported from Stoneheart, Tempest Fang, or the Veilmother; regular mobs may borrow boss *powers* only, never the boss's design or silhouette (blacked-out silhouette audit applies — nothing in this roster is a small Admiral).

**Design base — the concept art (`boss4-palecrown.png`):** a towering humanoid admiral-knight, the first upright humanoid boss in the game. White plate over black, a crown of ice spikes on the helm, a halo ring carrying **six frost-star ornaments**, tattered ice-cloak skirts, the **Pale Crown fragment glowing pale blue in his chest**, and a great black ice blade — his Standard. Built as an articulated painted rig (helm/crown, halo ring, blade arm, torso, cloak) per boss canon — never one static sprite. Behind him in the art: a cracked ice world and the frozen Concord fleet. That is the zone.

**One hard fact (from the retrofit doc, still true):** boss TTK is governed by the armor DPS budget and per-hit caps. Epic cannot come from more HP. It comes from structure — tricks, transformations, parts that matter, and a boss who reacts to *how* you play.

---

# 1. ZONE IDENTITY — THE ICE RING

**One-glance read:** Zones 1–3 are warm rock, rusted teal wreckage, and soft purple gas. Zone 4 is **white, pale blue, and black** — the brightest and coldest palette in the game, all hard crystalline edges where Zone 3 was soft. If a screenshot could be mistaken for another zone, it fails.

**The place:** a planetary ring of ice and cold fire, blockaded by the Iron Concord navy. The corridor threads the ring plane; the Concord holds the fragment inside a ring of guns. This is Vespera's future rendered as a location: a world that froze and then *militarized the freezing*.

**Backdrop assets needed (painted, Zone 1 art standard — procedural detail may supplement, never stand in):**
- **Main backdrop plate:** deep indigo-black void; the ring band crossing the frame diagonally — a vast tilted plane of painted ice floes, pressure ridges, and cold-fire seams (thin blue flame burning in the cracks — the fictional light source, with the fragment's glow). The cracked ice world from the concept art hangs far in the background, upper frame.
- **Blockade layer (background only, clearly non-interactive):** painted Concord fleet silhouettes frozen into the ring at distance — hulls rimed white, running lights cold blue, spaced like a picket line. They read as scenery and threat, never as targets.
- **Parallax shard layers (2–3 depths):** drifting painted ice crystals and floe chunks, slow rotation, catching pale light. Near-layer floes are the ambient hazard (below) — real, collidable, painted; far layers are pure backdrop. The two must never look alike at a glance: hazard floes are bigger, brighter-edged, and carry cold-fire seams.
- **Frozen spires:** the concept art's black frozen towers/wreck-spires along the ring's inner edge, background silhouettes only.
- **Lighting rule (canon):** no sun, no ambient warm glow. Light is artificial (fleet lights, your engine) and fragment light — during the boss fight the Pale Crown's pale-blue glow seeps into the arena around its keeper, per canon for every boss fight.
- **Forbidden list:** no nebula gas or soft wisps (Zone 3), no warm asteroid browns (Zone 1), no teal/rust wreck palette (Zone 2), no structures *in* the playfield that aren't gameplay, no sun or warm light source anywhere.

**Ambient hazards (gameplay, both force movement, neither touches flight controls):**
- **Drifting bergs:** large painted ice floes that drift slowly across the corridor on the ring current. Real obstacles — they collide and damage, and they block fire both ways, so they are cover that moves. They spawn from the front only, like everything in the corridor.
- **Cold-fire geysers:** ring cracks below the corridor vent blue flame. A crack swells and brightens (charge-gathering cue), then a painted column of cold fire erupts across a lane for a few seconds — pure area denial on a readable timer. Never under a gate or boss trigger.

**Music (line item, zone's own track):** a frozen naval hymn — slow Concord brass held flat and cold, music-box/glockenspiel ice notes carrying the fragment motif, distant fleet horns, wind. Not Zone 1's trance engine, not Zone 2's broken march, not Zone 3's dark bass.

---

# 2. ENEMY ROSTER — ALL NEW, NATIVE TO THE ICE RING

Six types. No Zone 1–3 type returns (no drifters, darts, weavers, bulwarks, mines, scrap, boarders, welders, snipers, minelayers, mistwraiths, skimmers, drowners). Two are Concord navy, two are ring-native life, two are the ring itself turned hostile. None is a small Admiral: no crowns, no humanoid knights, no great blades — silhouettes are skiffs, breakers, wisps, and bergs.

| # | Name | What it is / behavior | Painted sprite |
|---|---|---|---|
| 1 | **Rime Skater** | The swarm basic. A Concord ice-skiff that carves fast S-arcs down the corridor and lays a **frost wake** — a fading ice slick lane that erupts in small spikes if you cross it while it lasts. The wake is denial, not a slow: crossing costs hull, never control. Dies fast, comes in packs that braid their wakes into a weaving field. | Low white dart-hulled skiff on twin ice runners, frost pluming off the runners, Concord black stripe. Long, flat, fast silhouette. |
| 2 | **Picket Lancer** | The aimed threat. A Concord picket ship that holds range, gathers cold (visible swell of frost around its lance), then fires a **volley of three painted icicle lances** in a tight spread at your position. The gather is the tell; the volley is fast. Between volleys it repositions along the picket line. | Slab-sided white picket hull, one long crystalline lance grown along its spine, frost crusting the bow. |
| 3 | **Floebreaker** | The heavy. A Concord icebreaker that **pushes a growing ice floe ahead of itself as a shield** — the floe absorbs fire, grows as it scrapes the ring, and can be shot apart (or outlived: it calves off and becomes a drifting berg hazard). Kill the breaker and its floe stops growing. Two breakers side by side make a wall you have to crack, not a wall you wait behind. | Massive black breaker prow, white icebreaker superstructure, ram plates, the painted floe grinding and sparking cold fire in front of it. |
| 4 | **Coldfire Wisp** | Ring-native life. A knot of living cold fire that anchors to a ring crack, swells (charge-gathering), and **erupts a vertical column of blue flame**, then guttering-relocates to a new crack. A turret that moves between shots — camping its lane after the first eruption is safe; camping the *next* crack is the lesson. | A painted flame-wisp: layered blue-white fire around a dark core, frost crystals orbiting it like embers in reverse. No hull, no metal. |
| 5 | **Calfberg** | The splitter. A slow native ice mass, half berg, half something asleep in it. On death it **calves**: splits into three fast berglets that scatter and home loosely for a few seconds before going inert-drift. Killing it at range is clean; killing it point-blank is a face full of calves. | A lumpy painted berg with a dark, barnacled underside and cold-fire seams; berglets are the same art, small and sharp. |
| 6 | **Standard-Bearer** *(mob — not the gate boss of the same family name; see gates)* | The formation ship. Flies in lines of 3–5 linked by **frost beams** (painted ice-crystal chains) between hulls. The linked line shares one health pool *for the beam links*: kill any hull and its links snap; kill the **center** hull and the whole line's beams fail at once, leaving the rest unlinked and slow to re-form. Positioning puzzle, not a DPS race. | Identical narrow white Concord frigates with a tall frost standard (banner of ice) on the center hull only. Wide, flat, horizontal silhouette — a line, not a figure. |

**Roster discipline:** every type has a distinct mechanic, visible effect, and sound. Skater = denial wakes; Lancer = aimed volleys; Floebreaker = growing cover; Wisp = relocating eruption; Calfberg = splitting; Standard-Bearer = linked formation. No two do the same job under two names.

---

# 3. GATE MINI-BOSSES (~1:20 and ~2:40)

Boss-style arrival (staged entrance, trash clears, title floater + short intro pause — the established gate pattern), each at the **50% anchor of the Frost Admiral: 1,613 HP** (see §5), damage scaled to half the Admiral's. Both are built from this roster's world, borrow the Admiral's *powers*, and share nothing of his silhouette.

## Gate 1 — THE STANDARD-BEARER PRIME → renamed for clarity: **THE COLOUR GUARD**

*(To avoid confusion with the roster's Standard-Bearer mob, the gate boss is the fleet's Colour Guard — the ship that carries the blockade's battle standard into the corridor.)*

- **Design:** a broad Concord ceremonial cruiser — wide, flat, bannered with a huge frost standard. A ship, not a knight. Nothing like the Admiral standing up.
- **Attacks (Admiral power family: crown shards + command):**
  - *Colours Volley* — fans of painted crown-shard projectiles from the standard, in the Admiral's volley rhythm (three, rest, three) at half strength.
  - *Rally Standard* — plants a frost standard in the corridor; while it stands, roster mobs near it gain a visible ice-armor shell (breakable, painted) — kill the standard or fight armored mobs. The standard is a target with HP, not a buff you wait out.
  - *Picket Advance* — summons a linked Standard-Bearer line and advances behind it; you crack the line or get pushed to the wall.

## Gate 2 — **THE FLOEMOTHER**

- **Design:** a colossal native berg-leviathan — a mountain of living ice with a dark, barnacled underside and cold fire burning in its seams. The Calfberg grown ancient. A berg, not a figure.
- **Attacks (Admiral power family: cold fire + ice masses):**
  - *Calving* — sheds berglets and full Calfbergs that drift and split; the floor fills with her children.
  - *Coldfire Breath* — a sweeping painted cone of blue flame from a seam in her underside, gathered first (the seam brightens) — a moving denial wall you outrun or out-position.
  - *Deep Crack* — she cracks the ring beneath the fight: cold-fire geysers erupt in a line across the corridor on swell cues, one after another — a moving row of denial that herds you toward her breath or away from it, your choice.

---

# 4. THE FROST ADMIRAL — THREE MOVESET CONCEPTS

All three share the base rig from the concept art (crowned helm, six-star halo, great black blade, chest-held Pale Crown, ice-cloak), the title-card entrance — **he destroys the corridor by closing the ring**: the ice walls shear inward, the corridor is crushed between two grinding floe-walls, and the arena is a cleared circle of black ice on the ring plane as the camera pulls back — and the taunt: *"Turn back, mercenary. Winter has a fleet now."* All attacks below are ice/frost-charged with painted bodies; every attack is targeted, denial, or both — no attack leaves a safe parking spot. No legacy attacks: nothing here is a meteor, a lightning strike, a bell, a pounce, or a sermon under a new name.

## Option F1 — THE BLOCKADE

**Signature idea:** He doesn't fight you like a duelist. He fights you like a *fleet* — a line of battle you have to break, commanded by a man standing on his own flagship. The duel is against an admiral doing admiral things, and the spectacle is naval war at boss scale.

- **The character (MGS):** The perfect Concord officer. He addresses you by regulation, commends a good dodge exactly once — *"Well flown."* — and orders your death in the same tone. His gimmick is **command**: while his halo's six frost-stars (his signal stars) live, everything he fields is *coordinated* — volleys arrive together, walls have no accidental gaps. He is never angry. Losing makes him quieter.
- **The trick:** His **Line of Battle** — he raises painted ice-floe gun platforms in a line across the arena; the line fires broadsides on his signal. The player figures out the line only fires *on signal* — and the signal is a star flaring on his halo. Shoot the stars and the line still fires, but ragged, gapped, human. The fight is a war over his ability to give orders.
- **Duel moveset (FromSoft):**
  1. *Broadside* — volley fans of painted icicle shards from his flanks in strict rhythm (three, rest, three). On the rest beat, from phase 2, one platform fires alone — off-signal. Punishes: counting the rhythm and relaxing.
  2. *Crownfall* — halo stars rain as painted crown-shard projectiles onto your position, each preceded by its star flaring bright (charge-gather). Punishes: standing under a lit star.
  3. *Lance Thrust* — he lunges the length of the arena with the great blade along an aim-lane (overlay telegraph only; the blade is the painted body). Punishes: holding the center lane.
  4. *Floe Wall* — a wall of painted ice floes rises across a band of the arena with gaps only where his platforms stand — you fly the gaps or shoot your own. Punishes: one favorite side.
  5. *Whiteout Squall* — a painted wall of blowing snow sweeps the arena width; crossing it is damage, riding ahead of it is the play. Pure moving denial. Punishes: camping the far edge it sweeps toward.
- **Extra attack — *Crossing the T*:** once per phase, the whole line aligns perpendicular and fires one full-width volley wall with exactly one gap — at his blade, in front of him. The only safe square in the arena is *point-blank on the Admiral*. The blockade's deadliest order is an invitation.
- **Parts change the fight (Contra):** **Signal stars (6)** — each destroyed star degrades coordination: broadsides desync, wall gaps wander, Crownfall loses its aim lead. All six gone: the line fires unaimed blanket patterns — denser, dumber, fairer in a different way. **Gun platforms** — destroying them thins the line permanently; he never replaces more than the stars can command. Break order is strategy: stars first = a sloppy war of volume; platforms first = a precise war against a shrinking line.
- **Transformation:** When the last platform dies or his HP crosses half — whichever comes first — he **dismisses the fleet**. The line goes dark, the stars gutter, and he steps down off the flagship ice himself: cloak shed, blade in both hands, tempo doubled. Phase 2 is a knight, not a navy. *"No more ships. Just me."*
- **Epic beats:** (1) Entrance — the corridor is crushed between floe-walls and his line rises out of the ring in formation, lights coming on hull by hull. (2) The dismissal: total silence for one second as the fleet goes dark, then his boots on the black ice. (3) Death — he plants the blade, goes to one knee in salute position, and the ring freezes over him where he kneels. The fleet's lights go out down the line, one by one.

## Option F2 — WINTER'S DUELIST ⭐

**Signature idea:** The game's first true sword duel. A giant knight with a great black blade, rhythmic combos, feints, and a guard you have to bait open — and halfway through, the admiral dies and the *Crown* finishes the fight.

- **The character (MGS):** An old duelist holding a blockade out of duty, long past believing in it. He salutes before the fight — a real salute, blade raised — and means it. His gimmick is **honor as a mechanic**: his frontal plate turns your fire while his guard is up (visible frost-plate shimmer on impact), and the guard only drops in the recovery after a full combo. The player figures out: *you don't shoot the Admiral. You make him swing, and shoot the knight who's catching his breath.*
- **The trick:** Combos are commitments. Every combo he starts, he finishes — including when you've dodged out of it, which leaves him swinging at ice and open. But combo *length* is the read: two swings, three swings, or the held feint — and the recovery window only comes at the true end. Greedy players fire into the feint and eat the third swing.
- **Duel moveset (FromSoft):**
  1. *Standard Combo* — two or three sweeping painted blade arcs, the last swing a beat late. Punishes: punishing after swing two.
  2. *Feint Raise* — he raises the blade and *holds*, a full extra beat, and thrusts where your panic-dash ended. Punishes: dashing on the tell instead of the motion.
  3. *Frost Answer* — if you dash three times in a short window, the next combo's final swing is replaced by a painted ice-spike eruption at your dash-end point. Punishes: rhythmic dash-dodging.
  4. *Icicle Reprisal* — after a volley breaks on his guard, he sheds the frost as a fan of painted icicles at your position. Punishes: face-tanking the guard and standing in the spray.
  5. *En Garde Advance* — he advances in measured steps, one blade sweep per step, herding you toward the arena wall; the only way out is *through* his line, past the blade, during a recovery. Punishes: retreating forever.
- **Extra attack — *The Pale Verdict*:** once per phase, from range, he levels the blade and fires its length as a single enormous painted ice-lance — the blade itself, extended by grown ice — down an aim-lane, then the ice shatters and the blade regrows. A duelist's one ranged move, and it looks like being sentenced.
- **Parts change the fight (Contra):** **Halo stars are his composure.** Each star broken shortens his discipline: combos drop their delays, feints get rarer and wilder, the guard drops earlier but the swings come faster. Break no stars and you get the clean, readable, honorable duel — and the hardest transformation (below). Break them all and he's sloppy from the start — but the Crown takes a *desperate* host. **The blade** can be frost-cracked (a visible crack state after enough focused fire during recoveries): a cracked blade shortens his reach and kills the Pale Verdict — and he fights the rest of the duel one-handed with icicle reprisals doubled. Every break trades his form for his fury.
- **Transformation:** At half HP he stops, plants the blade in the ice — and takes the Pale Crown out of his chest and **sets it on his own helm**. The admiral is gone. What remains is the Crown wearing a knight: no guard, no salute, no combos — continuous conjured crown-shard fans and spike eruptions, faster and colder, the halo stars reigniting one by one as it fights. *"The Admiral is dead. The Crown remains."* If his stars were broken, the Crown's reignition fails on those sockets — your earlier work is still on the field.
- **Epic beats:** (1) The salute — after the corridor dies, before a shot is fired, the giant knight salutes your tiny ship. (2) The crowning: the music's hymn cuts to a single ice-note as the Crown descends. (3) Death — the Crown form cracks like a frozen lake in spring, all at once, and underneath for one frame is just an old man in armor, who nods — once — before the ice takes him.

## Option F3 — THE LONG WINTER

**Signature idea:** He is not guarding the Ice Ring. He is *becoming* it. The Concord sent an admiral to hold the fragment; the cold fire has been freezing him into the ring for years, and the zone card's line — *"What Vespera becomes, if you fail"* — is his biography. The fight is against winter itself, arriving on schedule.

- **The character (MGS):** A man narrating his own disappearance, calmly, like weather. His lines are forecasts. *"You are cold because you are still alive. That ends."* His gimmick is **the creeping frost**: the arena freezes over as the fight runs, and he is the one conducting it. He is never in a hurry. Winter doesn't hurry.
- **The trick:** **Frost creep** — painted ice spreads across the arena floor from the edges and from wherever his attacks land. Fully-frozen ground is a loaded weapon: on his signal (a deep crack *sound* and the frost brightening), frozen patches erupt in painted ice spikes. Standing on bright frost is standing on a mine he can see and you can learn to see. The player figures out the fight is floor management: you want his fans to land where you'll never need to stand, and you *never* let the bright frost corner you. (Creep is denial and damage only — it never slows or holds the ship.)
- **Duel moveset (FromSoft):**
  1. *Crownshard Fan* — rotating fans of painted crown-shard projectiles that seed frost where they land. Punishes: dodging the shard and forgetting the floor it made.
  2. *Coldfire Breath* — a painted cone of blue flame swept slowly across a band, gathered first as his chest-brightens (the Pale Crown flaring). Denial that also *melts* creep in its path — he clears floor to make room for worse. Punishes: holding the swept band.
  3. *Berg Call* — painted ice floes called down onto your position with swell cues in the ice below; each berg that lands becomes new creeping ground. Punishes: standing still under a brightening patch.
  4. *The Signal Crack* — the eruption itself: every bright-frost patch in the arena erupts at once, in a wave from him outward — readable, rhythmic, and lethal to anyone who let the floor go. Punishes: ignoring the floor war.
  5. *Absolute Zero Bloom* — an expanding painted frost front rolls across the arena with two gaps that drift as it travels; you thread the gaps or take the front. Punishes: camping the far wall it rolls toward.
- **Extra attack — *The Mercy*:** once, at a fixed HP point, he lowers the blade and simply *hails* you: *"Vespera is already this. Go home, and be warm while you can."* No attack. A long, real window — the only free fire of the fight — and it never repeats and is never a feint. The mercy is genuine. That's what makes it the scariest beat in the zone.
- **Parts change the fight (Contra):** His body is freezing in sequence, and the freeze is his armor: **blade arm, cloak, halo** each pass from flesh-plate to solid ice over the fight. An ice part is *shatterable* — break the frozen blade arm and his fans lose their aim (he's losing himself) but the creep **accelerates**: every part of him you break, the winter holds more of what's left. Break nothing and the creep stays ordered and slow — and he stays a man longer, with a man's aim. Break order is a genuine fork: fight a precise admiral on a slow floor, or a dissolving one on a fast floor.
- **Transformation:** At final phase he **stops holding the cold in**. He goes still at arena center and becomes a spire — the knight's silhouette inside a painted crown of ice — and the rest of the fight is the arena itself erupting on his rhythm while crown shards orbit the spire and fall in fans. The boss is now the weather. His last line is spoken by the ice cracking, subtitled like all his lines: *"There. That is all of me."*
- **Epic beats:** (1) Entrance — the floe-walls crush the corridor and he is already standing in the arena, motionless, frost creeping from his boots: he was never arriving; he was *waiting*, for years. (2) The Mercy. (3) Death — the spire doesn't explode; spring comes, all at once — cracks of light, the whole arena's ice breaking up and drifting apart, and the Pale Crown floating free on black water as the fleet's lights go out in the distance.

### Frost Admiral — ranked recommendation
1. **F2 WINTER'S DUELIST** — the purest FromSoft answer and the strongest use of the concept art: the salute, the guard, the crowning. It gives Zone 4 a fight type no earlier zone has (a melee duel), and the Crown transformation is a headline moment.
2. **F1 THE BLOCKADE** — the best Contra option and the most *naval*; pick it if Zone 4's job is spectacle and scale over intimacy. Costs the most new systems (platforms, coordination state).
3. **F3 THE LONG WINTER** — the best story; the floor-war is a real new system and the Mercy is the most memorable single beat in the set. Pick it if Zone 4's job is the emotional gut-punch of Act II.

---

# 5. CORRIDOR / ECONOMY NUMBERS — PROPOSAL

Same frame as Zones 1–3: **4:00 runs, gates at ~1:20 / ~2:40, full-width corridor (470 + gentle sine, no narrowing), tiers are intensity** (Normal / Turbo ×1.25 rewards / Light Speed ×1.5 rewards), one life, transport-only carrier, extraction after boss death, front-only spawns.

| Number | Z1 | Z2 | Z3 | **Z4 proposal** | Reasoning |
|---|---|---|---|---|---|
| Director difficulty | 0.68 | 0.88 | 1.00 | **1.10** | Steps are shrinking (+0.20, +0.12, +0.10) as density saturates — peak alive cap 154, spawn-interval floor ~0.135s, batch 7–8. Escalation past this should come from roster mix (Floebreaker walls, linked lines) rather than raw count. |
| Kill budget | 560 | 640 | 720 | **800** | The established +80/zone step. Act floors at 85%: **227 / 453 / 680** — invisible in a fighting run, stops a turtle, same doctrine as Zones 1–3. |
| Target spawn volume (Normal / Turbo / Light Speed, measured-style) | 6,828 / 8,552 / 10,944 | 9,342 / 12,153 / 14,492 | 12,641 / 13,646 / 19,398 | **≈14,200 / ≈15,300 / ≈21,500** | ~+12% over Zone 3 at Normal, holding the corridor-pressure rule: a clear screen is a tuning failure. To be re-measured in the harness at build, like Zones 1–3. |
| Zone-diff sim (identical ship/build/seed, hull damage taken) | 86 | 94 | 137 | **target ≈150–165** | Zone 4 should hurt measurably more than Zone 3 in the same sim without a cliff — the step comes from denial density (wakes, floes, geysers), not bullet damage. |
| **Boss HP — Frost Admiral** | 2,100 | 2,475 | 2,850 | **3,225** | The established **+375/zone** absolute step (2,100 → 2,475 → 2,850 → 3,225). Keeps TTK growth matched to player power growth across a 4-zone campaign; per the retrofit doctrine, the armor DPS budget governs real TTK — the number preserves the curve, the *structure* (§4) provides the epic. |
| Gate mini-boss HP (each) | 1,050 | 1,238 | 1,425 | **1,613** | Exactly 50% of the Admiral (3,225 / 2), re-stamped at spawn by `spawn_gate` like Zones 1–3; damage anchors are halves of the Admiral's. |

**Draft economy:** unchanged knobs — corridor draft costs stay on the Zones 1–3 corridor derivation; at an 800-kill budget the human-pace reference run should land the same ~11–12 drafts by the boss as Zone 3. No new currency, no new meta system: Zone 4's CHART cost is already in the restored 22-ladder (2,2,2,3,4,4,5).

---

# SHARED SYSTEMS / BUILD FLAGS (cost notes only — no code designed here)

- **Habit tracking** (F2's Frost Answer; F1's off-signal platform): the boss-side per-fight player-behavior memory flagged in the retrofit doc. Serves F1/F2; F3 doesn't need it.
- **Coordination state** (F1 only): platforms + signal-star sync is a new boss system, the largest single build cost in this doc.
- **Frost-creep arena layer** (F3 only): a persistent arena-state system like the retrofit doc's other arena layers — budget per pick, not per boss.
- **Second-form rig work:** all three options transform the Admiral; F2's Crown form is a pose/state change on the existing rig (cheapest), F1's dismissed-fleet form likewise, F3's spire is new form art.
- **Mid-fight boss lines:** all three options need event-triggered lines (part breaks, habit punishes, the Mercy) with the never-block-the-view display the retrofit doc flagged.
- **Backdrop build:** Zone 4 currently has only a placeholder detail treatment (crystal glints + ring band in the star-map/detail pass). The full painted backdrop set in §1 is new art, gated by the art-parity SOP: side-by-side against Zone 1 at play size before integration.
