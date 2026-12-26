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
- Kept: boulder barrage/slam/charge/fan/radial/spiral (Daidara),
  junk throws, Keelstar strikes, weld re-knit, fuel vents, debris
  rain/shield (Raiju-9).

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
