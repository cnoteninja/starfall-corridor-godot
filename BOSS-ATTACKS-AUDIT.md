# Boss Attacks Flat Audit — Dec 26, 2026

Christopher: "Can we verify there are no flat images in the boss attacks.
I thought I saw one in a baron attack."

He was right — the Baron had several. Every Boulder King and Salvage
Baron attack, telegraph, and projectile was audited in `scripts/main.gd`.
Nine new painted sprites (`assets/boss_*.png`, sliced by
`tools/slice_boss_attack_sprites.py` from one painted 3×3 sheet):
junk plate, engine block, cargo container, splinter shard, plasma orb,
lightning bolt, burning fuel pool, debris cluster, hazard chevron.

## Found flat → fixed (painted sprite bodies now)

### Salvage Baron
- Thrown junk (plate / engine / container / splinters): procedural
  `solid_poly` → painted plate/engine/container/shard sprites.
- Overhead slam: flat dark target disc → flattened painted container
  shadow under the timing ring.
- Keelstar lightning: flat telegraph disc + tick lines and a random
  polyline bolt → painted lightning sprite growing over the strike
  point, painted bolt on strike (rings remain as timing telegraph).
- Fuel-vent zones: layered flat polygons + triangle flame tongues →
  painted burning fuel pool + volumetric flame puffs.
- Debris rain: flat shadow disc → painted debris falling onto the ring
  over a painted debris shadow.
- Debris shield: flat diamond chunks → painted debris clusters orbiting
  inside the overshield bubble.
- Welder sweep: two flat lines → stretched painted lightning + flame
  beam (thin core line kept only as readability spine).
- Weld repair arcs: straight spark lines → painted lightning sprites.
- Throw target center: flat disc → painted hazard chevron.
- Legacy `wreck` bullet: faceted polygon → painted debris cluster.

### Boulder King
- Fan / radial / spiral bullets: flat triangles + discs → rotating
  painted plasma orbs (this also covers generic enemy plasma).
- Charge windup: flat red polygon lane → painted hazard chevrons
  streaming down the lane (translucent wash + edges = telegraph only).
- Seismic rock slam: flat shadow disc → growing painted boulder shadow;
  falling rock and splinters already painted (splinters now the painted
  shard sprite).
- Boulder barrage: flat chevron polylines + flat gathering shadow disc →
  painted chevrons streaming down each lane + painted boulder shadow;
  barrage boulders were already painted asteroids.

### Shared
- Explosion debris plates: tiny flat polygons → painted debris sprite.

## Kept on purpose (not attack bodies)
- Telegraph/timing overlays: rings, lane edge lines, translucent lane
  wash, dashed throw trajectory, radial-warning arc, weld channel arc,
  crane-grab arc, weak-point/shield arcs. These communicate timing and
  danger area; they are not the attack body.
- Boss hit-flash disc and overshield bubble: status overlays.
  **Superseded Dec 26, 2026:** the overshield bubble is REMOVED from the game
  (Christopher's direction). Status overlays are now the RAGE flame aura,
  WEAKENED dim/cracks, and DEFENSIVE guard brackets (see draw_status_fx);
  the "Debris shield" painted-debris-in-bubble entry above is historical —
  Baron's crane now hauls a wreck plate up as his DEFENSIVE stance instead.
  **Revised later Dec 26, 2026:** bubbles are BACK for non-boss enemies
  (exactly as before); bosses have no bubble. Boss status overlays are the
  crimson RAGE treatment (deep crimson glow/outline + pulsing red base aura
  ring + tremble — no flames), WEAKENED dim/cracks, DEFENSIVE guard brackets.
- Procedural shapes remain only as missing-asset fallbacks (never seen
  when the sprites load, which the capture harness asserts).
- Boss breakable-part detail overlays (spires, antenna, tank) are boss
  body parts, not attacks — out of scope for this audit.

## Verification
- `trailer/boss_attack_check.gd` stages every attack and captures it:
  boulder plasma fan/radial/spiral, charge telegraph, rock slam,
  boulder barrage, Baron junk windup, junk flight (plate/engine/
  container/shards), Keelstar lightning, fuel vents + debris rain,
  weld + welder sweep + debris shield. Contact sheet:
  `trailer/boss_attack_contact.png`; sprite sheet:
  `trailer/boss_attack_sprites.png`.
- Capture run asserts all nine painted sprites loaded; no script errors.

## Addendum — Boss redesign (Dec 26, 2026, Christopher)

Boulder King → **Daidara** (living mountain, Stoneheart/earth) and
Salvage Baron → **Raiju-9** (storm-wolf of wreck plating, Keelstar/
lightning), per `boss-concepts/BOSS-REDESIGN-CONCEPTS.md` picks.
Both bosses are now ARTICULATED painted rigs, not single sprites:
Daidara = body + 2 tectonic arms + 2 shoulder plates + crown crest;
Raiju-9 = torso + head (neck pivot) + 4 legs + cable tail. All poses
are lerped targets (anticipation / swing / recovery) — no snapping.

New/changed attacks, all painted bodies:
- Daidara PLATE SHIFT: shoulder plates orbit as a shield, then are
  hurled as the painted plate sprites themselves (ebullet "plate").
- Raiju-9 ARC POUNCE: the wolf's own painted body travels the lane
  (telegraph = lane wash + chevrons, timing overlay only).
- Raiju-9 RIBCAGE OVERCHARGE: radial fan of painted boss_plasma.
- Kept at redesign time: boulder barrage/slam/charge/fan/radial/spiral
  (Daidara), junk throws, Keelstar strikes, weld re-knit, fuel vents,
  debris rain/shield (Raiju-9). **Superseded later Dec 26, 2026:** both
  bosses were corrected to concept-only sets (see the two addenda at
  the end of this file) — Daidara's charge/falling-rock slam/adds and
  Raiju-9's junk/fuel/weld/rain are all retired.

Boss entrances are in-engine and signature per boss, sequenced
(1) warning banner/klaxon, (2) corridor destruction (Daidara bursts
up through the belt rock; Raiju-9's lightning tears the wreck wall
open and it pounces through), (3) camera pull-back to zoom 0.76 and
the corridor widens (half-width 470→548) with painted rubble along
the breach for the whole fight, easing back after the win.

Verification: `trailer/boss_redesign_check.gd` captures entrances,
arena framing, arm/leg motion sequences, plate orbit/throw, pounce
tell/flight/landing, overcharge. Sheets:
`trailer/boss_redesign_contact.png`, `trailer/boss_motion_sheet.png`.

## Addendum — Raiju-9 attack correction (Dec 26, 2026, Christopher)

Christopher playtested the redesign and caught space junk still being
thrown at him: the redesign had kept the Salvage Baron's whole legacy
attack stack under the new wolf art. **Rule (now standing SOP): a
redesigned boss uses ONLY its concept-doc attacks + one designed
extra; every attack is elementally charged like the boss; and every
attack must force the player to move — no camping.**

### Removed from Raiju-9 (legacy Baron attacks, all gone)
- Junk throws (plate/engine/container volleys) and the overhead
  container slam, incl. splinter shards and the windup telegraph.
- Weld repair / cable re-knit self-heal (the concept set has no heal).
- Welder sweep beam (phase 3+).
- Fuel vents (burning ground zones) and debris rain (phase 4).
- The phase-break crane shear (horns now break only when shot).
- Crane-grab shield regrab (already gone Dec 26); the crane grab
  remains ONLY as the trigger for his DEFENSIVE stance.

### Raiju-9 final attack set (complete)
1. **Arc Pounce** (concept, all phases) — telegraphed lane, the wolf
   IS the lightning: painted bolt bodies trail the pounce and a real
   lightning strike lands where he arrives. Aimed at the player's
   lead position — standing still gets pounced.
2. **Keelstar Strikes** (concept, all phases) — telegraphed painted
   lightning on the player's lead position. Breaking an antenna horn
   removes one strike per volley and slows the cadence (concept
   breakable payoff, now actually wired).
3. **Pack Voltage** (concept, all phases) — now sheds real
   cable-whelp drones (new enemy type): they hunt the player and bite
   with a charged arc after a 0.42s crackle tell. No safe corner
   while they live. (Before this fix it spawned generic zone adds.)
4. **Ribcage Overcharge** (concept, P2+) — radial fan of CHARGED arc
   orbs (body = two crossed painted lightning sprites spinning around
   a white-hot core in a blue glow, crackle spark trails; a blue tint
   over the pink plasma orb still read magenta in captures and was
   rejected). The fan's gap is
   at a RANDOM angle every fan — never aimed at the player — so the
   previous fan's camping spot gets hit; you move or eat bolts.
   Phase 4 vents a second, offset fan. Dies with both reactor pods;
   losing the second pod mid-charge cancels the charge.
5. **Grounding Rod** (concept, P2+, NEW — was never implemented) —
   he drives an antenna horn into a wreck (arc from his head, bolt
   impact); the wreck ("rodwreck" enemy) calls lightning every 2.6s,
   ALTERNATING between its own position (denial around the wreck) and
   the player's lead position (the storm grounds through the rod to
   wherever you're camping). Shoot it apart to stop it. Needs a horn:
   both horns shot off = no new rods. Cap 2 active (3 in P4).
6. **Tempest Lash** (EXTRA designed attack, P3+) — the cable tail
   whips a crackling arc band (painted lightning bodies chained along
   the band, radius 95–475) in a wide sweep CENTERED ON THE PLAYER'S
   position at the tell: the band crosses where you were standing, so
   you must dive inside 95, out beyond 475, or outrun the sweep.
   0.8s tell (tail rears, band start edge flickers). Phase 4 whips
   back for a return pass.
7. **Storm Barrage** (bullet-hell patterns, all phases, pool grows —
   Christopher: "bullet hell is good too") — dense charged-orb
   patterns on a ~6.5s cycle with a 0.5s crackle tell:
   - FAN WAVES (all phases): 7-orb fans RE-AIMED at the player every
     wave (3 waves, 4 in P4) — camping walks the next fan onto you.
   - SPIRAL (P2+): twin-arm rotating spiral for 2.3s — surf the
     moving gaps.
   - GAP WALL (P3+): full-width orb rows descend every 0.8s; the
     ~165px gap shifts every row — track it or eat the wall.

### Elemental charge pass
Every Raiju-9 attack is visibly/mechanically lightning: pounce bolt
trails + landing strike, strikes, whelp arc bites (add_arc), charged
overcharge/barrage orbs (painted arc-orb body — see Dec 26 addendum
below), rod arcs/strikes, lash
band of painted lightning. No plain physical attacks remain. Boss
RAGE/DEFENSIVE statuses unchanged (rage at phase breaks; defensive
via crane-grab plate stance).

### Verification
- `trailer/boss_attack_check.gd`: Baron scenes replaced with Raiju-9
  scenes (pounce tell, overcharge charged fan, keelstar strikes,
  pack + rod, tempest lash, storm barrage spiral) — 10/10 captured,
  zero script errors. Contact sheet:
  `trailer/raiju_attack_contact.png`.
- `trailer/boss_redesign_check.gd`: 13/13 scenes, zero script errors
  (legacy timer pins removed).
- `trailer/baron_stress.gd`: full autopilot fight soak vs the new set.

## Addendum — Charged arc-orb body redesign (Dec 26, 2026, Christopher)

Christopher screenshotted the charged bolts mid-flight: the two
crossed spinning `boss_lightning` sprites read as a weird blue
paper-plane / sparkle shard, not a projectile. Replaced the body in
`draw_ebullet`'s charged branch with a new painted sprite
`boss_arc_orb` — a spherical orb of contained lightning (white-hot
core, arcs crawling the surface, spiky corona), drawn with a slow
churn rotation, pulse, blue glow, velocity motion streak, and 3
deterministic rim crackles. Round body = reads as a menacing
lightning projectile from every angle; no more crossed-bolt cross.
Applies to every charged bolt: Ribcage Overcharge fans, Storm
Barrage patterns, Keelstar fan volleys. `boss_lightning` itself is
unchanged where it belongs (Keelstar strike columns, shard-strike
telegraphs, cryo accents). Before/after:
`trailer/arc_orb_before_after.png`; re-captured
`bossattack_raiju_overcharge.png` / `bossattack_raiju_barrage.png`
(sprites-ok assert now includes `boss_arc_orb`, zero script errors).

## Addendum — Daidara attack correction (Dec 26, 2026, Christopher)

Same disease as Raiju-9: the redesign kept Boulder King's whole
attack stack under Daidara's new body. Audit of what he had vs the
concept doc (Boss 1, Option 1 — DAIDARA):

| Attack (pre-fix) | Class | Verdict |
|---|---|---|
| Aimed fan (plain plasma orbs) | legacy Boulder King, NOT in concept, generic energy body | CONVERTED → Meteor Fan |
| Radial burst (plain plasma orbs, P2+) | legacy, NOT in concept | CONVERTED → Spike Ring |
| Spiral (plain plasma orbs, P3+) | legacy, NOT in concept | CONVERTED → Meteor Spiral |
| Body charge + EXPOSED recovery (P3+) | legacy, NOT in concept | REMOVED |
| Seismic Rock Slam (rocks fall on lead-predicted points + splinters) | legacy name-check only — concept's Seismic Slam is fists-down + stone spike rings, not falling rocks | REPLACED with the concept form |
| Boulder Barrage (painted boulders, telegraphed lanes) | concept — "kept" explicitly | KEPT unchanged |
| Plate Shift (plates orbit, then hurled) | concept | KEPT unchanged |
| Strata Shed (phase breaks shed a layer, faster underneath) | concept — was NOT implemented (phase breaks just raged + summoned adds) | IMPLEMENTED |
| Grave of Ships (drifting asteroid cover) | concept — was NOT implemented (generic adds trickle instead) | IMPLEMENTED |
| Phase-break adds summon (4/5/6) + adds trickle | legacy summon system, NOT in concept | REMOVED (Grave of Ships replaces it) |

### Daidara's FINAL set (all earth — rocks / meteors / stone spikes)
1. **Meteor Fan** (all phases) — the old aimed fan's cadence and
   spread, but the bullets are painted tumbling asteroids with dust
   trails. Aimed at the player; broken shoulder plates narrow it.
2. **Boulder Barrage** (concept, all phases) — painted boulders down
   telegraphed lanes aimed at the player's lead position.
3. **Spike Ring** (P2+) — the old radial's cadence, body swapped to
   painted stone spikes; dodge gap still faces the player; broken
   crystal spires thin the ring.
4. **Seismic Slam** (concept form) — 0.55s two-fist windup, fists
   down, then 2 (P1–2) or 3 (P3–4) rings of painted stone spikes
   march outward, rings rotated so spikes interleave. Crown break
   cuts a ring and slows the cadence.
5. **Plate Shift** (concept, P2+) — unchanged.
6. **Meteor Spiral** (P3+) — the old spiral's cadence, bullets are
   painted rocks; 2 arms, 3 in P4.
7. **Grave of Ships** (concept) — every ~10–16s (and at every Strata
   Shed) he raises 2 big painted asteroids that drift across the
   arena as cover for BOTH sides: they eat player fire and boss
   fire, can be shot apart (80 HP), shove the player out without
   damage, crumble after ~34s. Cap 4.
8. **Faultline** (EXTRA designed attack, P3+) — both fists down and
   a crack tears across the whole widened arena THROUGH the
   player's position (1.05s telegraph, crack overlay only); painted
   stone spikes then erupt sequentially along it, marching from
   Daidara's side (20 dmg on eruption), and LINGER ~4s as a wall of
   stone that blocks player fire and shoves the player out — the
   arena is cut in two.
9. **Strata Shed** (concept, phase breaks) — strata bursts off him
   in painted debris, he raises 2 Grave rocks, and every shed makes
   his patterns permanently ~6% faster. RAGE at phase breaks and the
   sustained-fire DEFENSIVE brace are unchanged (bosses-only status
   system).

### Movement audit (standing rule: no camping)
- Meteor Fan / Boulder Barrage / hurled plates are AIMED at the
  player or their lead position — standing still eats them.
- Spike Ring + Seismic Slam rings sweep every range band; a fixed
  orbit or a fixed range gets walked over by the next front.
- Meteor Spiral's gaps rotate — you surf them or get hit.
- Faultline is drawn through where you're standing and then walls
  off that ground for ~4s.
- Grave of Ships drifts across firing lines: the safe camping spot
  behind (or in front of) a rock stops existing, and his own rocks
  block his own fire too, so repositioning is constant.
- Strata Shed speeds the whole set up each phase — late-fight
  camping windows shrink.

### Verification
- `trailer/boss_attack_check.gd`: Daidara scenes replaced
  (meteor patterns, faultline, seismic + grave; barrage kept) —
  10/10 scenes captured (incl. Raiju-9's), zero script errors.
  Contact sheet: `trailer/daidara_new_set_contact.png`.
- `trailer/boss_redesign_check.gd`: 13/13 scenes, zero script errors.
- `trailer/boss_kill_check.gd`: Daidara killed through the real
  damage path — win, debrief rendered, zoom restored, continued
  into Zone 2. failures=0.

## Addendum Dec 26, 2026 — no red ring telegraphs

Christopher: "No red rings just do the attack." Removed the red contracting ring that warned Daidara's Spike Ring in its last 0.45s (draw_boss_defenses) — the attack now simply fires. Sweep of all boss-attack telegraphs found no other live red rings: Keelstar strike rings are blue, boulder lanes are amber lane overlays, Tempest Lash edge arcs are blue, Faultline is a crack overlay. One dead-code red target ring (retired slam bullet, never spawned) also removed. Non-boss red arcs (scrapmine blast radius, shield damage blink) are not boss attacks and were left alone. Capture: trailer/noring_spikering.png (radial_t=0.2, phase 3 — no ring).

## Addendum Dec 26, 2026 — Boss 2 renamed TEMPEST FANG

Christopher chose a cooler name: Boss 2 (concept name Raiju-9) is now
**TEMPEST FANG** everywhere player-facing — BOSS_DEFS name, star map,
zone intro target/quote, warning banner, HUD. Epithet unchanged: "the
Storm That Learned Hunger". Internal sprite keys (`raiju_torso`,
`boss_raiju`, etc.) and the dated addenda above keep the old name as
historical record only.

## Addendum Dec 26, 2026 — Boss 1 renamed STONEHEART TITAN

Christopher chose a cooler name: Boss 1 (concept name Daidara) is now
**STONEHEART TITAN** everywhere player-facing — BOSS_DEFS name, star
map, zone intro target/quote, warning banner, HUD. Epithet unchanged:
"the Mountain That Stood Up". Internal sprite keys (`daidara_body`,
`boss_daidara`, etc.), save keys, and the dated addenda in this file
keep the old name as historical record only.

## Addendum Dec 26, 2026 — Keelstar strike telegraph redone (no circle)

Christopher: "There was another attack with a lightning bolt and a circle — redo that as something better." The Keelstar Strikes telegraph (painted bolt inside a blue target circle + white contracting ring, drawn in `draw_shard_strikes`) is replaced by a charge-gathering telegraph in the new `draw_keelstar_telegraph`: a charge glow swells at the strike point, hair-thin arcs crawl outward across the ground (reaching ~the strike radius at full charge, so the danger zone still reads), feeder arcs snap in from the surrounding air/wreckage, static spark particles pop off the point faster as the strike peaks, and the painted bolt still gathers above and falls. No circle, ring, or disc marker anywhere in the telegraph. Timing (0.85s), radius (58), and damage (18) unchanged; grounding-rod strikes (r=100) use the same telegraph, scaled. This supersedes the "Keelstar strike rings are blue" note in the no-red-rings addendum above — there are no Keelstar rings now. Captures: `trailer/keelstar_before.png` (bolt in circle + contracting ring) vs `trailer/keelstar_after.png` (charge arcs, no circles).

## Addendum Dec 27, 2026 — Zone 3: THE VEILMOTHER (Boss 3) flat audit

Zone 3 (Nebula Shallows) shipped with its boss, THE VEILMOTHER
(Boss 3 Option 1, the recommended concept pick). Full attack audit at
build time, per the standing SOP:

- **Veil Sweeps** (all phases): fan of water orbs + shoved wreckage.
  Bodies: painted `boss_wave_orb` sprite; wreckage uses the painted
  `boss_debris` sprite (the existing "wreck" bullet kind). No flat
  shapes.
- **Faces in the Water** (all phases): spawns mistwraith adds —
  painted `z3_mistwraith` sprite. No body drawn procedurally.
- **Drowning Bell** (P2+): the hazard is a dome of water. Telegraph is
  charge-gathering style (Keelstar precedent): a glow that SWELLS over
  1.15s at the target point — no ring, no circle marker. The fallen
  dome is translucent water shading + rim arcs (timing/edge overlay
  class, same exception as lane edges), over the painted-orb burst.
- **Drowning Choir** (P2+, the one extra designed attack): rotating
  twin-arm spiral — every orb is the painted `boss_wave_orb`.
- **Tidal Sermon** (P3+): three concentric rings of painted wave
  orbs, gap at a random angle. Rings are bullet patterns, not
  telegraph graphics.
- **The Stillness** (P3+): no projectile body at all — her lights go
  out (draw state), then two fast Drowning Bells land on the position
  the player held when the quiet began.
- **Boss body**: single painted sprite `boss_veilmother` (faceless
  bell of dark water, two inner lights, Veilfire at the core) at
  600px. Breakables are the two inner lights (drawn as glow overlays
  on the painted body; broken = dark socket from the generic parts
  pass). No bubble on the boss; Rage = crimson aura + label,
  Defensive = GUARDED label only (bosses-only status system).
- **Zone 3 mob projectiles**: drowner bolts, siren song rings,
  geyser eruptions and tidemine bursts all use the painted
  `boss_wave_orb` (flag `wave_orb`). The Zone 2 addition, the Storm
  Capacitor Hulk, discharges `charged` orbs — the painted
  `boss_arc_orb` path Tempest Fang already uses.
- Contact sheet reviewed at build: Zone 1 drifter/bulwark, Zone 2
  tug, capacitor, all nine Zone 3 sprites, Veilmother, wave orb —
  one painted style throughout.
- Verification: `trailer/zone3_check.gd` — 50 assertions, ALL PASS
  (roster purity, boss set by phase, lights, music variants).

---

# Addendum — Epic Retrofits (Dec 27–28, 2026)

Re-audited after the S3 / T4 / V1 retrofits. Staged captures:
`trailer/retrofit_contact.png` (six shots: S3 pulses, S3 awakening,
T4 spent ground, T4 storm core, V1 wreck reads, V1 vortex), viewed
directly. Verdict: **no flat attack bodies, no ring/disc telegraphs**
in any retrofit mechanic.

- **Stoneheart (S3):** metronome barrage reuses the painted
  boulder-lane gather + painted rocks; Strata Stomp telegraphs with
  inward-spiraling dust motes (timing overlay) over a swelling painted
  asteroid — the stomp body is the painted rock itself. Awakened
  faultline/spike bodies unchanged painted set. No new flat shapes.
- **Tempest Fang (T4):** spent-ground marks are a new PAINTED decal
  (`assets/boss_scorch.png`, sliced by
  `tools/slice_retrofit_sprites.py`); strikes keep the painted
  lightning gather; the Lie reads white-hot via tint only. Storm-core
  ring strikes reuse the same painted set. No flat additions.
- **Veilmother (V1):** three new PAINTED wreck sprites
  (`veil_wreck_bell/chapel/hulls.png`) are her attack tells — bodies,
  not telegraph shapes; inverted form is a new PAINTED vortex sprite
  (`boss_veilmother_vortex.png`); rising bells add an upward glow
  column (light effect); held/curved sermon orbs are the existing
  painted wave orbs. The gold pulse on a surfaced wreck is the
  weak-point glow family (effect, not a body).
- Pipeline note: the first slice of the five new sprites keyed alpha
  backwards (opaque magenta fields in captures); re-sliced with the
  exact Zone 3 keying (inverted alpha + spill suppression) and
  re-captured clean.
