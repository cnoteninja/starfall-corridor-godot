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
