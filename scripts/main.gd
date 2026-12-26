extends Node2D
## Starfall Corridor — Godot 4 port of the HTML5 demo.
## Story (STORY.md, Dec 25, 2026): Planetfall's solar reactors cracked
## the sun; eight shards fell. Each ship is a different merc hired by a
## different faction (8 ships = 8 factions) — choosing a ship chooses
## the faction and its plan for a new sun. 9 endings: 8 faction endings
## + secret living-sun ending for a zero-damage full run.
## Demo scope: ONE zone (Asteroid Belt), big scrolling corridor, Boulder King
## boss (guaranteed by 5:00 since Dec 26, 2026). Arena rework Dec 23: longer/wider corridor,
## camera follow, dense converging enemies, spawn-entry protection.
## Ball x Pit rules: powers cap LV3, 3 weapon + 3 accessory slots (Christopher, Dec 23).
## Roster rework Dec 23, 2026: 9 weapons + 11 accessories; Sub-Zero added Dec 24 as weapon #10.
## Dec 24, 2026 (Christopher): Armor Plating / Aegis Shield / Spite Armor removed;
## Salvage Collector + Dash Capacitor added instead (net 10 accessories);
## Repulser Shield added same day as accessory #11 (on-damage knockback, cooldown). Railgun renamed
## Nova Blaster (id "railgun" kept). Separate Ascension tracks Dec 23:
## 14 weapon+weapon + 14 accessory+accessory Ascensions, 8 weapon Triples
## + 6 accessory Triples. Generic Fuse is separate: ANY two LV3 powers
## interact (trait delivery + on-hit secondary), authored Ascensions are prestige. Cross-mixed recipes removed (code parked inert).
## Fuse stays cross-category (fusion, not Ascension).
## Rapid/Split/Drone reclassified to accessories; Ricochet Rounds replaced
## Dec 25, 2026 by Afterburner (faster/farther dash, solar fire trail); Flak Cannon,
## Plasma Saw, Singularity Mines, Hullborer Hive weapons added; Scavenger
## Core / Detonator Rounds accessories added. Cuts same day:
## Armor+Repair merged, Shard Vacuum -> base magnet QoL, Ion Thrusters /
## Dash Capacitor / Targeting Computer removed from draft (code parked).
## Fusion Reactors spread across the run (Christopher, Dec 24: 1-2 more,
## earlier — 6/run. Dec 26, 2026 rebalance: zones ~25% longer and the
## six reactor sources now spawn at even fractions of the run
## (13/25/37/49/61/73% of boss time or kill goal) instead of absolute
## gates whose kill thresholds all tripped in the final minute, and
## reactor offers pause at most once per REACTOR_PAUSE_GAP seconds):
## Ascend an authored LV3
## pair on its own track (CONSUMES both, slots freed, evolved form keeps
## merged effects + bonus), Triple-Ascend three LV3 weapons OR accessories into a
## run-defining form, Fuse any two LV3 powers into a SUPERWEAPON hybrid
## (LV1 = both LV3 abilities full, LV2-3 surge tiers like Ascensions,
## cap LV3, Overclock to LV4 only by sacrifice,
## frees a slot), Overclock one to LV4 by sacrificing another LV3, or Surge.
## Ascension ceiling raised Dec 24, 2026 (Christopher): Ascended LV1 is a
## prestige tier ~= base LV3+ (it consumed two/three LV3s); Ascensions draft
## to LV3 (I/II/III), Triples to LV3, superweapons to LV3, Overclock pushes
## one tier beyond to IV by sacrifice. Each Ascended level is a full tier, never a reset.
## Graphics pass Dec 23: painted sprites (assets/, procedural fallback kept),
## Mobile renderer (GPU pass), pooled 2D lights, bloom, shield shader, parallax nebula.

const W := 960.0
const H := 640.0
const GOAL := 690 # kill gate for boss (5:00 timer also guarantees it)
const BOSS_TIME := 300.0 # boss guaranteed by 5:00 (Dec 26, 2026: zones
# ~25% longer so reactor spawns/fusion offers spread across the run)
# Draft pacing (Dec 25, 2026, Christopher: too fast/too many, constant
# pausing late): first draft at 10 kills, then intervals widen every
# draft (28, 34, 40 ... capped 80) so late game breathes. ~11 picks in
# a full zone instead of ~19. Plus a minimum gap between draft pauses.
const FIRST_UPGRADE_AT := 10 # first draft very early, build starts assembling fast
const DRAFT_INTERVAL_BASE := 28
const DRAFT_INTERVAL_GROWTH := 6
const DRAFT_INTERVAL_MAX := 80
const DRAFT_PAUSE_GAP := 20.0 # seconds of play between draft pauses
# (Dec 26, 2026: raised 14 -> 20. In human-paced runs the kill-based
# thresholds compress in TIME late — build snowball + denser waves trip
# an 80-kill interval in ~14s of play — so the pause gap was the only
# spacing left and drafts landed every 14s through the whole endgame.)
const BOSS_RUNWAY := 45.0 # final seconds before the boss: NO new offer
# pauses at all. Queued drafts/reactors stay held and auto-convert to
# Power Shards when the boss dies (boss-death conversion), so nothing
# is lost — the pre-boss queue dump is gone (Dec 26, 2026).
const REACTOR_PAUSE_GAP := 20.0 # seconds of play between reactor pauses
const REACTOR_SPAWN_GAP := 25.0 # min seconds between reactor-source
# spawns: fraction gates alone still cluster on very fast runs (kill
# rate snowballs), so spawns themselves are spaced by a hard floor
# (Dec 26, 2026, Christopher: fusions bombarded at the end of the level.
# Reactor offers had NO gap at all, so queued reactor pickups presented
# back-to-back; now they breathe like drafts, and any presented offer
# also re-arms the other queue's gap so pauses can't alternate-chain.)
# Seeker linger (Dec 25, 2026, Christopher: targetless seekers stack up
# all over the screen): generous lock-search window, hard cap on how many
# may wait at once, oldest boost off first. Locked seekers unchanged.
const SEEKER_LOCK_WAIT := 4.5 # seconds searching before flying off
const SEEKER_WAIT_MAX := 6 # max targetless seekers waiting on screen
const SEEKER_FLYOFF_TIME := 0.7 # boosted exit, then despawn
const ENEMY_CAP := 95 # level-1 peak cap (140 saved for later zones via ZONE_DIFFICULTY)
const GRID_OFFS := [-1, 0, 1] # Dec 26 optimization: shared spatial-hash neighbour offsets (no per-enemy Array literals)
const ZONE_DIFFICULTY := 0.68 # 1.0 = old 140-cap flood; level 1 runs thinner
const WORLD_H := 2000.0
const BOSS_ZOOM := 0.76 # arena pull-back: ~1263x842 world visible # corridor length (was one 640 screen)
const WORLD_CX := 480.0 # corridor center x (== W/2)

# Parked Dec 23, 2026 at Christopher's word: Gravity Well ("remove this one for now") + Nova Torpedoes ("remove 6")
# + Singularity/Supernova ascensions; Lance Rounds, Heavy Pulse, Nova Rounds ("lance, heavy and nova rounds
# can all be removed") + Railstorm/Executioner/Storm Nova ascensions. Gameplay code left inert below;
# re-add the UPGRADES + EVOLUTIONS entries to bring them back.
const UPGRADES := [
	{"id": "ion", "cat": "WEAPON", "name": "Ion Cannon", "desc": "Replaces your main cannons: hold fire for a constant ion beam in your aim direction. Each level wider and stronger. Split Shot splits the beam."},
	{"id": "railgun", "cat": "WEAPON", "name": "Nova Blaster", "desc": "Charge up a plasma orb that pierces everything in its path. Fully charged, nothing survives the line."},
	{"id": "seeker", "cat": "WEAPON", "name": "Seeker Missiles", "desc": "Frequent homing missiles with splash damage. They hunt rogues down."},
	{"id": "tesla", "cat": "WEAPON", "name": "Tesla Shield", "desc": "Shield bubble shocks everything inside it. Personal space, enforced."},
	{"id": "chain", "cat": "WEAPON", "name": "Chain Lightning", "desc": "Hits arc blue lightning to +1 nearby enemy, 80% damage."},
	{"id": "flak", "cat": "WEAPON", "name": "Flak Cannon", "desc": "Lobs proximity airburst shells at rogue clusters. The armored shell bursts into a fragmentation cone."},
	{"id": "saw", "cat": "WEAPON", "name": "Plasma Saw", "desc": "Plasma blades orbit your ship, shredding and burning anything they touch. Blades cut enemy bullets out of the air. Dash to spin them faster and hit harder."},
	{"id": "singmines", "cat": "WEAPON", "name": "Singularity Mines", "desc": "Drops mines behind you. They pull rogues in, then explode."},
	{"id": "hullborer", "cat": "WEAPON", "name": "Hullborer Hive", "desc": "Launches little drone bugs that latch onto hulls and chew over time. Bugs chew overshields first, stack on one ship, and spread to a new ship when their host dies."},
	{"id": "blackhole", "cat": "WEAPON", "name": "Black Hole", "desc": "Every few seconds, fires a slow gravity round in your aim direction. It pulls nearby enemy ships in and instantly deletes the first normal ship it touches (2 ships at LV3). Elites, mini-bosses and reactor barges resist deletion and take huge damage instead. Bosses take a heavy chunk; aim it at the weak point."},
	{"id": "subzero", "cat": "WEAPON", "name": "Sub-Zero", "desc": "Fires ice shards that freeze enemies in place. Frozen ships cannot move or attack for 1.4s (1.8s LV2, 2.2s LV3) Damage while frozen shatters the ice for bonus AoE shard damage; killing a frozen ship chains the shatter. Elites freeze shorter; bosses resist and only stop briefly."},
	{"id": "acidbomb", "cat": "WEAPON", "name": "Acid Bomb", "desc": "Lobs corrosive bombs that burst into a lingering acidic aerosol cloud. Ships inside melt over time and their armor softens: melted ships take bonus damage from everything. Higher levels: more bombs, bigger longer clouds."},
	{"id": "rapid", "cat": "PASSIVE", "name": "Overclocked Cannons", "desc": "Cannons cycle 55% faster. Fire rate, pure and simple."},
	{"id": "split", "cat": "PASSIVE", "name": "Split Shot", "desc": "+1 projectile per volley in a widening fan. With Ion Cannon, splits the beam into extra beams instead."},
	{"id": "afterburner", "cat": "PASSIVE", "name": "Afterburner", "desc": "Dash is faster and goes farther, and recharges quicker per level. Dashing leaves a trail of solar fire that burns enemies who fly through it."},
	{"id": "drone", "cat": "PASSIVE", "name": "Orbit Drone", "desc": "A drone orbits your ship and auto-fires at the nearest enemy."},
	{"id": "reactor", "cat": "PASSIVE", "name": "Reactor Core", "desc": "+18% damage and +5% fire rate. Damage focus."},
	{"id": "crit", "cat": "PASSIVE", "name": "Crit Core", "desc": "+10% crit chance and +0.7x crit damage. Gold starbursts."},
	{"id": "scavenger", "cat": "PASSIVE", "name": "Scavenger Core", "desc": "Kills restore hull, capped per second. Sustain, not immortality."},
	{"id": "detonator", "cat": "PASSIVE", "name": "Detonator Rounds", "desc": "Kills explode, damaging nearby rogues. Explosions can chain."},
	{"id": "magnet", "cat": "PASSIVE", "name": "Salvage Collector", "desc": "Pulls shards and repairs in from much farther. Every few shards pays a bonus shard, and repair pickups restore 30% more hull per level."},
	{"id": "dash", "cat": "PASSIVE", "name": "Dash Capacitor", "desc": "Dash recharges 20% faster per level. Dashing through ships damages and knocks them back."},
	{"id": "repulser", "cat": "PASSIVE", "name": "Repulser Shield", "desc": "When your hull takes damage, a reflect bubble surrounds your ship for 2.5 seconds: enemy ships are pushed away and enemy fire is reflected back at them. Then it cools down for 50 seconds. Higher levels: shorter cooldown, wider bubble."},
]

# Ascensions: [id, name, component_a, component_b, desc, track].
# SEPARATE TRACKS (Christopher, Dec 23, 2026): weapon Ascensions consume
# weapon+weapon, accessory Ascensions consume accessory+accessory — never
# cross-mixed. Ascending CONSUMES both LV3 components: slots free up for
# new drafts, evolved form keeps merged LV3 effects plus the bonus, and
# consumed powers cannot be re-drafted to stack. Cross recipes removed
# this day (Ion Storm, Godslug, Aegis Field, Tempest Engine, Missile
# Swarm, Cluster Cathedral, Buzzsaw Halo, Fortress Mines, Orbital
# Judgement, Chain Reaction): their effect code is parked inert below.
const EVOLUTIONS := [
	# --- WEAPON track (weapon + weapon)
	["tempestbeam", "Tempest Beam", "ion", "chain", "LV4 ion beam; beam hits arc lightning that re-hits. The storm feeds itself.", "WEAPON"],
	["stormfield", "Storm Field", "ion", "tesla", "LV4 beam inside a giant Tesla bubble. Nothing enters, nothing leaves.", "WEAPON"],
	["homingsun", "Homing Sun", "railgun", "seeker", "Gold always-crit orb, bigger; +2 seekers that hit harder. A sun with escorts.", "WEAPON"],
	["clustersun", "Cluster Sun", "railgun", "flak", "Orb crits at 5x; flak bursts into bomblets that detonate again.", "WEAPON"],
	["skyfallswarm", "Locust Escort", "seeker", "hullborer", "+3 seekers and +2 drone bugs per volley. Missiles escort the swarm.", "WEAPON"],
	["razorstorm", "Razor Storm", "tesla", "saw", "Extra faster saw blade inside a harder-shocking Tesla bubble.", "WEAPON"],
	["judgementstorm", "Static Brood", "chain", "hullborer", "Bugs arc lightning between latched ships, hunt elites and boss parts and chew 80% harder there; chain arcs jump +2.", "WEAPON"],
	["minefield", "Minefield Barrage", "flak", "singmines", "Bomblet flak over armored creeping mines with huge pull. No safe ground.", "WEAPON"],
	["grinderfield", "Grinder Field", "saw", "singmines", "Faster saw halo over armored creeping mines. Pulled in, ground up.", "WEAPON"],
	["lanceofdawn", "Lance of Dawn", "ion", "railgun", "LV4 beam AND unstable orb, crits at 5x. Dawn breaks the line.", "WEAPON"],
	["twinsing", "Twin Singularities", "blackhole", "singmines", "Black Hole fires faster with a wider pull and deletes +1 ship; Singularity Mines pull much harder and blast bigger.", "WEAPON"],
	["cryostorm", "Cryo Storm", "subzero", "tesla", "Sub-Zero fires +2 shards faster; frozen ships shatter in a frost nova that chills nearby ships inside a harder Tesla bubble.", "WEAPON"],
	["frozensing", "Frozen Singularity", "blackhole", "subzero", "Gravity rounds drag ships into a freezing core; periodic frozen singularity pulls and chills everything near it.", "WEAPON"],
	["staticbrood2", "Brood Lightning", "chain", "saw", "Saw blades throw chain lightning to nearby ships as they orbit.", "WEAPON"],
	["corrosionbarrage", "Corrosion Barrage", "acidbomb", "flak", "Acid bombs burst into wider clouds; flak bomblets rain into the melt and splash acid everywhere.", "WEAPON"],
	["meltingbrood", "Melting Brood", "acidbomb", "hullborer", "Drone bugs chew melted hulls much harder and acid clouds hatch fresh bugs on ships inside.", "WEAPON"],
	# --- ACCESSORY track (accessory + accessory)
	["glasscannon", "Glass Cannon", "reactor", "crit", "Huge damage and crit, hull capped low. Kill first or die.", "PASSIVE"],
	["harvestfield", "Harvest Field", "magnet", "scavenger", "Huge collector field. Kills heal more, repairs restore much more, overheal becomes a shield.", "PASSIVE"],
	["pinball", "Solar Fan", "split", "afterburner", "+1 projectile; your dash solar-fire trail is wider, lasts longer and burns much harder.", "PASSIVE"],
	["carrier", "Carrier Wing", "split", "drone", "+2 orbit drones, drones fire split shots. Your squadron.", "PASSIVE"],
	["overdrive", "Heat Slug", "rapid", "reactor", "Hold fire to build heat. Every 10th shot is an overcharged slug. Release to vent.", "PASSIVE"],
	["slipstream", "Slipstream", "dash", "rapid", "Dash recharges far faster, dash hits harder, cannons cycle 15% faster. Never stop moving.", "PASSIVE"],
	["hive", "Hive Carrier", "drone", "reactor", "+2 drones, split drone shots, fire rate +15%.", "PASSIVE"],
	["bulletstorm", "Afterburn Storm", "rapid", "afterburner", "Fire rate +35%, dash recharges far faster, solar fire trail burns much harder.", "PASSIVE"],
	["clusterrounds", "Cluster Rounds", "detonator", "split", "+1 projectile; kill explosions are bigger and spray shrapnel.", "PASSIVE"],
	["phaseassassin", "Phase Assassin", "dash", "crit", "Dash through ships for heavy damage; your next shots after a dash always crit.", "PASSIVE"],
	["tractorwing", "Tractor Wing", "magnet", "drone", "+1 orbit drone and a huge collector field. Your wing sweeps the corridor clean.", "PASSIVE"],
	["shockwave", "Shockwave Protocol", "repulser", "dash", "Repulser bubble is wider, pushes harder, damages ships it pushes, and cools down much faster.", "PASSIVE"],
	["blastwave", "Blastwave Protocol", "repulser", "detonator", "Ships pushed by your reflect bubble explode and chain into nearby ships.", "PASSIVE"],
	["thornharvest", "Thorn Harvest", "repulser", "scavenger", "Your reflect bubble damages ships it pushes and heals you.", "PASSIVE"],
]

# Triple Ascensions: [id, name, comp_a, comp_b, comp_c, desc, track].
# Three LV3s on ONE track (all weapons or all accessories), consumed
# into one run-defining form. Late-run payoff: deliberately broken-amazing.
const TRIPLE_ASCENSIONS := [
	# --- WEAPON triples
	["zeus", "ZEUS PROTOCOL", "ion", "chain", "tesla", "Storm god: LV4 ion beam, giant Tesla bubble, lightning strikes hammer the whole screen.", "WEAPON"],
	["solar", "SOLAR ECLIPSE", "railgun", "seeker", "flak", "A miniature sun: colossal always-crit Nova Blaster orb that detonates on contact, missile swarm and bomblet flak behind it.", "WEAPON"],
	["horizon", "EVENT HORIZON", "ion", "railgun", "tesla", "A walking singularity: unstable Nova Blaster orb, LV4 beam, and gravity pulses that drag rogues in and crush them.", "WEAPON"],
	["skyfall", "HULLBREAKER PROTOCOL", "ion", "flak", "hullborer", "LV4 ion beam, rapid bomblet flak, and periodic drone-bug barrages that infest the whole screen.", "WEAPON"],
	["abszero", "ABSOLUTE ZERO", "subzero", "tesla", "chain", "Frozen storm: max Sub-Zero shards, LV4 Tesla bubble, chain lightning, and frost novas that freeze nearby ships in place.", "WEAPON"],
	["frozenhorizon", "FROZEN HORIZON", "blackhole", "singmines", "subzero", "Gravity mines and black holes drag ships into a freezing core that chills and crushes them.", "WEAPON"],
	["grindercat", "GRINDER CATHEDRAL", "saw", "singmines", "tesla", "Mines pull ships into a huge saw-and-Tesla grinder around your ship.", "WEAPON"],
	["staticswarm", "STATIC SWARM", "seeker", "hullborer", "chain", "Missiles and drone bugs arc lightning between ships; the swarm is wired together.", "WEAPON"],
	["meltdown", "MELTDOWN PROTOCOL", "acidbomb", "flak", "singmines", "Mines drag ships into huge acid clouds while bomblet flak rains through the melt. Nothing keeps its shape.", "WEAPON"],
	# --- ACCESSORY triples (Christopher, Dec 23: three accessories, crazy ones)
	["glassstar", "GLASS STAR", "reactor", "crit", "rapid", "Damage, crit and fire rate through the roof, hull capped at 70. A star that shatters or shines.", "PASSIVE"],
	["slipstreamsov", "SLIPSTREAM SOVEREIGN", "dash", "magnet", "rapid", "Near-constant dashing that hits harder, vacuum collector field, faster cannons. You are the weather.", "PASSIVE"],
	["carriongod", "CARRION GOD", "scavenger", "detonator", "magnet", "Kills heal, explode and build overheal shield; the collector field drags every scrap home.", "PASSIVE"],
	["swarmsovereign", "SWARM SOVEREIGN", "drone", "split", "afterburner", "Drone fleet firing split shots everywhere over a huge solar-fire dash trail. Bullet cathedral, accessory edition.", "PASSIVE"],
	["bloodengine", "BLOOD ENGINE", "scavenger", "rapid", "detonator", "Kill chains heal, explode and spin the cannons faster. Momentum is life.", "PASSIVE"],
	["thornsov", "THORN SOVEREIGN", "repulser", "dash", "scavenger", "Reflect bubble damages and heals, thorn shockwaves fire around you, cooldown much faster.", "PASSIVE"],
]

# Overclock LV4 effect text (sacrifice a different LV3 power on a Fusion Reactor)
const OVERCLOCK_DESC := {
	"ion": "LV4: UNSTABLE — wider, hotter beam, violent flicker, arcs jump to a nearby rogue.",
	"railgun": "LV4: UNSTABLE — faster charge, massive orb, orange lightning. Whole line, gone.",
	"seeker": "LV4: +2 bigger missiles, huge unstable splash, fire-and-smoke trails.",
	"tesla": "LV4: UNSTABLE — huge shield bubble, heavy shock damage inside.",
	"chain": "LV4: UNSTABLE — thicker arcs, branching sparks, +2 jumps.",
	"flak": "LV4: triple shells, huge blast radius, shrapnel storm.",
	"saw": "LV4: dual huge blades on a wide, fast orbit. A blender halo that eats bullets.",
	"singmines": "LV4: rapid drops, enormous pull radius, crushing blasts.",
	"hullborer": "LV4: six bugs per volley, faster chewing, longer latch, hosts can hold 8 bugs.",
	"blackhole": "LV4: a round every 4s, huge pull, deletes 3 ships, resisting ships take even more damage.",
	"subzero": "LV4: six ice shards about every second, freezes ships in place for 2.8s, weakened ships take +28% hull damage.",
	"acidbomb": "LV4: UNSTABLE — three huge bombs, enormous long-lived clouds that melt armor fast.",
	"rapid": "LV4: cannons cycle 90% faster again. A hose of light.",
	"split": "LV4: +2 projectiles per volley.",
	"afterburner": "LV4: UNSTABLE — dash is much faster and farther, recharges in a blink, and the solar fire trail is huge and burns hard.",
	"drone": "LV4: +2 sparking overdrive drones. Your own escort wing.",
	"reactor": "LV4: +30% damage and +10% fire rate.",
	"crit": "LV4: +15% crit chance and +1.2x crit damage.",
	"scavenger": "LV4: 1.5 hull per kill, up to 8 hull/sec.",
	"detonator": "LV4: huge kill explosions that chain deep.",
	"magnet": "LV4: enormous collector field, bonus shard every 2 shards, repairs restore +120%.",
	"dash": "LV4: dash recharges in under half a second and hits like a lance.",
	"repulser": "LV4: reflect bubble lasts 3 seconds, huge and hard-pushing, 30s cooldown.",
}

const ASC_MAX_LEVEL := 3 # Ascension draft cap I/II/III (Christopher Dec 24: max 3; LV1 ~= base LV3+)
const TRIPLE_MAX_LEVEL := 3 # Triple draft cap I/II/III (LV1 ~= three base LV3s)
const HYBRID_MAX_LEVEL := 3 # superweapon draft/fission cap (Christopher Dec 25: cap 3 like Ascensions)
const HYBRID_OVERCLOCK_LEVEL := 4 # superweapon IV only via Overclock sacrifice
const AUTO_SALVAGE_AMOUNT := 50 # maxed draft/reactor auto-converts to this ◆ (old Salvage card value)
const ROMAN := ["I", "II", "III", "IV", "V", "VI", "VII", "VIII"]

func asc_max_level(id: String) -> int:
	return TRIPLE_MAX_LEVEL if is_triple_ascension(id) else ASC_MAX_LEVEL


func asc_tier_label(id: String, lvl: int) -> String:
	# Prestige framing: Ascended I already outranks a base LV3.
	var stars = "★★★" if is_triple_ascension(id) else "★"
	return stars + " ASCENDED " + ROMAN[clampi(lvl - 1, 0, ROMAN.size() - 1)]


func asc_power_note(id: String, lvl: int) -> String:
	# Plain power comparison so LV1 never reads as a reset/weaker.
	if is_triple_ascension(id):
		return "Power tier: beyond three LV3s (+" + str(lvl - 1) + " tiers)"
	return "Power tier: LV3+ base (+" + str(lvl - 1) + " tiers)"


func asc_next_gain(id: String, lvl: int) -> String:
	var triple = is_triple_ascension(id)
	var gain = "+85% damage, +22% fire rate, +1 chain jump, bigger shots, +8% crit" if triple else "+50% damage, +14% fire rate, bigger shots, +5% crit"
	if lvl + 1 == 2:
		gain += ", ASCENSION NOVA unlocks"
	if lvl + 1 >= 3:
		gain += ", chain nova arcs, +1 projectile, +1 chain"
	return gain


const ASC_PLAIN_DESC := {
	"tempestbeam": "Ion Cannon + Chain Lightning: max beam, and beam hits arc lightning to nearby enemies.",
	"stormfield": "Ion Cannon + Tesla Shield: max beam inside a huge electric bubble that shocks enemies.",
	"homingsun": "Nova Blaster + Seeker Missiles: huge always-crit orb, plus 2 stronger homing missiles.",
	"clustersun": "Nova Blaster + Flak Cannon: orb crits for 5x, flak bursts into exploding bomblets.",
	"skyfallswarm": "Seeker Missiles + Hullborer Hive: +3 homing missiles and +2 drone bugs every volley.",
	"razorstorm": "Tesla Shield + Plasma Saw: extra faster saw blade inside a stronger electric bubble.",
	"judgementstorm": "Chain Lightning + Hullborer Hive: latched bugs arc lightning to nearby ships, hunt elites and boss parts, and chew harder there.",
	"minefield": "Flak Cannon + Singularity Mines: bomblet flak plus armored mines that pull enemies in.",
	"grinderfield": "Plasma Saw + Singularity Mines: faster saw halo plus mines that pull enemies into it.",
	"lanceofdawn": "Ion Cannon + Nova Blaster: max beam and max orb, crits deal 5x damage.",
	"twinsing": "Black Hole + Singularity Mines: faster gravity rounds with wider pull that delete an extra ship; mines pull much harder and blast bigger.",
	"cryostorm": "Sub-Zero + Tesla Shield: +2 faster ice shards, frozen ships shatter into a frost nova, electric bubble shocks harder.",
	"glasscannon": "Reactor Core + Crit Core: much more damage and crit, but your max hull is capped low.",
	"harvestfield": "Salvage Collector + Scavenger Core: huge pickup field, kills heal more, repair pickups restore much more, healing past full hull becomes a shield.",
	"pinball": "Split Shot + Afterburner: +1 projectile, and dashing leaves a wider, longer, harder-burning solar fire trail.",
	"carrier": "Split Shot + Orbit Drone: +2 drones, and your drones fire split shots.",
	"overdrive": "Overclocked Cannons + Reactor Core: holding fire builds heat and fire rate; every 10th shot is a huge piercing slug, releasing vents a shockwave.",
	"slipstream": "Dash Capacitor + Overclocked Cannons: dash recharges far faster and hits harder; cannons fire 15% faster.",
	"hive": "Orbit Drone + Reactor Core: +2 drones with split shots and 15% faster fire rate.",
	"bulletstorm": "Overclocked Cannons + Afterburner: 35% faster fire, dash recharges far faster, solar fire trail burns much harder.",
	"clusterrounds": "Detonator Rounds + Split Shot: +1 projectile, kill explosions are bigger and spray shrapnel.",
	"phaseassassin": "Dash Capacitor + Crit Core: dashing through ships deals heavy damage and your next shots always crit.",
	"tractorwing": "Salvage Collector + Orbit Drone: +1 drone and a huge field that pulls shards and repairs to you.",
	"shockwave": "Repulser Shield + Dash Capacitor: reflect bubble is wider, damaging, and cools down much faster.",
	"zeus": "Ion + Chain + Tesla: max beam, huge electric bubble, lightning strikes hit enemies across the screen.",
	"solar": "Nova Blaster + Seekers + Flak: giant always-crit orb that explodes, missile swarm, bomblet flak.",
	"horizon": "Ion + Nova Blaster + Tesla: max beam and orb, gravity pulses pull enemies in and crush them.",
	"skyfall": "Ion + Flak + Hullborer Hive: max beam, rapid bomblet flak, and bug barrages infest nearby ships.",
	"abszero": "Sub-Zero + Tesla + Chain Lightning: max ice shards, max electric bubble, chain arcs, and frost novas that freeze nearby ships in place.",
	"corrosionbarrage": "Acid Bomb + Flak Cannon: wider acid clouds, and flak bomblets splash acid into the melt.",
	"meltingbrood": "Acid Bomb + Hullborer Hive: bugs chew melted hulls harder, acid clouds hatch bugs on ships inside.",
	"meltdown": "Acid Bomb + Flak + Singularity Mines: mines pull ships into huge acid clouds under bomblet rain.",
	"frozensing": "Black Hole + Sub-Zero: gravity pulls ships in and freezes them; a frozen singularity pulses ahead of you.",
	"staticbrood2": "Chain Lightning + Plasma Saw: orbiting saw blades arc lightning to nearby ships.",
	"blastwave": "Repulser Shield + Detonator Rounds: ships pushed by the reflect bubble explode into their neighbours.",
	"thornharvest": "Repulser Shield + Scavenger Core: reflect bubble damages pushed ships and heals you.",
	"frozenhorizon": "Black Hole + Singularity Mines + Sub-Zero: gravity drags ships into a freezing, crushing core.",
	"grindercat": "Plasma Saw + Singularity Mines + Tesla Shield: mines pull ships into your saw and electric bubble.",
	"staticswarm": "Seeker Missiles + Hullborer Hive + Chain Lightning: missiles and bugs arc lightning between ships.",
	"thornsov": "Repulser Shield + Dash Capacitor + Scavenger Core: damaging, healing reflect bubble plus thorn shockwaves.",
	"glassstar": "Reactor + Crit + Rapid: huge damage, crit and fire rate, but max hull capped at 70.",
	"slipstreamsov": "Dash Capacitor + Salvage Collector + Overclocked Cannons: dash almost constantly with shockwaves, vacuum up every pickup, cannons fire faster.",
	"carriongod": "Scavenger + Detonator + Salvage Collector: kills heal you, explode, and build an overheal shield; pickups fly to you.",
	"swarmsovereign": "Drone + Split + Afterburner: drone fleet firing split shots everywhere, and your dash trail is a huge solar fire wake.",
	"bloodengine": "Scavenger + Rapid + Detonator: kill chains heal you, explode, and speed up your cannons.",
}


func asc_plain_desc(id: String) -> String:
	return str(ASC_PLAIN_DESC.get(id, ascension_entry(id).get("desc", "")))


var state = "title" # title / playing / upgrade / warning / boss / dead / win
var paused = false
var pause_sel = 0 # 0 resume 1 restart 2 quit title 3 quit game
var pause_confirm = -1 # armed quit button awaiting second press
var player = {}
var bullets: Array = []
var ebullets: Array = []
var enemies: Array = []
var particles: Array = []
var pickups: Array = []
var floaters: Array = []
var rings: Array = []
var arcs: Array = [] # lightning polylines {pts, life, color, width}
var afterimages: Array = []
var stars: Array = []
var boss = {}
var choices: Array = []
var upgrades = {}
var kills = 0
var run_kills = 0
var next_upgrade_at = FIRST_UPGRADE_AT
var run_time = 0.0
var score = 0
var shards = 0
var multiplier = 1.0
var mult_timer = 0.0
var streak = 0
var streak_t = 0.0
var best_chain = 0
var evo_count = 0
var oc_count = 0
var spawn_timer = 0.0
var surge_timer = 118.0 # first surge ~1:58, after first mini-boss (1:45)
var cam = Vector2.ZERO # world coord of viewport top-left
var banner_text = ""
var banner_t = 0.0
var warning_t = 0.0
var warning_dur = 2.6 # full boss-intro length (warning + entrance)
var view_zoom = 1.0 # boss arena pull-back (Dec 26 redesign)
var arena_open = 0.0 # 0 = corridor, 1 = boss arena widened
var arena_rubble: Array = []
var hurt_flash = 0.0
var shake = 0.0
var shake_on = true
var autofire = false
var music_on = true
var sfx_on = true
var reticle_on = true # ship aiming reticle (Options, saved, default on)
var reactor_mode = false
var pending_draft = 0 # queued draft offers (presented at frame end / after a pick)
var drafts_earned = 0 # drafts earned this zone (drives widening intervals)
var draft_prev_at = 0 # kills at last draft threshold (HUD progress)
var draft_pause_cd = 0.0 # play-seconds before the next draft may pause
var pending_reactors = 0 # queued Fusion Reactor offers
var reactor_pause_cd = 0.0 # play-seconds before the next reactor may pause
var reactor_spawn_cd = 0.0 # play-seconds before the next reactor source spawns
var pending_boss = false # GOAL/timer boss queued behind pending offers
var offer_mouse_pos = Vector2(-9999, -9999)
var overclock_step = 0 # 0 off, 1 pick first, 2 pick second (list screens)
var overclock_target = ""
var list_mode = "" # "overclock" / "fuse" / "ascend" list screens
var fusions: Array = [] # generic SUPERWEAPON hybrids: {comps: [ids], level: 1-3 (4 if overclocked), cat, overclocked} (LV1 = both LV3 abilities full)
var sing_mines: Array = []
var black_holes: Array = [] # Black Hole rounds: {pos, vel, life, deletes, seed} # Singularity Mines: {pos, arm_t, fuse_t, life, scan_t}
var hull_bugs: Array = [] # Hullborer drone bugs: {pos, vel, state, target, boss, part_id, latch_t, tick_t, seed}
var acid_bombs: Array = [] # Acid Bomb lobbed bombs: {pos, vel, target, t, fuse, seed}
var acid_clouds: Array = [] # aerosol clouds: {pos, r, life, max, dps, tick_t, seed, rot}
var solar_trail: Array = [] # Afterburner dash fire: {pos, r, life, max, dps, tick_t, seed}
var pending_blasts: Array = [] # Cluster Cathedral bomblets: {pos, t, radius, dmg}
var cryo_bombs: Array = [] # Lancer CRYO BOMB pending shatter: {pos, t, radius}
var ascended_components: Array = [] # powers consumed by Ascensions (no re-draft stacking)
var fusion_count = 0
var rerolls = 1
var banishes = 1
var banished = {}
var mini_done = [false, false] # mini-boss squadrons at 37% / 61% of the run
var carrier_done = [false, false, false, false] # reactor barges at 13/25/49/73%
# --- contract unlocks (Dec 25, 2026 redesign, Christopher): three
# playstyle branches -- CAPTAIN (cybernetics/implants/tools), SHIP
# (black-market mods), CREW (hire contracts). Merc Shardworks is a
# black market shop; Power Shards are the galactic currency. Unlock all 15 eventually, but EQUIP only 5 before
# launch (loadout slots): collecting stays fun, power stays capped.
# Old starting-gear / protocol / trail nodes are retired; owned ones
# refund full contract pay on load (META_RETIRED below).
const META_NODES := [
	{"id": "swift_hands", "name": "Swift Hands", "cost": 240, "desc": "Reflex implants, black-market grade. Move 8% faster.", "kind": "captain"},
	{"id": "second_wind", "name": "Second Wind", "cost": 400, "desc": "Adrenal implant. Dash recharges 20% faster.", "kind": "captain"},
	{"id": "ghost_step", "name": "Ghost Step", "cost": 600, "desc": "Phase implant. Dashing passes through enemy bullets - they do not hit you.", "kind": "captain"},
	{"id": "near_miss", "name": "Near-Miss", "cost": 600, "desc": "Combat sensor implant. Bullets that barely miss you pay +2 Power Shards each.", "kind": "captain"},
	{"id": "ace", "name": "Ace", "cost": 900, "desc": "Neural overclock. +1 dash charge, but hull -10%. No warranty.", "kind": "captain"},
	{"id": "wide_scoop", "name": "Wide Scoop", "cost": 300, "desc": "Ship mod: tractor scoop. Shard magnet radius +90.", "kind": "ship"},
	{"id": "rapid_cycler", "name": "Rapid Cycler", "cost": 450, "desc": "Ship mod: cannon cycler. Main cannon fire rate +6%.", "kind": "ship"},
	{"id": "reinforced_frame", "name": "Reinforced Frame", "cost": 450, "desc": "Ship mod: heavy plating. +20 hull, but move 5% slower.", "kind": "ship"},
	{"id": "extra_cell", "name": "Extra Cell", "cost": 700, "desc": "Ship mod: spare power cell. +1 special charge per run (4, not 3).", "kind": "ship"},
	{"id": "reactor_tuner", "name": "Reactor Tuner", "cost": 700, "desc": "Ship mod: reactor tuner. Fusion Reactor SURGE levels 3-5 powers, not 1-5.", "kind": "ship"},
	{"id": "gunner", "name": "Gunner", "cost": 400, "desc": "Crew contract: gunner. Cannon shots bend slightly toward nearby enemies.", "kind": "crew"},
	{"id": "engineer", "name": "Engineer", "cost": 550, "desc": "Crew contract: engineer. Repairs 1 hull / 10s out of combat (5s no damage).", "kind": "crew"},
	{"id": "navigator", "name": "Navigator", "cost": 550, "desc": "Crew contract: navigator. Boss weak points stay marked 7s, not 4.5s.", "kind": "crew"},
	{"id": "scavenger_crew", "name": "Scavenger", "cost": 750, "desc": "Crew contract: scavenger. Strips wrecks - Power Shards +15% at run end.", "kind": "crew"},
	{"id": "quartermaster", "name": "Quartermaster", "cost": 900, "desc": "Crew contract: quartermaster. +1 reroll and +1 banish every run.", "kind": "crew"},
]
const META_LOADOUT_MAX := 5
# Retired Dec 25, 2026 nodes -> full refund on first load after redesign.
const META_RETIRED := {"reroll2": 240, "banish2": 240, "trail_gold": 320,
	"trail_purple": 320, "magnet_qol": 400, "start_rail": 480,
	"start_seeker": 480, "acc_magnet": 480, "acc_dash": 480,
	"start_tesla": 600, "start_chain": 600, "acc_shield": 560,
	"start_flak": 560, "start_saw": 600, "start_mines": 640,
	"start_drone": 720, "start_hullborer": 720, "start_meteor": 720,
	"reroll3": 800, "protocol_wide": 1000, "protocol_deep": 1000}
# Constellation layout: Captain west, Ship east, Crew south arc.
const META_POS := [
	Vector2(330, 132), Vector2(245, 150), Vector2(175, 208), Vector2(162, 288), Vector2(218, 352),
	Vector2(630, 132), Vector2(715, 150), Vector2(785, 208), Vector2(798, 288), Vector2(742, 352),
	Vector2(318, 402), Vector2(400, 434), Vector2(480, 444), Vector2(560, 434), Vector2(642, 402),
]
const META_LINKS := [
	[0, 1], [1, 2], [2, 3], [3, 4],
	[5, 6], [6, 7], [7, 8], [8, 9],
	[10, 11], [11, 12], [12, 13], [13, 14],
]
const META_CORE := Vector2(480, 258)
const META_CORE_LINKS := [0, 5, 12] # one spoke per branch
# Ship select (Christopher, Dec 23: "Do it all"): distinct silhouette/tint,
# starting loadout, perk, weakness, contract-pay unlock. Dec 25, 2026:
# ship = merc = faction; plan/ending are that faction's plain-line plan.
const SHIPS := [
	{"id": "standard07", "name": "EMBER RUNNER", "faction": "Planetfall Command", "faction_id": "planetfall", "faction_short": "PLANETFALL", "cost": 0,
		"tint": Color(1.0, 1.0, 1.0), "sx": 1.0, "sy": 1.0,
		"loadout": "Balanced cannons", "perk": "No weakness. Reliable in every build.", "weak": "No specialty perk.", "demo": true, "story": "Planetfall built the reactors that cracked the sun. Ember Runner is their merc: collect the eight shards and restart the sunrise they broke.", "plan": "PLAN: Restart the reactors. Bring back the sunrise they broke.", "ending": "The reactors drink again, slower this time. Vespera gets its sunrise back - owned by the company that broke it.", "special": "NOVA BOMB", "special_desc": "Clears the screen of trash mobs. Weak vs boss ships."},
	{"id": "lancer", "name": "LANCER", "faction": "Iron Concord", "faction_id": "iron_concord", "faction_short": "IRON CONCORD", "cost": 600,
		"tint": Color(0.72, 0.86, 1.12), "sx": 1.16, "sy": 0.72,
		"loadout": "Energy Bolts — piercing, slows enemies", "perk": "+18% speed · dash recharges 35% faster · +10% crit", "weak": "Hull 75. Fast, fragile.", "demo": true, "story": "The Iron Concord hired Lancer, one of the best mercs in the galaxy. Collect the shards. Nobody else gets to own the sun.", "plan": "PLAN: Forge the shards into a weapon no fleet dares challenge.", "ending": "The shards become a forge-heart no fleet dares challenge. The sun returns with a throttle, and the Concord holds it.", "special": "CRYO BOMB", "special_desc": "Aim a cryo blast: weak ships freeze solid and shatter. Tough ships and bosses take +50% damage and attack slower for 6s. Weak direct damage vs boss ships."},
	{"id": "bastion", "name": "BASTION", "faction": "Dawnbound", "faction_id": "dawnbound", "faction_short": "DAWNBOUND", "cost": 800,
		"tint": Color(1.12, 0.98, 0.72), "sx": 0.88, "sy": 1.28,
		"loadout": "Dawnlight Bolts — light-infused shots + Dash/Collector LV1", "perk": "Hull 150 · dash + collector start", "weak": "22% slower · bigger target.", "demo": true, "story": "The Dawnbound hired Bastion to gather the holy remains. To them the shards are not power. They are their dead god.", "plan": "PLAN: Resurrect their star-god.", "ending": "The god opens its eyes over Vespera. The Dawnbound call it resurrection. Everyone else learns to live under it.", "special": "CATHEDRAL BELL", "special_desc": "Shockwave + shield + repair. Weak vs boss ships."},
	{"id": "wraith", "name": "WRAITH", "faction": "The Listener", "faction_id": "listener", "faction_short": "LISTENER", "cost": 900,
		"tint": Color(0.72, 0.62, 1.05), "sx": 1.06, "sy": 0.78,
		"loadout": "Void Needles — deletes ships it kills", "perk": "+12% speed · post-dash shots backstab crit", "weak": "Hull 70. One mistake hurts.", "demo": true, "story": "The Listener hired Wraith. Nobody knows where the Listener came from, or why it wants the shards carried out of the dark.", "plan": "PLAN: Take the sun away to wherever they came from.", "ending": "The shards leave the system with the Listener. The dark stays forever, and all life here ends with it.", "special": "VOID BLOSSOM", "special_desc": "Blink-strike chain through the nearest enemies. Weak vs boss ships."},
	{"id": "carrier", "name": "CARRIER", "faction": "Wakeborn Fleet", "faction_id": "wakeborn", "faction_short": "WAKEBORN", "cost": 1000,
		"tint": Color(0.72, 1.08, 1.02), "sx": 0.96, "sy": 1.18,
		"loadout": "Dual Unguided Missiles — light splash + Orbit Drone LV1", "perk": "Drone damage +45% · wingmate from launch", "weak": "Missiles -25% · hull 90.", "demo": true, "story": "The Wakeborn Fleet hired Carrier. A nomad fleet with no home world wants a sun it can carry with it.", "plan": "PLAN: A portable sun. A home for the fleet.", "ending": "The fleet anchors around its own small sun. The Wakeborn finally have a home - and it moves with them.", "special": "WINGMATE STRIKE", "special_desc": "Drone swarm barrage on everything. Weak vs boss ships."},
	{"id": "pyre", "name": "PYRE", "faction": "Helion Combine", "faction_id": "helion", "faction_short": "HELION", "cost": 1100,
		"tint": Color(1.18, 0.72, 0.48), "sx": 1.0, "sy": 1.06,
		"loadout": "Flaming Rounds + Flak Cannon LV1", "perk": "Flak/Hullborer +35% · regular shot on fire, cooled rounds -5% damage; firing builds gun heat, full heat fires overheated burn rounds", "weak": "Hull 80 · stop firing to cool the main gun.", "demo": true, "story": "Helion Combine hired Pyre. Helion does not want to save the sunrise. Helion wants to own it.", "plan": "PLAN: Own the sunrise. Meter the daylight.", "ending": "Morning comes back with a price list. Helion meters the daylight and leases sunrise to freezing worlds.", "special": "SOLAR FLARE", "special_desc": "Ignites the whole screen. Weak vs boss ships."},
	{"id": "scavenger_ship", "name": "JACKAL", "faction": "The Cartel", "faction_id": "cartel", "faction_short": "CARTEL", "cost": 700,
		"tint": Color(0.82, 1.08, 0.68), "sx": 0.95, "sy": 1.14,
		"loadout": ".45 Ballistic Rounds + Scavenger Core LV1", "perk": "+35% Power Shards · huge magnet · kill repair", "weak": "Damage -10% · hull 90.", "demo": true, "story": "The Cartel hired Jackal on percentage. Eight shards are the biggest score in the galaxy, if the price is right.", "plan": "PLAN: Sell the shards. Ransom the sunrise.", "ending": "The shards go to the highest bidder. The sunrise returns - after the Cartel is paid in full.", "special": "SCRAP STORM", "special_desc": "Vortex drags in and shreds trash for shards + hull. Weak vs boss ships."},
	{"id": "glasswing", "name": "GLASSWING", "faction": "Machine Collective", "faction_id": "machines", "faction_short": "MACHINES", "cost": 1200,
		"tint": Color(0.82, 1.12, 1.18), "sx": 1.1, "sy": 0.9,
		"loadout": "Prism Repeater — beam pulses beam out to nearby ships on hit", "perk": "Damage +55% · +15% crit · +8% speed", "weak": "Hull 45. Beautiful. Breakable.", "demo": true, "story": "The Machine Collective hired Glasswing. The machines need power, and the shards are more power than anything left.", "plan": "PLAN: The sun as a power source for the machines.", "ending": "The machines take the sun as their power source. The lights stay on - for them first.", "special": "LISTENER SCREAM", "special_desc": "Shatters trash, freezes the rest. Weak vs boss ships."},
]
var selected_ship = "standard07"
var ship_unlocks = {"standard07": true}
var ship_sel = 0
var stage_sel = 0
var selected_stage = 0
var ships_return = "title"
var special_charges = 3 # ship special weapon, 3 uses per run
var special_flash_t = 0.0
var special_flash_col = Color.WHITE # where ship-select Back goes: title or stages
# Stage select (Christopher, Dec 23): title -> stage select -> ship select.
# Demo: Zone 1 playable, Zones 2-8 locked previews of the full campaign.
const STAGES := [
	{"name": "ASTEROID BELT", "boss": "Daidara", "fragment": "STONEHEART", "note": "Recover the fragment. Bring Vespera a sunrise.", "unlocked": true, "pos": Vector2(168, 408), "threat": 1, "faction": "Planetfall reactors cracked the sun here", "lore": "Core heat is rationed and the sky stays black. Planetfall wants its sunrise back. Every faction is listening.", "taunt": "YOU ARE STANDING ON ME."},
	{"name": "DERELICT FLEET", "boss": "Raiju-9", "fragment": "KEELSTAR", "note": "Dead ships, live salvage claims.", "unlocked": false, "pos": Vector2(252, 326), "threat": 2, "faction": "Cartel salvage claim · Wakeborn wrecks", "lore": "The Cartel claims every wreck here, Keelstar included. Wakeborn families in the hulls need that shard for a home.", "taunt": "Every wreck is mine. So is the storm."},
	{"name": "NEBULA SHALLOWS", "boss": "Nebula Witch", "fragment": "VEILFIRE", "note": "The Dawnbound are already singing here.", "unlocked": false, "pos": Vector2(348, 388), "threat": 2, "faction": "Dawnbound sacred site", "lore": "To the Dawnbound, Veilfire is a piece of their dead god. Their plan is resurrection, not repair.", "taunt": "The god is scattered. Come and kneel in the pieces."},
	{"name": "ICE RING", "boss": "Frost Admiral", "fragment": "PALE CROWN", "note": "What Vespera becomes, if you fail.", "unlocked": false, "pos": Vector2(428, 282), "threat": 3, "faction": "Iron Concord naval blockade", "lore": "The Concord rings cold fire with guns. Their plan: a forged sun no fleet would dare challenge.", "taunt": "Turn back, mercenary. Winter has a fleet now."},
	{"name": "SOLAR FLARE RUN", "boss": "Forge Tyrant", "fragment": "FORGEHEART", "note": "The Iron Concord forge never cools.", "unlocked": false, "pos": Vector2(518, 338), "threat": 4, "faction": "Dravos foundry-ship", "lore": "Forgeheart is the Concord plan made metal: a sun with a throttle, a foundry, and a threat.", "taunt": "Bring me the heart. I will give it work."},
	{"name": "BLACK MARKET PORT", "boss": "Dockmaster", "fragment": "GILDED SEED", "note": "The Cartel prices everything. Even suns.", "unlocked": false, "pos": Vector2(586, 224), "threat": 4, "faction": "Cartel auction · every faction present", "lore": "The Cartel will auction the Gilded Seed to the highest bidder. Every faction sends a buyer. Nobody sends a fleet.", "taunt": "No credit. No mercy. Bidding starts at a sunrise."},
	{"name": "DEAD STAR", "boss": "Void Reaper", "fragment": "WIDOW'S EYE", "note": "The machines buried their dead here.", "unlocked": false, "pos": Vector2(498, 148), "threat": 5, "faction": "Machine Collective graveyard", "lore": "Dead machines drift around the Widow's Eye. The Collective wants its power back, whatever it costs the living.", "taunt": "Your side was chosen for you, shard-runner. The dark already knows."},
	{"name": "GATEKEEPER DOOR", "boss": "The Listener", "fragment": "FIRST LIGHT", "note": "Something on the other side is listening.", "unlocked": false, "pos": Vector2(628, 112), "threat": 5, "faction": "The Listener is waiting", "lore": "First Light. Every plan arrives here. The Listener plan is simple: take the sun away and doom every world in this system.", "taunt": "I heard every sunrise you carried."},
]
var salvage = 0 # contract pay / recovered material, banked win or lose
var last_salvage = 0
var run_auto_salvage = 0 # ◆ from maxed auto-converts this run, banked with contract pay
var fragments_recovered = {} # story progress: {"emberheart": true, ...}
var endings_unlocked = {} # faction_id or "secret" -> true (9 endings)
var run_damage_taken = 0.0 # hull+overheal damage this continuous run
var run_hits_taken = 0 # connecting hits incl. shield blocks (secret = 0)
# Intro rewrite (Dec 25, 2026, Christopher approved): seven plain
# beats on the new story spine -- Planetfall's reactors cracked the
# sun, living-or-not shards resist change, eight factions hire the
# eight best mercs in the galaxy. Visuals match each beat.
const INTRO_BEATS := [
	{"kicker": "THE REACTORS", "dur": 4.4, "lines": ["Planetfall built reactors to drink from the sun.", "It worked. Until it didn't."]},
	{"kicker": "THE CRACK", "dur": 4.4, "lines": ["The sun cracked. Eight shards fell down the corridor.", "Home started freezing."]},
	{"kicker": "THE SHARDS", "dur": 5.4, "lines": ["The shards are power like nothing before.", "Some say magic. Nobody knows if they're alive.", "They don't want to change."]},
	{"kicker": "THE GUARDIANS", "dur": 4.2, "lines": ["Where they landed, things changed.", "Things guard them now."]},
	{"kicker": "EIGHT FACTIONS", "dur": 4.4, "lines": ["Eight factions. Eight plans for a new sun.", "Eight mercs — the best in the galaxy."]},
	{"kicker": "THE MERC", "dur": 4.2, "lines": ["You are one of them. Collect the shards.", "Carry out the plan."]},
	{"kicker": "SUNRISE", "dur": 4.2, "lines": ["Get paid. Choose a side.", "Bring back a sunrise."]},
]
var intro_beat = 0
var intro_beat_t = 0.0
var intro_elapsed = 0.0
var intro_out_t = -1.0 # >=0: fading to title
var intro_hold_t = 0.0
var intro_seen = false
var run_banked = false
var meta_unlocks = {}
var meta_loadout: Array = [] # equipped contract ids, max META_LOADOUT_MAX
var run_loadout: Array = [] # snapshot taken at launch; run uses these only
var meta_refund_notice = 0 # ◆ refunded for retired nodes, shown on unlock screen
var run_graze_salvage = 0 # Near-Miss ◆ earned this run, banked at run end
var banked_graze_salvage = 0
var meta_sel = 0
var meta_buy_idx = -1 # purchase ceremony: node index + timer (presentation only)
var meta_buy_t = 0.0
var meta_buy_guard_t = 0.0 # brief lock so a double-click can't toggle a fresh buy off
var meta_salvage_shown = -1.0 # animated contract-pay counter on the unlock screen
var weapon_slots = 3
var passive_slots = 3
var pre_upgrade_state = "playing"
var time = 0.0
var best_score = 0
var best_kills = 0
# --- meta pack (Dec 23 evening): records, daily contract, summary
const DAILY_CONTRACTS := [
	{"id": "double_elites", "name": "ELITE BOUNTY", "desc": "Elites appear far more often, from the opening minute.", "bonus": 300},
	{"id": "glass_hull", "name": "GLASS HULL", "desc": "Half hull, +35% cannon damage. Kill first.", "bonus": 300},
	{"id": "rich_salvage", "name": "RICH VEIN", "desc": "Double Power Shards, but rogues are 25% tougher.", "bonus": 250},
	{"id": "swarm", "name": "SWARM SEASON", "desc": "Bigger packs and surges, almost no elites.", "bonus": 300},
	{"id": "reactor_rush", "name": "REACTOR RUSH", "desc": "Two extra reactor barges join early: ~0:57 and ~2:45.", "bonus": 250},
	{"id": "no_specials", "name": "NO SPECIAL", "desc": "Special weapon offline. Cannons and build only.", "bonus": 350},
	{"id": "crit_storm", "name": "CRIT STORM", "desc": "+25% crit chance, rogues move 12% faster.", "bonus": 300},
	{"id": "fast_dash", "name": "SLIPSTREAM", "desc": "Dash recharges 55% faster, surges come sooner.", "bonus": 250},
	{"id": "early_enrage", "name": "ANGRY KING", "desc": "The boss enrages after 35s instead of 90s.", "bonus": 350},
	{"id": "max_magnet", "name": "TRACTOR FIELD", "desc": "Huge shard magnet, rogues are 15% tougher.", "bonus": 250},
]
var records = {} # ship_id or "overall" -> record dict (additive save)
var contract_done = {} # "YYYY-MM-DD" -> true, bonus pays once per day
var contract_on = false # opt-in toggle on stage select
var contract_active = false # locked in for the current run
var contract_id = ""
var contract_date = ""
var contract_bonus_paid = 0
var run_specials_used = 0
var boss_spawn_run_time = -1.0
var boss_kill_time = 0.0 # seconds from boss spawn to kill, 0 = no kill
var summary_sel = 0
# Continue-to-next-zone (Christopher, Dec 24): beating a zone offers the
# next zone with a FRESH build — upgrades do not carry over. Same ship,
# salvage banked at victory, daily contract modifier continues. Totals
# below keep records/banking delta-correct across zones in one run.
var run_zones_cleared = 0
var total_run_time = 0.0 # finished zones; run_time = current zone clock
var banked_run_kills = 0 # already banked at a zone victory (continue)
var banked_shards = 0
var banked_auto_salvage = 0
var last_auto_salvage = 0 # auto-salvage included in latest zone pay
var run_record_counted = false # overall runs+1 once per continuous run
var rush_done = [false, false]
var ship_bar_t = 0.0
var title_sel = 0
var options_sel = 0
var prev_title_sel = 0
var prev_options_sel = 0
var prev_stage_sel = 0
var map_cursor_pos = Vector2(-999, -999) # gliding selection reticle (star map polish)
var map_sel_t = 1.0 # seconds since zone selection changed (ease driver)
var map_panel_t = 1.0 # dossier slide/crossfade driver
var prev_ship_sel = 0
var sfx_vol_db = 0.0
var quality_auto = true
var fullscreen_pref = false
var new_records: Array = []
var pickup_combo = 0
var pickup_combo_t = 0.0
var last_ping_sfx = -1.0 # shard tick throttle: max ~8/sec, no bell spam
var font: Font
# controller
var pad_id = -1
var pad_active = false # last-used device is pad (aim/hints)
var rumble_on = true
var card_sel = 0
var upgrade_open_t = -10.0 # deal-in animation clock for upgrade screens
var card_sel_visual = 0.0 # eased selection position (glide)
var last_mouse_pos = Vector2(-9999, -9999)
var pad_prev = {}
var dash_prev = false # dash is edge-triggered: held A/Space after a card/title pick must not dash

var music_player = null
var sfx_players: Array = []
var sfx_idx = 0
var snd_boom = null
var snd_boom_big = null
var snd_ping = null
var snd_shoot = null
var snd_hit = null
var snd_warn = null
var last_shoot_sfx = 0.0
var flashes: Array = []
var beams: Array = []
var starbursts: Array = []
var ghosts: Array = []
var vortices: Array = []
var debris: Array = []
var trail: Array = []
var casings: Array = [] # ejected brass, capped (weapons detail Dec 24)
var hitstop = 0.0
var hitstop_cd = 0.0 # min gap between micro-freezes: dense kills must not stutter
var dmg_dir_angle = 0.0 # damage-direction indicator: world angle toward attacker
var dmg_dir_t = 0.0
var dmg_dir_strength = 0.0
var streak_pop_t = 0.0 # HUD streak counter pop on increment
var muffle_bus = -1 # low-hull audio muffle bus index (-1 = unavailable)
var muffle_filter = null
var muffle_cutoff = 18000.0
var sector_t = 0.0
var hazard_zones: Array = [] # Baron fuel-vent fire zones {pos,r,life,max}
var rock_slams: Array = [] # Boulder King seismic slam telegraphs {pos,r,life,max}
var shard_strikes: Array = [] # infused-boss magic telegraphs {pos,r,life,max,kind}
var bolt_fx: Array = [] # lightning strike visuals {pos,life}
var latch_count = 0 # scrap drones latched (chew damage only; NEVER slows player — Dec 24)
var hull_groan_t = 9.0 # Zone 2 ambient derelict groans
var shake_offset = Vector2.ZERO
var additive = null
# --- GPU particles migration (Dec 26, 2026): pooled one-shot
# GPUParticles2D emitters replace per-particle CPU draw quads for the
# burst-spawned kinds (spark / fire / ember / smoke). CPU simulation
# arrays stay for kinds whose per-particle behaviour GPU materials
# cannot reproduce (crystal shards, void implosion, missile trails).
var gpu_pools = {} # kind -> Array[GPUParticles2D]
var gpu_pool_idx = {} # kind -> round-robin cursor
var gpu_busy = {} # kind -> Array[float] busy-until (game time)
var gpu_live: Array = [] # [expiry_time, count] GPU particle accounting
var gpu_live_cached = 0 # refreshed once per frame in _sync_gpu_fx
var gpu_last_speed = -1.0
var gpu_emitted = {} # kind -> total emitted (harness/debug)
var gpu_fx_ready = false
var smoke_root = null # normal-blend root for GPU smoke (z under additive)
# --- graphics pass: sprites / lights / bloom / shader bubbles
var sprites = {}
var light_pool: Array = []
var shield_poly = null
var tesla_poly = null
var engine_fx = null
var death_ghosts: Array = []
var last_boom_sfx = -1.0
var last_hit_sfx = -1.0
var last_zap_sfx = -1.0
var last_void_delete_sfx = -1.0
var tesla_ring_t = 0.0
var snd_booms: Array = []
var snd_booms_big: Array = []
var snd_pings: Array = []
var snd_crit = null
var snd_enemy_hit = null
var snd_dash = null
var snd_shield = null
var snd_upgrade = null
var snd_evolution = null
var snd_boss_down = null
var snd_zap = null
var snd_launch = null
var snd_gravity = null
var snd_ricochet = null
var snd_nova = null
var snd_rail_charge = null
var snd_rail_fire = null
var snd_streak = null
var ion_player = null
var music_players: Array = []
var music_streams: Array = []
var music_variant = -1 # 0-4 Z1 loops, 5 intro, 6 title, 7-10 Derelict Fleet
var music_fade_dur = 0.7
var music_pending = -1 # variant queued for next bar boundary (smooth transitions)
var music_riser_done = false # pre-bar riser played for the pending switch
var music_fade_up = true # fade direction (filter sweep opens on the way up)
var music_filter = null # lowpass on dedicated Music bus (transition sweeps)
var music_bus = -1
var music_cutoff = 18000.0
var music_base_db = -2.5 # smoothed base volume (no step changes)
var music_bar = 0
var music_last_pos = 0.0
var music_loops = 0
var music_fade = 0.0
var music_active = 0
var music_vol_db = -2.5 # , / . keys adjust
var music_duck = 0.0 # sidechain-style duck from huge SFX, recovers in update_music
var music_duck_hold = 0.0 # seconds the duck holds before release (specials/stings)
var music_intensity = 0.0 # smoothed 0..1 threat level driving variant choice
var music_pressure = 0.0 # raw threat from enemy density/elites/mini/hull
var music_pressure_t = 0.0 # resample timer (4x/sec, not per frame)
var snd_specials = {} # ship id -> special-weapon sound (audio pack)
var snd_sting_boss_intro = null
var snd_sting_boss_death = null
var snd_sting_armor_break = null
var sfx_prio: Array = [] # voice priority per positional player
var ui_prio: Array = []
var sfx_seq: Array = [] # voice start order (steal oldest of lowest prio)
var ui_seq: Array = []
var voice_seq = 0
var music_loop_dur = 15.483871
var ui_players: Array = []
var ui_idx = 0
var audio_listener = null
var snd_shoots: Array = []
var snd_enemy_hits: Array = []
var snd_zaps: Array = []
var snd_drone_shot = null
var snd_enemy_shot = null
var snd_ceremony_asc = null
var snd_ceremony_fuse = null
var snd_ceremony_oc = null
var snd_reactor = null
var snd_ui_hover = null
var snd_ui_confirm = null
var snd_reroll = null
var snd_banish = null
var snd_meta_buy = null
var snd_boss_roar = null
var snd_mine_beep = null
var snd_low_hull = null
var snd_flak = null
var snd_saw = null
var saw_prev_pos: Array = [] # last tick blade positions for swept-arc hits + trails
var saw_trail: Array = [] # capped afterimage ghosts {pos, r, life, rot}
var snd_mine_drop = null
var snd_hullborer = null
var snd_subzero = null
var snd_blackhole = null
var snd_z2 = {} # Zone 2 enemy/boss SFX by key
var prev_card_sel = 0
var prev_meta_sel = 0
var low_hull_t = 0.0
var mine_beep_t = 0.0
# --- perf: shared enemy spatial hash + auto quality scaler (Dec 23 stutter fix)
var enemy_grid = {}
var seeker_claimed = {} # Dec 26 optimization: per-frame seeker target claims, built once in update_bullets
var tesla_slow_timer = 0.0
var env_ref = null
var perf_show = false # F3 FPS counter
var perf_ema_ms = 16.7
var perf_low_t = 0.0
var perf_good_t = 0.0
var perf_cooldown = 0.0
var quality = 0 # 0 high, 1 medium, 2 low (auto, see update_perf)
var max_lights = 18
# --- GPU pass (Dec 24): generated FX textures + pre-rendered scenery
# prop textures (SubViewport capture at load, procedural fallback).
var fx_tex = {}
var prop_tex = {}
var prop_tex_ready = false
var prop_tex_building = false
var gpu_scenery = true # feature flag: false = procedural scenery
var prop_capture = false # true while baking prop textures
var sfx_frame_count = 0
var last_crit_sfx = -1.0


func _ready() -> void:
	randomize()
	Input.joy_connection_changed.connect(_on_joy_connection_changed)
	var pads = Input.get_connected_joypads()
	if pads.size() > 0:
		pad_id = pads[0]
	font = ThemeDB.fallback_font
	_load_best()
	if fullscreen_pref:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	_make_stars()
	_make_audio()
	reset_player()
	update_camera(0.0, true)
	state = "intro"
	intro_enter_beat(0)
	# Additive-blend FX layer (Godot-native glow beyond HTML layered alpha).
	# Guarded: if the draw signal is unavailable, FX still draw in main _draw.
	additive = Node2D.new()
	var mat = CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	additive.material = mat
	additive.z_index = 5
	add_child(additive)
	if additive.has_signal("draw"):
		additive.draw.connect(_draw_additive)
	_setup_graphics()
	_setup_gpu_fx()
	apply_quality() # saved manual quality tier, if any
	call_deferred("_build_prop_textures")

func _setup_graphics() -> void:
	# Painted sprites; missing asset -> procedural fallback draws instead.
	for n in ["hero", "drifter", "dart", "weaver", "bulwark", "mine", "drone",
			"miniboss", "boss", "asteroid1", "asteroid2", "asteroid3", "gate", "wreck",
			"z2_scrap", "z2_boarder", "z2_welder", "z2_sniper", "z2_tug",
			"z2_minelayer", "z2_magnet", "z2_fuelpod", "z2_scrapmine",
			"z2_baron", "z2_pod", "z2_cranehead", "z2_weldarm", "z2_tank",
			"reactor_barge", "reactor_barge_z2",
			"prop_rig", "prop_buoy", "prop_crystal", "prop_deck",
			"prop_containers", "prop_shuttle", "prop_derelict", "prop_sign",
			"ship_standard07", "ship_lancer", "ship_bastion", "ship_wraith",
			"ship_carrier", "ship_pyre", "ship_scavenger_ship", "ship_glasswing",
			"icon_ion", "icon_railgun", "icon_seeker", "icon_tesla", "icon_chain",
			"icon_flak", "icon_saw", "icon_singmines", "icon_hullborer",
			"icon_blackhole", "icon_subzero", "icon_acidbomb", "icon_rapid", "icon_split",
			"icon_afterburner", "icon_drone", "icon_reactor", "icon_crit",
			"icon_scavenger", "icon_detonator", "icon_magnet", "icon_dash",
			"icon_repulser",
			"zone0", "zone1", "zone2", "zone3", "zone4", "zone5", "zone6", "zone7",
			"pickup_shard", "pickup_medkit", "pickup_reactor", "fragment",
			"fragment_stoneheart", "fragment_keelstar", "fragment_veilfire",
			"fragment_palecrown", "fragment_forgeheart", "fragment_gildedseed",
			"fragment_widowseye", "fragment_firstlight",
			"emblem_agency", "emblem_trails", "emblem_weapons",
			"emblem_accessories", "emblem_protocols",
			"vespera", "shattered_sun", "seal_planetfall", "emblem_iron", "emblem_dawn",
			"emblem_wakeborn", "emblem_helion", "emblem_merc",
			"emblem_listener", "emblem_planetfall", "emblem_cartel",
			"emblem_machine", "sun_intact", "planetfall_reactor",
			"weapon_hullborer", "weapon_singmine", "weapon_saw",
			"weapon_subzero", "weapon_ion", "weapon_orbital",
			"weapon_seeker", "weapon_flak", "weapon_chain",
			"weapon_blackhole", "weapon_acidbomb", "acid_cloud", "flame_cloud",
			"proj_ember", "proj_lance", "proj_light", "proj_void",
			"proj_wing", "proj_missile", "proj_solar", "proj_ballistic", "proj_prism",
			"boss_junk_plate", "boss_junk_engine", "boss_junk_container",
			"boss_junk_shard", "boss_plasma", "boss_lightning",
			"boss_fuel_pool", "boss_debris", "boss_chevron",
			"boss_witch", "boss_admiral", "boss_tyrant",
			"boss_daidara", "boss_raiju", "daidara_body", "daidara_arm",
			"daidara_plate", "daidara_crown", "raiju_torso", "raiju_head",
			"raiju_leg", "raiju_tail",
			"boss_dockmaster", "boss_reaper", "boss_listener"]:
		var path = "res://assets/" + n + ".png"
		if ResourceLoader.exists(path):
			sprites[n] = load(path)
	if ResourceLoader.exists("res://assets/nebula.jpg"):
		sprites["nebula"] = load("res://assets/nebula.jpg")
	if ResourceLoader.exists("res://assets/menu_keyart.jpg"):
		sprites["menu_keyart"] = load("res://assets/menu_keyart.jpg")
	if ResourceLoader.exists("res://assets/intro_reactor_ring.jpg"):
		sprites["intro_reactor_ring"] = load("res://assets/intro_reactor_ring.jpg")
	if ResourceLoader.exists("res://assets/intro_sun_shatter.jpg"):
		sprites["intro_sun_shatter"] = load("res://assets/intro_sun_shatter.jpg")
	# Slight ambient darkening so pooled point lights pop (HUD included, mild).
	var cm = CanvasModulate.new()
	cm.color = Color(0.9, 0.91, 0.99)
	add_child(cm)
	# Bloom (Mobile renderer + HDR 2D). Threshold < 1 so additive FX bloom;
	# intensity kept modest so HUD text stays readable.
	var we = WorldEnvironment.new()
	var env = Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.glow_enabled = true
	env.glow_intensity = 0.55
	env.glow_strength = 1.1
	env.glow_bloom = 0.03
	env.glow_hdr_threshold = 1.0
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR # keep neon saturation
	we.environment = env
	env_ref = env
	add_child(we)
	# Pooled point lights (cap 18 active, no shadows): muzzle/explosion/beam/bubble.
	var light_tex = null
	if ResourceLoader.exists("res://assets/light.png"):
		light_tex = load("res://assets/light.png")
	for i in 24:
		var li = PointLight2D.new()
		li.texture = light_tex
		li.blend_mode = Light2D.BLEND_MODE_ADD
		li.shadow_enabled = false
		li.energy = 0.0
		li.z_index = 3
		add_child(li)
		light_pool.append(li)
	# Shield / Tesla hex-bubble shader polygons.
	var shader = null
	if ResourceLoader.exists("res://assets/shield.gdshader"):
		shader = load("res://assets/shield.gdshader")
	for cfg in [["tesla", 4], ["shield", 6]]:
		var poly = Polygon2D.new()
		poly.z_index = cfg[1]
		poly.visible = false
		# unit-circle polygon built ONCE; _update_bubble just scales it
		# (was rebuilding 48 pts + uvs per bubble per frame)
		var unit_pts = PackedVector2Array()
		var unit_uvs = PackedVector2Array()
		for i in 48:
			var v = Vector2.from_angle(TAU * float(i) / 48.0)
			unit_pts.append(v)
			unit_uvs.append(v * 0.5 + Vector2(0.5, 0.5))
		poly.polygon = unit_pts
		poly.uv = unit_uvs
		if shader != null:
			var mat = ShaderMaterial.new()
			mat.shader = shader
			poly.material = mat
		add_child(poly)
		if cfg[0] == "tesla":
			tesla_poly = poly
		else:
			shield_poly = poly
	# GPU engine trail particles.
	engine_fx = GPUParticles2D.new()
	engine_fx.amount = 56
	engine_fx.lifetime = 0.42
	engine_fx.local_coords = false
	engine_fx.z_index = 2
	engine_fx.texture = light_tex
	var pm = ParticleProcessMaterial.new()
	pm.direction = Vector3(-1, 0, 0)
	pm.spread = 16.0
	pm.initial_velocity_min = 90.0
	pm.initial_velocity_max = 170.0
	pm.gravity = Vector3.ZERO
	pm.scale_min = 0.06
	pm.scale_max = 0.14
	pm.damping_min = 60.0
	pm.damping_max = 120.0
	var grad = Gradient.new()
	grad.set_color(0, Color(0.75, 0.92, 1.0, 0.85))
	grad.set_color(1, Color(0.2, 0.45, 1.0, 0.0))
	var ramp = GradientTexture1D.new()
	ramp.gradient = grad
	pm.color_ramp = ramp
	engine_fx.process_material = pm
	add_child(engine_fx)
	_make_fx_textures()


# --- GPU pass: generated FX textures -----------------------------------
# Radial glow / smoke puff / spark streak / flame / explosion fireball
# baked once into ImageTextures; per-frame cost is one textured quad
# (GPU) instead of tessellated circles/polygons (CPU).
func _fx_image(w: int, h: int, kind: String) -> ImageTexture:
	var img = Image.create(w, h, false, Image.FORMAT_RGBA8)
	for y in h:
		for x in w:
			var u = (float(x) + 0.5) / float(w) * 2.0 - 1.0
			var v = (float(y) + 0.5) / float(h) * 2.0 - 1.0
			var d = sqrt(u * u + v * v)
			var a = 0.0
			var shade = 1.0
			match kind:
				"glow":
					a = clampf(pow(maxf(0.0, 1.0 - d), 2.1) * 0.62 + pow(maxf(0.0, 1.0 - d * 3.0), 2.0) * 0.8, 0.0, 1.0)
				"smoke":
					# clustered lobes with baked top-light shading
					var lobes = [[-0.35, -0.3, 0.62], [0.38, -0.18, 0.55], [0.05, 0.32, 0.66], [-0.42, 0.28, 0.48], [0.45, 0.35, 0.45]]
					var best = 0.0
					for lb in lobes:
						var ld = Vector2(u - lb[0], v - lb[1]).length() / lb[2]
						best = maxf(best, clampf(1.0 - ld, 0.0, 1.0))
					a = clampf(pow(best, 1.4) * 0.95, 0.0, 1.0)
					shade = clampf(1.12 - (v + 1.0) * 0.34, 0.55, 1.12)
				"spark":
					var lat = absf(v) / maxf(0.08, 0.34 * (1.0 - absf(u)))
					a = clampf(pow(maxf(0.0, 1.0 - lat), 1.6) * pow(maxf(0.0, 1.0 - absf(u)), 0.7), 0.0, 1.0)
					shade = clampf(1.25 - absf(v) * 1.4, 0.6, 1.25)
				"flame":
					var sway = sin(v * 2.6) * 0.14 * (0.5 - v * 0.5)
					var width = 0.52 * clampf(1.0 - (0.5 - v * 0.5) * 0.85, 0.12, 1.0)
					var lat2 = absf(u - sway) / width
					a = clampf(pow(maxf(0.0, 1.0 - lat2), 1.5) * clampf(1.15 - absf(v + 0.08), 0.0, 1.0), 0.0, 1.0)
					shade = clampf(1.3 - absf(u) * 1.1 - maxf(0.0, -v) * 0.35, 0.55, 1.3)
				"blast":
					var ang = atan2(v, u)
					var tongues = 0.82 + 0.26 * sin(ang * 7.0 + 1.3) + 0.13 * sin(ang * 13.0 + 4.1)
					var dd = d / tongues
					a = clampf(pow(maxf(0.0, 1.0 - dd), 1.35) * 1.25, 0.0, 1.0)
					shade = clampf(1.45 - dd * 1.15, 0.5, 1.45)
			img.set_pixel(x, y, Color(shade, shade, shade, a))
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


func _make_fx_textures() -> void:
	fx_tex["glow"] = _fx_image(128, 128, "glow")
	fx_tex["smoke"] = _fx_image(128, 128, "smoke")
	fx_tex["spark"] = _fx_image(96, 48, "spark")
	fx_tex["flame"] = _fx_image(96, 128, "flame")
	fx_tex["blast"] = _fx_image(256, 256, "blast")


# --- GPU pass: pre-rendered scenery prop textures ----------------------
# Margin props are static finished art; rendering them procedurally
# every frame was hundreds of CPU draw calls. Each variant is captured
# once into a supersampled texture (SubViewport) and blitted as one
# GPU quad. Animated beacons/lamps stay as cheap dynamic overlays.
# Until capture finishes (or if it fails) procedural drawing is used.
const PROP_W = 384.0
const PROP_H = 320.0
const PROP_SS = 2.0 # supersample factor for crisp prop textures


func _prop_key(parts: Array) -> String:
	var k = ""
	for part in parts:
		k += str(part) + "_"
	return k


func _blit_prop(key: String, c: Vector2) -> bool:
	if not gpu_scenery or not prop_tex_ready:
		return false
	var tex = prop_tex.get(key, null)
	if tex == null:
		return false
	draw_texture_rect(tex, Rect2(c - Vector2(PROP_W, PROP_H) * 0.5,
		Vector2(PROP_W, PROP_H)), false, Color(0.9, 0.91, 0.99))
	return true


func _build_prop_textures() -> void:
	if prop_tex_ready or prop_tex_building or not gpu_scenery:
		return
	prop_tex_building = true
	var jobs = [] # [key, callable(ci)]
	for stage in 2:
		for kind in 3:
			for side in [-1.0, 1.0]:
				for v in 3:
					var hsh = 101 + v * 37 + kind * 11 + stage * 7
					var key = _prop_key(["mid", stage, kind, int(side), v])
					jobs.append([key, _mid_prop_callable(stage, kind, side, hsh)])
	for kind2 in 3:
		for side2 in [-1.0, 1.0]:
			for v2 in 3:
				var hsh2 = kind2 + v2 * 3 + 30 # hsh % 3 == kind2
				var key2 = _prop_key(["der", kind2, int(side2), v2])
				jobs.append([key2, _derelict_callable(side2, hsh2)])
	for v3 in 6:
		var key3 = _prop_key(["ovl", v3])
		jobs.append([key3, _overlay_callable(v3)])
	var saved_quality = quality
	quality = 0
	prop_capture = true # capture at full detail; tiers scale FX, not baked art
	var batch = 6
	var idx = 0
	while idx < jobs.size():
		var viewports = []
		for j in range(idx, mini(idx + batch, jobs.size())):
			var vp = SubViewport.new()
			vp.size = Vector2i(int(PROP_W * PROP_SS), int(PROP_H * PROP_SS))
			vp.transparent_bg = true
			vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
			var node = Node2D.new()
			node.position = Vector2(PROP_W, PROP_H) * 0.5 * PROP_SS
			node.scale = Vector2(PROP_SS, PROP_SS)
			vp.add_child(node)
			add_child(vp)
			var draw_call = jobs[j][1]
			node.draw.connect(func() -> void: draw_call.call(node))
			node.queue_redraw()
			viewports.append([jobs[j][0], vp])
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		for entry in viewports:
			var img = entry[1].get_texture().get_image()
			if img != null and not img.is_empty():
				img.generate_mipmaps()
				prop_tex[entry[0]] = ImageTexture.create_from_image(img)
			entry[1].queue_free()
		idx += batch
	prop_capture = false
	quality = saved_quality
	apply_quality()
	prop_tex_building = false
	prop_tex_ready = prop_tex.size() > 0


func _mid_prop_callable(stage: int, kind: int, side: float, hsh: int) -> Callable:
	return func(ci) -> void:
		if stage == 1:
			if kind == 0:
				draw_deck_wreck_ci(ci, Vector2.ZERO, side, hsh)
			elif kind == 1:
				draw_container_stack_ci(ci, Vector2.ZERO, side, hsh)
			else:
				draw_frozen_shuttle_ci(ci, Vector2.ZERO, side, hsh)
		else:
			if kind == 0:
				draw_mining_rig_ci(ci, Vector2.ZERO, side, hsh)
			elif kind == 1:
				draw_warning_buoy_ci(ci, Vector2.ZERO, side, hsh)
			else:
				draw_crystal_rock_ci(ci, Vector2.ZERO, side, hsh)


func _derelict_callable(side: float, hsh: int) -> Callable:
	return func(ci) -> void:
		draw_derelict_margin_ci(ci, Vector2.ZERO, side, hsh)
		draw_scenery_overlay_ci(ci, Vector2.ZERO, side, hsh, 44.0, 1)


func _overlay_callable(v: int) -> Callable:
	return func(ci) -> void:
		draw_scenery_overlay_ci(ci, Vector2.ZERO, 1.0, 17 + v * 13, 30.0, 0)



func _set_light(idx: int, world_pos: Vector2, radius: float, col: Color, energy: float) -> int:
	if idx >= mini(max_lights, light_pool.size()):
		return idx
	var li = light_pool[idx]
	li.position = w2s(world_pos)
	li.texture_scale = radius / 128.0
	li.color = col
	li.energy = energy
	return idx + 1


func update_graphics_nodes() -> void:
	# Lights: player engine, Tesla bubble, ion beam, flashes, boss, warning.
	var idx = 0
	var alive = state in ["playing", "boss", "warning"] and not paused
	if alive and not player.is_empty():
		var dir = Vector2.from_angle(player.angle)
		idx = _set_light(idx, player.pos - dir * 30.0, 72.0, Color(0.45, 0.72, 1.0), 0.55)
		# Dec 25, 2026 (Christopher): no red/pink glow around player
		# ships — engine light only.
		if player.get("tesla", 0) > 0:
			var oc_t = oc("tesla")
			idx = _set_light(idx, player.pos, tesla_radius() * 1.15,
				Color(1.0, 0.6, 0.25) if oc_t else Color(0.72, 0.45, 1.0), 0.6 if oc_t else 0.45)
		if ion_active():
			var oc_i = oc("ion")
			idx = _set_light(idx, player.pos + dir * 300.0, 260.0,
				Color(1.0, 0.55, 0.2) if oc_i else Color(0.2, 0.8, 1.0), 0.7)
			idx = _set_light(idx, player.pos + dir * 620.0, 200.0, Color(0.2, 0.8, 1.0), 0.45)
		if player.get("railgun", 0) > 0 and player.rail_charge_t > 0.0:
			var frac = 1.0 - clampf(player.rail_charge_t / player.rail_charge_max, 0.0, 1.0)
			var god_c = upgrades.get("homingsun", 0) > 0 or upgrades.get("solar", 0) > 0
			var sun_c = sun_tier()
			var full_r = rail_orb_radius(rail_level_idx(), god_c)
			var lcol = Color(1.0, 0.58, 0.2) if oc("railgun") else (Color(1.0, 0.8, 0.35) if god_c or sun_c > 0 else Color(0.4, 0.82, 1.0))
			var light_r = (50.0 + full_r * 2.2) * (0.45 + frac * 0.75)
			var light_e = 0.3 + frac * (0.95 if oc("railgun") else 0.75)
			if sun_c == 1:
				light_r *= 1.55
				light_e = 0.45 + frac * 1.05
			elif sun_c >= 2:
				light_r *= 2.1
				light_e = 0.55 + frac * 1.45
			idx = _set_light(idx, player.pos + dir * (36.0 + full_r * 0.35),
				light_r, lcol, light_e)
		# charged plasma orb in flight carries its own light
		for b in bullets:
			if b.get("rail", false) and on_screen(b.pos, 180.0):
				var b_sun = int(b.get("sun", 0))
				var bcol = Color(1.0, 0.58, 0.2) if b.get("unstable", false) else (Color(1.0, 0.8, 0.35) if b.get("god", false) or b_sun > 0 else Color(0.4, 0.82, 1.0))
				var b_light_r = b.r * (9.0 if b_sun >= 2 else (7.0 if b_sun == 1 else 5.2))
				var b_light_e = 1.6 if b_sun >= 2 else (1.25 if b_sun == 1 else (0.95 if int(b.get("rail_level", 1)) >= 3 else 0.7))
				idx = _set_light(idx, b.pos, b_light_r, bcol, b_light_e)
		if any_overclock():
			idx = _set_light(idx, player.pos, 130.0, Color(1.0, 0.55, 0.2), randf_range(0.2, 0.4))
	for f in (flashes if alive else []):
		if idx >= max_lights - 3:
			break
		if on_screen(f.pos, 160.0):
			var a = clampf(f.life / f.max, 0.0, 1.0)
			idx = _set_light(idx, f.pos, f.r * 2.2, f.color, 0.85 * a)
	for p in (pickups if alive else []):
		if p.reactor and on_screen(p.pos, 120.0):
			idx = _set_light(idx, p.pos, 110.0, Color(0.72, 0.5, 1.0), 0.55)
	if alive and not boss.is_empty() and state in ["boss", "warning"]:
		idx = _set_light(idx, boss.pos, 300.0, Color(1.0, 0.5, 0.22), 0.75)
	if state == "warning":
		idx = _set_light(idx, player.pos, 420.0, Color(1.0, 0.15, 0.25), 0.28 + 0.22 * sin(time * 9.0))
	for i in range(idx, light_pool.size()):
		light_pool[i].energy = 0.0
	# Shader bubbles follow player (screen space = world - cam + shake).
	_update_bubble(tesla_poly, alive and player.get("tesla", 0) > 0,
		tesla_radius() if player.get("tesla", 0) > 0 else 0.0,
		Color(1.0, 0.62, 0.25) if oc("tesla") else Color(0.72, 0.45, 1.0),
		1.25 if oc("tesla") else 0.9)
	_update_bubble(shield_poly, alive and player.get("shield", 0) > 0,
		36.0, Color(0.3, 0.95, 1.0), 1.5) # Cathedral Bell shield charges
	# Engine particles.
	if engine_fx != null:
		engine_fx.emitting = alive and not paused
		if alive and not player.is_empty():
			var dir2 = Vector2.from_angle(player.angle)
			engine_fx.position = w2s(player.pos - dir2 * 34.0)
			engine_fx.rotation = player.angle + PI
			engine_fx.amount_ratio = (1.0 if player.dash_time > 0.0 else 0.55) * [1.0, 0.65, 0.4][quality]


func _update_bubble(poly, show: bool, radius: float, col: Color, strength: float) -> void:
	if poly == null:
		return
	poly.visible = show and radius > 1.0
	if not poly.visible:
		return
	poly.position = w2s(player.pos)
	poly.scale = Vector2(radius, radius) * view_zoom # unit polygon cached at setup
	if poly.material != null:
		poly.material.set_shader_parameter("tint", col)
		poly.material.set_shader_parameter("strength", strength)


# Draw a painted sprite: nose-up art rotated to ship angle, length in px.
# base = current canvas offset (shake-cam in world, ZERO on title screen).
func draw_sprite(name: String, pos: Vector2, angle: float, length: float, tint: Color, base: Vector2) -> bool:
	var tex = sprites.get(name, null)
	if tex == null:
		return false
	var ts = tex.get_size()
	var sc = length / ts.y
	if absf(view_zoom - 1.0) >= 0.0005:
		draw_set_transform(wbase() + view_zoom * pos, angle + PI / 2.0, Vector2(sc, sc) * view_zoom)
		draw_texture(tex, -ts * 0.5, tint)
		draw_set_transform(wbase(), 0.0, wzoomv())
		return true
	draw_set_transform(pos + base, angle + PI / 2.0, Vector2(sc, sc))
	draw_texture(tex, -ts * 0.5, tint)
	draw_set_transform(base, 0.0, Vector2.ONE)
	return true


func draw_sprite_scaled(name: String, pos: Vector2, angle: float, length: float, tint: Color, base: Vector2, sx: float, sy: float) -> bool:
	var tex = sprites.get(name, null)
	if tex == null:
		return false
	var ts = tex.get_size()
	var sc = length / ts.y
	if absf(view_zoom - 1.0) >= 0.0005:
		draw_set_transform(wbase() + view_zoom * pos, angle + PI / 2.0, Vector2(sc * sy, sc * sx) * view_zoom)
		draw_texture(tex, -ts * 0.5, tint)
		draw_set_transform(wbase(), 0.0, wzoomv())
		return true
	draw_set_transform(pos + base, angle + PI / 2.0, Vector2(sc * sy, sc * sx))
	draw_texture(tex, -ts * 0.5, tint)
	draw_set_transform(base, 0.0, Vector2.ONE)
	return true


func draw_sprite_stretched(name: String, pos: Vector2, rot: float,
		length: float, width: float, tint: Color) -> bool:
	# Painted sprite stretched along its local x axis (beams/pools).
	var tex = sprites.get(name, null)
	if tex == null:
		return false
	var ts = tex.get_size()
	# Basis built by hand: draw_set_transform's scale is parent-axis,
	# which would keep a stretched beam horizontal instead of rotated.
	var sx = length / ts.x
	var sy = width / ts.y
	draw_set_transform_matrix(Transform2D(
		Vector2(cos(rot), sin(rot)) * sx * view_zoom,
		Vector2(-sin(rot), cos(rot)) * sy * view_zoom,
		wbase() + view_zoom * pos))
	draw_texture(tex, -ts * 0.5, tint)
	draw_set_transform(wbase(), 0.0, wzoomv())
	return true


# Articulated painted part (boss redesign, Dec 26): the texture's far
# end points along point_dir; pivot sits at pivot_frac of the texture.
# flip mirrors the part (left/right limbs share one painting).
func draw_part(pname: String, pivot: Vector2, point_dir: float, length: float, tint: Color, pivot_frac: Vector2, flip: bool = false) -> bool:
	var tex = sprites.get(pname, null)
	if tex == null:
		return false
	var ts = tex.get_size()
	var sc = length / ts.y
	var rot = point_dir - PI / 2.0
	var sgn = -1.0 if flip else 1.0
	var bx = Vector2(cos(rot), sin(rot)) * (sc * sgn * view_zoom)
	var by = Vector2(-sin(rot), cos(rot)) * (sc * view_zoom)
	var org = wbase() + view_zoom * pivot
	if absf(view_zoom - 1.0) < 0.0005:
		org = pivot + shake_offset - cam
	draw_set_transform_matrix(Transform2D(bx, by, org))
	var pf = pivot_frac
	if flip:
		pf.x = 1.0 - pf.x
	draw_texture(tex, -ts * pf, tint)
	if absf(view_zoom - 1.0) < 0.0005:
		draw_set_transform(shake_offset - cam, 0.0, Vector2.ONE)
	else:
		draw_set_transform(wbase(), 0.0, wzoomv())
	return true


func _make_stars() -> void:
	stars.clear()
	for i in 130:
		stars.append({"x": randf() * W, "y": randf() * H, "s": 0.4 + randf() * 2.0, "v": 40.0 + randf() * 140.0})


func reset_player() -> void:
	player = {
		"pos": Vector2(WORLD_CX, WORLD_H - 420.0), "vel": Vector2.ZERO, "r": 14.0,
		"hp": 100.0, "max_hp": 100.0, "speed": 285.0, "fire_rate": 8.0, "fire_timer": 0.0,
		"damage": 1.8060, "projectiles": 1, "ricochet": 0, "afterburner": 0, "afterburner_bonus": 0, "afterburner_trail_t": 0.0, "magnet": 190.0, "shield": 0, # base damage +15% (Dec 23 playtest); magnet 190 = base QoL (Shard Vacuum cut Dec 23)
		"crit": 0.05, "crit_mult": 3.0, "bullet_r": 4.0, "explosive": 0, "pierce": 0,
		"chain": 0, "drones": 0, "drone_split": 0, "drone_timer": 0.0, "storm_nova": 0,
		"ion": 0, "ion_tick": 0.0, "seekers": 0, "seeker_timer": 0.0,
		"railgun": 0, "rail_timer": 0.0, "rail_charge_t": 0.0, "rail_charge_max": 1.0,
		"gravity": 0, "gravity_timer": 0.0, "tesla": 0, "tesla_timer": 0.0,
		"dash_cd": 0.0, "dash_cd_max": 1.6, "dash_time": 0.0, "dash_charges": 1, "dash_max_charges": 1, "dash_recharge_t": 0.0, "last_damage_t": -99.0, "engineer_t": 0.0, "invuln": 0.0, "angle": -PI / 2,
		"tempest": 0, "overdrive": 0, "heat": 0.0, "heat_shots": 0, "was_firing": false, "triple_t": 0.0,
		"flak": 0, "flak_timer": 0.0, "saw": 0, "saw_angle": 0.0, "saw_tick": 0.0, "saw_sfx_t": 0.0,
		"singmines": 0, "mines_timer": 0.0, "hullborer": 0, "hullborer_timer": 0.0, "hullborer_sfx_t": 0.0,
		"subzero": 0, "subzero_timer": 0.0, "subzero_sfx_t": 0.0, "blackhole": 0, "blackhole_timer": 0.0, "acidbomb": 0, "acidbomb_timer": 0.0, "acid_bonus": 0,
		"scavenger": 0, "scav_budget": 0.0, "detonator": 0, "deton_count": 0, "deton_window_t": 0.0,
		"collector": 0, "collector_count": 0, "dashcap": 0, "dash_hits": [], "repulser": 0, "repulser_cd": 0.0, "repulser_flash": 0.0, "repulser_active_t": 0.0, "skyfall_t": 0.0, "abszero_t": 0.0, "overheal": 0.0,
		"blood_heat": 0.0, "hull_cap": 0.0, "fusion_t": {}, "fusion_fired": {}, "fusion_hit_count": 0, "fusion_guard": false, # 0 = no cap; Glass Cannon/GLASS STAR set it
		"ship_id": selected_ship, "ship_salvage_mult": 1.0, "ship_drone_mult": 1.0,
		"ship_flak_mult": 1.0, "ship_hullborer_mult": 1.0, "cloak_t": 0.0, "backstab_t": 0.0,
		"ship_base_hp": 100.0, "ship_cannon_mult": 1.0,
		"pyre_heat": 0.0, "pyre_overheat_t": 0.0, "pyre_overheated": false, "asc_nova": 0, "asc_nova_t": 0.0,
	}


func ship_def(id: String = "") -> Dictionary:
	var want = selected_ship if id == "" else id
	for ship in SHIPS:
		if ship.id == want:
			return ship
	return SHIPS[0]


func ship_faction_id(id: String = "") -> String:
	return str(ship_def(id).get("faction_id", "planetfall"))


func campaign_complete() -> bool:
	# Full completion = all eight shards recovered (zones 3-8 future).
	return fragments_recovered.size() >= 8


func check_ending_unlock() -> void:
	# Called on a win from save_best. Faction ending for the flown
	# ship's faction; secret living-sun ending only on a zero-damage,
	# zero-hit full run (Christopher, Dec 25, 2026).
	if not campaign_complete():
		return
	endings_unlocked[ship_faction_id(str(player.get("ship_id", selected_ship)))] = true
	if run_damage_taken <= 0.0 and run_hits_taken == 0:
		endings_unlocked["secret"] = true
		new_records.append("SECRET ENDING — LIVING SUN")


func ship_unlocked(id: String) -> bool:
	return id == "standard07" or bool(ship_unlocks.get(id, false))


func apply_start_power(id: String) -> void:
	if upgrades.get(id, 0) <= 0:
		apply_upgrade(id)
		upgrades[id] = 1


func apply_ship() -> void:
	if not ship_unlocked(selected_ship):
		selected_ship = "standard07"
	player.ship_id = selected_ship
	match selected_ship:
		"lancer":
			player.max_hp = 75.0; player.hp = 75.0; player.speed *= 1.18
			player.dash_cd_max *= 0.65; player.crit += 0.10
		"bastion":
			player.max_hp = 150.0; player.hp = 150.0; player.speed *= 0.78; player.r = 16.0
			apply_start_power("dash") # armor accessories removed Dec 24: mobility + collector start
			apply_start_power("magnet")
		"wraith":
			player.max_hp = 70.0; player.hp = 70.0; player.speed *= 1.12; player.dash_cd_max *= 0.8
		"carrier":
			player.max_hp = 90.0; player.hp = 90.0; player.speed *= 0.95; player.ship_cannon_mult = 0.75 # cannons only: drone keeps its +45%
			player.ship_drone_mult = 1.45
			apply_start_power("drone")
		"pyre":
			player.max_hp = 80.0; player.hp = 80.0
			player.ship_flak_mult = 1.35; player.ship_hullborer_mult = 1.35
			apply_start_power("flak")
		"scavenger_ship":
			player.max_hp = 90.0; player.hp = 90.0; player.damage *= 0.9
			player.magnet += 260.0; player.ship_salvage_mult = 1.35
			apply_start_power("scavenger")
		"glasswing":
			player.max_hp = 45.0; player.hp = 45.0; player.speed *= 1.08; player.r = 12.0
			player.damage *= 1.55; player.crit += 0.15
	player.ship_base_hp = player.max_hp # remove_power hull floor = this ship, not 100


func has_contract(id: String) -> bool:
	return id in run_loadout


func apply_contract_loadout() -> void:
	# Dec 25, 2026: equipped Captain/Ship/Crew nodes only (max 5).
	# Runs after apply_ship, before the daily contract modifier.
	if has_contract("swift_hands"):
		player.speed *= 1.08
	if has_contract("second_wind"):
		player.dash_cd_max *= 0.8
	if has_contract("ace"):
		player.dash_max_charges = 2
		player.dash_charges = 2
		player.max_hp = maxf(20.0, player.max_hp * 0.9)
		player.hp = player.max_hp
	if has_contract("wide_scoop"):
		player.magnet += 90.0
	if has_contract("rapid_cycler"):
		player.fire_rate *= 1.06
	if has_contract("reinforced_frame"):
		player.max_hp += 20.0
		player.hp += 20.0
		player.speed *= 0.95
	if has_contract("extra_cell"):
		special_charges += 1
	if has_contract("scavenger_crew"):
		player.ship_salvage_mult = float(player.ship_salvage_mult) * 1.15
	player.ship_base_hp = player.max_hp


func ship_card_rect(i: int) -> Rect2:
	return Rect2(28 + i * 113, 512, 104, 94)


func ship_action_rect() -> Rect2:
	# LAUNCH / UNLOCK / SELECT button in the detail panel (panel at
	# 482,100 + offset 24,356). Shared by draw + mouse hit-test so the
	# button Christopher sees is the button that clicks (Dec 25, 2026).
	return Rect2(506, 456, 402, 30)


func handle_ship_click(mp: Vector2) -> bool:
	# Action button first, then roster cards. Returns true if consumed.
	if ship_action_rect().has_point(mp):
		confirm_ship(ship_sel)
		return true
	for i in SHIPS.size():
		if ship_card_rect(i).has_point(mp):
			confirm_ship(i)
			return true
	return false


func pause_button_rect(i: int) -> Rect2:
	return Rect2(92 + i * 198, 486, 186, 44)


func pause_activate(i: int) -> void:
	pause_sel = clampi(i, 0, 3)
	if pause_sel >= 2 and pause_confirm != pause_sel:
		pause_confirm = pause_sel # first press arms, second confirms
		play_sfx(snd_ui_hover, -4.0, 0.8)
		return
	pause_confirm = -1
	play_sfx(snd_ui_confirm, -4.0)
	match pause_sel:
		0:
			paused = false
		1:
			paused = false
			start_run()
		2:
			paused = false
			state = "title"
		3:
			get_tree().quit()


func title_menu_rect(i: int) -> Rect2:
	return Rect2(318, 292 + i * 43, 324, 37)


func options_rect(i: int) -> Rect2:
	return Rect2(258, 168 + i * 43, 444, 38)


func stage_node_pos(i: int) -> Vector2:
	return STAGES[clampi(i, 0, STAGES.size() - 1)].pos


func spatial_move(current: int, positions: Array, dir: Vector2) -> int:
	var best = current
	var best_score = 1.0e9
	for i in positions.size():
		if i == current:
			continue
		var d: Vector2 = positions[i] - positions[current]
		var along = d.dot(dir)
		if along <= 8.0:
			continue
		var score = d.length() + absf(d.dot(Vector2(-dir.y, dir.x))) * 2.4 - along * 0.35
		if score < best_score:
			best_score = score
			best = i
	return best


func stage_move(dir: Vector2) -> void:
	var positions: Array = []
	for st in STAGES:
		positions.append(st.pos)
	stage_sel = spatial_move(stage_sel, positions, dir)


func ship_faction_color(id: String) -> Color:
	match id:
		"lancer": return Color(0.42, 0.68, 1.0) # Iron Concord
		"bastion": return Color(1.0, 0.72, 0.3) # Dawnbound
		"wraith": return Color(0.68, 0.5, 1.0) # Listener
		"carrier": return Color(0.35, 0.9, 0.72) # Wakeborn
		"pyre": return Color(0.3, 0.95, 0.95) # Helion
		"scavenger_ship": return Color(0.95, 0.72, 0.3) # Cartel
		"glasswing": return Color(0.72, 0.96, 1.0) # Machines
		_: return GOLD


func set_music_on(on: bool) -> void:
	music_on = on
	if music_on:
		var want = desired_music_variant()
		var offset = 0.0
		if want == 5:
			offset = intro_elapsed # rejoin the score where the beats are
		elif want >= 7:
			offset = float(music_bar % 8) * FLEET_BAR_DUR
		elif want <= 4:
			offset = float(music_bar % 8) * BAR_DUR
		set_music_variant(want, offset)
	else:
		for mp in music_players:
			mp.stop()
		if ion_player != null:
			ion_player.stop()
	persist_save()


func toggle_fullscreen() -> void:
	var mode = DisplayServer.window_get_mode()
	fullscreen_pref = mode != DisplayServer.WINDOW_MODE_FULLSCREEN
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen_pref else DisplayServer.WINDOW_MODE_WINDOWED)
	persist_save()


func title_activate(i: int) -> void:
	title_sel = clampi(i, 0, 5)
	play_sfx(snd_ui_confirm, -4.0)
	match title_sel:
		0: open_stage_select()
		1: open_ship_select("title")
		2:
			state = "meta"
			meta_sel = 0
		3: state = "records"
		4:
			state = "options"
			options_sel = 0
		5: get_tree().quit()


func options_adjust(dir: int) -> void:
	match options_sel:
		0: set_music_on(not music_on)
		1:
			music_vol_db = clampf(music_vol_db + float(dir) * 2.0, -24.0, 2.0)
			persist_save()
		2:
			sfx_on = not sfx_on
			persist_save()
		3:
			sfx_vol_db = clampf(sfx_vol_db + float(dir) * 2.0, -24.0, 6.0)
			persist_save()
		4:
			shake_on = not shake_on
			persist_save()
		5:
			rumble_on = not rumble_on
			persist_save()
		6: toggle_fullscreen()
		7:
			# AUTO -> HIGH -> MEDIUM -> LOW -> AUTO (dir -1 reverses)
			var cur = 0 if quality_auto else quality + 1
			cur = (cur + dir + 4) % 4
			quality_auto = cur == 0
			if not quality_auto:
				quality = cur - 1
				apply_quality()
			persist_save()
		8:
			reticle_on = not reticle_on
			persist_save()
	play_sfx(snd_ui_hover, -5.0, 1.0 + float(options_sel) * 0.04)


func options_activate() -> void:
	if options_sel >= 9:
		play_sfx(snd_ui_confirm, -4.0)
		state = "title"
	else:
		options_adjust(1)


func ship_stat_bars(id: String) -> Array:
	# [label, 0..1 normalized across roster] Hull/Speed/Damage/Fire/Crit
	var table = {
		"standard07": [100.0, 1.0, 1.0, 1.0, 0.05],
		"lancer": [75.0, 1.18, 1.0, 1.0, 0.15],
		"bastion": [150.0, 0.78, 1.0, 1.0, 0.05],
		"wraith": [70.0, 1.12, 1.1, 1.0, 0.05],
		"carrier": [90.0, 0.95, 0.75, 0.67, 0.05], # fire bar: missile rate -33%
		"pyre": [80.0, 1.0, 1.1, 0.9, 0.05],
		"scavenger_ship": [90.0, 1.0, 0.9, 1.0, 0.05],
		"glasswing": [45.0, 1.08, 1.55, 1.0, 0.20],
	}
	var v: Array = table.get(id, table["standard07"])
	return [["HULL", clampf(float(v[0]) / 150.0, 0.05, 1.0)],
		["SPEED", clampf((float(v[1]) - 0.7) / 0.55, 0.05, 1.0)],
		["DAMAGE", clampf(float(v[2]) / 1.6, 0.05, 1.0)],
		["FIRE", clampf(float(v[3]) / 1.1, 0.05, 1.0)],
		["CRIT", clampf(float(v[4]) / 0.22, 0.05, 1.0)]]


func activate_ship(i: int) -> bool:
	if i < 0 or i >= SHIPS.size():
		return false
	ship_sel = i
	var ship: Dictionary = SHIPS[i]
	if not ship_unlocked(ship.id):
		if not bool(ship.get("demo", true)):
			play_sfx(snd_hit, -6.0, 0.7) # locked for now - silhouette only
			return false
		if salvage < int(ship.cost):
			play_sfx(snd_hit, -6.0, 0.7)
			return false
		salvage -= int(ship.cost)
		ship_unlocks[ship.id] = true
		play_sfx(snd_meta_buy if snd_meta_buy != null else snd_evolution, -4.0, 1.0)
		rumble(0.4, 0.7, 0.35)
	selected_ship = ship.id
	if not player.is_empty():
		player.ship_id = selected_ship # title flyby matches the pick immediately
	play_sfx(snd_ui_confirm, -4.0)
	persist_save()
	return true


func confirm_ship(i: int) -> void:
	# Contract flow: owned ship select + launch; locked ship first press
	# buys/selects, second launches. Title SHIPS is browse/buy/select only.
	var was_owned = i >= 0 and i < SHIPS.size() and ship_unlocked(SHIPS[i].id)
	if activate_ship(i) and was_owned and ships_return == "stages":
		start_run()


func open_ship_select(from_state: String = "title") -> void:
	ships_return = from_state
	state = "ships"
	ship_bar_t = 0.0
	ship_sel = maxi(0, SHIPS.find(ship_def()))


func open_stage_select() -> void:
	state = "stages"
	stage_sel = selected_stage
	map_cursor_pos = stage_node_pos(stage_sel)
	map_sel_t = 1.0
	map_panel_t = 1.0


func stage_card_rect(i: int) -> Rect2:
	# Legacy hit-rect retained for callers; star-map nodes are the real UI.
	var c = stage_node_pos(i)
	return Rect2(c - Vector2(34, 34), Vector2(68, 68))


func zone_unlocked(i: int) -> bool:
	# Zone 1 always open. Zone 2 unlocks permanently once Stoneheart is
	# recovered (beating Zone 1); the fragment save is the unlock record,
	# so existing saves with a Zone 1 win open it immediately.
	if i == 0:
		return true
	if i == 1:
		return bool(fragments_recovered.get("emberheart", false))
	return false


func zone_goal() -> int:
	return 775 if selected_stage == 1 else GOAL


func zone_boss_time() -> float:
	return 320.0 if selected_stage == 1 else BOSS_TIME


func zone_difficulty() -> float:
	return 0.78 if selected_stage == 1 else ZONE_DIFFICULTY


func zone_boss_id() -> String:
	return "salvage_baron" if selected_stage == 1 else "boulder_king"


func zone_fragment_id() -> String:
	return "keelstar" if selected_stage == 1 else "emberheart"


func confirm_stage(i: int) -> void:
	if i < 0 or i >= STAGES.size():
		return
	stage_sel = i
	if not zone_unlocked(i):
		play_sfx(snd_hit, -6.0, 0.7) # locked: beat Zone 1 / future zone
		return
	selected_stage = i
	play_sfx(snd_ui_confirm, -4.0)
	open_ship_select("stages")



func today_key() -> String:
	var d = Time.get_date_dict_from_system()
	return "%04d-%02d-%02d" % [int(d.year), int(d.month), int(d.day)]


func daily_contract() -> Dictionary:
	var d = Time.get_date_dict_from_system()
	var seed = int(d.year) * 372 + int(d.month) * 31 + int(d.day)
	return DAILY_CONTRACTS[seed % DAILY_CONTRACTS.size()]


func contract_rect() -> Rect2:
	return Rect2(180, 560, 600, 62)


func summary_button_count() -> int:
	return 4 if state == "win" else 3


func summary_button_rect(i: int) -> Rect2:
	if state == "win":
		return Rect2(52 + i * 220, 556, 204, 44)
	return Rect2(150 + i * 230, 556, 210, 44)


func can_continue() -> bool:
	# Next zone exists in the demo only after Zone 1 (Stoneheart opens 2).
	return state == "win" and selected_stage == 0 and zone_unlocked(1)


func summary_labels() -> Array:
	if state == "win":
		var cont = "CONTINUE TO ZONE 2" if can_continue() else "ZONE 3 — COMING SOON"
		return [cont, "REPLAY ZONE %d" % (selected_stage + 1), "STAR MAP", "TITLE"]
	return ["RUN AGAIN", "CHANGE SHIP", "TITLE"]


func fmt_time(t: float) -> String:
	if t <= 0.0:
		return "--:--"
	return "%d:%02d" % [int(t) / 60, int(t) % 60]


func default_record() -> Dictionary:
	return {"runs": 0, "wins": 0, "kills": 0, "best_kills": 0,
		"best_clear": 0.0, "longest": 0.0, "fastest_boss": 0.0, "best_streak": 0}


func record_for(key: String) -> Dictionary:
	var r = records.get(key, {})
	if typeof(r) != TYPE_DICTIONARY:
		r = {}
	var out = default_record()
	for k in out:
		if r.has(k):
			out[k] = r[k]
	return out


func finalize_run_records(won: bool) -> void:
	# Called once per zone segment from save_best (run_banked guard there).
	# Continue runs bank per zone: kills are delta-only, overall runs count
	# once, wins count per zone cleared, per-zone record keyed zone0/zone1.
	new_records = []
	var ship_id = str(player.get("ship_id", selected_ship))
	var delta_kills = maxi(0, run_kills - banked_run_kills)
	var total_time = total_run_time + run_time
	for key in ["overall", ship_id, "zone%d" % selected_stage]:
		var r = record_for(key)
		if key == "overall" or key == ship_id:
			if not run_record_counted:
				r.runs = int(r.runs) + 1
		else:
			r.runs = int(r.runs) + 1 # one attempt per zone segment
		r.kills = int(r.kills) + delta_kills
		if won:
			r.wins = int(r.wins) + 1
			if float(r.best_clear) <= 0.0 or run_time < float(r.best_clear):
				r.best_clear = run_time
				if key == "overall":
					new_records.append("FASTEST CLEAR " + fmt_time(run_time))
			if boss_kill_time > 0.0 and (float(r.fastest_boss) <= 0.0 or boss_kill_time < float(r.fastest_boss)):
				r.fastest_boss = boss_kill_time
				if key == "overall":
					new_records.append("FASTEST BOSS KILL " + fmt_time(boss_kill_time))
		if run_kills > int(r.best_kills):
			r.best_kills = run_kills
			if key == "overall" and run_kills > 0:
				new_records.append("MOST KILLS %d" % run_kills)
		var longest_t = total_time if key != "zone%d" % selected_stage else run_time
		if longest_t > float(r.longest):
			r.longest = longest_t
			if key == "overall" and not won:
				new_records.append("LONGEST SURVIVAL " + fmt_time(total_time))
		if best_chain > int(r.best_streak):
			r.best_streak = best_chain
			if key == "overall" and best_chain >= 10:
				new_records.append("BEST STREAK x%d" % best_chain)
		records[key] = r
	run_record_counted = true
	if score > best_score:
		new_records.append("BEST SCORE %d" % score)


func apply_daily_contract() -> void:
	if not contract_active:
		return
	match contract_id:
		"glass_hull":
			player.max_hp = maxf(20.0, player.max_hp * 0.5)
			player.hp = player.max_hp
			player.ship_base_hp = player.max_hp
			player.damage *= 1.35
		"rich_salvage":
			player.ship_salvage_mult = float(player.ship_salvage_mult) * 2.0
		"no_specials":
			special_charges = 0
		"crit_storm":
			player.crit += 0.25
		"fast_dash":
			player.dash_cd_max *= 0.45
			surge_timer = 60.0
		"max_magnet":
			player.magnet += 520.0


func build_entries() -> Array:
	# [{name, lvl, icons, cat}] for summary / pause recap
	normalize_fusions()
	var out: Array = []
	for cat in ["WEAPON", "PASSIVE"]:
		for u in UPGRADES:
			if u.cat == cat and upgrades.get(u.id, 0) > 0:
				out.append({"name": u.name, "lvl": int(upgrades[u.id]), "icons": [u.id], "cat": cat})
		for f in fusions:
			if f.cat == cat:
				out.append({"name": fused_name(f), "lvl": int(f.level), "icons": f.comps, "cat": cat})
		for ev in EVOLUTIONS:
			if ev[5] == cat and upgrades.get(ev[0], 0) > 0:
				out.append({"name": "★ " + ev[1], "lvl": int(upgrades[ev[0]]), "icons": [ev[2], ev[3]], "cat": cat, "asc": ev[0], "desc": asc_plain_desc(ev[0])})
		for tr in TRIPLE_ASCENSIONS:
			if tr[6] == cat and upgrades.get(tr[0], 0) > 0:
				out.append({"name": "★★★ " + tr[1], "lvl": int(upgrades[tr[0]]), "icons": [tr[2], tr[3]], "cat": cat, "asc": tr[0], "desc": asc_plain_desc(tr[0])})
	return out


func continue_to_next_zone() -> void:
	if not can_continue():
		play_sfx(snd_hit, -6.0, 0.7) # Zone 3 locked in the demo
		return
	# Fresh build in the next zone (Christopher, Dec 24): upgrades do NOT
	# carry over. Same ship, salvage already banked, contract continues.
	run_zones_cleared += 1
	total_run_time += run_time
	selected_stage = 1
	stage_sel = 1
	play_sfx(snd_ui_confirm, -4.0)
	start_run(true)


func summary_activate(i: int) -> void:
	summary_sel = clampi(i, 0, summary_button_count() - 1)
	if state == "win":
		match summary_sel:
			0:
				continue_to_next_zone()
			1:
				play_sfx(snd_ui_confirm, -4.0)
				start_run()
			2:
				play_sfx(snd_ui_confirm, -4.0)
				open_stage_select()
			3:
				play_sfx(snd_ui_confirm, -4.0)
				state = "title"
		return
	play_sfx(snd_ui_confirm, -4.0)
	match summary_sel:
		0:
			start_run()
		1:
			open_ship_select("stages")
		2:
			state = "title"


func start_run(continued: bool = false) -> void:
	arena_rubble.clear()
	view_zoom = 1.0
	arena_open = 0.0
	# continued = next zone after victory: fresh build/ship stats/drafts,
	# but run totals, banked deltas, and the daily contract carry over.
	var keep = {}
	if continued:
		keep = {"score": score, "shards": shards, "run_kills": run_kills,
			"best_chain": best_chain, "evo_count": evo_count,
			"fusion_count": fusion_count, "oc_count": oc_count,
			"run_specials_used": run_specials_used,
			"run_damage_taken": run_damage_taken, "run_hits_taken": run_hits_taken,
			"contract_active": contract_active, "contract_id": contract_id,
			"contract_date": contract_date}
	else:
		run_damage_taken = 0.0; run_hits_taken = 0
		run_zones_cleared = 0; total_run_time = 0.0
		banked_run_kills = 0; banked_shards = 0; banked_auto_salvage = 0
		run_graze_salvage = 0; banked_graze_salvage = 0
		run_record_counted = false
	reset_player()
	bullets.clear(); ebullets.clear(); enemies.clear(); particles.clear()
	pickups.clear(); floaters.clear(); rings.clear(); arcs.clear(); afterimages.clear()
	flashes.clear(); beams.clear(); starbursts.clear(); ghosts.clear()
	vortices.clear(); debris.clear(); trail.clear(); hitstop = 0.0; hitstop_cd = 0.0
	dmg_dir_t = 0.0; streak_pop_t = 0.0; hurt_flash = 0.0
	sing_mines.clear(); hull_bugs.clear(); solar_trail.clear(); acid_bombs.clear(); acid_clouds.clear(); pending_blasts.clear(); black_holes.clear(); cryo_bombs.clear()
	hazard_zones.clear(); rock_slams.clear(); shard_strikes.clear(); bolt_fx.clear(); latch_count = 0; hull_groan_t = 7.0
	boss = {}; choices = []; upgrades = {}
	pending_draft = 0; pending_reactors = 0; pending_boss = false
	special_charges = 3; special_flash_t = 0.0
	kills = 0; run_kills = 0; next_upgrade_at = FIRST_UPGRADE_AT
	drafts_earned = 0; draft_pause_cd = 0.0; draft_prev_at = 0
	reactor_pause_cd = 0.0; reactor_spawn_cd = 0.0
	fusions = []; fusion_count = 0; banished = {}; ascended_components = []
	# Contract loadout snapshot: only the 5 equipped nodes apply.
	run_loadout = meta_loadout.duplicate()
	rerolls = 1 + (1 if has_contract("quartermaster") else 0)
	banishes = 1 + (1 if has_contract("quartermaster") else 0)
	weapon_slots = 3; passive_slots = 3
	run_banked = false; last_salvage = 0; dash_prev = true # launch key held != dash
	if not continued:
		run_auto_salvage = 0
	run_specials_used = 0; boss_spawn_run_time = -1.0; boss_kill_time = 0.0
	summary_sel = 0; new_records = []; contract_bonus_paid = 0
	if continued:
		contract_active = bool(keep.contract_active)
		contract_id = str(keep.contract_id)
		contract_date = str(keep.contract_date)
	else:
		contract_active = contract_on
		contract_date = today_key()
		contract_id = str(daily_contract().id) if contract_active else ""
	mini_done = [false, false]; carrier_done = [false, false, false, false]; rush_done = [false, false]; list_mode = ""; surge_timer = 118.0
	run_time = 0.0; multiplier = 1.0; mult_timer = 0.0
	if continued:
		score = int(keep.score); shards = int(keep.shards)
		run_kills = int(keep.run_kills); best_chain = int(keep.best_chain)
		evo_count = int(keep.evo_count); fusion_count = int(keep.fusion_count)
		oc_count = int(keep.oc_count)
		run_specials_used = int(keep.run_specials_used)
		run_damage_taken = float(keep.run_damage_taken)
		run_hits_taken = int(keep.run_hits_taken)
	else:
		score = 0; shards = 0; best_chain = 0; evo_count = 0; oc_count = 0
	streak = 0; spawn_timer = 1.2 if continued else 0.7 # brief breath before first trickle
	overclock_step = 0; overclock_target = ""
	banner_text = "FRESH BUILD — UPGRADES DO NOT CARRY OVER" if continued else ""
	banner_t = 2.6 if continued else 0.0
	sector_t = 4.6 if selected_stage == 1 else 3.4
	paused = false
	apply_ship()
	apply_contract_loadout()
	apply_daily_contract()
	update_camera(0.0, true)
	state = "playing"
	music_intensity = 0.0; music_pressure = 0.0; music_duck = 0.0; music_duck_hold = 0.0
	music_loops = 0; music_bar = 0; music_last_pos = 0.0
	if music_on:
		set_music_variant(7 if selected_stage == 1 else 0, 0.0)


func corridor_half(y: float) -> float:
	# Boss fights blow the corridor open (arena_open 0->1, Dec 26).
	return lerpf(470.0 + sin(y * 0.004 + time * 0.25) * 50.0, 548.0, arena_open)


# World->screen transform honoring the boss-arena zoom. At zoom 1
# these are exactly the legacy shake_offset - cam expressions.
func wbase() -> Vector2:
	return Vector2(W, H) * 0.5 * (1.0 - view_zoom) + (shake_offset - cam) * view_zoom


func wzoomv() -> Vector2:
	return Vector2(view_zoom, view_zoom)


func w2s(p: Vector2) -> Vector2:
	return wbase() + view_zoom * p


func on_screen(pos: Vector2, margin: float = 0.0) -> bool:
	var vw = W / view_zoom * 0.5 + margin
	var vh = H / view_zoom * 0.5 + margin
	var cc = cam + Vector2(W, H) * 0.5
	return absf(pos.x - cc.x) < vw and absf(pos.y - cc.y) < vh


func update_camera(delta: float, snap: bool = false) -> void:
	var look = Vector2.from_angle(player.angle) * 64.0 + player.vel * 0.16
	var target = player.pos + look - Vector2(W, H) * 0.5
	if state == "warning" and not boss.is_empty():
		# Boss intro: drift the camera toward the boss so the
		# destruction and pull-back read as one reveal.
		var bt = boss.pos - Vector2(W, H) * 0.5
		bt.x = clampf(bt.x, -110.0, 110.0)
		bt.y = clampf(bt.y, 0.0, WORLD_H - H)
		target = target.lerp(bt, 0.5)
	target.x = clampf(target.x, -110.0, 110.0)
	target.y = clampf(target.y, 0.0, WORLD_H - H)
	if snap:
		cam = target
	else:
		cam = cam.lerp(target, minf(1.0, delta * 5.0))
	if delta > 0.0:
		# Christopher's sequence: warning first, THEN the pull-back.
		var zt = 1.0
		if state == "boss":
			zt = BOSS_ZOOM
		elif state == "warning" and warning_dur - warning_t > 2.4:
			zt = BOSS_ZOOM
		view_zoom = lerpf(view_zoom, zt, minf(1.0, delta * 1.05))
		var at = 1.0 if (state == "boss" or (state == "warning" and warning_dur - warning_t > 2.4)) else 0.0
		arena_open = lerpf(arena_open, at, minf(1.0, delta * (0.5 if at > arena_open else 0.8)))


# ---------------------------------------------------------------- input
# Shared enemy spatial hash, rebuilt once per frame in update_enemies and
# reused by bullet collision / chain arcs. Cell 72px > max enemy diameter
# step, so a 3x3 neighbourhood always covers collision radius.
func rebuild_enemy_grid() -> void:
	enemy_grid.clear()
	for e in enemies:
		if e.get("dead", false):
			continue
		var key = Vector2i(int(e.pos.x / 72.0), int(e.pos.y / 72.0))
		if not enemy_grid.has(key):
			enemy_grid[key] = []
		enemy_grid[key].append(e)


func enemies_near(pos: Vector2, radius: float) -> Array:
	var out: Array = []
	var c = Vector2i(int(pos.x / 72.0), int(pos.y / 72.0))
	var span = maxi(1, int(ceil(radius / 72.0)))
	for dx in range(-span, span + 1):
		for dy in range(-span, span + 1):
			# Dec 26 optimization: has()+index instead of get(key, []) —
			# the default [] allocated a throwaway Array per cell per call
			# (enemies_near runs per bullet / per weapon query).
			var ck = c + Vector2i(dx, dy)
			if not enemy_grid.has(ck):
				continue
			for e in enemy_grid[ck]:
				if not e.get("dead", false):
					out.append(e)
	return out


func particle_cap() -> int:
	# Dec 24 perf pass: caps cut hard (was 950/700/450) — particle
	# dictionaries + per-particle draw calls were a top frame cost.
	return [800, 480, 220][quality] # Dec 25 crash hardening: solar triple pinned 1100 cap


func fx_scale() -> float:
	# Burst density scales down as the screen fills / quality drops, so
	# kill-chain particle storms can't spiral into frame spikes.
	var base = [1.3, 0.75, 0.35][quality]
	if fx_total_count() > 420:
		base *= 0.4
	elif fx_total_count() > 260:
		base *= 0.65
	if enemies.size() > 70:
		base *= 0.75
	# Continuous perf factor: bursts thin out immediately when frame
	# time climbs, before the quality tier even steps down.
	if perf_ema_ms > 26.0:
		base *= 0.35
	elif perf_ema_ms > 20.0:
		base *= 0.6
	return base


func apply_quality() -> void:
	max_lights = [20, 10, 4][quality]
	# MSAA by tier (Mobile renderer: cheap at High, off at Low).
	var vp = get_viewport()
	if vp != null:
		vp.msaa_2d = [Viewport.MSAA_4X, Viewport.MSAA_2X, Viewport.MSAA_DISABLED][quality]
	if env_ref != null:
		# HDR glow is a full-screen pass; only High keeps it.
		env_ref.glow_enabled = quality == 0
		env_ref.glow_intensity = 0.55
		env_ref.glow_strength = 1.1
	# Trim live FX to the new tier immediately (slice once, not
	# pop_front shifts) so a quality drop actually relieves the frame.
	var pcap = particle_cap()
	if particles.size() > pcap:
		particles = particles.slice(particles.size() - pcap)
	var dcap = [120, 80, 44][quality]
	if debris.size() > dcap:
		debris = debris.slice(debris.size() - dcap)


func update_perf(delta: float) -> void:
	# Auto quality: sustained <50fps in a run steps quality down (fewer
	# particles/lights, bloom off at low); long smooth stretch steps back
	# up. Cooldown prevents oscillation. F3 shows FPS + quality tier.
	sfx_frame_count = 0
	if delta > 0.0:
		perf_ema_ms = lerpf(perf_ema_ms, minf(delta, 0.1) * 1000.0, 0.09)
	perf_cooldown = maxf(0.0, perf_cooldown - delta)
	if not quality_auto or not (state in ["playing", "boss"]) or paused or perf_cooldown > 0.0:
		return
	if perf_ema_ms > 19.0:
		perf_low_t += delta
		perf_good_t = 0.0
		# Severe stutter steps down in ~0.35s; sustained slow in ~0.8s
		# (was 2s — Christopher felt major stutter before it reacted).
		var need = 0.35 if perf_ema_ms > 27.0 else 0.8
		if perf_low_t > need and quality < 2:
			quality += 1
			apply_quality()
			perf_low_t = 0.0
			perf_cooldown = 2.5
	elif perf_ema_ms < 17.2:
		perf_good_t += delta
		perf_low_t = 0.0
		if perf_good_t > 20.0 and quality > 0:
			quality -= 1
			apply_quality()
			perf_good_t = 0.0
			perf_cooldown = 10.0
	else:
		perf_low_t = 0.0
		perf_good_t = 0.0


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		pad_active = false
		var k: int = event.keycode
		if k == KEY_KP_ENTER:
			k = KEY_ENTER # keypad Enter confirms like main Enter everywhere
		if k == KEY_F3:
			perf_show = not perf_show
		elif state == "intro":
			if k == KEY_ESCAPE:
				intro_finish() # ESC skips straight to title
			else:
				intro_advance() # any other key: complete line, then next beat
		elif state == "title" and k == KEY_U:
			state = "meta"
			meta_sel = 0
		elif state == "title" and k == KEY_R:
			state = "records"
		elif state == "title" and (k == KEY_UP or k == KEY_W):
			title_sel = (title_sel + 5) % 6
		elif state == "title" and (k == KEY_DOWN or k == KEY_S):
			title_sel = (title_sel + 1) % 6
		elif state == "title" and (k == KEY_ENTER or k == KEY_SPACE):
			title_activate(title_sel)
		elif state == "options":
			if k == KEY_ESCAPE:
				state = "title"
			elif k == KEY_UP or k == KEY_W:
				options_sel = (options_sel + 9) % 10
			elif k == KEY_DOWN or k == KEY_S:
				options_sel = (options_sel + 1) % 10
			elif k == KEY_LEFT or k == KEY_A:
				if options_sel < 9:
					options_adjust(-1)
			elif k == KEY_RIGHT or k == KEY_D:
				if options_sel < 9:
					options_adjust(1)
			elif k == KEY_ENTER or k == KEY_SPACE:
				options_activate()
		elif state == "records":
			if k == KEY_ESCAPE or k == KEY_R or k == KEY_ENTER or k == KEY_SPACE:
				state = "title"
		elif state == "stages":
			if k == KEY_ESCAPE:
				state = "title"
			elif k == KEY_LEFT or k == KEY_A:
				stage_move(Vector2.LEFT)
			elif k == KEY_RIGHT or k == KEY_D:
				stage_move(Vector2.RIGHT)
			elif k == KEY_UP or k == KEY_W:
				stage_move(Vector2.UP)
			elif k == KEY_DOWN or k == KEY_S:
				stage_move(Vector2.DOWN)
			elif k == KEY_C:
				contract_on = not contract_on
				play_sfx(snd_ui_confirm, -4.0)
				persist_save()
			elif k == KEY_ENTER or k == KEY_SPACE:
				confirm_stage(stage_sel)
			elif k >= KEY_1 and k <= KEY_8:
				confirm_stage(k - KEY_1)
		elif state == "ships":
			if k == KEY_ESCAPE:
				state = ships_return
			elif k == KEY_LEFT or k == KEY_A or k == KEY_UP or k == KEY_W:
				ship_sel = maxi(0, ship_sel - 1)
				ship_bar_t = 0.35
			elif k == KEY_RIGHT or k == KEY_D or k == KEY_DOWN or k == KEY_S:
				ship_sel = mini(SHIPS.size() - 1, ship_sel + 1)
				ship_bar_t = 0.35
			elif k == KEY_ENTER or k == KEY_SPACE:
				confirm_ship(ship_sel)
			elif k >= KEY_1 and k <= KEY_8:
				confirm_ship(k - KEY_1)
		elif state == "meta":
			if k == KEY_ESCAPE or k == KEY_U:
				state = "title"
			elif k == KEY_LEFT or k == KEY_A:
				meta_move(Vector2.LEFT)
			elif k == KEY_RIGHT or k == KEY_D:
				meta_move(Vector2.RIGHT)
			elif k == KEY_UP or k == KEY_W:
				meta_move(Vector2.UP)
			elif k == KEY_DOWN or k == KEY_S:
				meta_move(Vector2.DOWN)
			elif k == KEY_ENTER or k == KEY_SPACE:
				meta_activate(meta_sel)
		elif state == "dead" or state == "win":
			if k == KEY_R:
				start_run()
			elif k == KEY_C and state == "win":
				continue_to_next_zone()
			elif k == KEY_LEFT or k == KEY_A:
				summary_sel = maxi(0, summary_sel - 1)
			elif k == KEY_RIGHT or k == KEY_D:
				summary_sel = mini(summary_button_count() - 1, summary_sel + 1)
			elif k == KEY_ENTER or k == KEY_SPACE:
				summary_activate(summary_sel)
			elif k == KEY_ESCAPE:
				state = "title"
		elif state == "upgrade" and overclock_step > 0:
			if k == KEY_ESCAPE or k == KEY_BACKSPACE:
				overclock_back()
			elif k == KEY_LEFT or k == KEY_A:
				card_sel = maxi(0, card_sel - 1)
			elif k == KEY_RIGHT or k == KEY_D:
				card_sel = maxi(0, mini(overclock_options().size() - 1, card_sel + 1))
			elif k == KEY_UP or k == KEY_W:
				card_sel = maxi(0, card_sel - reactor_nav_cols(overclock_options().size()))
			elif k == KEY_DOWN or k == KEY_S:
				card_sel = maxi(0, mini(overclock_options().size() - 1,
					card_sel + reactor_nav_cols(overclock_options().size())))
			elif k == KEY_ENTER or k == KEY_SPACE:
				choose_overclock_option(card_sel)
			elif k >= KEY_1 and k <= KEY_8:
				choose_overclock_option(k - KEY_1)
		elif state == "upgrade" and overclock_step == 0 and (k == KEY_LEFT or k == KEY_A):
			card_sel = maxi(0, card_sel - 1)
		elif state == "upgrade" and overclock_step == 0 and (k == KEY_RIGHT or k == KEY_D):
			card_sel = maxi(0, mini(choices.size() - 1, card_sel + 1))
		elif state == "upgrade" and overclock_step == 0 and (k == KEY_ENTER or k == KEY_SPACE):
			choose_upgrade(card_sel)
		elif state == "upgrade" and not reactor_mode and k == KEY_R:
			reroll_draft()
		elif state == "upgrade" and not reactor_mode and k == KEY_B:
			banish_selected()
		elif state == "upgrade" and k >= KEY_1 and k <= KEY_6:
			choose_upgrade(k - KEY_1)
		elif paused and state in ["playing", "boss", "warning"] and (k == KEY_LEFT or k == KEY_A):
			pause_sel = (pause_sel + 3) % 4
			pause_confirm = -1
		elif paused and state in ["playing", "boss", "warning"] and (k == KEY_RIGHT or k == KEY_D):
			pause_sel = (pause_sel + 1) % 4
			pause_confirm = -1
		elif paused and state in ["playing", "boss", "warning"] and (k == KEY_ENTER or k == KEY_SPACE):
			pause_activate(pause_sel)
		elif k == KEY_P or k == KEY_ESCAPE:
			if state in ["playing", "boss", "warning"]:
				if paused and pause_confirm >= 0:
					pause_confirm = -1 # ESC cancels armed quit first
				else:
					paused = not paused
					if paused:
						pause_sel = 0
						pause_confirm = -1
		elif k == KEY_Q:
			use_special()
		elif k == KEY_F:
			autofire = not autofire
		elif k == KEY_M:
			set_music_on(not music_on)
		elif k == KEY_V:
			sfx_on = not sfx_on
			persist_save()
		elif k == KEY_COMMA:
			music_vol_db = clampf(music_vol_db - 2.0, -24.0, 2.0)
			persist_save()
		elif k == KEY_PERIOD:
			music_vol_db = clampf(music_vol_db + 2.0, -24.0, 2.0)
			persist_save()
		elif k == KEY_X:
			shake_on = not shake_on
			persist_save()
		elif k == KEY_G:
			toggle_fullscreen()
		elif paused and k == KEY_R:
			start_run()
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_RIGHT:
		# right-click backs out of Ascend/Fuse/Overclock lists to the Reactor menu
		if state == "upgrade" and overclock_step > 0:
			pad_active = false
			overclock_back()
	if event is InputEventMouseMotion and paused:
		var pmp: Vector2 = get_global_mouse_position()
		for i in 4:
			if pause_button_rect(i).has_point(pmp):
				if pause_sel != i:
					pause_confirm = -1
				pause_sel = i
				break
	if event is InputEventMouseMotion and state == "title":
		var tmp: Vector2 = get_global_mouse_position()
		for i in 6:
			if title_menu_rect(i).has_point(tmp):
				title_sel = i
				break
	if event is InputEventMouseMotion and state == "options":
		var omp2: Vector2 = get_global_mouse_position()
		for i in 10:
			if options_rect(i).has_point(omp2):
				options_sel = i
				break
	if event is InputEventMouseMotion and state == "stages":
		var smp: Vector2 = get_global_mouse_position()
		for i in STAGES.size():
			if smp.distance_to(stage_node_pos(i)) <= 42.0:
				stage_sel = i
				break
	if event is InputEventMouseMotion and state == "meta":
		var mmp: Vector2 = get_global_mouse_position()
		for i in META_NODES.size():
			if mmp.distance_to(meta_node_pos(i)) <= meta_node_radius(i) + 10.0:
				meta_sel = i
				break
	if event is InputEventMouseMotion and state == "ships":
		var hmp: Vector2 = get_global_mouse_position()
		for i in SHIPS.size():
			if ship_card_rect(i).has_point(hmp):
				if ship_sel != i:
					ship_bar_t = 0.35
				ship_sel = i
				break
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		pad_active = false
		var mp: Vector2 = get_global_mouse_position()
		if paused:
			for i in 4:
				if pause_button_rect(i).has_point(mp):
					pause_activate(i)
					break
		elif state == "intro":
			intro_advance() # click: complete line, then next beat
		elif state == "records":
			state = "title"
		elif state == "stages" and contract_rect().has_point(mp):
			contract_on = not contract_on
			play_sfx(snd_ui_confirm, -4.0)
			persist_save()
		elif state == "stages":
			for i in STAGES.size():
				if mp.distance_to(stage_node_pos(i)) <= 42.0:
					confirm_stage(i)
					break
		elif state == "meta":
			for i in META_NODES.size():
				if mp.distance_to(meta_node_pos(i)) <= meta_node_radius(i) + 10.0:
					meta_sel = i
					meta_activate(i)
					break
		elif state == "ships":
			handle_ship_click(mp)
		elif state == "options":
			for i in 10:
				if options_rect(i).has_point(mp):
					options_sel = i
					options_activate()
					break
		elif state == "title":
			for i in 6:
				if title_menu_rect(i).has_point(mp):
					title_activate(i)
					break
		elif state == "upgrade":
			if overclock_step == 0 and not reactor_mode and reroll_rect().has_point(mp):
				reroll_draft()
			elif overclock_step == 0 and not reactor_mode and banish_rect().has_point(mp):
				banish_selected()
			elif overclock_step > 0:
				if back_rect().has_point(mp):
					overclock_back() # back to Reactor menu, Reactor not consumed
				else:
					for i in overclock_options().size():
						if reactor_card_rect(i, overclock_options().size()).has_point(mp):
							choose_overclock_option(i)
							break
			else:
				for i in choices.size():
					if card_rect(i).has_point(mp):
						choose_upgrade(i)
						break
		elif state in ["dead", "win"]:
			for i in summary_button_count():
				if summary_button_rect(i).has_point(mp):
					summary_activate(i)
					break


func _on_joy_connection_changed(device: int, connected: bool) -> void:
	if connected:
		pad_id = device
	elif device == pad_id:
		var pads = Input.get_connected_joypads()
		pad_id = pads[0] if pads.size() > 0 else -1
		if pad_id == -1:
			pad_active = false


func pad_axis(axis: int) -> float:
	if pad_id < 0:
		return 0.0
	return Input.get_joy_axis(pad_id, axis)


func pad_stick(ax: int, ay: int) -> Vector2:
	var v = Vector2(pad_axis(ax), pad_axis(ay))
	if v.length() < 0.2:
		return Vector2.ZERO
	# rescale past deadzone for analog feel
	var m = clampf((v.length() - 0.2) / 0.8, 0.0, 1.0)
	return v.normalized() * m


func pad_btn(btn: int) -> bool:
	return pad_id >= 0 and Input.is_joy_button_pressed(pad_id, btn)


func pad_pressed(btn: int) -> bool:
	# edge detect, polled once per frame in _process via pad_poll
	var now = pad_btn(btn)
	var was = pad_prev.get(btn, false)
	pad_prev[btn] = now
	return now and not was


func add_hitstop(dur: float, min_gap: float = 0.35) -> void:
	# Game-feel pack (Dec 23): micro-freezes, frequency-capped. Small
	# freezes never stack or chain; big beats (>=90ms) may override.
	if state not in ["playing", "boss", "warning"]:
		return
	if hitstop > 0.0 and dur < 0.09:
		return
	if hitstop_cd > 0.0 and dur < 0.09:
		return
	hitstop = maxf(hitstop, dur)
	hitstop_cd = maxf(hitstop_cd, min_gap)


func add_shake(amount: float) -> void:
	if shake_on:
		shake = maxf(shake, amount)


func note_damage_direction(from_pos: Vector2, amount: float) -> void:
	if from_pos == Vector2.INF or player.is_empty():
		return
	var away = from_pos - player.pos
	if away.length_squared() < 4.0:
		return
	dmg_dir_angle = away.angle()
	dmg_dir_t = 0.6
	dmg_dir_strength = clampf(0.45 + amount / 16.0, 0.45, 1.0)


func rumble(weak: float, strong: float, dur: float) -> void:
	if rumble_on and pad_id >= 0:
		Input.start_joy_vibration(pad_id, weak, strong, dur)


func pad_poll() -> void:
	if pad_id < 0:
		return
	var a = pad_pressed(JOY_BUTTON_A)
	var x_btn = pad_pressed(JOY_BUTTON_X)
	var b = pad_pressed(JOY_BUTTON_B)
	var y = pad_pressed(JOY_BUTTON_Y)
	var start = pad_pressed(JOY_BUTTON_START)
	var dl = pad_pressed(JOY_BUTTON_DPAD_LEFT)
	var dr = pad_pressed(JOY_BUTTON_DPAD_RIGHT)
	var du = pad_pressed(JOY_BUTTON_DPAD_UP)
	var dd = pad_pressed(JOY_BUTTON_DPAD_DOWN)
	if pad_pressed(JOY_BUTTON_LEFT_SHOULDER) or pad_pressed(JOY_BUTTON_RIGHT_SHOULDER):
		pad_active = true
		use_special()
	if a or b or y or start or dl or dr or du or dd:
		pad_active = true
	if y and state in ["playing", "boss", "warning"]:
		autofire = not autofire
	if start and state in ["playing", "boss", "warning"]:
		if paused and pause_confirm >= 0:
			pause_confirm = -1
		else:
			paused = not paused
			if paused:
				pause_sel = 0
				pause_confirm = -1
	elif paused:
		if dl:
			pause_sel = (pause_sel + 3) % 4
			pause_confirm = -1
		elif dr:
			pause_sel = (pause_sel + 1) % 4
			pause_confirm = -1
		elif a:
			pause_activate(pause_sel)
			dash_prev = true # resume A held != dash
		elif b:
			if pause_confirm >= 0:
				pause_confirm = -1
			else:
				paused = false
	if pad_pressed(JOY_BUTTON_BACK) and paused:
		paused = false
		start_run()
	match state:
		"intro":
			if b:
				intro_finish() # B skips straight to title
			elif a or start or x_btn or y or dl or dr or du or dd:
				intro_advance()
		"title":
			if pad_pressed(JOY_BUTTON_BACK):
				state = "records"
			elif x_btn:
				state = "meta"
				meta_sel = 0
			elif y:
				open_ship_select("title")
			elif du:
				title_sel = (title_sel + 5) % 6
			elif dd:
				title_sel = (title_sel + 1) % 6
			elif a or start:
				title_activate(title_sel)
			else:
				var tsy = pad_axis(JOY_AXIS_LEFT_Y)
				var tsign = 1 if tsy > 0.6 else (-1 if tsy < -0.6 else 0)
				if tsign != 0 and pad_prev.get("title_stick", 0) == 0:
					title_sel = (title_sel + tsign + 6) % 6
					pad_active = true
				pad_prev["title_stick"] = tsign
		"options":
			if b or start:
				state = "title"
			elif du:
				options_sel = (options_sel + 9) % 10
			elif dd:
				options_sel = (options_sel + 1) % 10
			elif dl and options_sel < 9:
				options_adjust(-1)
			elif dr and options_sel < 9:
				options_adjust(1)
			elif a:
				options_activate()
			else:
				var osy = pad_axis(JOY_AXIS_LEFT_Y)
				var osign = 1 if osy > 0.6 else (-1 if osy < -0.6 else 0)
				if osign != 0 and pad_prev.get("options_stick", 0) == 0:
					options_sel = (options_sel + osign + 10) % 10
					pad_active = true
				pad_prev["options_stick"] = osign
		"records":
			if b or a or start:
				state = "title"
		"stages":
			if x_btn:
				contract_on = not contract_on
				play_sfx(snd_ui_confirm, -4.0)
				persist_save()
			elif b or start:
				state = "title"
			elif dl:
				stage_move(Vector2.LEFT)
			elif dr:
				stage_move(Vector2.RIGHT)
			elif du:
				stage_move(Vector2.UP)
			elif dd:
				stage_move(Vector2.DOWN)
			elif a:
				confirm_stage(stage_sel)
			else:
				var ssx = pad_axis(JOY_AXIS_LEFT_X)
				var ssy = pad_axis(JOY_AXIS_LEFT_Y)
				var ssign = Vector2(1 if ssx > 0.6 else (-1 if ssx < -0.6 else 0), 1 if ssy > 0.6 else (-1 if ssy < -0.6 else 0))
				if ssign != Vector2.ZERO and pad_prev.get("stage_stick", Vector2.ZERO) == Vector2.ZERO:
					stage_move(Vector2.RIGHT if absf(ssx) >= absf(ssy) and ssx > 0.0 else (Vector2.LEFT if absf(ssx) >= absf(ssy) else (Vector2.DOWN if ssy > 0.0 else Vector2.UP)))
					pad_active = true
				pad_prev["stage_stick"] = ssign
		"ships":
			if b or y or start:
				state = ships_return
			elif dl or du:
				ship_sel = maxi(0, ship_sel - 1)
				ship_bar_t = 0.35
			elif dr or dd:
				ship_sel = mini(SHIPS.size() - 1, ship_sel + 1)
				ship_bar_t = 0.35
			elif a:
				confirm_ship(ship_sel)
			else:
				var hsx = pad_axis(JOY_AXIS_LEFT_X)
				var hsign = 1 if hsx > 0.6 else (-1 if hsx < -0.6 else 0)
				if hsign != 0 and pad_prev.get("ship_stick", 0) == 0:
					ship_sel = clampi(ship_sel + hsign, 0, SHIPS.size() - 1)
					ship_bar_t = 0.35
					pad_active = true
				pad_prev["ship_stick"] = hsign
		"meta":
			if b or start:
				state = "title"
			elif dl:
				meta_move(Vector2.LEFT)
			elif dr:
				meta_move(Vector2.RIGHT)
			elif du:
				meta_move(Vector2.UP)
			elif dd:
				meta_move(Vector2.DOWN)
			elif a:
				meta_activate(meta_sel)
			else:
				# left-stick flick travels the constellation too (edge-triggered)
				var msx = pad_axis(JOY_AXIS_LEFT_X)
				var msy = pad_axis(JOY_AXIS_LEFT_Y)
				var msign = Vector2(1 if msx > 0.6 else (-1 if msx < -0.6 else 0),
					1 if msy > 0.6 else (-1 if msy < -0.6 else 0))
				if msign != Vector2.ZERO and pad_prev.get("meta_stick", Vector2.ZERO) == Vector2.ZERO:
					meta_move(Vector2.RIGHT if absf(msx) >= absf(msy) and msx > 0.0 else
						(Vector2.LEFT if absf(msx) >= absf(msy) else
						(Vector2.DOWN if msy > 0.0 else Vector2.UP)))
					pad_active = true
				pad_prev["meta_stick"] = msign
		"dead", "win":
			if dl:
				summary_sel = maxi(0, summary_sel - 1)
			elif dr:
				summary_sel = mini(summary_button_count() - 1, summary_sel + 1)
			elif b:
				state = "title"
			elif a or start:
				summary_activate(summary_sel)
		"upgrade":
			if overclock_step > 0:
				var n_opts = overclock_options().size()
				var n_cols = reactor_nav_cols(n_opts)
				if dl:
					card_sel = maxi(0, card_sel - 1)
				if dr:
					card_sel = mini(n_opts - 1, card_sel + 1)
				if du:
					card_sel = maxi(0, card_sel - n_cols)
				if dd:
					card_sel = mini(n_opts - 1, card_sel + n_cols)
				if b:
					overclock_back()
				elif a:
					choose_overclock_option(card_sel)
			elif not reactor_mode and x_btn:
				reroll_draft()
			elif not reactor_mode and y:
				banish_selected()
			elif dl:
				card_sel = maxi(0, card_sel - 1)
			else:
				if dr:
					card_sel = mini(choices.size() - 1, card_sel + 1)
				# left stick flick also moves selection (edge via prev sign)
				var sx = pad_axis(JOY_AXIS_LEFT_X)
				var sign_now = 1 if sx > 0.6 else (-1 if sx < -0.6 else 0)
				if sign_now != 0 and pad_prev.get("stick_x", 0) == 0:
					card_sel = clampi(card_sel + sign_now, 0, choices.size() - 1)
					pad_active = true
				pad_prev["stick_x"] = sign_now
				if a:
					choose_upgrade(card_sel)



func card_rect(i: int) -> Rect2:
	var n = choices.size()
	if n <= 3:
		return Rect2(70 + i * 285, 168, 260, 286)
	var w = (W - 56.0 - float(n - 1) * 10.0) / float(n) # Reactor menu: up to 6 cards
	return Rect2(28 + i * (w + 10.0), 168, w, 286)


func reactor_nav_cols(n: int) -> int:
	# Reactor choices are cards like the draft (Christopher, Dec 24):
	# 1-4 in one row, 5-6 in a 3-wide grid, 7-8 in a 4-wide grid.
	if n <= 4:
		return maxi(1, n)
	return 3 if n <= 6 else 4


func reactor_card_rect(i: int, n: int) -> Rect2:
	if n <= 3:
		var total_w = float(n) * 260.0 + float(n - 1) * 24.0
		return Rect2((W - total_w) / 2.0 + float(i) * 284.0, 146, 260, 300)
	if n == 4:
		var w4 = (W - 56.0 - 30.0) / 4.0
		return Rect2(28.0 + float(i) * (w4 + 10.0), 146, w4, 300)
	var cols = reactor_nav_cols(n)
	var rows = int(ceil(float(n) / float(cols)))
	var w = (W - 56.0 - float(cols - 1) * 12.0) / float(cols)
	var h = 230.0 if rows <= 2 else (466.0 - float(rows - 1) * 10.0) / float(rows)
	var row = i / cols
	var col = i % cols
	var in_row = mini(cols, n - row * cols)
	var row_w = float(in_row) * w + float(in_row - 1) * 12.0
	return Rect2((W - row_w) / 2.0 + float(col) * (w + 12.0),
		146.0 + float(row) * (h + 10.0), w, h)


func back_rect() -> Rect2:
	return Rect2(28, 102, 140, 32)


func reroll_rect() -> Rect2:
	return Rect2(618, 112, 150, 30)


func banish_rect() -> Rect2:
	return Rect2(778, 112, 150, 30)


# ---------------------------------------------------------------- update
func _process(delta: float) -> void:
	update_perf(delta)
	time += delta
	pad_poll()
	# Ship reticle replaces the OS cursor in gameplay (Christopher
	# Dec 25 QoL: see where you are aiming); menus keep the cursor.
	var want_cursor_hidden = reticle_on and state in ["playing", "boss", "warning"] and not paused
	var want_mode = Input.MOUSE_MODE_HIDDEN if want_cursor_hidden else Input.MOUSE_MODE_VISIBLE
	if Input.mouse_mode != want_mode:
		Input.mouse_mode = want_mode
	special_flash_t = maxf(0.0, special_flash_t - delta)
	ship_bar_t = minf(1.0, ship_bar_t + delta * 2.2)
	if state in ["title", "options", "stages", "ships", "meta", "records", "dead", "win", "intro"]:
		# FREEZE FIX (Dec 26, 2026): menu/debrief screens draw in screen
		# space, but the boss-arena pull-back (view_zoom 0.76) leaked into
		# them — update_camera never runs in "win"/"dead", so the zoom
		# never restored after a boss kill. Worse, draw_sprite's zoom
		# branch restores the WORLD canvas transform (wbase, which
		# includes -cam * zoom), so after the backdrop's first sprite
		# every later debrief draw landed off-screen: only the keyart +
		# veil showed and the game looked frozen on the menu art.
		# Snap back to menu framing on any menu state (covers boss kill
		# -> win, boss death -> dead, pause quit -> title).
		view_zoom = 1.0
		arena_open = 0.0
	if banner_t > 0.0 and not paused and state in ["playing", "boss"]: # not under pause/upgrade
		banner_t -= delta
	if sector_t > 0.0 and not paused and state == "playing": # zone card must not fade under pause/upgrade
		sector_t -= delta
	if state == "intro":
		update_intro(delta)
	if hurt_flash > 0.0:
		hurt_flash = maxf(0.0, hurt_flash - delta * 1.6)
	hitstop_cd = maxf(0.0, hitstop_cd - delta)
	dmg_dir_t = maxf(0.0, dmg_dir_t - delta)
	streak_pop_t = maxf(0.0, streak_pop_t - delta)
	update_low_hull_muffle(delta)
	shake = maxf(0.0, shake - delta * 40.0)
	shake_offset = Vector2(randf_range(-shake, shake), randf_range(-shake, shake)) if shake > 0.0 else Vector2.ZERO
	if not player.is_empty():
		update_graphics_nodes()
	if state in ["playing", "boss", "warning", "upgrade"]:
		update_camera(delta)
	for st in stars:
		st.y = fmod(st.y + st.v * delta, H)
	update_music(delta)
	if state == "upgrade" and not pad_active:
		# Mouse hover drives card_sel (so BANISH hits the hovered card);
		# only on mouse movement so arrow/A-D selection isn't fought.
		var omp = get_global_mouse_position()
		if omp.distance_to(offer_mouse_pos) > 2.0:
			offer_mouse_pos = omp
			if overclock_step > 0:
				for i in overclock_options().size():
					if reactor_card_rect(i, overclock_options().size()).has_point(omp):
						card_sel = i
						break
			else:
				for i in choices.size():
					if card_rect(i).has_point(omp):
						card_sel = i
						break
	if state == "upgrade" and card_sel != prev_card_sel:
		play_sfx(snd_ui_hover, -6.0, 1.0 + float(card_sel) * 0.06)
	prev_card_sel = card_sel
	if state == "meta" and meta_sel != prev_meta_sel:
		play_sfx(snd_ui_hover, -6.0)
	prev_meta_sel = meta_sel
	if state == "title" and title_sel != prev_title_sel:
		play_sfx(snd_ui_hover, -6.0, 1.0 + float(title_sel) * 0.04)
	prev_title_sel = title_sel
	if state == "options" and options_sel != prev_options_sel:
		play_sfx(snd_ui_hover, -6.0, 1.0 + float(options_sel) * 0.03)
	prev_options_sel = options_sel
	if state == "stages" and stage_sel != prev_stage_sel:
		play_sfx(snd_ui_hover, -6.0, 0.92 + float(stage_sel) * 0.035)
		map_sel_t = 0.0
		map_panel_t = 0.0
	prev_stage_sel = stage_sel
	if state == "stages":
		map_sel_t = minf(1.0, map_sel_t + delta * 3.2)
		map_panel_t = minf(1.0, map_panel_t + delta * 4.0)
		if map_cursor_pos.x < -100.0:
			map_cursor_pos = stage_node_pos(stage_sel)
		map_cursor_pos = map_cursor_pos.lerp(stage_node_pos(stage_sel), clampf(delta * 9.0, 0.0, 1.0))
	if state == "ships" and ship_sel != prev_ship_sel:
		play_sfx(snd_ui_hover, -6.0, 0.95 + float(ship_sel) * 0.04)
	prev_ship_sel = ship_sel
	meta_buy_t = maxf(0.0, meta_buy_t - delta)
	meta_buy_guard_t = maxf(0.0, meta_buy_guard_t - delta)
	if meta_salvage_shown < 0.0 or state != "meta":
		meta_salvage_shown = float(salvage)
	elif absf(meta_salvage_shown - float(salvage)) > 0.5:
		meta_salvage_shown = lerpf(meta_salvage_shown, float(salvage), clampf(delta * 7.0, 0.0, 1.0))
	else:
		meta_salvage_shown = float(salvage)
	if state in ["playing", "boss"] and not paused and not player.is_empty() and player.hp > 0.0 and player.hp <= player.max_hp * 0.25:
		# Heartbeat: faster as hull drops (1.15s at 25% -> ~0.7s near death)
		low_hull_t -= delta
		if low_hull_t <= 0.0:
			var hull_frac = clampf(player.hp / player.max_hp, 0.0, 0.25)
			low_hull_t = lerpf(0.7, 1.15, hull_frac / 0.25)
			play_sfx(snd_low_hull, -4.0, lerpf(1.08, 0.92, hull_frac / 0.25))
	if selected_stage == 1 and state in ["playing", "boss"] and not paused:
		hull_groan_t -= delta
		if hull_groan_t <= 0.0:
			hull_groan_t = randf_range(11.0, 19.0)
			if snd_z2.has("hull_groan"):
				play_sfx(snd_z2["hull_groan"], -13.0, randf_range(0.85, 1.05))
	if state in ["playing", "boss"] and snd_mine_beep != null:
		mine_beep_t -= delta
		if mine_beep_t <= 0.0:
			mine_beep_t = 0.55
			for e in enemies:
				if e.type in ["mine", "scrapmine"] and e.entered and e.pos.distance_to(player.pos) < 300.0:
					play_sfx_at(snd_mine_beep, -8.0, 1.0, e.pos)
					break
	if hitstop > 0.0 and (paused or state not in ["playing", "boss", "warning"]):
		hitstop = 0.0 # never freeze menus / pause / death / win
	if hitstop > 0.0:
		hitstop -= delta
		update_fx(delta * 0.15)
		if additive != null:
			additive.position = wbase()
			additive.scale = wzoomv()
			additive.queue_redraw()
		_sync_gpu_fx(additive == null or additive.visible, wbase(), 0.15)
		queue_redraw()
		return
	if not paused:
		match state:
			"playing", "boss":
				run_time += delta
				draft_pause_cd = maxf(0.0, draft_pause_cd - delta)
				reactor_pause_cd = maxf(0.0, reactor_pause_cd - delta)
				reactor_spawn_cd = maxf(0.0, reactor_spawn_cd - delta)
				update_player(delta)
				rebuild_enemy_grid() # fresh grid for weapons (was last frame's)
				update_weapons(delta)
				update_enemies(delta)
				update_bullets(delta)
				update_pickups(delta)
				if state == "playing":
					update_spawning(delta)
					# Fusion Reactors (Christopher, Dec 24: 1-2 more, earlier —
					# 6/run. Dec 26, 2026: gates are now FRACTIONS of the run —
					# barges 13/25/49/73%, mini squadrons 37/61% of boss time
					# OR the same fraction of the kill goal, whichever first.
					# The old absolute kill gates (330/430/500) all tripped
					# inside the final minute once the build snowballed, so
					# three reactor sources spawned ~15s apart at the end.
					# Fraction gates scale with the longer zones and keep the
					# last source at 73%, leaving a reactor-free runway
					# before the boss.)
					var bt = zone_boss_time()
					var kg = float(zone_goal())
					if reactor_spawn_cd <= 0.0 and not carrier_done[0] and (run_time >= bt * 0.13 or kills >= int(kg * 0.13)):
						carrier_done[0] = true
						reactor_spawn_cd = REACTOR_SPAWN_GAP
						spawn_reactor_carrier(55.0, 20.0)
					if reactor_spawn_cd <= 0.0 and not carrier_done[1] and (run_time >= bt * 0.25 or kills >= int(kg * 0.25)):
						carrier_done[1] = true
						reactor_spawn_cd = REACTOR_SPAWN_GAP
						spawn_reactor_carrier(75.0, 20.0)
					if reactor_spawn_cd <= 0.0 and not carrier_done[2] and (run_time >= bt * 0.49 or kills >= int(kg * 0.49)):
						carrier_done[2] = true
						reactor_spawn_cd = REACTOR_SPAWN_GAP
						spawn_reactor_carrier(105.0, 25.0)
					if reactor_spawn_cd <= 0.0 and not carrier_done[3] and (run_time >= bt * 0.73 or kills >= int(kg * 0.73)):
						carrier_done[3] = true
						reactor_spawn_cd = REACTOR_SPAWN_GAP
						spawn_reactor_carrier(140.0, 35.0)
					# REACTOR RUSH: two extra barges interleaved (19% / 55%)
					if reactor_spawn_cd <= 0.0 and contract_active and contract_id == "reactor_rush" and not rush_done[0] and (run_time >= bt * 0.19 or kills >= int(kg * 0.19)):
						rush_done[0] = true
						reactor_spawn_cd = REACTOR_SPAWN_GAP
						spawn_reactor_carrier(65.0, 20.0)
					if reactor_spawn_cd <= 0.0 and contract_active and contract_id == "reactor_rush" and not rush_done[1] and (run_time >= bt * 0.55 or kills >= int(kg * 0.55)):
						rush_done[1] = true
						reactor_spawn_cd = REACTOR_SPAWN_GAP
						spawn_reactor_carrier(125.0, 30.0)
					if reactor_spawn_cd <= 0.0 and not mini_done[0] and (run_time >= bt * 0.37 or kills >= int(kg * 0.37)):
						mini_done[0] = true
						reactor_spawn_cd = REACTOR_SPAWN_GAP
						spawn_miniboss_squadron()
					if reactor_spawn_cd <= 0.0 and not mini_done[1] and (run_time >= bt * 0.61 or kills >= int(kg * 0.61)):
						mini_done[1] = true
						reactor_spawn_cd = REACTOR_SPAWN_GAP
						spawn_miniboss_squadron()
					if run_time >= zone_boss_time():
						pending_boss = true # queued behind any pending offers
				else:
					update_boss(delta)
			"warning":
				warning_t -= delta
				update_boss_entrance(delta)
				update_player(delta)
				update_bullets(delta)
				if warning_t <= 0.0:
					state = "boss"
	if not paused:
		present_pending_offers() # frame end: queued drafts/reactors/boss, one at a time
	# engine trail ribbon points
	if state in ["playing", "boss", "warning"] and not paused:
		var back = player.pos - Vector2.from_angle(player.angle) * 26.0
		trail.append({"pos": back, "life": 0.34, "max": 0.34, "hot": player.dash_time > 0.0})
		if trail.size() > 42:
			trail.remove_at(0) # small array; slice() allocated every frame
	# ion beam loop gain follows weapon/state
	if ion_player != null:
		var want_ion = sfx_on and ion_active() and state in ["playing", "boss"] and not paused
		if want_ion and not ion_player.playing:
			ion_player.play()
		elif not want_ion and ion_player.playing:
			ion_player.stop()
		if ion_player.playing:
			ion_player.volume_db = -24.0 + sfx_vol_db + float(player.ion) * 2.5 + (3.0 if oc("ion") else 0.0)
			ion_player.pitch_scale = (0.88 + float(player.ion) * 0.09) * (1.22 if oc("ion") else 1.0)
	# Draft/pause readability (Christopher Dec 24): gameplay FX freeze
	# behind the cards and the additive glow layer (z 5, above the
	# cards) hides entirely — explosions must never obscure choices.
	if state != "upgrade" and not paused:
		update_fx(delta)
	if additive != null:
		additive.visible = state in ["playing", "boss", "warning"] and not paused
		additive.position = wbase()
		additive.scale = wzoomv()
		if additive.visible:
			additive.queue_redraw()
	_sync_gpu_fx(state in ["playing", "boss", "warning"] and not paused, shake_offset - cam,
		1.0 if state in ["playing", "boss", "warning"] and not paused else 0.0)
	queue_redraw()

func update_player(delta: float) -> void:
	var dir = Vector2.ZERO
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT): dir.x -= 1
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT): dir.x += 1
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP): dir.y -= 1
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN): dir.y += 1
	dir = dir.normalized()
	var stick = pad_stick(JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y)
	if stick != Vector2.ZERO:
		dir = stick
		pad_active = true
	var aim_stick = pad_stick(JOY_AXIS_RIGHT_X, JOY_AXIS_RIGHT_Y)
	if aim_stick != Vector2.ZERO:
		player.angle = aim_stick.angle()
		pad_active = true
	else:
		var mouse = get_global_mouse_position()
		if mouse.distance_to(last_mouse_pos) > 2.0:
			pad_active = false
		last_mouse_pos = mouse
		if not pad_active:
			if absf(view_zoom - 1.0) < 0.0005:
				player.angle = (mouse + cam - player.pos).angle()
			else:
				player.angle = (cam + Vector2(W, H) * 0.5 + (mouse - Vector2(W, H) * 0.5) / view_zoom - player.pos).angle()
	# Dash charges (Ace = 2): one charge recharges per dash_cd_max.
	if int(player.dash_charges) < int(player.dash_max_charges):
		player.dash_recharge_t = float(player.dash_recharge_t) + delta
		if float(player.dash_recharge_t) >= player.dash_cd_max:
			player.dash_recharge_t = 0.0
			player.dash_charges = int(player.dash_charges) + 1
	player.dash_cd = 0.0 if int(player.dash_charges) > 0 else maxf(0.0, player.dash_cd_max - float(player.dash_recharge_t))
	player.repulser_cd = maxf(0.0, float(player.get("repulser_cd", 0.0)) - delta)
	player.repulser_flash = maxf(0.0, float(player.get("repulser_flash", 0.0)) - delta)
	if float(player.get("repulser_active_t", 0.0)) > 0.0:
		player.repulser_active_t = maxf(0.0, float(player.repulser_active_t) - delta)
		update_repulser_bubble(delta)
	player.invuln = maxf(0.0, player.invuln - delta)
	player.cloak_t = maxf(0.0, float(player.get("cloak_t", 0.0)) - delta)
	player.backstab_t = maxf(0.0, float(player.get("backstab_t", 0.0)) - delta)
	player.pyre_overheat_t = maxf(0.0, float(player.get("pyre_overheat_t", 0.0)) - delta)
	player.blood_heat = maxf(0.0, player.blood_heat - delta * 0.12)
	var dashing: bool = Input.is_key_pressed(KEY_SHIFT) or Input.is_key_pressed(KEY_SPACE) or pad_btn(JOY_BUTTON_A) or pad_axis(JOY_AXIS_TRIGGER_RIGHT) > 0.4 or pad_axis(JOY_AXIS_TRIGGER_LEFT) > 0.4
	var dash_edge: bool = dashing and not dash_prev # held through card/title/death picks: no free dash
	dash_prev = dashing
	if dash_edge and int(player.dash_charges) > 0 and dir != Vector2.ZERO:
		var abp = afterburner_params()
		player.dash_time = float(abp.dash_time)
		player.dash_charges = int(player.dash_charges) - 1
		player.dash_cd = player.dash_cd_max
		player.dash_hits = []
		if upgrades.get("phaseassassin", 0) > 0 or upgrades.get("slipstreamsov", 0) > 0:
			player.backstab_t = maxf(float(player.get("backstab_t", 0.0)), 1.2) # next shots crit
		if player.get("ship_id", "") == "wraith":
			player.cloak_t = 1.4
			player.backstab_t = 1.4
			add_floater(player.pos + Vector2(0, -42), "CLOAKED — BACKSTAB READY", Color(0.78, 0.57, 1.0), 15, 0.9)
		player.vel = dir.normalized() * player.speed * 3.4 * float(abp.speed_mult)
		play_sfx(snd_dash, -1.4)
		if int(abp.level) > 0:
			# Afterburner ignition: solar fire burst + first trail node.
			burst(player.pos, Color(1.0, 0.62, 0.25), 16, 260.0)
			burst(player.pos, Color(1.0, 0.85, 0.4), 8, 180.0)
			player.afterburner_trail_t = 0.0
			spawn_solar_trail_node()
		burst(player.pos, Color(0.49, 0.98, 1.0), 10, 150.0)
		rings.append({"pos": player.pos, "r": 12.0, "grow": 260.0, "life": 0.28, "max": 0.28, "color": Color(0.49, 0.98, 1.0)})
	if player.dash_time > 0.0:
		player.dash_time -= delta
		var dash_lvl = effective_level("dash")
		if dash_lvl > 0 or upgrades.get("slipstream", 0) > 0 or upgrades.get("phaseassassin", 0) > 0 or upgrades.get("slipstreamsov", 0) > 0:
			# Dash Capacitor: dashing through ships damages + knocks them back, once per ship per dash.
			var dash_dmg = player.damage * (2.0 + 1.5 * float(maxi(dash_lvl, 1))) * (1.8 if upgrades.get("phaseassassin", 0) > 0 else 1.0) * (2.2 if upgrades.get("slipstreamsov", 0) > 0 else 1.0)
			for e in enemies.duplicate():
				if e.get("dead", false) or not e.get("entered", true) or e in player.dash_hits:
					continue
				if e.pos.distance_to(player.pos) < e.r + 36.0:
					player.dash_hits.append(e)
					var away: Vector2 = (e.pos - player.pos).normalized()
					e["kb"] = (away if away != Vector2.ZERO else Vector2.UP) * 420.0
					burst(e.pos, Color(0.49, 0.98, 1.0), 10, 260.0)
					damage_enemy(e, dash_dmg, true, true)
			if state == "boss" and not boss.is_empty() and not boss in player.dash_hits and boss.pos.distance_to(player.pos) < boss.r + 40.0:
				player.dash_hits.append(boss)
				damage_boss(dash_dmg)
		if effective_level("afterburner") > 0:
			player.afterburner_trail_t = float(player.get("afterburner_trail_t", 0.0)) - delta
			if float(player.afterburner_trail_t) <= 0.0:
				player.afterburner_trail_t = 0.035
				spawn_solar_trail_node()
		afterimages.append({"pos": player.pos, "angle": player.angle, "life": 0.3})
		ghosts.append({"pos": player.pos, "angle": player.angle, "life": 0.28, "max": 0.28})
	else:
		player.vel = player.vel.lerp(dir * player.speed, minf(1.0, delta * 10.0)) # flight control never taken away
	player.pos += player.vel * delta
	var half = corridor_half(player.pos.y) - 24.0
	player.pos.x = clampf(player.pos.x, W / 2 - half, W / 2 + half)
	player.pos.y = clampf(player.pos.y, 60.0, WORLD_H - 60.0)
	if upgrades.get("speed", 0) > 0 and randf() < 0.7:
		add_particle(mk_particle(player.pos + Vector2(randf_range(-8, 8), 12), Vector2(randf_range(-15, 15), 90), Color(0.22, 0.91, 1.0), 0.4))
	player.fire_timer -= delta
	var firing: bool = autofire or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) or pad_stick(JOY_AXIS_RIGHT_X, JOY_AXIS_RIGHT_Y) != Vector2.ZERO
	if player.get("overdrive", 0) > 0:
		if firing:
			player.heat = minf(1.0, player.heat + delta / 2.8) # full heat in ~2.8s held
			if player.heat >= 1.0:
				vent_heat(true) # auto-vent at max, no lockout — keep firing
		elif player.was_firing and player.heat > 0.15:
			vent_heat(false) # release to vent
		elif player.heat > 0.0:
			player.heat = maxf(0.0, player.heat - delta * 1.5)
	player.was_firing = firing
	if has_contract("engineer") and player.hp > 0.0 and player.hp < player.max_hp and run_time - float(player.last_damage_t) >= 5.0:
		player.engineer_t = float(player.engineer_t) + delta
		if float(player.engineer_t) >= 10.0:
			player.engineer_t = 0.0
			player.hp = minf(player.max_hp, player.hp + 1.0)
			add_floater(player.pos + Vector2(0, -40), "ENGINEER +1", GREEN, 12, 0.8)
	else:
		player.engineer_t = 0.0
	if player.get("ship_id", "") == "pyre":
		# Overheated Rounds (Christopher Dec 26, 2026): firing builds
		# gun heat; at full heat the main gun fires overheated rounds
		# that burn enemies hard, until enough time passes for the gun
		# to cool. Stopping fire cools it much faster.
		if bool(player.get("pyre_overheated", false)):
			player.pyre_heat = maxf(0.0, float(player.pyre_heat) - delta * (0.28 if firing else 0.65))
			if float(player.pyre_heat) <= 0.0:
				player.pyre_overheated = false
				add_floater(player.pos + Vector2(0, -46), "GUN COOLED", Color(0.85, 0.9, 1.0), 15, 0.8)
				spawn_smoke(player.pos + Vector2.from_angle(player.angle) * 34.0, 4, 26.0)
		elif firing and int(player.get("ion", 0)) <= 0:
			player.pyre_heat = minf(1.0, float(player.pyre_heat) + delta / 4.0)
			if float(player.pyre_heat) >= 1.0:
				player.pyre_overheated = true
				add_floater(player.pos + Vector2(0, -46), "OVERHEATED", Color(1.0, 0.47, 0.28), 18, 1.0)
				burst(player.pos, Color(1.0, 0.47, 0.28), 28, 300.0)
				play_sfx(snd_nova, -6.0, 1.3)
		else:
			player.pyre_heat = maxf(0.0, float(player.pyre_heat) - delta * 0.45)
	if firing and player.fire_timer <= 0.0:
		var heat_mult = 1.0 + 0.9 * player.heat if player.get("overdrive", 0) > 0 else 1.0
		if upgrades.get("bloodengine", 0) > 0:
			heat_mult *= 1.0 + 0.6 * player.blood_heat
		# Carrier missiles (Christopher Dec 26, 2026): fire rate -33%
		# (interval x1.5) for dual unguided missiles only; Ion unaffected.
		var carrier_missile_mult = 1.5 if str(player.get("ship_id", "")) == "carrier" and int(player.get("ion", 0)) <= 0 else 1.0
		player.fire_timer = carrier_missile_mult / (player.fire_rate * heat_mult)
		if int(player.get("ion", 0)) <= 0:
			fire_volley(player.pos, player.angle) # Ion Cannon replaces main cannons
		if int(player.get("ion", 0)) <= 0 and time - last_shoot_sfx > 0.05:
			last_shoot_sfx = time
			var base = 1180.0 + randf() * 220.0 + float(player.projectiles) * 45.0
			play_sfx_at(snd_shoots[randi() % snd_shoots.size()], -2.0, base / 1250.0 * (1.22 if oc("rapid") or oc("reactor") else 1.0), player.pos)
	if mult_timer > 0.0:
		mult_timer -= delta
		if mult_timer <= 0.0:
			multiplier = 1.0
	if streak_t > 0.0:
		streak_t -= delta
		if streak_t <= 0.0:
			streak = 0
	if pickup_combo_t > 0.0:
		pickup_combo_t -= delta
		if pickup_combo_t <= 0.0:
			pickup_combo = 0

func ship_gun_pellets(gun: String, shot_no: int) -> Array:
	# [dmg factor vs base bolt, speed, radius mult, lateral offset,
	# spread rad, bonus pierce] — totals normalized to ~1.0/volley
	# (slow guns 2.0 every 2nd volley) before ship multipliers.
	match gun:
		"lancer": # Energy Bolts: discrete default-cadence shots, longer + pierce; not a beam or physical javelin (Christopher Dec 26, 2026)
			return [{"dmg": 1.0, "speed": 720.0, "r_mult": 0.9, "pierce": 2, "life": 1.4}]
		"bastion": # Dawnlight Bolts: attacks infused with light (Christopher Dec 26, 2026)
			return [{"dmg": 0.34, "speed": 780.0, "r_mult": 1.15, "off": -12.0, "spread": -0.09},
				{"dmg": 0.34, "speed": 780.0, "r_mult": 1.15},
				{"dmg": 0.34, "speed": 780.0, "r_mult": 1.15, "off": 12.0, "spread": 0.09}]
		"wraith": # Void Needles: twin parallel, fast and thin; kills delete
			# the ship instead of exploding it. Mild +10% volley damage
			# (Christopher Dec 26, 2026): 0.55 + 0.55 vs the old 0.5 + 0.5.
			return [{"dmg": 0.55, "speed": 920.0, "r_mult": 0.75, "off": -7.0},
				{"dmg": 0.55, "speed": 920.0, "r_mult": 0.75, "off": 7.0}]
		"carrier": # Dual Unguided Missiles: fighter-jet style, one
			# missile drops from each wing and burns straight ahead,
			# accelerating, smoke trail, light splash on impact
			# (Christopher Dec 26, 2026). Unguided: no homing, ever.
			# Slower, stronger (Dec 26, 2026): interval x1.5 (rate -33%),
			# per-missile damage 0.62 -> 1.02 (+65%), net DPS ~+10%.
			# Missile size reduced ~45% (Christopher Dec 26, 2026):
			# draw 72px -> ~40px, hitbox r_mult 1.0 -> 0.6.
			return [{"dmg": 1.02, "speed": 430.0, "r_mult": 0.6, "off": -30.0},
				{"dmg": 1.02, "speed": 430.0, "r_mult": 0.6, "off": 30.0}]
		"pyre": # Flaming regular shot (Christopher Dec 26, 2026):
			# same shape/speed/size as the regular cannon bolt, but on
			# fire. Cooled rounds -5% DPS (0.95) because overheated
			# rounds spike back to full damage plus the hard burn.
			return [{"dmg": 0.95, "speed": 720.0, "r_mult": 1.0}]
		"scavenger_ship": # .45 ballistic rounds: old outdated tech;
			# stubby copper-jacket/lead-tip bullets, sized to the ship
			# with only a subtle tracer (Christopher Dec 26, 2026).
			return [{"dmg": 0.55, "speed": 880.0, "r_mult": 0.85, "off": -10.0, "spread": -0.03},
				{"dmg": 0.55, "speed": 880.0, "r_mult": 0.85, "off": 10.0, "spread": 0.03}]
		"glasswing": # Prism Repeater (Christopher Dec 26, 2026): NOT a
			# solid beam — discrete white beam-segment pulses at normal
			# weapon cadence, gaps between pulses; on hit, beams out
			# prism-tower style to nearby ships at once, less damage.
			return [{"dmg": 1.0, "speed": 780.0, "r_mult": 0.9, "life": 1.45}]
		_: # Ember Runner: original cannon (Christopher Dec 26, 2026)
			return [{"dmg": 1.0, "speed": 720.0}]


func apply_lancer_slow_enemy(e: Dictionary) -> void:
	# Lancer Energy Bolts disrupt engines on hit (Christopher Dec 26, 2026):
	# normal ships move 35% slower for 1.2s; tough ships resist at
	# 20% slower for 0.8s. Refreshes, never stacks.
	var tough = e.get("elite", false) or e.get("mini", false) or e.get("reactor", false)
	e["lancer_slow_t"] = maxf(float(e.get("lancer_slow_t", 0.0)), 0.8 if tough else 1.2)
	e["lancer_slow_factor"] = 0.8 if tough else 0.65
	burst(e.pos, Color(0.55, 0.88, 1.0), 7, 230.0)


func apply_lancer_slow_boss() -> void:
	# Bosses resist: actions/movement 12% slower for 0.7s, refresh only.
	if boss.is_empty():
		return
	boss["lancer_slow_t"] = maxf(float(boss.get("lancer_slow_t", 0.0)), 0.7)


func prism_tower_beams(origin: Vector2, base_dmg: float, exclude: Array) -> void:
	# Prism tower (Christopher Dec 26, 2026, reference image): the shot
	# does NOT chain ship-to-ship. When it hits, the struck ship beams
	# out SIMULTANEOUSLY to up to 3 nearby ships (40% damage, straight
	# white beams), and each of those beams on to a weaker second tier
	# (20% damage, max 3 total, thinner beams).
	rebuild_enemy_grid() # instant beam can fire before this frame's rebuild
	var hit_set: Array = []
	for x in exclude:
		hit_set.append(x)
	var cands: Array = []
	for other in enemies_near(origin, 344.0):
		if other.get("dead", false) or other in hit_set or not other.get("entered", true) or float(other.get("grace", 0.0)) > 0.0:
			continue
		if other.pos.distance_to(origin) <= 300.0:
			cands.append(other)
	cands.sort_custom(func(a, b): return a.pos.distance_squared_to(origin) < b.pos.distance_squared_to(origin))
	var primary: Array = cands.slice(0, 3)
	if primary.is_empty():
		return
	for target in primary:
		hit_set.append(target)
		beams.append({"from": origin, "to": target.pos, "life": 0.10, "max": 0.10, "color": Color.WHITE, "prism": true, "prism_tier": 1})
		damage_enemy(target, base_dmg * 0.40, true, true)
		burst(target.pos, Color.WHITE, 7, 200.0)
	burst(origin, Color.WHITE, 12, 240.0)
	play_sfx_at(snd_ricochet, -8.0, randf_range(1.35, 1.6), origin)
	# Second tier: weaker beams out of the first-tier ships.
	var budget = 3
	for src in primary:
		if budget <= 0:
			break
		if src.get("dead", false):
			continue
		var c2: Array = []
		for other in enemies_near(src.pos, 284.0):
			if other.get("dead", false) or other in hit_set or not other.get("entered", true) or float(other.get("grace", 0.0)) > 0.0:
				continue
			if other.pos.distance_to(src.pos) <= 240.0:
				c2.append(other)
		var src_pos: Vector2 = src.pos
		c2.sort_custom(func(a, b): return a.pos.distance_squared_to(src_pos) < b.pos.distance_squared_to(src_pos))
		var taken = 0
		for target2 in c2:
			if taken >= 2 or budget <= 0:
				break
			hit_set.append(target2)
			beams.append({"from": src_pos, "to": target2.pos, "life": 0.08, "max": 0.08, "color": Color.WHITE, "prism": true, "prism_tier": 2})
			damage_enemy(target2, base_dmg * 0.20, true, true)
			burst(target2.pos, Color.WHITE, 5, 170.0)
			taken += 1
			budget -= 1


func fire_volley(from: Vector2, angle: float) -> void:
	if has_contract("gunner"):
		# Slight bend toward the nearest enemy inside a narrow cone.
		var best_e = null
		var best_d = 560.0
		for e in enemies:
			if e.get("dead", false) or not e.get("entered", true):
				continue
			var d: float = from.distance_to(e.pos)
			if d < best_d and absf(angle_difference(angle, (e.pos - from).angle())) < 0.14:
				best_d = d
				best_e = e
		if best_e != null:
			angle += angle_difference(angle, (best_e.pos - from).angle()) * 0.45
	var n: int = player.projectiles
	var slug_volley = false
	if player.get("overdrive", 0) > 0:
		player.heat_shots += 1
		slug_volley = player.heat_shots % 10 == 0 # every 10th volley
	var backstab = float(player.get("backstab_t", 0.0)) > 0.0 and not slug_volley
	if backstab: # slug volley must not eat the Wraith backstab
		player.backstab_t = 0.0
		player.cloak_t = 0.0
	player["gun_shots"] = int(player.get("gun_shots", 0)) + 1
	var shot_no: int = int(player.gun_shots)
	for i in n:
		var spread = 0.0
		if n > 1:
			spread = lerpf(-0.14, 0.14, float(i) / float(n - 1)) * (1.0 + n * 0.25)
		var a = angle + spread
		if slug_volley and i == n / 2:
			# Overcharged slug: massive, pierces the line, scales with heat
			bullets.append({
				"pos": from + Vector2.from_angle(a) * 22.0,
				"vel": Vector2.from_angle(a) * 980.0,
				"r": player.bullet_r * 2.6 + 4.0,
				"dmg": player.damage * float(player.get("ship_cannon_mult", 1.0)) * (6.0 + 6.0 * player.heat),
				"pierce": 12, "ricochet": 0, "life": 1.4, "hit": [],
				"cannon": true, "slug": true,
			})
		elif str(player.get("ship_id", "standard07")) == "standard07":
			# Ember Runner keeps the original cannon exactly
			# (Christopher Dec 26, 2026): centered bolt, no gun sprite.
			bullets.append({
				"pos": from + Vector2.from_angle(a) * 18.0,
				"vel": Vector2.from_angle(a) * 720.0,
				"r": player.bullet_r, "dmg": player.damage * float(player.get("ship_cannon_mult", 1.0)) * (2.2 if backstab else 1.0), "pierce": player.pierce,
				"ricochet": player.ricochet, "life": 1.4, "hit": [], "cannon": true, "force_crit": backstab,
			})
		else:
			# Unique default fire per ship (Christopher Dec 25, 2026):
			# each merc's main gun has its own pattern/projectile,
			# normalized to ~base cannon DPS. Ion replaces all.
			var gun = str(player.get("ship_id", "standard07"))
			var pyre_hot = gun == "pyre" and bool(player.get("pyre_overheated", false))
			var pellets = ship_gun_pellets(gun, shot_no)
			var copy_mult = 1.0 if n == 1 else (1.0 + 0.55 * float(n - 1)) / float(n)
			var perp = Vector2.from_angle(a).orthogonal()
			for pel in pellets:
				var pa = a + float(pel.get("spread", 0.0))
				if gun == "scavenger_ship":
					pa += randf_range(-0.03, 0.03) # ballistic spread
				var launch_fwd = 2.0 if gun == "carrier" else 18.0 # missiles drop from the wings
				bullets.append({
					"pos": from + Vector2.from_angle(a) * launch_fwd + perp * float(pel.get("off", 0.0)),
					"vel": Vector2.from_angle(pa) * float(pel.get("speed", 720.0)),
					"r": player.bullet_r * float(pel.get("r_mult", 1.0)) * (1.25 if pyre_hot else 1.0),
					"dmg": player.damage * float(player.get("ship_cannon_mult", 1.0)) * float(pel.get("dmg", 1.0)) * copy_mult * (2.2 if backstab else 1.0) * ((1.0 / 0.95) if pyre_hot else 1.0),
					"pierce": 0 if gun == "carrier" else player.pierce + int(pel.get("pierce", 0)),
					"ricochet": 0 if gun == "carrier" else player.ricochet, "life": 1.7 if gun == "carrier" else float(pel.get("life", 1.4)), "hit": [], "cannon": true, "force_crit": backstab,
					"gun": gun, "missile": gun == "carrier", "accel": 1100.0 if gun == "carrier" else 0.0, "max_speed": 800.0 if gun == "carrier" else 0.0, "splash_r": 52.0 if gun == "carrier" else 0.0, "splash_frac": 0.30 if gun == "carrier" else 0.0, "lancer_slow": gun == "lancer", "void_delete": gun == "wraith", "prism": gun == "glasswing", "burn": gun == "pyre", "burn_mult": (0.85 if pyre_hot else 0.1), "burn_time": (2.2 if pyre_hot else 1.2), "overheated": pyre_hot, "light": gun == "bastion",
				})
	var nose = from + Vector2.from_angle(angle) * 38.0
	var ballistic = str(player.get("ship_id", "")) == "scavenger_ship" and int(player.get("ion", 0)) <= 0
	var dawnlight = str(player.get("ship_id", "")) == "bastion" and int(player.get("ion", 0)) <= 0
	var twin_missiles = str(player.get("ship_id", "")) == "carrier" and int(player.get("ion", 0)) <= 0 and not slug_volley
	var pyre_gun = str(player.get("ship_id", "")) == "pyre" and int(player.get("ion", 0)) <= 0 and not slug_volley
	var pyre_hot_flash = pyre_gun and bool(player.get("pyre_overheated", false))
	var flash_col = Color(1.0, 0.62, 0.25) if slug_volley else (Color(1.0, 0.72, 0.3) if ballistic else (Color(1.0, 0.85, 0.45) if dawnlight else (Color(1.0, 0.62, 0.25) if twin_missiles else (Color(1.0, 0.42, 0.16) if pyre_hot_flash else (Color(1.0, 0.62, 0.25) if pyre_gun else (Color(0.85, 0.7, 1.0) if player.get("tempest", 0) > 0 else Color.WHITE if str(player.get("ship_id", "")) == "glasswing" and int(player.get("ion", 0)) <= 0 else Color(0.68, 0.97, 1.0)))))))
	if twin_missiles:
		# Fighter-jet launch: a smoke puff + exhaust flash under each
		# wing as the unguided missiles drop and ignite.
		var fwd = Vector2.from_angle(angle)
		for side in [-1.0, 1.0]:
			var rail = from + fwd * 2.0 + fwd.orthogonal() * side * 30.0
			flashes.append({"pos": rail - fwd * 10.0, "r": 9.0 + 1.5 * float(n), "life": 0.08, "max": 0.08, "color": flash_col})
			burst(rail - fwd * 16.0, flash_col, 4, 130.0)
			spawn_smoke(rail - fwd * 18.0, 3, 16.0)
	else:
		flashes.append({"pos": nose, "r": (34.0 if slug_volley else (28.0 if ballistic else 20.0)) + 3.0 * float(n), "life": 0.07, "max": 0.07, "color": flash_col})
		burst(nose, flash_col, 10 if slug_volley else (7 if ballistic else 3), 220.0 if slug_volley else (190.0 if ballistic else 120.0))
		starbursts.append({"pos": nose, "r": 6.0, "grow": 340.0 if slug_volley else (300.0 if ballistic else 230.0), "life": 0.09, "max": 0.09, "color": flash_col})
	if ballistic: # physical rounds eject brass; energy guns do not
		spawn_casing(from + Vector2.from_angle(angle) * 10.0, angle)
		spawn_casing(from + Vector2.from_angle(angle) * 10.0, angle)
	if quality == 0 and randf() < (0.65 if ballistic else 0.35):
		spawn_smoke(nose, 1, 8.0)
	if slug_volley:
		shake = maxf(shake, 3.5 if shake_on else 0.0)
		play_sfx(snd_nova, -5.0, 1.25)


func vent_heat(auto: bool) -> void:
	# Overdrive vent: heat becomes a shockwave. Bigger heat = bigger vent.
	var heat: float = player.heat
	if heat <= 0.0:
		return
	player.heat = 0.0
	var radius = 90.0 + 230.0 * heat
	var dmg = player.damage * (2.0 + 9.0 * heat)
	rings.append({"pos": player.pos, "r": 18.0, "grow": radius / 0.32, "life": 0.4, "max": 0.4, "color": Color(1.0, 0.62, 0.25)})
	rings.append({"pos": player.pos, "r": 10.0, "grow": radius / 0.45, "life": 0.5, "max": 0.5, "color": Color(1.0, 0.82, 0.4)})
	flashes.append({"pos": player.pos, "r": radius * 0.45, "life": 0.14, "max": 0.14, "color": Color(1.0, 0.7, 0.3)})
	burst(player.pos, Color(1.0, 0.62, 0.25), int(18.0 + 40.0 * heat), 340.0)
	burst(player.pos, Color(1.0, 0.9, 0.6), int(8.0 + 20.0 * heat), 240.0)
	spawn_smoke(player.pos, 5, 40.0)
	spawn_embers(player.pos, 14, Color(1.0, 0.72, 0.3))
	for e in enemies.duplicate(): # vent, snapshot vs kill-erase
		var d: float = e.pos.distance_to(player.pos)
		if d < radius + e.r:
			var dir: Vector2 = (e.pos - player.pos).normalized()
			if dir == Vector2.ZERO:
				dir = Vector2.UP
			e["kb"] = dir * (200.0 + 460.0 * heat) * (1.0 - 0.5 * d / radius)
			damage_enemy(e, dmg, false, true)
	ebullets = ebullets.filter(func(b): return b.pos.distance_to(player.pos) > radius * 0.85)
	if not boss.is_empty() and state == "boss" and boss.pos.distance_to(player.pos) < radius + boss.r:
		damage_boss(dmg)
	add_floater(player.pos + Vector2(0, -40), "VENT!", Color(1.0, 0.72, 0.3), 18, 0.9)
	shake = maxf(shake, (2.0 + 5.0 * heat) if shake_on else 0.0)
	rumble(0.3, 0.6, 0.25)
	play_sfx(snd_nova, -3.5, 0.85 if auto else 1.0)


func update_triples(delta: float) -> void:
	# Ascension Nova (tier II+): periodic gold nova + chain arcs (III+).
	if int(player.get("asc_nova", 0)) > 0:
		player.asc_nova_t = float(player.get("asc_nova_t", 0.0)) - delta
		if player.asc_nova_t <= 0.0:
			var nova_lvl: int = player.asc_nova
			player.asc_nova_t = maxf(1.6, 3.4 - float(nova_lvl) * 0.35)
			var nr = 190.0 + float(nova_lvl) * 45.0
			rings.append({"pos": player.pos, "r": 24.0, "grow": nr / 0.35, "life": 0.45, "max": 0.45, "color": GOLD})
			flashes.append({"pos": player.pos, "r": 120.0 + float(nova_lvl) * 25.0, "life": 0.16, "max": 0.16, "color": Color(1.0, 0.85, 0.45)})
			burst(player.pos, GOLD, 30 + nova_lvl * 10, 380.0)
			starbursts.append({"pos": player.pos, "r": 16.0, "grow": 520.0, "life": 0.3, "max": 0.3, "color": GOLD})
			rings.append({"pos": player.pos, "r": 10.0, "grow": nr / 0.55, "life": 0.6, "max": 0.6, "color": Color(1.0, 0.95, 0.8)})
			spawn_embers(player.pos, 16, Color(1.0, 0.82, 0.4))
			for e in enemies_near(player.pos, nr + 44.0).duplicate():
				if e.get("dead", false) or not e.get("entered", true) or float(e.get("grace", 0.0)) > 0.0:
					continue
				if e.pos.distance_to(player.pos) < nr + e.r:
					damage_enemy(e, player.damage * (2.5 + float(nova_lvl) * 1.5), true, true)
					if nova_lvl >= 3:
						add_arc(player.pos, e.pos, Color(1.0, 0.85, 0.45), 4.0)
			if state == "boss" and not boss.is_empty() and boss.pos.distance_to(player.pos) < nr + boss.r:
				damage_boss(player.damage * (2.5 + float(nova_lvl) * 1.5))
			play_sfx(snd_nova, -5.0, 0.9)
	# Triple Ascension active effects: ZEUS strikes, HORIZON pulses.
	if upgrades.get("zeus", 0) > 0:
		player.triple_t -= delta
		if player.triple_t <= 0.0:
			player.triple_t = 0.65
			fusion_mark("zeus")
			var targets: Array = []
			for e in enemies:
				if e.get("entered", true) and not e.get("dead", false) and e.pos.distance_to(player.pos) < 640.0:
					targets.append(e)
			targets.shuffle()
			for e in targets.slice(0, 6):
				add_arc(e.pos + Vector2(randf_range(-30, 30), -420.0), e.pos, Color(0.85, 0.9, 1.0), 6.5)
				burst(e.pos, Color(0.85, 0.72, 1.0), 14, 300.0)
				flashes.append({"pos": e.pos, "r": 64.0, "life": 0.14, "max": 0.14, "color": Color(0.8, 0.85, 1.0)})
				rings.append({"pos": e.pos, "r": 8.0, "grow": 460.0, "life": 0.3, "max": 0.3, "color": Color(0.85, 0.9, 1.0)})
				spawn_debris(e.pos, Color(0.85, 0.9, 1.0), 3, 280.0)
				damage_enemy(e, player.damage * 7.0, true, true)
			if state == "boss" and not boss.is_empty() and boss.pos.distance_to(player.pos) < 640.0:
				add_arc(boss.pos + Vector2(0, -420), boss.pos, Color(0.85, 0.9, 1.0), 7.5)
				damage_boss(player.damage * 7.0)
			if targets.size() > 0:
				play_sfx_at(snd_zaps[randi() % snd_zaps.size()], -4.0, randf_range(0.75, 0.9), player.pos)
	if upgrades.get("horizon", 0) > 0:
		player.triple_t -= delta
		if player.triple_t <= 0.0:
			player.triple_t = 2.0
			fusion_mark("horizon")
			var center = player.pos + Vector2.from_angle(player.angle) * 270.0
			vortices.append({"pos": center, "r": 300.0, "life": 0.9, "max": 0.9})
			rings.append({"pos": center, "r": 300.0, "grow": -280.0, "life": 0.9, "max": 0.9, "color": Color(0.62, 0.35, 1.0)})
			flashes.append({"pos": center, "r": 150.0, "life": 0.2, "max": 0.2, "color": Color(0.62, 0.35, 1.0)})
			burst(center, Color(0.78, 0.57, 1.0), 40, 380.0)
			for e in enemies.duplicate():
				if e.pos.distance_to(center) < 320.0 + e.r:
					e.pos = e.pos.lerp(center, 0.42)
					damage_enemy(e, player.damage * 10.0, false, true)
			if state == "boss" and not boss.is_empty() and boss.pos.distance_to(center) < 320.0 + boss.r:
				damage_boss(player.damage * 10.0)
			play_sfx(snd_nova, -3.0, 0.7)
			shake = maxf(shake, 5.0 if shake_on else 0.0)
	if upgrades.get("skyfall", 0) > 0:
		player.skyfall_t -= delta
		if player.skyfall_t <= 0.0:
			player.skyfall_t = 2.4
			fusion_mark("skyfall")
			spawn_hull_bugs(6, true) # HULLBREAKER barrage: bugs infest the screen
			add_floater(player.pos + Vector2(0, -52), "HULLBREAKER", GOLD, 18, 1.0)
	if upgrades.get("abszero", 0) > 0:
		player.abszero_t -= delta
		if player.abszero_t <= 0.0:
			player.abszero_t = 3.0
			fusion_mark("abszero")
			var fr = 310.0
			rings.append({"pos": player.pos, "r": 24.0, "grow": fr / 0.4, "life": 0.5, "max": 0.5, "color": Color(0.68, 0.97, 1.0)})
			flashes.append({"pos": player.pos, "r": 130.0, "life": 0.16, "max": 0.16, "color": Color(0.68, 0.97, 1.0)})
			burst(player.pos, Color(0.85, 0.97, 1.0), 36, 320.0)
			spawn_debris(player.pos, Color(0.68, 0.97, 1.0), 12, 300.0)
			starbursts.append({"pos": player.pos, "r": 14.0, "grow": 460.0, "life": 0.28, "max": 0.28, "color": Color(0.68, 0.97, 1.0)})
			for e in enemies_near(player.pos, fr + 44.0).duplicate():
				if e.get("dead", false) or not e.get("entered", true) or float(e.get("grace", 0.0)) > 0.0:
					continue
				if e.pos.distance_to(player.pos) < fr + e.r:
					e["tesla_slow_t"] = 1.8
					e["tesla_slow_factor"] = 0.35
					damage_enemy(e, player.damage * 3.0, true, true)
			play_sfx(snd_gravity, -4.0, 1.25)


# ---------------------------------------------------------------- fusions
# Dec 25, 2026 (Christopher): generic Fuse is SEPARATE from Ascension.
# ANY two fused powers interact: periodic delivery pulse + every few
# hits your damage carries the second effect (freeze, arcs, bugs,
# explosions, healing...). Authored Ascensions/Triples are prestige
# forms on top, each with its own visible combined mechanic below.
func fusion_mark(id: String) -> void:
	if not player.has("fusion_fired"):
		player["fusion_fired"] = {}
	player.fusion_fired[id] = int(player.fusion_fired.get(id, 0)) + 1


func fusion_ready(id: String, interval: float, delta: float) -> bool:
	if not player.has("fusion_t"):
		player["fusion_t"] = {}
	var t = float(player.fusion_t.get(id, 0.4)) - delta
	if t <= 0.0:
		player.fusion_t[id] = interval
		return true
	player.fusion_t[id] = t
	return false


func pair_fused(a: String, b: String) -> bool:
	for f in fusions:
		if a in f.comps and b in f.comps:
			return true
	for ev in EVOLUTIONS:
		if upgrades.get(ev[0], 0) > 0 and a in [ev[2], ev[3]] and b in [ev[2], ev[3]]:
			return true
	for tr in TRIPLE_ASCENSIONS:
		if upgrades.get(tr[0], 0) > 0 and a in [tr[2], tr[3], tr[4]] and b in [tr[2], tr[3], tr[4]]:
			return true
	return false


func subset_lock_warning(pair_id: String) -> String:
	var comps = ascension_components(pair_id)
	var out = ""
	for tr in TRIPLE_ASCENSIONS:
		if upgrades.get(tr[0], 0) > 0:
			continue
		var tcomps = [tr[2], tr[3], tr[4]]
		if comps[0] in tcomps and comps[1] in tcomps:
			var third = ""
			for cid in tcomps:
				if cid not in comps:
					third = cid
			out += " ⚠ Ascending this pair locks " + tr[1] + " (needs " + power_name(third) + " LV3 too)."
	return out


func trait_word(id: String) -> String:
	var words = {"ion": "beam hits", "railgun": "orb blasts", "seeker": "homing missiles",
		"tesla": "electric bubble shocks", "chain": "lightning arcs", "flak": "bomblet blasts",
		"saw": "saw cuts", "singmines": "gravity mines", "hullborer": "drone bugs",
		"blackhole": "gravity pull", "subzero": "freeze in place", "acidbomb": "acid aerosol clouds", "rapid": "rapid volleys",
		"split": "split shots", "afterburner": "solar fire trail", "drone": "drone shots",
		"reactor": "reactor bursts", "crit": "crit bursts", "scavenger": "healing",
		"detonator": "kill explosions", "magnet": "pickup pull", "dash": "dash shockwaves",
		"repulser": "reflect bubble"}
	return str(words.get(id, power_name(id)))


func synergy_desc(comps: Array) -> String:
	var parts: Array = []
	for cid in comps:
		parts.append(trait_word(cid))
	var mods = {"rapid": "extra rapid shots", "split": "extra split shots",
		"afterburner": "fusion hits ignite ships and lay solar fire", "drone": "drones join the volley",
		"reactor": "blasts hit harder", "crit": "fusion shots always crit",
		"scavenger": "fusion hits heal you", "detonator": "fusion hits explode",
		"magnet": "pickups and ships get pulled in", "dash": "dash recharges with a shockwave",
		"repulser": "a reflect bubble shoves ships back and reflects enemy fire"}
	var extra: Array = []
	for cid in comps:
		if mods.has(cid):
			extra.append(mods[cid])
	var tail = " interact: hits carry both effects, plus a combined pulse."
	if not extra.is_empty():
		tail += " Accessory side: " + ", ".join(PackedStringArray(extra)) + "."
	return " + ".join(PackedStringArray(parts)) + tail


func fusion_targets(n: int, max_range: float = 680.0) -> Array:
	var foes: Array = []
	for e in enemies:
		if e.get("dead", false) or not e.get("entered", true) or float(e.get("grace", 0.0)) > 0.0:
			continue
		if e.pos.distance_to(player.pos) < max_range:
			foes.append(e)
	foes.sort_custom(func(a, b): return a.pos.distance_squared_to(player.pos) < b.pos.distance_squared_to(player.pos))
	return foes.slice(0, n)


func fusion_fx(pos: Vector2, color: Color, radius: float) -> void:
	rings.append({"pos": pos, "r": 14.0, "grow": radius / 0.35, "life": 0.4, "max": 0.4, "color": color})
	flashes.append({"pos": pos, "r": radius * 0.45, "life": 0.14, "max": 0.14, "color": color})
	burst(pos, color, 18, 300.0)


func fusion_pulse(id: String, radius: float, dmg_mult: float, color: Color, slow: float = 0.0, knock: float = 0.0, pull: float = 0.0, heal: float = 0.0, center: Vector2 = Vector2.INF) -> int:
	fusion_mark(id)
	var c = player.pos if center == Vector2.INF else center
	fusion_fx(c, color, radius)
	var hits = 0
	for e in enemies.duplicate():
		if e.get("dead", false) or not e.get("entered", true) or float(e.get("grace", 0.0)) > 0.0:
			continue
		var d: float = e.pos.distance_to(c)
		if d > radius + e.r:
			continue
		hits += 1
		if slow > 0.0:
			e["tesla_slow_t"] = 1.6
			e["tesla_slow_factor"] = slow
		if knock != 0.0:
			var dir: Vector2 = (e.pos - c).normalized()
			e["kb"] = (dir if dir != Vector2.ZERO else Vector2.UP) * knock
		if pull > 0.0 and d > 30.0:
			e.pos = e.pos.lerp(c, pull)
		if dmg_mult > 0.0:
			damage_enemy(e, player.damage * dmg_mult, true, true, 0, c)
	if heal > 0.0 and hits > 0:
		heal_player(heal * float(hits), false)
	if state == "boss" and not boss.is_empty() and boss.pos.distance_to(c) < radius + boss.r and dmg_mult > 0.0:
		damage_boss(player.damage * dmg_mult, c, false, false, 1.0, c)
	return hits


func fusion_arcs(id: String, n: int, dmg_mult: float, color: Color) -> int:
	fusion_mark(id)
	var hits = 0
	for e in fusion_targets(n):
		add_arc(player.pos, e.pos, color, 4.5)
		burst(e.pos, color, 8, 220.0)
		damage_enemy(e, player.damage * dmg_mult, true, true, 0, player.pos)
		hits += 1
	return hits


func fusion_ring_bullets(id: String, n: int, dmg_mult: float, ricochet_n: int = 0, force_crit: bool = false) -> void:
	fusion_mark(id)
	for i in n:
		var a = TAU * float(i) / float(n) + time * 0.7
		bullets.append({"pos": player.pos + Vector2.from_angle(a) * 24.0,
			"vel": Vector2.from_angle(a) * 680.0, "r": player.bullet_r + 1.0,
			"dmg": player.damage * dmg_mult, "pierce": 0, "ricochet": ricochet_n,
			"life": 1.1, "hit": [], "cannon": true, "force_crit": force_crit})
	fusion_fx(player.pos, GOLD, 90.0)


func fusion_seekers(id: String, n: int, dmg_mult: float) -> void:
	fusion_mark(id)
	var targets = fusion_targets(n, 900.0)
	for i in n:
		bullets.append({"pos": player.pos, "vel": Vector2.from_angle(player.angle + randf_range(-0.7, 0.7)) * 300.0,
			"r": 7.0, "dmg": player.damage * dmg_mult, "pierce": 0, "ricochet": 0,
			"life": 3.5, "hit": [], "seeker": true, "delay": float(i) * 0.07,
			"target": targets[i % targets.size()] if not targets.is_empty() else null,
			"wait_t": 0.0, "flyoff": false, "splash_r": 80.0, "splash_frac": 0.65})


func fusion_cluster(id: String, radius: float, dmg_mult: float, color: Color) -> void:
	fusion_mark(id)
	var targets = fusion_targets(1, 760.0)
	var c = targets[0].pos if not targets.is_empty() else player.pos + Vector2.from_angle(player.angle) * 300.0
	fusion_fx(c, color, radius)
	for e in enemies.duplicate():
		if not e.get("dead", false) and e.get("entered", true) and e.pos.distance_to(c) < radius + e.r:
			damage_enemy(e, player.damage * dmg_mult, true, true, 0, c)
	for i in 4:
		var off = Vector2.from_angle(TAU * float(i) / 4.0 + time) * 95.0
		pending_blasts.append({"pos": c + off, "t": 0.16 + float(i) * 0.08, "radius": 62.0, "dmg": player.damage * dmg_mult * 0.5})


func fusion_bug_arcs(id: String) -> int:
	# Chain + Hullborer: latched bugs are lightning nodes.
	fusion_mark(id)
	var hosts: Array = []
	for b in hull_bugs:
		if str(b.state) == "latch" and b.get("target", null) != null and not b.target.get("dead", false):
			if b.target not in hosts:
				hosts.append(b.target)
	if hosts.is_empty():
		spawn_hull_bugs(3, true)
		# arcs from player to nearest so the combo reads immediately
		for e in fusion_targets(2):
			add_arc(player.pos, e.pos, Color(0.49, 0.98, 1.0), 4.0)
			damage_enemy(e, player.damage * 1.4, true, true, 0, player.pos)
		return hosts.size()
	var arcs_made = 0
	for host in hosts:
		var best = null
		var bd = 300.0
		for e in enemies:
			if e == host or e.get("dead", false) or not e.get("entered", true):
				continue
			var d: float = e.pos.distance_to(host.pos)
			if d < bd:
				bd = d
				best = e
		if best != null:
			add_arc(host.pos, best.pos, Color(0.49, 0.98, 1.0), 5.0)
			burst(best.pos, Color(0.85, 0.72, 1.0), 8, 220.0)
			damage_enemy(best, player.damage * 1.8, true, true, 0, host.pos)
			arcs_made += 1
	if hosts.size() > 1:
		for i in hosts.size() - 1:
			add_arc(hosts[i].pos, hosts[i + 1].pos, Color(0.85, 0.72, 1.0), 3.5)
	return arcs_made


func fusion_pull_pickups() -> void:
	for p in pickups:
		p.vel = (player.pos - p.pos).normalized() * 420.0


func fusion_drone_volley(id: String, arc_mode: bool) -> void:
	fusion_mark(id)
	var n = maxi(1, int(player.drones))
	for i in n:
		var dp = drone_pos(i)
		var target = nearest_enemy(dp)
		if target == null:
			continue
		if arc_mode:
			add_arc(dp, target.pos, Color(0.85, 0.72, 1.0), 4.0)
			damage_enemy(target, player.damage * 1.5, true, true, 0, dp)
		else:
			for off in [-0.16, 0.0, 0.16]:
				var a: float = (target.pos - dp).angle() + off
				bullets.append({"pos": dp, "vel": Vector2.from_angle(a) * 700.0, "r": 3.8,
					"dmg": player.damage * 0.9, "pierce": 0, "ricochet": player.ricochet,
					"life": 1.1, "hit": []})


func apply_trait(id: String, comps: Array, target, center: Vector2) -> void:
	# One power's effect, delivered by a generic fusion at a target.
	var pos = center
	if target != null and typeof(target) == TYPE_DICTIONARY:
		pos = target.pos
	match id:
		"ion":
			add_arc(player.pos, pos, Color(0.68, 0.97, 1.0), 5.0)
			if target != null: damage_enemy(target, player.damage * 1.6, true, true, 0, player.pos)
		"railgun":
			fusion_fx(pos, Color(1.0, 0.7, 0.28), 110.0)
			for e in enemies.duplicate():
				if not e.get("dead", false) and e.get("entered", true) and e.pos.distance_to(pos) < 110.0 + e.r:
					damage_enemy(e, player.damage * 2.2, true, true, 0, pos)
		"seeker":
			fusion_seekers("trait_seeker", 1, 2.6)
		"tesla":
			add_arc(player.pos, pos, Color(0.72, 0.45, 1.0), 4.0)
			if target != null:
				target["tesla_slow_t"] = 1.2
				target["tesla_slow_factor"] = 0.6
				damage_enemy(target, player.damage * 1.3, true, true, 0, player.pos)
		"chain":
			if "hullborer" in comps:
				fusion_bug_arcs("trait_chain_bugs")
			else:
				add_arc(player.pos, pos, Color(0.49, 0.98, 1.0), 4.5)
				if target != null: damage_enemy(target, player.damage * 1.5, true, true, 0, player.pos)
				for e in fusion_targets(3):
					if e != target:
						add_arc(pos, e.pos, Color(0.49, 0.98, 1.0), 3.5)
						damage_enemy(e, player.damage * 1.0, true, true, 0, pos)
						break
		"flak":
			fusion_cluster("trait_flak", 95.0, 2.4, Color(1.0, 0.62, 0.25))
		"saw":
			fusion_fx(player.pos, Color(0.49, 0.98, 1.0), 150.0)
			for e in enemies.duplicate():
				if not e.get("dead", false) and e.get("entered", true) and e.pos.distance_to(player.pos) < 170.0 + e.r:
					damage_enemy(e, player.damage * 1.6, true, true, 0, player.pos)
		"singmines":
			pending_blasts.append({"pos": pos, "t": 0.25, "radius": 95.0, "dmg": player.damage * 2.6})
			fusion_fx(pos, Color(0.78, 0.57, 1.0), 95.0)
			if target != null and target.pos.distance_to(pos) > 1.0:
				target.pos = target.pos.lerp(pos, 0.25)
		"hullborer":
			if "chain" in comps:
				fusion_bug_arcs("trait_bugs_chain")
			else:
				spawn_hull_bugs(2, true)
		"blackhole":
			fusion_fx(pos, Color(0.78, 0.57, 1.0), 180.0)
			for e in enemies.duplicate():
				if not e.get("dead", false) and e.get("entered", true) and e.pos.distance_to(pos) < 230.0 + e.r:
					e.pos = e.pos.lerp(pos, 0.35)
					damage_enemy(e, player.damage * 1.4, true, true, 0, pos)
		"subzero":
			if target != null:
				apply_cryo_enemy(target, 2)
				damage_enemy(target, player.damage * 1.2, true, true, 0, player.pos)
			fusion_fx(pos, Color(0.68, 0.97, 1.0), 90.0)
		"acidbomb":
			var acid_scale = 1.0 + (0.3 if "flak" in comps else 0.0) + (0.3 if "singmines" in comps else 0.0) + (0.25 if "blackhole" in comps else 0.0)
			lay_acid_cloud(pos, acid_scale, "crit" in comps or "reactor" in comps)
			if "hullborer" in comps: spawn_hull_bugs(2, true)
			if "chain" in comps or "tesla" in comps:
				for e in fusion_targets(3):
					add_arc(pos, e.pos, Color(0.55, 1.0, 0.35), 4.0)
					damage_enemy(e, player.damage * 1.3, true, true, 0, pos)
		"rapid":
			# Partner accessories change the volley: split widens it,
			# afterburner ignites the shots, crit makes it always crit,
			# reactor heats it, detonator makes shots explode.
			var rn = 3 + (3 if "split" in comps else 0)
			for i in rn:
				var a = (pos - player.pos).angle() + (float(i) - float(rn - 1) / 2.0) * 0.09
				bullets.append({"pos": player.pos, "vel": Vector2.from_angle(a) * 760.0, "r": player.bullet_r,
					"dmg": player.damage * 0.9 * (1.45 if "reactor" in comps else 1.0), "pierce": 0,
					"ricochet": player.ricochet, "burn": "afterburner" in comps, "life": 1.1, "hit": [], "cannon": true,
					"force_crit": "crit" in comps, "splash_r": 75.0 if "detonator" in comps else 0.0, "splash_frac": 0.6})
			if "scavenger" in comps: heal_player(0.8, false)
			if "magnet" in comps: fusion_pull_pickups()
		"split":
			var sn = 5 + (4 if "rapid" in comps else 0)
			for i in sn:
				var a = (pos - player.pos).angle() + (float(i) - float(sn - 1) / 2.0) * 0.16
				bullets.append({"pos": player.pos, "vel": Vector2.from_angle(a) * 720.0, "r": player.bullet_r,
					"dmg": player.damage * 0.8 * (1.45 if "reactor" in comps else 1.0), "pierce": 0,
					"ricochet": player.ricochet, "burn": "afterburner" in comps, "life": 1.1, "hit": [], "cannon": true,
					"force_crit": "crit" in comps, "splash_r": 75.0 if "detonator" in comps else 0.0, "splash_frac": 0.6})
			if "drone" in comps: fusion_drone_volley("trait_split_drone", "chain" in comps or "tesla" in comps)
			if "scavenger" in comps: heal_player(0.8, false)
		"afterburner":
			# Solar fire wake at the target + dash recharged: the burn
			# is the trait, partner accessories widen/heat it.
			fusion_mark("trait_afterburner")
			var ab_scale = 1.0 + (0.35 if "split" in comps else 0.0) + (0.35 if "rapid" in comps else 0.0) + (0.45 if "reactor" in comps else 0.0)
			lay_solar_fire(pos, ab_scale, "crit" in comps)
			player.dash_charges = mini(int(player.dash_max_charges), int(player.dash_charges) + 1)
			if "detonator" in comps: fusion_cluster("trait_afterburner_boom", 95.0, 2.0, Color(1.0, 0.47, 0.28))
			if "magnet" in comps: fusion_pull_pickups()
			if "scavenger" in comps: heal_player(0.8, false)
		"drone":
			fusion_drone_volley("trait_drone", "chain" in comps or "tesla" in comps)
			if "crit" in comps and target != null:
				add_arc(drone_pos(0), pos, GOLD, 4.5)
				damage_enemy(target, player.damage * player.crit_mult, true, true, 0, drone_pos(0))
			if "afterburner" in comps: lay_solar_fire(pos, 1.0, false)
			if "magnet" in comps: fusion_pull_pickups()
			if "scavenger" in comps: heal_player(0.8, false)
		"reactor":
			var rr = 100.0 + (60.0 if "detonator" in comps else 0.0)
			fusion_fx(pos, Color(1.0, 0.62, 0.25), rr)
			for e in enemies.duplicate():
				if not e.get("dead", false) and e.get("entered", true) and e.pos.distance_to(pos) < rr + e.r:
					if "subzero" in comps: apply_cryo_enemy(e, 2)
					damage_enemy(e, player.damage * (2.4 * player.crit_mult if "crit" in comps else 2.4), true, true, 0, player.pos)
			if "chain" in comps or "tesla" in comps:
				for e in fusion_targets(3):
					if e != target:
						add_arc(pos, e.pos, Color(0.49, 0.98, 1.0), 4.0)
						damage_enemy(e, player.damage * 1.4, true, true, 0, pos)
			if "scavenger" in comps: heal_player(1.2, false)
			if "magnet" in comps: fusion_pull_pickups()
		"crit":
			starbursts.append({"pos": pos, "r": 12.0, "grow": 420.0, "life": 0.28, "max": 0.28, "color": GOLD})
			if target != null: damage_enemy(target, player.damage * player.crit_mult * (1.45 if "reactor" in comps else 1.0), true, true, 0, player.pos)
			if "split" in comps or "afterburner" in comps or "rapid" in comps:
				fusion_ring_bullets("trait_crit_ring", 8, 1.1, 0, true)
			if "detonator" in comps: fusion_cluster("trait_crit_boom", 105.0, 2.2, Color(1.0, 0.47, 0.28))
			if "dash" in comps: player.dash_charges = mini(int(player.dash_max_charges), int(player.dash_charges) + 1)
			if "scavenger" in comps: heal_player(1.2, false)
		"scavenger":
			heal_player(1.5 + (1.5 if "magnet" in comps else 0.0), false)
			burst(player.pos, GREEN, 8, 160.0)
			if "repulser" in comps or "dash" in comps:
				# Thorn pulse: the heal comes with teeth.
				fusion_pulse("trait_scav_thorn", 230.0, 1.3, GREEN, 0.6, 420.0, 0.0, 0.8)
			elif target != null:
				damage_enemy(target, player.damage * 0.8, true, true, 0, player.pos)
			if "magnet" in comps: fusion_pull_pickups()
			if "detonator" in comps: fusion_cluster("trait_scav_boom", 95.0, 1.8, GREEN)
		"detonator":
			if "magnet" in comps or "blackhole" in comps or "repulser" in comps:
				# Drag ships into the blast first, then it goes off.
				for e in enemies:
					if not e.get("dead", false) and e.get("entered", true) and e.pos.distance_to(pos) < 300.0 + e.r:
						e.pos = e.pos.lerp(pos, 0.3)
			fusion_fx(pos, Color(1.0, 0.47, 0.28), 105.0)
			for e in enemies.duplicate():
				if not e.get("dead", false) and e.get("entered", true) and e.pos.distance_to(pos) < 105.0 + e.r:
					if "subzero" in comps: apply_cryo_enemy(e, 2)
					damage_enemy(e, player.damage * (2.0 * player.crit_mult if "crit" in comps else 2.0), true, true, 1, pos)
			if "chain" in comps:
				for e in fusion_targets(3):
					add_arc(pos, e.pos, Color(0.49, 0.98, 1.0), 4.0)
					damage_enemy(e, player.damage * 1.2, true, true, 0, pos)
			if "scavenger" in comps: heal_player(1.0, false)
		"magnet":
			fusion_pull_pickups()
			fusion_fx(player.pos, GOLD, 180.0)
			# The collector field drags ships too, into whatever the
			# partner does at the target point.
			for e in enemies:
				if not e.get("dead", false) and e.get("entered", true) and e.pos.distance_to(pos) < 320.0 + e.r and e.pos.distance_to(pos) > 24.0:
					e.pos = e.pos.lerp(pos, 0.22)
			if target != null: damage_enemy(target, player.damage * 0.8, true, true, 0, player.pos)
			if "scavenger" in comps: heal_player(1.5, false)
			if "detonator" in comps: fusion_cluster("trait_magnet_boom", 110.0, 2.2, Color(1.0, 0.47, 0.28))
			if "afterburner" in comps: lay_solar_fire(pos, 1.0, "crit" in comps)
		"dash":
			fusion_pulse("trait_dash", 190.0, 1.4, Color(0.49, 0.98, 1.0), 0.0, 380.0, 0.0, 0.8 if "scavenger" in comps else 0.0)
			player.dash_charges = mini(int(player.dash_max_charges), int(player.dash_charges) + 1)
			if "split" in comps or "afterburner" in comps:
				fusion_ring_bullets("trait_dash_ring", 8, 1.0, 0, "crit" in comps)
			if "afterburner" in comps: lay_solar_fire(player.pos, 1.1, "crit" in comps)
			if "crit" in comps and target != null:
				add_arc(player.pos, pos, GOLD, 5.0)
				damage_enemy(target, player.damage * player.crit_mult, true, true, 0, player.pos)
			if "detonator" in comps: fusion_cluster("trait_dash_boom", 105.0, 2.0, Color(1.0, 0.47, 0.28))
			if "magnet" in comps: fusion_pull_pickups()
		"repulser":
			fusion_pulse("trait_repulser", 240.0, 1.2, Color(0.55, 0.95, 1.0), 0.6, 520.0, 0.0, 1.0 if "scavenger" in comps else 0.0)
			ebullets = ebullets.filter(func(b): return b.pos.distance_to(player.pos) > 220.0)
			if "detonator" in comps: fusion_cluster("trait_repulser_boom", 130.0, 2.2, Color(1.0, 0.47, 0.28))
			if "split" in comps or "afterburner" in comps:
				fusion_ring_bullets("trait_repulser_ring", 8, 1.0, 0, "crit" in comps)
			if "afterburner" in comps: lay_solar_fire(player.pos, 1.1, "crit" in comps)
			if "crit" in comps and target != null:
				add_arc(player.pos, pos, GOLD, 5.0)
				damage_enemy(target, player.damage * player.crit_mult, true, true, 0, player.pos)
			if "magnet" in comps: fusion_pull_pickups()
			if "dash" in comps: player.dash_charges = mini(int(player.dash_max_charges), int(player.dash_charges) + 1)


func fusion_deliver(comps: Array, source_id: String) -> void:
	# Combined pulse: every component trait fires at the same target area.
	fusion_mark(source_id)
	var targets = fusion_targets(1, 760.0)
	var target = targets[0] if not targets.is_empty() else null
	var center = target.pos if target != null else player.pos + Vector2.from_angle(player.angle) * 300.0
	add_floater(player.pos + Vector2(0, -56), "FUSION: " + " + ".join(PackedStringArray(comps.map(func(c): return power_name(c).to_upper()))), Color(0.85, 0.7, 1.0), 14, 0.9)
	for cid in comps:
		apply_trait(cid, comps, target, center)


func fusion_on_hit(e: Dictionary) -> void:
	# Generic hybrids: your hits carry the combined effect.
	if fusions.is_empty() or bool(player.get("fusion_guard", false)):
		return
	player.fusion_hit_count = int(player.get("fusion_hit_count", 0)) + 1
	if int(player.fusion_hit_count) % 8 != 0:
		return
	player.fusion_guard = true
	for f in fusions.slice(0, 2):
		fusion_deliver(f.comps, "generic:" + hybrid_key(f))
	player.fusion_guard = false


func update_fusions(delta: float) -> void:
	# Generic hybrids: combined pulse on a timer (on-hit in fusion_on_hit).
	for f in fusions:
		var key = "generic:" + hybrid_key(f)
		if fusion_ready(key, 2.4, delta):
			player.fusion_guard = true
			fusion_deliver(f.comps, key)
			player.fusion_guard = false
	# Authored Ascensions/Triples: distinct combined mechanic each.
	for ev in EVOLUTIONS:
		var id: String = ev[0]
		if upgrades.get(id, 0) <= 0:
			continue
		match id:
			"tempestbeam":
				if fusion_ready(id, 1.4, delta): fusion_arcs(id, 3, 2.0, Color(0.49, 0.98, 1.0))
			"stormfield":
				if fusion_ready(id, 1.8, delta): fusion_pulse(id, tesla_radius(), 1.8, Color(0.72, 0.45, 1.0), 0.6)
			"homingsun":
				if fusion_ready(id, 2.2, delta): fusion_seekers(id, 2, 3.4)
			"clustersun":
				if fusion_ready(id, 2.4, delta): fusion_cluster(id, 120.0, 2.8, Color(1.0, 0.7, 0.28))
			"skyfallswarm":
				if fusion_ready(id, 2.6, delta):
					fusion_mark(id); spawn_hull_bugs(3, true); fusion_seekers(id, 1, 2.8)
			"razorstorm":
				if fusion_ready(id, 1.6, delta): fusion_pulse(id, 190.0, 1.7, Color(0.49, 0.98, 1.0), 0.7)
			"judgementstorm":
				if fusion_ready(id, 1.1, delta): fusion_bug_arcs(id)
			"minefield":
				if fusion_ready(id, 2.4, delta): fusion_cluster(id, 130.0, 2.6, Color(0.78, 0.57, 1.0))
			"grinderfield":
				if fusion_ready(id, 2.0, delta): fusion_pulse(id, 260.0, 1.5, Color(0.49, 0.98, 1.0), 0.0, 0.0, 0.22)
			"lanceofdawn":
				if fusion_ready(id, 2.0, delta):
					fusion_mark(id)
					var end = player.pos + Vector2.from_angle(player.angle) * 700.0
					add_arc(player.pos, end, GOLD, 7.0)
					for e in enemies.duplicate():
						var rel: Vector2 = e.pos - player.pos
						if rel.dot(Vector2.from_angle(player.angle)) > 0.0 and absf(rel.cross(Vector2.from_angle(player.angle))) < 60.0 + e.r:
							damage_enemy(e, player.damage * 3.0, true, true, 0, player.pos)
			"twinsing":
				if fusion_ready(id, 2.8, delta):
					var ahead = player.pos + Vector2.from_angle(player.angle) * 300.0
					var perp = Vector2.from_angle(player.angle).orthogonal() * 130.0
					fusion_pulse(id, 190.0, 1.8, Color(0.78, 0.57, 1.0), 0.0, 0.0, 0.35, 0.0, ahead + perp)
					fusion_pulse(id, 190.0, 1.8, Color(0.78, 0.57, 1.0), 0.0, 0.0, 0.35, 0.0, ahead - perp)
			"cryostorm":
				if fusion_ready(id, 2.2, delta): fusion_pulse(id, 260.0, 1.8, Color(0.68, 0.97, 1.0), 0.4)
			"frozensing":
				if fusion_ready(id, 2.6, delta):
					var c = player.pos + Vector2.from_angle(player.angle) * 320.0
					fusion_pulse(id, 240.0, 2.0, Color(0.68, 0.97, 1.0), 0.35, 0.0, 0.4, 0.0, c)
					for e in fusion_targets(4, 760.0):
						if e.pos.distance_to(c) < 260.0: apply_cryo_enemy(e, 2)
			"staticbrood2":
				if fusion_ready(id, 1.3, delta): fusion_arcs(id, 3, 1.7, Color(0.49, 0.98, 1.0))
			"corrosionbarrage":
				if fusion_ready(id, 2.4, delta):
					fusion_mark(id)
					var ct = fusion_targets(1, 760.0)
					lay_acid_cloud(ct[0].pos if not ct.is_empty() else player.pos + Vector2.from_angle(player.angle) * 320.0, 1.35, false)
					fusion_cluster(id, 130.0, 2.4, Color(0.55, 1.0, 0.35))
			"meltingbrood":
				if fusion_ready(id, 2.2, delta):
					fusion_mark(id); spawn_hull_bugs(3, true)
					var mt = fusion_targets(1, 760.0)
					lay_acid_cloud(mt[0].pos if not mt.is_empty() else player.pos + Vector2.from_angle(player.angle) * 300.0, 1.15, false)
			"glasscannon":
				if fusion_ready(id, 2.4, delta): fusion_ring_bullets(id, 8, 1.2, 0, true)
			"harvestfield":
				if fusion_ready(id, 2.6, delta):
					fusion_pull_pickups(); fusion_pulse(id, 280.0, 1.0, GREEN, 0.0, 0.0, 0.0, 0.6)
			"pinball":
				if fusion_ready(id, 2.2, delta):
					fusion_mark(id); lay_solar_fire(player.pos, 1.35, false)
					fusion_ring_bullets(id, 6, 1.1, 0, false)
			"carrier":
				if fusion_ready(id, 1.8, delta): fusion_drone_volley(id, false)
			"overdrive":
				if fusion_ready(id, 2.0, delta):
					fusion_mark(id); player.heat = minf(1.0, float(player.heat) + 0.35)
					bullets.append({"pos": player.pos + Vector2.from_angle(player.angle) * 24.0,
						"vel": Vector2.from_angle(player.angle) * 980.0, "r": player.bullet_r * 2.4 + 4.0,
						"dmg": player.damage * (5.0 + 5.0 * float(player.heat)), "pierce": 12, "ricochet": 0,
						"life": 1.4, "hit": [], "cannon": true, "slug": true})
			"slipstream":
				if fusion_ready(id, 2.0, delta): fusion_pulse(id, 200.0, 1.4, Color(0.49, 0.98, 1.0), 0.0, 340.0)
			"hive":
				if fusion_ready(id, 1.8, delta): fusion_drone_volley(id, true)
			"bulletstorm":
				if fusion_ready(id, 2.0, delta):
					fusion_mark(id); lay_solar_fire(player.pos, 1.25, false)
					fusion_ring_bullets(id, 10, 0.9, 0, false)
			"clusterrounds":
				if fusion_ready(id, 2.4, delta): fusion_cluster(id, 115.0, 2.4, Color(1.0, 0.47, 0.28))
			"phaseassassin":
				if fusion_ready(id, 1.8, delta):
					fusion_mark(id)
					for e in fusion_targets(1):
						add_arc(player.pos, e.pos, Color(0.85, 0.7, 1.0), 5.0)
						damage_enemy(e, player.damage * player.crit_mult, true, true, 0, player.pos)
			"tractorwing":
				if fusion_ready(id, 2.4, delta):
					fusion_pull_pickups(); fusion_drone_volley(id, false)
			"shockwave":
				if fusion_ready(id, 2.6, delta): fusion_pulse(id, 260.0, 1.6, Color(0.55, 0.95, 1.0), 0.6, 520.0)
			"blastwave":
				if fusion_ready(id, 2.8, delta):
					fusion_pulse(id, 240.0, 1.4, Color(1.0, 0.62, 0.3), 0.6, 460.0)
					fusion_cluster(id, 150.0, 2.2, Color(1.0, 0.47, 0.28))
			"thornharvest":
				if fusion_ready(id, 2.6, delta): fusion_pulse(id, 260.0, 1.8, GREEN, 0.6, 420.0, 0.0, 1.2)
	for tr in TRIPLE_ASCENSIONS:
		var tid: String = tr[0]
		if upgrades.get(tid, 0) <= 0 or tid in ["zeus", "horizon", "skyfall", "abszero"]:
			continue # those four fire in update_triples
		match tid:
			"solar":
				if fusion_ready(tid, 2.6, delta):
					fusion_cluster(tid, 170.0, 4.0, Color(1.0, 0.7, 0.28)); fusion_seekers(tid, 3, 3.2)
			"glassstar":
				if fusion_ready(tid, 2.4, delta): fusion_ring_bullets(tid, 12, 1.6, 0, true)
			"slipstreamsov":
				if fusion_ready(tid, 2.2, delta):
					fusion_pull_pickups(); fusion_pulse(tid, 260.0, 2.2, Color(0.49, 0.98, 1.0), 0.0, 460.0)
			"carriongod":
				if fusion_ready(tid, 2.6, delta):
					fusion_pull_pickups(); fusion_cluster(tid, 150.0, 2.8, GREEN); heal_player(3.0, false)
			"swarmsovereign":
				if fusion_ready(tid, 1.8, delta):
					fusion_drone_volley(tid, false); fusion_ring_bullets(tid, 8, 1.0, 0, false)
					lay_solar_fire(player.pos, 1.6, false)
			"bloodengine":
				if fusion_ready(tid, 2.2, delta):
					fusion_pulse(tid, 240.0, 1.6 + 2.0 * float(player.blood_heat), Color(1.0, 0.25, 0.3), 0.0, 0.0, 0.0, 0.8)
			"frozenhorizon":
				if fusion_ready(tid, 3.0, delta):
					var c2 = player.pos + Vector2.from_angle(player.angle) * 320.0
					fusion_pulse(tid, 300.0, 3.0, Color(0.68, 0.97, 1.0), 0.3, 0.0, 0.45, 0.0, c2)
					for e in fusion_targets(6, 820.0):
						if e.pos.distance_to(c2) < 320.0: apply_cryo_enemy(e, 3)
			"grindercat":
				if fusion_ready(tid, 2.0, delta): fusion_pulse(tid, 320.0, 2.4, Color(0.72, 0.45, 1.0), 0.6, 0.0, 0.3)
			"staticswarm":
				if fusion_ready(tid, 1.6, delta):
					fusion_bug_arcs(tid); fusion_seekers(tid, 2, 2.8)
			"meltdown":
				if fusion_ready(tid, 2.8, delta):
					fusion_mark(tid)
					var mc = player.pos + Vector2.from_angle(player.angle) * 340.0
					lay_acid_cloud(mc, 1.7, true)
					fusion_pulse(tid, 320.0, 2.2, Color(0.55, 1.0, 0.35), 0.0, 0.0, 0.4, 0.0, mc)
					fusion_cluster(tid, 160.0, 3.0, Color(0.55, 1.0, 0.35))
			"thornsov":
				if fusion_ready(tid, 2.6, delta):
					fusion_pulse(tid, 280.0, 2.0, GREEN, 0.6, 460.0, 0.0, 1.5)


func remove_ascension(id: String) -> void:
	# Sacrifice: strip components, bonus package (applied once), and
	# tier surges. No free multipliers left behind.
	var lvl: int = int(upgrades.get(id, 0))
	for cid in ascension_components(id):
		remove_power(cid)
		ascended_components.erase(cid)
		upgrades[cid] = 0
	upgrades[id] = 0
	# reverse surges II..lvl
	var triple = is_triple_ascension(id)
	for tier in range(2, lvl + 1):
		var oc = 1.35 if tier >= 4 else 1.0
		player.damage /= (1.85 if triple else 1.5) * oc
		player.fire_rate /= (1.22 if triple else 1.14) * (1.1 if tier >= 4 else 1.0)
		player.bullet_r = maxf(4.0, player.bullet_r - (1.2 if triple else 0.8) * oc)
		player.crit = maxf(0.0, player.crit - (0.08 if triple else 0.05) * oc)
		if triple: player.chain = maxi(0, player.chain - 1)
		if tier >= 3:
			player.chain = maxi(0, player.chain - 1)
			player.projectiles = maxi(1, player.projectiles - 1)
	# reverse bonus package
	match id:
		"tempestbeam": player.tempest = 0; player.chain = maxi(0, player.chain - 2); player.damage /= 1.15; player.ion = mini(player.ion, 3)
		"stormfield": player.damage /= 1.1; player.ion = mini(player.ion, 3)
		"homingsun": player.seekers = maxi(0, player.seekers - 2); player.damage /= 1.2
		"clustersun": player.damage /= 1.2
		"skyfallswarm": player.seekers = maxi(0, player.seekers - 3); player.damage /= 1.15
		"razorstorm", "minefield", "grinderfield": player.damage /= 1.15 if id != "razorstorm" else 1.1
		"judgementstorm": player.chain = maxi(0, player.chain - 2); player.crit = maxf(0.0, player.crit - 0.05)
		"lanceofdawn": player.damage /= 1.25; player.ion = mini(player.ion, 3); player.railgun = mini(player.railgun, 3)
		"twinsing", "cryostorm", "frozensing", "staticbrood2", "blastwave", "corrosionbarrage", "meltingbrood": player.damage /= 1.12; player.acid_bonus = maxi(0, int(player.get("acid_bonus", 0)) - 1)
		"glasscannon":
			player.damage /= 1.6; player.crit = maxf(0.0, player.crit - 0.2)
			player.crit_mult = maxf(3.0, player.crit_mult - 1.5); player.fire_rate /= 1.15
			player.hull_cap = 0.0
		"harvestfield": player.magnet = maxf(190.0, player.magnet - 220.0); player.damage /= 1.1
		"pinball": player.projectiles = maxi(1, player.projectiles - 1); player.afterburner_bonus = maxi(0, int(player.get("afterburner_bonus", 0)) - 1); player.damage /= 1.25
		"carrier": player.drones = maxi(0, player.drones - 2); player.drone_split = 0
		"overdrive": player.overdrive = 0; player.heat = 0.0
		"slipstream": player.dash_cd_max /= 0.7; player.fire_rate /= 1.15
		"hive": player.drones = maxi(0, player.drones - 2); player.drone_split = 0; player.fire_rate /= 1.15
		"bulletstorm": player.fire_rate /= 1.35; player.dash_cd_max /= 0.75; player.afterburner_bonus = maxi(0, int(player.get("afterburner_bonus", 0)) - 1); player.damage /= 1.2
		"clusterrounds": player.projectiles = maxi(1, player.projectiles - 1); player.damage /= 1.1
		"phaseassassin": player.crit = maxf(0.0, player.crit - 0.15); player.crit_mult = maxf(3.0, player.crit_mult - 1.0)
		"tractorwing": player.drones = maxi(0, player.drones - 1); player.magnet = maxf(190.0, player.magnet - 200.0); player.damage /= 1.1
		"shockwave", "thornharvest": player.damage /= 1.1
		"zeus": player.chain = maxi(0, player.chain - 4); player.damage /= 1.25; player.ion = mini(player.ion, 3)
		"solar": player.seekers = maxi(0, player.seekers - 3); player.damage /= 1.3; player.railgun = mini(player.railgun, 3)
		"horizon": player.damage /= 1.3; player.magnet = maxf(190.0, player.magnet - 240.0); player.ion = mini(player.ion, 3); player.railgun = mini(player.railgun, 3)
		"skyfall": player.damage /= 1.25; player.ion = mini(player.ion, 3)
		"abszero": player.chain = maxi(0, player.chain - 3); player.damage /= 1.2; player.tesla = mini(player.tesla, 3); player.subzero = mini(player.subzero, 3)
		"glassstar":
			player.damage /= 2.0; player.crit = maxf(0.0, player.crit - 0.25)
			player.crit_mult = maxf(3.0, player.crit_mult - 2.0); player.fire_rate /= 1.5
			player.bullet_r = maxf(4.0, player.bullet_r - 2.0); player.hull_cap = 0.0
		"slipstreamsov": player.dash_cd_max /= 0.45; player.magnet = maxf(190.0, player.magnet - 320.0); player.fire_rate /= 1.35; player.damage /= 1.2
		"carriongod": player.magnet = maxf(190.0, player.magnet - 260.0); player.damage /= 1.15
		"swarmsovereign":
			player.drones = maxi(0, player.drones - 4); player.drone_split = 0
			player.projectiles = maxi(1, player.projectiles - 2); player.afterburner_bonus = maxi(0, int(player.get("afterburner_bonus", 0)) - 2); player.damage /= 1.2
		"bloodengine": player.damage /= 1.25; player.blood_heat = 0.0
		"frozenhorizon", "grindercat", "meltdown": player.damage /= 1.25; player.acid_bonus = maxi(0, int(player.get("acid_bonus", 0)) - 2)
		"staticswarm": player.seekers = maxi(0, player.seekers - 2); player.chain = maxi(0, player.chain - 3); player.damage /= 1.2
		"thornsov": player.dash_cd_max /= 0.6; player.damage /= 1.15
	# ascension nova: keep only if another tier-II+ ascension remains
	var nova = 0
	for ae in owned_ascensions():
		var al: int = int(upgrades.get(ae.id, 0))
		if al >= 2:
			nova = maxi(nova, al + (1 if is_triple_ascension(ae.id) else 0))
	player.asc_nova = nova
	enforce_hull_cap()


func ion_beam_count() -> int:
	# Split Shot (and anything adding projectiles) splits the beam.
	return maxi(1, int(player.get("projectiles", 1)))


func ion_beam_frac(n: int) -> float:
	# Per-beam damage fraction: total grows sublinearly so Split
	# widens coverage without exploding single-target DPS.
	# n=1:1.00 2:0.65(1.29) 3:0.48(1.43) 4:0.38(1.51) 6:0.27(1.60)
	return 1.0 / (1.0 + 0.55 * float(n - 1))


func ion_beam_spread(i: int, n: int) -> float:
	if n <= 1:
		return 0.0
	return lerpf(-0.14, 0.14, float(i) / float(n - 1)) * (1.0 + float(n) * 0.25)


func ion_active() -> bool:
	# Ion Cannon IS the main firing mode: beam only while firing.
	return int(player.get("ion", 0)) > 0 and bool(player.get("was_firing", false))


# --- Afterburner (Dec 25, 2026, Christopher: replaces Ricochet Rounds;
# dash better/faster, leaves solar fire that burns enemies) ---
func afterburner_params() -> Dictionary:
	var lvl = clampi(effective_level("afterburner"), 0, 4)
	var bonus = int(player.get("afterburner_bonus", 0)) # Solar Fan / Afterburn Storm / SWARM SOVEREIGN
	return {"level": lvl,
		"speed_mult": [1.0, 1.18, 1.32, 1.5, 1.75][lvl],
		"dash_time": [0.18, 0.21, 0.24, 0.28, 0.34][lvl],
		"trail_life": [0.0, 1.6, 2.2, 3.0, 4.0][lvl] * (1.0 + 0.3 * float(bonus)),
		"trail_r": [0.0, 34.0, 42.0, 52.0, 66.0][lvl] * (1.0 + 0.3 * float(bonus)),
		"dps_mult": [0.0, 2.2, 3.2, 4.6, 7.0][lvl] * (1.0 + 0.45 * float(bonus))}


func spawn_solar_trail_node() -> void:
	var abp = afterburner_params()
	if int(abp.level) <= 0:
		return
	var back = player.pos - player.vel.normalized() * 18.0 if player.vel.length() > 1.0 else player.pos
	solar_trail.append({"pos": back, "r": float(abp.trail_r), "life": float(abp.trail_life),
		"max": float(abp.trail_life), "dps": player.damage * float(abp.dps_mult),
		"tick_t": 0.0, "seed": randf() * 100.0})
	if solar_trail.size() > 90:
		solar_trail = solar_trail.slice(solar_trail.size() - 90)
	burst(back, Color(1.0, 0.62, 0.25), 3, 130.0)


func lay_solar_fire(center: Vector2, scale_mult: float, hot: bool) -> void:
	# Fusion/Ascension delivery: a patch of solar fire at a point.
	var abp = afterburner_params()
	var lvl = maxi(int(abp.level), 3) # fusion components are LV3 abilities
	var life = [0.0, 1.6, 2.2, 3.0, 4.0][lvl] * scale_mult
	var r = [0.0, 34.0, 42.0, 52.0, 66.0][lvl] * scale_mult
	var dps = player.damage * [0.0, 2.2, 3.2, 4.6, 7.0][lvl] * (1.5 if hot else 1.0) * scale_mult
	for off in [Vector2.ZERO, Vector2(46, 0), Vector2(-46, 0), Vector2(0, 46), Vector2(0, -46)]:
		solar_trail.append({"pos": center + off * scale_mult, "r": r, "life": life,
			"max": life, "dps": dps, "tick_t": 0.0, "seed": randf() * 100.0})
	if solar_trail.size() > 90:
		solar_trail = solar_trail.slice(solar_trail.size() - 90)
	fusion_fx(center, Color(1.0, 0.62, 0.25), r * 1.6)


func update_solar_trail(delta: float) -> void:
	for i in range(solar_trail.size() - 1, -1, -1):
		if i >= solar_trail.size():
			continue # array cleared mid-iteration (sacrifice, boss death)
		var node = solar_trail[i]
		node.life = float(node.life) - delta
		if float(node.life) <= 0.0:
			solar_trail.remove_at(i)
			continue
		node.tick_t = float(node.tick_t) - delta
		if float(node.tick_t) > 0.0:
			continue
		node.tick_t = 0.25
		var dmg = float(node.dps) * 0.25
		for e in enemies_near(node.pos, float(node.r) + 44.0).duplicate():
			if e.get("dead", false) or not e.get("entered", true):
				continue
			if e.pos.distance_to(node.pos) < float(node.r) + e.r:
				e["saw_burn_t"] = maxf(float(e.get("saw_burn_t", 0.0)), 0.6)
				e["saw_burn_dps"] = maxf(float(e.get("saw_burn_dps", 0.0)), float(node.dps) * 0.5)
				burst(e.pos, Color(1.0, 0.62, 0.25), 4, 180.0)
				damage_enemy(e, dmg, true, false, 0, node.pos)
		if state == "boss" and not boss.is_empty() and boss.pos.distance_to(node.pos) < float(node.r) + boss.r:
			damage_boss(dmg, node.pos, true)




# --- Acid Bomb (Dec 25, 2026, Christopher: 12th weapon; corrosive
# bomb bursts into acidic aerosol cloud that melts ships) ---
func acid_params() -> Dictionary:
	var lvl = clampi(effective_level("acidbomb"), 0, 4)
	var bonus = int(player.get("acid_bonus", 0)) # Corrosion/Melting/MELTDOWN
	var i = maxi(lvl, 1)
	return {"level": lvl,
		"interval": [0.0, 3.4, 2.9, 2.4, 1.7][i] * (1.0 - 0.08 * float(mini(bonus, 2))),
		"bombs": [0, 1, 1, 2, 3][i],
		"radius": [0.0, 105.0, 125.0, 150.0, 195.0][i] * (1.0 + 0.18 * float(bonus)),
		"life": [0.0, 3.5, 4.2, 5.0, 6.5][i] * (1.0 + 0.15 * float(bonus)),
		"dps_mult": [0.0, 3.2, 4.4, 6.0, 9.0][i] * (1.0 + 0.25 * float(bonus))}


func lay_acid_cloud(center: Vector2, scale_mult: float = 1.0, hot: bool = false) -> void:
	var ap = acid_params()
	var lvl = maxi(int(ap.level), 3) # fusion components are LV3 abilities
	var r = [0.0, 105.0, 125.0, 150.0, 195.0][lvl] * scale_mult * (1.0 + 0.18 * float(int(player.get("acid_bonus", 0))))
	var life = [0.0, 3.5, 4.2, 5.0, 6.5][lvl] * (1.0 + 0.15 * float(int(player.get("acid_bonus", 0))))
	var dps = player.damage * [0.0, 3.2, 4.4, 6.0, 9.0][lvl] * (1.5 if hot else 1.0) * scale_mult
	acid_clouds.append({"pos": center, "r": r, "life": life, "max": life,
		"dps": dps, "tick_t": 0.0, "seed": randf() * 100.0, "rot": randf() * TAU})
	if acid_clouds.size() > 14:
		acid_clouds = acid_clouds.slice(acid_clouds.size() - 14)
	burst(center, Color(0.55, 1.0, 0.35), 26, 320.0)
	rings.append({"pos": center, "r": 12.0, "grow": r / 0.3, "life": 0.35, "max": 0.35, "color": Color(0.55, 1.0, 0.35)})
	play_sfx_at(snd_nova, -6.0, randf_range(0.55, 0.7), center)


func update_acid(delta: float) -> void:
	# Melt decay (stacks fall off when out of the cloud).
	for e in enemies:
		if float(e.get("acid_t", 0.0)) > 0.0:
			e["acid_t"] = float(e["acid_t"]) - delta
			if float(e["acid_t"]) <= 0.0:
				e["acid_stacks"] = 0
	if not boss.is_empty() and float(boss.get("acid_t", 0.0)) > 0.0:
		boss["acid_t"] = float(boss["acid_t"]) - delta
		if float(boss["acid_t"]) <= 0.0:
			boss["acid_stacks"] = 0
	# Lob bombs at the densest cluster (or ahead of aim).
	if effective_level("acidbomb") > 0:
		player.acidbomb_timer = float(player.get("acidbomb_timer", 0.0)) - delta
		if float(player.acidbomb_timer) <= 0.0:
			var ap = acid_params()
			player.acidbomb_timer = float(ap.interval)
			var target = cluster_target_pos(680.0, 130.0)
			if target == null and state == "boss" and not boss.is_empty():
				target = boss.pos
			if target == null:
				target = player.pos + Vector2.from_angle(player.angle) * 340.0
			var perp = (target - player.pos).normalized().orthogonal()
			for i in int(ap.bombs):
				var off = Vector2.ZERO
				if int(ap.bombs) == 2:
					off = perp * (105.0 if i == 0 else -105.0)
				elif int(ap.bombs) >= 3:
					off = perp * [0.0, 130.0, -130.0][i]
				var dest: Vector2 = target + off
				var fuse = clampf(player.pos.distance_to(dest) / 520.0, 0.45, 1.15)
				acid_bombs.append({"pos": player.pos, "start": player.pos, "target": dest,
					"t": 0.0, "fuse": fuse, "seed": randf() * 100.0})
			play_sfx_at(snd_flak, -6.0, randf_range(0.7, 0.85), player.pos)
	# Bombs arc to target, burst into cloud.
	for i in range(acid_bombs.size() - 1, -1, -1):
		if i >= acid_bombs.size():
			continue
		var b = acid_bombs[i]
		b.t = float(b.t) + delta
		var f = clampf(float(b.t) / float(b.fuse), 0.0, 1.0)
		b.pos = b.start.lerp(b.target, f)
		if randf() < 0.7:
			burst(b.pos, Color(0.55, 1.0, 0.35), 2, 90.0)
		if f >= 1.0:
			acid_bombs.remove_at(i)
			lay_acid_cloud(b.target, 1.0, false)
	# Clouds melt everything inside: DoT + armor-softening stacks.
	for i in range(acid_clouds.size() - 1, -1, -1):
		if i >= acid_clouds.size():
			continue
		var c = acid_clouds[i]
		c.life = float(c.life) - delta
		if float(c.life) <= 0.0:
			acid_clouds.remove_at(i)
			continue
		c.tick_t = float(c.tick_t) - delta
		if float(c.tick_t) > 0.0:
			continue
		c.tick_t = 0.25
		var dmg = float(c.dps) * 0.25
		for e in enemies_near(c.pos, float(c.r) + 44.0).duplicate():
			if e.get("dead", false) or not e.get("entered", true) or float(e.get("grace", 0.0)) > 0.0:
				continue
			if e.pos.distance_to(c.pos) < float(c.r) + e.r:
				e["acid_stacks"] = mini(5, int(e.get("acid_stacks", 0)) + 1)
				e["acid_t"] = 2.5
				burst(e.pos, Color(0.55, 1.0, 0.35), 4, 170.0)
				damage_enemy(e, dmg, true, false, 0, c.pos)
		if state == "boss" and not boss.is_empty() and boss.pos.distance_to(c.pos) < float(c.r) + boss.r:
			boss["acid_stacks"] = mini(5, int(boss.get("acid_stacks", 0)) + 1)
			boss["acid_t"] = 2.5
			damage_boss(dmg, c.pos, true)


func update_weapons(delta: float) -> void:
	update_triples(delta)
	update_fusions(delta)
	update_railgun(delta)
	update_new_weapons(delta)
	if ion_active():
		player.ion_tick -= delta
		if player.ion_tick <= 0.0:
			player.ion_tick = 0.1
			var n_beams = ion_beam_count()
			var frac = ion_beam_frac(n_beams)
			var width = [10.0, 23.0, 37.0, 52.0][clampi(player.ion - 1, 0, 3)] * maxf(0.55, 1.0 / sqrt(float(n_beams)))
			# Main-fire scaling: ship cannon mult + Rapid/fire-rate (sqrt, capped)
			var rate_mult = minf(2.0, sqrt(maxf(1.0, player.fire_rate / 8.0)))
			var tick_dmg = player.damage * float(player.get("ship_cannon_mult", 1.0)) * (0.55 + player.ion * 0.45) * frac * rate_mult
			var ion_hits: Array = []
			for bi in n_beams:
				var dir = Vector2.from_angle(player.angle + ion_beam_spread(bi, n_beams))
				for e in enemies.duplicate(): # 10Hz tick, snapshot vs kill-erase
					var rel: Vector2 = e.pos - player.pos
					var along = rel.dot(dir)
					if along > 0.0 and along < 760.0 and absf(rel.cross(dir)) < width + e.r:
						if randf() < 0.6:
							burst(e.pos, Color(0.68, 0.97, 1.0), 2, 140.0)
						if randf() < 0.22:
							impact_detail(e.pos, dir, Color(0.68, 0.97, 1.0), 0.6)
						ion_hits.append(e.pos)
						var crit_roll = randf() < float(player.crit)
						damage_enemy(e, tick_dmg * (float(player.crit_mult) if crit_roll else 1.0), false, true)
				if not boss.is_empty():
					var rel2: Vector2 = boss.pos - player.pos
					var along2 = rel2.dot(dir)
					if along2 > 0.0 and along2 < 760.0 and absf(rel2.cross(dir)) < width + boss.r:
						var bcrit = randf() < float(player.crit)
						damage_boss(tick_dmg * (float(player.crit_mult) if bcrit else 1.0), player.pos, true, bcrit, float(player.crit_mult) if bcrit else 1.0, Vector2.INF, dir)
			if (player.ion >= 4 or player.get("tempest", 0) > 0) and ion_hits.size() > 0:
				# LV4 / Tempest Beam: beam arcs jump from a struck rogue to a nearby one
				var arc_from: Vector2 = ion_hits[0]
				var arc_best = null
				var arc_bd = 190.0
				for other in enemies:
					var od: float = other.pos.distance_to(arc_from)
					if od > 1.0 and od < arc_bd:
						arc_bd = od
						arc_best = other
				if arc_best != null:
					add_arc(arc_from, arc_best.pos, Color(0.49, 0.98, 1.0), 5.5)
					damage_enemy(arc_best, player.damage * 0.9 * frac, true, true)
	if player.tesla > 0:
		# Tesla Shield: continuous shock ticks to EVERYTHING inside the bubble.
		var radius = tesla_radius()
		var slow_factor = tesla_slow_factor()
		tesla_slow_timer -= delta
		if tesla_slow_timer <= 0.0:
			tesla_slow_timer = 0.08 # slow refresh throttled, was every frame
			var rr = radius + 30.0
			for e in enemies:
				if float(e.get("grace", 0.0)) <= 0.0 and e.pos.distance_squared_to(player.pos) < rr * rr:
					e["tesla_slow_t"] = 0.16
					e["tesla_slow_factor"] = slow_factor
		tesla_ring_t -= delta
		if tesla_ring_t <= 0.0:
			tesla_ring_t = 0.28
			rings.append({"pos": player.pos, "r": 26.0, "grow": radius / 0.45, "life": 0.45, "max": 0.45, "color": Color(1.0, 0.62, 0.25, 0.65) if oc("tesla") else Color(0.0, 0.9, 1.0, 0.65)})
		player.tesla_timer -= delta
		if player.tesla_timer <= 0.0:
			player.tesla_timer = 0.25
			var targets: Array = []
			for e in enemies:
				if float(e.get("grace", 0.0)) <= 0.0 and e.pos.distance_squared_to(player.pos) < (radius + e.r) * (radius + e.r):
					targets.append(e)
			# no sort: arc chain order is cosmetic, sort comparator was
			# doing 2 sqrt distance calls per comparison
			var tick = tesla_tick_damage()
			var arc_from = player.pos
			var arc_count = 0
			for e in targets:
				if arc_count < 12:
					add_arc(arc_from, e.pos, Color(1.0, 0.62, 0.25) if oc("tesla") else Color(0.72, 0.45, 1.0), 5.5 if oc("tesla") else 2.8)
					burst(e.pos, Color(1.0, 0.82, 0.45) if oc("tesla") else Color(0.68, 0.97, 1.0), 3 if oc("tesla") else 2, 180.0)
					arc_from = e.pos
					arc_count += 1
				damage_enemy(e, tick, false, false)
			var boss_inside = state == "boss" and not boss.is_empty() and boss.pos.distance_to(player.pos) < radius + boss.r
			if boss_inside:
				add_arc(arc_from, boss.pos, Color(1.0, 0.62, 0.25) if oc("tesla") else Color(0.72, 0.45, 1.0), 6.0 if oc("tesla") else 3.2)
				burst(boss.pos, Color(0.68, 0.97, 1.0), 10, 220.0)
				damage_boss(tick, player.pos, true)
			if (targets.size() > 0 or boss_inside) and time - last_zap_sfx > 0.09:
				last_zap_sfx = time
				play_sfx_at(snd_zaps[randi() % snd_zaps.size()], -6.0 if oc("tesla") else -8.0, randf_range(1.15, 1.45) if oc("tesla") else randf_range(0.9, 1.15), player.pos)
	if player.seekers > 0:
		player.seeker_timer -= delta
		if player.seeker_timer <= 0.0:
			var slvl = clampi(effective_level("seeker"), 1, 4)
			player.seeker_timer = [0.9, 0.75, 0.6, 0.45][slvl - 1] * (0.55 if upgrades.get("solar", 0) > 0 else (0.7 if upgrades.get("homingsun", 0) > 0 or upgrades.get("skyfallswarm", 0) > 0 else 1.0))
			# precompute distances once; comparator reads pair[0]
			var foe_pairs: Array = []
			for e in enemies:
				if e.get("entered", true) and not e.get("dead", false):
					foe_pairs.append([e.pos.distance_squared_to(player.pos), e])
			foe_pairs.sort_custom(func(a, b): return a[0] < b[0])
			var sorted_foes: Array = []
			for pr in foe_pairs:
				sorted_foes.append(pr[1])
			# Nothing to lock: only top up the waiting pool, never stack
			# fresh volleys on top of it. Full volley the moment foes exist.
			var launch_n: int = player.seekers
			if sorted_foes.is_empty():
				var waiting_n := 0
				for ob in bullets:
					if ob.get("seeker", false) and not ob.get("flyoff", false):
						var ot = ob.get("target", null)
						if ot == null or ot.get("dead", false):
							waiting_n += 1
				launch_n = mini(player.seekers, maxi(0, SEEKER_WAIT_MAX - waiting_n))
				if launch_n <= 0:
					player.seeker_timer = 0.25 # pool full: hold fire, recheck soon
			if launch_n > 0:
				play_sfx_at(snd_launch, -3.5 if oc("seeker") else -5.0, randf_range(0.72, 0.85) if oc("seeker") else randf_range(0.95, 1.05), player.pos)
				flashes.append({"pos": player.pos + Vector2(0, -10), "r": 44.0, "life": 0.16, "max": 0.16, "color": Color(1.0, 0.7, 0.28)})
				burst(player.pos, Color(1.0, 0.7, 0.28), 18, 220.0)
				spawn_smoke(player.pos - Vector2.from_angle(player.angle) * 22.0, 3, 18.0)
				rings.append({"pos": player.pos, "r": 10.0, "grow": 260.0, "life": 0.24, "max": 0.24, "color": Color(1.0, 0.7, 0.28)})
			for i in launch_n:
				var tgt = null
				if not sorted_foes.is_empty():
					tgt = sorted_foes[i % sorted_foes.size()]
				bullets.append({
					"pos": player.pos, "vel": Vector2.from_angle(player.angle + randf_range(-0.7, 0.7)) * 260.0,
					"r": 9.5 if oc("seeker") else 6.0, "dmg": player.damage * (3.4 if oc("seeker") else 2.6) * (1.5 if upgrades.get("solar", 0) > 0 else (1.3 if upgrades.get("homingsun", 0) > 0 else 1.0)), "pierce": 0, "ricochet": 0,
					"life": 3.5, "hit": [], "seeker": true, "delay": float(i) * 0.07, "target": tgt, "wait_t": 0.0, "flyoff": false,
					"splash_r": [55.0, 70.0, 85.0, 120.0][slvl - 1] * (1.7 if upgrades.get("solar", 0) > 0 else 1.0), "splash_frac": 0.65,
				})
	if player.gravity > 0:
		player.gravity_timer -= delta
		if player.gravity_timer <= 0.0:
			player.gravity_timer = 3.2
			var center = player.pos + Vector2.from_angle(player.angle) * 240.0
			play_sfx(snd_gravity, -0.5 if oc("gravity") else -2.0, 0.78 if oc("gravity") else 1.0)
			vortices.append({"pos": center, "r": 265.0 if upgrades.get("gravity", 0) >= 4 else 215.0, "life": 1.25, "max": 1.25})
			rings.append({"pos": center, "r": 240.0, "grow": -230.0, "life": 1.1, "max": 1.1, "color": Color(0.49, 0.23, 0.93)})
			rings.append({"pos": player.pos, "r": 20.0, "grow": 900.0, "life": 0.5, "max": 0.5, "color": Color(0.7, 0.53, 1.0)})
			for e in enemies.duplicate():
				var d: float = e.pos.distance_to(center)
				if d < (285.0 if upgrades.get("gravity", 0) >= 4 else 230.0):
					e.pos = e.pos.lerp(center, 0.68 if upgrades.get("gravity", 0) >= 4 else 0.45)
					damage_enemy(e, player.damage * (1.2 + player.gravity), false, true)
	if player.drones > 0:
		player.drone_timer -= delta
		if player.drone_timer <= 0.0:
			player.drone_timer = 0.35 if upgrades.get("swarmsovereign", 0) > 0 else 0.55
			var drone_claimed: Array = [] # spread drones across targets
			for i in player.drones:
				var dp = drone_pos(i)
				if oc("drone"):
					burst(dp, Color(0.45, 1.0, 0.6), 3, 150.0)
				var target = nearest_enemy(dp, drone_claimed)
				if target == null:
					target = nearest_enemy(dp)
				else:
					drone_claimed.append(target)
				if target != null:
					if snd_drone_shot != null:
						play_sfx_at(snd_drone_shot, -7.0, randf_range(0.94, 1.08), dp)
					var a: float = (target.pos - dp).angle()
					beams.append({"from": dp, "to": dp + Vector2.from_angle(a) * 78.0, "life": 0.14, "max": 0.14, "color": Color(0.3, 0.85, 1.0)})
					# Dec 25: no drone muzzle-flash disc (read as stray blue dot following drone)
					bullets.append({
						"pos": dp, "vel": Vector2.from_angle(a) * 680.0, "r": 4.8 if oc("drone") else 3.5,
						"dmg": player.damage * (0.95 if oc("drone") else 0.8) * (1.4 if upgrades.get("swarmsovereign", 0) > 0 else 1.0) * float(player.get("ship_drone_mult", 1.0)), "pierce": 0, "ricochet": 0, "burn": upgrades.get("swarmsovereign", 0) > 0, "life": 1.2, "hit": [],
					})
					if player.drone_split > 0:
						bullets.append({
							"pos": dp, "vel": Vector2.from_angle(a + 0.16) * 680.0, "r": 4.8 if oc("drone") else 3.5,
							"dmg": player.damage * (0.95 if oc("drone") else 0.8) * (1.4 if upgrades.get("swarmsovereign", 0) > 0 else 1.0) * float(player.get("ship_drone_mult", 1.0)), "pierce": 0, "ricochet": 0, "burn": upgrades.get("swarmsovereign", 0) > 0, "life": 1.2, "hit": [],
						})

# ---------------------------------------------------------------- new roster weapons (Dec 23, 2026)
# Flak Cannon / Plasma Saw / Singularity Mines / Hullborer Hive +
# Scavenger budget / Detonator window. Params key off effective_level()
# so plain levels, fusion hybrids (hybrid level), Ascension-consumed
# components (LV3) and Overclock LV4 all drive the same tables.
func aoe_damage(pos: Vector2, radius: float, dmg: float, force_crit: bool = false, depth: int = 0, freeze: bool = false, allow_crit: bool = true, void_delete: bool = false) -> int:
	# One crit roll per explosion (not per enemy): readable, no floater spam.
	var total = dmg
	var aoe_crit = allow_crit and (force_crit or randf() < player.crit)
	if aoe_crit:
		total = dmg * player.crit_mult
		if not void_delete:
			starbursts.append({"pos": pos, "r": 10.0, "grow": 300.0, "life": 0.24, "max": 0.24, "color": Color(1.0, 0.82, 0.4)})
		add_floater(pos + Vector2(0, -20), "CRIT " + str(int(total * 10)), Color(0.85, 0.7, 1.0) if void_delete else Color(1.0, 0.82, 0.4), 22, 0.7)
		if time - last_crit_sfx > 0.18:
			last_crit_sfx = time
			play_sfx(snd_crit, -7.0)
	var hits = 0
	for e in enemies_near(pos, radius + 44.0).duplicate():
		if e.get("dead", false) or not e.get("entered", true) or float(e.get("grace", 0.0)) > 0.0:
			continue # spawn protection: no damage, no freeze
		if e.pos.distance_to(pos) < radius + e.r:
			hits += 1
			if freeze:
				e["tesla_slow_t"] = 1.6
				e["tesla_slow_factor"] = 0.35
			damage_enemy(e, total, true, true, depth, pos, void_delete)
	if not boss.is_empty() and state == "boss" and boss.pos.distance_to(pos) < radius + boss.r:
		hits += 1
		damage_boss(total, pos, false, aoe_crit, player.crit_mult)
	return hits


func cluster_target_pos(max_range: float, cluster_r: float, prefer_elite: bool = false):
	# Densest-cluster pick, throttled by weapon intervals (never per-frame).
	# Samples <=20 entered enemies, counts neighbours via the spatial hash.
	var entered: Array = []
	for e in enemies:
		if e.get("entered", true) and not e.get("dead", false) and float(e.get("grace", 0.0)) <= 0.0 and e.pos.distance_squared_to(player.pos) < max_range * max_range:
			entered.append(e)
	if entered.is_empty():
		return null
	if prefer_elite:
		var best_elite = null
		var bd = 1e18
		for e in entered:
			if e.get("elite", false) or e.get("reactor", false):
				var d: float = e.pos.distance_squared_to(player.pos)
				if d < bd:
					bd = d
					best_elite = e
		if best_elite != null:
			return best_elite.pos
	var stride = maxi(1, int(ceil(float(entered.size()) / 20.0)))
	var best_pos = entered[0].pos
	var best_n = -1
	var i = 0
	while i < entered.size():
		var c: Vector2 = entered[i].pos
		var n = 0
		for o in enemies_near(c, cluster_r + 44.0):
			if o.get("entered", true) and o.pos.distance_squared_to(c) < cluster_r * cluster_r:
				n += 1
		if n > best_n:
			best_n = n
			best_pos = c
		i += stride
	return best_pos


func flak_params() -> Dictionary:
	var lvl = clampi(effective_level("flak"), 1, 4)
	return {"lvl": lvl, "interval": [1.15, 1.0, 0.85, 0.65][lvl - 1],
		"shells": [1, 1, 2, 3][lvl - 1], "radius": [78.0, 95.0, 115.0, 150.0][lvl - 1],
		"dmg_mult": [3.2, 4.2, 5.2, 7.5][lvl - 1], "shrapnel": [6, 8, 10, 14][lvl - 1]}


func explode_flak(b: Dictionary) -> void:
	var radius: float = float(b.get("blast_r", 78.0))
	var bomblets = upgrades.get("clustersun", 0) > 0 or upgrades.get("minefield", 0) > 0 or upgrades.get("solar", 0) > 0 or upgrades.get("skyfall", 0) > 0
	if upgrades.get("solar", 0) > 0:
		radius *= 1.5
	var dmg = float(b.dmg)
	play_sfx_at(snd_nova, -5.0, randf_range(0.8, 0.95), b.pos)
	burst(b.pos, Color(1.0, 0.62, 0.25), 30, 380.0)
	burst(b.pos, Color(1.0, 0.82, 0.4), 16, 280.0)
	spawn_smoke(b.pos, 4, 40.0)
	flashes.append({"pos": b.pos, "r": radius * 0.55, "life": 0.13, "max": 0.13, "color": Color(1.0, 0.7, 0.28)})
	rings.append({"pos": b.pos, "r": 12.0, "grow": radius / 0.2, "life": 0.32, "max": 0.32, "color": Color(1.0, 0.62, 0.25)})
	explosion_detail(b.pos, radius, Color(1.0, 0.62, 0.25), 1.1)
	aoe_damage(b.pos, radius, dmg)
	# shrapnel cone along the shell's travel direction
	var base_a: float = b.vel.angle()
	var n_shrap: int = int(b.get("shrapnel_n", 6)) + (4 if bomblets else 0)
	for i in n_shrap:
		var a = base_a + randf_range(-0.85, 0.85)
		bullets.append({"pos": b.pos, "vel": Vector2.from_angle(a) * randf_range(540.0, 700.0),
			"r": 3.2, "dmg": player.damage * 0.55, "pierce": 0, "ricochet": player.ricochet,
			"life": 0.38, "hit": [], "shrapnel": true})
	if bomblets:
		for i in 4:
			var off = Vector2.from_angle(randf() * TAU) * randf_range(70.0, 125.0)
			pending_blasts.append({"pos": b.pos + off, "t": 0.18 + float(i) * 0.09,
				"radius": 62.0, "dmg": dmg * 0.45})


func saw_params() -> Dictionary:
	var lvl = clampi(effective_level("saw"), 1, 4)
	var buzz = upgrades.get("razorstorm", 0) > 0 or upgrades.get("grinderfield", 0) > 0
	# Tick is 0.12s (was 0.22): dmg_mult is PER TICK, so contact DPS =
	# 3.5x / 4.8x / 6.5x / 9.6x player.damage per blade (was 3.2/4.3/5.7/8.6)
	# — slightly stronger AND far smoother. Burn adds 1.2s of 35% tick DPS.
	return {"lvl": lvl, "count": [1, 1, 2, 2][lvl - 1] + (1 if buzz else 0),
		"orbit_r": [76.0, 86.0, 96.0, 114.0][lvl - 1] + (18.0 if buzz else 0.0),
		"orbit_speed": [3.0, 3.5, 4.0, 5.0][lvl - 1] * (1.45 if buzz else 1.0),
		"blade_r": [22.0, 25.0, 28.0, 36.0][lvl - 1] * (1.25 if buzz else 1.0),
		"dmg_mult": [0.42, 0.58, 0.78, 1.15][lvl - 1],
		"burn_dps_mult": [1.2, 1.7, 2.3, 3.4][lvl - 1]}


func saw_blade_pos(i: int, sp: Dictionary) -> Vector2:
	var a: float = player.saw_angle + TAU * float(i) / float(maxi(1, int(sp.count)))
	return player.pos + Vector2.from_angle(a) * float(sp.orbit_r)


func mine_params() -> Dictionary:
	var lvl = clampi(effective_level("singmines"), 1, 4)
	var fort = (upgrades.get("minefield", 0) > 0 or upgrades.get("grinderfield", 0) > 0 or upgrades.get("twinsing", 0) > 0)
	return {"lvl": lvl, "interval": [2.6, 2.2, 1.8, 1.3][lvl - 1] * (0.75 if fort else 1.0),
		"cap": [4, 5, 6, 8][lvl - 1], "pull_r": [130.0, 160.0, 195.0, 260.0][lvl - 1] * (1.9 if fort else 1.0),
		"pull_speed": [95.0, 120.0, 150.0, 205.0][lvl - 1] * (1.5 if fort else 1.0),
		"radius": [95.0, 115.0, 140.0, 185.0][lvl - 1] * (1.5 if fort else 1.0),
		"dmg_mult": [4.5, 6.0, 8.0, 12.0][lvl - 1] * (1.4 if fort else 1.0)}


func explode_mine(m: Dictionary, mp: Dictionary) -> void:
	play_sfx_at(snd_nova, -3.5, randf_range(0.62, 0.75), m.pos)
	duck_music(1.5)
	vortices.append({"pos": m.pos, "r": float(mp.pull_r) * 0.8, "life": 0.55, "max": 0.55})
	burst(m.pos, Color(0.78, 0.57, 1.0), 40, 400.0)
	burst(m.pos, Color(1.0, 0.82, 0.4), 18, 280.0)
	flashes.append({"pos": m.pos, "r": float(mp.radius) * 0.6, "life": 0.15, "max": 0.15, "color": Color(0.78, 0.57, 1.0)})
	rings.append({"pos": m.pos, "r": 14.0, "grow": float(mp.radius) / 0.22, "life": 0.36, "max": 0.36, "color": Color(0.78, 0.57, 1.0)})
	shake = maxf(shake, 4.0 if shake_on else 0.0)
	explosion_detail(m.pos, float(mp.radius), Color(0.78, 0.57, 1.0), 1.3)
	aoe_damage(m.pos, float(mp.radius), player.damage * float(mp.dmg_mult))



# --- Sub-Zero (Christopher, Dec 24: freezes and weakens ships, firing
# periodically). Ice shards home lightly to distinct ships. Chill stacks
# slow movement/fire cadence and weaken hull (+bonus damage taken, less
# contact damage dealt); 3 stacks freeze normal ships solid (5 for
# elite/mini/reactor, shorter), then freeze immunity prevents lock.
# Frozen ships shatter for bonus damage on a hard hit or death.
# Overshield: frost coats the bubble and chill builds, but weaken bonus
# applies only to hull after the shield breaks. Bosses never freeze:
# chill slows attack cadence (diminishing, max -28%) and weakens hull /
# the hit part; weak-point hits still pay their normal bonus.
# Balance vs base cannon 8x player.damage/s: direct shard DPS if every
# shard lands = 1.8/3.7/7.0/19.6x LV1-4, but shards spread across
# distinct targets and much of the value is control + weaken amplification
# for the rest of the build, so single-target LV1-3 stays below Ion.
func subzero_params() -> Dictionary:
	var lvl = clampi(effective_level("subzero"), 1, 4)
	var storm = upgrades.get("cryostorm", 0) > 0
	return {"lvl": lvl, "interval": [1.65, 1.45, 1.25, 0.95][lvl - 1] * (0.85 if storm else 1.0),
		"shards": [2, 3, 4, 6][lvl - 1] + (2 if storm else 0),
		"dmg_mult": [1.5, 1.8, 2.2, 3.1][lvl - 1],
		"freeze": [1.4, 1.8, 2.2, 2.8][lvl - 1] + (0.4 if storm else 0.0), "boss_freeze": [0.35, 0.45, 0.55, 0.75][lvl - 1],
		"weaken": [0.12, 0.16, 0.20, 0.28][lvl - 1] + (0.06 if storm else 0.0),
		"weaken_dur": [3.5, 4.0, 4.5, 5.5][lvl - 1],
		"chill_dur": [3.4, 3.8, 4.2, 5.0][lvl - 1]}


func cryo_freeze_threshold(e: Dictionary) -> int:
	# Christopher Dec 25: Sub-Zero freezes enemies in place on hit.
	# Normal ships freeze from one shard; tough ships need a second.
	if e.type == "carrier":
		return 3
	if e.get("elite", false) or e.get("mini", false) or e.get("reactor", false):
		return 2
	return 1


func apply_cryo_enemy(e: Dictionary, stacks: int = 1) -> void:
	if e.get("dead", false) or not e.get("entered", true) or float(e.get("grace", 0.0)) > 0.0:
		return
	var cp = subzero_params()
	e["cryo_t"] = float(cp.chill_dur)
	e["weaken_t"] = float(cp.weaken_dur)
	e["weaken_pct"] = maxf(float(e.get("weaken_pct", 0.0)), float(cp.weaken))
	var threshold = cryo_freeze_threshold(e)
	var cap = threshold if float(e.get("cryo_immune_t", 0.0)) <= 0.0 else threshold - 1
	e["cryo_stacks"] = mini(cap, int(e.get("cryo_stacks", 0)) + stacks)
	burst(e.pos, Color(0.68, 0.97, 1.0), 7, 210.0)
	if int(e.cryo_stacks) >= threshold and float(e.get("frozen_t", 0.0)) <= 0.0 and float(e.get("cryo_immune_t", 0.0)) <= 0.0:
		var dur = float(cp.freeze)
		if threshold >= 2:
			dur *= 0.55
		if e.type == "carrier":
			dur *= 0.8
		e["frozen_t"] = dur
		e["cryo_fresh_t"] = 0.35 # freezing hit itself does not shatter
		e["cryo_immune_t"] = dur + 2.4 # diminishing: no permanent freeze lock
		e["cryo_stacks"] = 0
		e.vel = Vector2.ZERO
		rings.append({"pos": e.pos, "r": e.r + 4.0, "grow": 300.0, "life": 0.34, "max": 0.34, "color": Color(0.68, 0.97, 1.0)})
		spawn_debris(e.pos, Color(0.68, 0.97, 1.0), 7, 220.0)
		add_floater(e.pos + Vector2(0, -e.r - 18), "FROZEN!", Color(0.68, 0.97, 1.0), 16, 0.9)
		if player.get("subzero_sfx_t", 0.0) <= 0.0:
			player.subzero_sfx_t = 0.22
			play_sfx_at(snd_subzero, -6.0, randf_range(0.82, 0.95), e.pos)


func cryo_shatter_enemy(e: Dictionary, killed: bool = false, silent: bool = false) -> float:
	# Returns bonus hull damage for a hard hit; on kill, damages/chills
	# neighbours instead. Cryo Storm shatters bigger and chills wider.
	var cp = subzero_params()
	var storm = upgrades.get("cryostorm", 0) > 0
	if silent: # Void Needle deletion: keep the bonus, skip shatter FX/AoE
		return player.damage * (1.4 + 0.35 * float(cp.lvl)) * (1.35 if storm else 1.0)
	var radius = 118.0 if storm else 82.0
	burst(e.pos, Color(0.85, 0.98, 1.0), 26, 360.0)
	spawn_debris(e.pos, Color(0.68, 0.97, 1.0), 12, 320.0)
	rings.append({"pos": e.pos, "r": e.r + 6.0, "grow": radius / 0.22, "life": 0.34, "max": 0.34, "color": Color(0.68, 0.97, 1.0)})
	add_floater(e.pos + Vector2(0, -e.r - 20), "SHATTER!", Color(0.85, 0.98, 1.0), 17, 0.95)
	play_sfx_at(snd_subzero, -4.5, randf_range(1.15, 1.35), e.pos)
	# Ice shards fly out: AoE damage + freeze, kills chain the shatter.
	for i in 8:
		var sa = TAU * float(i) / 8.0 + float(e.get("seed", 0.0))
		bullets.append({"pos": e.pos, "vel": Vector2.from_angle(sa) * 520.0, "r": 5.5,
			"dmg": player.damage * (1.2 if killed else 0.9), "pierce": 1, "ricochet": 0,
			"life": 0.42, "hit": [e], "cryo": true, "shatter_shard": true})
	for other in enemies_near(e.pos, radius + 44.0).duplicate():
		if other == e or other.get("dead", false) or not other.get("entered", true):
			continue
		if other.pos.distance_to(e.pos) < radius + other.r:
			apply_cryo_enemy(other, 2 if storm else 1)
			damage_enemy(other, player.damage * (1.5 if storm else 1.1) * (1.35 if killed else 1.0), true, false, 1, e.pos)
	return player.damage * (1.4 + 0.35 * float(cp.lvl)) * (1.35 if storm else 1.0)


func apply_cryo_boss(hit_pos: Vector2) -> void:
	if boss.is_empty() or state != "boss":
		return
	var cp = subzero_params()
	boss["cryo_t"] = float(cp.chill_dur)
	boss["weaken_t"] = float(cp.weaken_dur)
	boss["weaken_pct"] = maxf(float(boss.get("weaken_pct", 0.0)), float(cp.weaken))
	# Diminishing chill: stacks decay with cryo_t, cadence factor caps.
	boss["cryo_stacks"] = mini(8, int(boss.get("cryo_stacks", 0)) + 1)
	# Bosses resist: brief full stop only, then immunity prevents lock.
	if float(boss.get("frozen_t", 0.0)) <= 0.0 and float(boss.get("cryo_immune_t", 0.0)) <= 0.0 and int(boss.cryo_stacks) >= 3:
		boss["frozen_t"] = float(cp.boss_freeze)
		boss["cryo_fresh_t"] = 0.35
		boss["cryo_immune_t"] = float(cp.boss_freeze) + 4.0
		boss["cryo_stacks"] = 0
		add_floater(boss.pos + Vector2(0, -float(boss.r) - 24), "FROZEN!", Color(0.68, 0.97, 1.0), 18, 0.9)
	# Frost the hit part too, so part breaks/weak points benefit.
	var best_part: Dictionary = {}
	var best_d = 1e9
	for part in boss.get("parts", []):
		if bool(part.broken):
			continue
		var pd = hit_pos.distance_to(boss_part_pos(part))
		if pd < float(part.r) + 18.0 and pd < best_d:
			best_d = pd
			best_part = part
	if not best_part.is_empty():
		best_part["cryo_stacks"] = mini(8, int(best_part.get("cryo_stacks", 0)) + 1)
		best_part["cryo_t"] = float(cp.chill_dur)
		best_part["weaken_t"] = float(cp.weaken_dur)
		best_part["weaken_pct"] = maxf(float(best_part.get("weaken_pct", 0.0)), float(cp.weaken))
		burst(boss_part_pos(best_part), Color(0.68, 0.97, 1.0), 8, 220.0)
	else:
		burst(hit_pos, Color(0.68, 0.97, 1.0), 7, 210.0)


# --- Lancer CRYO BOMB (Christopher, Dec 24: replaces Lancefall).
# Aimed area blast, two beats: freeze/weaken now, shatter 0.55s later.
# Weak ships (not elite/mini/reactor/carrier) freeze solid and shatter
# dead (+1 bonus shard each). Tough ships are NOT frozen: max chill
# stacks, +50% hull damage taken for 6s, overshield brittle (60%
# stripped). Boss: max chill (attack cadence -28% cap), +50% weaken
# on hull + every unbroken part for 6s, overshield halved, weak direct
# chip only — the weaken window is the payoff, not the blast. Weaken
# also makes boss armor brittle: budget refills faster (update_boss).
# Sub-Zero synergy: bomb applies max chill, so shards keep the window
# rolling and can tip a tough ship into a brief freeze.
const CRYO_BOMB_R := 320.0
const CRYO_BOMB_WEAKEN := 0.50
const CRYO_BOMB_DUR := 6.0


func cryo_bomb_tough(e: Dictionary) -> bool:
	return e.get("elite", false) or e.get("mini", false) or e.get("reactor", false) or e.type == "carrier"


func cryo_bomb_weaken_enemy(e: Dictionary) -> void:
	e["cryo_t"] = maxf(float(e.get("cryo_t", 0.0)), CRYO_BOMB_DUR)
	e["weaken_t"] = maxf(float(e.get("weaken_t", 0.0)), CRYO_BOMB_DUR)
	e["weaken_pct"] = maxf(float(e.get("weaken_pct", 0.0)), CRYO_BOMB_WEAKEN)
	e["cryo_stacks"] = cryo_freeze_threshold(e) # max chill: full slow
	e.vel = Vector2.ZERO
	burst(e.pos, Color(0.68, 0.97, 1.0), 14, 260.0)
	spawn_debris(e.pos, Color(0.68, 0.97, 1.0), 8, 240.0)
	if float(e.get("shield_hp", 0.0)) > 0.0:
		e["shield_hp"] = float(e["shield_hp"]) * 0.4 # brittle overshield
		e["shield_flash"] = 1.0
		add_floater(e.pos + Vector2(0, -e.r - 30), "BRITTLE SHIELD!", Color(0.68, 0.97, 1.0), 15, 1.0)
	add_floater(e.pos + Vector2(0, -e.r - 16), "WEAKENED +50%", Color(0.68, 0.97, 1.0), 16, 1.2)


func cryo_bomb_detonate(center: Vector2) -> void:
	# Beat 1: ice dome erupts, weak freeze solid, tough weaken.
	special_flash(Color(0.68, 0.97, 1.0))
	rings.append({"pos": center, "r": 30.0, "grow": CRYO_BOMB_R / 0.22, "life": 0.5, "max": 0.5, "color": Color(0.68, 0.97, 1.0)})
	rings.append({"pos": center, "r": 12.0, "grow": CRYO_BOMB_R / 0.34, "life": 0.65, "max": 0.65, "color": Color.WHITE})
	starbursts.append({"pos": center, "r": 26.0, "grow": 900.0, "life": 0.42, "max": 0.42, "color": Color(0.85, 0.98, 1.0)})
	burst(center, Color(0.68, 0.97, 1.0), 70, 560.0)
	burst(center, Color.WHITE, 36, 380.0)
	spawn_debris(center, Color(0.68, 0.97, 1.0), 26, 460.0)
	spawn_embers(center, 20, Color(0.68, 0.97, 1.0))
	if snd_subzero != null:
		play_sfx_at(snd_subzero, -2.0, 0.55, center, 4) # deep freeze crack
	var frozen_n = 0
	for e in enemies.duplicate():
		if e.get("dead", false) or not e.get("entered", true) or float(e.get("grace", 0.0)) > 0.0:
			continue
		if e.pos.distance_to(center) > CRYO_BOMB_R + e.r:
			continue
		if cryo_bomb_tough(e):
			cryo_bomb_weaken_enemy(e)
			# Direct damage is the small part; weaken window is the payoff.
			# Amounts are pre-weaken: damage_enemy applies the +50%.
			if e.get("elite", false) and not e.get("mini", false) and not e.get("reactor", false):
				damage_enemy(e, e.max_hp * 0.30, false, true)
			else:
				damage_enemy(e, e.max_hp * 0.055, false, true)
		else:
			e["frozen_t"] = maxf(float(e.get("frozen_t", 0.0)), 1.1)
			e["cryo_immune_t"] = maxf(float(e.get("cryo_immune_t", 0.0)), 3.5)
			e["cryo_stacks"] = 0
			e["cryo_t"] = maxf(float(e.get("cryo_t", 0.0)), CRYO_BOMB_DUR)
			e["weaken_t"] = maxf(float(e.get("weaken_t", 0.0)), CRYO_BOMB_DUR)
			e["weaken_pct"] = maxf(float(e.get("weaken_pct", 0.0)), CRYO_BOMB_WEAKEN)
			e.vel = Vector2.ZERO
			frozen_n += 1
			burst(e.pos, Color(0.85, 0.98, 1.0), 12, 240.0)
			spawn_debris(e.pos, Color(0.68, 0.97, 1.0), 6, 200.0)
	if frozen_n > 0:
		add_floater(center + Vector2(0, -70), "FROZEN x%d" % frozen_n, Color(0.68, 0.97, 1.0), 18, 1.1)
	if not boss.is_empty() and state == "boss" and boss.pos.distance_to(center) < CRYO_BOMB_R + boss.r:
		boss["cryo_stacks"] = 8 # max chill: attack cadence at the -28% cap
		boss["cryo_t"] = maxf(float(boss.get("cryo_t", 0.0)), CRYO_BOMB_DUR)
		boss["weaken_t"] = maxf(float(boss.get("weaken_t", 0.0)), CRYO_BOMB_DUR)
		boss["weaken_pct"] = maxf(float(boss.get("weaken_pct", 0.0)), CRYO_BOMB_WEAKEN)
		for part in boss.get("parts", []):
			if bool(part.broken):
				continue
			part["cryo_stacks"] = 8
			part["cryo_t"] = maxf(float(part.get("cryo_t", 0.0)), CRYO_BOMB_DUR)
			part["weaken_t"] = maxf(float(part.get("weaken_t", 0.0)), CRYO_BOMB_DUR)
			part["weaken_pct"] = maxf(float(part.get("weaken_pct", 0.0)), CRYO_BOMB_WEAKEN)
			burst(boss_part_pos(part), Color(0.68, 0.97, 1.0), 12, 260.0)
		burst(boss.pos, Color(0.68, 0.97, 1.0), 40, 420.0)
		add_floater(boss.pos + Vector2(0, -104), "CRYO WEAKENED +50% — HIT HIM NOW!", Color(0.68, 0.97, 1.0), 18, 1.6)
		special_boss_chip(0.012) # weak direct damage by design
	cryo_bombs.append({"pos": center, "t": 0.55, "radius": CRYO_BOMB_R})


func cryo_bomb_shatter(center: Vector2) -> void:
	# Beat 2: frozen weak ships shatter dead; brittle shields break first.
	rings.append({"pos": center, "r": CRYO_BOMB_R * 0.55, "grow": CRYO_BOMB_R / 0.16, "life": 0.4, "max": 0.4, "color": Color(0.85, 0.98, 1.0)})
	starbursts.append({"pos": center, "r": 20.0, "grow": 1100.0, "life": 0.36, "max": 0.36, "color": Color(0.85, 0.98, 1.0)})
	burst(center, Color(0.85, 0.98, 1.0), 60, 640.0)
	spawn_debris(center, Color(0.68, 0.97, 1.0), 30, 520.0)
	add_shake(7.0)
	add_hitstop(0.045, 0.45)
	if snd_subzero != null:
		play_sfx_at(snd_subzero, -1.5, 1.3, center, 4) # shatter crackle
	var shattered = 0
	for e in enemies.duplicate():
		if e.get("dead", false) or cryo_bomb_tough(e):
			continue
		if float(e.get("frozen_t", 0.0)) <= 0.0:
			continue
		if e.pos.distance_to(center) > CRYO_BOMB_R + e.r:
			continue
		shattered += 1
		if float(e.get("shield_hp", 0.0)) > 0.0:
			# Brittle overshield shatters first; overflow is discarded by
			# the shield rule, so the kill lands as its own hit.
			damage_enemy(e, float(e["shield_hp"]), false, true)
		if not e.get("dead", false):
			damage_enemy(e, 99999.0, false) # frozen kill: neighbours shatter-chill
	if shattered > 0:
		shards += shattered # bonus salvage shard per shattered ship
		add_floater(center + Vector2(0, -52), "SHATTERED x%d  +%d◆" % [shattered, shattered], Color(0.85, 0.98, 1.0), 18, 1.3)


func update_cryo_bombs(delta: float) -> void:
	for i in range(cryo_bombs.size() - 1, -1, -1):
		if i >= cryo_bombs.size():
			continue # array cleared/filtered mid-iteration (boss death, special, repulser)
		var cb = cryo_bombs[i]
		cb.t = float(cb.t) - delta
		if float(cb.t) <= 0.0:
			cryo_bombs.remove_at(i)
			cryo_bomb_shatter(cb.pos)


func boss_chill_factor() -> float:
	if boss.is_empty():
		return 1.0
	var factor = 1.0
	if float(boss.get("cryo_t", 0.0)) > 0.0:
		factor *= 1.0 - minf(0.28, float(int(boss.get("cryo_stacks", 0))) * 0.035)
	if float(boss.get("lancer_slow_t", 0.0)) > 0.0:
		factor *= 0.88 # Lancer bolt slow, boss-reduced
	return maxf(0.62, factor)


func tick_boss_cryo(delta: float) -> void:
	if boss.is_empty():
		return
	boss["frozen_t"] = maxf(0.0, float(boss.get("frozen_t", 0.0)) - delta)
	boss["cryo_fresh_t"] = maxf(0.0, float(boss.get("cryo_fresh_t", 0.0)) - delta)
	boss["cryo_immune_t"] = maxf(0.0, float(boss.get("cryo_immune_t", 0.0)) - delta)
	boss["cryo_t"] = maxf(0.0, float(boss.get("cryo_t", 0.0)) - delta)
	boss["lancer_slow_t"] = maxf(0.0, float(boss.get("lancer_slow_t", 0.0)) - delta)
	boss["weaken_t"] = maxf(0.0, float(boss.get("weaken_t", 0.0)) - delta)
	if float(boss.cryo_t) <= 0.0:
		boss["cryo_stacks"] = 0
	if float(boss.weaken_t) <= 0.0:
		boss["weaken_pct"] = 0.0
	for part in boss.get("parts", []):
		part["cryo_t"] = maxf(0.0, float(part.get("cryo_t", 0.0)) - delta)
		part["weaken_t"] = maxf(0.0, float(part.get("weaken_t", 0.0)) - delta)
		if float(part.cryo_t) <= 0.0:
			part["cryo_stacks"] = 0
		if float(part.weaken_t) <= 0.0:
			part["weaken_pct"] = 0.0


func update_subzero(delta: float) -> void:
	player.subzero_sfx_t = maxf(0.0, float(player.get("subzero_sfx_t", 0.0)) - delta)
	if effective_level("subzero") <= 0:
		return
	player.subzero_timer -= delta
	if player.subzero_timer > 0.0:
		return
	var cp = subzero_params()
	player.subzero_timer = float(cp.interval)
	# Distinct targets first (spread the chill), nearest within range.
	var targets: Array = []
	for e in enemies:
		if e.get("dead", false) or not e.get("entered", true) or float(e.get("grace", 0.0)) > 0.0:
			continue
		if e.pos.distance_to(player.pos) < 780.0:
			targets.append(e)
	targets.sort_custom(func(a, b): return a.pos.distance_squared_to(player.pos) < b.pos.distance_squared_to(player.pos))
	var shards = int(cp.shards)
	var boss_shards = 0
	if state == "boss" and not boss.is_empty():
		boss_shards = maxi(1, shards / 2) if targets.is_empty() else shards / 3
	var made = 0
	for i in shards:
		var to_boss = i < boss_shards
		var target = null
		if not to_boss:
			if i - boss_shards < targets.size():
				target = targets[i - boss_shards]
			elif state == "boss" and not boss.is_empty():
				to_boss = true
			else:
				continue
		var dest = boss_weak_pos() if to_boss else target.pos
		var a = (dest - player.pos).angle() + randf_range(-0.05, 0.05)
		var from = player.pos + Vector2.from_angle(player.angle) * 24.0
		bullets.append({"pos": from, "vel": Vector2.from_angle(a) * 640.0,
			"r": 6.5, "dmg": player.damage * float(cp.dmg_mult), "pierce": 0, "ricochet": 0,
			"life": 1.45, "hit": [], "cryo": true, "target": target, "cryo_boss": to_boss})
		made += 1
	if made > 0:
		burst(player.pos + Vector2.from_angle(player.angle) * 28.0, Color(0.68, 0.97, 1.0), 7, 190.0)
		if player.subzero_sfx_t <= 0.0:
			player.subzero_sfx_t = 0.3
			play_sfx_at(snd_subzero, -7.0, randf_range(0.95, 1.12), player.pos)


# --- Black Hole (Christopher, Dec 24: gravity delete; Ball x Pit
# Black Hole inspired). Slow round in aim direction, pulls ENEMIES
# only (never player movement), deletes first normal ship touched.
# Balance: cd 7/6/5/4s LV1-4, deletes 1/1/2/3, pull r 170/200/235/285.
# Spectacle/control pick: value is deletion + grouping for AoE, not
# sustained DPS. Elites/mini/carrier resist: huge damage, no delete.
func blackhole_params() -> Dictionary:
	var lvl = clampi(effective_level("blackhole"), 1, 4)
	var twin = upgrades.get("twinsing", 0) > 0
	return {"lvl": lvl, "interval": [7.0, 6.0, 5.0, 4.0][lvl - 1] * (0.75 if twin else 1.0),
		"pull_r": [170.0, 200.0, 235.0, 285.0][lvl - 1] + (60.0 if twin else 0.0),
		"pull_speed": [260.0, 320.0, 390.0, 500.0][lvl - 1] * (1.25 if twin else 1.0),
		"deletes": [1, 1, 2, 3][lvl - 1] + (1 if twin else 0),
		"core_r": [18.0, 21.0, 25.0, 30.0][lvl - 1],
		"resist_mult": [20.0, 26.0, 34.0, 48.0][lvl - 1],
		"boss_mult": [14.0, 18.0, 24.0, 34.0][lvl - 1]}


func blackhole_implode(pos: Vector2, big: bool = false) -> void:
	# Implosion ceremony: matter streaks INWARD, ring collapses, sub drop.
	vortices.append({"pos": pos, "r": 130.0 if big else 90.0, "life": 0.55, "max": 0.55})
	rings.append({"pos": pos, "r": 90.0 if big else 64.0, "grow": -260.0 if big else -190.0, "life": 0.32, "max": 0.32, "color": Color(0.78, 0.57, 1.0)})
	flashes.append({"pos": pos, "r": 46.0 if big else 32.0, "life": 0.13, "max": 0.13, "color": Color(0.62, 0.4, 1.0)})
	spawn_debris(pos, Color(0.78, 0.57, 1.0), 14 if big else 9, 300.0)
	spawn_embers(pos, 16 if big else 10, Color(1.0, 0.82, 0.4))
	add_shake(7.0 if big else 4.5)
	add_hitstop(0.05, 0.6)
	play_sfx_at(snd_blackhole, -2.0 if big else -4.0, randf_range(0.85, 1.0), pos, 2)
	duck_music(3.0 if big else 1.8)


func update_black_holes(delta: float) -> void:
	if effective_level("blackhole") > 0:
		player.blackhole_timer -= delta
		if player.blackhole_timer <= 0.0 and black_holes.size() < 3:
			var bp = blackhole_params()
			player.blackhole_timer = float(bp.interval)
			var dir = Vector2.from_angle(player.angle)
			black_holes.append({"pos": player.pos + dir * 30.0, "vel": dir * 300.0,
				"life": 3.4, "deletes": int(bp.deletes), "seed": randf() * TAU})
			burst(player.pos + dir * 34.0, Color(0.78, 0.57, 1.0), 12, 220.0)
			play_sfx_at(snd_blackhole, -6.0, randf_range(1.1, 1.25), player.pos)
	elif not black_holes.is_empty():
		black_holes.clear() # sacrificed/fused away
	if black_holes.is_empty():
		return
	var bp2 = blackhole_params()
	for hi in range(black_holes.size() - 1, -1, -1):
		if hi >= black_holes.size():
			continue # array cleared/filtered mid-iteration (boss death, special, repulser)
		var h = black_holes[hi]
		h.life = float(h.life) - delta
		h.pos += h.vel * delta
		# Pull enemies only — player movement is never touched.
		for e in enemies_near(h.pos, float(bp2.pull_r) + 44.0):
			if e.get("dead", false) or not e.get("entered", true) or float(e.get("grace", 0.0)) > 0.0:
				continue
			var d = e.pos.distance_to(h.pos)
			if d < float(bp2.pull_r) + e.r and d > 1.0:
				var resist = 0.35 if (e.get("mini", false) or e.get("reactor", false) or e.type == "carrier") else 1.0
				var strength: float = bp2.pull_speed * resist * (1.15 - 0.55 * clampf(d / float(bp2.pull_r), 0.0, 1.0))
				e["kb"] = (h.pos - e.pos).normalized() * strength
		if particles.size() < particle_cap() and randf() < 0.85:
			var sa = randf() * TAU
			var sp = h.pos + Vector2.from_angle(sa) * randf_range(46.0, 84.0)
			var pp = mk_particle(sp, (h.pos - sp).normalized() * randf_range(160.0, 260.0) + Vector2.from_angle(sa + PI / 2.0) * 90.0,
				Color(1.0, 0.82, 0.4) if randf() < 0.4 else Color(0.78, 0.57, 1.0), 0.4)
			pp.r = randf_range(1.8, 3.4)
			add_particle(pp)
		var consumed = false
		# Boss contact: heavy chunk, weak-point bonus via hit_pos, escorts pulled above.
		if state == "boss" and not boss.is_empty() and boss_bullet_hit(h.pos, float(bp2.core_r)):
			blackhole_implode(h.pos, true)
			add_floater(h.pos + Vector2(0, -44), "GRAVITY CRUSH!", Color(0.85, 0.72, 1.0), 18, 1.1)
			damage_boss(player.damage * float(bp2.boss_mult), h.pos, false, false, 1.0, h.pos)
			consumed = true
		else:
			for e in enemies_near(h.pos, float(bp2.core_r) + 44.0).duplicate():
				if e.get("dead", false) or not e.get("entered", true) or float(e.get("grace", 0.0)) > 0.0:
					continue
				if h.pos.distance_to(e.pos) > float(bp2.core_r) + e.r:
					continue
				if e.get("elite", false) or e.get("mini", false) or e.get("reactor", false) or e.type == "carrier":
					# Resists deletion: huge damage instead, round spent.
					blackhole_implode(e.pos, true)
					add_floater(e.pos + Vector2(0, -e.r - 20), "RESISTED — CRUSHED!", Color(0.85, 0.72, 1.0), 16, 1.0)
					if float(e.get("shield_hp", 0.0)) > 0.0:
						e["shield_hp"] = 0.0
						e["vuln_t"] = 3.0
					damage_enemy(e, player.damage * float(bp2.resist_mult), false, true, 0, h.pos)
					consumed = true
					break
				# Normal ship: deleted outright, overshield and all.
				blackhole_implode(e.pos)
				add_floater(e.pos + Vector2(0, -e.r - 20), "DELETED!", Color(0.85, 0.72, 1.0), 18, 1.0)
				e["shield_hp"] = 0.0
				damage_enemy(e, 99999.0, false, false, 0, h.pos)
				h.deletes = int(h.deletes) - 1
				if int(h.deletes) <= 0:
					consumed = true
				break
		if consumed or float(h.life) <= 0.0 or h.pos.y < -80.0 or h.pos.y > WORLD_H + 80.0 or h.pos.x < -180.0 or h.pos.x > W + 180.0:
			if not consumed and float(h.life) <= 0.0:
				blackhole_implode(h.pos) # fizzles out with a final collapse
			black_holes.remove_at(hi)



const BH_CHARGE_T = 1.1 # firing telegraph window before a Black Hole round
func blackhole_charge_frac() -> float:
	# 0 = not charging; >0 grows to 1 at the moment of firing.
	if effective_level("blackhole") <= 0 or black_holes.size() >= 3:
		return 0.0
	if state not in ["playing", "boss", "warning"]:
		return 0.0
	var bt = float(player.get("blackhole_timer", 99.0))
	if bt > BH_CHARGE_T or bt <= 0.0:
		return 0.0
	return clampf(1.0 - bt / BH_CHARGE_T, 0.02, 1.0)

func draw_blackhole_charge(ci) -> void:
	# Dec 25 (Christopher): Black Hole needs a firing indicator like
	# Nova Blaster — growing vortex at the nose, spiral matter
	# streaking in, progress ring closing. Visual only; flight untouched.
	var frac = blackhole_charge_frac()
	if frac <= 0.0:
		return
	var bp = blackhole_params()
	var cr = float(bp.core_r) * lerpf(0.3, 1.0, frac)
	var dir = Vector2.from_angle(player.angle)
	var nose = player.pos + dir * (34.0 + cr * 0.4)
	var spin = time * lerpf(2.0, 7.0, frac)
	glow_disc(ci, nose, cr * 3.2, PURPLE, lerpf(0.2, 0.6, frac))
	if quality < 2:
		for sk in 6:
			var sa = spin + TAU * float(sk) / 6.0
			var spts = PackedVector2Array()
			for step in 5:
				var st = float(step) / 4.0
				spts.append(nose + Vector2.from_angle(sa + st * 1.2) * lerpf(cr * 3.4, cr * 1.05, st))
			ci.draw_polyline(spts, Color(1.0, 0.82, 0.4, 0.35 + 0.4 * frac) if sk % 2 == 0 else Color(0.85, 0.72, 1.0, 0.4 + 0.4 * frac), 2.0, true)
	for ring_i in 2:
		var acc = ellipse_pts(nose, cr * (2.4 - ring_i * 0.5), cr * (0.9 - ring_i * 0.2), -0.35 + ring_i * 0.4, 40)
		acc.append(acc[0])
		ci.draw_polyline(acc, Color(GOLD, 0.35 + 0.55 * frac) if ring_i == 1 else Color(0.78, 0.57, 1.0, 0.35 + 0.55 * frac), 2.6, true)
	# progress ring: closes exactly as the round fires
	ci.draw_arc(nose, cr * 2.9, -PI / 2.0, -PI / 2.0 + TAU * frac, 48, Color(0.91, 0.84, 1.0, 0.9), 3.2, true)
	if frac > 0.85 and int(time * 18.0) % 2 == 0:
		ci.draw_arc(nose, cr * 1.15, 0, TAU, 36, Color.WHITE, 2.6, true)

func draw_black_holes(ci) -> void:
	for h in black_holes:
		if not on_screen(h.pos, 160.0):
			continue
		var bp = blackhole_params()
		var cr = float(bp.core_r)
		var spin = time * 3.2 + float(h.seed)
		# lensing glow + pull-radius hint
		glow_disc(ci, h.pos, cr * 3.4, PURPLE, 0.55)
		ci.draw_arc(h.pos, float(bp.pull_r), spin * 0.4, spin * 0.4 + PI * 1.25, 48, Color(0.78, 0.57, 1.0, 0.16), 2.0, true)
		# debris spiral streaking inward
		if quality < 2:
			for sk in 7:
				var sa = spin + TAU * float(sk) / 7.0
				var spts = PackedVector2Array()
				for step in 5:
					var st = float(step) / 4.0
					spts.append(h.pos + Vector2.from_angle(sa + st * 1.1) * lerpf(cr * 3.1, cr * 1.05, st))
				ci.draw_polyline(spts, Color(1.0, 0.82, 0.4, 0.5) if sk % 2 == 0 else Color(0.85, 0.72, 1.0, 0.55), 2.2, true)
		# accretion rings (tilted ellipses, gold + violet)
		for ring_i in 3:
			var acc = ellipse_pts(h.pos, cr * (2.5 - ring_i * 0.42), cr * (0.95 - ring_i * 0.16), -0.35 + ring_i * 0.4 + sin(spin * 0.5) * 0.12, 44)
			acc.append(acc[0])
			ci.draw_polyline(acc, GOLD if ring_i == 1 else Color(0.78, 0.57, 1.0), 3.4 - ring_i * 0.6, true)
		# photon rim over the painted vortex (normal layer)
		ci.draw_arc(h.pos, cr, spin, spin + PI * 1.6, 40, Color(0.91, 0.84, 1.0), 3.0, true)
		for dk in 6:
			var da = spin * 1.7 + TAU * float(dk) / 6.0
			ci.draw_circle(h.pos + Vector2(cos(da) * cr * 1.9, sin(da) * cr * 0.75), 2.8, Color.WHITE)



# --- Hullborer Hive (Christopher, Dec 24: little drone bugs that attack
# the hull causing DoT; Ball x Pit Brood Mother/Leech inspired).
# Balance vs base cannon 8x player.damage/s: per-bug chew DPS
# 0.55/0.70/0.85/1.20x, volleys 2/3/4/6 every 2.6/2.3/2.0/1.6s,
# latch 4.0/4.5/5.0/6.0s, host stack cap 4/5/6/8. Ramp weapon:
# weak instant burst, strong sustained + spread; boss bugs latch
# parts (weak-point synergy) and chew overshield before hull.
func hullborer_params() -> Dictionary:
	var lvl = clampi(effective_level("hullborer"), 1, 4)
	var escort = upgrades.get("skyfallswarm", 0) > 0
	return {"lvl": lvl, "interval": [2.6, 2.3, 2.0, 1.6][lvl - 1],
		"count": [2, 3, 4, 6][lvl - 1] + (2 if escort else 0),
		"dps_mult": [0.55, 0.70, 0.85, 1.20][lvl - 1],
		"latch": [4.0, 4.5, 5.0, 6.0][lvl - 1],
		"stack": [4, 5, 6, 8][lvl - 1],
		"cap": [40, 52, 64, 84][lvl - 1]}


func bugs_on_enemy(e: Dictionary) -> int:
	var n = 0
	for b in hull_bugs:
		if b.get("target", null) == e and str(b.state) in ["fly", "latch"]:
			n += 1
	return n


func bugs_on_boss_part(part_id: String) -> int:
	var n = 0
	for b in hull_bugs:
		if bool(b.get("boss", false)) and str(b.get("part_id", "")) == part_id:
			n += 1
	return n


func pick_bug_enemy(from_pos: Vector2, max_range: float):
	var bp = hullborer_params()
	var judge = upgrades.get("judgementstorm", 0) > 0
	var best = null
	var best_score = 1e18
	for e in enemies:
		if e.get("dead", false) or not e.get("entered", true) or float(e.get("grace", 0.0)) > 0.0:
			continue
		if bugs_on_enemy(e) >= int(bp.stack):
			continue
		var d: float = e.pos.distance_to(from_pos)
		if d > max_range:
			continue
		var score = d
		if bugs_on_enemy(e) == 0:
			score -= 150.0 # spread the infestation first
		if judge and (e.get("elite", false) or e.get("mini", false) or e.get("reactor", false)):
			score -= 520.0 # Static Brood hunts the big hulls
		elif e.get("elite", false) or e.get("mini", false):
			score -= 90.0
		if score < best_score:
			best_score = score
			best = e
	return best


func pick_bug_boss_part() -> String:
	if boss.is_empty() or state != "boss":
		return ""
	var wid = str(boss.get("weak_id", ""))
	if wid != "" and wid != "core":
		var wp = boss_part(wid)
		if not wp.is_empty() and not bool(wp.broken):
			return wid # weak-point synergy: swarm the exposed part
	var alive: Array = []
	for part in boss.get("parts", []):
		if not bool(part.broken):
			alive.append(str(part.id))
	if alive.is_empty():
		return "core"
	alive.sort_custom(func(a, b): return bugs_on_boss_part(a) < bugs_on_boss_part(b))
	return str(alive[0])


func spawn_hull_bugs(n: int, barrage: bool = false) -> void:
	var bp = hullborer_params()
	var made = 0
	for i in n:
		if hull_bugs.size() >= int(bp.cap):
			break
		var to_boss = state == "boss" and not boss.is_empty() and (barrage or i % 2 == 0 or pick_bug_enemy(player.pos, 760.0) == null)
		var target = null
		var part_id = ""
		if to_boss:
			part_id = pick_bug_boss_part()
			if part_id == "":
				to_boss = false
		if not to_boss:
			target = pick_bug_enemy(player.pos, 900.0 if barrage else 760.0)
			if target == null and state == "boss" and not boss.is_empty():
				to_boss = true
				part_id = pick_bug_boss_part()
		if not to_boss and target == null:
			continue
		var a = player.angle + randf_range(-0.85, 0.85)
		var from = player.pos + Vector2.from_angle(a) * 24.0
		hull_bugs.append({"pos": from, "vel": Vector2.from_angle(a) * randf_range(300.0, 430.0),
			"state": "fly", "target": target, "boss": to_boss, "part_id": part_id,
			"latch_t": float(bp.latch), "life": float(bp.latch) + 3.5, "tick_t": randf_range(0.05, 0.25),
			"angle": randf() * TAU, "crawl": randf_range(-0.55, 0.55), "seed": randf() * TAU,
			"freeze": upgrades.get("abszero", 0) > 0, "judge": upgrades.get("judgementstorm", 0) > 0})
		made += 1
	if made > 0:
		burst(player.pos + Vector2.from_angle(player.angle) * 28.0, Color(0.55, 1.0, 0.45), 6 + made * 2, 190.0)
		if player.hullborer_sfx_t <= 0.0:
			player.hullborer_sfx_t = 0.35
			play_sfx_at(snd_hullborer, -8.0, randf_range(1.05, 1.3), player.pos)


func bug_host_pos(b: Dictionary) -> Vector2:
	if bool(b.get("boss", false)):
		if boss.is_empty():
			return b.pos
		var part_id = str(b.get("part_id", "core"))
		if part_id == "core" or part_id == "":
			return boss.pos
		var part = boss_part(part_id)
		return boss_part_pos(part) if not part.is_empty() else boss.pos
	var e = b.get("target", null)
	return e.pos if e != null else b.pos


func release_bugs_from(e: Dictionary) -> void:
	# Host died: bugs survive, spread to a nearby hull. LV3+ may split.
	var bp = hullborer_params()
	var splits: Array = []
	for b in hull_bugs:
		if b.get("target", null) != e:
			continue
		b.target = null
		b.state = "fly"
		b.life = maxf(float(b.life), 2.2)
		b.vel = Vector2.from_angle(randf() * TAU) * 260.0
		if int(bp.lvl) >= 3 and randf() < 0.35 and hull_bugs.size() + splits.size() < int(bp.cap):
			var nb = b.duplicate()
			nb.pos = b.pos + Vector2(randf_range(-14, 14), randf_range(-14, 14))
			nb.seed = randf() * TAU
			splits.append(nb)
	for nb in splits:
		hull_bugs.append(nb)


func update_hull_bugs(delta: float) -> void:
	player.hullborer_sfx_t = maxf(0.0, float(player.get("hullborer_sfx_t", 0.0)) - delta)
	if effective_level("hullborer") > 0:
		player.hullborer_timer -= delta
		if player.hullborer_timer <= 0.0:
			var bp0 = hullborer_params()
			player.hullborer_timer = float(bp0.interval)
			spawn_hull_bugs(int(bp0.count))
	var bp = hullborer_params()
	for i in range(hull_bugs.size() - 1, -1, -1):
		if i >= hull_bugs.size():
			continue # array cleared/filtered mid-iteration (boss death, special, repulser)
		var b = hull_bugs[i]
		b.life = float(b.life) - delta
		if float(b.life) <= 0.0:
			burst(b.pos, Color(0.55, 1.0, 0.45), 3, 130.0)
			hull_bugs.remove_at(i)
			continue
		var host_gone = false
		if bool(b.get("boss", false)):
			host_gone = boss.is_empty() or state != "boss"
			if not host_gone and str(b.get("part_id", "")) not in ["", "core"]:
				var part = boss_part(str(b.part_id))
				if part.is_empty() or bool(part.broken):
					b.part_id = pick_bug_boss_part() # crawl to the next part
					if str(b.part_id) == "":
						host_gone = true
		else:
			var e0 = b.get("target", null)
			host_gone = e0 == null or e0.get("dead", false)
		if host_gone:
			b.boss = false
			b.part_id = ""
			b.target = pick_bug_enemy(b.pos, 420.0)
			b.state = "fly"
			if b.target == null:
				b.life = minf(float(b.life), 0.8) # no host: fizzle out
		if str(b.state) == "fly":
			var dest = bug_host_pos(b)
			var to_dest: Vector2 = dest - b.pos
			var want = to_dest.normalized() * 560.0 if to_dest.length() > 1.0 else Vector2.ZERO
			b.vel = b.vel.lerp(want, minf(1.0, delta * 7.0))
			b.pos = b.pos + b.vel * delta
			var host_r = 34.0
			if bool(b.get("boss", false)):
				host_r = 30.0 if str(b.get("part_id", "core")) != "core" else float(boss.get("r", 70.0)) * 0.72
			elif b.get("target", null) != null:
				host_r = float(b.target.r)
			if to_dest.length() < host_r + 8.0:
				b.state = "latch"
				b.angle = (b.pos - dest).angle()
				burst(b.pos, Color(1.0, 0.82, 0.4), 4, 180.0)
				if player.hullborer_sfx_t <= 0.0:
					player.hullborer_sfx_t = 0.3
					play_sfx_at(snd_hullborer, -9.0, randf_range(0.8, 1.0), b.pos)
			continue
		# Latched: crawl around the hull, chew on a tick.
		b.latch_t = float(b.latch_t) - delta
		b.angle = float(b.angle) + float(b.crawl) * delta
		var center = bug_host_pos(b)
		var rr = 30.0
		if bool(b.get("boss", false)):
			rr = 26.0 if str(b.get("part_id", "core")) != "core" else float(boss.get("r", 70.0)) * 0.66
		elif b.get("target", null) != null:
			rr = float(b.target.r) * 0.82
		var wob = sin(time * 13.0 + float(b.seed)) * 3.0
		b.pos = center + Vector2.from_angle(float(b.angle)) * (rr + wob)
		b.tick_t = float(b.tick_t) - delta
		if float(b.tick_t) <= 0.0:
			b.tick_t = 0.25
			var dps = player.damage * float(bp.dps_mult) * float(player.get("ship_hullborer_mult", 1.0)) * (1.0 + 0.5 * float(player.get("pyre_heat", 0.0)))
			var amt = dps * 0.25
			if randf() < 0.55:
				burst(b.pos, Color(1.0, 0.82, 0.4), 2, 170.0) # chew sparks
			if player.hullborer_sfx_t <= 0.0 and randf() < 0.4:
				player.hullborer_sfx_t = 0.45
				play_sfx_at(snd_hullborer, -11.0, randf_range(0.65, 0.9), b.pos)
			if bool(b.get("boss", false)):
				if bool(b.get("judge", false)):
					amt *= 1.8
				# tick=true: boss tick resistance applies; part/weak
				# resolution happens inside damage_boss via hit_pos.
				damage_boss(amt / 0.55, b.pos, true, false, 1.0, center)
			elif b.get("target", null) != null:
				var e = b.target
				if bool(b.get("judge", false)) and (e.get("elite", false) or e.get("mini", false) or e.get("reactor", false)):
					amt *= 1.8
				if bool(b.get("freeze", false)):
					e["tesla_slow_t"] = 0.7
					e["tesla_slow_factor"] = 0.45
				damage_enemy(e, amt, true, false, 0, b.pos) # overshield chewed first
		if float(b.latch_t) <= 0.0:
			burst(b.pos, Color(0.55, 1.0, 0.45), 4, 150.0)
			hull_bugs.remove_at(i)


func update_new_weapons(delta: float) -> void:
	# Scavenger heal budget refill + Detonator perf window (always tick)
	var scav_lvl = effective_level("scavenger")
	if scav_lvl > 0:
		var rate: float = [2.5, 3.5, 5.0, 8.0][clampi(scav_lvl, 1, 4) - 1]
		player.scav_budget = minf(rate, player.scav_budget + rate * delta)
	player.deton_window_t -= delta
	if player.deton_window_t <= 0.0:
		player.deton_window_t = 0.3
		player.deton_count = 0
	# --- Flak Cannon
	if effective_level("flak") > 0:
		player.flak_timer -= delta
		if player.flak_timer <= 0.0:
			var fp = flak_params()
			var interval: float = fp.interval
			if upgrades.get("solar", 0) > 0 or upgrades.get("skyfall", 0) > 0:
				interval *= 0.55
			elif upgrades.get("clustersun", 0) > 0 or upgrades.get("minefield", 0) > 0:
				interval *= 0.75
			player.flak_timer = interval
			var target = cluster_target_pos(640.0, 120.0)
			if target == null:
				target = player.pos + Vector2.from_angle(player.angle) * 340.0
			var to_t: Vector2 = target - player.pos
			var perp = to_t.normalized().orthogonal()
			play_sfx_at(snd_flak, -6.0, randf_range(0.92, 1.05), player.pos)
			for i in int(fp.shells):
				var off = Vector2.ZERO
				if int(fp.shells) == 2:
					off = perp * (95.0 if i == 0 else -95.0)
				elif int(fp.shells) >= 3:
					off = perp * [0.0, 110.0, -110.0][i]
				var aim_at: Vector2 = target + off
				var dist: float = player.pos.distance_to(aim_at)
				var fuse = maxf(0.28, dist / 560.0)
				bullets.append({"pos": player.pos + Vector2.from_angle(player.angle) * 20.0,
					"vel": (aim_at - player.pos).normalized() * 560.0, "r": 7.0,
					"dmg": player.damage * float(fp.dmg_mult) * float(player.get("ship_flak_mult", 1.0)) * (1.0 + 0.5 * float(player.get("pyre_heat", 0.0))), "pierce": 0, "ricochet": 0,
					"life": fuse + 0.05, "hit": [], "flak": true, "fuse": fuse, "fuse_max": fuse,
					"blast_r": float(fp.radius), "shrapnel_n": int(fp.shrapnel)})
			burst(player.pos + Vector2.from_angle(player.angle) * 30.0, Color(1.0, 0.62, 0.25), 8, 200.0)
		spawn_casing(player.pos, player.angle)
		spawn_smoke(player.pos + Vector2.from_angle(player.angle) * 26.0, 2, 12.0)
	# --- Plasma Saw
	if effective_level("saw") > 0:
		var sp = saw_params()
		var dash_slash = player.dash_time > 0.0 # dash-slash: spin x2.2, hit x1.5
		player.saw_angle += float(sp.orbit_speed) * (2.2 if dash_slash else 1.0) * delta
		player.saw_sfx_t = maxf(0.0, player.saw_sfx_t - delta)
		player.saw_tick -= delta
		# afterimage ghosts (capped) for the motion trail
		for gi in range(saw_trail.size() - 1, -1, -1):
			if gi >= saw_trail.size():
				continue # array cleared/filtered mid-iteration (boss death, special, repulser)
			saw_trail[gi].life = float(saw_trail[gi].life) - delta
			if float(saw_trail[gi].life) <= 0.0:
				saw_trail.remove_at(gi)
		if player.saw_tick <= 0.0:
			player.saw_tick = 0.12
			var tick_dmg = player.damage * float(sp.dmg_mult) * (1.5 if dash_slash else 1.0)
			var new_prev: Array = []
			for i in int(sp.count):
				var bp = saw_blade_pos(i, sp)
				new_prev.append(bp)
				if saw_trail.size() < 36:
					saw_trail.append({"pos": bp, "r": float(sp.blade_r), "life": 0.22, "rot": time * 22.0 + float(i) * 1.7})
				# swept arc: test current + midpoint from last tick so fast
				# blades never tunnel through enemies between ticks
				var probes = [bp]
				if i < saw_prev_pos.size():
					probes.append((bp + saw_prev_pos[i]) * 0.5)
				var touched = false
				var hit_ids = {}
				for probe in probes:
					for e in enemies_near(probe, float(sp.blade_r) + 44.0).duplicate():
						if e.get("dead", false) or not e.get("entered", true):
							continue
						if hit_ids.has(str(e.pos)):
							continue
						if e.pos.distance_to(probe) < float(sp.blade_r) + e.r:
							hit_ids[str(e.pos)] = true
							touched = true
							burst(e.pos, Color(0.45, 1.0, 0.85), 5, 280.0)
							e["saw_burn_t"] = 1.2
							e["saw_burn_dps"] = player.damage * float(sp.burn_dps_mult)
							damage_enemy(e, tick_dmg, true, false)
					if not boss.is_empty() and state == "boss" and boss.pos.distance_to(probe) < float(sp.blade_r) + boss.r and not hit_ids.has("boss"):
						hit_ids["boss"] = true
						touched = true
						burst(probe, Color(0.45, 1.0, 0.85), 7, 300.0)
						damage_boss(tick_dmg, probe, true)
				# blades cut enemy bullets out of the air (risk/reward defense)
				for bi in range(ebullets.size() - 1, -1, -1):
					if bi >= ebullets.size():
						continue # array cleared/filtered mid-iteration (boss death, special, repulser)
					if ebullets[bi].pos.distance_to(bp) < float(sp.blade_r) + 6.0:
						burst(ebullets[bi].pos, Color(0.6, 1.0, 0.95), 4, 220.0)
						ebullets.remove_at(bi)
						touched = true
				if touched and player.saw_sfx_t <= 0.0:
					player.saw_sfx_t = 0.14
					play_sfx_at(snd_saw, -5.0, randf_range(1.0, 1.25) if dash_slash else randf_range(0.9, 1.1), bp)
			saw_prev_pos = new_prev
	else:
		saw_prev_pos.clear()
		saw_trail.clear()
	# --- Singularity Mines
	if effective_level("singmines") > 0:
		var mp = mine_params()
		player.mines_timer -= delta
		if player.mines_timer <= 0.0:
			player.mines_timer = float(mp.interval)
			if sing_mines.size() < int(mp.cap):
				var drop = player.pos - Vector2.from_angle(player.angle) * 36.0
				sing_mines.append({"pos": drop, "arm_t": 0.6, "fuse_t": -1.0, "life": 14.0,
					"scan_t": randf() * 0.1})
				play_sfx_at(snd_mine_drop, -7.0, randf_range(0.92, 1.05), drop)
				rings.append({"pos": drop, "r": 8.0, "grow": 120.0, "life": 0.3, "max": 0.3, "color": Color(0.78, 0.57, 1.0)})
		for mi in range(sing_mines.size() - 1, -1, -1):
			if mi >= sing_mines.size():
				continue # array cleared/filtered mid-iteration (boss death, special, repulser)
			var m = sing_mines[mi]
			m.arm_t = maxf(0.0, float(m.arm_t) - delta)
			m.life = float(m.life) - delta
			m.scan_t = float(m.scan_t) - delta
			if float(m.scan_t) <= 0.0:
				m.scan_t = 0.05 if float(m.fuse_t) >= 0.0 else 0.1
				var pull_r: float = mp.pull_r
				var nearest_d = 1e9
				var nearest_pos = Vector2.ZERO
				for e in enemies_near(m.pos, pull_r + 44.0):
					if e.get("dead", false) or not e.get("entered", true) or float(e.get("grace", 0.0)) > 0.0:
						continue # spawn protection: no pull, no fuse trigger
					var d: float = e.pos.distance_to(m.pos)
					if d < pull_r + e.r:
						var dir: Vector2 = (m.pos - e.pos).normalized()
						var strength: float = mp.pull_speed * (1.6 if float(m.fuse_t) >= 0.0 else 1.0) * (1.0 - 0.45 * clampf(d / pull_r, 0.0, 1.0))
						e["kb"] = dir * strength
						if d < nearest_d:
							nearest_d = d
							nearest_pos = e.pos
				if (upgrades.get("minefield", 0) > 0 or upgrades.get("grinderfield", 0) > 0) and nearest_d < pull_r:
					m.pos = m.pos.lerp(nearest_pos, 0.03) # fortress mines creep toward prey
				if float(m.arm_t) <= 0.0 and float(m.fuse_t) < 0.0:
					var boss_close = not boss.is_empty() and state == "boss" and boss.pos.distance_to(m.pos) < 95.0 + boss.r
					if nearest_d < 74.0 or boss_close:
						m.fuse_t = 0.55
						play_sfx_at(snd_gravity, -6.0, 1.35, m.pos)
			if float(m.fuse_t) >= 0.0:
				m.fuse_t = float(m.fuse_t) - delta
				if float(m.fuse_t) <= 0.0:
					sing_mines.remove_at(mi)
					explode_mine(m, mp)
					continue
			if float(m.life) <= 0.0:
				sing_mines.remove_at(mi)
				explode_mine(m, mp)
	elif not sing_mines.is_empty():
		sing_mines.clear() # sacrificed/fused away: mines fizzle
	# --- Sub-Zero periodic ice shards
	update_solar_trail(delta)
	update_acid(delta)
	update_subzero(delta)
	update_black_holes(delta)
	update_cryo_bombs(delta) # Lancer cryo bomb shatter beat
	# --- Hullborer Hive drone bugs
	update_hull_bugs(delta)
	# --- pending bomblets
	for i in range(pending_blasts.size() - 1, -1, -1):
		if i >= pending_blasts.size():
			continue # array cleared/filtered mid-iteration (boss death, special, repulser)
		var pb = pending_blasts[i]
		pb.t = float(pb.t) - delta
		if float(pb.t) <= 0.0:
			pending_blasts.remove_at(i)
			play_sfx_at(snd_nova, -7.0, randf_range(1.0, 1.15), pb.pos)
			burst(pb.pos, Color(1.0, 0.82, 0.4), 18, 300.0)
			explosion_detail(pb.pos, float(pb.radius), Color(1.0, 0.82, 0.4), 0.7)
			flashes.append({"pos": pb.pos, "r": float(pb.radius) * 0.55, "life": 0.11, "max": 0.11, "color": Color(1.0, 0.7, 0.28)})
			rings.append({"pos": pb.pos, "r": 8.0, "grow": float(pb.radius) / 0.18, "life": 0.28, "max": 0.28, "color": Color(1.0, 0.82, 0.4)})
			aoe_damage(pb.pos, float(pb.radius), float(pb.dmg))


# Nova Blaster (id railgun): periodic X-Buster-style charged shot. Energy converges into a
# growing plasma orb at the nose, then the orb itself flies out and pierces
# EVERYTHING in its path at full damage (no falloff). Hitbox == orb shell,
# so higher levels carve a wider lane. LV3 is the fully-upgraded look
# (double shell, spiral wisps, HDR bloom); LV4 overclock is the unstable
# version (orange, arcing lightning, pulsing/jittering, shedding sparks).
# Per level [LV1, LV2, LV3, LV4-overclock]: charge time, cooldown after
# firing, damage multiplier vs player.damage, orb radius.
const RAIL_CHARGE = [1.0, 0.85, 0.7, 0.5]
const RAIL_COOLDOWN = [3.6, 3.1, 2.6, 2.0]
const RAIL_DMG = [10.0, 15.0, 22.0, 32.0] # hardest-hitting single shot; balanced by charge time
const RAIL_R = [16.0, 22.0, 30.0, 38.0]


func rail_orb_radius(idx: int, god: bool) -> float:
	var mult = 1.35 if god else 1.0
	if upgrades.get("homingsun", 0) > 0:
		mult *= 1.2 # Homing Sun: bigger gold orb
	if upgrades.get("solar", 0) > 0:
		mult *= 1.45 # SOLAR ECLIPSE: a miniature sun
	elif upgrades.get("horizon", 0) > 0:
		mult *= 1.25
	return RAIL_R[clampi(idx, 0, 3)] * mult


func sun_tier() -> int:
	# Ascended Nova Blaster forms that read as an actual sun.
	# 1 = Homing Sun / Cluster Sun, 2 = SOLAR ECLIPSE triple.
	if upgrades.get("solar", 0) > 0:
		return 2
	if upgrades.get("homingsun", 0) > 0 or upgrades.get("clustersun", 0) > 0:
		return 1
	return 0


func rail_shell_color(unstable: bool, god: bool) -> Color:
	if unstable:
		return Color(1.0, 0.58, 0.2)
	if god:
		return Color(1.0, 0.8, 0.35)
	return Color(1.0, 0.62, 0.18)


func rail_level_idx() -> int:
	return clampi(player.railgun - 1, 0, 3)


func update_railgun(delta: float) -> void:
	if player.get("railgun", 0) <= 0:
		return
	var idx = rail_level_idx()
	if player.rail_charge_t > 0.0:
		player.rail_charge_t -= delta
		# energy converges into the growing orb at the nose (X-Buster charge)
		var dir = Vector2.from_angle(player.angle)
		var god = upgrades.get("homingsun", 0) > 0 or upgrades.get("solar", 0) > 0
		var sun = sun_tier()
		var unstable = oc("railgun") or upgrades.get("horizon", 0) > 0
		var full_r = rail_orb_radius(idx, god)
		var nose = player.pos + dir * (36.0 + full_r * 0.35)
		var frac = 1.0 - clampf(player.rail_charge_t / player.rail_charge_max, 0.0, 1.0)
		var scol = rail_shell_color(unstable, god or sun > 0)
		var feed = maxi(1, int(round(float(3 + idx + (2 if unstable else 0) + sun * 3) * fx_scale())))
		for k in feed:
			if particles.size() >= particle_cap():
				break
			var a = randf() * TAU
			var dist = lerpf(95.0 + full_r, full_r * 0.7, frac) * randf_range(0.7, 1.15)
			var from = nose + Vector2.from_angle(a) * dist
			var cp = mk_particle(from, (nose - from) * 7.5,
				Color(1.0, 0.72, 0.22) if sun > 0 and randf() < 0.65 else scol, 0.15)
			cp.r = randf_range(1.8, 3.4) * (1.25 if idx >= 2 else 1.0) * (1.0 + float(sun) * 0.35)
			add_particle(cp)
		# sun charge: corona sparks lick outward as the miniature star forms
		if sun > 0 and frac > 0.3:
			var licks = maxi(1, int(round(float(sun + 1) * fx_scale())))
			for k in licks:
				if particles.size() >= particle_cap():
					break
				var la = randf() * TAU
				var lpos = nose + Vector2.from_angle(la) * full_r * lerpf(0.3, 1.0, frac) * 0.9
				var lp = mk_particle(lpos, Vector2.from_angle(la) * randf_range(55.0, 150.0),
					Color(1.0, 0.62, 0.16), randf_range(0.22, 0.42))
				lp.r = randf_range(2.6, 5.2) * (1.25 if sun >= 2 else 1.0)
				add_particle(lp)
		# crackle arcs jump into the orb, more as charge completes
		if randf() < 0.35 + frac * 0.6:
			var aa = randf() * TAU
			var a_from = nose + Vector2.from_angle(aa) * (full_r + randf_range(18.0, 52.0) * (1.0 + float(sun) * 0.45))
			add_arc(a_from, nose, scol, 2.6 if unstable else (2.8 if sun > 0 else 2.0))
		if unstable and frac > 0.55 and randf() < 0.6:
			# unstable charge cannot hold it: lightning escapes outward
			var ea = randf() * TAU
			add_arc(nose, nose + Vector2.from_angle(ea) * (full_r + randf_range(26.0, 64.0)),
				Color(1.0, 0.78, 0.4), 2.8)
		if player.rail_charge_t <= 0.0:
			fire_railgun(idx)
			player.rail_timer = RAIL_COOLDOWN[idx]
	else:
		player.rail_timer -= delta
		if player.rail_timer <= 0.0:
			var god = upgrades.get("godslug", 0) > 0
			player.rail_charge_max = RAIL_CHARGE[idx] * (0.7 if god else 1.0)
			player.rail_charge_t = player.rail_charge_max
			play_sfx(snd_rail_charge, -3.0 if oc("railgun") else -4.5, 0.9 / player.rail_charge_max)


func fire_railgun(idx: int) -> void:
	var god = upgrades.get("homingsun", 0) > 0 or upgrades.get("solar", 0) > 0
	var sun = sun_tier()
	var unstable = oc("railgun") or upgrades.get("horizon", 0) > 0
	var dir = Vector2.from_angle(player.angle)
	var nose = player.pos + dir * 36.0
	var r = rail_orb_radius(idx, god)
	nose = player.pos + dir * (36.0 + r * 0.35)
	bullets.append({
		"pos": nose, "vel": dir * 1500.0, "r": r,
		"dmg": player.damage * RAIL_DMG[idx], "pierce": 999, "ricochet": 0,
		"life": 1.2, "hit": [], "rail": true, "god": god, "boss_hit": false,
		"rail_level": idx + 1, "unstable": unstable, "sun": sun,
	})
	# muzzle blast, shockwave, recoil, shake, deep boom
	var scol = rail_shell_color(unstable, god or sun > 0)
	var flash_r = r * (5.6 if sun >= 2 else (4.6 if sun == 1 else 3.4))
	flashes.append({"pos": nose, "r": flash_r, "life": 0.22 if sun > 0 else 0.16,
		"max": 0.22 if sun > 0 else 0.16, "color": scol})
	rings.append({"pos": nose, "r": r * 0.7, "grow": 980.0 if sun > 0 else 780.0,
		"life": 0.42 if sun > 0 else 0.34, "max": 0.42 if sun > 0 else 0.34, "color": scol})
	if sun > 0:
		rings.append({"pos": nose, "r": r * 0.35, "grow": 620.0, "life": 0.5, "max": 0.5,
			"color": Color(1.0, 0.62, 0.16)})
	burst(nose, scol, 34 if unstable else (26 if idx >= 2 else 18), 380.0)
	if sun > 0:
		burst(nose, Color(1.0, 0.62, 0.16), 30 if sun >= 2 else 20, 460.0)
		burst(nose, Color(1.0, 0.9, 0.55), 16 if sun >= 2 else 10, 300.0)
	spawn_embers(nose, 12, scol)
	beams.append({"from": nose, "to": nose + dir.rotated(0.32) * 120.0, "life": 0.12, "max": 0.12, "color": scol})
	beams.append({"from": nose, "to": nose + dir.rotated(-0.32) * 120.0, "life": 0.12, "max": 0.12, "color": scol})
	player.vel -= dir * (190.0 if unstable else 130.0)
	shake = maxf(shake, (12.0 if unstable else 9.0) if shake_on else 0.0)
	hitstop = maxf(hitstop, 0.045)
	rumble(0.5, 0.9, 0.35)
	play_sfx_at(snd_rail_fire, -1.5, 0.82 if unstable else (0.9 if god else 1.0), player.pos)
	duck_music(3.5)


func drone_pos(i: int) -> Vector2:
	var a = time * 3.0 + TAU * float(i) / float(maxi(1, player.drones))
	return player.pos + Vector2.from_angle(a) * 44.0


func nearest_enemy(from: Vector2, exclude: Array = []):
	var best = null
	var bd = 1e9
	for e in enemies:
		if e in exclude or not e.get("entered", true) or e.get("dead", false) or float(e.get("grace", 0.0)) > 0.0:
			continue
		var d: float = e.pos.distance_squared_to(from)
		if d < bd:
			bd = d
			best = e
	return best


# ---------------------------------------------------------------- enemies
func spawn_point() -> Vector2:
	# Just off-screen around the camera view, clamped inside the corridor.
	var edge = randf()
	var pos = Vector2.ZERO
	if edge < 0.38: # ahead (top of view)
		pos = Vector2(cam.x + randf() * W, cam.y - 46.0)
	elif edge < 0.72: # behind (bottom of view)
		pos = Vector2(cam.x + randf() * W, cam.y + H + 46.0)
	elif edge < 0.86: # left rail side
		pos = Vector2(cam.x - 46.0, cam.y + randf() * H)
	else: # right rail side
		pos = Vector2(cam.x + W + 46.0, cam.y + randf() * H)
	var half = corridor_half(pos.y) - 30.0
	pos.x = clampf(pos.x, WORLD_CX - half, WORLD_CX + half)
	pos.y = clampf(pos.y, 30.0, WORLD_H - 30.0)
	return pos


# Reusable per-zone difficulty curve (Christopher, Dec 23: "trickle the
# enemies in at a more manageable pace to begin the levels"). Future zones
# reuse this shape; tune by passing a different zone length / intensity.
#   0:00-0:40  trickle: cap ~30, 1 per ~0.9s, drifters/darts, no packs,
#               no surges, no elites, HP 0.8x, speed 0.85x
#   0:40-2:50  smooth ramp (smoothstep) to full level-1 intensity
#   2:50+      full: cap ~95, batch 5 per 0.24s, packs, surges, elites
# Difficulty 4-6 (Dec 23): thinner mid-run, slower enemies, 5:00 boss.
# `difficulty` scales the flood: 1.0 restores the old 140-cap peak for
# later zones; level 1 runs ZONE_DIFFICULTY (0.68).
func zone_ramp(t: float, difficulty := ZONE_DIFFICULTY) -> Dictionary:
	var f = smoothstep(35.0, 170.0, t) # 0 during trickle, 1 at full intensity
	var peak_cap = int(roundf(140.0 * difficulty)) # 95 at level 1
	var ramp = {
		"f": f,
		"cap": int(lerpf(30.0, float(peak_cap), f)),
		"interval": lerpf(0.95, 0.16 / difficulty, pow(f, 1.15)), # floor 0.24s at L1
		"batch": 1 + int(f * 6.0 * difficulty), # 1 -> 5 at L1 (7 at difficulty 1.0)
		"pack_chance": 0.0 if t < 60.0 else lerpf(0.12, 0.30 * difficulty + 0.04, f),
		"pack_size": 3 + int(f * 6.0 * difficulty), # 3 -> 7 at L1
		"surge_ok": t >= 85.0,
		"surge_size": mini(8 + int(maxf(t - 85.0, 0.0) / 12.0), int(roundf(30.0 * difficulty))), # 8 -> 20 at L1
		"elite_chance": 0.0 if t < 95.0 else lerpf(0.015, 0.06 * difficulty + 0.005, f),
		"hp_scale": lerpf(0.8, 2.2, clampf(t / BOSS_TIME, 0.0, 1.0)),
		"speed_scale": lerpf(0.85, 1.0, smoothstep(0.0, 100.0, t)),
	}
	if contract_active:
		match contract_id:
			"double_elites":
				ramp.elite_chance = maxf(float(ramp.elite_chance) * 3.0, 0.05 if t >= 45.0 else 0.02)
			"rich_salvage":
				ramp.hp_scale = float(ramp.hp_scale) * 1.25
			"swarm":
				ramp.cap = int(ramp.cap) + 25
				ramp.pack_chance = minf(0.65, float(ramp.pack_chance) + 0.25)
				ramp.pack_size = int(ramp.pack_size) + 3
				ramp.surge_size = int(ramp.surge_size) + 8
				ramp.elite_chance = float(ramp.elite_chance) * 0.15
			"crit_storm":
				ramp.speed_scale = float(ramp.speed_scale) * 1.12
			"max_magnet":
				ramp.hp_scale = float(ramp.hp_scale) * 1.15
	return ramp


func update_spawning(delta: float) -> void:
	spawn_timer -= delta
	var t = run_time
	var ramp = zone_ramp(t, zone_difficulty())
	if spawn_timer <= 0.0 and enemies.size() < ramp.cap:
		spawn_timer = ramp.interval
		if randf() < ramp.pack_chance:
			# pack: same type, clustered, one direction (none in the opening)
			var anchor = spawn_point()
			var ptype = "drifter"
			if selected_stage == 1:
				ptype = ["scrap", "boarder", "welder"][randi() % 3] if t > 75.0 else "scrap"
			elif t > 75.0:
				ptype = ["drifter", "dart", "weaver"][randi() % 3]
			for k in ramp.pack_size:
				if enemies.size() >= ramp.cap:
					break
				spawn_enemy(ptype, anchor + Vector2(randf_range(-70, 70), randf_range(-70, 70)))
		else:
			for k in ramp.batch:
				if enemies.size() >= ramp.cap:
					break
				spawn_enemy()
	# Surge: ring closing in every ~26s, first at ~1:35 (after mini-boss 1)
	surge_timer -= delta
	if surge_timer <= 0.0 and ramp.surge_ok:
		surge_timer = 26.0
		var n = ramp.surge_size
		for k in n:
			if enemies.size() >= ramp.cap + 14:
				break
			var a = TAU * float(k) / float(n) + randf_range(-0.08, 0.08)
			var pos = player.pos + Vector2.from_angle(a) * randf_range(560.0, 640.0)
			var half = corridor_half(pos.y) - 30.0
			pos.x = clampf(pos.x, WORLD_CX - half, WORLD_CX + half)
			pos.y = clampf(pos.y, 30.0, WORLD_H - 30.0)
			spawn_enemy(("boarder" if k % 3 == 0 else "scrap") if selected_stage == 1 else ("dart" if k % 3 == 0 else "drifter"), pos)
		# Dec 25, 2026 (Christopher): no spawn audio alerts and no
		# spawn banners — only the big boss gets a banner.


func spawn_enemy(force_type := "", at := Vector2.INF) -> Dictionary:
	var type = "drifter"
	if force_type != "":
		type = force_type
	else:
		# Type mix follows the ramp: opening is mostly drifters/darts so the
		# player learns the space; weavers/bulwarks/mines join gradually.
		var weights = {"drifter": 85.0, "dart": 15.0, "weaver": 0.0, "bulwark": 0.0, "mine": 0.0}
		if selected_stage == 1:
			# Derelict Fleet roster only — no Zone 1 types in Zone 2.
			weights = {"scrap": 82.0, "boarder": 18.0}
			if run_time >= 95.0:
				weights = {"scrap": 24.0, "boarder": 16.0, "welder": 15.0, "sniper": 11.0,
					"tug": 10.0, "minelayer": 9.0, "magnet": 8.0, "fuelpod": 7.0}
			elif run_time >= 60.0:
				weights = {"scrap": 34.0, "boarder": 18.0, "welder": 14.0, "sniper": 9.0,
					"tug": 7.0, "minelayer": 8.0, "magnet": 5.0, "fuelpod": 5.0}
			elif run_time >= 35.0:
				weights = {"scrap": 46.0, "boarder": 20.0, "welder": 13.0, "minelayer": 8.0,
					"fuelpod": 7.0, "sniper": 6.0}
			elif run_time >= 20.0:
				weights = {"scrap": 62.0, "boarder": 22.0, "welder": 16.0}
		elif run_time >= 95.0:
			weights = {"drifter": 32.0, "dart": 25.0, "weaver": 20.0, "bulwark": 13.0, "mine": 10.0}
		elif run_time >= 60.0:
			weights = {"drifter": 40.0, "dart": 28.0, "weaver": 17.0, "bulwark": 5.0, "mine": 10.0}
		elif run_time >= 35.0:
			weights = {"drifter": 45.0, "dart": 30.0, "weaver": 15.0, "bulwark": 0.0, "mine": 10.0}
		elif run_time >= 20.0:
			weights = {"drifter": 60.0, "dart": 30.0, "weaver": 0.0, "bulwark": 0.0, "mine": 10.0}
		var roll = randf() * 100.0
		for key in weights:
			roll -= weights[key]
			if roll <= 0.0:
				type = key
				break
	var pos = at if at != Vector2.INF else spawn_point()
	var e = {
		"pos": pos, "vel": Vector2.ZERO,
		"type": type, "t": randf() * TAU, "fire": 1.0 + randf() * 2.0,
		"variant": randi() % 4, "seed": randf(), "reactor": false, "flash": 0.0,
		"entered": false, "grace": 0.0, "elite": false, "repair_drop": 0.0, "dead": false,
		"shield_hp": 0.0, "shield_max": 0.0, "shield_flash": 0.0, "vuln_t": 0.0,
	}
	match type:
		"drifter": e.merge({"r": 16.0, "hp": 3.0, "speed": 68.0, "score": 100, "color": Color(1.0, 0.36, 0.88)})
		"dart": e.merge({"r": 11.0, "hp": 2.0, "speed": 145.0, "score": 150, "color": Color(1.0, 0.82, 0.4)})
		"weaver": e.merge({"r": 15.0, "hp": 5.0, "speed": 79.0, "score": 250, "color": Color(0.7, 0.53, 1.0)})
		"bulwark": e.merge({"r": 27.0, "hp": 16.0, "speed": 44.0, "score": 500, "color": Color(1.0, 0.47, 0.28)})
		"mine": e.merge({"r": 13.0, "hp": 2.0, "speed": 52.0, "score": 100, "color": Color(1.0, 0.22, 0.38)})
		# --- Zone 2 Derelict Fleet roster (all-new mechanics)
		"scrap": e.merge({"r": 10.0, "hp": 2.0, "speed": 168.0, "score": 120, "color": Color(0.35, 0.95, 0.85), "latched": false, "latch_t": 0.0})
		"boarder": e.merge({"r": 13.0, "hp": 4.0, "speed": 92.0, "score": 200, "color": Color(1.0, 0.55, 0.25), "charge_t": randf_range(1.2, 2.2), "dash_t": 0.0, "dash_dir": Vector2.DOWN})
		"welder": e.merge({"r": 15.0, "hp": 5.0, "speed": 74.0, "score": 300, "color": Color(1.0, 0.85, 0.3), "beam_t": randf_range(1.0, 2.0), "beam_state": "", "beam_dir": Vector2.DOWN})
		"sniper": e.merge({"r": 13.0, "hp": 5.0, "speed": 66.0, "score": 350, "color": Color(0.55, 0.85, 1.0), "aim_t": randf_range(1.4, 2.4), "aim_state": "", "aim_dir": Vector2.DOWN})
		"tug": e.merge({"r": 24.0, "hp": 16.0, "speed": 42.0, "score": 550, "color": Color(0.85, 0.5, 0.3), "shield_hp": 12.0, "shield_max": 12.0})
		"minelayer": e.merge({"r": 18.0, "hp": 8.0, "speed": 54.0, "score": 400, "color": Color(0.6, 0.9, 0.45), "drop_t": randf_range(1.5, 3.0)})
		"scrapmine": e.merge({"r": 12.0, "hp": 2.0, "speed": 0.0, "score": 100, "color": Color(1.0, 0.4, 0.3), "arm_t": 0.8})
		"magnet": e.merge({"r": 22.0, "hp": 12.0, "speed": 44.0, "score": 500, "color": Color(0.75, 0.45, 1.0), "pulse_t": 2.5})
		"fuelpod": e.merge({"r": 15.0, "hp": 3.0, "speed": 58.0, "score": 150, "color": Color(1.0, 0.45, 0.15)})
		# Reactor barge (Christopher, Dec 24: carriers look/act different) —
		# prize ship on a heavy route, never chases. Fields set at spawn.
		"carrier": e.merge({"r": 30.0, "hp": 70.0, "speed": 34.0, "score": 900, "color": Color(1.0, 0.82, 0.4),
			"route": Vector2.ZERO, "vent_t": 3.2, "boosted": false})
	if type == "tug":
		# Dictionary.merge() never overwrites existing keys, so the tug
		# merge's shield grant was silently dead (base dict has 0.0) —
		# assign directly, same as the carrier/miniboss grants.
		e["shield_hp"] = 12.0
		e["shield_max"] = 12.0
	var ramp = zone_ramp(run_time, zone_difficulty())
	e.hp = roundf(e.hp * ramp.hp_scale) # 0.8x opening -> 2.2x at boss
	e.speed *= ramp.speed_scale # gentler approach speed early
	# Elite variants only once the ramp is well underway (~1:35+)
	if force_type == "" and randf() < ramp.elite_chance:
		e.elite = true
		e.hp *= 4.0
		e.r *= 1.35
		e.score *= 5
		e.speed *= 0.95 # elites lumber a touch slower, kiting works
		if float(e.get("shield_hp", 0.0)) > 0.0:
			e["shield_hp"] = float(e["shield_hp"]) * 2.5
			e["shield_max"] = float(e["shield_max"]) * 2.5
	e.max_hp = e.hp
	enemies.append(e)
	return e


func update_enemies(delta: float) -> void:
	latch_count = 0
	# Separation via shared spatial hash (reused by bullet collision).
	# Only near the player: far off-screen stacking is invisible, skip it.
	rebuild_enemy_grid()
	for e in enemies:
		if float(e.get("frozen_t", 0.0)) > 0.0:
			continue # frozen in place: separation cannot shove it
		if e.pos.distance_squared_to(player.pos) > 810000.0: # >900px away
			continue
		var key = Vector2i(int(e.pos.x / 72.0), int(e.pos.y / 72.0))
		var push = Vector2.ZERO
		# Dec 26 optimization: shared const offset table (was two fresh
		# [-1,0,1] Array literals per enemy per frame) and has()+index
		# cell lookup instead of get(key, []) throwaway Arrays.
		for dx in GRID_OFFS:
			for dy in GRID_OFFS:
				var ck = key + Vector2i(dx, dy)
				if not enemy_grid.has(ck):
					continue
				for o in enemy_grid[ck]:
					if o == e:
						continue
					var diff: Vector2 = e.pos - o.pos
					var d2 = diff.length_squared()
					var min_d = (e.r + o.r) * 0.92
					if d2 > 0.01 and d2 < min_d * min_d:
						push += diff.normalized() * (min_d - sqrt(d2))
		if push != Vector2.ZERO:
			e.pos += push * minf(1.0, delta * 6.0)
	for e in enemies.duplicate(): # snapshot: detonator kills erase mid-loop
		if e.get("dead", false):
			enemies.erase(e)
			continue
		if float(e.get("frozen_t", 0.0)) <= 0.0:
			e.t += delta # frozen ships do not animate/attack/move
		e.flash = maxf(0.0, e.flash - delta * 11.0)
		e["shield_flash"] = maxf(0.0, float(e.get("shield_flash", 0.0)) - delta * 6.0)
		e["vuln_t"] = maxf(0.0, float(e.get("vuln_t", 0.0)) - delta)
		if not e.entered and on_screen(e.pos, -6.0):
			e.entered = true
			e.grace = 0.35 # brief grace after entering view
		if e.grace > 0.0:
			e.grace -= delta
		# Sub-Zero chill/weaken timers; frozen ships do not move or fire.
		e["cryo_t"] = maxf(0.0, float(e.get("cryo_t", 0.0)) - delta)
		e["weaken_t"] = maxf(0.0, float(e.get("weaken_t", 0.0)) - delta)
		e["cryo_immune_t"] = maxf(0.0, float(e.get("cryo_immune_t", 0.0)) - delta)
		e["cryo_fresh_t"] = maxf(0.0, float(e.get("cryo_fresh_t", 0.0)) - delta)
		if float(e.cryo_t) <= 0.0:
			e["cryo_stacks"] = 0
		if float(e.weaken_t) <= 0.0:
			e["weaken_pct"] = 0.0
		if float(e.get("frozen_t", 0.0)) > 0.0:
			e["frozen_t"] = maxf(0.0, float(e.frozen_t) - delta)
			e.vel = Vector2.ZERO
			continue
		var to_player: Vector2 = player.pos - e.pos
		var dir = to_player.normalized()
		var perp = Vector2(-dir.y, dir.x)
		match e.type:
			"drifter":
				e.vel = dir * e.speed
				if to_player.length_squared() < 810000.0:
					e.vel += perp * sin(e.t * 1.7 + e.seed * 9.0) * 32.0
			"dart":
				e.vel = dir * e.speed
			"weaver":
				e.vel = dir * e.speed
				if to_player.length_squared() < 810000.0:
					e.vel += perp * sin(e.t * 2.6) * 100.0
				e.fire -= delta
				if e.fire <= 0.0 and e.entered and e.grace <= 0.0 and on_screen(e.pos, 40.0):
					e.fire = 2.2 + randf()
					ebullets.append({"pos": e.pos, "vel": dir * 210.0, "r": 5.0, "life": 4.0, "dmg": 5.0})
					if snd_enemy_shot != null:
						play_sfx_at(snd_enemy_shot, -8.0, randf_range(0.92, 1.08), e.pos)
			"bulwark":
				e.vel = dir * e.speed
				e.fire -= delta
				if e.fire <= 0.0 and e.entered and e.grace <= 0.0 and on_screen(e.pos, 40.0):
					e.fire = 2.8
					for a in [-0.25, 0.0, 0.25]:
						ebullets.append({"pos": e.pos + dir * 20.0, "vel": Vector2.from_angle(to_player.angle() + a) * 185.0, "r": 5.0, "life": 4.0, "dmg": 5.0})
					if snd_enemy_shot != null:
						play_sfx_at(snd_enemy_shot, -7.0, 0.78, e.pos)
			"mine":
				e.vel = dir * e.speed
			# --- Zone 2 behaviors
			"scrap":
				if e.get("latched", false):
					latch_count += 1
					e["latch_t"] = float(e.get("latch_t", 0.0)) + delta
					var la = e.t * 2.6 + e.seed * TAU
					e.pos = player.pos + Vector2.from_angle(la) * (player.r + 9.0)
					e.vel = Vector2.ZERO
					if float(e["latch_t"]) > 4.5:
						e["latched"] = false
						e["latch_t"] = 0.0
						e["kb"] = (e.pos - player.pos).normalized() * 420.0
					elif fmod(float(e["latch_t"]), 0.8) < delta:
						damage_player(2.0, e) # chewing through the hull, i-frames gate it
				else:
					e.vel = dir * e.speed + perp * sin(e.t * 5.0 + e.seed * 9.0) * 46.0
			"boarder":
				if float(e.get("dash_t", 0.0)) > 0.0:
					e["dash_t"] = float(e["dash_t"]) - delta
					e.vel = e.get("dash_dir", Vector2.DOWN) * 540.0
				else:
					e.vel = dir * e.speed
					e["charge_t"] = float(e.get("charge_t", 2.0)) - delta
					if float(e["charge_t"]) <= 0.0 and e.entered and to_player.length() < 430.0:
						e["charge_t"] = randf_range(2.4, 3.4)
						e["dash_t"] = 0.55
						e["dash_dir"] = dir
						if snd_z2.has("board"):
							play_sfx_at(snd_z2["board"], -8.0, randf_range(0.95, 1.1), e.pos)
			"welder":
				var wd = to_player.length()
				e.vel = dir * e.speed if wd > 270.0 else (-dir * e.speed * 0.7 if wd < 205.0 else perp * e.speed * 0.55)
				e["beam_t"] = float(e.get("beam_t", 2.0)) - delta
				if e.get("beam_state", "") == "" and float(e["beam_t"]) <= 0.0 and e.entered and wd < 400.0:
					e["beam_state"] = "charge"
					e["beam_t"] = 0.7
					e["beam_dir"] = dir
					e.vel = Vector2.ZERO
				elif e.get("beam_state", "") == "charge":
					e.vel = Vector2.ZERO
					e["beam_dir"] = e.get("beam_dir", dir).lerp(dir, minf(1.0, delta * 1.6)).normalized()
					if float(e["beam_t"]) <= 0.0:
						e["beam_state"] = "fire"
						e["beam_t"] = 0.38
						if snd_z2.has("welder"):
							play_sfx_at(snd_z2["welder"], -6.0, randf_range(0.95, 1.08), e.pos)
				elif e.get("beam_state", "") == "fire":
					e.vel = Vector2.ZERO
					var bd: Vector2 = e.get("beam_dir", Vector2.DOWN)
					var rel = player.pos - e.pos
					var along = rel.dot(bd)
					var side_d = absf(rel.dot(bd.orthogonal()))
					if along > 0.0 and along < 400.0 and side_d < 26.0:
						damage_player(6.0, e)
					if randf() < 0.8:
						burst(e.pos + bd * randf_range(40.0, 360.0), Color(1.0, 0.85, 0.3), 2, 150.0)
					if float(e["beam_t"]) <= 0.0:
						e["beam_state"] = ""
						e["beam_t"] = randf_range(2.6, 3.6)
			"sniper":
				var sd = to_player.length()
				e.vel = dir * e.speed if sd > 470.0 else (-dir * e.speed * 0.8 if sd < 380.0 else perp * sin(e.t * 0.9 + e.seed * 7.0) * e.speed * 0.6)
				e["aim_t"] = float(e.get("aim_t", 2.0)) - delta
				if e.get("aim_state", "") == "" and float(e["aim_t"]) <= 0.0 and e.entered and sd < 640.0:
					e["aim_state"] = "aim"
					e["aim_t"] = 0.9
					e["aim_dir"] = dir
				elif e.get("aim_state", "") == "aim":
					e.vel *= 0.25
					e["aim_dir"] = e.get("aim_dir", dir).lerp(dir, minf(1.0, delta * 1.1)).normalized()
					if float(e["aim_t"]) <= 0.0:
						e["aim_state"] = ""
						e["aim_t"] = randf_range(3.0, 4.0)
						var ad: Vector2 = e.get("aim_dir", Vector2.DOWN)
						ebullets.append({"pos": e.pos + ad * 18.0, "vel": ad * 540.0, "r": 4.5, "life": 2.2, "dmg": 9.0})
						if snd_z2.has("sniper"):
							play_sfx_at(snd_z2["sniper"], -6.0, randf_range(0.95, 1.05), e.pos)
			"tug":
				e.vel = dir * e.speed # debris shield plate rides in front (draw + damage)
			"minelayer":
				var md = to_player.length()
				e.vel = dir * e.speed if md > 330.0 else perp * e.speed * 0.8
				e["drop_t"] = float(e.get("drop_t", 2.5)) - delta
				if float(e["drop_t"]) <= 0.0 and e.entered:
					e["drop_t"] = randf_range(3.2, 4.4)
					var mine_e = spawn_enemy("scrapmine", e.pos - dir * 26.0)
					mine_e.entered = true
					mine_e.grace = 0.2
					if snd_z2.has("mine_arm"):
						play_sfx_at(snd_z2["mine_arm"], -9.0, 1.0, e.pos)
			"scrapmine":
				e.vel = Vector2.ZERO
				e["arm_t"] = maxf(0.0, float(e.get("arm_t", 0.8)) - delta)
				if float(e["arm_t"]) <= 0.0 and e.entered and to_player.length() < 74.0:
					e["dead"] = true
					enemies.erase(e)
					burst(e.pos, e.color, 26, 300.0)
					aoe_damage(e.pos, 82.0, player.damage * 1.2, false, 0, false, false)
					damage_player(8.0, e)
					continue
			"magnet":
				e.vel = dir * e.speed
				var mdist = to_player.length()
				if e.entered and mdist < 340.0:
					# shard-theft field only — NEVER drags the player (Dec 24)
					if snd_z2.has("magnet") and randf() < delta * 0.7:
						play_sfx_at(snd_z2["magnet"], -11.0, randf_range(0.9, 1.05), e.pos)
				for pk in pickups:
					if pk.pos.distance_squared_to(e.pos) < 90000.0:
						pk.pos += (e.pos - pk.pos).normalized() * 175.0 * delta # steals shards (kill it to break the field)
				e["pulse_t"] = float(e.get("pulse_t", 2.5)) - delta
				if float(e["pulse_t"]) <= 0.0:
					e["pulse_t"] = 3.2
					rings.append({"pos": e.pos, "r": 18.0, "grow": 300.0, "life": 0.5, "max": 0.5, "color": Color(0.75, 0.45, 1.0)})
			"fuelpod":
				e.vel = dir * e.speed + perp * sin(e.t * 2.2 + e.seed * 8.0) * 30.0
			"carrier":
				# Prize barge: slow heavy route across the arena, never chases.
				# Core vents periodically; when hurt it boosts along its route
				# (hunt matters, still far slower than the player).
				var route: Vector2 = e.get("route", Vector2.ZERO)
				if route == Vector2.ZERO or e.pos.distance_to(route) < 90.0:
					route = Vector2(WORLD_CX + randf_range(-300.0, 300.0),
						clampf(player.pos.y + randf_range(-520.0, 520.0), 120.0, WORLD_H - 120.0))
					e["route"] = route
				var hurt = e.hp < e.max_hp * 0.45 or float(e.get("shield_hp", 0.0)) <= 0.0 and e.hp < e.max_hp
				if hurt and not e.get("boosted", false):
					e["boosted"] = true
					add_floater(e.pos + Vector2(0, -64), "CARRIER BOOSTING!", GOLD, 16, 1.2)
					if snd_z2.has("tug"):
						play_sfx_at(snd_z2["tug"], -7.0, 1.25, e.pos)
				var spd = 64.0 if e.get("boosted", false) else e.speed
				var rdir = (route - e.pos).normalized()
				if e.get("boosted", false):
					rdir = (rdir - dir * 0.55).normalized() # veers away, not a leash on the player
				e.vel = rdir * spd
				e["face"] = rdir.angle()
				e["vent_t"] = float(e.get("vent_t", 3.2)) - delta
				if float(e["vent_t"]) <= 0.0 and e.entered:
					e["vent_t"] = randf_range(3.4, 4.6)
					rings.append({"pos": e.pos, "r": 24.0, "grow": 260.0, "life": 0.5, "max": 0.5, "color": Color(1.0, 0.82, 0.4)})
					burst(e.pos, Color(1.0, 0.9, 0.55), 16, 220.0)
					add_floater(e.pos + Vector2(0, -58), "CORE VENTING", Color(1.0, 0.9, 0.55), 13, 0.8)
		if e.get("mini", false):
			# mini-boss facing turns slowly: flank for full damage
			var want_face = to_player.angle()
			var cur_face = float(e.get("face", want_face))
			e["face"] = cur_face + clampf(angle_difference(cur_face, want_face), -0.85 * delta, 0.85 * delta)
			if e.type != "carrier" and int(e.get("phase", 1)) >= 2 and e.entered and e.grace <= 0.0:
				e["radial_t"] = float(e.get("radial_t", 5.0)) - delta
				if float(e["radial_t"]) <= 0.0:
					e["radial_t"] = 5.0
					var gap_a = to_player.angle()
					for bi in 12:
						var ba = TAU * float(bi) / 12.0 + e.t
						if absf(angle_difference(ba, gap_a)) < 0.42:
							continue
						ebullets.append({"pos": e.pos + Vector2.from_angle(ba) * 30.0,
							"vel": Vector2.from_angle(ba) * 175.0, "r": 5.0, "life": 4.5, "dmg": 5.0})
					burst(e.pos, Color(1.0, 0.82, 0.4), 14, 260.0)
		var slow_t = float(e.get("tesla_slow_t", 0.0))
		if slow_t > 0.0:
			e["tesla_slow_t"] = maxf(0.0, slow_t - delta)
			e.vel *= float(e.get("tesla_slow_factor", 1.0))
		var lancer_slow_t = float(e.get("lancer_slow_t", 0.0))
		if lancer_slow_t > 0.0:
			e["lancer_slow_t"] = maxf(0.0, lancer_slow_t - delta)
			e.vel *= float(e.get("lancer_slow_factor", 1.0))
		var repulse_t = float(e.get("repulse_t", 0.0))
		if repulse_t > 0.0:
			# Repulser stagger: ships drift, weapons cycle slower.
			e["repulse_t"] = maxf(0.0, repulse_t - delta)
			e.vel *= 0.25
			for timer_key in ["fire", "charge_t", "beam_t", "aim_t", "drop_t", "pulse_t", "radial_t"]:
				if e.has(timer_key):
					e[timer_key] = float(e[timer_key]) + delta * 0.75
		var cryo_stacks = int(e.get("cryo_stacks", 0))
		if cryo_stacks > 0:
			var chill_slow = minf(0.55, float(cryo_stacks) * 0.13)
			e.vel *= 1.0 - chill_slow
			# Chill also slows attack cadence: give back part of timers.
			for timer_key in ["fire", "charge_t", "beam_t", "aim_t", "drop_t", "pulse_t", "radial_t"]:
				if e.has(timer_key):
					e[timer_key] = float(e[timer_key]) + delta * chill_slow
		var burn_t = float(e.get("saw_burn_t", 0.0))
		if burn_t > 0.0 and not e.get("dead", false):
			e["saw_burn_t"] = maxf(0.0, burn_t - delta)
			e["saw_burn_tick"] = float(e.get("saw_burn_tick", 0.0)) - delta
			if float(e["saw_burn_tick"]) <= 0.0:
				e["saw_burn_tick"] = 0.3
				burst(e.pos, Color(1.0, 0.55, 0.25), 3, 160.0)
				damage_enemy(e, float(e.get("saw_burn_dps", 0.0)) * 0.3, true, false)
		var kb: Vector2 = e.get("kb", Vector2.ZERO)
		if kb.length() > 1.0:
			e.pos += kb * delta
			e["kb"] = kb.lerp(Vector2.ZERO, minf(1.0, delta * 7.0))
		e.pos += e.vel * delta
		var half = corridor_half(e.pos.y) - 16.0
		e.pos.x = clampf(e.pos.x, WORLD_CX - half, WORLD_CX + half)
		e.pos.y = clampf(e.pos.y, 24.0, WORLD_H - 24.0)
		# Left far behind: recycle to a fresh spawn edge, keep pressure on
		if not e.get("mini", false) and not e.get("latched", false) and e.type != "scrapmine" and e.pos.distance_squared_to(player.pos) > 2250000.0:
			e.pos = spawn_point()
			e.entered = false
			e.grace = 0.0
			continue
		if e.entered and e.grace <= 0.0 and not e.get("latched", false) and e.pos.distance_squared_to(player.pos) < (e.r + player.r) * (e.r + player.r):
			if e.type == "scrap" and latch_count < 3:
				e["latched"] = true
				e["latch_t"] = 0.0
				if snd_z2.has("latch"):
					play_sfx_at(snd_z2["latch"], -6.0, randf_range(0.95, 1.1), e.pos)
				add_floater(player.pos + Vector2(0, -46), "LATCHED!", Color(0.35, 0.95, 0.85), 15, 0.9)
				continue
			if e.type in ["mine", "fuelpod"]:
				burst(e.pos, e.color, 26, 300.0)
				e["dead"] = true
				enemies.erase(e)
				if e.type == "fuelpod":
					aoe_damage(e.pos, 95.0, player.damage * 1.5, false, 0, false, false)
					if snd_z2.has("fuel"):
						play_sfx_at(snd_z2["fuel"], -4.0, 1.0, e.pos)
			var contact_dmg = 5.0
			if e.type == "bulwark": contact_dmg = 7.0
			if e.type == "mine": contact_dmg = 7.0
			if e.type == "fuelpod": contact_dmg = 10.0
			if e.type == "boarder": contact_dmg = 10.0 if float(e.get("dash_t", 0.0)) > 0.0 else 6.0
			if e.type in ["tug", "magnet"]: contact_dmg = 8.0
			if e.get("elite", false): contact_dmg = 8.0
			if e.reactor: contact_dmg = 8.0 if e.type == "carrier" else 10.0 # barge is a prize, not a ram
			damage_player(contact_dmg, e)


# ---------------------------------------------------------------- bosses
# Reusable boss framework (Christopher, Dec 23: "completely crush the boss
# ... give these end level bosses some challenge, some defense against us").
# Future zone bosses add a BOSS_DEFS entry + attack pattern tweaks; phases,
# add summons, per-hit cap, crit/tick resistance and the armor DPS budget
# are shared. Boss defense is the RAGE/DEFENSIVE status cycle (Dec 26,
# 2026 — bubble overshields and the shell gate are gone). Boulder King
# tuning: HP 2100 (Dec 26, 2026: +50%, was 1400, originally 270),
# fight target ~45-75s with a decent build, ~35s+ even for a triple build
# (armor budget caps sustained DPS, adds add add-clear time). Level 1
# stays beatable: telegraphs are fair, phase transitions clear bullets,
# charge recovery drops frontal armor entirely (dodge = damage window).
const BOSS_DEFS := {
	"boulder_king": {"name": "DAIDARA", "hp": 2100.0, "r": 80.0, # scaled up Dec 24: parts easier to notice/hit; HP +50% Dec 26
		"contact": 10.0, "charge_contact": 14.0, "bullet_dmg": 7.0,
		"hit_cap_frac": 0.06, # no single hit > 6% max HP (sun orb included)
		"armor_dps": [30.0, 36.0, 42.0, 50.0], # sustained-DPS budget by phase
		"front_factor": [0.35, 0.45, 0.55, 0.65]}, # legacy; frontal plates are visual only
	# Salvage Baron: COMPLETELY different stack (Christopher, Dec 24) — no
	# frontal armor, no shell, no charge, no radial/spiral rock patterns.
	# Anchored to a wreck spine; magnet crane + wreck throws, weld repair,
	# welder sweep, fuel vents, debris rain. Weak points: the two reactor
	# pods. Defense is the RAGE/DEFENSIVE status cycle (Dec 26, 2026), not
	# a shield pool: phase breaks rage him, crane grabs brace him.
	"salvage_baron": {"name": "RAIJU-9", "hp": 2475.0, "r": 74.0, # scaled up Dec 24: parts easier to notice/hit; HP +50% Dec 26 (was 1650)
		"contact": 12.0, "charge_contact": 12.0, "bullet_dmg": 8.0,
		"hit_cap_frac": 0.055,
		"armor_dps": [34.0, 40.0, 47.0, 56.0],
		"front_factor": [1.0, 1.0, 1.0, 1.0]},
}


func boss_def() -> Dictionary:
	return BOSS_DEFS[boss.get("def_id", "boulder_king")]


# Breakable parts + rotating weak points (Christopher, Dec 24): exposed
# hardware can be shot off both bosses. Weak-point hits pay bonus hull
# damage that bypasses the armor DPS budget from a per-window pool, so
# aim and build power show up in boss TTK again.
func boss_make_parts(def_id: String) -> Array:
	if def_id == "salvage_baron":
		return [
			{"id": "pod_l", "name": "LEFT RIBCAGE REACTOR", "short": "POD", "off": Vector2(-52, -18), "r": 46.0, "hp": 120.0, "max_hp": 120.0, "broken": false, "flash": 0.0},
			{"id": "pod_r", "name": "RIGHT RIBCAGE REACTOR", "short": "POD", "off": Vector2(52, -18), "r": 46.0, "hp": 120.0, "max_hp": 120.0, "broken": false, "flash": 0.0},
			{"id": "crane", "name": "LEFT ANTENNA HORN", "short": "HORN", "off": Vector2(-40, -150), "r": 46.0, "hp": 110.0, "max_hp": 110.0, "broken": false, "flash": 0.0},
			{"id": "weld_arm", "name": "JAW SERVO", "short": "JAW", "off": Vector2(-58, -126), "r": 39.0, "hp": 95.0, "max_hp": 95.0, "broken": false, "flash": 0.0},
			{"id": "welder", "name": "ARC VENT", "short": "VENT", "off": Vector2(74, 30), "r": 39.0, "hp": 95.0, "max_hp": 95.0, "broken": false, "flash": 0.0},
			{"id": "tank", "name": "CAPACITOR BANK", "short": "BANK", "off": Vector2(0, 128), "r": 41.0, "hp": 105.0, "max_hp": 105.0, "broken": false, "flash": 0.0},
			{"id": "antenna", "name": "RIGHT ANTENNA HORN", "short": "HORN", "off": Vector2(40, -150), "r": 41.0, "hp": 80.0, "max_hp": 80.0, "broken": false, "flash": 0.0},
		]
	return [
		{"id": "turret_l", "name": "LEFT SHOULDER PLATE", "short": "PLATE", "off": Vector2(-150, 30), "r": 41.0, "hp": 100.0, "max_hp": 100.0, "broken": false, "flash": 0.0},
		{"id": "turret_r", "name": "RIGHT SHOULDER PLATE", "short": "PLATE", "off": Vector2(150, 30), "r": 41.0, "hp": 100.0, "max_hp": 100.0, "broken": false, "flash": 0.0},
		{"id": "spire_l", "name": "LEFT CRYSTAL SPIRE", "short": "SPIRE", "off": Vector2(-118, -118), "r": 41.0, "hp": 90.0, "max_hp": 90.0, "broken": false, "flash": 0.0},
		{"id": "spire_r", "name": "RIGHT CRYSTAL SPIRE", "short": "SPIRE", "off": Vector2(118, -118), "r": 41.0, "hp": 90.0, "max_hp": 90.0, "broken": false, "flash": 0.0},
		{"id": "crown", "name": "CROWN SPIRE", "short": "CROWN", "off": Vector2(0, -150), "r": 47.0, "hp": 130.0, "max_hp": 130.0, "broken": false, "flash": 0.0},
	]


func boss_part(part_id: String) -> Dictionary:
	for part in boss.get("parts", []):
		if str(part.id) == part_id:
			return part
	return {}


func boss_part_broken(part_id: String) -> bool:
	var part = boss_part(part_id)
	return not part.is_empty() and bool(part.broken)


func boss_part_pos(part: Dictionary) -> Vector2:
	if boss.get("def_id", "") == "salvage_baron":
		# Raiju-9: parts live in the wolf's art space, rotating with it.
		return boss.pos + boss_draw_offset() + Vector2(part.off).rotated(float(boss.face) + PI / 2.0)
	if str(part.id) == "crane" and int(boss.get("phase", 1)) < 2 and not bool(part.broken):
		var elbow = boss.pos + Vector2(190, -163) + Vector2(sin(time * 0.9) * 11.0, cos(time * 0.7) * 8.0)
		return elbow + Vector2(36, 121) + boss_draw_offset()
	return boss.pos + part.off + boss_draw_offset()


func boss_weak_pos() -> Vector2:
	var wid = str(boss.get("weak_id", ""))
	if wid == "core" or wid == "":
		return boss.pos + Vector2(0, 2)
	var part = boss_part(wid)
	return boss_part_pos(part) if not part.is_empty() else boss.pos


func update_boss_parts(delta: float) -> void:
	if boss.is_empty():
		return
	boss.seep_boost = maxf(0.0, float(boss.get("seep_boost", 0.0)) - delta)
	for part in boss.get("parts", []):
		part.flash = maxf(0.0, float(part.flash) - delta * 6.0)
		if not bool(part.broken) and float(part.hp) < float(part.max_hp) * 0.45 and randf() < 0.35:
			var pp = boss_part_pos(part)
			var sm = mk_particle(pp + Vector2(randf_range(-10, 10), -8), Vector2(randf_range(-12, 12), randf_range(-90, -55)), Color(0.35, 0.35, 0.4, 0.8), 0.9)
			sm.r = randf_range(4.0, 8.0)
			sm.kind = "smoke"
			add_particle(sm)
	if float(boss.get("weak_t", 0.0)) > 0.0:
		boss.weak_t = float(boss.weak_t) - delta
		if float(boss.weak_t) <= 0.0:
			boss.weak_id = ""
			boss.weak_pool = 0.0
			boss.weak_cd = maxf(7.0, 10.5 - float(int(boss.phase)) * 0.7)
		return
	boss.weak_cd = float(boss.get("weak_cd", 6.0)) - delta
	if float(boss.weak_cd) > 0.0:
		return
	var alive_parts: Array = []
	for part in boss.get("parts", []):
		if not bool(part.broken):
			alive_parts.append(part)
	if alive_parts.is_empty():
		boss.weak_id = "core"
	else:
		boss.weak_idx = int(boss.get("weak_idx", 0)) + 1
		boss.weak_id = str(alive_parts[int(boss.weak_idx) % alive_parts.size()].id)
	boss.weak_t = 7.0 if has_contract("navigator") else 4.5
	boss.weak_max = boss.weak_t
	boss.weak_pool = 75.0 + float(int(boss.phase)) * 20.0
	var wp = boss_weak_pos()
	add_floater(wp + Vector2(0, -46), "WEAK POINT!", Color(1.0, 0.82, 0.4), 20, 1.2)
	rings.append({"pos": wp, "r": 14.0, "grow": 260.0, "life": 0.4, "max": 0.4, "color": Color(1.0, 0.82, 0.4)})
	play_sfx(snd_crit, -6.0, 1.35)


func break_boss_part(part: Dictionary) -> float:
	# Ceremony + permanent fight change. Returns hull chunk damage.
	part.broken = true
	part.hp = 0.0
	var pp = boss_part_pos(part)
	burst(pp, Color(1.0, 0.82, 0.4), 42, 420.0)
	burst(pp, Color(1.0, 0.5, 0.22), 30, 340.0)
	spawn_debris(pp, Color(0.55, 0.5, 0.45), 18, 380.0)
	spawn_smoke(pp, 12, 80.0)
	spawn_embers(pp, 22, Color(1.0, 0.62, 0.22))
	explosion_detail(pp, 110.0, Color(1.0, 0.62, 0.25), 1.7)
	rings.append({"pos": pp, "r": 18.0, "grow": 620.0, "life": 0.45, "max": 0.45, "color": Color(1.0, 0.82, 0.4)})
	add_floater(pp + Vector2(0, -52), "PART BROKEN — " + str(part.name), Color(1.0, 0.82, 0.4), 18, 1.5)
	add_floater(pp + Vector2(0, -28), "+25◆ POWER SHARDS", GOLD, 15, 1.2)
	shards += 25
	score += 500
	add_shake(9.0)
	add_hitstop(0.07, 0.5)
	rumble(0.55, 0.85, 0.4)
	boss.seep_boost = 3.0 # fragment glow flares through the break
	if str(boss.get("weak_id", "")) == str(part.id):
		boss.weak_t = 0.0
		boss.weak_id = ""
		boss.weak_pool = 0.0
		boss.weak_cd = 3.5 # next weak point comes sooner after a break
	if snd_sting_armor_break != null:
		play_sfx(snd_sting_armor_break, -2.5, 1.12, 4)
	if str(part.id) == "crane":
		boss.crane_state = ""
		boss.crane_shot_off = true # player broke it: junk throws stay weak
		boss.throw_state = ""
		add_floater(pp + Vector2(0, -78), "WRECK THROWS WEAKENED!", Color(0.45, 0.98, 0.88), 16, 1.3)
		boss.vuln_t = maxf(float(boss.get("vuln_t", 0.0)), 3.0)
	if str(part.id) == "crown":
		add_floater(pp + Vector2(0, -82), "ROCK SLAMS WEAKENED!", Color(0.49, 0.98, 1.0), 16, 1.3)
	return boss.max_hp * 0.025


func boss_bullet_hit(pos: Vector2, br: float) -> bool:
	if boss.is_empty() or state != "boss":
		return false
	if pos.distance_to(boss.pos) < br + boss.r:
		return true
	for part in boss.get("parts", []):
		if not bool(part.broken) and pos.distance_to(boss_part_pos(part)) < br + float(part.r):
			return true
	return false



func boss_draw_offset() -> Vector2:
	if boss.is_empty():
		return Vector2.ZERO
	return Vector2(0, float(boss.get("enter_sink", 0.0)))


func make_arena_rubble() -> void:
	arena_rubble.clear()
	var cy = boss.pos.y if not boss.is_empty() else player.pos.y
	for side in [-1.0, 1.0]:
		for i in 8:
			var y = cy + randf_range(-520.0, 520.0)
			var x = WORLD_CX + side * (548.0 + randf_range(-14.0, 30.0))
			arena_rubble.append({"pos": Vector2(x, y),
				"spr": ["asteroid1", "asteroid2", "asteroid3", "boss_debris"][randi() % 4],
				"len": randf_range(70.0, 170.0), "rot": randf() * TAU,
				"tint": randf_range(0.75, 1.05)})


func update_boss_entrance(delta: float) -> void:
	# Christopher's intro sequence (Dec 26), all in-engine:
	# (1) WARNING banner/klaxon, (2) the boss destroys the corridor
	# in its OWN signature way, (3) camera pulls back to the arena.
	if boss.is_empty():
		return
	var e = warning_dur - warning_t
	var stage = int(boss.get("enter_stage", 0))
	if boss.get("def_id", "") == "salvage_baron":
		# RAIJU-9: storm gathers inside the wreck wall, lightning
		# tears it open, and the wolf pounces through the breach.
		if e > 2.6 and stage == 0:
			boss.enter_stage = 1
			boss["enter_dest"] = boss.pos
			boss["enter_from"] = boss.pos + Vector2(430.0, -120.0)
			boss.pos = boss.get("enter_from")
		if stage == 1:
			if randf() < 0.5:
				burst(boss.pos + Vector2(randf_range(-60, 60), randf_range(-50, 50)), Color(0.65, 0.8, 1.0), 2, 260.0)
			if e > 3.7:
				boss.enter_stage = 2
				boss.enter_t = 0.0
				bolt_fx.append({"pos": boss.pos + Vector2(0, 60.0), "life": 0.28})
				flashes.append({"pos": boss.pos, "r": 260.0, "life": 0.22, "max": 0.22, "color": Color(0.75, 0.88, 1.0)})
				burst(boss.pos, Color(0.65, 0.8, 1.0), 42, 520.0)
				spawn_debris(boss.pos, Color(0.55, 0.5, 0.45), 16, 460.0)
				add_shake(15.0)
				play_sfx_at(snd_warn, -3.0, 1.7, boss.pos)
				if snd_booms_big.size() > 0:
					play_sfx_at(snd_booms_big[0], -4.0, 0.9, boss.pos)
		elif stage == 2:
			boss.enter_hide = false
			boss.enter_t = float(boss.get("enter_t", 0.0)) + delta
			var t = clampf(float(boss.enter_t) / 0.75, 0.0, 1.0)
			var from: Vector2 = boss.get("enter_from", boss.pos)
			var dest: Vector2 = boss.get("enter_dest", boss.pos)
			boss.pos = from.lerp(dest, t)
			boss.enter_scale = 1.0 + sin(t * PI) * 0.22
			boss.face = (dest - from).angle()
			if randf() < 0.8:
				burst(boss.pos, Color(0.65, 0.8, 1.0), 2, 200.0)
			if t >= 1.0:
				boss.enter_stage = 3
				boss.enter_scale = 1.0
				burst(boss.pos, Color(0.65, 0.8, 1.0), 30, 420.0)
				spawn_debris(boss.pos, Color(0.55, 0.5, 0.45), 10, 340.0)
				add_shake(10.0)
				shard_strikes.append({"pos": boss.pos + Vector2(0, 130.0), "r": 58.0, "life": 0.55, "max": 0.55, "kind": "lightning"})
				if snd_boss_roar != null:
					play_sfx_at(snd_boss_roar, -3.0, 0.7, boss.pos)
		return
	# DAIDARA: the mountain bursts up out of the belt rock and the
	# corridor walls crack and fall away around it.
	if e > 2.6 and stage == 0:
		boss.enter_stage = 1
		if snd_boss_roar != null:
			play_sfx_at(snd_boss_roar, -4.0, 0.6, boss.pos)
	if stage >= 1:
		var t2 = clampf((e - 2.6) / 2.8, 0.0, 1.0)
		var ease = 1.0 - pow(1.0 - t2, 3.0)
		boss.enter_sink = (1.0 - ease) * 170.0
		boss.enter_scale = lerpf(0.55, 1.0, ease)
		add_shake(2.5 + 5.0 * sin(t2 * PI))
		if randf() < 0.75:
			var wp = boss.pos + Vector2(randf_range(-1.0, 1.0) * (corridor_half(boss.pos.y) - 20.0), randf_range(-320.0, 320.0))
			burst(wp, Color(0.85, 0.62, 0.4), 3, 300.0)
			spawn_debris(wp, Color(0.55, 0.46, 0.38), 1, 260.0)
		if randf() < 0.6:
			burst(boss.pos + Vector2(randf_range(-160, 160), randf_range(-60, 140)), Color(0.8, 0.66, 0.5), 3, 320.0)
	if e > 4.4 and stage == 1:
		boss.enter_stage = 2
		burst(boss.pos, Color(0.85, 0.62, 0.4), 46, 520.0)
		spawn_debris(boss.pos, Color(0.55, 0.46, 0.38), 18, 480.0)
		spawn_smoke(boss.pos, 14, 110.0)
		add_shake(14.0)
		add_hitstop(0.06, 0.5)
		if snd_booms_big.size() > 0:
			play_sfx_at(snd_booms_big[0], -3.0, 0.8, boss.pos)
		if snd_boss_roar != null:
			play_sfx_at(snd_boss_roar, -2.5, 0.9, boss.pos)
	if e > 5.4:
		boss.enter_sink = 0.0
		boss.enter_scale = 1.0


func spawn_boss(def_id: String = "boulder_king") -> void:
	if state in ["boss", "warning", "dead", "win", "upgrade"]:
		return
	warning_dur = 6.4 if def_id == "boulder_king" else 6.0
	warning_t = warning_dur
	state = "warning"
	# Dec 25, 2026 (Christopher): no reactor barges after the boss
	# spawns — surviving carriers/minis warp out, reactor pickups and
	# queued reactor offers are cleared so nothing pauses the fight.
	for e in enemies:
		if e.get("reactor", false) or e.get("mini", false):
			burst(e.pos, Color(0.55, 0.85, 1.0), 18, 300.0)
			e["dead"] = true
	enemies = enemies.filter(func(e): return not e.get("dead", false))
	pickups = pickups.filter(func(pk): return not pk.get("reactor", false))
	pending_reactors = 0
	boss_spawn_run_time = run_time
	play_sfx(snd_warn, -2.5, 1.0, 3)
	if snd_sting_boss_intro != null:
		play_sfx(snd_sting_boss_intro, -1.5, 1.0, 4)
	elif snd_boss_roar != null:
		play_sfx(snd_boss_roar, -2.0, 1.0, 3)
	duck_music(5.0, 0.9)
	if music_on:
		# Queue boss score for the next bar boundary (warning is 2.6s, so
		# it lands inside the warning) — no mid-bar cut.
		music_pending = 9 if def_id == "salvage_baron" else 4
		music_riser_done = false
	var def = BOSS_DEFS[def_id]
	var bhp = float(def.hp)
	boss = {"def_id": def_id,
		"pos": Vector2(clampf(player.pos.x, 200.0, 760.0), clampf(player.pos.y - 430.0, 130.0, WORLD_H - 300.0)),
		"r": float(def.r), "hp": bhp, "max_hp": bhp, "t": 0.0, "fight_t": 0.0,
		"phase": 1, "face": PI / 2.0, "fire": 1.5, "spawn": 3.5,
		"radial_t": 4.6, "spiral_t": 0.0, "spiral_a": 0.0, "charge_cd": 6.0,
		"charge_state": "", "charge_t": 0.0, "charge_dir": Vector2.DOWN,
		"armor_budget": float(def.armor_dps[0]) * 1.6,
		"armor_note_t": 0.0, "shell_note_t": 0.0, "dmg_acc": 0.0, "dmg_acc_t": 0.0,
		"enraged": false, "flash": 0.0, "is_boss": true,
		# Combat statuses (Dec 26, 2026): rage/weakened/defensive timers.
		"rage_t": 0.0, "status_weak_t": 0.0, "def_t": 0.0, "def_cd": 0.0,
		"rage_used": false, "fire_acc": 0.0, "status_note_t": 0.0,
		"vuln_t": 0.0, "crane_t": 2.2, "crane_state": "", "throw_t": 2.4,
		"throw_state": "", "throw_windup": 0.0, "throw_windup_max": 0.65, "throw_kind": "volley",
		"throw_n": 1, "throw_count": 0, "throw_target": Vector2.ZERO, "crane_shot_off": false,
		"weld_t": 11.0, "weld_on": 0.0, "weld_hp0": 0.0,
		"beam_t": 6.0, "beam_state": "", "beam_a": 0.0,
		"pod_t": 8.0, "vent_t": 5.0, "rain_t": 8.0, "rain_left": 0, "rain_tick": 0.0,
		"anchor_y": 0.0, "pod_note_t": 0.0,
		"slam_t": 5.0, "slam_left": 0, "slam_tick": 0.0, "infuse_t": 4.5,
		"parts": boss_make_parts(def_id), "weak_t": 0.0, "weak_cd": 6.0,
		"weak_id": "", "weak_pool": 0.0, "weak_idx": 0, "seep_boost": 0.0,
		"enter_stage": 0, "enter_sink": 0.0, "enter_hide": false,
		"enter_scale": 1.0, "enter_t": 0.0, "arm_raise": 0.0,
		"arm_l": 1.95, "arm_r": 1.19, "plate_t": 8.0, "plate_state": "",
		"plate_t2": 0.0, "plate_a": 0.0, "pounce_t": 5.0,
		"pounce_state": "", "pounce_t2": 0.0, "pounce_dir": PI / 2.0,
		"pounce_target": Vector2.ZERO, "over_t": 7.0, "over_state": "",
		"over_t2": 0.0, "head_a": PI / 2.0, "leg_ph": 0.0, "leg_raise": 0.0}


	if def_id == "boulder_king":
		boss.enter_sink = 170.0
		boss.enter_scale = 0.55
	elif def_id == "salvage_baron":
		boss.enter_hide = true
	make_arena_rubble()


func boss_adds_alive() -> int:
	var n = 0
	for e in enemies:
		if e.get("boss_add", false) and not e.get("dead", false):
			n += 1
	return n


func boss_spawn_adds(n: int) -> void:
	var types = ["scrap", "boarder", "welder", "scrap", "fuelpod", "tug"] if selected_stage == 1 else ["drifter", "dart", "weaver", "drifter", "dart", "bulwark"]
	for i in n:
		if enemies.size() >= int(roundf(140.0 * zone_difficulty())) or boss_adds_alive() >= 8:
			break
		var a = TAU * float(i) / float(maxi(1, n)) + randf_range(-0.3, 0.3)
		var at = boss.pos + Vector2.from_angle(a) * randf_range(120.0, 190.0)
		at.x = clampf(at.x, 60.0, W - 60.0)
		at.y = clampf(at.y, 60.0, WORLD_H - 60.0)
		var e = spawn_enemy(types[i % types.size()], at)
		e["boss_add"] = true
		e.entered = true
		e.grace = 0.35
		burst(at, Color(1.0, 0.62, 0.25), 10, 240.0)


func boss_enter_phase(new_phase: int) -> void:
	boss.phase = new_phase
	if boss.get("def_id", "") == "salvage_baron":
		# Baron breaks differently: no shell, no summoning gate. He loses
		# parts and overcharges instead (never announced — watch him).
		# P2 crane arm shears off (throws scatter, shield regrab slows),
		# P3 reactor overcharge (welder sweep + fuel vents),
		# P4 debris rain. Bullet clear keeps every break fair.
		ebullets.clear()
		rock_slams.clear()
		burst(boss.pos, Color(0.4, 0.95, 0.85), 50, 420.0)
		burst(boss.pos, Color(1.0, 0.6, 0.3), 40, 360.0)
		spawn_debris(boss.pos, Color(0.55, 0.45, 0.38), 20, 340.0)
		spawn_smoke(boss.pos, 14, 90.0)
		flashes.append({"pos": boss.pos, "r": 190.0, "life": 0.2, "max": 0.2, "color": Color(0.55, 0.95, 0.85)})
		rings.append({"pos": boss.pos, "r": 30.0, "grow": 760.0, "life": 0.5, "max": 0.5, "color": Color(0.4, 0.95, 0.85)})
		add_shake(12.0)
		add_hitstop(0.09, 0.6)
		rumble(0.6, 0.9, 0.45)
		if snd_z2.has("baron_clank"):
			play_sfx(snd_z2["baron_clank"], -2.0, 0.8, 4)
		if snd_sting_armor_break != null:
			play_sfx(snd_sting_armor_break, -2.5, 0.9 + float(new_phase) * 0.05, 4)
		duck_music(4.0, 0.45)
		# Phase break = RAGE (Dec 26, 2026, replaces the debris-shield
		# strip + vulnerable window): 3s invulnerable and hitting harder,
		# then the WEAKENED window is the burst payoff.
		status_start_rage(boss, true)
		boss.crane_state = ""
		boss.throw_state = ""
		boss.throw_t = maxf(float(boss.get("throw_t", 0.0)), 1.4)
		boss.weld_on = 0.0
		boss.rain_left = 0
		boss.beam_state = ""
		boss.crane_t = 3.5
		var crane_part = boss_part("crane")
		if not crane_part.is_empty() and not bool(crane_part.broken):
			crane_part.broken = true # shears off at the break, no reward
			crane_part.hp = 0.0
		return
	# Armor break: plate explosion, bullet clear (fair reset), then he
	# summons adds — and RAGES (Dec 26, 2026: replaces the old invulnerable
	# shell gate; the WEAKENED window after the rage is the burst payoff).
	ebullets.clear()
	rock_slams.clear()
	burst(boss.pos, Color(1.0, 0.82, 0.4), 55, 420.0)
	burst(boss.pos, Color(0.85, 0.87, 0.91), 34, 360.0)
	spawn_debris(boss.pos, Color(0.62, 0.66, 0.74), 18, 340.0)
	spawn_smoke(boss.pos, 12, 80.0)
	flashes.append({"pos": boss.pos, "r": 190.0, "life": 0.2, "max": 0.2, "color": Color(1.0, 0.8, 0.45)})
	rings.append({"pos": boss.pos, "r": 30.0, "grow": 760.0, "life": 0.5, "max": 0.5, "color": Color(1.0, 0.82, 0.4)})
	add_shake(12.0)
	add_hitstop(0.09, 0.6) # armor-break beat (visual only, never announced)
	rumble(0.6, 0.9, 0.45)
	if snd_sting_armor_break != null:
		play_sfx(snd_sting_armor_break, -2.0, 0.94 + float(new_phase) * 0.04, 4)
	if snd_boss_roar != null:
		play_sfx(snd_boss_roar, -3.5, 0.85 + float(new_phase) * 0.08, 3)
	duck_music(4.0, 0.45)
	# No phase announcement (Christopher Dec 23): explosion/roar/rage tell it
	status_start_rage(boss, true)
	boss.vuln_t = 0.0
	boss.charge_state = ""
	boss.charge_cd = 6.0
	boss.radial_t = 4.6
	boss_spawn_adds(2 + new_phase) # 4 / 5 / 6 adds by phase


func boss_radial_burst() -> void:
	var n = [0, 18, 22, 26][int(boss.phase) - 1] - (3 if boss_part_broken("spire_l") else 0) - (3 if boss_part_broken("spire_r") else 0)
	if n <= 0:
		return
	var gap_a = (player.pos - boss.pos).angle() # gap faces the player: dodge lane
	var start_a = randf() * TAU
	for i in n:
		var a = start_a + TAU * float(i) / float(n)
		if absf(angle_difference(a, gap_a)) < 0.38:
			continue
		ebullets.append({"pos": boss.pos + Vector2.from_angle(a) * 74.0,
			"vel": Vector2.from_angle(a) * 185.0, "r": 6.0, "life": 5.0,
			"dmg": (float(boss_def().bullet_dmg) + (2.0 if boss.enraged else 0.0)) * status_out_mult(boss)})
	burst(boss.pos, Color(1.0, 0.47, 0.28), 22, 300.0)
	play_sfx_at(snd_nova, -5.0, 0.72, boss.pos)


# --- Boulder King SEISMIC ROCK SLAM (Christopher, Dec 24): new
#     dodgeable terrain attack. Telegraph circles land on the player's
#     lead-predicted position, rocks fall, big impact damage + stone
#     splinters. Count escalates by phase (1/2/3/4); breaking the
#     CROWN PLATE cuts one slam and slows the cadence. Clear tell:
#     orange ring + shrinking inner ring + growing rock shadow.
func update_rock_slams(delta: float) -> void:
	if int(boss.get("slam_left", 0)) > 0:
		boss.slam_tick = float(boss.get("slam_tick", 0.0)) - delta
		if float(boss.slam_tick) <= 0.0:
			boss.slam_tick = 0.42
			boss.slam_left = int(boss.slam_left) - 1
			var lead = player.pos + player.vel * 0.55
			var offs = [Vector2.ZERO, Vector2(-150, 40), Vector2(150, 40), Vector2(0, 150)]
			var at = lead + offs[int(boss.slam_left) % offs.size()] + Vector2(randf_range(-36, 36), randf_range(-28, 28))
			at.x = clampf(at.x, 80.0, W - 80.0)
			at.y = clampf(at.y, 80.0, WORLD_H - 80.0)
			rock_slams.append({"pos": at, "r": 108.0, "life": 0.9, "max": 0.9})
			play_sfx_at(snd_warn, -8.0, 0.9, at)
	for si in range(rock_slams.size() - 1, -1, -1):
		if si >= rock_slams.size():
			continue # array cleared/filtered mid-iteration (boss death, special, repulser)
		var hz = rock_slams[si]
		hz.life -= delta
		if hz.life > 0.0:
			continue
		rock_slams.remove_at(si)
		explosion_detail(hz.pos, 120.0, Color(1.0, 0.58, 0.25), 1.7)
		burst(hz.pos, Color(0.85, 0.62, 0.4), 30, 400.0)
		spawn_debris(hz.pos, Color(0.55, 0.46, 0.38), 16, 380.0)
		spawn_smoke(hz.pos, 8, 80.0)
		rings.append({"pos": hz.pos, "r": 22.0, "grow": 640.0, "life": 0.4, "max": 0.4, "color": Color(1.0, 0.62, 0.3)})
		add_shake(9.0)
		if snd_booms_big.size() > 0:
			play_sfx_at(snd_booms_big[0], -4.0, 0.78, hz.pos)
		if player.pos.distance_to(hz.pos) < float(hz.r):
			damage_player(22.0, boss, hz.pos)
		for sh in 5:
			var sa = TAU * float(sh) / 5.0 + randf_range(-0.25, 0.25)
			ebullets.append({"pos": hz.pos, "vel": Vector2.from_angle(sa) * randf_range(230.0, 300.0),
				"r": 6.5, "life": 0.6, "dmg": 7.0 * status_out_mult(boss), "junk_shard": true,
				"kind": "shard", "rot": randf() * TAU, "spin": randf_range(-9.0, 9.0)})


# --- Shard-infused bosses (canon Dec 25, Christopher): every boss is
#     infused by its shard and gains attacks of that magic type.
#     Boulder King = EARTH (Stoneheart): telegraphed lanes, then a
#     barrage of painted boulders hurled across the arena (Dec 25:
#     flat stone spikes rejected by Christopher).
#     Salvage Baron = LIGHTNING (Keelstar): telegraphed lightning
#     strikes. Future: Witch water, Admiral ice, Tyrant fire,
#     Dockmaster time, Reaper death, Listener light. All telegraphed,
#     dodgeable, no flight interference, no phase announcements.
func update_shard_infusion(delta: float, phase: int) -> void:
	for si in range(shard_strikes.size() - 1, -1, -1):
		if si >= shard_strikes.size():
			continue
		var hz = shard_strikes[si]
		hz.life -= delta
		if hz.life > 0.0:
			continue
		shard_strikes.remove_at(si)
		if str(hz.kind) == "boulder_lane":
			# throw moment: a painted boulder flies across the arena
			if not boss.is_empty():
				var bdir = Vector2.from_angle(float(hz.dir))
				var origin: Vector2 = hz.pos + bdir * 240.0
				ebullets.append({"pos": origin, "vel": bdir * float(hz.speed),
					"r": 30.0, "life": 4.5, "dmg": 18.0 * status_out_mult(boss), "boulder": true,
					"seed": int(hz.seed), "rot": randf() * TAU,
					"spin": randf_range(-2.6, 2.6), "trail_t": 0.0})
				burst(origin, Color(0.85, 0.62, 0.4), 12, 300.0)
				spawn_debris(origin, Color(0.55, 0.46, 0.38), 7, 280.0)
				add_shake(4.0)
				if snd_booms_big.size() > 0:
					play_sfx_at(snd_booms_big[0], -7.0, 0.62, origin)
		else: # lightning
			bolt_fx.append({"pos": hz.pos, "life": 0.28})
			burst(hz.pos, Color(0.65, 0.8, 1.0), 24, 420.0)
			rings.append({"pos": hz.pos, "r": 14.0, "grow": 600.0,
				"life": 0.3, "max": 0.3, "color": Color(0.65, 0.8, 1.0)})
			play_sfx_at(snd_warn, -6.0, 1.7, hz.pos)
			if player.pos.distance_to(hz.pos) < float(hz.r):
				damage_player(18.0, boss, hz.pos)
	for bi in range(bolt_fx.size() - 1, -1, -1):
		if bi >= bolt_fx.size():
			continue
		bolt_fx[bi].life -= delta
		if bolt_fx[bi].life <= 0.0:
			bolt_fx.remove_at(bi)
	if boss.is_empty():
		return
	boss.infuse_t = float(boss.get("infuse_t", 4.5)) - delta
	if float(boss.infuse_t) > 0.0:
		return
	var is_baron = boss.get("def_id", "") == "salvage_baron"
	boss.infuse_t = ([7.6, 7.0, 6.4, 5.8] if is_baron else [8.0, 7.4, 6.8, 6.2])[phase - 1]
	var lead = player.pos + player.vel * 0.45
	if is_baron:
		var count = phase + 1
		for i in count:
			var a = TAU * float(i) / float(count) + randf_range(-0.2, 0.2)
			var at = lead + Vector2.from_angle(a) * (0.0 if i == 0 else randf_range(120.0, 165.0))
			at.x = clampf(at.x, 70.0, W - 70.0)
			at.y = clampf(at.y, 70.0, WORLD_H - 70.0)
			shard_strikes.append({"pos": at, "r": 58.0, "life": 0.85,
				"max": 0.85, "kind": "lightning"})
		add_floater(boss.pos + Vector2(0, -132), "LIGHTNING STRIKE!",
			Color(0.65, 0.8, 1.0), 19, 1.0)
		play_sfx_at(snd_warn, -7.0, 1.4, boss.pos)
	else:
		# BOULDER BARRAGE: fan of telegraphed lanes aimed at the
		# player's lead position, gaps between lanes to dodge through.
		var lanes = phase + 2 # 3 / 4 / 5 / 6 boulders
		var aim = (lead - boss.pos).angle()
		for i in lanes:
			var off = (float(i) - float(lanes - 1) * 0.5) * 0.24
			shard_strikes.append({"pos": boss.pos, "r": 30.0,
				"life": 0.8, "max": 0.8, "kind": "boulder_lane",
				"dir": aim + off, "seed": i,
				"speed": 300.0 + float(phase) * 22.0})
		add_floater(boss.pos + Vector2(0, -132), "BOULDER BARRAGE!",
			Color(1.0, 0.72, 0.35), 19, 1.0)
		play_sfx_at(snd_warn, -7.0, 0.65, boss.pos)


func draw_shard_strikes() -> void:
	# Painted bodies (Dec 26 flat audit): chevrons stream down boulder
	# lanes, lightning sprite marks/strikes Baron zones. Rings/lane edge
	# lines remain only as readable timing telegraph overlays.
	for hz in shard_strikes:
		var frac = 1.0 - clampf(float(hz.life) / float(hz.max), 0.0, 1.0)
		if str(hz.kind) == "boulder_lane":
			if boss.is_empty():
				continue
			var bdir = Vector2.from_angle(float(hz.dir))
			var perp = bdir.orthogonal()
			var lane_a: Vector2 = hz.pos + bdir * 200.0
			var lane_b: Vector2 = hz.pos + bdir * 1250.0
			var blink = 0.05 + 0.08 * frac + 0.02 * sin(time * 20.0)
			draw_line(lane_a, lane_b, Color(1.0, 0.55, 0.22, blink), 62.0, true)
			draw_line(lane_a + perp * 31.0, lane_b + perp * 31.0,
				Color(1.0, 0.62, 0.28, 0.75), 3.0, true)
			draw_line(lane_a - perp * 31.0, lane_b - perp * 31.0,
				Color(1.0, 0.62, 0.28, 0.75), 3.0, true)
			for ch in 6: # painted hazard chevrons streaming down the lane
				var cd = 170.0 + fmod(float(ch) * 190.0 + time * 420.0, 1080.0)
				var cp: Vector2 = hz.pos + bdir * cd
				if not draw_sprite("boss_chevron", cp, float(hz.dir) - PI / 2.0,
						54.0, Color(1, 1, 1, 0.55 + 0.45 * frac), shake_offset - cam):
					draw_polyline(PackedVector2Array([cp - bdir * 16.0 + perp * 18.0,
						cp + bdir * 14.0, cp - bdir * 16.0 - perp * 18.0]),
						Color(1.0, 0.8, 0.45, 0.8), 3.4, true)
			# the boulder gathering at the King's hand, painted sprite
			var gather: Vector2 = hz.pos + bdir * 240.0
			draw_sprite_scaled("asteroid1", gather + Vector2(8, 14), time * 2.4,
				lerpf(40.0, 76.0, frac), Color(0.05, 0.04, 0.05, 0.45),
				shake_offset - cam, 1.0, 0.55)
			var aname = "asteroid1" # brown rock; 2/3 read ice/fire
			if not draw_sprite(aname, gather, time * 2.4 + float(hz.seed),
					lerpf(36.0, 70.0, frac), Color(1.05, 0.95, 0.85), shake_offset - cam):
				draw_asteroid(gather, lerpf(18.0, 35.0, frac), int(hz.seed))
			continue
		var col = Color(0.65, 0.8, 1.0) if str(hz.kind) == "lightning" else Color(0.62, 0.85, 0.4)
		if str(hz.kind) == "lightning":
			# painted bolt gathering over the strike point, grows as it lands
			draw_sprite("boss_lightning", hz.pos + Vector2(0, -34.0 + 20.0 * frac),
				-PI / 2.0, lerpf(72.0, 150.0, frac),
				Color(1, 1, 1, 0.28 + 0.62 * frac), shake_offset - cam)
		draw_arc(hz.pos, float(hz.r), 0, TAU, 40, Color(col, 0.95), 3.6, true)
		draw_arc(hz.pos, float(hz.r) * (1.0 - frac * 0.75), 0, TAU, 40,
			Color(1, 1, 1, 0.9), 2.6, true)
	for bf in bolt_fx:
		var ba = clampf(float(bf.life) / 0.28, 0.0, 1.0)
		if not draw_sprite("boss_lightning", bf.pos + Vector2(0, -150),
				-PI / 2.0, 330.0, Color(1.25, 1.25, 1.35, ba), shake_offset - cam):
			var pts = PackedVector2Array()
			var bp: Vector2 = bf.pos + Vector2(0, -300)
			for seg in 7:
				pts.append(bp)
				bp += Vector2(randf_range(-22, 22), 44.0)
			pts.append(bf.pos)
			draw_polyline(pts, Color(0.75, 0.88, 1.0, ba), 5.0, true)
			draw_polyline(pts, Color(1, 1, 1, ba), 2.2, true)
		glow_disc(self, bf.pos, 52.0, Color(0.65, 0.8, 1.0), 0.7)


func update_boss(delta: float) -> void:
	if boss.is_empty():
		return
	if float(boss.get("burn_t", 0.0)) > 0.0:
		boss["burn_t"] = maxf(0.0, float(boss.burn_t) - delta)
		boss["burn_tick"] = float(boss.get("burn_tick", 0.0)) - delta
		if float(boss.burn_tick) <= 0.0:
			boss["burn_tick"] = 0.3
			damage_boss(float(boss.get("burn_dps", 0.0)) * 0.3, boss.pos, true)
			burst(boss.pos + Vector2(randf_range(-40, 40), randf_range(-30, 30)), Color(1.0, 0.5, 0.2), 4, 160.0)
	tick_boss_cryo(delta)
	if float(boss.get("frozen_t", 0.0)) > 0.0:
		return # boss resisted freeze: brief full stop, no move/attacks
	var chill_delta = delta * boss_chill_factor()
	if boss.get("def_id", "") == "salvage_baron":
		update_baron(chill_delta)
		return
	delta = chill_delta
	var def = boss_def()
	var phase = int(boss.phase)
	boss.t += delta
	boss.fight_t += delta
	update_boss_parts(delta)
	update_rock_slams(delta)
	update_shard_infusion(delta, phase)
	boss.flash = maxf(0.0, float(boss.flash) - delta * 5.0)
	# armor budget refills: sustained DPS cap, burst allowance 1.6s worth
	var dps_cap = float(def.armor_dps[phase - 1])
	# Brittle armor: cryo weaken lets the DPS budget refill faster,
	# so the weaken window pays even against the armor cap.
	var brittle = 1.0 + (float(boss.get("weaken_pct", 0.0)) if float(boss.get("weaken_t", 0.0)) > 0.0 else 0.0)
	boss.armor_budget = minf(dps_cap * 1.6 * brittle, float(boss.armor_budget) + dps_cap * brittle * delta)
	boss.armor_note_t = maxf(0.0, float(boss.armor_note_t) - delta)
	boss.vuln_t = maxf(0.0, float(boss.get("vuln_t", 0.0)) - delta)
	boss.shell_note_t = maxf(0.0, float(boss.shell_note_t) - delta)
	# Combat statuses tick (rage -> weakened, defensive + 45s cooldown).
	status_tick(boss, delta, true)
	# DEFENSIVE trigger (Daidara): sustained capped fire braces him.
	boss["fire_acc"] = maxf(0.0, float(boss.get("fire_acc", 0.0)) - delta * 30.0)
	if float(boss.get("def_cd", 0.0)) <= 0.0 and float(boss.get("def_t", 0.0)) <= 0.0 and float(boss.get("rage_t", 0.0)) <= 0.0 and float(boss.get("status_weak_t", 0.0)) <= 0.0 and float(boss.get("fire_acc", 0.0)) >= 120.0:
		status_start_defensive(boss, true)
	# accumulated damage floater (actual damage after defenses)
	boss.dmg_acc_t -= delta
	if boss.dmg_acc_t <= 0.0:
		boss.dmg_acc_t = 0.3
		if float(boss.dmg_acc) >= 1.0:
			add_floater(boss.pos + Vector2(randf_range(-30, 30), -76),
				str(int(float(boss.dmg_acc) * 10.0)), Color(1.0, 0.9, 0.65), 16, 0.55)
		boss.dmg_acc = 0.0
	# soft enrage: fight dragging past 90s speeds patterns up
	if not boss.enraged and boss.fight_t > (35.0 if contract_active and contract_id == "early_enrage" else 90.0):
		boss.enraged = true
		if snd_boss_roar != null:
			play_sfx(snd_boss_roar, -2.0, 0.75)
	# facing turns toward the player slowly enough to flank (dash around
	# him, or bait the charge and shoot his back during recovery)
	if boss.charge_state != "charge":
		var want_face = (player.pos - boss.pos).angle()
		var turn = [0.55, 0.62, 0.72, 0.85][phase - 1] * delta
		boss.face = float(boss.face) + clampf(angle_difference(float(boss.face), want_face), -turn, turn)
	# --- movement / charge state machine
	if boss.charge_state == "windup":
		boss.charge_t = float(boss.charge_t) - delta
		if randf() < 0.7:
			burst(boss.pos + Vector2(randf_range(-50, 50), randf_range(-50, 50)),
				Color(1.0, 0.62, 0.25), 2, 160.0)
		if float(boss.charge_t) <= 0.0:
			boss.charge_state = "charge"
			boss.charge_t = 0.85
			play_sfx_at(snd_boss_roar, -4.0, 1.15, boss.pos)
			shake = maxf(shake, 6.0 if shake_on else 0.0)
	elif boss.charge_state == "charge":
		boss.charge_t = float(boss.charge_t) - delta
		boss.pos += boss.charge_dir * 640.0 * delta
		boss.face = boss.charge_dir.angle()
		if particles.size() < particle_cap():
			var tp = mk_particle(boss.pos + Vector2(randf_range(-46, 46), randf_range(-46, 46)),
				-boss.charge_dir * 120.0, Color(1.0, 0.62, 0.25), 0.4)
			tp.r = randf_range(4.0, 8.0)
			add_particle(tp)
		var hit_wall = boss.pos.x < 120.0 or boss.pos.x > W - 120.0 or boss.pos.y < 120.0 or boss.pos.y > WORLD_H - 120.0
		boss.pos.x = clampf(boss.pos.x, 110.0, W - 110.0)
		boss.pos.y = clampf(boss.pos.y, 110.0, WORLD_H - 110.0)
		if float(boss.charge_t) <= 0.0 or hit_wall:
			boss.charge_state = "recover"
			boss.charge_t = 1.15
			add_floater(boss.pos + Vector2(0, -84), "EXPOSED!", Color(0.49, 0.98, 1.0), 20, 1.0)
			add_shake(11.0 if hit_wall else 8.0) # slam into wall hits harder
			if hit_wall:
				add_hitstop(0.045, 0.5)
				rumble(0.55, 0.9, 0.4)
			burst(boss.pos, Color(0.85, 0.87, 0.91), 24, 320.0)
	elif boss.charge_state == "recover":
		boss.charge_t = float(boss.charge_t) - delta
		if float(boss.charge_t) <= 0.0:
			boss.charge_state = ""
			boss.charge_cd = (5.5 if phase >= 4 else 7.0) + (2.5 if boss_part_broken("crown") else 0.0)
	else:
		var hover = player.pos + Vector2(sin(boss.t * 0.45) * 185.0, -345.0 + sin(boss.t * 0.9) * 24.0)
		hover.x = clampf(hover.x, WORLD_CX - 285.0, WORLD_CX + 285.0)
		hover.y = clampf(hover.y, 165.0, WORLD_H - 165.0)
		var track = [0.72, 0.8, 0.9, 1.05][phase - 1]
		boss.pos = boss.pos.lerp(hover, minf(1.0, delta * track))
	# --- Daidara arm articulation (Dec 26 quality bar): poses are
	# targets, angles are lerped — anticipation, swing, recovery.
	var raise = 0.0
	if boss.charge_state == "windup":
		raise = 0.85
	elif boss.charge_state == "charge":
		raise = 0.45
	elif boss.charge_state == "recover":
		raise = -0.25
	for hz in shard_strikes:
		if str(hz.kind) == "boulder_lane":
			raise = maxf(raise, 0.8)
	if int(boss.get("slam_left", 0)) > 0:
		raise = maxf(raise, 0.9)
	elif float(boss.get("slam_t", 9.0)) < 1.1:
		raise = maxf(raise, 0.65) # winding up the seismic slam
	var arm_rate = 3.4 if raise < float(boss.get("arm_raise", 0.0)) else 5.5
	boss["arm_raise"] = lerpf(float(boss.get("arm_raise", 0.0)), raise, minf(1.0, delta * arm_rate))
	var arm_r2 = float(boss.get("arm_raise", 0.0))
	var arm_sway = sin(boss.t * 1.3) * 0.05
	boss.arm_l = PI / 2.0 + 0.38 + arm_sway + arm_r2 * 1.9
	boss.arm_r = PI / 2.0 - 0.38 - arm_sway - arm_r2 * 1.9
	# --- PLATE SHIFT (Daidara, Dec 26 concept): shoulder plates
	# detach, orbit him as a physical screen, then are hurled across
	# the arena. (The orbit no longer grants a shield pool — overshields
	# were removed Dec 26, 2026; the plates themselves are the threat.)
	if phase >= 2:
		if str(boss.get("plate_state", "")) == "":
			boss.plate_t = float(boss.get("plate_t", 8.0)) - delta
			if float(boss.plate_t) <= 0.0 and (not boss_part_broken("turret_l") or not boss_part_broken("turret_r")):
				boss.plate_state = "orbit"
				boss.plate_t2 = 5.0
				add_floater(boss.pos + Vector2(0, -150), "PLATE SHIFT!", Color(1.0, 0.72, 0.35), 19, 1.1)
				play_sfx_at(snd_warn, -7.0, 0.6, boss.pos)
		elif str(boss.get("plate_state", "")) == "orbit":
			boss.plate_a = float(boss.get("plate_a", 0.0)) + delta * 2.3
			boss.plate_t2 = float(boss.get("plate_t2", 0.0)) - delta
			if float(boss.plate_t2) <= 0.0:
				boss.plate_state = ""
				boss.plate_t = [0.0, 0.0, 11.0, 9.5, 8.0][phase] * (0.8 if boss.enraged else 1.0)
				for pid in ["turret_l", "turret_r"]:
					if boss_part_broken(pid):
						continue
					var ppos = boss.pos + Vector2.from_angle(float(boss.get("plate_a", 0.0)) + (0.0 if pid == "turret_l" else PI)) * 218.0
					var aim = (player.pos + player.vel * 0.35 - ppos).angle()
					ebullets.append({"pos": ppos, "vel": Vector2.from_angle(aim) * 390.0, "r": 40.0, "life": 3.6, "dmg": 22.0 * status_out_mult(boss), "plate": true, "rot": randf() * TAU, "spin": randf_range(-3.0, 3.0)})
				burst(boss.pos, Color(0.85, 0.62, 0.4), 22, 380.0)
				add_shake(6.0)
	# --- attacks (paused while charging)
	if boss.charge_state == "":
		var rate_mult = 0.8 if boss.enraged else 1.0
		boss.fire -= delta
		if boss.fire <= 0.0:
			boss.fire = [1.15, 1.0, 0.9, 0.75][phase - 1] * rate_mult
			var base: float = (player.pos - boss.pos).angle()
			var spread = [[-0.35, -0.17, 0.0, 0.17, 0.35],
				[-0.42, -0.28, -0.14, 0.0, 0.14, 0.28, 0.42],
				[-0.42, -0.28, -0.14, 0.0, 0.14, 0.28, 0.42],
				[-0.48, -0.36, -0.24, -0.12, 0.0, 0.12, 0.24, 0.36, 0.48]][phase - 1]
			if boss_part_broken("turret_l") and spread.size() > 3:
				spread.pop_front()
			if boss_part_broken("turret_r") and spread.size() > 3:
				spread.pop_back()
			for a in spread:
				ebullets.append({"pos": boss.pos + Vector2.from_angle(float(boss.face)) * 66.0,
					"vel": Vector2.from_angle(base + a) * 200.0, "r": 6.0, "life": 5.0,
					"dmg": (float(def.bullet_dmg) + (2.0 if boss.enraged else 0.0)) * status_out_mult(boss)})
		if phase >= 2:
			boss.radial_t = float(boss.radial_t) - delta
			if float(boss.radial_t) <= 0.0:
				boss.radial_t = [0.0, 4.6, 4.0, 3.4][phase - 1] * rate_mult
				boss_radial_burst()
		# SEISMIC ROCK SLAM (new Dec 24): telegraphed terrain impacts
		boss.slam_t = float(boss.get("slam_t", 5.0)) - delta
		if float(boss.slam_t) <= 0.0 and int(boss.get("slam_left", 0)) <= 0:
			var slam_n = [1, 2, 3, 4][phase - 1]
			if boss_part_broken("crown"):
				slam_n = maxi(1, slam_n - 1)
			boss.slam_left = slam_n
			boss.slam_tick = 0.0
			boss.slam_t = ([6.5, 5.8, 5.2, 4.6][phase - 1] + (2.2 if boss_part_broken("crown") else 0.0)) * rate_mult
			add_floater(boss.pos + Vector2(0, -132), "ROCK SLAM!", Color(1.0, 0.62, 0.3), 19, 1.0)
			if snd_boss_roar != null:
				play_sfx_at(snd_boss_roar, -4.5, 0.82, boss.pos)
		if phase >= 3:
			boss.spiral_t = float(boss.spiral_t) - delta
			if float(boss.spiral_t) <= 0.0:
				boss.spiral_t = 0.14 * rate_mult
				boss.spiral_a = float(boss.spiral_a) + 0.42
				var arms = 3 if phase >= 4 else 2
				for arm in arms:
					var a = float(boss.spiral_a) + TAU * float(arm) / float(arms)
					ebullets.append({"pos": boss.pos + Vector2.from_angle(a) * 74.0,
						"vel": Vector2.from_angle(a) * 185.0, "r": 6.0, "life": 5.0,
						"dmg": float(def.bullet_dmg) * status_out_mult(boss)})
			boss.charge_cd = float(boss.charge_cd) - delta
			if float(boss.charge_cd) <= 0.0:
				boss.charge_state = "windup"
				boss.charge_t = 0.8
				boss.charge_dir = (player.pos - boss.pos).normalized()
				boss.face = boss.charge_dir.angle()
				add_floater(boss.pos + Vector2(0, -84), "CHARGE INCOMING", RED, 19, 0.9)
				play_sfx_at(snd_warn, -5.0, 1.2, boss.pos)
	# add trickle, capped alive
	boss.spawn -= delta
	if boss.spawn <= 0.0:
		boss.spawn = [5.5, 5.0, 6.0, 6.5][phase - 1]
		if boss_adds_alive() < 6:
			boss_spawn_adds(2)
	# damage smoke + fire as phases break down
	if boss.hp < boss.max_hp * 0.55 and randf() < 0.6:
		var bsp = mk_particle(boss.pos + Vector2(randf_range(-55, 55), -40),
			Vector2(randf_range(-15, 15), randf_range(-120, -70)),
			Color(ORANGE, 0.8) if randf() < 0.4 else Color(0.47, 0.47, 0.55, 0.8), 1.1)
		bsp.r = randf_range(5.0, 10.0)
		bsp.kind = "smoke"
		add_particle(bsp)
	if boss.pos.distance_to(player.pos) < boss.r + player.r:
		damage_player(float(def.charge_contact) if boss.charge_state == "charge" else float(def.contact), boss)


# Boss defenses, applied to every damage source:
#  shell (invulnerable) > crit resistance > tick resistance > per-hit
#  cap > VISIBLE SHIELD (blocks hull until broken; flank/pods bypass) >
#  vulnerable +25% window > armor DPS budget. from_pos = hit origin.


# --- Salvage Baron junk hurling (Christopher, Dec 24): "aggressively
#     throwing space junk at you for big damage". Frequent windup ->
#     hurl cycles: wreck plates / engine blocks in volleys, overhead
#     container slam from phase 3. Lead-predicted but telegraphed
#     (arc + target ring, target locks late in the windup) so a late
#     dodge always works. Chunks splinter on impact. Throws spend
#     debris-shield pool when he has it, but are never gated by it.
#     Shooting the magnet crane off permanently weakens the throws
#     (single slow chunk, no slam); the phase-2 shear alone does not —
#     the gantry magnet takes over. No player-movement interference.
func baron_junk_origin() -> Vector2:
	if bool(boss.get("crane_shot_off", false)):
		return boss.pos + Vector2(-99, 20) # hurls by weld arm: weaker
	if int(boss.phase) < 2 and not boss_part_broken("crane"):
		return boss_part_pos(boss_part("crane"))
	return boss.pos + Vector2(150, -150) # gantry magnet after the shear


func baron_junk_target(speed: float) -> Vector2:
	var origin = baron_junk_origin()
	var lead = clampf(origin.distance_to(player.pos) / maxf(speed, 1.0), 0.0, 1.15) * 0.62
	var tgt = player.pos + player.vel * lead
	tgt.x = clampf(tgt.x, 60.0, W - 60.0)
	tgt.y = clampf(tgt.y, 60.0, WORLD_H - 60.0)
	return tgt


func update_baron_junk(delta: float, phase: int, rate: float) -> void:
	var weakened = bool(boss.get("crane_shot_off", false))
	if str(boss.get("throw_state", "")) == "windup":
		boss.throw_windup = float(boss.throw_windup) - delta
		# target tracks the lead early, locks for the last 0.28s:
		# move after the lock and the junk lands where you were
		if float(boss.throw_windup) > 0.28:
			boss.throw_target = baron_junk_target(300.0 if str(boss.throw_kind) == "slam" else 390.0)
		if float(boss.throw_windup) <= 0.0:
			baron_launch_junk(phase, weakened)
			boss.throw_state = ""
			var cd = [2.7, 2.35, 2.05, 1.8][phase - 1]
			if weakened:
				cd *= 1.8
			boss.throw_t = cd * rate
		return
	boss.throw_t = float(boss.get("throw_t", 2.4)) - delta
	if float(boss.throw_t) > 0.0 or float(boss.get("weld_on", 0.0)) > 0.0:
		return # never hurls mid-weld: the interrupt race stays readable
	boss.throw_count = int(boss.get("throw_count", 0)) + 1
	var count = int(boss.throw_count)
	boss.throw_kind = "slam" if phase >= 3 and not weakened and count % 3 == 0 else "volley"
	if weakened:
		boss.throw_n = 1
	elif phase == 1:
		boss.throw_n = 1
	elif phase == 2:
		boss.throw_n = 2 if count % 3 == 0 else 3
	elif phase == 3:
		boss.throw_n = 3
	else:
		boss.throw_n = 5
	boss.throw_windup_max = 0.8 if str(boss.throw_kind) == "slam" else 0.62
	boss.throw_windup = float(boss.throw_windup_max)
	boss.throw_target = baron_junk_target(300.0 if str(boss.throw_kind) == "slam" else 390.0)
	boss.throw_state = "windup"
	if snd_z2.has("magnet"):
		play_sfx_at(snd_z2["magnet"], -4.0, 1.15, boss.pos)
	if str(boss.throw_kind) == "slam":
		add_floater(boss.pos + Vector2(0, -150), "OVERHEAD SLAM!", Color(1.0, 0.55, 0.3), 18, 1.0)


func baron_launch_junk(phase: int, weakened: bool) -> void:
	var origin = baron_junk_origin()
	var target: Vector2 = boss.throw_target
	var slam = str(boss.throw_kind) == "slam"
	# junk is hauled straight out of the arena debris (no shield pool
	# to spend since Dec 26, 2026 — overshields removed).
	burst(origin, Color(0.85, 0.6, 0.4), 18, 300.0)
	spawn_debris(origin, Color(0.6, 0.48, 0.38), 8, 260.0)
	if snd_z2.has("baron_throw"):
		play_sfx_at(snd_z2["baron_throw"], -2.5, 0.82 if slam else 1.0, boss.pos, 2)
	add_shake(5.0 if slam else 3.0)
	if slam:
		var sdir = (target - origin).normalized()
		var dist = origin.distance_to(target)
		ebullets.append({"pos": origin, "vel": sdir * 305.0, "r": 30.0,
			"life": dist / 305.0, "dmg": 26.0 * status_out_mult(boss), "junk": true, "slam": true,
			"kind": "container", "target": target, "rot": randf() * TAU,
			"spin": randf_range(-1.6, 1.6)})
		return
	var n = int(boss.throw_n)
	var base_a = (target - origin).angle()
	var kinds = ["plate", "engine", "plate", "engine", "container"]
	for ti in n:
		var kind = kinds[(ti + int(boss.throw_count)) % kinds.size()]
		if weakened:
			kind = "plate"
		var speed = 330.0 if weakened else (375.0 + float(phase) * 18.0)
		if kind == "engine":
			speed *= 0.92
		if kind == "container":
			speed *= 0.85
		var ta = base_a + (float(ti) - float(n - 1) * 0.5) * 0.17
		var vel = Vector2.from_angle(ta) * speed * randf_range(0.95, 1.05)
		var dmg = (14.0 if weakened else (19.0 if kind == "engine" else (22.0 if kind == "container" else 16.0))) * status_out_mult(boss)
		var jr = 17.0 if kind == "plate" else (20.0 if kind == "engine" else 24.0)
		ebullets.append({"pos": origin, "vel": vel, "r": jr,
			"life": origin.distance_to(target) / speed + 0.5, "dmg": dmg,
			"junk": true, "slam": false, "kind": kind, "target": target,
			"rot": randf() * TAU, "spin": randf_range(-4.2, 4.2)})


func junk_splinter(b: Dictionary, n: int, spread: float) -> void:
	# impact splinters: fast shards in a cone (volley) or ring (slam)
	burst(b.pos, Color(0.9, 0.62, 0.35), 20, 340.0)
	spawn_debris(b.pos, Color(0.62, 0.48, 0.36), 10, 320.0)
	spawn_smoke(b.pos, 4, 60.0)
	var base_a = b.vel.angle() if b.vel.length_squared() > 1.0 else 0.0
	for si in n:
		var sa = base_a + (TAU * float(si) / float(n) if spread >= TAU else randf_range(-spread, spread))
		ebullets.append({"pos": b.pos, "vel": Vector2.from_angle(sa) * randf_range(240.0, 320.0),
			"r": 6.5, "life": 0.6, "dmg": 7.0 * status_out_mult(boss), "junk_shard": true,
			"kind": "shard", "rot": randf() * TAU, "spin": randf_range(-9.0, 9.0)})


func junk_slam_impact(b: Dictionary) -> void:
	explosion_detail(b.pos, 125.0, Color(1.0, 0.58, 0.25), 1.8)
	rings.append({"pos": b.pos, "r": 24.0, "grow": 680.0, "life": 0.42, "max": 0.42, "color": Color(1.0, 0.62, 0.3)})
	add_shake(10.0)
	if snd_z2.has("baron_clank"):
		play_sfx_at(snd_z2["baron_clank"], -2.0, 0.62, b.pos, 3)
	if player.pos.distance_to(b.pos) < 118.0:
		damage_player(26.0, boss, b.pos)
	junk_splinter(b, 6, TAU)


func update_baron(delta: float) -> void:
	# Salvage Baron — anchored salvage mech on a wreck spine. He does not
	# chase, charge, or summon shells. He works the graveyard: crane,
	# weld repair, welder, vents, debris rain. Counterplay: ride out his
	# RAGE, burst the WEAKENED window, shoot reactor pods, interrupt the
	# weld, dodge rain. His crane grab is his DEFENSIVE stance.
	var def = boss_def()
	var phase = int(boss.phase)
	boss.t += delta
	boss.fight_t += delta
	update_boss_parts(delta)
	boss.flash = maxf(0.0, float(boss.flash) - delta * 5.0)
	var dps_cap = float(def.armor_dps[phase - 1])
	# Brittle armor: cryo weaken lets the DPS budget refill faster,
	# so the weaken window pays even against the armor cap.
	var brittle = 1.0 + (float(boss.get("weaken_pct", 0.0)) if float(boss.get("weaken_t", 0.0)) > 0.0 else 0.0)
	boss.armor_budget = minf(dps_cap * 1.6 * brittle, float(boss.armor_budget) + dps_cap * brittle * delta)
	boss.armor_note_t = maxf(0.0, float(boss.armor_note_t) - delta)
	boss.vuln_t = maxf(0.0, float(boss.get("vuln_t", 0.0)) - delta)
	boss.pod_note_t = maxf(0.0, float(boss.pod_note_t) - delta)
	# Combat statuses tick (rage -> weakened, defensive + 45s cooldown).
	# Raiju-9's DEFENSIVE comes from his crane grab, not sustained fire.
	status_tick(boss, delta, true)
	boss["fire_acc"] = maxf(0.0, float(boss.get("fire_acc", 0.0)) - delta * 30.0)
	boss.dmg_acc_t -= delta
	if boss.dmg_acc_t <= 0.0:
		boss.dmg_acc_t = 0.3
		if float(boss.dmg_acc) >= 1.0:
			add_floater(boss.pos + Vector2(randf_range(-30, 30), -82),
				str(int(float(boss.dmg_acc) * 10.0)), Color(0.75, 1.0, 0.92), 16, 0.55)
		boss.dmg_acc = 0.0
	if not boss.enraged and boss.fight_t > (35.0 if contract_active and contract_id == "early_enrage" else 90.0):
		boss.enraged = true
		if snd_z2.has("baron_clank"):
			play_sfx(snd_z2["baron_clank"], -2.0, 0.7, 3)
	var rate = 0.75 if boss.enraged else 1.0
	# anchored movement: slides along the wreck spine, keeps his distance
	if str(boss.get("pounce_state", "")) == "":
		# Raiju-9 prowls the widened arena: stalks wide of the
		# player, always moving (Dec 26 redesign).
		var anchor = Vector2(WORLD_CX + sin(boss.t * 0.5) * 265.0,
			clampf(player.pos.y - 335.0 + sin(boss.t * 0.83) * 34.0, 175.0, WORLD_H - 165.0))
		boss.pos = boss.pos.lerp(anchor, minf(1.0, delta * 1.2))
	boss.face = (player.pos - boss.pos).angle()
	# Head tracks the player with weight; legs cycle + raise.
	var want_head = (player.pos - boss.pos).angle()
	boss.head_a = float(boss.get("head_a", boss.face)) + clampf(angle_difference(float(boss.get("head_a", boss.face)), want_head), -delta * 2.6, delta * 2.6)
	boss.leg_ph = float(boss.get("leg_ph", 0.0)) + delta * (7.0 if str(boss.get("pounce_state", "")) == "pounce" else 3.2)
	var lr_t = 1.0 if str(boss.get("pounce_state", "")) == "tell" else (0.35 if str(boss.get("pounce_state", "")) == "pounce" else 0.0)
	boss["leg_raise"] = lerpf(float(boss.get("leg_raise", 0.0)), lr_t, minf(1.0, delta * 7.0))
	# --- magnet crane: hauls a wreck plate up as his DEFENSIVE stance
	# (Dec 26, 2026 — replaces the old debris shield pool). The grab only
	# braces him when the 45s status cooldown is ready and he is not
	# raging/weakened; between braces the crane just works the debris.
	boss.crane_t = float(boss.crane_t) - delta
	if boss.crane_state == "" and float(boss.crane_t) <= 0.0 and not boss_part_broken("crane"):
		boss.crane_state = "grab"
		boss.crane_t = 1.15
		if snd_z2.has("magnet"):
			play_sfx_at(snd_z2["magnet"], -5.0, 0.8, boss.pos)
	elif boss.crane_state == "grab" and float(boss.crane_t) <= 0.0:
		boss.crane_state = ""
		boss.crane_t = (11.0 if phase >= 2 else 8.0) * rate # arm gone: slower regrab
		if float(boss.get("def_cd", 0.0)) <= 0.0 and float(boss.get("rage_t", 0.0)) <= 0.0 and float(boss.get("status_weak_t", 0.0)) <= 0.0:
			status_start_defensive(boss, true) # plate up: half damage for 10s
		burst(boss.pos, Color(0.85, 0.6, 0.4), 30, 320.0)
		spawn_debris(boss.pos, Color(0.6, 0.48, 0.38), 12, 260.0)
		if snd_z2.has("baron_clank"):
			play_sfx_at(snd_z2["baron_clank"], -3.0, 1.0, boss.pos, 2)
	# --- aggressive junk hurling (Christopher, Dec 24): his signature
	#     attack now — frequent telegraphed wreckage, big damage.
	update_baron_junk(delta, phase, rate)
	update_shard_infusion(delta, phase)
	# --- WELD REPAIR (new Dec 24, replaces harpoon): Baron welds himself
	#     back together. Telegraphed channel; interrupt by dealing 70
	#     damage during it (reactor pods count extra via weak-point bonus).
	#     No player pull, no control loss — a DPS race, not a leash.
	boss.weld_t = float(boss.weld_t) - delta
	if float(boss.weld_on) > 0.0:
		boss.weld_on = float(boss.weld_on) - delta
		boss.hp = minf(boss.max_hp, boss.hp + 16.0 * delta * (0.65 if boss_part_broken("pod_l") else 1.0) * (0.65 if boss_part_broken("pod_r") else 1.0))
		if randf() < 0.85:
			burst(boss.pos + Vector2(randf_range(-70, 70), randf_range(-30, 50)),
				Color(1.0, 0.8, 0.3), 2, 190.0)
		if float(boss.weld_hp0) - boss.hp > 70.0:
			boss.weld_on = 0.0
			boss.weld_t = 13.0 * rate
			add_floater(boss.pos + Vector2(0, -120), "WELD INTERRUPTED!",
				Color(0.35, 0.95, 0.85), 17, 1.1)
			burst(boss.pos, Color(1.0, 0.65, 0.25), 26, 320.0)
		elif float(boss.weld_on) <= 0.0:
			boss.weld_t = 13.0 * rate
	elif float(boss.weld_t) <= 0.0 and boss.hp < boss.max_hp * 0.92 and not boss_part_broken("weld_arm"):
		boss.weld_on = 3.2
		boss.weld_hp0 = boss.hp
		add_floater(boss.pos + Vector2(0, -120), "RAIJU-9 IS RE-KNITTING CABLE — BURN IT!",
			Color(1.0, 0.65, 0.4), 16, 1.2)
		if snd_z2.has("welder"):
			play_sfx_at(snd_z2["welder"], -4.0, 0.9, boss.pos, 2)
	# --- welder sweep (reactor overcharge, phase 3+)
	if phase >= 3 and not boss_part_broken("welder"):
		boss.beam_t = float(boss.beam_t) - delta
		if boss.beam_state == "" and float(boss.beam_t) <= 0.0:
			boss.beam_state = "sweep"
			boss.beam_t = 2.3
			boss.beam_a = (player.pos - boss.pos).angle() - 0.85
			if snd_z2.has("welder"):
				play_sfx_at(snd_z2["welder"], -4.0, 0.75, boss.pos, 2)
		elif boss.beam_state == "sweep":
			boss.beam_a = float(boss.beam_a) + delta * 0.78
			var bdir = Vector2.from_angle(float(boss.beam_a))
			var rel2 = player.pos - boss.pos
			var along2 = rel2.dot(bdir)
			var side2 = absf(rel2.dot(bdir.orthogonal()))
			if along2 > 0.0 and along2 < 620.0 and side2 < 30.0:
				damage_player(7.0, boss)
			if randf() < 0.85:
				burst(boss.pos + bdir * randf_range(80.0, 560.0), Color(1.0, 0.85, 0.3), 2, 160.0)
			if float(boss.beam_t) <= 0.0:
				boss.beam_state = ""
				boss.beam_t = 7.5 * rate
	# --- fuel vents (phase 3+): burning zones deny ground
	if phase >= 3:
		boss.vent_t = float(boss.vent_t) - delta
		if float(boss.vent_t) <= 0.0:
			boss.vent_t = 6.5 * rate
			for vi in (1 if boss_part_broken("tank") else 3):
				var vp = player.pos + Vector2(randf_range(-260, 260), randf_range(-200, 200))
				vp.x = clampf(vp.x, 70.0, W - 70.0)
				vp.y = clampf(vp.y, 70.0, WORLD_H - 70.0)
				hazard_zones.append({"pos": vp, "r": 86.0, "life": 5.0, "max": 5.0})
			if snd_z2.has("fuel"):
				play_sfx_at(snd_z2["fuel"], -6.0, 0.85, boss.pos)
	# --- DEBRIS RAIN (new Dec 24, replaces vortex, phase 4): crane
	#     shakes the wreck spine; telegraphed wreckage impacts rain down.
	#     Arena hazard only — never drags the player.
	if phase >= 4:
		boss.rain_t = float(boss.rain_t) - delta
		if float(boss.rain_t) <= 0.0 and int(boss.rain_left) <= 0:
			boss.rain_left = 6 if boss_part_broken("tank") else 9
			boss.rain_tick = 0.0
			boss.rain_t = 11.0 * rate
			add_floater(boss.pos + Vector2(0, -120), "DEBRIS RAIN!",
				Color(1.0, 0.65, 0.4), 16, 1.0)
			if snd_z2.has("baron_clank"):
				play_sfx_at(snd_z2["baron_clank"], -4.0, 0.85, boss.pos, 2)
	if int(boss.get("rain_left", 0)) > 0:
		boss.rain_tick = float(boss.rain_tick) - delta
		if float(boss.rain_tick) <= 0.0:
			boss.rain_tick = 0.34
			boss.rain_left = int(boss.rain_left) - 1
			var rp = player.pos + Vector2(randf_range(-300, 300),
				randf_range(-240, 240))
			rp.x = clampf(rp.x, 70.0, W - 70.0)
			rp.y = clampf(rp.y, 70.0, WORLD_H - 70.0)
			hazard_zones.append({"pos": rp, "r": 74.0, "life": 0.85,
				"max": 0.85, "rain": true})
	# --- ARC POUNCE (Raiju-9 signature, Dec 26 concept): the wolf
	# IS the lightning — telegraph lane, then it arrives along it.
	var pst = str(boss.get("pounce_state", ""))
	if pst == "tell":
		boss.pounce_t2 = float(boss.get("pounce_t2", 0.0)) - delta
		boss.face = float(boss.get("pounce_dir", boss.face))
		if float(boss.pounce_t2) <= 0.0:
			boss.pounce_state = "pounce"
			boss.pounce_t2 = 0.62
			bolt_fx.append({"pos": boss.pos + Vector2(0, 40.0), "life": 0.28})
			play_sfx_at(snd_warn, -5.0, 1.8, boss.pos)
	elif pst == "pounce":
		boss.pounce_t2 = float(boss.get("pounce_t2", 0.0)) - delta
		var pd = Vector2.from_angle(float(boss.get("pounce_dir", 0.0)))
		boss.pos += pd * 1010.0 * delta
		boss.pos.x = clampf(boss.pos.x, 90.0, W - 90.0)
		boss.pos.y = clampf(boss.pos.y, 90.0, WORLD_H - 90.0)
		if randf() < 0.9:
			burst(boss.pos - pd * 60.0, Color(0.65, 0.8, 1.0), 2, 240.0)
		if float(boss.pounce_t2) <= 0.0 or boss.pos.distance_to(Vector2(boss.get("pounce_target", boss.pos))) < 46.0:
			boss.pounce_state = "recover"
			boss.pounce_t2 = 0.85
			burst(boss.pos, Color(0.65, 0.8, 1.0), 30, 430.0)
			spawn_debris(boss.pos, Color(0.55, 0.5, 0.45), 8, 320.0)
			add_shake(9.0)
			shard_strikes.append({"pos": boss.pos + pd * 90.0, "r": 58.0, "life": 0.5, "max": 0.5, "kind": "lightning"})
			play_sfx_at(snd_warn, -6.0, 1.5, boss.pos)
	elif pst == "recover":
		boss.pounce_t2 = float(boss.get("pounce_t2", 0.0)) - delta
		if float(boss.pounce_t2) <= 0.0:
			boss.pounce_state = ""
			boss.pounce_t = ([9.5, 8.5, 7.5, 6.5][phase - 1] + (3.0 if bool(boss.get("crane_shot_off", false)) else 0.0)) * rate
	else:
		boss.pounce_t = float(boss.get("pounce_t", 5.0)) - delta
		if float(boss.pounce_t) <= 0.0 and float(boss.get("weld_on", 0.0)) <= 0.0:
			boss.pounce_state = "tell"
			boss.pounce_t2 = 0.75
			boss.pounce_target = player.pos + player.vel * 0.3
			boss.pounce_dir = (Vector2(boss.pounce_target) - boss.pos).angle()
			add_floater(boss.pos + Vector2(0, -140), "ARC POUNCE!", Color(0.65, 0.85, 1.0), 18, 0.9)
			play_sfx_at(snd_warn, -6.0, 1.5, boss.pos)
	# --- RIBCAGE OVERCHARGE (Raiju-9, Dec 26 concept): the reactor
	# vents a radial arc fan across the arena. Dies with both pods.
	if phase >= 2 and not (boss_part_broken("pod_l") and boss_part_broken("pod_r")):
		if str(boss.get("over_state", "")) == "charge":
			boss.over_t2 = float(boss.get("over_t2", 0.0)) - delta
			if randf() < 0.8:
				burst(boss.pos + Vector2(randf_range(-70, 70), randf_range(-50, 50)), Color(0.65, 0.85, 1.0), 2, 220.0)
			if float(boss.over_t2) <= 0.0:
				boss.over_state = ""
				boss.over_t = 8.5 * rate
				var gap_a = (player.pos - boss.pos).angle()
				var start_a = randf() * TAU
				for i in 16:
					var a = start_a + TAU * float(i) / 16.0
					if absf(angle_difference(a, gap_a)) < 0.34:
						continue
					ebullets.append({"pos": boss.pos + Vector2.from_angle(a) * 70.0, "vel": Vector2.from_angle(a) * 195.0, "r": 6.0, "life": 5.0, "dmg": float(def.bullet_dmg) * status_out_mult(boss)})
				bolt_fx.append({"pos": boss.pos + Vector2(0, 30.0), "life": 0.28})
				burst(boss.pos, Color(0.65, 0.85, 1.0), 34, 430.0)
				add_shake(7.0)
				play_sfx_at(snd_nova, -5.0, 0.8, boss.pos)
		else:
			boss.over_t = float(boss.get("over_t", 7.0)) - delta
			if float(boss.over_t) <= 0.0:
				boss.over_state = "charge"
				boss.over_t2 = 0.65
				add_floater(boss.pos + Vector2(0, -140), "RIBCAGE OVERCHARGE!", Color(0.65, 0.85, 1.0), 18, 0.95)
				play_sfx_at(snd_warn, -6.0, 1.3, boss.pos)
	# --- pod deployment: working crew, not a shell gate
	boss.pod_t = float(boss.pod_t) - delta
	if float(boss.pod_t) <= 0.0:
		boss.pod_t = (15.0 if boss_part_broken("antenna") else 10.5) * rate
		if boss_adds_alive() < 6:
			boss_spawn_adds(2)
			add_floater(boss.pos + Vector2(0, -140), "PACK VOLTAGE!", Color(0.65, 0.85, 1.0), 16, 1.0)
	# hazard zones tick
	for hi in range(hazard_zones.size() - 1, -1, -1):
		if hi >= hazard_zones.size():
			continue # array cleared/filtered mid-iteration (boss death, special, repulser)
		var hz = hazard_zones[hi]
		hz.life -= delta
		if hz.get("rain", false):
			if hz.life <= 0.0:
				burst(hz.pos, Color(0.85, 0.55, 0.3), 22, 330.0)
				if snd_z2.has("baron_throw"):
					play_sfx_at(snd_z2["baron_throw"], -7.0, 1.15, hz.pos)
				if player.pos.distance_to(hz.pos) < float(hz.r):
					damage_player(9.0, boss, hz.pos)
				hazard_zones.remove_at(hi)
			continue
		if hz.life <= 0.0:
			hazard_zones.remove_at(hi)
			continue
		if player.pos.distance_to(hz.pos) < float(hz.r):
			damage_player(5.0, boss, hz.pos)
		if randf() < 0.5:
			burst(hz.pos + Vector2(randf_range(-60, 60), randf_range(-40, 40)),
				Color(1.0, 0.5, 0.18), 2, 130.0)
	if boss.hp < boss.max_hp * 0.55 and randf() < 0.6:
		var bsp = mk_particle(boss.pos + Vector2(randf_range(-55, 55), -40),
			Vector2(randf_range(-15, 15), randf_range(-120, -70)),
			Color(ORANGE, 0.8) if randf() < 0.4 else Color(0.47, 0.47, 0.55, 0.8), 1.1)
		bsp.r = randf_range(5.0, 10.0)
		bsp.kind = "smoke"
		add_particle(bsp)
	if boss.pos.distance_to(player.pos) < boss.r + player.r:
		damage_player(19.0 if str(boss.get("pounce_state", "")) == "pounce" else float(def.contact), boss)


# Ship special weapons (Christopher, Dec 23): unique per ship, 3 charges
# per run, screen-clearing vs trash, WEAK against boss ships (mini-boss
# and boss take capped chip damage through their normal defenses).
func use_special() -> void:
	if state not in ["playing", "boss", "warning"] or paused:
		return
	if special_charges <= 0:
		play_sfx(snd_hit, -6.0, 0.7)
		add_floater(player.pos + Vector2(0, -52), "SPECIAL EMPTY", Color(1, 0.5, 0.5), 16, 0.9)
		return
	special_charges -= 1
	run_specials_used += 1
	var ship = ship_def(str(player.get("ship_id", selected_ship)))
	banner_text = str(ship.get("special", "SPECIAL"))
	banner_t = 1.4
	var id = str(ship.id)
	var special_snd = snd_specials.get(id, null)
	if special_snd != null:
		play_sfx(special_snd, -1.5, 1.0, 4) # identifiable blind, per ship
	else:
		play_sfx(snd_evolution, -3.0, 0.9, 4)
		play_sfx(snd_nova, -2.0, 0.62, 4)
	duck_music(5.5, 0.55) # music dips under the special, ~0.8s total
	rumble(0.7, 1.0, 0.5)
	var special_shake = {"standard07": 12.0, "lancer": 9.0, "bastion": 8.0,
		"wraith": 7.0, "carrier": 8.0, "pyre": 11.0, "scavenger_ship": 9.0,
		"glasswing": 10.0}
	add_shake(float(special_shake.get(id, 10.0)))
	add_hitstop(0.05, 0.4)
	ebullets.clear() # every special clears enemy fire: breathing room
	match id:
		"standard07": # NOVA BOMB: clear trash, elites/mini/boss only chipped
			special_flash(Color(1.0, 0.85, 0.5))
			special_ring(player.pos, Color(1.0, 0.82, 0.4))
			for e in enemies.duplicate():
				if not on_screen(e.pos, 60.0):
					continue
				if e.get("mini", false) or e.get("reactor", false):
					damage_enemy(e, e.max_hp * 0.06, false, true)
				elif e.get("elite", false):
					damage_enemy(e, e.max_hp * 0.45, false, true)
				else:
					damage_enemy(e, 99999.0, false)
			special_boss_chip(0.015)
		"lancer": # CRYO BOMB: aimed blast ahead — freeze/shatter weak,
			# greatly weaken tough + boss (see cryo_bomb_detonate)
			var cryo_center = player.pos + Vector2.from_angle(player.angle) * 300.0
			# Keep the blast on screen so the aim always pays off visibly.
			cryo_center.x = clampf(cryo_center.x, cam.x + 70.0, cam.x + W - 70.0)
			cryo_center.y = clampf(cryo_center.y, cam.y + 70.0, cam.y + H - 70.0)
			beams.append({"from": player.pos, "to": cryo_center, "life": 0.22, "max": 0.22, "color": Color(0.68, 0.97, 1.0)})
			cryo_bomb_detonate(cryo_center)
		"bastion": # CATHEDRAL BELL: shockwave, shield, repair
			special_flash(Color(1.0, 0.92, 0.65))
			special_ring(player.pos, GOLD)
			for bk in 8:
				var ba = TAU * float(bk) / 8.0
				beams.append({"from": player.pos + Vector2.from_angle(ba) * 30.0, "to": player.pos + Vector2.from_angle(ba) * 340.0, "life": 0.34, "max": 0.34, "color": GOLD})
			rings.append({"pos": player.pos, "r": 120.0, "grow": 620.0, "life": 0.55, "max": 0.55, "color": Color(1.0, 0.92, 0.65)})
			player.shield = int(player.shield) + 2
			heal_player(35.0)
			player.invuln = maxf(player.invuln, 1.6)
			for e in enemies.duplicate():
				if e.pos.distance_to(player.pos) < 340.0:
					if e.get("mini", false) or e.get("reactor", false):
						damage_enemy(e, e.max_hp * 0.04, false, true)
					elif e.get("elite", false):
						damage_enemy(e, e.max_hp * 0.35, false, true)
					else:
						damage_enemy(e, 99999.0, false)
			special_boss_chip(0.01)
		"wraith": # VOID BLOSSOM: one press, blink-strike chain, no setup
			special_flash(Color(0.62, 0.55, 1.0))
			var targets: Array = []
			for e in enemies:
				if on_screen(e.pos, 40.0):
					targets.append(e)
			targets.sort_custom(func(a, b): return a.pos.distance_squared_to(player.pos) < b.pos.distance_squared_to(player.pos))
			var struck = 0
			var prev = player.pos
			for e in targets:
				if struck >= 16:
					break
				struck += 1
				afterimages.append({"pos": e.pos, "angle": (e.pos - prev).angle(), "life": 0.45})
				ghosts.append({"pos": e.pos, "angle": (e.pos - prev).angle(), "life": 0.4, "max": 0.4})
				burst(e.pos, Color(0.72, 0.62, 1.0), 18, 340.0)
				add_arc(prev, e.pos, Color(0.72, 0.62, 1.0), 4.2)
				starbursts.append({"pos": e.pos, "r": 10.0, "grow": 380.0, "life": 0.26, "max": 0.26, "color": Color(0.78, 0.7, 1.0)})
				prev = e.pos
				if e.get("mini", false) or e.get("reactor", false):
					damage_enemy(e, e.max_hp * 0.07, false, true)
				elif e.get("elite", false):
					damage_enemy(e, e.max_hp * 0.65, false, true)
				else:
					damage_enemy(e, 99999.0, false)
			player.invuln = maxf(player.invuln, 1.4)
			player.cloak_t = maxf(float(player.get("cloak_t", 0.0)), 1.4)
			add_floater(player.pos + Vector2(0, -52), "VOID BLOSSOM x%d" % struck, Color(0.78, 0.7, 1.0), 17, 1.1)
			special_boss_chip(0.015)
		"carrier": # WINGMATE STRIKE: swarm hits everything on screen
			special_flash(Color(0.55, 1.0, 0.8))
			for e in enemies.duplicate():
				if not on_screen(e.pos, 40.0):
					continue
				burst(e.pos, Color(0.55, 1.0, 0.65), 10, 260.0)
				beams.append({"from": player.pos, "to": e.pos, "life": 0.22, "max": 0.22, "color": Color(0.3, 0.85, 1.0)})
				if e.get("mini", false) or e.get("reactor", false):
					damage_enemy(e, e.max_hp * 0.07, false, true)
				elif e.get("elite", false):
					damage_enemy(e, e.max_hp * 0.55, false, true)
				else:
					damage_enemy(e, player.damage * 14.0, false, true)
			special_boss_chip(0.018)
		"pyre": # SOLAR FLARE: screen ignites, trash burns away
			special_flash(Color(1.0, 0.55, 0.25))
			special_ring(player.pos, ORANGE)
			player.pyre_heat = 0.0
			player.pyre_overheated = false
			for e in enemies.duplicate():
				if not on_screen(e.pos, 60.0):
					continue
				burst(e.pos, ORANGE, 12, 300.0)
				spawn_embers(e.pos, 5, ORANGE)
				if e.get("mini", false) or e.get("reactor", false):
					damage_enemy(e, e.max_hp * 0.06, false, true)
				elif e.get("elite", false):
					damage_enemy(e, e.max_hp * 0.5, false, true)
				else:
					damage_enemy(e, 99999.0, false)
			special_boss_chip(0.015)
		"scavenger_ship": # SCRAP STORM: vortex drags trash in, shreds it, pays out
			special_flash(Color(0.65, 1.0, 0.55))
			special_ring(player.pos, GREEN)
			rings.append({"pos": player.pos, "r": 320.0, "grow": -900.0, "life": 0.5,
				"max": 0.5, "color": Color(0.55, 1.0, 0.65)})
			var converted = 0
			for e in enemies.duplicate():
				if not on_screen(e.pos, 80.0):
					continue
				# everything gets dragged toward the Jackal first
				e.pos = e.pos.lerp(player.pos, 0.55 if not e.get("mini", false) else 0.12)
				burst(e.pos, Color(0.65, 1.0, 0.55), 8, 240.0)
				spawn_debris(e.pos, Color(0.65, 0.85, 0.55), 3, 320.0)
				if e.get("mini", false) or e.get("reactor", false):
					damage_enemy(e, e.max_hp * 0.05, false, true)
				elif e.get("elite", false):
					damage_enemy(e, e.max_hp * 0.5, false, true)
				else:
					converted += 1
					damage_enemy(e, 99999.0, false)
			for pk in pickups:
				pk.pos = pk.pos.lerp(player.pos, 0.8) # vacuum every pickup too
			shards += converted * 3
			heal_player(minf(40.0, float(converted) * 2.0))
			add_floater(player.pos + Vector2(0, -52), "SCRAP STORM +%d SHARDS" % (converted * 3), GREEN, 16, 1.1)
			special_boss_chip(0.01)
		"glasswing": # LISTENER SCREAM: shatter trash, freeze survivors
			special_flash(Color(0.75, 0.95, 1.0))
			special_ring(player.pos, ICE)
			spawn_debris(player.pos, Color(0.75, 0.95, 1.0), 22, 520.0)
			starbursts.append({"pos": player.pos, "r": 20.0, "grow": 820.0, "life": 0.42, "max": 0.42, "color": ICE})
			for e in enemies.duplicate():
				if not on_screen(e.pos, 60.0):
					continue
				if e.get("mini", false) or e.get("reactor", false):
					e["frozen_t"] = maxf(float(e.get("frozen_t", 0.0)), 1.2)
					damage_enemy(e, e.max_hp * 0.05, false, true)
				elif e.get("elite", false):
					e["frozen_t"] = maxf(float(e.get("frozen_t", 0.0)), 2.6)
					damage_enemy(e, e.max_hp * 0.5, false, true)
				else:
					damage_enemy(e, 99999.0, false)
			special_boss_chip(0.015)


func special_flash(col: Color) -> void:
	special_flash_col = col
	special_flash_t = 0.2
	flashes.append({"pos": player.pos, "r": 190.0, "life": 0.24, "max": 0.24, "color": col})


func special_ring(pos: Vector2, col: Color) -> void:
	rings.append({"pos": pos, "r": 24.0, "grow": 2600.0, "life": 0.55, "max": 0.55, "color": col})
	rings.append({"pos": pos, "r": 10.0, "grow": 1700.0, "life": 0.7, "max": 0.7, "color": Color.WHITE})
	rings.append({"pos": pos, "r": 60.0, "grow": 1150.0, "life": 0.8, "max": 0.8, "color": col})
	starbursts.append({"pos": pos, "r": 22.0, "grow": 760.0, "life": 0.4, "max": 0.4, "color": col})
	burst(pos, col, 60, 520.0)
	burst(pos, Color.WHITE, 34, 380.0)
	spawn_embers(pos, 26, col)
	spawn_debris(pos, col, 10, 420.0)


func special_boss_chip(frac: float) -> void:
	# Weak vs boss ships by design: capped chip through normal boss defenses.
	if boss.is_empty() or state != "boss":
		return
	damage_boss(boss.max_hp * frac, player.pos)
	add_floater(boss.pos + Vector2(0, -96), "SPECIAL RESISTED", Color(0.85, 0.87, 0.91), 14, 0.9)


func damage_boss(amount: float, from_pos: Vector2 = Vector2.INF, tick: bool = false,
		crit: bool = false, crit_mult: float = 1.0, hit_pos: Vector2 = Vector2.INF,
		beam_dir: Vector2 = Vector2.ZERO) -> void:
	if boss.is_empty() or state != "boss" or amount <= 0.0:
		return
	var def = boss_def()
	var dmg = amount
	if float(boss.get("frozen_t", 0.0)) > 0.0 and float(boss.get("cryo_fresh_t", 0.0)) <= 0.0:
		boss["frozen_t"] = 0.0
		dmg += player.damage * 6.0 # shatter bonus vs boss
		burst(boss.pos, Color(0.85, 0.98, 1.0), 34, 420.0)
		add_floater(boss.pos + Vector2(0, -float(boss.r) - 24), "SHATTER!", Color(0.85, 0.98, 1.0), 19, 0.95)
		play_sfx_at(snd_subzero, -4.0, 1.25, boss.pos)
	var src = player.pos if from_pos == Vector2.INF else from_pos
	var hit_at = src if hit_pos == Vector2.INF else hit_pos
	var to_src = (src - boss.pos).normalized()
	# Breakable part under the hit? Bullets pass the exact impact point;
	# beams/ticks from the player resolve along the aim ray instead.
	var part_hit: Dictionary = {}
	var part_bd = 1e9
	for part in boss.get("parts", []):
		if bool(part.broken):
			continue
		var pp = boss_part_pos(part)
		var pd = hit_at.distance_to(pp)
		if hit_pos == Vector2.INF and src == player.pos:
			var aim_dir = beam_dir if beam_dir != Vector2.ZERO else Vector2.from_angle(player.angle)
			var rel_p = pp - player.pos
			pd = absf(rel_p.cross(aim_dir)) if rel_p.dot(aim_dir) > 0.0 else 1e9
		if pd < float(part.r) + 16.0 and pd < part_bd:
			part_bd = pd
			part_hit = part
	var pod_hit = not part_hit.is_empty() and str(part_hit.id) in ["pod_l", "pod_r"]
	if pod_hit:
		dmg *= 1.6 # reactor pods keep their +60% weak-point pay
		if float(boss.pod_note_t) <= 0.0:
			boss.pod_note_t = 2.5
			add_floater(boss_part_pos(part_hit) + Vector2(0, -40), "REACTOR POD", Color(0.4, 0.95, 0.85), 15, 0.9)
	var weak_hit = false
	if float(boss.get("weak_t", 0.0)) > 0.0:
		var wid = str(boss.get("weak_id", ""))
		if wid == "core":
			weak_hit = hit_at.distance_to(boss.pos) < 46.0 or (hit_pos == Vector2.INF and src == player.pos)
		elif not part_hit.is_empty() and str(part_hit.id) == wid:
			weak_hit = true
	if crit and crit_mult > 1.0:
		dmg = dmg / crit_mult * (1.0 + (crit_mult - 1.0) * 0.4)
	if tick:
		dmg *= 0.55
	dmg = minf(dmg, boss.max_hp * float(def.hit_cap_frac))
	# RAGE (Dec 26, 2026): while raging the boss ignores ALL damage —
	# hull, parts, everything; hits spark off. The WEAKENED window after
	# the rage is the burst payoff (replaces the old shield/shell rules).
	if float(boss.get("rage_t", 0.0)) > 0.0:
		boss.flash = 0.5
		burst(boss.pos + to_src * (boss.r + 26.0), Color(0.85, 0.1, 0.18), 5, 230.0)
		if float(boss.get("status_note_t", 0.0)) <= 0.0:
			boss.status_note_t = 0.6
			add_floater(boss.pos + Vector2(0, -96), "RAGE — INVULNERABLE!", Color(1.0, 0.3, 0.32), 16, 0.7)
		return
	if float(boss.get("def_t", 0.0)) > 0.0:
		dmg *= DEF_TAKEN # defensive stance: half damage, parts included
	if float(boss.get("status_weak_t", 0.0)) > 0.0:
		dmg *= STATUS_WEAK_TAKEN # post-rage weakened: burst window
	var weaken_pct = float(boss.get("weaken_pct", 0.0)) if float(boss.get("weaken_t", 0.0)) > 0.0 else 0.0
	if not part_hit.is_empty() and float(part_hit.get("weaken_t", 0.0)) > 0.0:
		weaken_pct = maxf(weaken_pct, float(part_hit.get("weaken_pct", 0.0)))
	if weaken_pct > 0.0:
		dmg *= 1.0 + weaken_pct # Sub-Zero weakened boss/part hull
	if float(boss.get("acid_t", 0.0)) > 0.0:
		dmg *= 1.0 + 0.06 * float(clampi(int(boss.get("acid_stacks", 0)), 0, 5)) # melted boss armor
	var break_chunk = 0.0
	if not part_hit.is_empty():
		var pdmg = minf(dmg * (2.2 if weak_hit else 1.0), 34.0)
		part_hit.hp = float(part_hit.hp) - pdmg
		part_hit.flash = 1.0
		burst(boss_part_pos(part_hit), Color(1.0, 0.82, 0.4) if weak_hit else Color(0.85, 0.87, 0.91), 7, 240.0)
		if float(part_hit.hp) <= 0.0:
			break_chunk = break_boss_part(part_hit)
		if not weak_hit:
			dmg *= 0.45 # shooting hardware chips the hull; weak hits pay full
	if float(boss.get("vuln_t", 0.0)) > 0.0:
		dmg *= 1.25
	# armor DPS budget: triples can't melt him, sustained fire still counts
	var allowed = minf(dmg, float(boss.armor_budget))
	if allowed < dmg * 0.6 and float(boss.armor_note_t) <= 0.0 and amount >= 8.0:
		boss.armor_note_t = 3.0
		add_floater(boss.pos + Vector2(0, -84), "ARMOR ABSORBS IT", Color(0.85, 0.87, 0.91), 15, 0.9)
	boss.armor_budget = float(boss.armor_budget) - allowed
	dmg = allowed
	if weak_hit and float(boss.get("weak_pool", 0.0)) > 0.0:
		# Weak-point bonus bypasses the armor budget from a per-window
		# pool: aim extracts it fast, weak builds still get paid.
		var bonus = minf(amount * 0.85, float(boss.weak_pool))
		boss.weak_pool = float(boss.weak_pool) - bonus
		dmg += bonus
	dmg += break_chunk
	if dmg <= 0.0:
		return
	boss.hp -= dmg
	boss.flash = 1.0
	if dmg >= 2.0 and randf() < 0.5:
		impact_detail(src, to_src, Color(1.0, 0.82, 0.5), 0.9)
	boss.dmg_acc = float(boss.dmg_acc) + dmg
	boss["fire_acc"] = float(boss.get("fire_acc", 0.0)) + dmg # sustained-fire meter (Daidara defensive trigger)
	# phase thresholds 75 / 50 / 25%
	var frac = boss.hp / boss.max_hp
	var want_phase = 1
	if frac <= 0.25:
		want_phase = 4
	elif frac <= 0.5:
		want_phase = 3
	elif frac <= 0.75:
		want_phase = 2
	if boss.hp > 0.0 and want_phase > int(boss.phase):
		boss_enter_phase(want_phase)
	if boss.hp <= 0.0:
		burst(boss.pos, Color(1.0, 0.95, 0.69), 90, 420.0)
		burst(boss.pos, Color(1.0, 0.47, 0.28), 70, 340.0)
		burst(boss.pos, Color.WHITE, 60, 380.0)
		spawn_debris(boss.pos, Color(0.49, 0.42, 0.35), 26, 320.0)
		spawn_smoke(boss.pos, 22, 90.0)
		explosion_detail(boss.pos, 230.0, Color(1.0, 0.62, 0.25), 3.2)
		spawn_embers(boss.pos, 60, Color(1.0, 0.62, 0.22))
		starbursts.append({"pos": boss.pos, "r": 30.0, "grow": 900.0, "life": 0.5, "max": 0.5, "color": GOLD})
		flashes.append({"pos": boss.pos, "r": 150.0, "life": 0.22, "max": 0.22, "color": Color(1.0, 0.85, 0.55)})
		rings.append({"pos": boss.pos, "r": 30.0, "grow": 900.0, "life": 0.6, "max": 0.6, "color": Color(1.0, 0.82, 0.4)})
		rings.append({"pos": boss.pos, "r": 16.0, "grow": 620.0, "life": 0.8, "max": 0.8, "color": Color(1.0, 0.47, 0.28)})
		shake = maxf(shake, 12.0 if shake_on else 0.0)
		hitstop = maxf(hitstop, 0.09)
		if snd_sting_boss_death != null:
			play_sfx(snd_sting_boss_death, -1.5, 1.0, 4)
		else:
			play_sfx(snd_boss_down, -2.0, 1.0, 4)
		duck_music(6.0, 1.1)
		rumble(0.8, 1.0, 0.7)
		score += 10000
		if boss_spawn_run_time >= 0.0:
			boss_kill_time = maxf(0.0, run_time - boss_spawn_run_time)
		boss = {}
		ebullets.clear()
		for e in enemies:
			e["dead"] = true
		enemies.clear()
		enemy_grid.clear()
		var held_offers = pending_draft + pending_reactors
		if held_offers > 0:
			run_auto_salvage += held_offers * AUTO_SALVAGE_AMOUNT
			add_floater(player.pos + Vector2(0, -52),
				"+◆%d QUEUED DRAFTS" % (held_offers * AUTO_SALVAGE_AMOUNT), GOLD, 16, 1.6)
		pending_draft = 0; pending_reactors = 0; pending_boss = false
		fragments_recovered[zone_fragment_id()] = true # fragment recovered (unlocks next zone)
		state = "win"
		summary_sel = 0 if selected_stage == 0 else 1 # CONTINUE preselected; REPLAY after Zone 2
		save_best()
		# Title theme returns at the next bar boundary (update_music), so the
		# boss-death sting rings out before the menu score crossfades in.


func seeker_explode(b: Dictionary, exclude, skip_boss: bool = false) -> void:
	var radius: float = b.get("splash_r", 55.0)
	var sdmg: float = b.dmg * b.get("splash_frac", 0.65)
	play_sfx_at(snd_nova, -4.0 if oc("seeker") else -6.0, randf_range(0.72, 0.9) if oc("seeker") else randf_range(0.95, 1.15), b.pos)
	burst(b.pos, Color(1.0, 0.47, 0.28), 30, 380.0)
	burst(b.pos, Color(1.0, 0.82, 0.4), 16, 260.0)
	flashes.append({"pos": b.pos, "r": radius * 0.55, "life": 0.12, "max": 0.12, "color": Color(1.0, 0.7, 0.28)})
	rings.append({"pos": b.pos, "r": 10.0, "grow": radius / 0.18, "life": 0.3, "max": 0.3, "color": Color(1.0, 0.6, 0.3)})
	explosion_detail(b.pos, radius, Color(1.0, 0.55, 0.25), 1.0)
	for e in enemies.duplicate(): # per-missile, snapshot vs kill-erase
		if e == exclude or e.get("dead", false):
			continue
		if e.pos.distance_to(b.pos) < radius + e.r:
			damage_enemy(e, sdmg, false, true)
	if not skip_boss and not boss.is_empty() and state == "boss":
		if boss.pos.distance_to(b.pos) < radius + boss.r:
			damage_boss(sdmg, b.pos)


func start_seeker_flyoff(b: Dictionary) -> void:
	if b.get("flyoff", false):
		return
	b["flyoff"] = true
	b["target"] = null
	b.life = SEEKER_FLYOFF_TIME
	var dir: Vector2 = b.vel.normalized() if b.vel.length() > 1.0 else Vector2.UP
	b.vel = dir * 820.0 # clear boosted exit; update lerps it to full burn
	burst(b.pos, Color(1.0, 0.62, 0.25), 10, 240.0)
	spawn_smoke(b.pos - dir * 16.0, 3, 14.0)
	rings.append({"pos": b.pos, "r": 8.0, "grow": 220.0, "life": 0.22, "max": 0.22, "color": Color(1.0, 0.7, 0.28)})


func enforce_seeker_wait_cap() -> void:
	# Cap targetless seekers: oldest (longest searching) fly off first.
	var waiting: Array = []
	for ob in bullets:
		if ob.get("seeker", false) and not ob.get("flyoff", false) and float(ob.get("delay", 0.0)) <= 0.0:
			var ot = ob.get("target", null)
			if ot == null or ot.get("dead", false):
				waiting.append(ob)
	if waiting.size() > SEEKER_WAIT_MAX:
		waiting.sort_custom(func(a, b): return float(a.get("wait_t", 0.0)) > float(b.get("wait_t", 0.0)))
		for wi in range(waiting.size() - SEEKER_WAIT_MAX): # sorted oldest first
			start_seeker_flyoff(waiting[wi])


func update_bullets(delta: float) -> void:
	enforce_seeker_wait_cap()
	# Dec 26 optimization: build the seeker claimed-target set ONCE per
	# frame (was rebuilt inside every targetless seeker's retarget:
	# O(seekers x bullets) Dictionary churn). New locks register below;
	# claims released mid-frame refresh next frame (16ms), and the
	# nearest_enemy fallback below is claim-blind, so no seeker idles.
	seeker_claimed.clear()
	for ob0 in bullets:
		if ob0.get("seeker", false) and ob0.get("target", null) != null:
			seeker_claimed[ob0.target] = true
	for bi in range(bullets.size() - 1, -1, -1):
		if bi >= bullets.size():
			continue # array cleared/filtered mid-iteration (boss death, special, repulser)
		var b = bullets[bi]
		if b.get("delay", 0.0) > 0.0:
			b.delay -= delta
			b.pos = player.pos
			continue
		b.life -= delta
		if b.get("seeker", false):
			var target = b.get("target", null)
			if b.get("flyoff", false):
				target = null
				var fdir: Vector2 = b.vel.normalized() if b.vel.length() > 1.0 else Vector2.UP
				b.vel = b.vel.lerp(fdir * 1150.0, minf(1.0, delta * 6.0))
			elif target == null or target.get("dead", false):
				target = null
				var claimed = seeker_claimed # Dec 26 optimization: shared per-frame set (built in update_bullets)
				var bd2 = 1e9
				for e2 in enemies:
					if claimed.has(e2) or e2.get("dead", false) or not e2.get("entered", true) or float(e2.get("grace", 0.0)) > 0.0:
						continue
					var d2: float = e2.pos.distance_squared_to(b.pos)
					if d2 < bd2:
						bd2 = d2
						target = e2
				if target == null:
					target = nearest_enemy(b.pos)
				b.target = target
				if target != null:
					seeker_claimed[target] = true # Dec 26 optimization: register the new lock for later seekers this frame
			if target != null:
				if float(b.get("wait_t", 0.0)) > 0.1:
					b.life = maxf(b.life, 3.5) # waited, then locked: full travel time, not a weak seeker
				b["wait_t"] = 0.0
				var want: Vector2 = (target.pos - b.pos).normalized() * 430.0
				b.vel = b.vel.lerp(want, minf(1.0, delta * 5.0))
			elif not b.get("flyoff", false):
				b["wait_t"] = float(b.get("wait_t", 0.0)) + delta
				b.life = maxf(b.life, 0.5) # search timer governs waiting, not bullet life
				# Slow search weave instead of stacking across the screen.
				var sdir: Vector2 = b.vel.normalized() if b.vel.length() > 1.0 else Vector2.UP
				sdir = sdir.rotated(sin(time * 2.2 + b.pos.x * 0.01 + b.pos.y * 0.007) * delta * 0.9)
				b.vel = b.vel.lerp(sdir * 150.0, minf(1.0, delta * 2.5))
				if float(b["wait_t"]) >= SEEKER_LOCK_WAIT:
					start_seeker_flyoff(b)
			var oc_seeker = oc("seeker")
			for tp in (3 if oc_seeker and quality == 0 else 1):
				var fp = mk_particle(b.pos, -b.vel * 0.12 + Vector2(randf_range(-34, 34), randf_range(-34, 34)), Color(1.0, 0.7, 0.28) if randf() < 0.5 else Color(1.0, 0.4, 0.16), 0.55)
				fp.r = randf_range(2.6, 4.6) if oc_seeker else fp.r
				add_particle(fp)
			var sm = mk_particle(b.pos, Vector2(randf_range(-15, 15), 60), Color(0.75, 0.75, 0.82, 0.8), 0.8)
			sm.r = 7.5 if oc_seeker else 4.6; sm.kind = "smoke"
			add_particle(sm)
		if b.get("cryo", false):
			var cryo_dest = Vector2.INF
			if b.get("cryo_boss", false) and not boss.is_empty() and state == "boss":
				cryo_dest = boss_weak_pos()
			elif b.get("target", null) != null and not b.target.get("dead", false):
				cryo_dest = b.target.pos
			if cryo_dest != Vector2.INF:
				var cryo_want: Vector2 = (cryo_dest - b.pos).normalized() * 640.0
				b.vel = b.vel.lerp(cryo_want, minf(1.0, delta * 3.4))
			if particles.size() < particle_cap() and randf() < 0.75:
				var cp2 = mk_particle(b.pos, Vector2(randf_range(-24, 24), randf_range(-24, 24)), Color(0.68, 0.97, 1.0), 0.34)
				cp2.r = randf_range(1.8, 3.4)
				add_particle(cp2)
		if b.get("rail", false):
			# spiral energy wisps shed off the orb shell + unstable sparks
			var bdir = b.vel.normalized()
			var bperp = Vector2(-bdir.y, bdir.x)
			var b_unstable = b.get("unstable", false)
			var b_sun = int(b.get("sun", 0))
			var bcol = rail_shell_color(b_unstable, b.get("god", false) or b_sun > 0)
			var wisps = maxi(1, int(round(float(3 + int(b.get("rail_level", 1)) + b_sun * 3) * fx_scale())))
			for tp in wisps:
				if particles.size() >= particle_cap():
					break
				var wa = time * 14.0 + TAU * float(tp) / float(wisps) + randf_range(-0.5, 0.5)
				var tp_pos: Vector2 = b.pos + bperp * cos(wa) * b.r * 0.85 - bdir * randf_range(0.0, b.r * 1.6)
				var fire_col = bcol
				if b_sun > 0:
					fire_col = Color(1.0, 0.58, 0.14) if randf() < 0.55 else Color(1.0, 0.84, 0.34)
				var rp2 = mk_particle(tp_pos, -b.vel * 0.06 + bperp * sin(wa) * 130.0, fire_col,
					0.5 if b_sun > 0 else 0.32)
				rp2.r = randf_range(2.4, 5.0) * (1.0 + float(b_sun) * 0.55)
				add_particle(rp2)
			# sun corona shedding + occasional smoke: a trail of fire, not wisps
			if b_sun > 0:
				var shed = maxi(1, int(round(float(2 + b_sun * 2) * fx_scale())))
				for tp in shed:
					if particles.size() >= particle_cap():
						break
					var sa2 = randf() * TAU
					var spos2 = b.pos + Vector2.from_angle(sa2) * b.r * randf_range(0.75, 1.05)
					var fp3 = mk_particle(spos2,
						Vector2.from_angle(sa2) * randf_range(70.0, 210.0) - b.vel * 0.05,
						Color(1.0, 0.5, 0.12) if randf() < 0.6 else Color(1.0, 0.8, 0.3),
						randf_range(0.3, 0.6))
					fp3.r = randf_range(3.2, 6.8) * (1.3 if b_sun >= 2 else 1.0)
					add_particle(fp3)
				if quality == 0 and randf() < 0.35 and particles.size() < particle_cap():
					var sm2 = mk_particle(b.pos - bdir * b.r * 0.7,
						Vector2(randf_range(-24, 24), randf_range(-24, 24)) - b.vel * 0.03,
						Color(0.42, 0.36, 0.34, 0.6), 0.85)
					sm2.r = randf_range(7.0, 12.0)
					sm2.kind = "smoke"
					add_particle(sm2)
			if b_unstable and particles.size() < particle_cap():
				var sa = randf() * TAU
				var sp2 = mk_particle(b.pos + Vector2.from_angle(sa) * b.r,
					Vector2.from_angle(sa) * randf_range(120.0, 300.0) - b.vel * 0.04,
					Color(1.0, 0.78, 0.4), 0.22)
				sp2.r = randf_range(1.6, 3.0)
				add_particle(sp2)
		if b.pierce > 0 and randf() < 0.45:
			var pp = mk_particle(b.pos, -b.vel * 0.08, Color(0.22, 1.0, 0.6), 0.22)
			pp.r = 2.6; add_particle(pp)
		if b.get("slug", false):
			for tp in 3:
				var sp = mk_particle(b.pos - b.vel.normalized() * randf_range(0.0, 44.0), Vector2(randf_range(-36, 36), randf_range(-36, 36)), Color(1.0, 0.62, 0.25), 0.3)
				sp.r = randf_range(2.0, 4.2)
				add_particle(sp)
		if b.get("cannon", false) and player.get("tempest", 0) > 0 and randf() < 0.55:
			var tp2 = mk_particle(b.pos, Vector2(randf_range(-70, 70), randf_range(-70, 70)), Color(0.85, 0.72, 1.0), 0.18)
			tp2.r = randf_range(1.2, 2.4)
			add_particle(tp2)
		if b.ricochet > 0 and randf() < 0.6:
			var rp = mk_particle(b.pos, Vector2(randf_range(-30, 30), randf_range(-30, 30)), Color(1.0, 0.82, 0.4), 0.25)
			rp.r = 1.8; add_particle(rp)
		if upgrades.get("magnet", 0) >= 2:
			pass
		if b.get("missile", false):
			# Unguided: burns straight, accelerating off the rail.
			var mdir: Vector2 = b.vel.normalized() if b.vel.length() > 1.0 else Vector2.UP
			var mspeed = minf(float(b.get("max_speed", 800.0)), b.vel.length() + float(b.get("accel", 0.0)) * delta)
			b.vel = mdir * mspeed
			b["smoke_t"] = float(b.get("smoke_t", 0.0)) - delta
			if float(b["smoke_t"]) <= 0.0 and particles.size() < particle_cap():
				b["smoke_t"] = 0.028
				var tail = b.pos - mdir * 13.0
				var sm3 = mk_particle(tail, -mdir * 55.0 + Vector2(randf_range(-16, 16), randf_range(-16, 16)), Color(0.78, 0.78, 0.84, 0.72), randf_range(0.55, 0.9))
				sm3.r = randf_range(2.5, 4.2); sm3.kind = "smoke"
				add_particle(sm3)
				var fp4 = mk_particle(tail, -mdir * 130.0 + Vector2(randf_range(-26, 26), randf_range(-26, 26)), Color(1.0, 0.62, 0.25) if randf() < 0.6 else Color(1.0, 0.85, 0.45), 0.22)
				fp4.r = randf_range(1.4, 2.4)
				add_particle(fp4)
		b.pos += b.vel * delta
		if b.get("flak", false):
			b.fuse -= delta
			if particles.size() < particle_cap() and randf() < 0.8:
				var fp2 = mk_particle(b.pos, Vector2(randf_range(-25, 25), randf_range(-25, 25)), Color(1.0, 0.62, 0.25), 0.3)
				fp2.r = randf_range(2.0, 3.6)
				add_particle(fp2)
			if b.fuse <= 0.0:
				bullets.erase(b)
				explode_flak(b)
			continue # shells detonate on fuse, never on contact
		# ricochet off corridor walls
		var half = corridor_half(b.pos.y)
		if absf(b.pos.x - W / 2) > half and b.ricochet > 0:
			b.ricochet -= 1
			b.vel.x = -b.vel.x
			b.dmg *= 1.7 if upgrades.get("ricochet", 0) >= 4 else (1.6 if upgrades.get("bulletstorm", 0) > 0 or upgrades.get("swarmsovereign", 0) > 0 else 1.45)
			b.pos.x = W / 2 + signf(b.pos.x - W / 2) * half
			burst(b.pos, Color(1.0, 0.82, 0.4), 8, 160.0)
			rings.append({"pos": b.pos, "r": 4.0, "grow": 150.0, "life": 0.2, "max": 0.2, "color": Color(1.0, 0.82, 0.4)})
			play_sfx_at(snd_ricochet, -7.0, randf_range(0.9, 1.2), b.pos)
		if b.life <= 0.0 or b.pos.y < -60.0 or b.pos.y > WORLD_H + 60.0 or b.pos.x < -160.0 or b.pos.x > W + 160.0:
			bullets.erase(b)
			continue
		var consumed = false
		# spatial-hash candidates only (was: duplicate ALL enemies per bullet)
		for e in enemies_near(b.pos, b.r + 44.0):
			if e.get("dead", false) or e in b.hit or not e.get("entered", true) or float(e.get("grace", 0.0)) > 0.0:
				continue # bullets pass through entering enemies
			if b.pos.distance_squared_to(e.pos) < (b.r + e.r) * (b.r + e.r):
				b.hit.append(e)
				if b.get("lance", false):
					burst(e.pos, Color(0.65, 0.9, 1.0), 14, 320.0)
					if e.get("mini", false) or e.get("reactor", false):
						damage_enemy(e, e.max_hp * 0.015, false, true)
					elif e.get("elite", false):
						damage_enemy(e, e.max_hp * 0.5, false, true)
					else:
						damage_enemy(e, 99999.0, false)
					continue
				if b.get("lancer_slow", false):
					apply_lancer_slow_enemy(e)
				if b.get("cryo", false):
					apply_cryo_enemy(e, 1)
				if b.get("light", false):
					burst(e.pos, Color(1.0, 0.85, 0.45), 8, 240.0) # dawnlight impact
				if b.get("burn", false):
					var burn_dps = player.damage * 2.4 * float(b.get("burn_mult", 1.0))
					if float(e.get("saw_burn_t", 0.0)) <= 0.0 or burn_dps >= float(e.get("saw_burn_dps", 0.0)):
						e["saw_burn_dps"] = burn_dps
					e["saw_burn_t"] = maxf(float(e.get("saw_burn_t", 0.0)), float(b.get("burn_time", 1.6)))
					burst(e.pos, Color(1.0, 0.42, 0.16) if b.get("overheated", false) else Color(1.0, 0.62, 0.25), 10 if b.get("overheated", false) else 6, 220.0 if b.get("overheated", false) else 200.0)
				hit_enemy(e, b.dmg, b.pos, b.get("god", false) or b.get("force_crit", false), b.get("cannon", false), b.get("void_delete", false))
				if b.get("light", false) and e.get("dead", false) and player.hp > 0.0 and player.hp < player.max_hp:
					player.hp = minf(player.max_hp, player.hp + 0.25) # light mends a little on a kill
					burst(player.pos, Color(1.0, 0.88, 0.5), 5, 130.0)
				if b.get("rail", false) and int(b.get("rail_level", 1)) >= 3:
					# fully-upgraded orb detonates energy off everything it touches
					burst(e.pos, rail_shell_color(b.get("unstable", false), b.get("god", false)), 12, 320.0)
					if upgrades.get("solar", 0) > 0 and time - float(b.get("solar_cd", -1.0)) > 0.12:
						b.solar_cd = time
						flashes.append({"pos": e.pos, "r": 130.0, "life": 0.16, "max": 0.16, "color": Color(1.0, 0.8, 0.35)})
						for other in enemies.duplicate():
							if other != e and not other.get("dead", false) and other.pos.distance_to(e.pos) < 140.0 + other.r:
								damage_enemy(other, b.dmg * 0.35, false, true)
					if rings.size() < 40:
						rings.append({"pos": e.pos, "r": b.r * 0.5, "grow": 420.0, "life": 0.24, "max": 0.24,
							"color": rail_shell_color(b.get("unstable", false), b.get("god", false))})
				if b.get("seeker", false):
					seeker_explode(b, e)
				elif float(b.get("splash_r", 0.0)) > 0.0:
					seeker_explode(b, e) # detonator-fused shots explode on hit
				if b.get("rail", false):
					continue # pierces EVERYTHING, full damage, no falloff
				if b.get("prism", false):
					# Prism tower: struck ship beams out to nearby ships
					# at once; the shot itself is spent (no chaining).
					prism_tower_beams(e.pos, b.dmg, b.hit)
					consumed = true
					break
				if upgrades.get("pinball", 0) > 0 and b.ricochet > 0 and int(b.get("pinball_bounces", 0)) < 6 and not b.get("seeker", false) and not b.get("shrapnel", false):
					# Pinball Barrage: bounce enemy-to-enemy, gaining damage
					var pb_target = null
					var pb_bd = 340.0
					for other in enemies_near(b.pos, 384.0):
						if other.get("dead", false) or other in b.hit or not other.get("entered", true) or float(other.get("grace", 0.0)) > 0.0:
							continue
						var od: float = other.pos.distance_to(b.pos)
						if od < pb_bd:
							pb_bd = od
							pb_target = other
					if pb_target != null:
						b.ricochet -= 1
						b["pinball_bounces"] = int(b.get("pinball_bounces", 0)) + 1
						b.dmg *= 1.6 if upgrades.get("bulletstorm", 0) > 0 or upgrades.get("swarmsovereign", 0) > 0 else 1.45
						b.vel = (pb_target.pos - b.pos).normalized() * maxf(b.vel.length(), 720.0)
						b.life = maxf(b.life, 0.55)
						burst(b.pos, Color(1.0, 0.82, 0.4), 8, 180.0)
						play_sfx_at(snd_ricochet, -7.0, randf_range(0.95, 1.25), b.pos)
						break # redirected: not consumed
				if b.pierce > 0:
					b.pierce -= 1
				else:
					consumed = true
				break
		if not consumed and not boss.is_empty() and state == "boss" and not b.get("boss_hit", false):
			if boss_bullet_hit(b.pos, b.r):
				var crit = b.get("god", false) or b.get("force_crit", false) or randf() < player.crit
				if crit:
					starbursts.append({"pos": b.pos, "r": 8.0, "grow": 260.0, "life": 0.22, "max": 0.22, "color": Color(1.0, 0.82, 0.4)})
					add_floater(b.pos + Vector2(0, -16), "CRIT " + str(int(b.dmg * player.crit_mult * 10)), Color(1.0, 0.82, 0.4), 24, 0.7)
					if time - last_crit_sfx > 0.18:
						last_crit_sfx = time
						play_sfx(snd_crit, -7.0)
				else:
					add_floater(b.pos + Vector2(0, -14), str(int(b.dmg * 10)), Color(0.87, 0.96, 1.0), 15, 0.65)
					if time - last_hit_sfx > 0.055:
						last_hit_sfx = time
						play_sfx_at(snd_enemy_hits[randi() % snd_enemy_hits.size()], -5.0, (0.9 + minf(float(streak), 40.0) * 0.011) * randf_range(0.96, 1.05), b.pos)
				burst(b.pos, Color(0.49, 0.98, 1.0), 6, 170.0)
				if b.get("lancer_slow", false):
					apply_lancer_slow_boss()
				if b.get("cryo", false):
					apply_cryo_boss(b.pos)
				if b.get("burn", false):
					var boss_burn_dps = player.damage * 2.4 * float(b.get("burn_mult", 1.0))
					if float(boss.get("burn_t", 0.0)) <= 0.0 or boss_burn_dps >= float(boss.get("burn_dps", 0.0)):
						boss["burn_dps"] = boss_burn_dps
					boss["burn_t"] = maxf(float(boss.get("burn_t", 0.0)), float(b.get("burn_time", 1.6)))
					burst(b.pos, Color(1.0, 0.42, 0.16), 8, 200.0)
				damage_boss(boss.max_hp * 0.002 if b.get("lance", false) else b.dmg * (player.crit_mult if crit else 1.0), b.pos, false, crit and not b.get("lance", false), player.crit_mult, b.pos)
				if b.get("prism", false):
					# Prism tower off the boss: beams out to nearby escorts
					# simultaneously, then a weaker second tier.
					prism_tower_beams(b.pos, b.dmg, [])
				if b.get("seeker", false):
					seeker_explode(b, null, true)
				elif float(b.get("splash_r", 0.0)) > 0.0:
					seeker_explode(b, null, true)
				if b.get("rail", false):
					b.boss_hit = true # slug keeps going through the boss
				else:
					consumed = true
		if consumed:
			bullets.erase(b)
	for bi in range(ebullets.size() - 1, -1, -1):
		if bi >= ebullets.size():
			continue # array cleared/filtered mid-iteration (boss death, special, repulser)
		var b = ebullets[bi]
		b.life -= delta
		b.pos += b.vel * delta
		if b.get("junk", false) or b.get("junk_shard", false) or b.get("boulder", false) or b.get("plate", false):
			b["rot"] = float(b.get("rot", 0.0)) + float(b.get("spin", 3.0)) * delta
		if b.get("boulder", false):
			b["trail_t"] = float(b.get("trail_t", 0.0)) - delta
			if float(b["trail_t"]) <= 0.0:
				b["trail_t"] = 0.05
				spawn_debris(b.pos - b.vel.normalized() * 26.0,
					Color(0.55, 0.46, 0.38), 1, 70.0)
				spawn_smoke(b.pos - b.vel.normalized() * 30.0, 1, 26.0)
		if b.get("junk", false) and b.get("slam", false) and (b.life <= 0.05 or b.pos.distance_to(b.get("target", b.pos)) < 30.0):
			junk_slam_impact(b)
			ebullets.erase(b)
			continue
		if b.get("junk", false) and not b.get("slam", false) and b.life <= 0.0:
			junk_splinter(b, 4, 0.55)
			ebullets.erase(b)
			continue
		if b.get("wreck", false):
			b["split_t"] = float(b.get("split_t", 1.15)) - delta
			if float(b["split_t"]) <= 0.0:
				b["wreck"] = false
				b.r = 9.0
				b.dmg = 8.0
				for si in [-0.42, 0.42]:
					ebullets.append({"pos": b.pos, "vel": b.vel.rotated(si) * 1.12,
						"r": 6.0, "life": 3.0, "dmg": 7.0})
				burst(b.pos, Color(0.85, 0.6, 0.4), 16, 260.0)
				spawn_debris(b.pos, Color(0.6, 0.48, 0.38), 6, 240.0)
		if b.life <= 0.0 or not on_screen(b.pos, 220.0):
			if b.get("boulder", false) and on_screen(b.pos, 60.0):
				burst(b.pos, Color(0.85, 0.62, 0.4), 20, 340.0)
				spawn_debris(b.pos, Color(0.55, 0.46, 0.38), 10, 320.0)
				for sh in 3:
					var sa2 = b.vel.angle() + randf_range(-0.7, 0.7)
					ebullets.append({"pos": b.pos,
						"vel": Vector2.from_angle(sa2) * randf_range(220.0, 290.0),
						"r": 6.5, "life": 0.6, "dmg": 7.0, "junk_shard": true,
						"kind": "shard", "rot": randf() * TAU,
						"spin": randf_range(-9.0, 9.0)})
			ebullets.erase(b)
		elif has_contract("ghost_step") and player.dash_time > 0.0 and b.pos.distance_squared_to(player.pos) < (b.r + player.r) * (b.r + player.r):
			pass # Ghost Step: bullet passes through, not consumed
		elif b.pos.distance_squared_to(player.pos) < (b.r + player.r * 0.8) * (b.r + player.r * 0.8):
			ebullets.erase(b)
			if b.get("junk", false) or b.get("boulder", false) or b.get("plate", false):
				burst(b.pos, Color(0.95, 0.62, 0.32), 26, 380.0)
				spawn_debris(b.pos, Color(0.62, 0.48, 0.36), 12, 340.0)
				add_shake(7.0)
			damage_player(float(b.get("dmg", 5.0)), null, b.pos - b.vel * 0.18)
		elif has_contract("near_miss") and not b.get("grazed", false) and not b.get("junk", false) and not b.get("boulder", false):
			var gd: float = b.pos.distance_to(player.pos)
			if gd > b.r + player.r * 0.8 and gd < b.r + player.r + 22.0:
				b["grazed"] = true
				run_graze_salvage += 2
				if run_graze_salvage % 10 == 0:
					add_floater(player.pos + Vector2(0, -44), "NEAR-MISS +◆%d" % run_graze_salvage, GOLD, 13, 0.9)
	enforce_seeker_wait_cap() # delay-expired / target-died this frame


func hit_enemy(e: Dictionary, dmg: float, at: Vector2, force_crit: bool = false, from_cannon: bool = false, void_delete: bool = false) -> void:
	if e.get("dead", false) or not e.get("entered", true) or float(e.get("grace", 0.0)) > 0.0:
		return
	var crit = force_crit or randf() < player.crit
	var total = dmg * (player.crit_mult if crit else 1.0)
	if crit:
		add_floater(at + Vector2(0, -16), "CRIT " + str(int(total * 10)), Color(0.85, 0.7, 1.0) if void_delete else Color(1.0, 0.82, 0.4), 24, 0.7)
		if void_delete:
			void_delete_fx(e.pos, maxf(38.0, e.r * 1.9), false, false)
		else:
			starbursts.append({"pos": at, "r": 8.0, "grow": 260.0, "life": 0.22, "max": 0.22, "color": Color(1.0, 0.82, 0.4)})
			burst(at, Color(1.0, 0.82, 0.4), 16, 260.0)
			impact_detail(at, (at - player.pos).normalized(), Color(1.0, 0.82, 0.4), 1.8)
		# no per-crit hitstop: at high fire rates it read as constant stutter
		if time - last_crit_sfx > 0.18:
			last_crit_sfx = time
			play_sfx(snd_crit, -7.0)
		last_hit_sfx = time
	else:
		add_floater(at + Vector2(0, -14), str(int(total * 10)), Color(0.85, 0.7, 1.0) if void_delete else Color(0.87, 0.96, 1.0), 15, 0.65)
		if void_delete:
			void_delete_fx(e.pos, maxf(34.0, e.r * 1.7), false, false)
		else:
			burst(at, Color(0.49, 0.98, 1.0), 6, 170.0)
			impact_detail(at, (at - player.pos).normalized(), Color(0.49, 0.98, 1.0), 0.8)
		if time - last_hit_sfx > 0.055:
			last_hit_sfx = time
			play_sfx_at(snd_enemy_hits[randi() % snd_enemy_hits.size()], -5.0, (0.9 + minf(float(streak), 40.0) * 0.011) * randf_range(0.96, 1.05) * (1.28 if void_delete else 1.0), e.pos)
	if player.chain > 0:
		# Tempest Engine: cannon hits arc further, prefer fresh targets, then
		# RE-HIT already-arced enemies — the storm feeds itself. Arc cap per
		# shot keeps perf sane at lightning-gun fire rates.
		var tempest = player.get("tempest", 0) > 0 and from_cannon
		var jumps = mini(6, player.chain + 2) if tempest else player.chain
		var arc_range = 215.0 if tempest else 190.0
		var from: Vector2 = e.pos
		var current = e
		var visited: Array = [e]
		for i in jumps:
			var best = null
			var bd = arc_range
			var revisit = false
			for other in enemies_near(from, arc_range):
				if other in visited or other.get("dead", false) or not other.get("entered", true) or float(other.get("grace", 0.0)) > 0.0:
					continue
				var d: float = other.pos.distance_to(from)
				if d < bd:
					bd = d
					best = other
			if best == null and tempest:
				bd = arc_range
				for other in visited:
					if other == current or other.get("dead", false):
						continue
					var d2: float = other.pos.distance_to(from)
					if d2 < bd:
						bd = d2
						best = other
						revisit = true
			if best == null:
				break
			add_arc(from, best.pos, Color(0.88, 0.78, 1.0) if tempest else Color(0.35, 0.65, 1.0), 4.6 if tempest else (6.5 if oc("chain") else 3.5))
			if void_delete:
				void_delete_fx(best.pos, maxf(34.0, best.r * 1.7), false, false)
			else:
				rings.append({"pos": best.pos, "r": 6.0, "grow": 190.0, "life": 0.25, "max": 0.25, "color": Color(0.78, 0.57, 1.0)})
				burst(best.pos, Color(0.85, 0.72, 1.0) if tempest else Color(0.78, 0.57, 1.0), 10, 200.0)
				starbursts.append({"pos": best.pos, "r": 7.0, "grow": 300.0, "life": 0.2, "max": 0.2, "color": Color(0.85, 0.72, 1.0)})
			if time - last_zap_sfx > 0.09:
				last_zap_sfx = time
				play_sfx_at(snd_zaps[randi() % snd_zaps.size()], -4.5 if oc("chain") or tempest else -6.0, randf_range(1.15, 1.45) if tempest else (randf_range(1.1, 1.4) if oc("chain") else randf_range(0.8, 1.0)), e.pos)
			if not revisit:
				visited.append(best)
			current = best
			from = best.pos
			damage_enemy(best, total * (0.4 if revisit else (0.6 if tempest else 0.8)), true, false, 0, Vector2.INF, void_delete)
	if player.explosive > 0:
		var radius = 55.0 + player.explosive * 28.0
		if void_delete:
			void_delete_fx(at, radius, true, false)
		else:
			play_sfx(snd_nova, -4.0 if oc("explosive") or oc("torpedo") else -6.0, randf_range(0.72, 0.9) if oc("explosive") or oc("torpedo") else randf_range(0.9, 1.1))
			burst(at, Color(1.0, 0.47, 0.28), 44, 420.0)
			burst(at, Color(1.0, 0.82, 0.4), 22, 300.0)
			flashes.append({"pos": at, "r": radius * 0.55, "life": 0.12, "max": 0.12, "color": Color(1.0, 0.7, 0.28)})
			rings.append({"pos": at, "r": 14.0, "grow": radius / 0.2, "life": 0.34, "max": 0.34, "color": Color(1.0, 0.82, 0.4)})
			rings.append({"pos": at, "r": 10.0, "grow": radius / 0.28, "life": 0.28, "max": 0.28, "color": Color(1.0, 0.47, 0.28)})
			spawn_smoke(at, 6, 55.0)
			spawn_embers(at, 10, Color(1.0, 0.62, 0.25))
		for other in enemies.duplicate():
			if other != e and not other.get("dead", false) and other.pos.distance_to(at) < radius + other.r:
				damage_enemy(other, total * 0.6, true, false, 0, Vector2.INF, void_delete)
				if player.storm_nova > 0 and randf() < 0.5:
					add_arc(at, other.pos, Color(0.35, 0.65, 1.0), 2.5)
	damage_enemy(e, total, false, false, 0, Vector2.INF, void_delete)

# --- Combat statuses (Christopher, Dec 26, 2026): BOSSES ONLY.
# Non-boss enemies keep their bubble overshields (restored Dec 26 —
# "the bubbles were fine before") and never rage or brace. Bosses have
# NO overshield; their defense is this status cycle instead.
# RAGE: triggers at every boss phase break. While raging: +50% damage
# dealt and ALL incoming damage ignored for 3s. Then WEAKENED for 3s:
# +50% damage taken, -40% damage dealt. Then back to normal.
# DEFENSIVE: 10s stance at half damage taken, once per 45s.
# Daidara trigger: sustained fire (fire_acc meter, ~120 capped damage).
# Raiju-9 trigger: his crane grab hauls a wreck plate up as the stance
# (only braces when the 45s cooldown is ready).
const RAGE_DUR := 3.0
const RAGE_WEAK_DUR := 3.0
const RAGE_DEALT := 1.5
const STATUS_WEAK_TAKEN := 1.5
const STATUS_WEAK_DEALT := 0.6
const DEF_DUR := 10.0
const DEF_CD := 45.0
const DEF_TAKEN := 0.5


func status_out_mult(ent: Dictionary) -> float:
	# Outgoing damage multiplier from combat statuses (rage hits harder,
	# post-rage weakened hits softer). Applied at bullet creation and in
	# damage_player for contact/direct hits.
	if float(ent.get("rage_t", 0.0)) > 0.0:
		return RAGE_DEALT
	if float(ent.get("status_weak_t", 0.0)) > 0.0:
		return STATUS_WEAK_DEALT
	return 1.0


func status_start_rage(ent: Dictionary, is_boss_ent: bool) -> void:
	ent["rage_t"] = RAGE_DUR
	ent["rage_used"] = true
	ent["status_weak_t"] = 0.0
	ent["def_t"] = 0.0
	var r = float(ent.get("r", 30.0))
	# Rage ignition burst is deep CRIMSON, no flames/embers (Christopher
	# Dec 26, 2026: he doesn't like the fire look on rage).
	burst(ent.pos, Color(0.78, 0.06, 0.14), 30, 380.0)
	rings.append({"pos": ent.pos, "r": r + 8.0, "grow": 560.0, "life": 0.4, "max": 0.4, "color": Color(0.85, 0.08, 0.16)})
	add_floater(ent.pos + Vector2(0, -r - 26), "RAGE!", Color(1.0, 0.3, 0.32), 20, 1.2)
	if snd_boss_roar != null:
		play_sfx_at(snd_boss_roar, -2.0, 0.9, ent.pos, 3)
	add_shake(7.0)


func status_start_weakened(ent: Dictionary, is_boss_ent: bool) -> void:
	ent["status_weak_t"] = RAGE_WEAK_DUR
	var r = float(ent.get("r", 30.0))
	burst(ent.pos, Color(0.75, 0.72, 0.68), 12, 240.0)
	spawn_smoke(ent.pos, 4, 40.0)
	add_floater(ent.pos + Vector2(0, -r - 26), "WEAKENED!", Color(1.0, 0.82, 0.4), 19 if is_boss_ent else 15, 1.2)
	if snd_sting_armor_break != null:
		play_sfx_at(snd_sting_armor_break, -5.0, 1.15, ent.pos, 2) # crack sting


func status_start_defensive(ent: Dictionary, is_boss_ent: bool) -> void:
	ent["def_t"] = DEF_DUR
	ent["def_cd"] = DEF_CD
	ent["fire_acc"] = 0.0
	var r = float(ent.get("r", 30.0))
	burst(ent.pos, Color(0.62, 0.75, 0.9), 10, 220.0)
	add_floater(ent.pos + Vector2(0, -r - 26), "BRACED — HALF DAMAGE", Color(0.65, 0.8, 1.0), 16 if is_boss_ent else 13, 1.2)
	if snd_z2.has("baron_clank"):
		play_sfx_at(snd_z2["baron_clank"], -5.0, 0.9, ent.pos, 2) # metal brace clank
	elif snd_shield != null:
		play_sfx_at(snd_shield, -6.0, 0.7, ent.pos, 2)


func status_tick(ent: Dictionary, delta: float, is_boss_ent: bool) -> void:
	# Rage burns down into the weakened window; defensive stance and its
	# 45s cooldown tick here. Sustained-fire meter decays at call sites.
	# RAGE TREMBLE (Christopher, Dec 26, 2026): while raging the boss
	# shudders in place. The offset applied last tick is subtracted
	# first, then a fresh one is added at the end — pure visual, the
	# boss's real position never drifts.
	if is_boss_ent:
		ent.pos -= Vector2(float(ent.get("tremble_x", 0.0)), float(ent.get("tremble_y", 0.0)))
	if float(ent.get("rage_t", 0.0)) > 0.0:
		ent["rage_t"] = maxf(0.0, float(ent["rage_t"]) - delta)
		if float(ent["rage_t"]) <= 0.0:
			status_start_weakened(ent, is_boss_ent)
	elif float(ent.get("status_weak_t", 0.0)) > 0.0:
		ent["status_weak_t"] = maxf(0.0, float(ent["status_weak_t"]) - delta)
	ent["def_t"] = maxf(0.0, float(ent.get("def_t", 0.0)) - delta)
	ent["def_cd"] = maxf(0.0, float(ent.get("def_cd", 0.0)) - delta)
	ent["status_note_t"] = maxf(0.0, float(ent.get("status_note_t", 0.0)) - delta)
	if is_boss_ent:
		if float(ent.get("rage_t", 0.0)) > 0.0:
			ent["tremble_x"] = randf_range(-3.2, 3.2)
			ent["tremble_y"] = randf_range(-3.2, 3.2)
		else:
			ent["tremble_x"] = 0.0
			ent["tremble_y"] = 0.0
		ent.pos += Vector2(float(ent["tremble_x"]), float(ent["tremble_y"]))


func damage_enemy(e: Dictionary, amount: float, _from_chain: bool, show_number: bool = false, deton_depth: int = 0, from_pos: Vector2 = Vector2.INF, void_delete: bool = false) -> void:
	if e.get("dead", false):
		return
	if not e.get("entered", true) or float(e.get("grace", 0.0)) > 0.0:
		return # spawn protection: no off-screen clearing
	var dmg = amount
	if e.get("mini", false):
		dmg = minf(dmg, e.max_hp * 0.12) # mini per-hit cap (shield replaces frontal armor)
	# Unified shield rule (Christopher, Dec 24): a visible shield BLOCKS
	# hull damage completely until broken — overflow on the breaking hit
	# is discarded, no chip-through. Break = VULNERABLE: +25% hull damage
	# taken for 3s, gold ring, shatter burst.
	if float(e.get("shield_hp", 0.0)) > 0.0:
		var absorbed = minf(dmg, float(e["shield_hp"]))
		e["shield_hp"] = float(e["shield_hp"]) - absorbed
		e["shield_flash"] = 1.0
		var hit_src = player.pos if from_pos == Vector2.INF else from_pos
		e["shield_hit_a"] = (hit_src - e.pos).angle()
		e.flash = 0.6
		burst(e.pos + (player.pos - e.pos).normalized() * (e.r + 8.0), Color(0.45, 0.95, 1.0), 5, 210.0)
		if show_number:
			add_floater(e.pos + Vector2(0, -e.r - 14), str(int(absorbed * 10)), Color(0.45, 0.95, 1.0), 14, 0.6)
		if float(e["shield_hp"]) <= 0.0:
			e["shield_hp"] = 0.0
			e["vuln_t"] = 3.0
			spawn_debris(e.pos, Color(0.55, 0.9, 1.0), 14, 320.0)
			burst(e.pos, Color(0.65, 0.98, 1.0), 24, 360.0)
			spawn_embers(e.pos, 10, Color(0.65, 0.98, 1.0))
			starbursts.append({"pos": e.pos, "r": 10.0, "grow": 420.0, "life": 0.26, "max": 0.26, "color": Color(0.65, 0.98, 1.0)})
			rings.append({"pos": e.pos, "r": e.r + 6.0, "grow": 520.0, "life": 0.4, "max": 0.4, "color": Color(1.0, 0.82, 0.4)})
			add_floater(e.pos + Vector2(0, -e.r - 16), "SHIELD DOWN — VULNERABLE!", Color(1.0, 0.82, 0.4), 16, 1.1)
			if snd_shield != null:
				play_sfx_at(snd_shield, -5.0, 0.75, e.pos, 2)
		return # hull untouched while shield was up
	if float(e.get("vuln_t", 0.0)) > 0.0:
		dmg *= 1.25
	if float(e.get("weaken_t", 0.0)) > 0.0:
		dmg *= 1.0 + float(e.get("weaken_pct", 0.0)) # Sub-Zero weakened hull
	if float(e.get("acid_t", 0.0)) > 0.0:
		dmg *= 1.0 + 0.08 * float(clampi(int(e.get("acid_stacks", 0)), 0, 5)) # Acid Bomb melted armor
	if float(e.get("frozen_t", 0.0)) > 0.0 and dmg > 0.0 and float(e.get("cryo_fresh_t", 0.0)) <= 0.0 and not e.get("cryo_shattering", false): # any damage shatters frozen ice
		e["cryo_shattering"] = true
		e["frozen_t"] = 0.0
		e["cryo_stacks"] = 0
		dmg += cryo_shatter_enemy(e, false, void_delete)
		e["cryo_shattering"] = false
	if show_number:
		add_floater(e.pos + Vector2(0, -e.r - 6), str(int(dmg * 10)), Color(0.87, 0.96, 1.0), 14, 0.6)
	e.hp -= dmg
	e.flash = 1.0
	fusion_on_hit(e)
	if show_number and not void_delete and randf() < 0.4:
		impact_detail(e.pos, (e.pos - player.pos).normalized(), Color(1.0, 0.85, 0.6), 0.7)
	if e.get("mini", false) and e.hp > 0.0 and int(e.get("phase", 1)) == 1 and e.hp <= e.max_hp * 0.5:
		# mini phase 2 at 50%: armor cracks, speed + radial bursts, fresh
		# smaller shield goes up (visible) — break it again
		e["phase"] = 2
		e["radial_t"] = 2.2
		e.speed *= 1.45
		e["shield_hp"] = 10.0
		e["shield_max"] = 10.0
		e["vuln_t"] = 0.0
		burst(e.pos, Color(1.0, 0.82, 0.4), 30, 340.0)
		spawn_debris(e.pos, Color(0.85, 0.87, 0.91), 8, 280.0)
		rings.append({"pos": e.pos, "r": 16.0, "grow": 460.0, "life": 0.4, "max": 0.4,
			"color": Color(1.0, 0.82, 0.4)})
		play_sfx_at(snd_nova, -5.0, 0.8, e.pos)
	if e.hp <= 0.0:
		kill_enemy(e, deton_depth, void_delete)

func void_delete_fx(pos: Vector2, outer_radius: float, big: bool = false, play_sound: bool = true) -> void:
	# Void Needles delete a ship (Christopher Dec 26, 2026): violet
	# particles and rings collapse inward. No fireball, debris, smoke,
	# outward shockwave, shake, or explosion boom.
	var outer = clampf(outer_radius, 30.0, 150.0)
	rings.append({"pos": pos, "r": outer, "grow": -outer / 0.28, "life": 0.28, "max": 0.28, "color": Color(0.68, 0.45, 1.0)})
	rings.append({"pos": pos, "r": outer * 0.68, "grow": -outer * 0.68 / 0.22, "life": 0.22, "max": 0.22, "color": Color(0.91, 0.84, 1.0)})
	var n = maxi(1, int(round(clampf(outer * (0.34 if big else 0.27), 10.0, 36.0) * fx_scale())))
	n = mini(n, maxi(0, particle_cap() - particles.size()))
	for i in n:
		var a = randf() * TAU
		var dist = outer * randf_range(0.55, 1.05)
		var start = pos + Vector2.from_angle(a) * dist
		var vel = (pos - start).normalized() * (dist / 0.22) * randf_range(0.85, 1.15)
		vel += Vector2.from_angle(a + PI / 2.0) * randf_range(-42.0, 42.0)
		var col = Color(0.68, 0.45, 1.0) if randf() < 0.55 else (Color(0.91, 0.84, 1.0) if randf() < 0.65 else Color.WHITE)
		var p = mk_particle(start, vel, col, 0.32)
		p.r = randf_range(1.7, 3.6 if big else 3.0)
		add_particle(p)
	if play_sound and snd_blackhole != null and (big or time - last_void_delete_sfx > 0.07):
		last_void_delete_sfx = time
		play_sfx_at(snd_blackhole, -4.5 if big else -7.0, randf_range(1.18, 1.32) if big else randf_range(1.38, 1.58), pos, 2 if big else 1)


func kill_enemy(e: Dictionary, deton_depth: int = 0, void_delete: bool = false) -> void:
	if not void_delete and float(e.get("frozen_t", 0.0)) > 0.0 and not e.get("cryo_shattering", false):
		e["cryo_shattering"] = true
		e["frozen_t"] = 0.0
		cryo_shatter_enemy(e, true) # frozen kill shatters into neighbours
	release_bugs_from(e) # hullborer bugs spread off the dying hull
	e["dead"] = true
	enemies.erase(e)
	run_kills += 1
	streak += 1
	streak_t = 3.0
	if streak >= 10:
		streak_pop_t = 0.18
	best_chain = maxi(best_chain, streak)
	var streak_names = {25: "RAMPAGE", 50: "MASSACRE", 100: "UNSTOPPABLE", 150: "GATEKEEPER BAIT", 200: "CORRIDOR LEGEND"}
	if streak_names.has(streak):
		banner_text = streak_names[streak] + "  x" + str(streak)
		banner_t = 1.8
		play_sfx(snd_streak, -7.0, 1.0 + minf(float(streak), 200.0) / 2000.0)
	var big: bool = e.type in ["bulwark", "tug", "magnet", "carrier"]
	var is_mini: bool = e.get("mini", false) or e.get("reactor", false)
	var is_elite: bool = e.get("elite", false)
	if void_delete:
		void_delete_fx(e.pos, clampf(e.r * 2.5, 48.0, 125.0), big or is_mini or is_elite)
		if death_ghosts.size() < [24, 16, 10][quality]:
			death_ghosts.append({"pos": e.pos, "angle": (player.pos - e.pos).angle(), "type": e.type,
				"r": e.r, "reactor": e.reactor, "life": 0.34, "max": 0.34, "void": true})
	else:
		# Kill pitch ladder: booms climb with the streak, trackable through noise
		var ladder = 0.92 + minf(float(streak), 48.0) * 0.014
		if big or time - last_boom_sfx > 0.07:
			last_boom_sfx = time
			if big and snd_booms_big.size() > 0:
				play_sfx_at(snd_booms_big[randi() % snd_booms_big.size()], -2.0, ladder * randf_range(0.82, 0.9), e.pos, 2)
				duck_music(2.5)
			elif snd_booms.size() > 0:
				play_sfx_at(snd_booms[randi() % snd_booms.size()], -2.5, ladder * randf_range(0.98, 1.04), e.pos)
			else:
				play_sfx(snd_boom_big if big else snd_boom, -1.4)
		flashes.append({"pos": e.pos, "r": 70.0 if big else 44.0, "life": 0.14, "max": 0.14, "color": Color(1.0, 0.95, 0.85)})
		if death_ghosts.size() < [24, 16, 10][quality]:
			death_ghosts.append({"pos": e.pos, "angle": (player.pos - e.pos).angle(), "type": e.type,
				"r": e.r, "reactor": e.reactor, "life": 0.32, "max": 0.32})
		burst(e.pos, Color(1.0, 0.95, 0.69), 26 if big else 14, 340.0 if big else 260.0)
		spawn_crystal_shards(e.pos, 4 if big else 2, 260.0 if big else 200.0) # Dec 24 tune: was 9/5, read as shard spam at density
		burst(e.pos, Color(1.0, 0.47, 0.28), 34 if big else 18, 300.0 if big else 230.0)
		burst(e.pos, e.color, 44 if big else 24, 380.0 if big else 300.0)
		burst(e.pos, Color.WHITE, 16 if big else 10, 200.0)
		spawn_debris(e.pos, e.color, 10 if big else 5, 240.0 if big else 180.0)
		spawn_smoke(e.pos, 8 if big else 4, 70.0)
		rings.append({"pos": e.pos, "r": 26.0 if big else 16.0, "grow": 720.0 if big else 520.0, "life": 0.34, "max": 0.34, "color": Color(1.0, 0.82, 0.4)})
		rings.append({"pos": e.pos, "r": 8.0, "grow": 480.0 if big else 340.0, "life": 0.42, "max": 0.42, "color": Color(1.0, 0.47, 0.28)})
		explosion_detail(e.pos, (120.0 if big else 74.0) * clampf(e.r / 24.0, 0.7, 1.8), e.color, 1.6 if big else 0.85)
		if e.get("elite", false) or e.get("mini", false) or e.get("reactor", false):
			starbursts.append({"pos": e.pos, "r": 16.0, "grow": 620.0, "life": 0.36, "max": 0.36, "color": GOLD})
			rings.append({"pos": e.pos, "r": 20.0, "grow": 860.0, "life": 0.55, "max": 0.55, "color": GOLD})
		add_shake(10.0 if (big or is_mini) else (6.0 if is_elite else 2.2))
		if is_mini:
			add_hitstop(0.09, 0.6) # mini-boss down: the big beat
			rumble(0.55, 0.9, 0.4)
		elif is_elite:
			add_hitstop(0.04, 0.45) # elite micro-freeze, capped vs density
			rumble(0.35, 0.6, 0.22)
		elif big:
			add_hitstop(0.07, 0.5) # small kills: no hitstop (stutter at density)
			rumble(0.4, 0.65, 0.25)
	if e.type == "fuelpod":
		if void_delete:
			# Deleted before cook-off: implosion still hurts nearby rogues,
			# but there is no fuel explosion and no point-blank player damage.
			aoe_damage(e.pos, 95.0, player.damage * 1.5, false, deton_depth + 1, false, false, true)
		else:
			# Fuel pods cook off: hurts rogues around it (chain them), not you
			# unless you are point blank when it goes.
			aoe_damage(e.pos, 95.0, player.damage * 1.5, false, deton_depth + 1, false, false)
			if e.pos.distance_to(player.pos) < 80.0:
				damage_player(8.0, e)
			if snd_z2.has("fuel"):
				play_sfx_at(snd_z2["fuel"], -4.0, randf_range(0.92, 1.05), e.pos)
	score += int(e.score * multiplier)
	shards += 8 if big else 1
	multiplier = minf(9.0, multiplier + 0.25)
	mult_timer = 3.0
	if e.reactor:
		if e.type == "carrier" and not void_delete: # prize-ship death ceremony
			rings.append({"pos": e.pos, "r": 20.0, "grow": 900.0, "life": 0.6, "max": 0.6, "color": Color(0.78, 0.57, 1.0)})
			burst(e.pos, Color(0.78, 0.57, 1.0), 42, 380.0)
		if e.type == "carrier":
			add_floater(e.pos + Vector2(0, -56), "◆ REACTOR CORE DROPPED", Color(0.85, 0.7, 1.0), 17, 1.5)
			if snd_reactor != null:
				play_sfx_at(snd_reactor, -4.0, 1.0, e.pos)
		pickups.append({"pos": e.pos, "vel": Vector2(0, 26), "r": 13.0, "reactor": true, "repair": 0.0})
		if float(e.get("repair_drop", 0.0)) > 0.0:
			# Repair beside the Fusion Reactor (+20 early carrier, +35 later)
			pickups.append({"pos": e.pos + Vector2(34, 10), "vel": Vector2(20, 30), "r": 11.0, "reactor": false, "repair": float(e.repair_drop)})
	elif float(e.get("repair_drop", 0.0)) > 0.0:
		# Non-carrier mini-boss: big repair instead of a second Reactor
		pickups.append({"pos": e.pos, "vel": Vector2(0, 30), "r": 11.0, "reactor": false, "repair": float(e.repair_drop)})
	elif e.get("elite", false):
		# Elites always drop repair (+25, raised Dec 24)
		pickups.append({"pos": e.pos, "vel": Vector2(0, 30), "r": 10.0, "reactor": false, "repair": 25.0})
	elif randf() < 0.55:
		pickups.append({"pos": e.pos, "vel": Vector2(randf_range(-30, 30), 40), "r": 5.0, "reactor": false, "repair": 0.0})
	# Scavenger Core: heal per kill, token-bucket capped per second
	var scav_lvl = effective_level("scavenger")
	if scav_lvl > 0 and player.hp > 0.0:
		var per_kill: float = [0.35, 0.6, 0.9, 1.5][clampi(scav_lvl, 1, 4) - 1]
		if upgrades.get("carriongod", 0) > 0 or upgrades.get("bloodengine", 0) > 0 or upgrades.get("harvestfield", 0) > 0:
			per_kill *= 1.8
		var want = minf(per_kill, player.scav_budget)
		var healed = minf(want, player.max_hp - player.hp)
		if want > healed and overheal_cap() > 0.0:
			player.overheal = minf(overheal_cap(), player.overheal + (want - healed))
			healed = want
		if healed > 0.0:
			player.scav_budget -= healed
			player.hp = minf(player.max_hp, player.hp + healed)
			if randf() < 0.25:
				burst(player.pos, GREEN, 3, 120.0)
	if upgrades.get("bloodengine", 0) > 0:
		player.blood_heat = minf(1.0, player.blood_heat + 0.08) # BLOOD ENGINE momentum
	# Detonator Rounds: kill explosion, chains with depth + perf caps
	var deton_lvl = effective_level("detonator")
	if deton_lvl > 0 and deton_depth < 3 and player.deton_count < 12:
		player.deton_count += 1
		var dr: float = [62.0, 78.0, 95.0, 130.0][clampi(deton_lvl, 1, 4) - 1]
		var ddmg = player.damage * [1.6, 2.4, 3.4, 5.5][clampi(deton_lvl, 1, 4) - 1]
		if upgrades.get("clusterrounds", 0) > 0 or upgrades.get("carriongod", 0) > 0 or upgrades.get("bloodengine", 0) > 0:
			dr *= 1.35; ddmg *= 1.5
		if void_delete:
			void_delete_fx(e.pos, dr, true, false)
		else:
			play_sfx_at(snd_nova, -7.5, randf_range(0.95, 1.1), e.pos)
			burst(e.pos, Color(1.0, 0.47, 0.28), 20, 340.0)
			spawn_embers(e.pos, 10, Color(1.0, 0.55, 0.25))
			spawn_debris(e.pos, Color(1.0, 0.62, 0.3), 4, 320.0)
			flashes.append({"pos": e.pos, "r": dr * 0.55, "life": 0.11, "max": 0.11, "color": Color(1.0, 0.6, 0.3)})
			rings.append({"pos": e.pos, "r": 10.0, "grow": dr / 0.18, "life": 0.28, "max": 0.28, "color": Color(1.0, 0.47, 0.28)})
		aoe_damage(e.pos, dr, ddmg, false, deton_depth + 1, false, false, void_delete)
		if upgrades.get("clusterrounds", 0) > 0 and deton_depth == 0:
			for i in 6: # Cluster Rounds shrapnel spray
				var sa = TAU * float(i) / 6.0 + randf_range(-0.2, 0.2)
				bullets.append({"pos": e.pos, "vel": Vector2.from_angle(sa) * 620.0,
					"r": 3.2, "dmg": player.damage * 0.6, "pierce": 0, "ricochet": player.ricochet,
					"life": 0.4, "hit": [], "shrapnel": true, "void_delete": void_delete})
		if upgrades.get("chainreaction", 0) > 0:
			var arc_n = 0
			for other in enemies_near(e.pos, 254.0):
				if arc_n >= 3:
					break
				if other.get("dead", false) or not other.get("entered", true):
					continue
				if other.pos.distance_to(e.pos) > dr and other.pos.distance_to(e.pos) < 210.0:
					add_arc(e.pos, other.pos, Color(0.35, 0.65, 1.0), 3.8)
					burst(other.pos, Color(0.85, 0.72, 1.0), 8, 200.0)
					damage_enemy(other, ddmg * 0.6, true, true, deton_depth + 1, Vector2.INF, void_delete)
					arc_n += 1
	if state in ["playing", "warning"]:
		kills += 1
		while kills >= next_upgrade_at:
			draft_prev_at = next_upgrade_at
			drafts_earned += 1
			next_upgrade_at += mini(DRAFT_INTERVAL_MAX,
				DRAFT_INTERVAL_BASE + drafts_earned * DRAFT_INTERVAL_GROWTH)
			pending_draft += 1 # presented at frame end, never mid-frame
		if state == "playing" and kills >= zone_goal():
			pending_boss = true # after any queued draft/reactor

func overheal_cap() -> float:
	if upgrades.get("carriongod", 0) > 0:
		return 120.0
	if upgrades.get("harvestfield", 0) > 0:
		return 60.0
	return 0.0


func heal_player(amount: float, show_floater: bool = true) -> float:
	var healed = minf(amount, player.max_hp - player.hp)
	if healed < amount and overheal_cap() > 0.0:
		# Harvest Field / CARRION GOD: overflow becomes ablative shield
		player.overheal = minf(overheal_cap(), player.overheal + (amount - healed))
	if healed <= 0.0:
		return 0.0
	player.hp += healed
	if show_floater:
		add_floater(player.pos + Vector2(0, -40), "+" + str(int(roundf(healed))) + " HULL", GREEN, 18, 1.0)
	burst(player.pos, GREEN, 14, 170.0)
	return healed


func repulser_params() -> Dictionary:
	# Repulser Shield (Christopher, Dec 25, 2026): on hull damage, a
	# reflect bubble surrounds the ship for 2.5s — enemy ships pushed
	# away, enemy fire reflected back — then 50s cooldown. Higher
	# levels shorten cooldown and widen the bubble; LV4 lasts 3s.
	var lvl = clampi(effective_level("repulser"), 1, 4)
	var cd = [50.0, 45.0, 40.0, 30.0][lvl - 1]
	var duration = [2.5, 2.5, 2.5, 3.0][lvl - 1]
	var radius = [88.0, 98.0, 108.0, 128.0][lvl - 1]
	var force = [620.0, 700.0, 780.0, 940.0][lvl - 1]
	var stagger = [0.55, 0.7, 0.85, 1.1][lvl - 1]
	var dmg = 0.0
	if upgrades.get("blastwave", 0) > 0 or upgrades.get("thornsov", 0) > 0:
		cd *= 0.7
		radius += 24.0
		dmg = player.damage * (4.0 if upgrades.get("thornsov", 0) > 0 else 3.0)
	if upgrades.get("shockwave", 0) > 0:
		cd *= 0.65
		radius += 30.0
		force *= 1.25
		stagger += 0.3
		dmg = player.damage * 3.0
	if upgrades.get("thornharvest", 0) > 0:
		dmg = maxf(dmg, player.damage * 2.0)
	return {"cd": cd, "duration": duration, "radius": radius, "force": force, "stagger": stagger, "dmg": dmg}


func reflect_ebullet(b: Dictionary) -> void:
	# Enemy fire bounces off the bubble back the way it came, faster,
	# now damaging enemies. Heavy junk/boulders shatter instead.
	if b.get("junk", false) or b.get("boulder", false) or b.get("junk_shard", false):
		burst(b.pos, Color(0.85, 0.62, 0.4), 12, 300.0)
		spawn_debris(b.pos, Color(0.6, 0.48, 0.36), 5, 260.0)
		return
	var back: Vector2 = -b.vel
	if back.length() < 1.0:
		back = (b.pos - player.pos).normalized() * 420.0
	bullets.append({"pos": b.pos, "vel": back * 1.3, "r": maxf(float(b.get("r", 5.0)), 5.5),
		"dmg": player.damage * 3.0 + float(b.get("dmg", 5.0)) * 0.15, "pierce": 1,
		"ricochet": 0, "life": 1.6, "hit": [], "reflected": true})
	burst(b.pos, Color(0.55, 0.95, 1.0), 5, 200.0)


func update_repulser_bubble(delta: float) -> void:
	# While the bubble is up: reflect enemy fire touching it and keep
	# shoving enemy ships out of it. Boss resists the push.
	var rp = repulser_params()
	var radius = float(rp.radius)
	for bi in range(ebullets.size() - 1, -1, -1):
		if bi >= ebullets.size():
			continue
		var b = ebullets[bi]
		if b.pos.distance_to(player.pos) <= radius + float(b.get("r", 5.0)):
			ebullets.remove_at(bi)
			reflect_ebullet(b)
	for e in enemies.duplicate():
		if e.get("dead", false) or not e.get("entered", true):
			continue
		var d: float = e.pos.distance_to(player.pos)
		if d > radius + e.r:
			continue
		var dir: Vector2 = (e.pos - player.pos).normalized()
		if dir == Vector2.ZERO:
			dir = Vector2.UP
		var resist = 0.35 if (e.get("mini", false) or e.type == "carrier") else 1.0
		e["kb"] = dir * float(rp.force) * resist
		e["repulse_t"] = maxf(float(e.get("repulse_t", 0.0)), float(rp.stagger) * (0.5 if resist < 1.0 else 1.0))
		if e.get("latched", false):
			e["latched"] = false
			e["latch_t"] = 0.0


func trigger_repulsor() -> void:
	if effective_level("repulser") <= 0 or float(player.get("repulser_cd", 0.0)) > 0.0:
		return
	if float(player.get("repulser_active_t", 0.0)) > 0.0:
		return
	var rp = repulser_params()
	# 2.5s reflect window, THEN the 50s cooldown: cd counts both, so
	# when the bubble drops the remaining cd is the plain cooldown.
	player.repulser_active_t = float(rp.duration)
	player.repulser_cd = float(rp.duration) + float(rp.cd)
	player.repulser_flash = 0.45
	var radius = float(rp.radius)
	rings.append({"pos": player.pos, "r": 24.0, "grow": radius / 0.3, "life": 0.4, "max": 0.4, "color": Color(0.49, 0.98, 1.0)})
	flashes.append({"pos": player.pos, "r": radius * 0.6, "life": 0.16, "max": 0.16, "color": Color(0.55, 0.92, 1.0)})
	starbursts.append({"pos": player.pos, "r": 18.0, "grow": 620.0, "life": 0.3, "max": 0.3, "color": Color(0.49, 0.98, 1.0)})
	burst(player.pos, Color(0.49, 0.98, 1.0), 34, 420.0)
	add_floater(player.pos + Vector2(0, -56), "REFLECT!", Color(0.55, 0.95, 1.0), 18, 1.0)
	# Opening shove + reflect everything already inside the bubble.
	update_repulser_bubble(0.0)
	if float(rp.dmg) > 0.0:
		for e in enemies.duplicate():
			if e.get("dead", false) or not e.get("entered", true):
				continue
			if e.pos.distance_to(player.pos) <= radius + e.r:
				damage_enemy(e, float(rp.dmg), false, true)
	if upgrades.get("thornharvest", 0) > 0 or upgrades.get("thornsov", 0) > 0:
		heal_player(2.0, false)
	play_sfx(snd_shield, -2.0, 0.72)
	play_sfx(snd_nova, -6.0, 1.15)
	rumble(0.35, 0.55, 0.2)


func damage_player(amount: float, attacker = null, source_pos: Vector2 = Vector2.INF) -> void:
	if float(player.get("repulser_active_t", 0.0)) > 0.0:
		return # reflect bubble up: no hull damage gets through
	if player.invuln > 0.0 or player.dash_time > 0.0 or state in ["dead", "win", "upgrade"]:
		return
	if pending_draft > 0 or pending_reactors > 0:
		return # an offer is queued this frame: no lethal damage under it
	if attacker != null and typeof(attacker) == TYPE_DICTIONARY and float(attacker.get("weaken_t", 0.0)) > 0.0:
		amount *= 0.8 # Sub-Zero weakened ships deal less contact damage
	if attacker != null and typeof(attacker) == TYPE_DICTIONARY:
		amount *= status_out_mult(attacker) # RAGE +50% dealt / post-rage weakened -40%
	var src_pos = source_pos
	if src_pos == Vector2.INF and attacker != null and typeof(attacker) == TYPE_DICTIONARY:
		src_pos = attacker.pos
	player.last_damage_t = run_time
	note_damage_direction(src_pos, amount)
	if player.shield > 0:
		run_hits_taken += 1 # connected, even though shield ate it
		player.shield -= 1
		player.invuln = 1.2
		burst(player.pos, Color(0.49, 0.98, 1.0), 40, 340.0)
		spawn_debris(player.pos, Color(0.49, 0.98, 1.0), 10, 340.0)
		starbursts.append({"pos": player.pos, "r": 14.0, "grow": 520.0, "life": 0.3, "max": 0.3, "color": Color(0.49, 0.98, 1.0)})
		ebullets = ebullets.filter(func(b): return b.pos.distance_to(player.pos) > 190.0)
		rings.append({"pos": player.pos, "r": 20.0, "grow": 620.0, "life": 0.35, "max": 0.35, "color": Color(0.49, 0.98, 1.0)})
		add_floater(player.pos + Vector2(0, -34), "SHIELD!", Color(0.49, 0.98, 1.0), 20, 0.9)
		play_sfx(snd_shield, -1.4)
		return
	play_sfx(snd_hit, -1.4, 1.0, 3)
	run_hits_taken += 1
	run_damage_taken += amount
	if player.overheal > 0.0:
		var absorbed = minf(player.overheal, amount)
		player.overheal -= absorbed
		amount -= absorbed
		add_floater(player.pos + Vector2(0, -34), "CARRION -" + str(int(absorbed)), GREEN, 15, 0.8)
		if amount <= 0.0:
			player.invuln = 1.0
			return
	player.hp -= amount
	player.invuln = 1.0 # survivability: swarm cannot touch-chain delete you
	if player.hp > 0.0 and amount > 0.0:
		trigger_repulsor() # Repulser Shield: hull damage fires the shockwave
	hurt_flash = 1.0
	rumble(0.35 + clampf(amount / 30.0, 0.0, 0.4), 0.6 + clampf(amount / 25.0, 0.0, 0.4), 0.22)
	multiplier = 1.0
	mult_timer = 0.0
	add_shake(clampf(4.0 + amount * 0.55, 5.0, 12.0)) # shake scales with the hit
	if amount >= 9.0 and player.hp > 0.0:
		add_hitstop(0.05, 0.6) # heavy hit lands: brief freeze
	burst(player.pos, Color(1.0, 0.22, 0.38), 20, 240.0)
	impact_detail(player.pos, (player.pos - src_pos).normalized() if src_pos != Vector2.INF else Vector2.UP, Color(1.0, 0.55, 0.4), 1.2)
	spawn_smoke(player.pos, 3, 22.0)
	if player.hp <= 0.0:
		player.hp = 0.0
		burst(player.pos, Color.WHITE, 70, 340.0)
		spawn_debris(player.pos, Color(0.92, 0.93, 0.96), 18, 280.0)
		flashes.append({"pos": player.pos, "r": 90.0, "life": 0.2, "max": 0.2, "color": Color(1.0, 0.9, 0.8)})
		rings.append({"pos": player.pos, "r": 18.0, "grow": 700.0, "life": 0.5, "max": 0.5, "color": Color(1.0, 0.47, 0.28)})
		if snd_booms_big.size() > 0:
			play_sfx(snd_booms_big[0], -3.0, 0.9)
		rumble(0.9, 1.0, 0.6)
		pending_draft = 0; pending_reactors = 0; pending_boss = false
		state = "dead"
		summary_sel = 0
		save_best()


func update_pickups(delta: float) -> void:
	for pi in range(pickups.size() - 1, -1, -1):
		if pi >= pickups.size():
			continue # array cleared/filtered mid-iteration (boss death, special, repulser)
		var p = pickups[pi]
		var d: float = p.pos.distance_to(player.pos)
		var repair_amt = float(p.get("repair", 0.0))
		var magnet_r = maxf(player.magnet, 240.0) if repair_amt > 0.0 else player.magnet
		if d < magnet_r:
			# Vacuum: shards accelerate as they close in (snap, not drift)
			var pull = 380.0 + (1.0 - clampf(d / maxf(magnet_r, 1.0), 0.0, 1.0)) * 780.0
			p.vel = p.vel.lerp((player.pos - p.pos).normalized() * pull, minf(1.0, delta * 9.0))
			if randf() < (0.5 if player.magnet > 150.0 else 0.22):
				var gp = mk_particle(p.pos, (player.pos - p.pos).normalized() * 60.0 + Vector2(randf_range(-24, 24), randf_range(-24, 24)), GREEN if repair_amt > 0.0 else (PURPLE if p.reactor else Color(1.0, 0.82, 0.4)), 0.3)
				gp.r = 1.8; add_particle(gp)
		p.pos += p.vel * delta
		if d < player.r + p.r + 6.0:
			pickups.remove_at(pi)
			if pickup_combo_t > 0.0:
				pickup_combo = mini(pickup_combo + 1, 5) # capped low: narrow pitch range, no climbing bell
			else:
				pickup_combo = 0
			pickup_combo_t = 0.9
			if repair_amt > 0.0:
				play_sfx(snd_upgrade, -3.0, 1.25)
			elif p.reactor and snd_reactor != null:
				play_sfx(snd_reactor, -2.5)
				duck_music(2.0)
			elif time - last_ping_sfx >= 0.125:
				# Soft tick only, throttled — vacuum streams must not ring a
				# bell. Priority 0 (first dropped under load), slight pitch
				# jitter, and quieter as the combo climbs: no fatigue.
				last_ping_sfx = time
				var ping_db = -12.0 - minf(float(pickup_combo), 5.0) * 0.7
				if snd_pings.size() > 0:
					play_sfx(snd_pings[mini(pickup_combo, snd_pings.size() - 1)],
						ping_db, randf_range(0.97, 1.03), 0)
				else:
					play_sfx(snd_ping, ping_db, randf_range(0.97, 1.03), 0)
			burst(p.pos, GREEN if repair_amt > 0.0 else Color(1.0, 0.82, 0.4), 10 if repair_amt > 0.0 else 6, 140.0 if repair_amt > 0.0 else 120.0)
			if repair_amt <= 0.0 and not p.reactor:
				spawn_crystal_shards(p.pos, 2, 130.0)
			rings.append({"pos": player.pos, "r": 8.0, "grow": 240.0, "life": 0.24, "max": 0.24, "color": GREEN if repair_amt > 0.0 else (PURPLE if p.reactor else GOLD)})
			if repair_amt > 0.0:
				var coll_lvl = effective_level("magnet")
				var repair_mult = 1.0 + 0.3 * float(coll_lvl)
				if upgrades.get("harvestfield", 0) > 0 or upgrades.get("carriongod", 0) > 0:
					repair_mult *= 1.6
				heal_player(repair_amt * repair_mult)
			elif p.reactor:
				pending_reactors += 1 # presented at frame end / after current pick
			else:
				shards += 1
				var coll_lvl2 = effective_level("magnet")
				if coll_lvl2 > 0:
					player.collector_count = int(player.get("collector_count", 0)) + 1
					var every = [6, 4, 3, 2][clampi(coll_lvl2, 1, 4) - 1]
					if int(player.collector_count) % every == 0:
						shards += 1 # Salvage Collector bonus shard
						if randf() < 0.35:
							add_floater(player.pos + Vector2(0, -42), "COLLECTOR +1◆", GOLD, 14, 0.8)
		elif p.reactor and d > 450.0:
			# Reactor cores home from mid-range (Dec 26, 2026): at the
			# old 850 threshold a core could drift uncollected for ~50s,
			# then vacuum in together with the next one — a big cause
			# of the end-of-level fusion pile-up. Prompt collection
			# keeps each offer near its carrier kill, now spread out.
			p.vel = (player.pos - p.pos).normalized() * 320.0
		elif repair_amt > 0.0 and d > 850.0:
			p.vel = (player.pos - p.pos).normalized() * 320.0 # repair never gets lost
		elif not p.reactor and repair_amt <= 0.0 and d > 1300.0:
			pickups.remove_at(pi)

func power_cat(id: String) -> String:
	for u in UPGRADES:
		if u.id == id:
			return u.cat
	return "WEAPON"


func fused_name(f: Dictionary) -> String:
	var names: Array = []
	for cid in f.comps:
		names.append(power_name(cid))
	return " + ".join(PackedStringArray(names))


func hybrid_cap(f: Dictionary) -> int:
	return HYBRID_OVERCLOCK_LEVEL if bool(f.get("overclocked", false)) else HYBRID_MAX_LEVEL


func normalize_fusions() -> void:
	# Migration (Dec 25 cap change): old LV4-5 superweapons clamp to LV3
	# and their excess surge tiers are reversed, so stats match the cap.
	# Fusions are run state (not in the save file); this runs at every
	# draft/reactor entry point so a live LV4-5 can never be offered,
	# drafted, fissioned, or displayed past cap. Overclocked LV4 stays.
	for f in fusions:
		var cap = hybrid_cap(f)
		var lvl = int(f.get("level", 1))
		if lvl > cap:
			var excess = lvl - cap
			if player.has("damage"):
				player.damage = float(player.damage) / pow(1.18, excess)
				player.fire_rate = float(player.fire_rate) / pow(1.06, excess)
				player.bullet_r = maxf(4.0, float(player.bullet_r) - 0.4 * float(excess))
				player.crit = maxf(0.0, float(player.crit) - 0.02 * float(excess))
			f.level = cap
		elif lvl < 1:
			f.level = 1


func remove_fusion(f: Dictionary) -> void:
	# Sacrifice a superweapon: strip every component's LV3 fields and
	# reverse its surge tiers (incl. the Overclock IV extra). No free
	# multipliers left behind, same rule as sacrificing an Ascension.
	var lvl = int(f.get("level", 1))
	for tier in range(2, mini(lvl, HYBRID_MAX_LEVEL) + 1):
		player.damage = float(player.damage) / 1.18
		player.fire_rate = float(player.fire_rate) / 1.06
		player.bullet_r = maxf(4.0, float(player.bullet_r) - 0.4)
		player.crit = maxf(0.0, float(player.crit) - 0.02)
	if bool(f.get("overclocked", false)):
		player.damage = float(player.damage) / (1.18 * 1.25)
		player.fire_rate = float(player.fire_rate) / (1.06 * 1.10)
		player.bullet_r = maxf(4.0, float(player.bullet_r) - 0.4)
		player.crit = maxf(0.0, float(player.crit) - 0.02)
	for cid in f.comps:
		remove_power(cid)
		upgrades[cid] = 0
	fusions.erase(f)
	enforce_hull_cap()


func is_fused_component(id: String) -> bool:
	for f in fusions:
		if id in f.comps:
			return true
	return false


func is_ascension_component(id: String) -> bool:
	return id in ascended_components


func effective_level(id: String) -> int:
	# Level driving a power's effects: plain level; LV3 for a SUPERWEAPON
	# hybrid component at ANY hybrid tier (LV1 already carries both LV3
	# abilities full, LV2-3 add surge growth on top, not more component
	# levels); or LV3 for an Ascension-consumed component.
	var lvl: int = upgrades.get(id, 0)
	if lvl > 0:
		return lvl
	for f in fusions:
		if id in f.comps:
			return 3
	if is_ascension_component(id):
		return 3
	return 0


func owned_count(cat: String) -> int:
	var n = 0
	for u in UPGRADES:
		if u.cat == cat and upgrades.get(u.id, 0) > 0:
			n += 1
	for f in fusions:
		if f.cat == cat:
			n += 1 # a hybrid occupies ONE slot
	for ev in EVOLUTIONS:
		if ev[5] == cat and upgrades.get(ev[0], 0) > 0:
			n += 1 # an Ascension occupies ONE slot in its category
	for tr in TRIPLE_ASCENSIONS:
		if tr[6] == cat and upgrades.get(tr[0], 0) > 0:
			n += 1 # a Triple occupies ONE slot in its category
	return n


func spawn_reactor_carrier(hp: float, repair_amt: float) -> void:
	# Prize ship (Christopher, Dec 24): a gold reactor BARGE on a slow
	# heavy route across the arena — glowing core, containment rings,
	# warning stripes, escort drones. It never chases; hunt it down.
	# Zone 1 = asteroid hauler, Zone 2 = derelict tug-barge (drawn).
	var side = 1.0 if randf() < 0.5 else -1.0
	var at = Vector2(player.pos.x + side * 380.0, player.pos.y - 460.0)
	at.x = clampf(at.x, 130.0, 830.0)
	at.y = clampf(at.y, 80.0, WORLD_H - 80.0)
	var c = spawn_enemy("carrier", at)
	c.r = 30.0
	c.hp = hp
	c.max_hp = hp
	c.speed = 34.0
	c.score = 900
	c.color = Color(1.0, 0.82, 0.4)
	c.reactor = true
	c["mini"] = true
	c["phase"] = 1
	c["route"] = Vector2(WORLD_CX - side * randf_range(120.0, 300.0),
		clampf(player.pos.y + randf_range(180.0, 520.0), 120.0, WORLD_H - 120.0))
	var route_pos: Vector2 = c["route"]
	c["face"] = (route_pos - at).angle()
	c.repair_drop = repair_amt
	c["shield_hp"] = roundf(hp * 0.16) # bubble overshield: blocks hull until broken
	c["shield_max"] = c["shield_hp"]
	# Escort drones flank the barge (zone roster, no elites)
	for k in 2:
		var esc = spawn_enemy("scrap" if selected_stage == 1 else "dart",
			at + Vector2(side * (64.0 + 26.0 * float(k)), -30.0 + 60.0 * float(k)))
		esc.entered = false
	# No spawn banner (Dec 25, 2026) — edge marker/floater only.
	add_floater(at + Vector2(0, -70), "◆ FUSION REACTOR", GOLD, 17, 1.6)
	# No spawn audio alert (Dec 25, 2026) — banner/floater/marker only.
	rumble(0.3, 0.5, 0.25)


func spawn_miniboss_squadron() -> void:
	for k in 2:
		var at = Vector2(player.pos.x + (260.0 if k == 0 else -260.0), player.pos.y + (-430.0 if k == 0 else 430.0))
		at.x = clampf(at.x, 120.0, 840.0)
		at.y = clampf(at.y, 60.0, WORLD_H - 60.0)
		var mb = spawn_enemy("carrier" if k == 0 else ("magnet" if selected_stage == 1 else "bulwark"), at)
		mb.r = 30.0
		mb.hp = 140.0
		mb.max_hp = 140.0
		mb.speed = 26.0
		mb["mini"] = true
		mb["phase"] = 1
		mb["face"] = (player.pos - at).angle()
		mb.score = 1000
		mb.color = Color(1.0, 0.82, 0.4)
		mb.reactor = k == 0 # barge carries the Reactor; mini escorts it
		if k == 0:
			mb["route"] = Vector2(WORLD_CX + (300.0 if at.x < WORLD_CX else -300.0),
				clampf(player.pos.y + 420.0, 120.0, WORLD_H - 120.0))
			mb.speed = 32.0
		mb.repair_drop = 35.0
		mb["shield_hp"] = 20.0
		mb["shield_max"] = 20.0
	# No spawn banner (Dec 25, 2026) — edge marker only.
	# No spawn audio alert (Dec 25, 2026) — banner/marker only.
	rumble(0.35, 0.55, 0.3)


func ascension_components(id: String) -> Array:
	for ev in EVOLUTIONS:
		if ev[0] == id:
			return [ev[2], ev[3]]
	for tr in TRIPLE_ASCENSIONS:
		if tr[0] == id:
			return [tr[2], tr[3], tr[4]]
	return []


func is_triple_ascension(id: String) -> bool:
	for tr in TRIPLE_ASCENSIONS:
		if tr[0] == id:
			return true
	return false


func consumes_text(id: String) -> String:
	var names: Array = []
	for cid in ascension_components(id):
		names.append(power_name(cid))
	return "Consumes " + " + ".join(PackedStringArray(names)) + " — Ascension takes one slot."


func available_evolutions(track: String = "") -> Array:
	var out: Array = []
	for ev in EVOLUTIONS:
		if track != "" and ev[5] != track:
			continue
		if upgrades.get(ev[0], 0) == 0 and upgrades.get(ev[2], 0) == 3 and upgrades.get(ev[3], 0) == 3:
			var warn = subset_lock_warning(ev[0])
			out.append({"id": ev[0], "cat": "ASCENSION", "name": "ASCENSION: " + ev[1], "track": ev[5],
				"desc": ev[4] + " " + consumes_text(ev[0]) + warn})
	return out


func available_triples(track: String = "") -> Array:
	var out: Array = []
	for tr in TRIPLE_ASCENSIONS:
		if track != "" and tr[6] != track:
			continue
		if upgrades.get(tr[0], 0) == 0 and upgrades.get(tr[2], 0) == 3 and upgrades.get(tr[3], 0) == 3 and upgrades.get(tr[4], 0) == 3:
			out.append({"id": tr[0], "cat": "TRIPLE", "name": "TRIPLE: " + tr[1], "track": tr[6],
				"desc": tr[5] + " " + consumes_text(tr[0])})
	return out


func oc(id: String) -> bool:
	return upgrades.get(id, 0) >= 4


func tesla_level() -> int:
	return clampi(effective_level("tesla"), 0, 4)


func tesla_radius() -> float:
	var lvl = tesla_level()
	if lvl <= 0:
		return 0.0
	var radius = [105.0, 135.0, 170.0, 235.0][lvl - 1]
	if upgrades.get("stormfield", 0) > 0 or upgrades.get("razorstorm", 0) > 0:
		radius *= 1.7 # Storm Field / Razor Storm: bubble swallows the lane
	if upgrades.get("cryostorm", 0) > 0:
		radius *= 1.3 # Cryo Storm: wider frost-electric bubble
	if upgrades.get("zeus", 0) > 0:
		radius *= 1.6 # ZEUS PROTOCOL: storm bubble swallows the corridor
	return radius


func tesla_tick_damage() -> float:
	var lvl = tesla_level()
	if lvl <= 0:
		return 0.0
	# Ticks every 0.25s, so DPS = 2.2x / 3.4x / 4.8x / 8.0x player.damage.
	return player.damage * [0.55, 0.85, 1.2, 2.0][lvl - 1] * (2.2 if upgrades.get("zeus", 0) > 0 else (1.6 if upgrades.get("razorstorm", 0) > 0 else (1.4 if upgrades.get("cryostorm", 0) > 0 else 1.0)))


func tesla_slow_factor() -> float:
	var lvl = tesla_level()
	if lvl <= 0:
		return 1.0
	return [0.8, 0.75, 0.7, 0.6][lvl - 1]


func any_overclock() -> bool:
	for u in UPGRADES:
		if oc(u.id):
			return true
	for f in fusions:
		if bool(f.get("overclocked", false)):
			return true
	return false


func ascension_locked(id: String) -> bool:
	# Consumed Ascension components are gone from slots: never eligible again.
	for ev in EVOLUTIONS:
		if upgrades.get(ev[0], 0) > 0 and (ev[2] == id or ev[3] == id):
			return true
	for tr in TRIPLE_ASCENSIONS:
		if upgrades.get(tr[0], 0) > 0 and id in [tr[2], tr[3], tr[4]]:
			return true
	return false


func overclock_eligible() -> Array:
	# Targets AND sacrifices: plain LV3, Ascended III, superweapon LV3.
	# Overclock pushes the target one tier beyond cap (LV4 / IV).
	normalize_fusions()
	var out: Array = []
	for u in UPGRADES:
		if upgrades.get(u.id, 0) == 3 and not ascension_locked(u.id):
			out.append(u)
	for ae in owned_ascensions():
		var alvl2: int = upgrades.get(ae.id, 0)
		if alvl2 == asc_max_level(ae.id): # at cap III; Overclock once to IV
			out.append({"id": "asc:" + ae.id, "cat": ae.cat, "name": ae.name,
				"desc": asc_tier_label(ae.id, alvl2) + " — Overclock to " + asc_tier_label(ae.id, alvl2 + 1) + ", or sacrifice it."})
	for i in fusions.size():
		var f: Dictionary = fusions[i]
		if int(f.level) == HYBRID_MAX_LEVEL and not bool(f.get("overclocked", false)):
			out.append({"id": "fused:" + str(i), "cat": "FUSION", "name": fused_name(f),
				"desc": "SUPERWEAPON LV3 — Overclock to LV4, or sacrifice it. Both LV3 abilities full: " + synergy_desc(f.comps)})
	return out


func fusion_eligible() -> Array:
	# Any LV3 power can fuse: plain LV3s (not Ascension-locked, not LV4)
	# and LV3 superweapons (chain fusion). Overclocked LV4s never fuse,
	# same as plain LV4s — IV is the end of the line.
	normalize_fusions()
	var out: Array = []
	for u in UPGRADES:
		if upgrades.get(u.id, 0) == 3 and not ascension_locked(u.id):
			out.append({"id": u.id, "cat": u.cat, "name": u.name, "desc": u.desc})
	for i in fusions.size():
		var f: Dictionary = fusions[i]
		if int(f.level) == HYBRID_MAX_LEVEL and not bool(f.get("overclocked", false)):
			out.append({"id": "fused:" + str(i), "cat": "FUSION", "name": fused_name(f),
				"desc": "SUPERWEAPON LV" + str(int(f.level)) + " — both LV3 abilities full: " + synergy_desc(f.comps) + " Fuse again to carry all its effects onward."})
	for ae in owned_ascensions():
		var flvl: int = upgrades.get(ae.id, 0)
		if flvl >= 3:
			out.append({"id": "asc:" + ae.id, "cat": ae.cat, "name": ae.name,
				"desc": asc_tier_label(ae.id, flvl) + " — fuse onward into a SUPERWEAPON (both LV3 abilities full). Bonus carries."})
	return out


func overclock_options() -> Array:
	var out: Array = []
	if list_mode.begins_with("ascend"):
		# Separate tracks: triples list / weapon list / accessory list.
		if list_mode == "ascend_triple":
			for tr in available_triples():
				out.append({"id": tr.id, "cat": "TRIPLE", "name": "★★★ " + tr.name.replace("TRIPLE: ", ""), "desc": tr.desc})
		else:
			var track = "WEAPON" if list_mode == "ascend_weapon" else "PASSIVE"
			for ev in available_evolutions(track):
				out.append({"id": ev.id, "cat": "ASCENSION", "name": ev.name.replace("ASCENSION: ", ""), "desc": ev.desc})
		return out
	var pool = fusion_eligible() if list_mode == "fuse" else overclock_eligible()
	for u in pool:
		if overclock_step == 2 and u.id == overclock_target:
			continue
		out.append(u)
	return out


func ascension_entry(id: String) -> Dictionary:
	for ev in EVOLUTIONS:
		if ev[0] == id:
			return {"id": id, "name": "★ " + ev[1], "cat": ev[5], "desc": ev[4], "triple": false}
	for tr in TRIPLE_ASCENSIONS:
		if tr[0] == id:
			return {"id": id, "name": "★★★ " + tr[1], "cat": tr[6], "desc": tr[5], "triple": true}
	return {}


func owned_ascensions() -> Array:
	var out: Array = []
	for ev in EVOLUTIONS:
		if upgrades.get(ev[0], 0) > 0:
			out.append(ascension_entry(ev[0]))
	for tr in TRIPLE_ASCENSIONS:
		if upgrades.get(tr[0], 0) > 0:
			out.append(ascension_entry(tr[0]))
	return out


func power_name(id: String) -> String:
	if id.begins_with("fused:"):
		var fi = int(id.trim_prefix("fused:"))
		if fi >= 0 and fi < fusions.size():
			return fused_name(fusions[fi])
		return "Superweapon"
	if id.begins_with("asc:"):
		var e = ascension_entry(id.trim_prefix("asc:"))
		return str(e.get("name", id))
	for u in UPGRADES:
		if u.id == id:
			return u.name
	var ae = ascension_entry(id)
	if not ae.is_empty():
		return str(ae.name)
	return id


func synergy_note(id: String) -> String:
	# Label Ascension partners on draft cards (recipes are NOT hidden).
	# Partner must be LV1-3 (LV4 Overclock can never Ascend). Best 2
	# notes only, so card text can't overflow: Triples first, then
	# partners already at LV3 (recipe ready on this pick).
	var notes: Array = [] # [priority, text]
	for ev in EVOLUTIONS:
		if upgrades.get(ev[0], 0) > 0:
			continue
		var partner = ""
		if ev[2] == id:
			partner = ev[3]
		elif ev[3] == id:
			partner = ev[2]
		var plvl: int = upgrades.get(partner, 0) if partner != "" else 0
		if partner != "" and plvl >= 1 and plvl <= 3:
			notes.append([2 if plvl == 3 else 3,
				"\n★ Ascends with " + power_name(partner) + " -> " + ev[1]])
	for tr in TRIPLE_ASCENSIONS:
		if upgrades.get(tr[0], 0) > 0:
			continue
		var comps = [tr[2], tr[3], tr[4]]
		if id in comps:
			var others: Array = []
			var owned_others = 0
			for cid in comps:
				if cid != id:
					others.append(power_name(cid))
					var clvl: int = upgrades.get(cid, 0)
					if clvl >= 1 and clvl <= 3:
						owned_others += 1
			if owned_others > 0:
				notes.append([0 if owned_others == 2 else 1,
					"\n★★★ Triple with " + " + ".join(PackedStringArray(others)) + " -> " + tr[1]])
	notes.sort_custom(func(a, b): return a[0] < b[0])
	var note = ""
	for i in mini(2, notes.size()):
		note += notes[i][1]
	return note

func draft_weight(u: Dictionary) -> float:
	# Strong assembly bias (Christopher, Dec 23: easier to get upgrades):
	# finish LV3s and chase Ascension partners hard.
	var w = 1.0
	var syn_note = synergy_note(u.id)
	var syn = syn_note != ""
	if syn:
		w = 8.0 if syn_note.contains("★★★") else 6.0 # chase Ascension/Triple partners
	var lvl = effective_level(u.id)
	if lvl == 2:
		w = maxf(w, 4.0) # one pick from LV3 = fusion/ascension fuel
		if syn:
			w = 12.0 if syn_note.contains("★★★") else 9.0 # completing it unlocks the recipe
	elif lvl == 1:
		w = maxf(w, 2.2)
	if u.id.begins_with("asc:"):
		# Late-game chase: higher Ascended tiers rarer but still offered.
		var alvl3: int = upgrades.get(u.id.trim_prefix("asc:"), 0)
		w = maxf(w, 5.0 - float(alvl3) * 0.45)
	elif u.id.begins_with("fused:"):
		w = maxf(w, 3.5)
	return w


func hybrid_key(f: Dictionary) -> String:
	# Stable banish identity for a hybrid (component signature, not the
	# fusions[] index, which shifts when hybrids are consumed).
	var comps: Array = f.comps.duplicate()
	comps.sort()
	return "fused:" + "+".join(PackedStringArray(comps))


func draft_pool() -> Array:
	# Every meaningful draft choice right now: base powers below LV3
	# with a free slot, Ascended tiers below cap, superweapons below LV3.
	# Empty = fully maxed (or everything left banished/slot-locked).
	normalize_fusions()
	var pool: Array = []
	for u in UPGRADES:
		if banished.has(u.id) or is_fused_component(u.id) or is_ascension_component(u.id):
			continue
		var lvl: int = upgrades.get(u.id, 0)
		if lvl >= 3:
			continue # LV3 cap, like Ball x Pit
		if lvl == 0 and u.cat == "WEAPON" and owned_count("WEAPON") >= weapon_slots:
			continue # weapon slots (3, or protocol)
		if lvl == 0 and u.cat == "PASSIVE" and owned_count("PASSIVE") >= passive_slots:
			continue # accessory slots (3, or protocol)
		var card: Dictionary = u.duplicate()
		card.desc = u.desc + synergy_note(u.id)
		pool.append(card)
	for ae in owned_ascensions():
		var alvl: int = upgrades.get(ae.id, 0)
		if alvl < asc_max_level(ae.id) and not banished.has("asc:" + ae.id):
			pool.append({"id": "asc:" + ae.id, "cat": ae.cat, "name": ae.name,
				"desc": asc_plain_desc(ae.id) + " Next tier: " + asc_next_gain(ae.id, alvl) + "."})
	for i in fusions.size():
		var f: Dictionary = fusions[i]
		if int(f.level) < HYBRID_MAX_LEVEL and not banished.has(hybrid_key(f)):
			pool.append({"id": "fused:" + str(i), "cat": "FUSION", "name": fused_name(f),
				"desc": "SUPERWEAPON LV" + str(int(f.level)) + " -> LV" + str(int(f.level) + 1) + " / " + str(HYBRID_MAX_LEVEL) + ": both LV3 abilities full — no power lost when fused — + surge tier (damage, fire rate, crit, nova)."})
	return pool


func build_draft_choices() -> Array:
	var pool = draft_pool()
	var picked: Array = []
	while picked.size() < 3 and pool.size() > 0:
		var total = 0.0
		for u in pool:
			total += draft_weight(u)
		var roll = randf() * total
		var idx = 0
		for j in pool.size():
			roll -= draft_weight(pool[j])
			if roll <= 0.0:
				idx = j
				break
		picked.append(pool[idx])
		pool.remove_at(idx)
	while picked.size() < 3:
		picked.append({"id": "salvage", "cat": "PASSIVE", "name": "Power Shards",
			"desc": "No draftable powers left. +50 hull repair and +2000 score."})
	return picked


func surge_pool_empty() -> bool:
	# Mirrors the SURGE (fission) pool in apply_upgrade.
	normalize_fusions()
	for u in UPGRADES:
		var lvl: int = upgrades.get(u.id, 0)
		if lvl > 0 and lvl < 3 and not banished.has(u.id):
			return false
	for i in fusions.size():
		if int(fusions[i].level) < HYBRID_MAX_LEVEL and not banished.has(hybrid_key(fusions[i])):
			return false
	for ae in owned_ascensions():
		if int(upgrades.get(ae.id, 0)) < asc_max_level(ae.id):
			return false
	return true


func reactor_has_meaningful_choices() -> bool:
	# A Reactor only pauses when a real pick exists. SURGE with an
	# empty pool is just score, so it does not count on its own.
	if available_triples().size() > 0:
		return true
	if available_evolutions("WEAPON").size() > 0:
		return true
	if available_evolutions("PASSIVE").size() > 0:
		return true
	if fusion_eligible().size() >= 2:
		return true
	if overclock_eligible().size() >= 2:
		return true
	return not surge_pool_empty()


func auto_convert_salvage() -> void:
	# QoL (Christopher, Dec 24): fully maxed = no draft pause. Grant
	# the old Salvage card value as ◆ (banked with contract pay at
	# run end) plus its repair/score, floater + sound, action flows.
	run_auto_salvage += AUTO_SALVAGE_AMOUNT
	score += 2000
	heal_player(50.0, false)
	add_floater(player.pos + Vector2(0, -52), "+◆%d POWER SHARDS (MAXED)" % AUTO_SALVAGE_AMOUNT, GOLD, 18, 1.6)
	burst(player.pos, Color(1.0, 0.82, 0.4), 22, 240.0)
	play_sfx(snd_upgrade, -3.0, 1.25)


func choices_are_salvage_only() -> bool:
	if choices.is_empty():
		return false
	for u in choices:
		if u.id != "salvage":
			return false
	return true


func reroll_draft() -> void:
	if state != "upgrade" or reactor_mode or rerolls <= 0:
		return
	rerolls -= 1
	choices = build_draft_choices()
	card_sel = 0
	card_sel_visual = 0.0
	upgrade_open_t = time
	play_sfx(snd_reroll if snd_reroll != null else snd_upgrade, -4.0, 1.0)
	if choices_are_salvage_only():
		choices = []
		auto_convert_salvage()
		resume_after_pick()


func banish_selected() -> void:
	if state != "upgrade" or reactor_mode or banishes <= 0:
		return
	if card_sel < 0 or card_sel >= choices.size():
		return
	var u: Dictionary = choices[card_sel]
	if u.id == "salvage":
		return
	banishes -= 1
	if u.id.begins_with("fused:"):
		var bfi = int(u.id.trim_prefix("fused:"))
		if bfi >= 0 and bfi < fusions.size():
			banished[hybrid_key(fusions[bfi])] = true
	else:
		banished[u.id] = true # gone from the draft pool for this run
	choices = build_draft_choices()
	card_sel = 0
	card_sel_visual = 0.0
	upgrade_open_t = time
	play_sfx(snd_banish if snd_banish != null else snd_upgrade, -4.0, 1.0)
	if choices_are_salvage_only():
		choices = []
		auto_convert_salvage()
		resume_after_pick()


func boss_runway() -> bool:
	# True in the final stretch before the boss (last BOSS_RUNWAY
	# seconds of zone time, or once the boss is queued by kill goal).
	# No offer pauses present during the runway; see BOSS_RUNWAY.
	return pending_boss or run_time >= zone_boss_time() - BOSS_RUNWAY


func present_pending_offers() -> bool:
	# One queued offer at a time, at frame end or right after a pick.
	# Reactors first (deliberate pickup), then drafts, then the boss.
	# Maxed offers auto-convert to salvage without pausing, so keep
	# draining the queue until a real choice (or the boss) presents.
	if state not in ["playing", "boss"]:
		return false
	if state == "boss":
		return false # Dec 25, 2026: no draft/reactor pauses mid-boss;
		# queued offers convert to salvage when the boss dies
	var guard = 0
	while guard < 32:
		guard += 1
		if boss_runway():
			# Runway: hold ALL queued offers — they convert to Power
			# Shards when the boss dies. The boss is never delayed by
			# a queue, and the queue never dumps to "clear the way".
			# (Before this, pending_boss BYPASSED both pause gaps, so
			# every queued draft/reactor presented back-to-back at
			# ~0s spacing in the final seconds before the boss.)
			if pending_boss and state == "playing":
				pending_boss = false
				spawn_boss(zone_boss_id())
				return true
			return false
		if pending_reactors > 0 and reactor_pause_cd <= 0.0:
			pending_reactors -= 1
			if offer_upgrades(true):
				reactor_pause_cd = REACTOR_PAUSE_GAP
				draft_pause_cd = maxf(draft_pause_cd, DRAFT_PAUSE_GAP)
				return true
			continue # auto-converted: next queued offer, no pause
		# Reactor held by its gap: fall through so drafts/boss still flow.
		if pending_draft > 0:
			if draft_pause_cd > 0.0:
				return false # queued: let the game breathe between pauses
			pending_draft -= 1
			if offer_upgrades(false):
				draft_pause_cd = DRAFT_PAUSE_GAP
				reactor_pause_cd = maxf(reactor_pause_cd, DRAFT_PAUSE_GAP)
				return true
			continue
		if pending_boss and state == "playing":
			pending_boss = false
			spawn_boss(zone_boss_id())
			return true
		return false
	return false


func resume_after_pick() -> void:
	dash_prev = true # pick key (A/Space) held != dash on resume
	state = pre_upgrade_state
	present_pending_offers() # next queued draft/reactor/boss, if any


func offer_upgrades(from_reactor: bool) -> bool:
	# Returns true when a pausing offer was presented (or queued),
	# false when it auto-converted to salvage with no pause.
	if state in ["dead", "win"]:
		return true
	if state == "upgrade":
		# Never overwrite a live offer: queue behind it instead.
		if from_reactor:
			pending_reactors += 1
		else:
			pending_draft += 1
		return true
	if from_reactor and not reactor_has_meaningful_choices():
		auto_convert_salvage()
		return false
	if not from_reactor and draft_pool().is_empty():
		auto_convert_salvage()
		return false
	reactor_mode = from_reactor
	if state in ["playing", "boss"]:
		pre_upgrade_state = state
	ebullets.clear()
	if from_reactor:
		choices = []
		if available_triples().size() > 0:
			var tr_names: Array = []
			for tr in available_triples():
				tr_names.append(tr.name.replace("TRIPLE: ", ""))
			choices.append({"id": "ascend_triple", "cat": "TRIPLE", "name": "★★★ TRIPLE ASCEND",
				"desc": "READY: " + ", ".join(PackedStringArray(tr_names)) + ". Consumes all 3. Run-defining."})
		if available_evolutions("WEAPON").size() > 0:
			choices.append({"id": "ascend_weapon", "cat": "ASCENSION", "name": "WEAPON ASCEND",
				"desc": "Weapon + weapon LV3 pair into a named form. Consumes both, takes one weapon slot."})
		if available_evolutions("PASSIVE").size() > 0:
			choices.append({"id": "ascend_accessory", "cat": "ASCENSION", "name": "ACCESSORY ASCEND",
				"desc": "Accessory + accessory LV3 pair into a named form. Consumes both, takes one accessory slot."})
		if fusion_eligible().size() >= 2:
			choices.append({"id": "fuse", "cat": "FUSION", "name": "FUSE",
				"desc": "Two LV3 powers fuse into a LV1 superweapon (cap LV3). Both keep their full LV3 abilities — you do not lose the power they had when fused. Surge tiers LV2-3, frees a slot. Separate from Ascension."})
		if overclock_eligible().size() >= 2:
			choices.append({"id": "overclock", "cat": "OVERCLOCK", "name": "OVERCLOCK",
				"desc": "Push one LV3 power, Ascended III, or LV3 superweapon one tier beyond its cap (LV4 / IV) by sacrificing a different LV3+ power."})
		choices.append({"id": "fission", "cat": "SURGE", "name": "SURGE",
			"desc": "Randomly level up 1-5 powers (Ascensions included, to their caps). Score if none can grow."})
	else:
		choices = build_draft_choices()
	card_sel = 0
	card_sel_visual = 0.0
	upgrade_open_t = time
	state = "upgrade"
	return true


func choose_upgrade(i: int) -> void:
	if i < 0 or i >= choices.size():
		return
	var u: Dictionary = choices[i]
	if u.id in ["overclock", "fuse", "ascend_triple", "ascend_weapon", "ascend_accessory"]:
		list_mode = u.id
		overclock_step = 1
		overclock_target = ""
		card_sel = 0
		card_sel_visual = 0.0
		upgrade_open_t = time
		play_sfx(snd_upgrade, -6.0)
		return
	if u.id.begins_with("fused:"):
		normalize_fusions()
		var fi = int(u.id.trim_prefix("fused:"))
		if fi < 0 or fi >= fusions.size():
			return
		if int(fusions[fi].level) >= HYBRID_MAX_LEVEL:
			return # at cap LV3: stale card, pick something else (IV is Overclock-only)
		var f: Dictionary = fusions[fi]
		f.level = mini(HYBRID_MAX_LEVEL, int(f.level) + 1)
		apply_hybrid_surge(f) # LV2-3 surge tier; components stay full LV3
	elif u.id.begins_with("asc:"):
		var aid3 = u.id.trim_prefix("asc:")
		upgrades[aid3] = mini(asc_max_level(aid3), int(upgrades.get(aid3, 0)) + 1)
		apply_upgrade(aid3) # bonus package + tier surge stack
	elif u.cat in ["ASCENSION", "TRIPLE"]:
		apply_ascension(u.id) # consumes components, evolved form + bonus
		hitstop = maxf(hitstop, 0.26 if u.cat == "TRIPLE" else 0.14)
		shake = maxf(shake, (12.0 if u.cat == "TRIPLE" else 7.0) if shake_on else 0.0)
	elif u.cat == "SURGE":
		apply_upgrade(u.id)
	else:
		apply_upgrade(u.id)
		upgrades[u.id] = upgrades.get(u.id, 0) + 1
	if u.cat in ["ASCENSION", "TRIPLE", "SURGE"]:
		rumble(0.5, 0.85, 0.45)
	heal_player(6.0) # draft-pick repair (raised Dec 24: armor accessories removed)
	banner_text = (asc_tier_label(u.id.trim_prefix("asc:"), int(upgrades.get(u.id.trim_prefix("asc:"), 1))) + " — " + u.name.replace("★ ", "").replace("★★★ ", "")).to_upper() if u.id.begins_with("asc:") else u.name.to_upper()
	banner_t = 1.6
	burst(player.pos, Color(1.0, 0.82, 0.4), 46, 320.0)
	burst(player.pos, Color(0.49, 0.98, 1.0), 30, 220.0)
	rings.append({"pos": player.pos, "r": 16.0, "grow": 520.0, "life": 0.45, "max": 0.45, "color": Color(1.0, 0.82, 0.4)})
	play_sfx(snd_ceremony_asc if u.cat in ["ASCENSION", "TRIPLE"] else snd_upgrade, -3.0)
	if u.cat in ["ASCENSION", "TRIPLE"]:
		duck_music(4.0 if u.cat == "TRIPLE" else 3.0)
	choices = []
	reactor_mode = false
	overclock_step = 0
	overclock_target = ""
	list_mode = ""
	resume_after_pick()


func overclock_back() -> void:
	if overclock_step == 2:
		overclock_step = 1
		overclock_target = ""
	elif overclock_step == 1:
		overclock_step = 0
		list_mode = ""
	card_sel = 0


func apply_fusion(first_id: String, second_id: String) -> String:
	# Merge two LV3 entries into one SUPERWEAPON hybrid (Christopher,
	# Dec 25: fused = superweapon at level 1 like Ascensions). LV1 already
	# carries BOTH powers' LV3 abilities full; LV2-3 are surge tiers (cap LV3).
	# Occupies ONE slot. Guards: distinct entries, both LV3+, valid hybrid
	# indices, no shared components. Returns "" (nothing consumed) when
	# invalid. Player fields are NOT stripped/re-applied: they already hold
	# each component's LV3 values, so fusion preserves them exactly (bugs,
	# mines, timers, Ascension bonuses included).
	normalize_fusions()
	if first_id == second_id or first_id == "" or second_id == "":
		return ""
	var comps: Array = []
	var consumed: Array = []
	var start_lvl = 1 # SUPERWEAPON LV1 = both LV3 abilities full
	for entry_id in [first_id, second_id]:
		if entry_id.begins_with("asc:"):
			var aid2 = entry_id.trim_prefix("asc:")
			if int(upgrades.get(aid2, 0)) < 3:
				return ""
			start_lvl = maxi(start_lvl, mini(HYBRID_MAX_LEVEL, int(upgrades.get(aid2, 0))))
			for cid in ascension_components(aid2):
				if cid in comps:
					return ""
				comps.append(cid)
			upgrades[aid2] = 0 # ascension consumed; its bonus fields carry on
			for cid in ascension_components(aid2):
				ascended_components.erase(cid)
		elif entry_id.begins_with("fused:"):
			var fi2 = int(entry_id.trim_prefix("fused:"))
			if fi2 < 0 or fi2 >= fusions.size() or int(fusions[fi2].level) != HYBRID_MAX_LEVEL or bool(fusions[fi2].get("overclocked", false)):
				return ""
			var f: Dictionary = fusions[fi2]
			start_lvl = maxi(start_lvl, mini(HYBRID_MAX_LEVEL, int(f.level)))
			consumed.append(f)
			for cid in f.comps:
				if cid in comps:
					return ""
				comps.append(cid)
		else:
			if upgrades.get(entry_id, 0) != 3 or entry_id in comps:
				return ""
			comps.append(entry_id)
	for f in consumed:
		fusions.erase(f)
	for cid in comps:
		upgrades[cid] = 0 # consumed as entries; LV3 effect fields stay as-is
	var cat = "PASSIVE"
	for cid in comps:
		if power_cat(cid) == "WEAPON":
			cat = "WEAPON"
	# Plain pair starts SUPERWEAPON LV1 with both LV3 abilities intact.
	# Chain-fusing a LV3 superweapon / Ascension keeps its tier (its surge
	# fields already carry), so surges can never be farmed by re-fusing.
	# Drafting LV2-3 adds surge tiers only; components stay full LV3.
	var hybrid = {"comps": comps, "level": start_lvl, "cat": cat, "overclocked": false}
	fusions.append(hybrid)
	fusion_count += 1
	return fused_name(hybrid)


func apply_ascension(id: String) -> bool:
	# Consume the LV3 components: slots freed, evolved form keeps their
	# merged LV3 effects (player fields) plus the ascension bonus package.
	if upgrades.get(id, 0) > 0:
		return false # already owned
	var comps2 = ascension_components(id)
	if comps2.is_empty():
		return false
	for cid in comps2:
		if upgrades.get(cid, 0) != 3:
			return false # every component must be LV3
	for cid in comps2:
		upgrades[cid] = 0
		if not is_ascension_component(cid):
			ascended_components.append(cid)
	upgrades[id] = 1
	evo_count += 1
	apply_upgrade(id)
	add_floater(player.pos + Vector2(0, -58), asc_tier_label(id, 1) + " — already beyond base LV3. " + consumes_text(id), GOLD, 14, 2.2)
	return true


func finish_reactor_pick(banner: String, accent: Color, ceremony = null, big: bool = false) -> void:
	heal_player(6.0) # reactor-pick repair (raised Dec 24)
	banner_text = banner
	banner_t = 2.4 if big else 1.8
	burst(player.pos, accent, 130 if big else 56, 460.0 if big else 360.0)
	burst(player.pos, Color(1.0, 0.82, 0.4), 80 if big else 36, 340.0 if big else 260.0)
	burst(player.pos, Color.WHITE, 50 if big else 0, 520.0)
	rings.append({"pos": player.pos, "r": 16.0, "grow": 900.0 if big else 620.0, "life": 0.6 if big else 0.5, "max": 0.6 if big else 0.5, "color": accent})
	if big:
		rings.append({"pos": player.pos, "r": 60.0, "grow": 700.0, "life": 0.8, "max": 0.8, "color": GOLD})
		rings.append({"pos": player.pos, "r": 120.0, "grow": 520.0, "life": 1.0, "max": 1.0, "color": Color.WHITE})
		flashes.append({"pos": player.pos, "r": 260.0, "life": 0.3, "max": 0.3, "color": accent})
	play_sfx(ceremony if ceremony != null else snd_evolution, -3.0)
	if big:
		play_sfx(snd_nova, -2.0, 0.75)
	duck_music(4.5 if big else 3.0)
	choices = []
	reactor_mode = false
	overclock_step = 0
	overclock_target = ""
	list_mode = ""
	resume_after_pick()


func choose_overclock_option(i: int) -> void:
	var opts = overclock_options()
	if i < 0 or i >= opts.size():
		return
	var u: Dictionary = opts[i]
	if list_mode.begins_with("ascend"):
		var triple = u.cat == "TRIPLE"
		if not apply_ascension(u.id):
			return # invalid/already owned: Reactor not consumed
		hitstop = maxf(hitstop, 0.26 if triple else 0.14)
		shake = maxf(shake, (12.0 if triple else 7.0) if shake_on else 0.0)
		if triple:
			rumble(0.7, 1.0, 0.7)
		else:
			rumble(0.5, 0.85, 0.45)
		finish_reactor_pick(("TRIPLE ASCENSION: " if triple else "ASCENSION: ") + u.name.replace("★★★ ", "").to_upper(),
			GOLD, snd_ceremony_asc, triple)
		return
	if overclock_step == 1:
		overclock_target = u.id
		overclock_step = 2
		card_sel = 0
		card_sel_visual = 0.0
		upgrade_open_t = time
		play_sfx(snd_upgrade, -6.0)
		return
	if overclock_step != 2 or overclock_target == "" or u.id == overclock_target:
		return
	var first_id = overclock_target
	var second_id: String = u.id
	if list_mode == "fuse":
		var hybrid_name = apply_fusion(first_id, second_id)
		if hybrid_name == "":
			return # invalid pair: Reactor not consumed
		hitstop = maxf(hitstop, 0.12)
		shake = maxf(shake, 6.0 if shake_on else 0.0)
		rumble(0.55, 0.9, 0.5)
		add_floater(player.pos + Vector2(0, -44), "SUPERWEAPON LV" + str(int(fusions[fusions.size() - 1].level)) + " — both LV3 abilities full, slot freed", Color(0.78, 0.57, 1.0), 16, 1.4)
		finish_reactor_pick("FUSION: " + hybrid_name.to_upper(), PURPLE, snd_ceremony_fuse)
		return
	# Overclock: sacrifice first (removes all levels, frees slot), then
	# one tier beyond cap — plain LV3->LV4, Ascended III->IV, superweapon
	# LV3->LV4. Validate both ends before anything is consumed.
	normalize_fusions()
	var eligible_ids: Array = []
	for e in overclock_eligible():
		eligible_ids.append(str(e.id))
	if first_id not in eligible_ids or second_id not in eligible_ids:
		return # stale/invalid pick: Reactor not consumed
	var target_name = power_name(first_id)
	var sacrifice_name = power_name(second_id)
	var target_fusion: Dictionary = {}
	if first_id.begins_with("fused:"):
		target_fusion = fusions[int(first_id.trim_prefix("fused:"))]
	if second_id.begins_with("asc:"):
		var said = second_id.trim_prefix("asc:")
		remove_ascension(said) # components AND bonus/surge fields stripped
	elif second_id.begins_with("fused:"):
		remove_fusion(fusions[int(second_id.trim_prefix("fused:"))]) # components + surges stripped
	else:
		remove_power(second_id)
		upgrades[second_id] = 0
	if first_id.begins_with("asc:"):
		var taid = first_id.trim_prefix("asc:")
		upgrades[taid] = int(upgrades.get(taid, 0)) + 1 # one tier beyond draft cap
		apply_upgrade(taid) # bonus + tier surge stack again
		player.damage *= 1.25; player.fire_rate *= 1.10 # unstable overclock surge
	elif first_id.begins_with("fused:"):
		target_fusion.level = HYBRID_OVERCLOCK_LEVEL
		target_fusion.overclocked = true
		apply_hybrid_surge(target_fusion, true) # IV surge + unstable extra
	else:
		upgrades[first_id] = 4
		apply_overclock(first_id)
	oc_count += 1
	rumble(0.6, 0.95, 0.55)
	add_floater(player.pos + Vector2(0, -44), sacrifice_name + " sacrificed", Color(1.0, 0.6, 0.5), 16, 1.4)
	play_sfx(snd_nova, -3.0, 0.8)
	finish_reactor_pick("OVERCLOCK: " + target_name.to_upper() + (" " + asc_tier_label(first_id.trim_prefix("asc:"), int(upgrades.get(first_id.trim_prefix("asc:"), 1))) if first_id.begins_with("asc:") else " LV4"), ORANGE, snd_ceremony_oc)


func enforce_hull_cap() -> void:
	# Glass Cannon / GLASS STAR hull cap is persistent: later max-hull
	# gains and remove_power floors
	# can never raise max_hp above it.
	if player.get("hull_cap", 0.0) > 0.0:
		player.max_hp = minf(player.max_hp, float(player.hull_cap))
		player.hp = minf(player.hp, player.max_hp)


func remove_power(id: String) -> void:
	# Reverse exactly 3 levels of apply_upgrade(id). Parked ids (magnet/speed/
	# dash/targeting/heal, cut Dec 23) keep cases so old code paths stay safe.
	# Ascension bonuses are
	# separate and stay; ascension components are never eligible sacrifices.
	match id:
		"ion": player.ion = maxi(0, player.ion - 3)
		"railgun": player.railgun = maxi(0, player.railgun - 3); player.rail_charge_t = 0.0; player.rail_timer = 0.0
		"seeker": player.seekers = maxi(0, player.seekers - 3)
		"gravity": player.gravity = maxi(0, player.gravity - 3)
		"tesla": player.tesla = maxi(0, player.tesla - 3)
		"torpedo": player.explosive = maxi(0, player.explosive - 3); player.bullet_r = maxf(4.0, player.bullet_r - 3.0)
		"rapid": player.fire_rate /= pow(1.55, 3)
		"split": player.projectiles = maxi(1, player.projectiles - 3)
		"afterburner": player.afterburner = maxi(0, int(player.get("afterburner", 0)) - 3); player.dash_cd_max /= pow(0.88, 3); solar_trail.clear()
		"damage": player.damage /= pow(1.85, 3); player.bullet_r = maxf(4.0, player.bullet_r - 6.0)
		"explosive": player.explosive = maxi(0, player.explosive - 3)
		"pierce": player.pierce = maxi(0, player.pierce - 3)
		"chain": player.chain = maxi(0, player.chain - 3)
		"drone": player.drones = maxi(0, player.drones - 3)
		"reactor": player.fire_rate /= pow(1.05, 3); player.damage /= pow(1.18, 3)
		"targeting": player.crit = maxf(0.0, player.crit - 0.36)
		"speed": player.speed /= pow(1.2, 3)
		"crit":
			player.crit = maxf(0.0, player.crit - 0.30)
			player.crit_mult = maxf(3.0, player.crit_mult - 2.1)
			if upgrades.get("executioner", 0) > 0 or upgrades.get("homingsun", 0) > 0 or upgrades.get("solar", 0) > 0:
				player.crit_mult = maxf(player.crit_mult, 6.0)
			if upgrades.get("clustersun", 0) > 0 or upgrades.get("lanceofdawn", 0) > 0:
				player.crit_mult = maxf(player.crit_mult, 5.0)
		"heal":
			player.max_hp = maxf(float(player.get("ship_base_hp", 100.0)), player.max_hp - 45.0)
			player.hp = minf(player.hp, player.max_hp)
		"flak": player.flak = maxi(0, player.flak - 3)
		"saw": player.saw = maxi(0, player.saw - 3)
		"singmines": player.singmines = maxi(0, player.singmines - 3); sing_mines.clear()
		"hullborer": player.hullborer = maxi(0, player.hullborer - 3); hull_bugs.clear()
		"subzero": player.subzero = maxi(0, player.subzero - 3); bullets = bullets.filter(func(b): return not b.get("cryo", false))
		"blackhole": player.blackhole = maxi(0, player.blackhole - 3); black_holes.clear()
		"acidbomb": player.acidbomb = maxi(0, int(player.get("acidbomb", 0)) - 3); acid_bombs.clear(); acid_clouds.clear()
		"scavenger": player.scavenger = maxi(0, player.scavenger - 3); player.scav_budget = 0.0
		"detonator": player.detonator = maxi(0, player.detonator - 3)
		"magnet": player.collector = maxi(0, player.collector - 3); player.magnet = maxf(190.0, player.magnet - 450.0)
		"dash": player.dashcap = maxi(0, player.dashcap - 3); player.dash_cd_max /= pow(0.8, 3)
		"repulser": player.repulser = maxi(0, player.repulser - 3); player.repulser_cd = 0.0; player.repulser_active_t = 0.0
	enforce_hull_cap()


func apply_overclock(id: String) -> void:
	# LV4 delta on top of LV3 (upgrades[id] already set to 4).
	match id:
		"ion": player.ion = 4
		"railgun": player.railgun = 4; player.rail_timer = minf(player.rail_timer, 0.4)
		"seeker": player.seekers += 2
		"gravity": player.gravity += 2
		"tesla": player.tesla = 4
		"torpedo": player.explosive += 2; player.bullet_r += 2.0
		"rapid": player.fire_rate *= 1.9
		"split": player.projectiles += 2
		"afterburner": player.afterburner = 4; player.dash_cd_max *= 0.75
		"damage": player.damage *= 2.2; player.bullet_r += 3.0
		"explosive": player.explosive += 2
		"pierce": player.pierce += 3
		"chain": player.chain += 2
		"drone": player.drones += 2
		"reactor": player.fire_rate *= 1.10; player.damage *= 1.30
		"targeting":
			player.crit += 0.20
			player.crit_mult = maxf(player.crit_mult, 4.5)
		"speed": player.speed *= 1.35
		"crit":
			player.crit += 0.15
			player.crit_mult += 1.2
		"heal":
			player.max_hp += 40.0
			player.hp = minf(player.max_hp, player.hp + 100.0)
		"flak": player.flak = 4; player.flak_timer = minf(player.flak_timer, 0.3)
		"saw": player.saw = 4
		"singmines": player.singmines = 4; player.mines_timer = minf(player.mines_timer, 0.4)
		"hullborer": player.hullborer = 4; player.hullborer_timer = minf(player.hullborer_timer, 0.4)
		"subzero": player.subzero = 4; player.subzero_timer = minf(player.subzero_timer, 0.35)
		"blackhole": player.blackhole = 4; player.blackhole_timer = minf(player.blackhole_timer, 0.6)
		"acidbomb": player.acidbomb = 4; player.acidbomb_timer = minf(float(player.get("acidbomb_timer", 0.6)), 0.6)
		"scavenger": player.scavenger = 4
		"detonator": player.detonator = 4
		"magnet": player.collector = 4; player.magnet += 260.0
		"dash": player.dashcap = 4; player.dash_cd_max *= 0.55
		"repulser": player.repulser = 4; player.repulser_cd = 0.0
	enforce_hull_cap()


func apply_hybrid_surge(f: Dictionary, overclock: bool = false) -> void:
	# SUPERWEAPON LV2-3 surge tier (cap LV3 like Ascensions: 2 tiers =
	# ~x1.39 damage, ~x1.12 fire rate). Overclock IV (sacrifice only)
	# adds the unstable extra on top, same as Ascended IV.
	player.damage *= 1.18
	player.fire_rate *= 1.06
	player.bullet_r += 0.4
	player.crit += 0.02
	player.asc_nova = maxi(int(player.get("asc_nova", 0)), 2)
	if overclock:
		player.damage *= 1.25
		player.fire_rate *= 1.10


func apply_ascension_surge(id: String) -> void:
	# Cap is III (Christopher Dec 24), so each tier is a huge jump:
	# II unlocks Ascension Nova, III adds chain nova + projectile,
	# Overclock IV (sacrifice) is bigger still. LV3 peak ~= old LV6/7.
	var lvl: int = upgrades.get(id, 1)
	if lvl <= 1:
		return
	var triple = is_triple_ascension(id)
	var oc = 1.35 if lvl >= 4 else 1.0 # Overclock IV multiplier on the surge
	player.damage *= (1.85 if triple else 1.5) * oc
	player.fire_rate *= (1.22 if triple else 1.14) * (1.1 if lvl >= 4 else 1.0)
	player.bullet_r += (1.2 if triple else 0.8) * oc
	player.crit += (0.08 if triple else 0.05) * oc
	if triple:
		player.chain += 1
	player.asc_nova = maxi(int(player.get("asc_nova", 0)), lvl + (1 if triple else 0))
	player.asc_nova_t = minf(float(player.get("asc_nova_t", 0.0)), 1.0)
	if lvl >= 3:
		player.chain += 1
		player.projectiles += 1


func apply_upgrade(id: String) -> void:
	if not ascension_entry(id).is_empty():
		apply_ascension_surge(id)
		if int(upgrades.get(id, 1)) > 1:
			enforce_hull_cap()
			return # bonus package applies ONCE at tier I; II/III/IV = surge only
	match id:
		"ion": player.ion += 1
		"railgun":
			player.railgun += 1
			if player.railgun == 1:
				player.rail_timer = 0.6
		"seeker": player.seekers += 1
		"gravity": player.gravity += 1
		"tesla": player.tesla += 1
		"torpedo": player.explosive += 1; player.bullet_r += 1.0
		"rapid": player.fire_rate *= 1.55
		"split": player.projectiles += 1
		"afterburner": player.afterburner = int(player.get("afterburner", 0)) + 1; player.dash_cd_max *= 0.88 # Afterburner (Dec 25): dash recharges quicker per level
		"damage": player.damage *= 1.85; player.bullet_r += 2.0
		"explosive": player.explosive += 1
		"pierce": player.pierce += 1
		"chain": player.chain += 1
		"drone": player.drones += 1
		"reactor": player.fire_rate *= 1.05; player.damage *= 1.18
		"targeting": player.crit += 0.12 # parked Dec 23 (cut from draft)
		"speed": player.speed *= 1.2
		"crit": # Crit Core covers chance + damage (Targeting Computer cut Dec 23)
			player.crit += 0.10
			player.crit_mult += 0.7
		"heal": # parked Dec 23; kept inert
			player.max_hp += 15.0
			player.hp = minf(player.max_hp, player.hp + 50.0)
		"flak":
			player.flak += 1
			if player.flak == 1:
				player.flak_timer = 0.5
		"saw": player.saw += 1
		"singmines":
			player.singmines += 1
			if player.singmines == 1:
				player.mines_timer = 0.8
		"hullborer":
			player.hullborer += 1
			if player.hullborer == 1:
				player.hullborer_timer = 0.5
		"subzero":
			player.subzero += 1
			if player.subzero == 1:
				player.subzero_timer = 0.45
		"blackhole":
			player.blackhole += 1
			if player.blackhole == 1:
				player.blackhole_timer = 1.2
		"acidbomb":
			player.acidbomb = int(player.get("acidbomb", 0)) + 1
			if int(player.acidbomb) == 1:
				player.acidbomb_timer = 0.7
		"scavenger": player.scavenger += 1
		"detonator": player.detonator += 1
		"magnet": player.collector += 1; player.magnet += 150.0 # Salvage Collector (Dec 24)
		"dash": player.dashcap += 1; player.dash_cd_max *= 0.8 # Dash Capacitor (Dec 24)
		"repulser": player.repulser += 1; player.repulser_cd = 0.0 # Repulser Shield (Dec 24): ready on pickup
		"salvage", "salvage_r":
			player.hp = minf(player.max_hp, player.hp + 50.0)
			score += 2000
		"fission": # SURGE: randomly level 1-5 owned powers (incl. hybrids to cap LV3)
			normalize_fusions()
			var pool: Array = []
			for u in UPGRADES:
				var lvl: int = upgrades.get(u.id, 0)
				if lvl > 0 and lvl < 3 and not banished.has(u.id):
					pool.append(u.id)
			for i in fusions.size():
				if int(fusions[i].level) < HYBRID_MAX_LEVEL and not banished.has(hybrid_key(fusions[i])):
					pool.append("fused:" + str(i))
			for ae in owned_ascensions():
				if int(upgrades.get(ae.id, 0)) < asc_max_level(ae.id):
					pool.append("asc:" + ae.id)
			pool.shuffle()
			var want = randi_range(3, 5) if has_contract("reactor_tuner") else randi_range(1, 5) # Reactor Tuner: better SURGE
			var n = 0
			for pid in pool.slice(0, want):
				if pid.begins_with("asc:"):
					var said2 = pid.trim_prefix("asc:")
					upgrades[said2] = mini(asc_max_level(said2), int(upgrades.get(said2, 0)) + 1)
					apply_upgrade(said2)
				elif pid.begins_with("fused:"):
					var f: Dictionary = fusions[int(pid.trim_prefix("fused:"))]
					f.level = mini(HYBRID_MAX_LEVEL, int(f.level) + 1)
					apply_hybrid_surge(f) # surge tier; components stay full LV3
				else:
					apply_upgrade(pid)
					upgrades[pid] = upgrades.get(pid, 0) + 1
				n += 1
			if n == 0:
				score += 3000
				add_floater(player.pos + Vector2(0, -44), "+3000 score", GOLD, 18, 1.4)
			else:
				add_floater(player.pos + Vector2(0, -44), "SURGE x" + str(n), Color(0.78, 0.57, 1.0), 18, 1.4)
		# --- Weapon Ascensions (weapon+weapon; merged LV3 effects kept)
		"tempestbeam": player.ion = 4; player.chain += 2; player.tempest = 1; player.damage *= 1.15
		"stormfield": player.ion = 4; player.damage *= 1.1 # bubble x1.7 via tesla_radius()
		"homingsun": player.seekers += 2; player.crit_mult = maxf(player.crit_mult, 6.0); player.damage *= 1.2
		"clustersun": player.crit_mult = maxf(player.crit_mult, 5.0); player.damage *= 1.2 # bomblets via explode_flak
		"skyfallswarm": player.seekers += 3; player.damage *= 1.15 # +2 bugs via hullborer_params()
		"razorstorm": player.damage *= 1.1 # extra blade + bubble via saw_params()/tesla_radius()
		"judgementstorm": player.chain += 2; player.crit += 0.05 # bugs hunt elites/parts via judge flag
		"minefield": player.damage *= 1.15 # bomblets + armored creeping mines via flags
		"grinderfield": player.damage *= 1.15 # faster halo + armored creeping mines via flags
		"lanceofdawn": player.ion = 4; player.railgun = 4; player.crit_mult = maxf(player.crit_mult, 5.0); player.damage *= 1.25
		"twinsing": player.damage *= 1.12; player.blackhole_timer = minf(player.blackhole_timer, 0.6) # faster/wider/+1 delete via blackhole_params(); mines via mine_params()
		"cryostorm": player.damage *= 1.12; player.subzero_timer = minf(player.subzero_timer, 0.35) # +2 shards/frost nova via subzero_params()/shatter
		# --- Accessory Ascensions (accessory+accessory)
		"glasscannon":
			player.damage *= 1.6; player.crit += 0.2; player.crit_mult += 1.5; player.fire_rate *= 1.15
			var gc_cap = minf(player.max_hp, maxf(60.0, player.max_hp - 40.0)) # Glasswing 45: cap must not RAISE hull
			player.hull_cap = gc_cap if player.get("hull_cap", 0.0) <= 0.0 else minf(float(player.hull_cap), gc_cap)
			player.max_hp = float(player.hull_cap); player.hp = minf(player.hp, player.max_hp)
		"harvestfield": player.magnet += 220.0; player.damage *= 1.1 # overheal/repair via flags
		"pinball": player.projectiles += 1; player.afterburner_bonus = int(player.get("afterburner_bonus", 0)) + 1; player.damage *= 1.25 # Solar Fan
		"carrier": player.drones += 2; player.drone_split = 1
		"overdrive": player.overdrive = 1; player.heat = 0.0; player.heat_shots = 0
		"slipstream": player.dash_cd_max *= 0.7; player.fire_rate *= 1.15
		"hive": player.drones += 2; player.drone_split = 1; player.fire_rate *= 1.15
		"bulletstorm": player.fire_rate *= 1.35; player.dash_cd_max *= 0.75; player.afterburner_bonus = int(player.get("afterburner_bonus", 0)) + 1; player.damage *= 1.2 # Afterburn Storm
		"clusterrounds": player.projectiles += 1; player.damage *= 1.1 # bigger kill explosions + shrapnel via kill_enemy
		"phaseassassin": player.crit += 0.15; player.crit_mult += 1.0 # post-dash crit via update_player
		"tractorwing": player.drones += 1; player.magnet += 200.0; player.damage *= 1.1
		"shockwave": player.repulser_cd = 0.0; player.damage *= 1.1 # bigger/faster/damaging repulse via repulser_params(); dash resets cd
		"corrosionbarrage", "meltingbrood": player.damage *= 1.12; player.acid_bonus = int(player.get("acid_bonus", 0)) + 1; player.acidbomb_timer = minf(float(player.get("acidbomb_timer", 0.6)), 0.6)
		"meltdown": player.damage *= 1.25; player.acid_bonus = int(player.get("acid_bonus", 0)) + 2; player.acidbomb_timer = minf(float(player.get("acidbomb_timer", 0.6)), 0.6)
		"frozensing": player.damage *= 1.12; player.blackhole_timer = minf(player.blackhole_timer, 0.6); player.subzero_timer = minf(player.subzero_timer, 0.35)
		"staticbrood2": player.chain += 2; player.damage *= 1.12
		"blastwave": player.repulser_cd = 0.0; player.damage *= 1.12
		"thornharvest": player.repulser_cd = 0.0; player.damage *= 1.1
		"frozenhorizon": player.damage *= 1.25
		"grindercat": player.tesla = 4; player.damage *= 1.25
		"staticswarm": player.seekers += 2; player.chain += 3; player.damage *= 1.2
		"thornsov": player.dash_cd_max *= 0.6; player.repulser_cd = 0.0; player.damage *= 1.15
		# --- Parked cross-mixed Ascensions (removed Dec 23, code inert)
		"ionstorm": player.chain += 2; player.fire_rate *= 1.25
		"godslug": player.crit_mult = 6.0; player.damage *= 1.3
		"swarm": player.seekers += 3
		"tempest": player.tempest = 1; player.fire_rate *= 1.35
		"clustercat": player.damage *= 1.15
		"buzzsaw": player.damage *= 1.1
		"fortress": player.max_hp += 25.0; player.hp = minf(player.max_hp, player.hp + 25.0)
		"judgement": player.crit += 0.05
		"chainreaction": player.chain += 1
		# --- Triple Ascensions: component LV3 effects already merged in;
		# these packages are the run-defining extra on top.
		"zeus":
			player.ion = 4; player.chain += 4; player.triple_t = 0.3
			player.damage *= 1.25
		"solar": # Nova Blaster + Seekers + Flak (redo Dec 23)
			player.railgun = 4; player.seekers += 3
			player.crit_mult = maxf(player.crit_mult, 6.0); player.damage *= 1.3
		"horizon":
			player.ion = 4; player.railgun = 4; player.triple_t = 0.8
			player.damage *= 1.3; player.magnet += 240.0
		"skyfall":
			player.ion = 4; player.skyfall_t = 0.6
			player.damage *= 1.25
		"abszero":
			player.tesla = 4; player.subzero = 4; player.chain += 3; player.abszero_t = 0.8
			player.damage *= 1.2
		# --- Accessory Triples: merged LV3 effects + crazy package
		"glassstar":
			player.damage *= 2.0; player.crit += 0.25; player.crit_mult += 2.0
			player.fire_rate *= 1.5; player.bullet_r += 2.0
			var gs_cap = minf(70.0, player.max_hp) # Glasswing 45: cap must not RAISE hull
			player.hull_cap = gs_cap if player.get("hull_cap", 0.0) <= 0.0 else minf(float(player.hull_cap), gs_cap)
			player.max_hp = float(player.hull_cap); player.hp = minf(player.hp, player.max_hp)
		"slipstreamsov":
			player.dash_cd_max *= 0.45; player.magnet += 320.0; player.fire_rate *= 1.35; player.damage *= 1.2
		"carriongod":
			player.magnet += 260.0; player.damage *= 1.15 # overheal/explosions/repair via flags
		"swarmsovereign":
			player.drones += 4; player.drone_split = 1; player.projectiles += 2
			player.afterburner_bonus = int(player.get("afterburner_bonus", 0)) + 2; player.damage *= 1.2
		"bloodengine":
			player.damage *= 1.25; player.blood_heat = 0.5 # kill momentum via kill_enemy/update_player
	enforce_hull_cap()


# ---------------------------------------------------------------- fx
# --- GPU particle pools (Dec 26, 2026 migration) ----------------------
# Burst kinds that used to cost 1-3 canvas draw calls per particle now
# cost ONE draw call per burst: a pooled one-shot GPUParticles2D fires
# the same fx textures with materials tuned to the CPU originals
# (velocity ranges, lifetimes, fade ramps, growth/shrink curves).
# Emitters are children of the camera-transformed roots (additive for
# hot kinds, smoke_root for smoke) with local_coords, and an emitter is
# only reused after its particles have fully lived out, so on-screen
# particles never jump. If every pooled emitter is busy, callers fall
# back to the CPU particle path — visuals never pop or vanish.
func _gpu_ramp(pts: Array) -> GradientTexture1D:
	var offs = PackedFloat32Array()
	var cols = PackedColorArray()
	for pt in pts:
		offs.append(float(pt[0]))
		cols.append(pt[1])
	var grad = Gradient.new()
	grad.offsets = offs
	grad.colors = cols
	var ramp = GradientTexture1D.new()
	ramp.gradient = grad
	return ramp


func _gpu_emitter(kind: String, parent: Node) -> GPUParticles2D:
	var e = GPUParticles2D.new()
	e.one_shot = true
	e.local_coords = true
	e.amount = 8
	e.visibility_rect = Rect2(-1600, -1600, 3200, 3200)
	var m = ParticleProcessMaterial.new()
	m.direction = Vector3(1, 0, 0)
	m.spread = 180.0
	m.gravity = Vector3.ZERO
	match kind:
		"spark":
			e.lifetime = 0.8
			e.explosiveness = 0.95
			var img = fx_tex["spark"].get_image()
			img.rotate_90(true) # long axis -> Y (align-Y flag)
			e.texture = ImageTexture.create_from_image(img)
			m.set_particle_flag(ParticleProcessMaterial.PARTICLE_FLAG_ALIGN_Y_TO_VELOCITY, true)
			m.scale_min = 0.05
			m.scale_max = 0.14
			m.color_ramp = _gpu_ramp([[0.0, Color(1, 1, 1, 1.0)], [1.0, Color(1, 1, 1, 0.0)]])
		"fire":
			e.lifetime = 0.6
			e.explosiveness = 0.9
			e.texture = fx_tex["flame"]
			m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
			m.emission_sphere_radius = 12.0
			m.gravity = Vector3(0, -130, 0) # flame tongues rise
			m.initial_velocity_min = 40.0
			m.initial_velocity_max = 170.0
			m.scale_min = 0.07
			m.scale_max = 0.17
			m.hue_variation_min = -0.04
			m.hue_variation_max = 0.04
			var sc = Curve.new()
			sc.add_point(Vector2(0, 1.0))
			sc.add_point(Vector2(1, 0.35))
			var sct = CurveTexture.new()
			sct.curve = sc
			m.scale_curve = sct
			m.color_ramp = _gpu_ramp([[0.0, Color(1, 1, 1, 1.0)], [1.0, Color(1, 1, 1, 0.0)]])
		"ember":
			e.lifetime = 1.5
			e.explosiveness = 0.9
			e.texture = fx_tex["glow"]
			m.gravity = Vector3(0, 150, 0) # fallout sinks
			m.initial_velocity_min = 30.0
			m.initial_velocity_max = 150.0
			m.damping_min = 20.0
			m.damping_max = 50.0
			m.scale_min = 0.05
			m.scale_max = 0.12
			# flicker approximated by a dipping alpha ramp
			m.color_ramp = _gpu_ramp([[0.0, Color(1, 1, 1, 1.0)], [0.3, Color(1, 1, 1, 0.55)],
				[0.55, Color(1, 1, 1, 0.95)], [0.8, Color(1, 1, 1, 0.5)], [1.0, Color(1, 1, 1, 0.0)]])
		"smoke":
			e.lifetime = 1.4
			e.explosiveness = 0.85
			e.texture = fx_tex["smoke"]
			m.direction = Vector3(0, -1, 0)
			m.spread = 35.0
			m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
			m.emission_sphere_radius = 10.0
			m.gravity = Vector3(0, -22, 0) # puffs buoy upward
			m.initial_velocity_min = 35.0
			m.initial_velocity_max = 90.0
			m.damping_min = 5.0
			m.damping_max = 15.0
			m.scale_min = 0.12
			m.scale_max = 0.27
			var sc2 = Curve.new()
			sc2.add_point(Vector2(0, 0.8))
			sc2.add_point(Vector2(1, 1.6))
			var sct2 = CurveTexture.new()
			sct2.curve = sc2
			m.scale_curve = sct2
			m.color_ramp = _gpu_ramp([[0.0, Color(1, 1, 1, 1.0)], [1.0, Color(1, 1, 1, 0.0)]])
	e.process_material = m
	parent.add_child(e)
	e.emitting = false
	return e


func _setup_gpu_fx() -> void:
	if additive == null or not fx_tex.has("spark"):
		return
	smoke_root = Node2D.new()
	smoke_root.z_index = 4 # above world/ships (parent pass), below additive FX (z 5)
	add_child(smoke_root)
	var sizes = {"spark": 48, "fire": 20, "ember": 20, "smoke": 28}
	for kind in sizes:
		var parent: Node = smoke_root if kind == "smoke" else additive
		var pool: Array = []
		var busy: Array = []
		for i in int(sizes[kind]):
			pool.append(_gpu_emitter(kind, parent))
			busy.append(0.0)
		gpu_pools[kind] = pool
		gpu_busy[kind] = busy
		gpu_pool_idx[kind] = 0
		gpu_emitted[kind] = 0
	gpu_fx_ready = true


func gpu_fx_live_count() -> int:
	# Live GPU particles (for cap / density accounting parity with the
	# old all-CPU counts). Cached: fx_scale() is called many times per
	# frame, so the expiry scan runs once per frame in _sync_gpu_fx.
	return gpu_live_cached


func fx_total_count() -> int:
	return particles.size() + gpu_live_cached


func _sync_gpu_fx(vis: bool, root_pos: Vector2, speed: float) -> void:
	# Keep GPU FX in lockstep with the CPU FX rules: hidden behind draft
	# cards / pause (additive layer rules), frozen while CPU fx freeze
	# (upgrade/pause), slowed during hitstop, camera transform matched.
	if smoke_root != null:
		smoke_root.visible = vis
		smoke_root.position = root_pos
	smoke_root.scale = wzoomv()
	# Once-per-frame GPU accounting refresh (see gpu_fx_live_count).
	if not gpu_live.is_empty():
		var kept: Array = []
		var n = 0
		for ent in gpu_live:
			if float(ent[0]) > time:
				kept.append(ent)
				n += int(ent[1])
		gpu_live = kept
		gpu_live_cached = n
	if gpu_fx_ready and speed != gpu_last_speed:
		gpu_last_speed = speed
		for kind in gpu_pools:
			for e in gpu_pools[kind]:
				e.speed_scale = speed


func gpu_emit(kind: String, pos: Vector2, n: int, color: Color, p1: float = 0.0, p2: float = 0.0) -> bool:
	# Fire one pooled emitter. p1/p2 are kind params: spark = speed,
	# fire = source radius, smoke = spread radius. Returns false when
	# every emitter is still busy -> caller uses the CPU path instead.
	if not gpu_fx_ready or n <= 0:
		return false
	var pool: Array = gpu_pools.get(kind, [])
	if pool.is_empty():
		return false
	var busy: Array = gpu_busy[kind]
	var start = int(gpu_pool_idx[kind])
	for k in pool.size():
		var idx = (start + k) % pool.size()
		if float(busy[idx]) > time:
			continue
		var e: GPUParticles2D = pool[idx]
		var m: ParticleProcessMaterial = e.process_material
		m.color = color
		match kind:
			"spark":
				m.initial_velocity_min = 0.25 * p1
				m.initial_velocity_max = 1.25 * p1
				m.damping_min = 1.2 * p1
				m.damping_max = 2.0 * p1
			"fire":
				m.emission_sphere_radius = p1 * 0.3
			"smoke":
				m.emission_sphere_radius = p1 * 0.4
		e.amount = n
		e.position = pos
		busy[idx] = time + e.lifetime + 0.05
		gpu_pool_idx[kind] = (idx + 1) % pool.size()
		gpu_live.append([time + e.lifetime, n])
		if gpu_live.size() > 256:
			gpu_live = gpu_live.filter(func(ent): return float(ent[0]) > time)
		gpu_emitted[kind] = int(gpu_emitted[kind]) + n
		e.restart()
		return true
	return false


func add_particle(p: Dictionary) -> void:
	if particles.size() < particle_cap():
		particles.append(p)


func cap_fx_arrays() -> void:
	# Slice trims (one copy) instead of pop_front loops: pop_front on a
	# big Array shifts every element, O(n) each — a stutter source in
	# kill storms. Caps lowered in the Dec 24 perf pass.
	if bullets.size() > 420:
		bullets = bullets.slice(bullets.size() - 420)
	if ebullets.size() > 300:
		ebullets = ebullets.slice(ebullets.size() - 300)
	if rings.size() > [64, 44, 28][quality]:
		rings = rings.slice(rings.size() - [64, 44, 28][quality])
	if flashes.size() > [64, 44, 28][quality]:
		flashes = flashes.slice(flashes.size() - [64, 44, 28][quality])
	if starbursts.size() > [44, 30, 18][quality]:
		starbursts = starbursts.slice(starbursts.size() - [44, 30, 18][quality])
	if pending_blasts.size() > 80:
		pending_blasts = pending_blasts.slice(pending_blasts.size() - 80)
	if casings.size() > [56, 36, 18][quality]:
		casings = casings.slice(casings.size() - [56, 36, 18][quality])
	if debris.size() > [120, 80, 44][quality]:
		debris = debris.slice(debris.size() - [120, 80, 44][quality])


func mk_particle(pos: Vector2, vel: Vector2, color: Color, life: float) -> Dictionary:
	return {"pos": pos, "vel": vel, "color": color, "life": life, "max": life, "r": 1.0 + randf() * 2.5, "kind": "spark"}


func burst(pos: Vector2, color: Color, n: int, speed: float) -> void:
	n = maxi(1, int(float(n) * fx_scale()))
	if fx_total_count() >= particle_cap():
		return
	n = mini(n, particle_cap() - fx_total_count())
	if gpu_emit("spark", pos, n, color, speed):
		return # GPU pool fired; CPU fallback below only on pool exhaustion
	for i in n:
		var a = randf() * TAU
		var sp = (0.25 + randf()) * speed
		var p = mk_particle(pos, Vector2.from_angle(a) * sp, color, 0.35 + randf() * 0.45)
		p.max = 0.8
		add_particle(p)


func spawn_smoke(pos: Vector2, n: int, spread: float) -> void:
	n = maxi(1, int(float(n) * fx_scale()))
	if fx_total_count() >= particle_cap():
		return
	n = mini(n, particle_cap() - fx_total_count())
	# GPU smoke is one tint per burst; the CPU mix was ~60% gray /
	# ~40% hot orange — pick per burst with the same odds.
	var scol = Color(0.47, 0.47, 0.55, 0.55) if randf() < 0.6 else Color(1.0, 0.47, 0.28, 0.7)
	if gpu_emit("smoke", pos, n, scol, spread):
		return
	for i in n:
		var p = mk_particle(pos + Vector2(randf_range(-spread, spread) * 0.4, randf_range(-spread, spread) * 0.3),
			Vector2(randf_range(-25, 25), randf_range(-85, -35)),
			Color(0.47, 0.47, 0.55, 0.55) if randf() < 0.6 else Color(1.0, 0.47, 0.28, 0.7), 0.9 + randf() * 0.5)
		p.r = 5.0 + randf() * 6.0
		p.kind = "smoke"
		add_particle(p)


func spawn_debris(pos: Vector2, color: Color, n: int, speed: float) -> void:
	n = maxi(1, int(float(n) * fx_scale()))
	for i in n:
		var a = randf() * TAU
		debris.append({"pos": pos, "vel": Vector2.from_angle(a) * speed * randf_range(0.3, 1.0),
			"rot": randf() * TAU, "vr": randf_range(-7.0, 7.0), "life": 0.6 + randf() * 0.5,
			"max": 1.1, "color": color, "size": randf_range(3.0, 8.0)})
	var dcap2 = [120, 80, 44][quality]
	if debris.size() > dcap2:
		debris = debris.slice(debris.size() - dcap2)


func add_floater(pos: Vector2, txt: String, color: Color, size: int, life: float) -> void:
	if floaters.size() >= [42, 32, 24][quality]:
		floaters.pop_front()
	floaters.append({"pos": pos + Vector2(randf_range(-8, 8), 0), "text": txt, "color": color, "life": life, "max": life, "size": size, "vx": randf_range(-16, 16)})


func add_arc(from: Vector2, to: Vector2, color: Color, width: float) -> void:
	if arcs.size() >= [72, 52, 36][quality]:
		arcs.pop_front() # perf cap (Tempest storm)
	arcs.append({"from": from, "to": to, "life": 0.3, "max": 0.3, "color": color, "width": width})


func spawn_embers(pos: Vector2, n: int, col: Color) -> void:
	# Slow falling ember fallout after explosions (kind "ember": gravity
	# + flicker in update/draw). Capped by particle_cap like everything.
	n = maxi(1, int(float(n) * fx_scale()))
	if gpu_emit("ember", pos, n, col):
		return # GPU pool fired; CPU fallback below only on pool exhaustion
	for i in n:
		if particles.size() >= particle_cap():
			break
		var a = randf() * TAU
		var ep = mk_particle(pos + Vector2(randf_range(-14, 14), randf_range(-10, 10)),
			Vector2.from_angle(a) * randf_range(30.0, 150.0), col, randf_range(0.7, 1.5))
		ep.r = randf_range(1.4, 3.0)
		ep.kind = "ember"
		add_particle(ep)


func spawn_crystal_shards(pos: Vector2, n: int, speed: float) -> void:
	# Salvage crystal shards spreading from a kill/collect (Dec 24:
	# painted glowing crystals with trail/sparkle, never orange sticks).
	n = maxi(1, int(float(n) * fx_scale()))
	# Concurrent cap: dense kills must not carpet the screen in crystals
	var live_crystals = 0
	for q in particles:
		if q.get("kind", "") == "crystal":
			live_crystals += 1
	n = mini(n, maxi(0, 36 - live_crystals))
	for i in n:
		if particles.size() >= particle_cap():
			break
		var a = randf() * TAU
		var cp = mk_particle(pos + Vector2(randf_range(-8, 8), randf_range(-8, 8)),
			Vector2.from_angle(a) * speed * randf_range(0.35, 1.0),
			Color(1.0, 0.82, 0.4), randf_range(0.4, 0.7))
		cp.r = randf_range(2.8, 5.2)
		cp.kind = "crystal"
		cp["rot"] = randf() * TAU
		cp["vr"] = randf_range(-6.0, 6.0)
		add_particle(cp)


func impact_detail(pos: Vector2, dir: Vector2, col: Color, power: float) -> void:
	# Directional hit feedback: spark cone back toward the shooter,
	# armor chips (debris), tiny impact ring. power ~0.5 tick .. 2 crit.
	var back = -dir
	if back == Vector2.ZERO:
		back = Vector2.UP
	var n = maxi(2, int(round((5.0 + power * 6.0) * fx_scale())))
	for i in n:
		if particles.size() >= particle_cap():
			break
		var a = back.angle() + randf_range(-0.85, 0.85)
		var sp = mk_particle(pos, Vector2.from_angle(a) * randf_range(90.0, 300.0) * (0.7 + power * 0.35),
			col if randf() < 0.7 else Color(1.0, 0.9, 0.65), randf_range(0.16, 0.4))
		sp.r = randf_range(1.2, 2.6)
		add_particle(sp)
	if randf() < 0.55 * power:
		spawn_debris(pos, Color(0.82, 0.85, 0.9), 2, 190.0)
	if rings.size() < 70:
		rings.append({"pos": pos, "r": 4.0, "grow": 190.0 + power * 90.0, "life": 0.18, "max": 0.18, "color": col})


var explosion_budget_frame = -1
var explosion_budget_count = 0

func explosion_detail(pos: Vector2, radius: float, col: Color, power: float) -> void:
	# Per-frame budget: solar triple chains dozens of explosions/frame;
	# past the budget the core flash/ring still read via callers' bursts.
	var frame = Engine.get_process_frames()
	if frame != explosion_budget_frame:
		explosion_budget_frame = frame
		explosion_budget_count = 0
	explosion_budget_count += 1
	if explosion_budget_count > [8, 5, 3][quality]:
		return
	# Layered explosion: white core flash, colored fireball, offset
	# secondary fireballs, double shockwave, fire tongues, smoke,
	# debris plates, ember fallout.
	if flashes.size() < [64, 44, 28][quality]:
		flashes.append({"pos": pos, "r": radius * 0.34, "life": 0.1, "max": 0.1, "color": Color.WHITE})
		flashes.append({"pos": pos, "r": radius * 0.62, "life": 0.16, "max": 0.16, "color": col})
	for fi in int((2.0 + power * 2.0) * fx_scale()):
		var foff = Vector2(randf_range(-radius, radius) * 0.34, randf_range(-radius, radius) * 0.28)
		flashes.append({"pos": pos + foff, "r": radius * randf_range(0.24, 0.42),
			"life": randf_range(0.14, 0.24), "max": 0.24,
			"color": col.lerp(Color(1.0, 0.62, 0.2), randf() * 0.6)})
	if rings.size() < [64, 44, 28][quality]:
		rings.append({"pos": pos, "r": radius * 0.16, "grow": radius / 0.16, "life": 0.34, "max": 0.34, "color": col})
		if quality < 2:
			rings.append({"pos": pos, "r": radius * 0.08, "grow": radius / 0.3, "life": 0.5, "max": 0.5, "color": Color(1.0, 0.9, 0.65)})
	var fire_n = int((5.0 + power * 7.0) * fx_scale())
	if fire_n > 0 and not gpu_emit("fire", pos, fire_n, Color(1.0, 0.57, 0.16), radius):
		for i in fire_n:
			if particles.size() >= particle_cap():
				break
			var fa = randf() * TAU
			var fp = mk_particle(pos + Vector2.from_angle(fa) * radius * randf() * 0.3,
				Vector2.from_angle(fa) * randf_range(40.0, 170.0) + Vector2(0, -50),
				Color(1.0, randf_range(0.42, 0.72), 0.16), randf_range(0.28, 0.6))
			fp.r = randf_range(3.0, 6.5) * (0.7 + power * 0.3)
			fp.kind = "fire"
			add_particle(fp)
	spawn_smoke(pos, int(3.0 + power * 4.0), radius * 0.4)
	spawn_debris(pos, col, int(3.0 + power * 5.0), 260.0 + power * 80.0)
	spawn_embers(pos, int(6.0 + power * 9.0), Color(1.0, 0.62, 0.22))


func spawn_casing(pos: Vector2, angle: float) -> void:
	if casings.size() >= [56, 36, 18][quality]:
		casings.pop_front()
	var side = 1.0 if randf() < 0.5 else -1.0
	var eject = Vector2.from_angle(angle + side * randf_range(1.15, 1.65))
	casings.append({"pos": pos, "vel": eject * randf_range(90.0, 170.0) - Vector2.from_angle(angle) * 40.0,
		"rot": randf() * TAU, "vr": randf_range(-14.0, 14.0), "life": randf_range(0.5, 0.85), "max": 0.85})


func update_fx(delta: float) -> void:
	cap_fx_arrays()
	# Reverse-index remove_at everywhere: duplicate()+erase() was O(n^2)
	# at 1000+ particles and a prime stutter source in hectic screens.
	for i in range(death_ghosts.size() - 1, -1, -1):
		if i >= death_ghosts.size():
			continue # array cleared/filtered mid-iteration (boss death, special, repulser)
		death_ghosts[i].life -= delta
		if death_ghosts[i].life <= 0.0:
			death_ghosts.remove_at(i)
	var cap = particle_cap()
	if particles.size() > cap:
		particles = particles.slice(particles.size() - cap)
	var damp = pow(0.96, delta * 60.0)
	for i in range(particles.size() - 1, -1, -1):
		if i >= particles.size():
			continue # array cleared/filtered mid-iteration (boss death, special, repulser)
		var p = particles[i]
		p.life -= delta
		if p.life <= 0.0:
			particles.remove_at(i)
			continue
		p.pos += p.vel * delta
		p.vel *= damp
		var pkind: String = p.get("kind", "spark") # Dec 26 optimization: one get per particle (was 4)
		if pkind == "smoke":
			p.r += delta * 9.0
			p.vel.y -= delta * 22.0
		elif pkind == "fire":
			p.vel.y -= delta * 130.0 # flame tongues lick upward and shrink
			p.r = maxf(0.6, p.r - delta * 5.0)
		elif pkind == "crystal":
			p["rot"] = float(p.get("rot", 0.0)) + float(p.get("vr", 0.0)) * delta
			p.vel.y += delta * 60.0 # crystals arc, then settle
		elif pkind == "ember":
			p.vel.y += delta * 150.0 # ember fallout sinks and drifts
			p.vel.x += sin(time * 7.0 + p.pos.y * 0.05) * delta * 26.0
	for i in range(rings.size() - 1, -1, -1):
		if i >= rings.size():
			continue # array cleared/filtered mid-iteration (boss death, special, repulser)
		var r = rings[i]
		r.life -= delta
		r.r = maxf(1.0, r.r + r.grow * delta)
		if r.life <= 0.0:
			rings.remove_at(i)
	for i in range(arcs.size() - 1, -1, -1):
		if i >= arcs.size():
			continue # array cleared/filtered mid-iteration (boss death, special, repulser)
		arcs[i].life -= delta
		if arcs[i].life <= 0.0:
			arcs.remove_at(i)
	for i in range(floaters.size() - 1, -1, -1):
		if i >= floaters.size():
			continue # array cleared/filtered mid-iteration (boss death, special, repulser)
		var f = floaters[i]
		f.life -= delta
		f.pos.y -= 52.0 * delta
		f.pos.x += f.get("vx", 0.0) * delta
		if f.life <= 0.0:
			floaters.remove_at(i)
	for i in range(afterimages.size() - 1, -1, -1):
		if i >= afterimages.size():
			continue # array cleared/filtered mid-iteration (boss death, special, repulser)
		afterimages[i].life -= delta
		if afterimages[i].life <= 0.0:
			afterimages.remove_at(i)
	for arr in [flashes, beams, starbursts, ghosts, vortices, trail]:
		for i in range(arr.size() - 1, -1, -1):
			if i >= arr.size():
				continue # array cleared/filtered mid-iteration (boss death, special, repulser)
			var it = arr[i]
			it.life -= delta
			if it.has("grow"):
				it.r = maxf(1.0, it.r + it.grow * delta)
			if it.life <= 0.0:
				arr.remove_at(i)
	for v in vortices:
		v.r = maxf(24.0, v.r - 200.0 * delta)
	for i in range(casings.size() - 1, -1, -1):
		if i >= casings.size():
			continue # array cleared/filtered mid-iteration (boss death, special, repulser)
		var cs = casings[i]
		cs.life -= delta
		if cs.life <= 0.0:
			casings.remove_at(i)
			continue
		cs.pos += cs.vel * delta
		cs.vel *= damp
		cs.vel.y += delta * 120.0
		cs.rot += cs.vr * delta
	for i in range(debris.size() - 1, -1, -1):
		if i >= debris.size():
			continue # array cleared/filtered mid-iteration (boss death, special, repulser)
		var d = debris[i]
		d.life -= delta
		if d.life <= 0.0:
			debris.remove_at(i)
			continue
		d.pos += d.vel * delta
		d.vel *= damp
		d.rot += d.vr * delta


# ---------------------------------------------------------------- save
func save_best() -> void:
	if not run_banked and state in ["dead", "win"]:
		# Salvage banks win or lose: kills + shards + boss bonus.
		run_banked = true
		finalize_run_records(state == "win") # before best_* update: NEW RECORD flags
		if state == "win":
			check_ending_unlock()
		# Delta banking: a continued run banks each zone once, never twice.
		var delta_kills = maxi(0, run_kills - banked_run_kills)
		var delta_shards = maxi(0, shards - banked_shards)
		var delta_auto = maxi(0, run_auto_salvage - banked_auto_salvage)
		var delta_graze = maxi(0, run_graze_salvage - banked_graze_salvage)
		last_salvage = int(roundf((float(delta_kills) + float(delta_shards) / 2.0 + (250.0 if state == "win" else 0.0)) * float(player.get("ship_salvage_mult", 1.0)))) + delta_auto + delta_graze
		banked_run_kills = run_kills; banked_shards = shards
		banked_auto_salvage = run_auto_salvage; last_auto_salvage = delta_auto
		banked_graze_salvage = run_graze_salvage
		contract_bonus_paid = 0
		if contract_active and state == "win" and not bool(contract_done.get(contract_date, false)):
			contract_done[contract_date] = true
			contract_bonus_paid = int(daily_contract().bonus)
			last_salvage += contract_bonus_paid
		salvage += last_salvage
	best_score = maxi(best_score, score)
	best_kills = maxi(best_kills, run_kills)
	persist_save()


func persist_save() -> void:
	var cfg = ConfigFile.new()
	cfg.set_value("best", "score", best_score)
	cfg.set_value("best", "kills", best_kills)
	cfg.set_value("meta", "salvage", salvage)
	cfg.set_value("meta", "unlocks", meta_unlocks)
	cfg.set_value("meta", "loadout", meta_loadout)
	cfg.set_value("settings", "shake_on", shake_on)
	cfg.set_value("settings", "music_on", music_on)
	cfg.set_value("settings", "sfx_on", sfx_on)
	cfg.set_value("settings", "reticle_on", reticle_on)
	cfg.set_value("settings", "music_vol_db", music_vol_db)
	cfg.set_value("settings", "sfx_vol_db", sfx_vol_db)
	cfg.set_value("settings", "rumble_on", rumble_on)
	cfg.set_value("settings", "fullscreen", fullscreen_pref)
	cfg.set_value("settings", "quality_auto", quality_auto)
	cfg.set_value("settings", "quality", quality)
	cfg.set_value("story", "fragments_recovered", fragments_recovered)
	cfg.set_value("story", "endings_unlocked", endings_unlocked)
	cfg.set_value("story", "intro_seen", intro_seen)
	cfg.set_value("ships", "selected", selected_ship)
	cfg.set_value("ships", "unlocks", ship_unlocks)
	cfg.set_value("meta", "records", records)
	cfg.set_value("meta", "contract_done", contract_done)
	cfg.set_value("meta", "contract_on", contract_on)
	cfg.save("user://starfall_save.cfg")


func _load_best() -> void:
	var cfg = ConfigFile.new()
	if cfg.load("user://starfall_save.cfg") == OK:
		best_score = maxi(0, int(cfg.get_value("best", "score", 0)))
		best_kills = maxi(0, int(cfg.get_value("best", "kills", 0)))
		salvage = clampi(int(cfg.get_value("meta", "salvage", 0)), 0, 999999)
		var raw_unlocks = cfg.get_value("meta", "unlocks", {})
		meta_unlocks = {}
		meta_loadout = []
		meta_refund_notice = 0
		if typeof(raw_unlocks) == TYPE_DICTIONARY:
			var known = {}
			for node in META_NODES:
				known[node.id] = true
			for key in raw_unlocks:
				if not bool(raw_unlocks[key]):
					continue
				if known.has(str(key)):
					meta_unlocks[str(key)] = true
				elif META_RETIRED.has(str(key)):
					# Dec 25, 2026 redesign: retired node, full refund.
					meta_refund_notice += int(META_RETIRED[str(key)])
			if meta_refund_notice > 0:
				salvage = clampi(salvage + meta_refund_notice, 0, 999999)
		var raw_loadout = cfg.get_value("meta", "loadout", [])
		if typeof(raw_loadout) == TYPE_ARRAY:
			for entry in raw_loadout:
				var eid = str(entry)
				if meta_unlocks.has(eid) and eid not in meta_loadout and meta_loadout.size() < META_LOADOUT_MAX:
					meta_loadout.append(eid)
		shake_on = bool(cfg.get_value("settings", "shake_on", true))
		music_on = bool(cfg.get_value("settings", "music_on", true))
		sfx_on = bool(cfg.get_value("settings", "sfx_on", true))
		reticle_on = bool(cfg.get_value("settings", "reticle_on", true))
		music_vol_db = clampf(float(cfg.get_value("settings", "music_vol_db", -2.5)), -24.0, 2.0)
		sfx_vol_db = clampf(float(cfg.get_value("settings", "sfx_vol_db", 0.0)), -24.0, 6.0)
		rumble_on = bool(cfg.get_value("settings", "rumble_on", true))
		fullscreen_pref = bool(cfg.get_value("settings", "fullscreen", false))
		quality_auto = bool(cfg.get_value("settings", "quality_auto", true))
		quality = clampi(int(cfg.get_value("settings", "quality", 0)), 0, 2)
		var raw_fragments = cfg.get_value("story", "fragments_recovered", {})
		fragments_recovered = {}
		if typeof(raw_fragments) == TYPE_DICTIONARY:
			for key in raw_fragments:
				if bool(raw_fragments[key]):
					fragments_recovered[str(key)] = true
		var raw_endings = cfg.get_value("story", "endings_unlocked", {})
		endings_unlocked = {}
		if typeof(raw_endings) == TYPE_DICTIONARY:
			for key in raw_endings:
				if bool(raw_endings[key]):
					endings_unlocked[str(key)] = true
		var raw_ships = cfg.get_value("ships", "unlocks", {})
		ship_unlocks = {"standard07": true}
		if typeof(raw_ships) == TYPE_DICTIONARY:
			for ship in SHIPS:
				if bool(raw_ships.get(ship.id, false)):
					ship_unlocks[ship.id] = true
		selected_ship = str(cfg.get_value("ships", "selected", "standard07"))
		if not ship_unlocked(selected_ship):
			selected_ship = "standard07"
		ship_sel = maxi(0, SHIPS.find(ship_def()))
		var raw_records = cfg.get_value("meta", "records", {})
		records = {}
		if typeof(raw_records) == TYPE_DICTIONARY:
			for key in raw_records:
				if typeof(raw_records[key]) == TYPE_DICTIONARY:
					records[str(key)] = raw_records[key]
		var raw_contract = cfg.get_value("meta", "contract_done", {})
		contract_done = {}
		if typeof(raw_contract) == TYPE_DICTIONARY:
			for key in raw_contract:
				if bool(raw_contract[key]):
					contract_done[str(key)] = true
		contract_on = bool(cfg.get_value("meta", "contract_on", false))
		intro_seen = bool(cfg.get_value("story", "intro_seen", false))
		if meta_refund_notice > 0:
			persist_save() # migration done: retired nodes gone, refund banked

# ---------------------------------------------------------------- audio
# Procedural synthesis, no audio files. 44100 Hz, phase-integrated sweeps,
# HTML-exact voice params (see audio-spec.md) + Godot-native extras:
# stereo music with baked dotted-8th delay, section/boss variants with
# bar-boundary crossfade scheduler, ion loop, zap/launch/gravity/nova sounds.
const RATE = 44100
const BAR_DUR = 1.935484 # 124 BPM
const LOOP_DUR = 15.483871 # 8 bars
const FLEET_BAR_DUR = 1.818182 # Zone 2 v4 Euro club score: 132 BPM
const FLEET_LOOP_DUR = 14.545455 # 8 bars at 132 BPM
# Shard tick: low, narrow range (G4-C5). Was a 13-step crystalline bell
# ladder to 3322 Hz — removed Dec 23, 2026, it rang constantly on vacuum.
const PING_SCALE = [392.0, 415.3, 440.0, 466.16, 493.88, 523.25]
const CHORDS = [[293.66, 349.23, 440.0, 587.33], [233.08, 293.66, 349.23, 466.16], [196.0, 233.08, 293.66, 392.0], [220.0, 277.18, 329.63, 440.0]]
const BASS = [36.71, 29.14, 24.5, 27.5]


func _load_wav(path: String, loop: bool):
	if not ResourceLoader.exists(path):
		return null
	var stream = load(path)
	if stream == null:
		return null
	if loop and stream is AudioStreamWAV:
		stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
		stream.loop_begin = 0
		stream.loop_end = int(stream.get_length() * float(stream.mix_rate))
	elif loop and stream is AudioStreamOggVorbis:
		stream.loop = true
	return stream


func _setup_muffle_bus() -> void:
	# Low-hull muffle: everything routes through one bus with a lowpass
	# that closes under 25% hull. Falls back silently if unavailable.
	var idx = AudioServer.get_bus_index("Muffle")
	if idx < 0:
		AudioServer.add_bus()
		idx = AudioServer.bus_count - 1
		AudioServer.set_bus_name(idx, "Muffle")
		AudioServer.set_bus_send(idx, "Master")
		muffle_filter = AudioEffectLowPassFilter.new()
		muffle_filter.cutoff_hz = 18000.0
		AudioServer.add_bus_effect(idx, muffle_filter)
		AudioServer.set_bus_effect_enabled(idx, 0, false)
		# Limiter after the lowpass: dense kill booms stack without clipping.
		var limiter = AudioEffectLimiter.new()
		limiter.ceiling_db = -0.8
		limiter.threshold_db = -6.0
		limiter.soft_clip_db = 2.0
		limiter.soft_clip_ratio = 12.0
		AudioServer.add_bus_effect(idx, limiter)
	muffle_bus = idx
	if muffle_filter == null and AudioServer.get_bus_effect_count(idx) > 0:
		muffle_filter = AudioServer.get_bus_effect(idx, 0)
	# Dedicated Music bus -> Muffle: transition filter sweeps touch music
	# only, never SFX. Lowpass stays open except around variant switches.
	var midx = AudioServer.get_bus_index("Music")
	if midx < 0:
		AudioServer.add_bus()
		midx = AudioServer.bus_count - 1
		AudioServer.set_bus_name(midx, "Music")
		AudioServer.set_bus_send(midx, "Muffle")
		music_filter = AudioEffectLowPassFilter.new()
		music_filter.cutoff_hz = 18000.0
		music_filter.resonance = 0.35
		AudioServer.add_bus_effect(midx, music_filter)
		AudioServer.set_bus_effect_enabled(midx, 0, false)
	music_bus = midx
	if music_filter == null and AudioServer.get_bus_effect_count(midx) > 0:
		music_filter = AudioServer.get_bus_effect(midx, 0)


func update_low_hull_muffle(delta: float) -> void:
	if muffle_bus < 0 or muffle_filter == null:
		return
	var want = 18000.0
	if state in ["playing", "boss", "warning"] and not paused and not player.is_empty() and player.hp > 0.0 and player.hp <= player.max_hp * 0.25:
		want = 850.0
	muffle_cutoff = lerpf(muffle_cutoff, want, minf(1.0, delta * 5.0))
	muffle_filter.cutoff_hz = muffle_cutoff
	AudioServer.set_bus_effect_enabled(muffle_bus, 0, muffle_cutoff < 17000.0)


func _make_audio() -> void:
	_setup_muffle_bus()
	for i in 2:
		var mp = AudioStreamPlayer.new()
		mp.bus = "Music"
		mp.volume_db = music_vol_db
		add_child(mp)
		music_players.append(mp)
	music_player = music_players[0]
	ion_player = AudioStreamPlayer.new()
	ion_player.bus = "Muffle"
	ion_player.volume_db = -24.0
	add_child(ion_player)
	# world SFX: positional pool (distance attenuation + panning by position)
	audio_listener = AudioListener2D.new()
	add_child(audio_listener)
	audio_listener.make_current()
	for i in 16:
		var p = AudioStreamPlayer2D.new()
		p.bus = "Muffle"
		p.max_distance = 1500.0
		p.attenuation = 1.1
		p.panning_strength = 0.85
		add_child(p)
		sfx_players.append(p)
		sfx_prio.append(0)
		sfx_seq.append(0)
	# UI/global SFX: plain pool, no position
	for i in 8:
		var up = AudioStreamPlayer.new()
		up.bus = "Muffle"
		add_child(up)
		ui_players.append(up)
		ui_prio.append(0)
		ui_seq.append(0)
	# Rendered SFX (tools/render_sfx.py) first; procedural bakes as fallback.
	for i in 4:
		var sh = _load_wav("res://assets/sfx_shoot%d.ogg" % (i + 1), false)
		snd_shoots.append(sh if sh != null else _bake_shoot())
		var bm = _load_wav("res://assets/sfx_boom%d.ogg" % (i + 1), false)
		snd_booms.append(bm if bm != null else _wav_mono(_boom_samples(false), false, true))
	for i in 3:
		var bb = _load_wav("res://assets/sfx_boom_big%d.ogg" % (i + 1), false)
		snd_booms_big.append(bb if bb != null else _wav_mono(_boom_samples(true), false, true))
		var eh = _load_wav("res://assets/sfx_enemy_hit%d.ogg" % (i + 1), false)
		snd_enemy_hits.append(eh if eh != null else _bake_enemy_hit())
		var zp = _load_wav("res://assets/sfx_zap%d.ogg" % (i + 1), false)
		snd_zaps.append(zp if zp != null else _bake_zap())
	snd_boom = snd_booms[0]
	snd_boom_big = snd_booms_big[0]
	snd_shoot = snd_shoots[0]
	snd_enemy_hit = snd_enemy_hits[0]
	snd_zap = snd_zaps[0]
	for i in PING_SCALE.size():
		var pg = _load_wav("res://assets/sfx_ping%d.ogg" % i, false)
		snd_pings.append(pg if pg != null else _bake_ping(PING_SCALE[i]))
	snd_ping = snd_pings[0]
	snd_crit = _load_wav("res://assets/sfx_crit.ogg", false)
	if snd_crit == null: snd_crit = _bake_crit()
	snd_hit = _load_wav("res://assets/sfx_player_hit.ogg", false)
	if snd_hit == null: snd_hit = _bake_player_hit()
	snd_shield = _load_wav("res://assets/sfx_shield.ogg", false)
	if snd_shield == null: snd_shield = _bake_shield()
	snd_dash = _load_wav("res://assets/sfx_dash.ogg", false)
	if snd_dash == null: snd_dash = _bake_dash()
	snd_warn = _load_wav("res://assets/sfx_warn.ogg", false)
	if snd_warn == null: snd_warn = _bake_warn()
	snd_upgrade = _load_wav("res://assets/sfx_upgrade.ogg", false)
	if snd_upgrade == null: snd_upgrade = _bake_upgrade(false)
	snd_evolution = _load_wav("res://assets/sfx_ceremony_ascension.ogg", false)
	if snd_evolution == null: snd_evolution = _bake_upgrade(true)
	snd_boss_down = _load_wav("res://assets/sfx_boss_down.ogg", false)
	if snd_boss_down == null: snd_boss_down = _bake_boss_down()
	snd_launch = _load_wav("res://assets/sfx_launch.ogg", false)
	if snd_launch == null: snd_launch = _bake_launch()
	snd_gravity = _load_wav("res://assets/sfx_gravity.ogg", false)
	if snd_gravity == null: snd_gravity = _bake_gravity()
	snd_ricochet = _load_wav("res://assets/sfx_ricochet.ogg", false)
	if snd_ricochet == null: snd_ricochet = _bake_ricochet()
	snd_nova = _load_wav("res://assets/sfx_nova.ogg", false)
	if snd_nova == null: snd_nova = _bake_nova()
	snd_rail_charge = _load_wav("res://assets/sfx_rail_charge.ogg", false)
	if snd_rail_charge == null: snd_rail_charge = _bake_rail_charge()
	snd_rail_fire = _load_wav("res://assets/sfx_rail_fire.ogg", false)
	if snd_rail_fire == null: snd_rail_fire = _bake_rail_fire()
	snd_streak = _load_wav("res://assets/sfx_streak.ogg", false)
	if snd_streak == null: snd_streak = _bake_streak()
	snd_drone_shot = _load_wav("res://assets/sfx_drone_shot.ogg", false)
	snd_enemy_shot = _load_wav("res://assets/sfx_enemy_shot.ogg", false)
	snd_ceremony_asc = snd_evolution
	snd_ceremony_fuse = _load_wav("res://assets/sfx_ceremony_fusion.ogg", false)
	if snd_ceremony_fuse == null: snd_ceremony_fuse = snd_evolution
	snd_ceremony_oc = _load_wav("res://assets/sfx_ceremony_overclock.ogg", false)
	if snd_ceremony_oc == null: snd_ceremony_oc = snd_evolution
	snd_reactor = _load_wav("res://assets/sfx_reactor_pickup.ogg", false)
	snd_ui_hover = _load_wav("res://assets/sfx_ui_hover.ogg", false)
	snd_ui_confirm = _load_wav("res://assets/sfx_ui_confirm.ogg", false)
	snd_reroll = _load_wav("res://assets/sfx_reroll.ogg", false)
	snd_banish = _load_wav("res://assets/sfx_banish.ogg", false)
	snd_meta_buy = _load_wav("res://assets/sfx_meta_buy.ogg", false)
	snd_boss_roar = _load_wav("res://assets/sfx_boss_roar.ogg", false)
	snd_mine_beep = _load_wav("res://assets/sfx_mine_beep.ogg", false)
	snd_low_hull = _load_wav("res://assets/sfx_low_hull.ogg", false)
	# Roster rework SFX: low thock/crunch only, no bells (Dec 23 rule)
	snd_flak = _load_wav("res://assets/sfx_flak.ogg", false)
	if snd_flak == null: snd_flak = _bake_low_thock(190.0, 70.0, 0.28, 0.10)
	snd_saw = _load_wav("res://assets/sfx_saw.ogg", false)
	if snd_saw == null: snd_saw = _bake_low_thock(320.0, 130.0, 0.16, 0.14)
	snd_mine_drop = _load_wav("res://assets/sfx_mine_drop.ogg", false)
	if snd_mine_drop == null: snd_mine_drop = _bake_low_thock(150.0, 55.0, 0.22, 0.06)
	snd_hullborer = _load_wav("res://assets/sfx_hullborer.ogg", false)
	if snd_hullborer == null: snd_hullborer = _bake_chitter()
	snd_subzero = _load_wav("res://assets/sfx_subzero.ogg", false)
	if snd_subzero == null: snd_subzero = _bake_ice_crackle()
	snd_blackhole = _load_wav("res://assets/sfx_blackhole.ogg", false)
	if snd_blackhole == null: snd_blackhole = _bake_blackhole()
	# Audio pack: boss stingers + per-ship specials (tools/render_audio_pack.py).
	# Fallbacks keep every ship identifiable even if a file goes missing.
	snd_sting_boss_intro = _load_wav("res://assets/sfx_sting_boss_intro.ogg", false)
	if snd_sting_boss_intro == null: snd_sting_boss_intro = snd_boss_roar
	snd_sting_boss_death = _load_wav("res://assets/sfx_sting_boss_death.ogg", false)
	if snd_sting_boss_death == null: snd_sting_boss_death = snd_boss_down
	snd_sting_armor_break = _load_wav("res://assets/sfx_sting_armor_break.ogg", false)
	if snd_sting_armor_break == null: snd_sting_armor_break = snd_nova
	var special_files = {"standard07": "nova", "lancer": "cryobomb",
		"bastion": "cathedral", "wraith": "void", "carrier": "wingmate",
		"pyre": "solar", "scavenger_ship": "scrap", "glasswing": "scream"}
	for ship_id in special_files:
		var sp = _load_wav("res://assets/sfx_special_%s.ogg" % special_files[ship_id], false)
		snd_specials[ship_id] = sp if sp != null else snd_nova
	var ion_wav = _load_wav("res://assets/sfx_ion_loop.wav", true)
	ion_player.stream = ion_wav if ion_wav != null else _bake_ion_loop()
	# Music: rendered 8-bar loops (tools/render_music.py) — intro / groove /
	# full / motif / boss. Procedural march only if files are missing.
	var rendered: Array = []
	for name in ["intro", "groove", "full", "motif", "boss"]:
		rendered.append(_load_wav("res://assets/music_%s.wav" % name, true))
	if rendered.has(null):
		var sparse = _render_music(true)
		var full = _render_music(false)
		var cym_mix = full[0].duplicate()
		var cym_send = full[1].duplicate()
		_add_cymbal(cym_mix)
		var mot_mix = full[0].duplicate()
		var mot_send = full[1].duplicate()
		_add_motif(mot_mix, mot_send)
		var boss_mix = full[0].duplicate()
		var boss_send = full[1].duplicate()
		_add_boss_layer(boss_mix)
		var full_done = _finish_music(full[0], full[1], null)
		music_streams = [_finish_music(sparse[0], sparse[1], null)[0], _finish_music(cym_mix, cym_send, full_done[1])[0],
			full_done[0], _finish_music(mot_mix, mot_send, null)[0], _finish_music(boss_mix, boss_send, full_done[1])[0]]
		music_loop_dur = BAR_DUR * 4.0
	else:
		music_streams = rendered
		music_loop_dur = LOOP_DUR
	# Dedicated intro + title score (tools/render_intro_title.py): variant 5
	# is the one-shot cinematic intro arc, variant 6 the looping title theme
	# that continues across every menu screen. Sparse loop is the fallback.
	var intro_score = _load_wav("res://assets/music_intro_score.ogg", false)
	var title_theme = _load_wav("res://assets/music_title_theme.ogg", true)
	music_streams.append(intro_score if intro_score != null else music_streams[0])
	music_streams.append(title_theme if title_theme != null else music_streams[0])
	# Zone 2 Derelict Fleet score (tools/render_zone2_music_v4.py): variants
	# 7 sparse / 8 groove / 9 boss / 10 surge at 132 BPM Euro club tempo;
	# per-family timing (FLEET_BAR_DUR/FLEET_LOOP_DUR) keeps bar-boundary
	# crossfades phase-locked. Fallback = Zone 1 set.
	for fleet_name in ["sparse", "groove", "boss", "surge"]:
		var fleet = _load_wav("res://assets/music_fleet_%s.ogg" % fleet_name, true)
		var fallback_idx = {"sparse": 0, "groove": 1, "boss": 4, "surge": 2}[fleet_name]
		music_streams.append(fleet if fleet != null else music_streams[fallback_idx])
	# Zone 2 SFX with Zone 1 fallbacks (never silent if a file is missing).
	var z2_files = {"latch": "sfx_z2_latch", "welder": "sfx_z2_welder",
		"magnet": "sfx_z2_magnet", "mine_arm": "sfx_z2_mine_arm",
		"board": "sfx_z2_board", "sniper": "sfx_z2_sniper",
		"fuel": "sfx_z2_fuel", "baron_clank": "sfx_z2_baron_clank",
		"baron_throw": "sfx_z2_baron_throw", "hull_groan": "sfx_z2_hull_groan",
		"tug": "sfx_z2_tug"}
	var z2_fallback = {"latch": snd_dash, "welder": snd_zap, "magnet": snd_gravity,
		"mine_arm": snd_mine_beep, "board": snd_dash, "sniper": snd_rail_fire,
		"fuel": snd_nova, "baron_clank": snd_boss_roar, "baron_throw": snd_nova,
		"hull_groan": snd_boss_roar, "tug": snd_shield}
	for z2_key in z2_files:
		var z2_stream = _load_wav("res://assets/%s.ogg" % z2_files[z2_key], false)
		snd_z2[z2_key] = z2_stream if z2_stream != null else z2_fallback[z2_key]
	if music_on:
		set_music_variant(5, 0.0) # boot straight into the story score


func pick_sfx_player(players: Array, idx: int, prios: Array, seqs: Array, priority: int) -> Array:
	# Prefer a free voice. When full, steal the OLDEST voice of the lowest
	# priority — specials/boss/player-damage (3-4) always find a voice,
	# pickups (0) never evict anything. Returns [player, next_idx, slot].
	for k in players.size():
		var j = (idx + k) % players.size()
		if not players[j].playing:
			return [players[j], (j + 1) % players.size(), j]
	var worst = -1
	var worst_prio = 99
	var worst_seq = 1 << 62
	for j in players.size():
		var pj = int(prios[j]) if j < prios.size() else 0
		var sj = int(seqs[j]) if j < seqs.size() else 0
		if pj < worst_prio or (pj == worst_prio and sj < worst_seq):
			worst = j
			worst_prio = pj
			worst_seq = sj
	if worst >= 0 and priority > worst_prio:
		return [players[worst], (worst + 1) % players.size(), worst]
	if priority >= 3:
		# Important sound, everything is important: steal oldest overall.
		var oldest = 0
		var oldest_seq = 1 << 62
		for j in players.size():
			var sj2 = int(seqs[j]) if j < seqs.size() else 0
			if sj2 < oldest_seq:
				oldest_seq = sj2
				oldest = j
		return [players[oldest], (oldest + 1) % players.size(), oldest]
	return [null, idx, -1] # pool full of equals/betters: drop quietly


func play_sfx(stream, vol_db: float, pitch = 1.0, priority: int = 1) -> void:
	# priority: 0 pickup, 1 normal, 2 kill/big, 3 player-damage/boss, 4 special/sting
	if not sfx_on or stream == null or ui_players.is_empty():
		return
	sfx_frame_count += 1
	if sfx_frame_count > 14 and priority < 3:
		return # per-frame voice budget: hectic screens stay clean, not spammy
	var picked = pick_sfx_player(ui_players, ui_idx, ui_prio, ui_seq, priority)
	var p = picked[0]
	if p == null:
		return
	ui_idx = picked[1]
	ui_prio[picked[2]] = priority
	voice_seq += 1
	ui_seq[picked[2]] = voice_seq
	p.stream = stream
	p.volume_db = vol_db + sfx_vol_db
	p.pitch_scale = pitch
	p.play()


func play_sfx_at(stream, vol_db: float, pitch: float, pos: Vector2, priority: int = 1) -> void:
	# Positional: distance attenuation + stereo pan from world position.
	if not sfx_on or stream == null or sfx_players.is_empty():
		return
	if pos.distance_squared_to(player.pos) > 1440000.0:
		return # >1200px away: inaudible; checked before spending budget
	sfx_frame_count += 1
	if sfx_frame_count > 14 and priority < 3:
		return
	var picked2 = pick_sfx_player(sfx_players, sfx_idx, sfx_prio, sfx_seq, priority)
	var p = picked2[0]
	if p == null:
		return
	sfx_idx = picked2[1]
	sfx_prio[picked2[2]] = priority
	voice_seq += 1
	sfx_seq[picked2[2]] = voice_seq
	p.stream = stream
	p.volume_db = vol_db + sfx_vol_db
	p.pitch_scale = pitch
	p.global_position = pos
	p.play()


func duck_music(amount_db: float, hold: float = 0.0) -> void:
	# Sidechain duck: fast attack (instant set, smoothed in update_music
	# volume ride), optional hold, then ~0.8s release. Repeated ducks take
	# the deepest value instead of stacking — no pumping on rapid events.
	music_duck = minf(music_duck, -absf(amount_db))
	music_duck_hold = maxf(music_duck_hold, hold)


func music_loop_pos() -> float:
	if music_players.is_empty():
		return 0.0
	return music_players[music_active].get_playback_position()


func sample_music_pressure() -> float:
	# Threat 0..1 from what's actually on screen: enemy density, elites,
	# mini-boss/reactor presence, low hull. Elapsed time only floors it.
	if state not in ["playing", "boss", "warning"] or player.is_empty():
		return 0.0
	var alive = 0
	var elites = 0
	var mini = false
	for e in enemies:
		if e.get("dead", false):
			continue
		alive += 1
		if e.get("elite", false):
			elites += 1
		if e.get("mini", false) or e.get("reactor", false):
			mini = true
	var p = clampf(float(alive) / 70.0, 0.0, 0.72)
	p += minf(float(elites) * 0.07, 0.21)
	if mini:
		p += 0.34
	if player.hp > 0.0 and player.hp <= player.max_hp * 0.3:
		p += 0.14
	if run_time > 65.0:
		p = maxf(p, 0.42) # late run never falls back to sparse
	elif run_time > 16.0:
		p = maxf(p, 0.22)
	return clampf(p, 0.0, 1.0)


func desired_music_variant() -> int:
	# Dynamic intensity (audio pack): variant follows smoothed threat,
	# switched at bar boundaries with the existing crossfade. Hysteresis
	# bands keep it from flapping when density hovers at a threshold.
	if state in ["warning", "boss"]:
		return 9 if selected_stage == 1 else 4
	if state == "intro":
		return 5 # dedicated story score, one-shot arc over the 8 beats
	if state in ["title", "options", "stages", "ships", "meta", "records", "dead", "win"]:
		return 6 # title theme, continuous across menus, returns after a run
	if state == "upgrade":
		return music_variant if music_variant in [0, 1, 2, 3, 4, 7, 8, 9, 10] else 1 # hold through drafts
	var i = music_intensity
	if selected_stage == 1:
		# Derelict Fleet set: 7 sparse -> 8 groove -> 10 surge.
		if i >= 0.55:
			return 10
		if i >= 0.16:
			return 8
		return 7
	if music_variant == 3 and i > 0.52:
		return 3 # motif holds while pressure stays high
	if i >= 0.62:
		var section = int(music_bar / 16) % 2
		return 3 if section == 1 else 2
	if i >= 0.30:
		return 2 if music_variant == 2 and i > 0.24 else 1
	if i >= 0.14:
		return 1
	return 0


func music_rank(v: int) -> int:
	# Intensity rank per variant for transition sizing/direction.
	match v:
		0, 7: return 0 # sparse
		1, 8: return 1 # groove
		2, 10: return 2 # full / surge
		3: return 3 # motif
		4, 9: return 4 # boss
		_: return -1 # intro/title


func set_music_variant(v: int, offset: float) -> void:
	if not music_on or music_players.is_empty() or music_streams.is_empty():
		return
	v = clampi(v, 0, music_streams.size() - 1)
	var old_variant = music_variant
	var old = music_active
	var nxt = old
	if music_variant >= 0 and music_players[old].playing and v != music_variant:
		nxt = 1 - old
	# Offset domain differs per stream family: gameplay loops wrap on the
	# 124 BPM loop, the title theme on its 84 BPM loop, the intro score is
	# a one-shot joined at the elapsed beat time.
	var start_pos = fmod(offset, FLEET_LOOP_DUR if v >= 7 else music_loop_dur)
	if v == 6:
		start_pos = fmod(offset, 22.857143)
	elif v == 5:
		start_pos = clampf(offset, 0.0, 31.0)
	var p = music_players[nxt]
	p.stream = music_streams[v]
	p.volume_db = music_vol_db if nxt == old else -40.0
	p.play(start_pos)
	music_variant = v
	music_active = nxt
	music_player = p
	music_last_pos = start_pos
	music_pending = -1
	music_riser_done = false
	if nxt != old:
		# Smooth transitions (Dec 24): equal-power crossfade sized to the
		# jump — one bar for a step up, two bars for a big jump or any
		# step down, long cinematic fades for menu handoffs. Switches are
		# queued to bar boundaries in update_music, phase preserved.
		var bar_dur = FLEET_BAR_DUR if v >= 7 or old_variant >= 7 else BAR_DUR
		var ro = music_rank(old_variant)
		var rn = music_rank(v)
		music_fade_up = rn >= ro
		if old_variant == 5 and v == 6:
			music_fade_dur = 2.4 # intro -> title cinematic
		elif rn < 0:
			music_fade_dur = 2.8 # gameplay -> title (death/win/menu)
		elif ro < 0:
			music_fade_dur = 1.8 # title -> gameplay launch
		elif rn > ro:
			music_fade_dur = bar_dur * (2.0 if rn - ro >= 2 else 1.0)
		elif rn < ro:
			music_fade_dur = bar_dur * 2.0 # settle down gently
		else:
			music_fade_dur = bar_dur
		music_fade = music_fade_dur


func update_music(delta: float) -> void:
	if music_players.is_empty():
		return
	# listener rides the camera center so positional SFX pan/attenuate right
	if audio_listener != null:
		audio_listener.global_position = cam + Vector2(W, H) * 0.5
	# threat sampling 4x/sec; intensity chases it (fast up, slower down so
	# brief lulls don't drop the arrangement, surges hit within a bar)
	music_pressure_t -= delta
	if music_pressure_t <= 0.0:
		music_pressure_t = 0.25
		music_pressure = sample_music_pressure()
	var chase = 1.6 if music_pressure > music_intensity else 0.35
	music_intensity = lerpf(music_intensity, music_pressure,
		minf(1.0, delta * chase))
	# sidechain duck: hold, then release over ~0.8s; pause ducks deeper
	if music_duck_hold > 0.0:
		music_duck_hold -= delta
	else:
		music_duck = minf(0.0, music_duck + delta * 5.0)
	var target_db = music_vol_db + music_duck + (-7.0 if paused else 0.0)
	# Smooth volume automation: fast attack (duck/pause), slow release.
	var vrate = 26.0 if target_db < music_base_db else 3.5
	music_base_db = lerpf(music_base_db, target_db, minf(1.0, delta * vrate))
	var base_db = music_base_db
	if music_fade > 0.0:
		music_fade -= delta
		var prog = clampf(1.0 - music_fade / music_fade_dur, 0.0, 1.0)
		var other = music_players[1 - music_active]
		other.volume_db = base_db + linear_to_db(maxf(cos(prog * PI * 0.5), 0.001))
		music_players[music_active].volume_db = base_db + linear_to_db(maxf(sin(prog * PI * 0.5), 0.001))
		if music_fade <= 0.0:
			other.stop()
			music_players[music_active].volume_db = base_db
	else:
		music_players[music_active].volume_db = base_db
	if not music_on:
		return
	# Menu screens own the title theme: entering any of them (intro finish
	# or skip, summary -> title) crossfades to it once, then it continues
	# uninterrupted between menus — no restarts, no bar-boundary switching.
	if state in ["title", "options", "stages", "ships", "meta", "records"] and music_variant != 6:
		set_music_variant(6, 0.0)
		return
	if music_variant in [5, 6]:
		# intro/title: no bar logic, but ease the transition filter open.
		if music_filter != null and music_bus >= 0 and music_cutoff < 18000.0:
			music_cutoff = lerpf(music_cutoff, 18000.0, minf(1.0, delta * 4.0))
			music_filter.cutoff_hz = music_cutoff
			AudioServer.set_bus_effect_enabled(music_bus, 0, music_cutoff < 17000.0)
		return
	var p = music_players[music_active]
	if not p.playing:
		return
	var pos = p.get_playback_position()
	if pos < music_last_pos - 1.0:
		music_loops += 1
	music_last_pos = pos
	var loop_dur = FLEET_LOOP_DUR if music_variant >= 7 else music_loop_dur
	var bar_dur = FLEET_BAR_DUR if music_variant >= 7 else BAR_DUR
	var total = float(music_loops) * loop_dur + pos
	var bar = int(total / bar_dur)
	var to_bar = bar_dur - fmod(total, bar_dur) # seconds to next downbeat
	# Queue the desired variant; it executes on the bar boundary so the
	# arrangement steps up/down on the beat, never mid-bar. Re-evaluated
	# every frame: if pressure falls back before the bar, queue cancels.
	var want_now = desired_music_variant()
	if want_now != music_variant:
		if music_pending != want_now:
			music_pending = want_now
			music_riser_done = false
	elif music_pending >= 0 and state not in ["warning", "boss"]:
		music_pending = -1
	# Pre-bar riser + filter close in the last beat before an up-switch:
	# the sweep telegraphs the step-up, then opens across the crossfade.
	var cutoff_target = 18000.0
	if music_pending >= 0 and music_rank(music_pending) > music_rank(music_variant):
		var beat_dur = bar_dur * 0.25
		if to_bar < beat_dur:
			var k = 1.0 - to_bar / beat_dur
			cutoff_target = lerpf(14000.0, 900.0, k * k)
			if not music_riser_done and music_rank(music_pending) >= 2:
				music_riser_done = true
				if snd_rail_charge != null:
					play_sfx(snd_rail_charge, -15.0, 0.92, 2)
	elif music_fade > 0.0:
		var prog2 = clampf(1.0 - music_fade / maxf(music_fade_dur, 0.01), 0.0, 1.0)
		if music_fade_up:
			cutoff_target = lerpf(900.0, 18000.0, prog2 * prog2)
		else:
			cutoff_target = lerpf(18000.0, 6500.0, sin(prog2 * PI))
	if music_filter != null and music_bus >= 0:
		var crate = 14.0 if cutoff_target < music_cutoff else 5.0
		music_cutoff = lerpf(music_cutoff, cutoff_target, minf(1.0, delta * crate))
		music_filter.cutoff_hz = music_cutoff
		AudioServer.set_bus_effect_enabled(music_bus, 0, music_cutoff < 17000.0)
	if bar != music_bar:
		music_bar = bar
		var want = desired_music_variant()
		if music_pending >= 0 and state in ["warning", "boss"]:
			want = music_pending
		if want != music_variant:
			# No surge-entry stinger (Dec 25, 2026: no spawn audio alerts);
			# the music variant change itself carries the shift.
			# Dead/win return to the title theme from its downbeat; gameplay
			# variants keep phase with the running loop.
			set_music_variant(want, 0.0 if want in [5, 6] else fmod(total, loop_dur))


# --- synthesis primitives (phase-integrated; never sin(TAU*f(t)*t)) ---
func _mix_buf(seconds: float) -> PackedFloat32Array:
	var b = PackedFloat32Array()
	b.resize(int(seconds * RATE))
	return b


# kind: 0 sine, 1 square, 2 saw, 3 triangle. HTML tone(): 12ms attack,
# exp decay to 0.0001, LP 900 saw / 3200 other, exp pitch slide.
func add_voice(mix: PackedFloat32Array, send, start: float, dur: float, f0: float, f1: float, kind: int, vol: float, lp_fc: float, wrap: int) -> void:
	var n = int(dur * RATE)
	var si = int(start * RATE)
	var a = 1.0 - exp(-TAU * lp_fc / RATE)
	var slide = pow(f1 / f0, 1.0 / maxf(1.0, float(n))) if f1 != f0 else 1.0
	var decay = pow(0.0001 / vol, 1.0 / maxf(1.0, (dur - 0.012) * RATE))
	var ph = 0.0
	var f = f0
	var lp = 0.0
	var env = 0.0
	var atk = int(0.012 * RATE)
	for i in n:
		if i < atk:
			env = vol * float(i) / float(atk)
		elif i == atk:
			env = vol
		else:
			env *= decay
		ph += f / RATE
		f *= slide
		var p = ph - floor(ph)
		var w = 0.0
		if kind == 2:
			w = 2.0 * p - 1.0
		elif kind == 0:
			w = sin(TAU * p)
		elif kind == 1:
			w = 1.0 if p < 0.5 else -1.0
		else:
			w = 1.0 - 2.0 * absf(2.0 * p - 1.0)
		lp += a * (w - lp)
		var idx = si + i
		if wrap > 0 and idx >= wrap:
			idx -= wrap
		elif idx >= mix.size():
			break
		var v = lp * env
		mix[idx] += v
		if send != null:
			send[idx] += v


func add_noise_hp(mix: PackedFloat32Array, start: float, dur: float, vol: float, hp_fc: float, wrap: int) -> void:
	var n = int((dur + 0.05) * RATE)
	var si = int(start * RATE)
	var a = exp(-TAU * hp_fc / RATE)
	var y = 0.0
	var xprev = 0.0
	for i in n:
		var x = randf() * 2.0 - 1.0
		y = a * (y + x - xprev)
		xprev = x
		var fade = 1.0
		var remain = n - i
		if remain < 132:
			fade = float(remain) / 132.0
		var idx = si + i
		if wrap > 0 and idx >= wrap:
			idx -= wrap
		elif idx >= mix.size():
			break
		mix[idx] += y * vol * fade


# choir: detuned saw pair -> bandpass 950 Q1.1, vibrato 5.2Hz +-0.6%,
# attack 50ms, hold to 55%, exp release. Peak 0.055 per voice.
func add_choir(mix: PackedFloat32Array, send, start: float, dur: float, freq: float, pair: bool, wrap: int) -> void:
	var n = int(dur * RATE)
	var si = int(start * RATE)
	var w0 = TAU * 950.0 / RATE
	var alpha = sin(w0) / (2.0 * 1.1)
	var cw = cos(w0)
	var b0 = alpha / (1.0 + alpha)
	var b2 = -alpha / (1.0 + alpha)
	var a1 = -2.0 * cw / (1.0 + alpha)
	var a2 = (1.0 - alpha) / (1.0 + alpha)
	var x1 = 0.0
	var x2 = 0.0
	var y1 = 0.0
	var y2 = 0.0
	var ph1 = randf()
	var ph2 = randf()
	var hold_end = int(dur * 0.55 * RATE)
	var decay = pow(0.0001 / 0.055, 1.0 / maxf(1.0, float(n - hold_end)))
	var env = 0.0
	var atk_n = int(0.05 * RATE)
	var vib_ph = 0.0
	for i in n:
		if i < atk_n:
			env = 0.055 * float(i) / float(atk_n)
		elif i <= hold_end:
			env = 0.055
		else:
			env *= decay
		vib_ph += 5.2 / RATE
		var vib = 1.0 + 0.006 * sin(TAU * vib_ph)
		ph1 += freq * vib / RATE
		var p1 = ph1 - floor(ph1)
		var x = 2.0 * p1 - 1.0
		if pair:
			ph2 += freq * 1.003 * vib / RATE
			var p2 = ph2 - floor(ph2)
			x += 2.0 * p2 - 1.0
		var y = b0 * x + b2 * x2 - a1 * y1 - a2 * y2
		x2 = x1
		x1 = x
		y2 = y1
		y1 = y
		var idx = si + i
		if wrap > 0 and idx >= wrap:
			idx -= wrap
		elif idx >= mix.size():
			break
		var v = y * env * 2.2
		mix[idx] += v
		if send != null:
			send[idx] += v


func _wav_mono(samples: PackedFloat32Array, loop: bool, soft: bool) -> AudioStreamWAV:
	var data = PackedByteArray()
	data.resize(samples.size() * 2)
	for i in samples.size():
		var x = samples[i]
		if soft:
			x = x / (1.0 + absf(x)) * 1.35
		data.encode_s16(i * 2, int(clampf(x, -1.0, 1.0) * 32767.0))
	var wav = AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = RATE
	wav.stereo = false
	wav.data = data
	if loop:
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		wav.loop_end = samples.size()
	return wav


# --- SFX bakes (HTML raw gains; played at -1.4 dB = 0.85 bus) ---
func _boom_samples(big: bool) -> PackedFloat32Array:
	var dur = 0.95 if big else 0.60
	var v = 1.0 if big else 0.75
	var mix = _mix_buf(dur + 0.05)
	var rate_r = randf_range(0.72, 0.86)
	# layer A + B: swept-lowpass noise (bright crack -> muffled thud)
	var layers = [[0.0, dur, 900.0 if big else 1100.0, 90.0, 0.85 * v],
		[0.07, 0.70 if big else 0.45, 600.0, 70.0, 0.5 * v]]
	for layer in layers:
		var start = layer[0]
		var ldur = layer[1]
		var fc = layer[2]
		var fc1 = layer[3]
		var peak = layer[4]
		var n = int(ldur * RATE)
		var si = int(start * RATE)
		var noise = PackedFloat32Array()
		noise.resize(n + 2)
		for i in noise.size():
			noise[i] = randf() * 2.0 - 1.0
		var fc_step = pow(fc1 / fc, 1.0 / maxf(1.0, float(n)))
		var decay = pow(0.0001 / peak, 1.0 / maxf(1.0, (ldur - 0.012) * RATE))
		var lp = 0.0
		var env = 0.0
		var atk = int(0.012 * RATE)
		for i in n:
			if i < atk:
				env = peak * float(i) / float(atk)
			elif i == atk:
				env = peak
			else:
				env *= decay
			var pos = float(i) * rate_r
			var i0 = int(pos)
			var frac = pos - float(i0)
			var x = noise[i0] * (1.0 - frac) + noise[i0 + 1] * frac
			var a = minf(1.0, TAU * fc / RATE * 0.92)
			fc *= fc_step
			lp += a * (x - lp)
			var idx = si + i
			if idx < mix.size():
				mix[idx] += lp * env * 1.9
	add_voice(mix, null, 0.0, 0.80 if big else 0.50, 110.0 if big else 140.0, 30.0, 0, 0.4 * v, 3200.0, 0)
	add_voice(mix, null, 0.05, 0.55, 72.0, 34.0, 3, 0.22 * v, 3200.0, 0)
	return mix


func _bake_low_thock(f0: float, f1: float, dur: float, noise_vol: float) -> AudioStreamWAV:
	# Generic low crunch/thock fallback for roster-rework SFX. No bell partials.
	var mix = _mix_buf(dur + 0.05)
	add_voice(mix, null, 0.0, dur, f0, f1, 0, 0.20, 900.0, 0)
	add_voice(mix, null, 0.0, dur * 0.7, f0 * 0.5, f1 * 0.7, 3, 0.14, 700.0, 0)
	add_noise_hp(mix, 0.0, dur * 0.5, noise_vol, 300.0, 0)
	return _wav_mono(mix, false, true)


func _bake_chitter() -> AudioStreamWAV:
	# Hullborer chitter/chew: rapid dry clicks + tiny crunch, no bells.
	var mix = _mix_buf(0.34)
	for k in 7:
		var t0 = float(k) * 0.042
		add_voice(mix, null, t0, 0.035, 2400.0 - float(k) * 160.0, 900.0, 1, 0.05, 5000.0, 0)
		add_noise_hp(mix, t0, 0.025, 0.045, 1600.0, 0)
	add_voice(mix, null, 0.0, 0.22, 420.0, 180.0, 3, 0.06, 900.0, 0)
	return _wav_mono(mix, false, true)


func _bake_ice_crackle() -> AudioStreamWAV:
	# Sub-Zero ice crackle: brittle high clicks + cold descending body.
	var mix = _mix_buf(0.38)
	for k in 9:
		var t0 = float(k) * 0.032 + randf_range(0.0, 0.012)
		add_voice(mix, null, t0, 0.045, randf_range(2600.0, 4200.0), 1100.0, 1, 0.035, 6500.0, 0)
		add_noise_hp(mix, t0, 0.035, 0.05, 2400.0, 0)
	add_voice(mix, null, 0.0, 0.3, 880.0, 330.0, 3, 0.055, 2600.0, 0)
	return _wav_mono(mix, false, true)


func _bake_blackhole() -> AudioStreamWAV:
	# Deep sub drop: pitch falls into the floor, reversed-feel swell.
	var mix = _mix_buf(1.1)
	add_voice(mix, null, 0.0, 1.0, 220.0, 28.0, 0, 0.24, 700.0, 0)
	add_voice(mix, null, 0.0, 0.8, 440.0, 55.0, 3, 0.08, 900.0, 0)
	add_noise_hp(mix, 0.0, 0.5, 0.05, 400.0, 0)
	return _wav_mono(mix, false, true)


func _bake_ping(f: float) -> AudioStreamWAV:
	# Soft low tick/thock fallback (matches rendered sfx_ping*.ogg): short,
	# dark, no bell partials, no long tail.
	var mix = _mix_buf(0.12)
	add_voice(mix, null, 0.0, 0.09, f, f * 0.72, 0, 0.020, 1800.0, 0)
	add_voice(mix, null, 0.0, 0.05, f * 0.5, f * 0.38, 0, 0.014, 900.0, 0)
	return _wav_mono(mix, false, false)


func _bake_shoot() -> AudioStreamWAV:
	var mix = _mix_buf(0.15)
	add_voice(mix, null, 0.0, 0.13, 1250.0, 350.0, 2, 0.030, 900.0, 0)
	add_voice(mix, null, 0.0, 0.10, 1875.0, 788.0, 1, 0.016, 3200.0, 0)
	return _wav_mono(mix, false, false)


func _bake_enemy_hit() -> AudioStreamWAV:
	var mix = _mix_buf(0.09)
	add_voice(mix, null, 0.0, 0.07, 750.0, 450.0, 1, 0.026, 3200.0, 0)
	add_voice(mix, null, 0.0, 0.05, 2070.0, 2070.0, 0, 0.020, 3200.0, 0)
	return _wav_mono(mix, false, false)


func _bake_crit() -> AudioStreamWAV:
	# Low crunch/thock (was a high bell arpeggio that rang at high crit rates)
	var mix = _mix_buf(0.18)
	add_voice(mix, null, 0.0, 0.11, 540.0, 170.0, 0, 0.16, 1600.0, 0)
	add_voice(mix, null, 0.0, 0.14, 210.0, 72.0, 0, 0.18, 900.0, 0)
	add_noise_hp(mix, 0.0, 0.05, 0.05, 350.0, 0)
	return _wav_mono(mix, false, false)


func _bake_player_hit() -> AudioStreamWAV:
	var mix = _mix_buf(0.42)
	add_voice(mix, null, 0.0, 0.32, 196.0, 65.0, 2, 0.17, 900.0, 0)
	add_voice(mix, null, 0.02, 0.30, 147.0, 55.0, 1, 0.10, 3200.0, 0)
	add_noise_hp(mix, 0.0, 0.24, 0.16, 420.0, 0)
	add_voice(mix, null, 0.05, 0.12, 880.0, 880.0, 1, 0.05, 3200.0, 0)
	add_voice(mix, null, 0.20, 0.12, 880.0, 880.0, 1, 0.05, 3200.0, 0)
	return _wav_mono(mix, false, true)


func _bake_shield() -> AudioStreamWAV:
	var mix = _mix_buf(0.52)
	for f in [659.25, 987.77, 1318.5]:
		add_voice(mix, null, 0.0, 0.45, f, f, 0, 0.055, 6000.0, 0)
	add_voice(mix, null, 0.04, 0.40, 1318.5, 1975.5, 3, 0.05, 6000.0, 0)
	return _wav_mono(mix, false, false)


func _bake_dash() -> AudioStreamWAV:
	var mix = _mix_buf(0.34)
	add_noise_hp(mix, 0.0, 0.26, 0.11, 900.0, 0)
	add_voice(mix, null, 0.0, 0.24, 240.0, 1240.0, 0, 0.06, 3200.0, 0)
	add_voice(mix, null, 0.03, 0.20, 480.0, 1860.0, 3, 0.035, 3200.0, 0)
	return _wav_mono(mix, false, false)


func _bake_warn() -> AudioStreamWAV:
	var mix = _mix_buf(1.32)
	for c in 3:
		add_voice(mix, null, float(c) * 0.42, 0.30, 740.0, 740.0, 1, 0.085, 3200.0, 0)
		add_voice(mix, null, float(c) * 0.42 + 0.21, 0.18, 554.0, 554.0, 1, 0.07, 3200.0, 0)
	return _wav_mono(mix, false, false)


func _bake_upgrade(evo: bool) -> AudioStreamWAV:
	var mix = _mix_buf(1.1 if evo else 0.78)
	if evo:
		add_voice(mix, null, 0.0, 0.9, 65.4, 130.8, 0, 0.10, 900.0, 0)
		for f in [261.63, 329.63, 392.0, 523.25]:
			add_voice(mix, null, 0.05, 0.85, f, f, 2, 0.028, 900.0, 0)
	var notes = [523.25, 659.25, 783.99, 1046.5]
	for i in 4:
		add_voice(mix, null, float(i) * 0.08, 0.42, notes[i], notes[i], 2, 0.05, 900.0, 0)
		add_voice(mix, null, float(i) * 0.08, 0.42, notes[i] * 1.5, notes[i] * 1.5, 3, 0.04, 3200.0, 0)
	return _wav_mono(mix, false, false)


func _bake_boss_down() -> AudioStreamWAV:
	var boom = _boom_samples(true)
	var mix = _mix_buf(1.6)
	for i in mini(boom.size(), mix.size()):
		mix[i] = boom[i]
	var chords = [[392.0, 493.88, 587.33], [523.25, 659.25, 783.99], [659.25, 783.99, 987.77], [783.99, 987.77, 1174.7]]
	for c in 4:
		for f in chords[c]:
			add_voice(mix, null, 0.35 + float(c) * 0.17, 0.62, f, f, 2, 0.045, 900.0, 0)
	return _wav_mono(mix, false, true)


func _bake_zap() -> AudioStreamWAV:
	var mix = _mix_buf(0.12)
	add_noise_hp(mix, 0.0, 0.05, 0.05, 3000.0, 0)
	add_voice(mix, null, 0.0, 0.09, 1800.0, 600.0, 1, 0.035, 3200.0, 0)
	return _wav_mono(mix, false, false)


func _bake_launch() -> AudioStreamWAV:
	var mix = _mix_buf(0.38)
	add_noise_hp(mix, 0.0, 0.28, 0.06, 600.0, 0)
	add_voice(mix, null, 0.0, 0.32, 300.0, 900.0, 0, 0.05, 3200.0, 0)
	return _wav_mono(mix, false, false)


func _bake_gravity() -> AudioStreamWAV:
	var mix = _mix_buf(0.9)
	add_voice(mix, null, 0.0, 0.85, 160.0, 40.0, 0, 0.13, 900.0, 0)
	add_voice(mix, null, 0.0, 0.7, 320.0, 80.0, 3, 0.04, 900.0, 0)
	return _wav_mono(mix, false, true)


func _bake_ricochet() -> AudioStreamWAV:
	var mix = _mix_buf(0.07)
	add_voice(mix, null, 0.0, 0.05, 2400.0, 2400.0, 0, 0.03, 9000.0, 0)
	return _wav_mono(mix, false, false)


func _bake_nova() -> AudioStreamWAV:
	var small = _boom_samples(false)
	var mix = _mix_buf(0.5)
	for i in mini(small.size(), mix.size()):
		mix[i] = small[i] * 0.45
	return _wav_mono(mix, false, true)


func _bake_streak() -> AudioStreamWAV:
	# Low rising thocks G3-B3-D4 (was a high chime arpeggio)
	var mix = _mix_buf(0.45)
	var notes = [196.0, 246.94, 293.66]
	for i in 3:
		add_voice(mix, null, float(i) * 0.085, 0.16, notes[i] * 1.6, notes[i], 0, 0.14, 1400.0, 0)
		add_voice(mix, null, float(i) * 0.085, 0.18, notes[i] * 0.5, notes[i] * 0.42, 0, 0.10, 700.0, 0)
	return _wav_mono(mix, false, false)


func _bake_rail_charge() -> AudioStreamWAV:
	var mix = _mix_buf(0.95)
	add_voice(mix, null, 0.0, 0.9, 180.0, 1900.0, 2, 0.055, 3200.0, 0)
	add_voice(mix, null, 0.0, 0.9, 90.0, 950.0, 0, 0.07, 900.0, 0)
	add_voice(mix, null, 0.55, 0.35, 1400.0, 2600.0, 3, 0.04, 9000.0, 0)
	add_noise_hp(mix, 0.35, 0.5, 0.03, 2400.0, 0)
	return _wav_mono(mix, false, false)


func _bake_rail_fire() -> AudioStreamWAV:
	var boom = _boom_samples(true)
	var mix = _mix_buf(0.85)
	for i in mini(boom.size(), mix.size()):
		mix[i] = boom[i] * 0.9
	add_voice(mix, null, 0.0, 0.5, 1500.0, 120.0, 2, 0.09, 3200.0, 0)
	add_voice(mix, null, 0.0, 0.65, 110.0, 38.0, 0, 0.16, 900.0, 0)
	add_noise_hp(mix, 0.0, 0.22, 0.14, 1200.0, 0)
	return _wav_mono(mix, false, true)


func _bake_ion_loop() -> AudioStreamWAV:
	var mix = _mix_buf(1.0)
	var n = mix.size()
	var lp = 0.0
	var a = 1.0 - exp(-TAU * 900.0 / RATE)
	var hp_y = 0.0
	var hp_x = 0.0
	var ha = exp(-TAU * 3000.0 / RATE)
	var noise = PackedFloat32Array()
	noise.resize(n)
	for i in n:
		noise[i] = randf() * 2.0 - 1.0
	for i in 2205:
		var f = float(i) / 2205.0
		noise[n - 2205 + i] = noise[n - 2205 + i] * (1.0 - f) + noise[i] * f
	for i in n:
		var ph = fmod(float(i) * 110.0 / RATE, 1.0)
		var ph2 = fmod(float(i) * 220.0 / RATE, 1.0)
		var saw = (2.0 * ph - 1.0) * 0.6 + (2.0 * ph2 - 1.0) * 0.3
		lp += a * (saw - lp)
		hp_y = ha * (hp_y + noise[i] - hp_x)
		hp_x = noise[i]
		mix[i] = lp * 0.16 + hp_y * 0.035 + sin(TAU * 55.0 * float(i) / RATE) * 0.05
	return _wav_mono(mix, true, true)


# --- music render (4-bar loops, voice-scheduled, tails wrap) ---
func _render_music(sparse: bool) -> Array:
	var total = int(BAR_DUR * 4.0 * RATE)
	var mix = PackedFloat32Array()
	mix.resize(total)
	var send = PackedFloat32Array()
	send.resize(total)
	var step = BAR_DUR / 8.0
	var ost = [0, 0, 2, 0, 0, 3, 2, 1]
	for bar in 4:
		var chord = CHORDS[bar]
		var root = BASS[bar] * 4.0
		var bar_t = float(bar) * BAR_DUR
		for s8 in 8:
			var t = bar_t + float(s8) * step
			# timpani dives + ticks
			if s8 == 0:
				add_voice(mix, null, t, 0.85, 73.4, 36.7, 0, 0.62, 900.0, total)
				add_noise_hp(mix, t, 0.05, 0.06, 900.0, total)
			if s8 == 4:
				add_voice(mix, null, t, 0.70, 65.4, 32.7, 0, 0.50, 900.0, total)
				add_noise_hp(mix, t, 0.04, 0.05, 900.0, total)
			if not sparse and (s8 == 3 or s8 == 6):
				add_voice(mix, null, t, 0.40, 58.3, 29.1, 0, 0.34, 900.0, total)
			if not sparse and (s8 == 2 or s8 == 6):
				add_noise_hp(mix, t, 0.13, 0.13, 1800.0, total)
				add_noise_hp(mix, t + 0.02, 0.08, 0.07, 3200.0, total)
			# 16th saw ostinato
			var of = chord[ost[s8]] * 2.0
			add_voice(mix, null, t, 0.16, of, of, 2, 0.030 if sparse else 0.045, 900.0, total)
			add_voice(mix, null, t + step * 0.5, 0.14, of, of, 2, 0.024 if sparse else 0.036, 900.0, total)
			# cello root/fifth + sub every 8th
			if s8 % 2 == 0:
				add_voice(mix, null, t, 0.42, root, root, 2, 0.16, 900.0, total)
			if s8 == 6:
				add_voice(mix, null, t, 0.36, root * 1.5, root * 1.5, 2, 0.13, 900.0, total)
			add_voice(mix, null, t, 0.50, root * 0.5, root * 0.5, 0, 0.26, 900.0, total)
			# brass stabs + tremolo (full only)
			if not sparse and (s8 == 0 or s8 == 5):
				for fq in chord:
					add_voice(mix, null, t, 0.50, fq * 2.0, fq * 2.0, 2, 0.045, 900.0, total)
					add_voice(mix, null, t, 0.50, fq * 2.006, fq * 2.006, 1, 0.02, 3200.0, total)
			if not sparse and s8 % 2 == 1:
				add_voice(mix, null, t, 0.24, chord[3] * 4.0, chord[3] * 4.02, 0, 0.016, 6000.0, total)
		# choir pad whole bar
		for fq in chord:
			if sparse:
				add_choir(mix, send, bar_t, step * 7.6, fq * 0.5, false, total)
			else:
				add_choir(mix, send, bar_t, step * 7.6, fq, true, total)
	if sparse:
		_add_motif(mix, send)
	return [mix, send]


func _add_motif(mix: PackedFloat32Array, send: PackedFloat32Array) -> void:
	var total = mix.size()
	var step = BAR_DUR / 8.0
	var motif = [-1, 3, -1, 2, -1, 1, 2, -1]
	for bar in 4:
		var chord = CHORDS[bar]
		for s8 in 8:
			if motif[s8] >= 0:
				var f = chord[motif[s8]] * 2.0
				var t = float(bar) * BAR_DUR + float(s8) * step
				add_voice(mix, send, t, 1.3, f, f, 3, 0.075, 3200.0, total)
				add_voice(mix, send, t, 0.7, f * 2.0, f * 2.0, 0, 0.028, 6000.0, total)


func _add_cymbal(mix: PackedFloat32Array) -> void:
	var total = mix.size()
	var step = BAR_DUR / 8.0
	for bar in 4:
		add_noise_hp(mix, float(bar) * BAR_DUR + 7.0 * step, 0.70, 0.045, 6800.0, total)


func _add_boss_layer(mix: PackedFloat32Array) -> void:
	var total = mix.size()
	var step = BAR_DUR / 8.0
	var ost = [0, 0, 2, 0, 0, 3, 2, 1]
	for bar in 4:
		var chord = CHORDS[bar]
		for s8 in 8:
			var t = float(bar) * BAR_DUR + float(s8) * step
			if s8 % 2 == 0:
				add_voice(mix, null, t, 0.50, 49.0, 26.0, 0, 0.42, 900.0, total)
			var of = chord[ost[s8]] * 2.0 * 1.059
			add_voice(mix, null, t + step * 0.5, 0.14, of, of, 2, 0.024, 900.0, total)
			if s8 == 4:
				for fq in chord:
					add_voice(mix, null, t, 0.65, fq * 2.0 * 1.414, fq * 2.0 * 1.414, 2, 0.04, 900.0, total)


func _finish_music(mix: PackedFloat32Array, send: PackedFloat32Array, wet_in) -> Array:
	var total = mix.size()
	# dotted-8th feedback delay at 124 BPM (0.36290s, fb 0.32, wet 0.18), pre-rolled
	var wet = wet_in
	if wet == null:
		wet = PackedFloat32Array()
		wet.resize(total)
		var dlen = int(0.36290 * RATE)
		var buf = PackedFloat32Array()
		buf.resize(dlen)
		var pos = 0
		for i in total * 2:
			var idx = i % total
			var delayed = buf[pos]
			buf[pos] = send[idx] + delayed * 0.32
			pos += 1
			if pos >= dlen:
				pos = 0
			if i >= total:
				wet[idx] = delayed * 0.18
	for i in total:
		mix[i] += wet[i]
	# stereo width: right channel Haas-delayed + slightly darker via averaging
	var data = PackedByteArray()
	data.resize(total * 4)
	for i in total:
		var l = mix[i] * 0.8
		var j1 = i - 23
		if j1 < 0: j1 += total
		var j2 = i - 61
		if j2 < 0: j2 += total
		var r = (mix[j1] * 0.72 + mix[j2] * 0.20) * 0.8
		l = l / (1.0 + absf(l)) * 1.3
		r = r / (1.0 + absf(r)) * 1.3
		data.encode_s16(i * 4, int(clampf(l, -1.0, 1.0) * 32767.0))
		data.encode_s16(i * 4 + 2, int(clampf(r, -1.0, 1.0) * 32767.0))
	var wav = AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = RATE
	wav.stereo = true
	wav.data = data
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_begin = 0
	wav.loop_end = total
	return [wav, wet]
# ---------------------------------------------------------------- drawing
# Inked anime-cel art: 2.6px near-black outlines, vertex-color gradients,
# layered glow in main pass + true additive FX layer (child Node2D).
const INK = Color(0.04, 0.04, 0.09)
const INK_HERO = Color(0.06, 0.07, 0.12)
const INK_BOSS = Color(0.05, 0.02, 0.09)
const CYAN = Color(0.22, 0.91, 1.0)
const ICE = Color(0.68, 0.97, 1.0)
const MAGENTA = Color(1.0, 0.18, 0.58)
const PINK = Color(1.0, 0.36, 0.88)
const GOLD = Color(1.0, 0.82, 0.4)
const BRASS = Color(0.79, 0.59, 0.0)
const ORANGE = Color(1.0, 0.47, 0.28)
const AMBER = Color(1.0, 0.7, 0.28)
const RED = Color(1.0, 0.22, 0.38)
const HULL_RED = Color(0.85, 0.12, 0.21)
const GREEN = Color(0.22, 1.0, 0.6)
const PURPLE = Color(0.78, 0.57, 1.0)
const DEEP_PURPLE = Color(0.49, 0.23, 0.93)


func fit_text_size(s: String, size: int, width: float) -> int:
	# draw_string clips overflow instead of wrapping — shrink to fit so
	# story/title/card words are never cut off at the edge.
	if width <= 0.0 or s.length() * float(size) * 0.42 <= width:
		return size
	var w = font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	if w <= width:
		return size
	return maxi(8, int(floor(float(size) * width / w)))


func text(s: String, pos: Vector2, size: int, color: Color, align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_CENTER, width: float = W) -> void:
	draw_string(font, pos, s, align, width, fit_text_size(s, size, width), color)


func text_ci(ci, s: String, pos: Vector2, size: int, color: Color, align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_CENTER, width: float = W) -> void:
	ci.draw_string(font, pos, s, align, width, fit_text_size(s, size, width), color)


func text_ink(s: String, pos: Vector2, size: int, color: Color, outline: int = 6, align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_CENTER, width: float = W) -> void:
	var fs = fit_text_size(s, size, width)
	draw_string_outline(font, pos, s, align, width, fs, outline, Color(INK, color.a))
	draw_string(font, pos, s, align, width, fs, color)


func tinted(c: Color, tint: Color) -> Color:
	return Color(c.r * tint.r, c.g * tint.g, c.b * tint.b, c.a * tint.a)


func outline_pts(ci, pts: PackedVector2Array, col: Color, w: float) -> void:
	if pts.size() < 2:
		return
	var loop = pts.duplicate()
	loop.append(pts[0])
	ci.draw_polyline(loop, col, w, true)


func ink_poly(ci, pts: PackedVector2Array, fill: Color, w: float = 2.6, ink: Color = INK) -> void:
	ci.draw_colored_polygon(pts, fill)
	if w > 0.0:
		outline_pts(ci, pts, Color(ink, fill.a), w)


func grad_poly(ci, pts: PackedVector2Array, top: Color, bot: Color, ymin: float, ymax: float, w: float = 2.6, ink: Color = INK) -> void:
	var cols = PackedColorArray()
	for p in pts:
		cols.append(top.lerp(bot, clampf((p.y - ymin) / maxf(0.001, ymax - ymin), 0.0, 1.0)))
	ci.draw_polygon(pts, cols)
	if w > 0.0:
		outline_pts(ci, pts, Color(ink, top.a), w)


func ellipse_pts(c: Vector2, rx: float, ry: float, rot: float = 0.0, n: int = 28) -> PackedVector2Array:
	var pts = PackedVector2Array()
	for i in n:
		var a = TAU * float(i) / float(n)
		pts.append(c + Vector2(cos(a) * rx, sin(a) * ry).rotated(rot))
	return pts


func star_pts(c: Vector2, r_out: float, r_in: float, points: int, rot: float = -PI / 2) -> PackedVector2Array:
	var pts = PackedVector2Array()
	for i in points * 2:
		var a = rot + PI * float(i) / float(points)
		pts.append(c + Vector2.from_angle(a) * (r_out if i % 2 == 0 else r_in))
	return pts


func rounded_pts(r: Rect2, rad: float) -> PackedVector2Array:
	var pts = PackedVector2Array()
	var corners = [r.position + Vector2(rad, rad), r.position + Vector2(r.size.x - rad, rad),
		r.position + Vector2(r.size.x - rad, r.size.y - rad), r.position + Vector2(rad, r.size.y - rad)]
	var starts = [PI, -PI / 2, 0.0, PI / 2]
	for c in 4:
		for i in 5:
			var a = starts[c] + (PI / 2) * float(i) / 4.0
			pts.append(corners[c] + Vector2.from_angle(a) * rad)
	return pts


func glow_disc(ci, c: Vector2, r: float, col: Color, alpha: float) -> void:
	# GPU pass: one textured quad (+ white-hot core quad) instead of
	# 3-4 tessellated circles. Called 100+ times/frame in dense fights.
	var gtex = fx_tex.get("glow", null)
	if gtex != null:
		ci.draw_texture_rect(gtex, Rect2(c - Vector2(r, r), Vector2(r * 2.0, r * 2.0)),
			false, Color(col.r, col.g, col.b, alpha))
		if quality < 2:
			var cr = r * 0.3
			ci.draw_texture_rect(gtex, Rect2(c - Vector2(cr, cr), Vector2(cr * 2.0, cr * 2.0)),
				false, Color(1, 1, 1, alpha * 0.85))
		return
	if quality == 2:
		ci.draw_circle(c, r * 0.62, Color(col, alpha * 0.4))
		ci.draw_circle(c, r * 0.2, Color(1, 1, 1, alpha * 0.85))
		return
	ci.draw_circle(c, r, Color(col, alpha * 0.14))
	ci.draw_circle(c, r * 0.62, Color(col, alpha * 0.34))
	if quality == 0:
		ci.draw_circle(c, r * 0.34, Color(col, alpha * 0.72))
	ci.draw_circle(c, r * 0.15, Color(1, 1, 1, alpha * 0.9))


func glow_polyline(ci, pts: PackedVector2Array, col: Color, w: float, alpha: float) -> void:
	if quality < 2:
		ci.draw_polyline(pts, Color(col, alpha * 0.18), w * 2.8, true)
	if quality == 0:
		ci.draw_polyline(pts, Color(col, alpha * 0.45), w * 1.7, true)
	ci.draw_polyline(pts, Color(col, alpha), w, true)
	ci.draw_polyline(pts, Color(1, 1, 1, alpha * 0.95), w * 0.42, true)


# X-Buster charged orb: bright HDR core, energy shell(s), rotating bands,
# spiral wisps, crackling arcs. LV3+ = double shell; unstable (LV4) =
# orange, pulsing/jittering, lightning arcing off the shell.
func draw_plasma_orb(ci, center: Vector2, radius: float, angle: float, level: int, unstable: bool, god: bool, sun: int = 0) -> void:
	if sun > 0:
		draw_sun_orb(ci, center, radius, angle, sun)
		return
	if not unstable and not god and sprites.has("weapon_orbital"):
		# Base Nova Blaster = painted orange sun orb with orbital
		# drone satellites, matching its icon (was a cyan plasma ball).
		glow_disc(ci, center, radius * 2.6, Color(1.6, 0.8, 0.25), 0.85)
		weapon_sprite(ci, "weapon_orbital", center, time * 1.8, radius * 3.6)
		ci.draw_circle(center, radius * 0.22, Color(2.2, 2.0, 1.8, 0.95))
		return
	var shell = rail_shell_color(unstable, god)
	var deep = Color(1.0, 0.42, 0.1) if unstable else (Color(1.0, 0.62, 0.16) if god else Color(0.16, 0.5, 1.0))
	var r = radius
	if unstable:
		r *= 1.0 + 0.09 * sin(time * 52.0) + randf_range(-0.05, 0.05)
		center += Vector2(randf_range(-2.4, 2.4), randf_range(-2.4, 2.4))
	elif level >= 3:
		r *= 1.0 + 0.035 * sin(time * 17.0)
	# outer bloom halo (HDR shell color so LV3+ actually blooms)
	glow_disc(ci, center, r * 2.5, Color(shell.r * 1.5, shell.g * 1.5, shell.b * 1.5), 0.95 if level >= 3 else 0.75)
	# shells: outer translucent, main shell, inner shell (double shell LV3+)
	ci.draw_circle(center, r, Color(deep, 0.5))
	ci.draw_circle(center, r * 0.86, Color(shell.r * 1.35, shell.g * 1.35, shell.b * 1.35, 0.72))
	if level >= 3:
		ci.draw_arc(center, r * 0.97, 0, TAU, 44, Color(shell.r * 1.7, shell.g * 1.7, shell.b * 1.7, 0.85), 3.4, true)
		ci.draw_circle(center, r * 0.64, Color(deep, 0.55))
	ci.draw_circle(center, r * 0.52, Color(shell.r * 1.6, shell.g * 1.6, shell.b * 1.6, 0.9))
	# rotating energy bands (squashed ellipses spinning opposite ways)
	var bands = 3 if level >= 3 else 2
	for band in bands:
		var pts = PackedVector2Array()
		var spin = time * (5.5 if band % 2 == 0 else -4.2) + float(band) * 1.05
		var br = r * (0.94 - float(band) * 0.17)
		for i in 29:
			var a = TAU * float(i) / 28.0
			pts.append(center + Vector2(cos(a) * br, sin(a) * br * 0.42).rotated(angle + spin))
		ci.draw_polyline(pts, Color(shell.r * 1.8, shell.g * 1.8, shell.b * 1.8, 0.75), 2.6, true)
	# spiral wisps wrapping the orb
	var arms = 3 if level >= 3 else 2
	for arm in arms:
		var wpts = PackedVector2Array()
		for i in 13:
			var t = float(i) / 12.0
			var a2 = float(arm) * TAU / float(arms) + t * 2.6 - time * 9.0
			var wr = r * (1.18 - t * 0.42)
			wpts.append(center + Vector2(cos(a2) * wr, sin(a2) * wr * 0.8).rotated(angle))
		glow_polyline(ci, wpts, shell, 3.0 if level >= 3 else 2.2, 0.8)
	# crackling arcs: core -> shell -> outside (unstable throws them further)
	var crackle = [5, 3, 2][quality] + (3 if unstable else 0) + (1 if level >= 3 else 0)
	for k in crackle:
		var a3 = randf() * TAU
		var reach = r * (randf_range(1.3, 1.75) if unstable else randf_range(1.05, 1.35))
		var cpts = PackedVector2Array()
		for i in 5:
			var t2 = float(i) / 4.0
			var cp = center + Vector2.from_angle(a3 + randf_range(-0.22, 0.22)) * lerpf(r * 0.3, reach, t2)
			if i > 0 and i < 4:
				cp += Vector2(randf_range(-r, r), randf_range(-r, r)) * 0.16
			cpts.append(cp)
		glow_polyline(ci, cpts, Color(1.0, 0.78, 0.4) if unstable else shell, 2.4 if unstable else 1.8, 0.95)
	# white-hot core (HDR > 1 so bloom picks it up hard)
	ci.draw_circle(center, r * 0.4, Color(1.9, 1.9, 1.9, 0.95))
	ci.draw_circle(center, r * 0.24, Color(2.6, 2.6, 2.6, 1.0))

# Ascended sun orb (Homing Sun / Cluster Sun / SOLAR ECLIPSE): an actual
# miniature star, not a translucent plasma ball. Opaque granulated surface,
# corona flare tongues, prominence loops arcing off the limb, god-ray
# streaks, HDR core well past the 1.0 bloom threshold. SOLAR (tier 2) is
# bigger in every layer and should dominate the screen. Deterministic
# per-index hashing keeps flares/granulation coherent frame to frame;
# counts scale with the auto quality tier.
func draw_sun_orb(ci, center: Vector2, radius: float, angle: float, tier: int) -> void:
	var solar = tier >= 2
	var r = radius * (1.0 + 0.028 * sin(time * 13.0) + 0.016 * sin(time * 29.0))
	# screen-space glow wash (HDR gold, additive layer)
	ci.draw_circle(center, r * (4.4 if solar else 3.7), Color(1.7, 0.68, 0.18, 0.05))
	ci.draw_circle(center, r * (3.3 if solar else 2.9), Color(1.9, 0.82, 0.24, 0.08))
	ci.draw_circle(center, r * 2.35, Color(2.2, 1.05, 0.32, 0.12))
	glow_disc(ci, center, r * 2.6, Color(2.0, 1.0, 0.3), 0.95)
	# god-ray streaks, slowly rotating, length flickers per ray
	var rays = [16, 12, 8][quality] if solar else [12, 9, 6][quality]
	for i in rays:
		var h = fposmod(sin(float(i) * 12.9898 + 4.7) * 43758.5453, 1.0)
		var ra = angle + time * 0.32 + TAU * float(i) / float(rays)
		var flick = 0.74 + 0.26 * sin(time * 3.1 + float(i) * 2.39)
		var ray_len = r * (2.65 if solar else 2.15) * flick * (0.82 + h * 0.4)
		var wdt = 0.055 + h * 0.03
		ci.draw_colored_polygon(PackedVector2Array([
			center + Vector2.from_angle(ra - wdt) * r * 0.7,
			center + Vector2.from_angle(ra) * ray_len,
			center + Vector2.from_angle(ra + wdt) * r * 0.7]),
			Color(2.3, 1.3, 0.4, 0.17 if solar else 0.14))
		ci.draw_colored_polygon(PackedVector2Array([
			center + Vector2.from_angle(ra - wdt * 0.45) * r * 0.7,
			center + Vector2.from_angle(ra) * ray_len * 0.68,
			center + Vector2.from_angle(ra + wdt * 0.45) * r * 0.7]),
			Color(2.8, 1.9, 0.7, 0.22))
	# prominence loops: plasma arcing off the limb and falling back
	var loops = [10, 8, 5][quality] if solar else [8, 6, 4][quality]
	for i in loops:
		var h = fposmod(sin(float(i) * 78.233 + 1.3) * 12543.21, 1.0)
		var base_a = float(i) * 2.399 + time * 0.22
		var span = 0.36 + h * 0.3
		var height = r * (0.4 + h * 0.42) * (1.25 if solar else 1.0)
		height *= 0.82 + 0.18 * sin(time * 4.3 + float(i) * 1.71)
		var pts = PackedVector2Array()
		for k in 13:
			var t = float(k) / 12.0
			var pa = base_a + span * (t - 0.5)
			var pr = r * 0.9 + sin(t * PI) * height
			pts.append(center + Vector2.from_angle(pa) * pr)
		glow_polyline(ci, pts, Color(1.0, 0.52, 0.12), clampf(r * 0.1, 3.0, 8.0), 0.85)
		glow_polyline(ci, pts, Color(1.0, 0.8, 0.32), clampf(r * 0.045, 1.6, 3.6), 0.9)
	# corona flare tongues licking off the shell
	var flares = [18, 13, 8][quality] if solar else [14, 10, 7][quality]
	for i in flares:
		var h = fposmod(sin(float(i) * 39.425 + 8.1) * 24634.63, 1.0)
		var fa = float(i) * 2.399 + time * 0.55
		var flick2 = 0.7 + 0.3 * sin(time * 9.0 + float(i) * 3.17)
		var tip_r = r * (1.22 + h * 0.38) * flick2 * (1.14 if solar else 1.0)
		var fw = 0.1 + h * 0.09
		ci.draw_colored_polygon(PackedVector2Array([
			center + Vector2.from_angle(fa - fw) * r * 0.86,
			center + Vector2.from_angle(fa + sin(time * 7.0 + float(i)) * 0.06) * tip_r,
			center + Vector2.from_angle(fa + fw) * r * 0.86]),
			Color(2.1, 0.85, 0.2, 0.5))
	# opaque stellar surface: deep orange limb to white-hot center
	ci.draw_circle(center, r, Color(1.45, 0.34, 0.06, 0.97))
	ci.draw_circle(center, r * 0.94, Color(1.95, 0.56, 0.1, 0.98))
	ci.draw_circle(center, r * 0.84, Color(2.35, 0.94, 0.22, 0.99))
	ci.draw_circle(center, r * 0.68, Color(2.7, 1.45, 0.38, 1.0))
	# granulation: convection cells shimmering across the surface
	var cells = [34, 24, 14][quality] if solar else [26, 18, 10][quality]
	for i in cells:
		var h = fposmod(sin(float(i) * 17.17 + 2.9) * 31337.7, 1.0)
		var ga = float(i) * 2.399 + time * 0.14
		var gd = r * 0.76 * sqrt(float(i + 1) / float(cells))
		var gpos = center + Vector2.from_angle(ga) * gd
		var gsz = r * (0.055 + h * 0.075) * (0.85 + 0.3 * sin(time * 6.0 + float(i) * 2.7))
		var gcol = Color(3.0, 1.9, 0.55, 0.4) if i % 3 == 0 else Color(2.5, 1.15, 0.28, 0.36)
		ci.draw_circle(gpos, gsz, gcol)
	# darker sunspot patches for surface contrast
	for i in 5:
		var h = fposmod(sin(float(i) * 51.7 + 6.2) * 9876.5, 1.0)
		var sa = float(i) * 2.399 + time * 0.1 + 0.8
		var spos = center + Vector2.from_angle(sa) * r * (0.3 + h * 0.42)
		ci.draw_circle(spos, r * (0.09 + h * 0.08), Color(0.85, 0.3, 0.05, 0.32))
	# limb brightening arcs
	for k in 6:
		var a0 = time * 0.8 + TAU * float(k) / 6.0
		ci.draw_arc(center, r * 0.985, a0, a0 + 0.62, 18, Color(3.0, 1.8, 0.6, 0.85),
			clampf(r * 0.05, 2.0, 4.5), true)
	# HDR core: far past bloom threshold, this is the light source
	ci.draw_circle(center, r * 0.48, Color(3.1, 2.15, 0.95, 1.0))
	ci.draw_circle(center, r * 0.32, Color(3.7, 3.0, 2.1, 1.0))
	ci.draw_circle(center, r * 0.18, Color(4.2, 4.0, 3.6, 1.0))
	# heat shimmer ring just off the limb
	for k in 4:
		var a0 = -time * 1.7 + TAU * float(k) / 4.0
		ci.draw_arc(center, r * 1.14, a0, a0 + 0.9, 22, Color(2.4, 1.25, 0.4, 0.4), 2.4, true)


# HTML ship-local coords (+x nose) -> world. sx = nose-axis scale, sy = span scale.
func hp_pt(p: Vector2, pos: Vector2, ang: float, sx: float, sy: float) -> Vector2:
	return pos + Vector2(p.y * sy, -p.x * sx).rotated(ang + PI / 2)


func hp_pts(pts: Array, pos: Vector2, ang: float, sx: float, sy: float) -> PackedVector2Array:
	var out = PackedVector2Array()
	for p in pts:
		out.append(hp_pt(p, pos, ang, sx, sy))
	return out


func hp_poly(pts: Array, pos: Vector2, ang: float, sx: float, sy: float, fill: Color, w: float = 2.6, ink: Color = INK) -> void:
	ink_poly(self, hp_pts(pts, pos, ang, sx, sy), fill, w, ink)


func hp_grad(pts: Array, pos: Vector2, ang: float, sx: float, sy: float, top: Color, bot: Color, ymin: float, ymax: float, w: float = 2.6, ink: Color = INK) -> void:
	var world = hp_pts(pts, pos, ang, sx, sy)
	var cols = PackedColorArray()
	for p in pts:
		cols.append(top.lerp(bot, clampf((p.y - ymin) / maxf(0.001, ymax - ymin), 0.0, 1.0)))
	draw_polygon(world, cols)
	if w > 0.0:
		outline_pts(self, world, Color(ink, top.a), w)


func hp_rect(x: float, y: float, wdt: float, hgt: float, pos: Vector2, ang: float, sx: float, sy: float, fill: Color, w: float = 1.8, ink: Color = INK) -> void:
	hp_poly([Vector2(x, y), Vector2(x + wdt, y), Vector2(x + wdt, y + hgt), Vector2(x, y + hgt)], pos, ang, sx, sy, fill, w, ink)


func hp_line(a: Vector2, b: Vector2, pos: Vector2, ang: float, sx: float, sy: float, col: Color, w: float = 1.0) -> void:
	draw_line(hp_pt(a, pos, ang, sx, sy), hp_pt(b, pos, ang, sx, sy), col, w, true)


func hp_rivets(a: Vector2, b: Vector2, n: int, pos: Vector2, ang: float, sx: float, sy: float, col: Color = Color(0.04, 0.04, 0.09, 0.55), r: float = 0.9) -> void:
	for i in n:
		var t = 0.0 if n == 1 else float(i) / float(n - 1)
		draw_circle(hp_pt(a.lerp(b, t), pos, ang, sx, sy), r * maxf(sx, sy), col)


func hp_hatch(origin: Vector2, wdt: float, hgt: float, pos: Vector2, ang: float, sx: float, sy: float) -> void:
	var i = 0.0
	while i < wdt:
		hp_line(origin + Vector2(i, 0), origin + Vector2(i + hgt, hgt), pos, ang, sx, sy, Color(0.04, 0.04, 0.09, 0.4), 1.0)
		i += 4.0


func hp_ellipse(c: Vector2, rx: float, ry: float, rot: float, pos: Vector2, ang: float, sx: float, sy: float, fill: Color, w: float = 1.8, ink: Color = INK) -> void:
	var pts = PackedVector2Array()
	for i in 24:
		var a = TAU * float(i) / 24.0
		var local = c + Vector2(cos(a) * rx, sin(a) * ry).rotated(rot)
		pts.append(hp_pt(local, pos, ang, sx, sy))
	ink_poly(self, pts, fill, w, ink)


func draw_exhaust(pos: Vector2, ang: float, sx: float, sy: float, base: Vector2, length: float, half_h: float, col: Color, tint: Color = Color.WHITE) -> void:
	var pl = length + randf() * 12.0
	var outer = [base + Vector2(0, -half_h), base + Vector2(-pl, 0), base + Vector2(0, half_h)]
	var world = hp_pts(outer, pos, ang, sx, sy)
	var cols = PackedColorArray([Color(col, 0.75 * tint.a), Color(col, 0.0), Color(col, 0.75 * tint.a)])
	draw_polygon(world, cols)
	var inner = [base + Vector2(0, -half_h * 0.5), base + Vector2(-pl * 0.62, 0), base + Vector2(0, half_h * 0.5)]
	var world2 = hp_pts(inner, pos, ang, sx, sy)
	var cols2 = PackedColorArray([Color(1, 1, 1, 0.92 * tint.a), Color(1, 1, 1, 0.0), Color(1, 1, 1, 0.92 * tint.a)])
	draw_polygon(world2, cols2)


func draw_antenna(pos: Vector2, ang: float, sx: float, sy: float, a: Vector2, b: Vector2, variant: int) -> void:
	hp_line(a, b, pos, ang, sx, sy, Color(0.78, 0.8, 0.85), 1.8)
	var on = int(time * 1000.0 / 380.0 + variant) % 2 == 0
	var tip = hp_pt(b, pos, ang, sx, sy)
	if on:
		glow_disc(self, tip, 7.0, RED, 0.55)
	draw_circle(tip, 2.1, RED if on else Color(0.34, 0.07, 0.3))


func ship_poly(pts: Array, pos: Vector2, angle: float, scale_f: float) -> PackedVector2Array:
	var out = PackedVector2Array()
	for p in pts:
		out.append(pos + (p * scale_f).rotated(angle + PI / 2))
	return out


func _draw() -> void:
	# Draft/pause: combat FX neither update nor draw (readability).
	var fx_live = state != "upgrade" and not paused
	draw_set_transform(shake_offset, 0.0, Vector2.ONE)
	draw_background()
	draw_set_transform(wbase(), 0.0, wzoomv())
	draw_corridor()
	for rb in arena_rubble:
		if arena_open > 0.02 and on_screen(rb.pos, 220.0):
			var rt = float(rb.tint)
			draw_sprite(str(rb.spr), rb.pos, float(rb.rot), float(rb.len), Color(rt, rt, rt, arena_open), shake_offset - cam)
	for p in pickups:
		if on_screen(p.pos, 70.0):
			draw_pickup(p)
	for a in (afterimages if fx_live else []):
		draw_hero(a.pos, a.angle, Color(1, 1, 1, clampf(a.life * 1.6, 0.0, 0.55)), 0.8)
	for e in enemies:
		if not on_screen(e.pos, 90.0):
			continue # cull off-screen draws (density perf)
		draw_enemy(e)
		if e.get("mini", false):
			# frontal armor arc: gold = armored side, flank for full damage
			var mface = float(e.get("face", 0.0))
			var mcol = Color(1.0, 0.82, 0.4, 0.9) if int(e.get("phase", 1)) == 1 else Color(1.0, 0.55, 0.25, 0.75)
			draw_arc(e.pos, e.r + 11.0, mface - 1.13, mface + 1.13, 30, mcol, 5.0, true)
			draw_arc(e.pos, e.r + 11.0, mface - 1.13, mface + 1.13, 30, Color(1, 1, 1, 0.5), 1.6, true)
		if e.get("elite", false):
			draw_arc(e.pos, e.r + 7.0, time * 2.2, time * 2.2 + TAU * 0.8, 28, Color(1.0, 0.82, 0.4, 0.9), 2.4, true)
		if not e.get("entered", true) or float(e.get("grace", 0.0)) > 0.0:
			# warp-in shimmer while spawn-protected
			draw_arc(e.pos, e.r + 12.0, -time * 3.0, -time * 3.0 + TAU * 0.65, 24, Color(0.49, 0.98, 1.0, 0.55), 2.0, true)
	for g in (death_ghosts if fx_live else []):
		if on_screen(g.pos, 100.0):
			var ga = clampf(g.life / g.max, 0.0, 1.0)
			var void_ghost: bool = g.get("void", false)
			var ghost_scale = (0.12 + 0.88 * ga) if void_ghost else (1.0 + (1.0 - ga) * 0.35)
			var ghost_tint = Color(0.72, 0.5, 1.25, ga * 0.9) if void_ghost else Color(2.2, 2.0, 1.8, ga * 0.75)
			if g.type in Z2_TYPES and not g.reactor and sprites.has("z2_" + g.type):
				# painted death ghost, same as Zone 1 (art SOP Dec 24)
				draw_sprite("z2_" + g.type, g.pos, g.angle,
					enemy_sprite_len(g.type, g.r, false) * ghost_scale,
					ghost_tint, shake_offset - cam)
			else:
				var gname = "miniboss" if g.reactor else g.type
				var glen = enemy_sprite_len(g.type, g.r, g.reactor) * ghost_scale
				draw_sprite(gname, g.pos, g.angle, glen,
					ghost_tint, shake_offset - cam)
	if not boss.is_empty() and state in ["boss", "warning", "upgrade"]:
		draw_fragment_seep()
		draw_boss()
		draw_boss_parts()
		draw_boss_defenses()
		draw_weak_point()
	if state not in ["dead", "title", "options", "intro", "stages", "ships", "meta", "records"]:
		var blink: bool = player.invuln > 0.0 and int(time * 14.0) % 2 == 0
		if not blink:
			draw_hero(player.pos, player.angle, Color.WHITE, 0.8)
		for i in player.drones:
			draw_drone(drone_pos(i))
		if player.shield > 0:
			draw_shield_hex()
	if state in ["playing", "boss", "warning"]:
		draw_weapon_bodies()
	for b in ebullets:
		if on_screen(b.pos, 50.0):
			draw_ebullet(b)
	# smoke puffs (clustered shaded lobes) + debris plates (bent, faceted)
	for p in (particles if fx_live else []):
		if p.get("kind", "spark") == "smoke" and on_screen(p.pos, 60.0):
			var sa = clampf(p.life / p.max, 0.0, 1.0)
			var scol = Color(p.color.r, p.color.g, p.color.b)
			var stex = fx_tex.get("smoke", null)
			if stex != null:
				var sr = p.r * 1.55
				draw_texture_rect(stex, Rect2(p.pos - Vector2(sr, sr), Vector2(sr * 2.0, sr * 2.0)),
					false, Color(scol.r, scol.g, scol.b, sa * 0.8))
			else:
				draw_circle(p.pos, p.r, Color(scol, sa * 0.55))
	for d in (debris if fx_live else []):
		if not on_screen(d.pos, 40.0):
			continue
		var da2 = clampf(d.life / d.max, 0.0, 1.0)
		var dcol = Color(d.color.r, d.color.g, d.color.b, da2)
		# painted debris plate (Dec 26 flat audit; was flat polygon)
		if not draw_sprite("boss_debris", d.pos, d.rot - PI / 2.0,
				d.size * 4.6, Color(dcol.lightened(0.25), da2), shake_offset - cam):
			var dpts = PackedVector2Array()
			for k in 5:
				var a = d.rot + TAU * float(k) / 5.0
				dpts.append(d.pos + Vector2.from_angle(a) * d.size * (0.72 + 0.4 * float(k % 2)))
			ink_poly(self, dpts, dcol, 1.6 if quality < 2 else 0.0)
	for cs in (casings if fx_live else []):
		if not on_screen(cs.pos, 30.0):
			continue
		var ca = clampf(cs.life / cs.max, 0.0, 1.0)
		var cdir = Vector2.from_angle(cs.rot)
		var cperp = cdir.orthogonal()
		var cpts = PackedVector2Array([cs.pos + cdir * 5.0 + cperp * 1.8, cs.pos + cdir * 5.0 - cperp * 1.8,
			cs.pos - cdir * 5.0 - cperp * 1.8, cs.pos - cdir * 5.0 + cperp * 1.8])
		draw_colored_polygon(cpts, Color(0.82, 0.58, 0.2, ca))
		draw_colored_polygon(PackedVector2Array([cs.pos + cdir * 5.0 + cperp * 1.8, cs.pos + cdir * 5.0,
			cs.pos - cdir * 5.0, cs.pos - cdir * 5.0 + cperp * 1.8]), Color(1.0, 0.82, 0.42, ca))
		draw_line(cs.pos + cdir * 3.4 + cperp * 1.8, cs.pos + cdir * 3.4 - cperp * 1.8, Color(0.45, 0.3, 0.1, ca), 1.6, true)
	if fx_live and (additive == null or not additive.has_signal("draw")):
		draw_fx_layer(self)
	for f in (floaters if fx_live else []):
		var pop = 1.0 + 0.45 * clampf((f.life - (f.max - 0.12)) / 0.12, 0.0, 1.0)
		var sz = int(f.get("size", 17) * pop)
		text_ink(f.text, f.pos + Vector2(-70, 0), sz, Color(f.color, clampf(f.life * 2.0, 0.0, 1.0)), 4, HORIZONTAL_ALIGNMENT_CENTER, 140.0)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if hurt_flash > 0.0 and fx_live:
		draw_hurt_flash()
	if state in ["playing", "boss", "warning"] and not player.is_empty() and player.hp > 0.0 and player.hp / player.max_hp <= 0.25:
		draw_low_hull_vignette()
	if dmg_dir_t > 0.0 and state in ["playing", "boss", "warning"]:
		draw_damage_direction()
	match state:
		"intro": draw_intro()
		"title": draw_title()
		"options": draw_options()
		"stages": draw_stages()
		"ships": draw_ships()
		"meta": draw_meta()
		"records": draw_records()
		"upgrade": draw_upgrade()
		"warning":
			draw_hud()
			draw_warning()
		"dead": draw_end(false)
		"win": draw_end(true)
		_: draw_hud()
	if banner_t > 0.0 and state in ["playing", "boss"]:
		text_ink(banner_text, Vector2(0, 126), 34, Color(GOLD, clampf(banner_t, 0.0, 1.0)), 7)
	if sector_t > 0.0 and state == "playing":
		draw_sector_card()
	draw_vignette()
	if reticle_on and state in ["playing", "boss", "warning"] and not paused and not player.is_empty() and player.hp > 0.0:
		draw_ship_reticle()
	if paused:
		draw_pause()
	if perf_show:
		text("FPS %d  %.1fms  Q%d  enemies %d  bullets %d  particles %d" % [
			Engine.get_frames_per_second(), perf_ema_ms, quality,
			enemies.size(), bullets.size(), particles.size()],
			Vector2(14, H - 58), 15, Color(0.55, 1.0, 0.75),
			HORIZONTAL_ALIGNMENT_LEFT, 560.0)


# Ship reticles (Christopher Dec 25, 2026): each ship's aiming
# reticle is unique, designed from the ship/faction style. Screen
# space, exact aim point: mouse position, or pad aim direction at
# a fixed lead from the ship. Dark underlay + bright core + white
# center dot so the aim point reads on any background.
func reticle_aim_point() -> Vector2:
	if pad_active:
		var sp = w2s(player.pos)
		return sp + Vector2.from_angle(player.angle) * 150.0 * view_zoom
	return get_global_mouse_position()


func _ret_line(a: Vector2, b: Vector2, col: Color, w: float) -> void:
	draw_line(a, b, Color(0.01, 0.02, 0.05, 0.85), w + 2.6, true)
	draw_line(a, b, col, w, true)


func _ret_arc(c: Vector2, r: float, a0: float, a1: float, col: Color, w: float) -> void:
	draw_arc(c, r, a0, a1, 40, Color(0.01, 0.02, 0.05, 0.85), w + 2.6, true)
	draw_arc(c, r, a0, a1, 40, col, w, true)


func _ret_dot(c: Vector2, r: float, col: Color) -> void:
	draw_circle(c, r + 1.6, Color(0.01, 0.02, 0.05, 0.9))
	draw_circle(c, r, col)


func draw_ship_reticle() -> void:
	var c = reticle_aim_point()
	c.x = clampf(c.x, 16.0, W - 16.0)
	c.y = clampf(c.y, 16.0, H - 16.0)
	var id = str(player.get("ship_id", selected_ship))
	var col = ship_faction_color(id)
	var pulse = 1.0 + 0.06 * sin(time * 5.0)
	var r = 15.0 * pulse
	match id:
		"lancer": # Iron Concord: anvil chevrons, long lance ticks
			for sgn in [-1.0, 1.0]:
				_ret_line(c + Vector2(-13, 7 * sgn), c + Vector2(0, 13 * sgn), col, 2.6)
				_ret_line(c + Vector2(13, 7 * sgn), c + Vector2(0, 13 * sgn), col, 2.6)
			_ret_line(c + Vector2(-22, 0), c + Vector2(-8, 0), col, 2.2)
			_ret_line(c + Vector2(8, 0), c + Vector2(22, 0), col, 2.2)
			_ret_line(c + Vector2(0, -22), c + Vector2(0, -8), Color.WHITE, 2.2)
		"bastion": # Dawnbound: rising sun arc over horizon, rays
			_ret_arc(c + Vector2(0, 3), r, PI, TAU, col, 2.8)
			for i in 5:
				var a = PI + PI * float(i) / 4.0
				var d = Vector2.from_angle(a)
				_ret_line(c + Vector2(0, 3) + d * (r + 3.0), c + Vector2(0, 3) + d * (r + 8.0), col, 2.2)
			_ret_line(c + Vector2(-19, 6), c + Vector2(-6, 6), col, 2.6)
			_ret_line(c + Vector2(6, 6), c + Vector2(19, 6), col, 2.6)
		"wraith": # Listener: almond eye, violet pupil ring
			var pts = PackedVector2Array()
			for i in 25:
				var t = TAU * float(i) / 24.0
				pts.append(c + Vector2(cos(t) * 19.0, sin(t) * 10.5))
			draw_polyline(pts, Color(0.01, 0.02, 0.05, 0.85), 5.2, true)
			draw_polyline(pts, col, 2.6, true)
			_ret_arc(c, 6.5, time * 1.4, time * 1.4 + TAU * 0.8, col, 2.2)
		"carrier": # Wakeborn: ark crescent + orbiting wing dots
			_ret_arc(c, r, -PI * 0.42, PI * 0.62, col, 3.0)
			_ret_arc(c + Vector2(6, 0), r * 0.72, -PI * 0.4, PI * 0.6, Color(col, 0.65), 2.0)
			for i in 3:
				var a = time * 1.8 + TAU * float(i) / 3.0
				_ret_dot(c + Vector2.from_angle(a) * (r + 6.0), 2.4, col)
		"pyre": # Helion Pyre: solar flame teardrops around core
			var fcol = Color(1.0, 0.52, 0.22)
			for i in 6:
				var a = TAU * float(i) / 6.0 + time * 0.7
				var d = Vector2.from_angle(a)
				var tip = c + d * (r + 7.0 + 2.0 * sin(time * 7.0 + float(i) * 2.1))
				var base = c + d * (r - 4.0)
				var perp = d.orthogonal() * 4.2
				var tri = PackedVector2Array([base + perp, tip, base - perp])
				draw_colored_polygon(tri, Color(0.01, 0.02, 0.05, 0.85))
				draw_colored_polygon(PackedVector2Array([base + perp * 0.7, tip - d * 2.0, base - perp * 0.7]), fcol)
			_ret_arc(c, r - 5.0, 0, TAU, Color(1.0, 0.78, 0.3), 2.0)
		"scavenger_ship": # Cartel Jackal: vintage ballistic scope (Christopher Dec 26, 2026)
			var brass = Color(0.86, 0.62, 0.27)
			var amber = Color(1.0, 0.78, 0.38)
			var worn = Color(0.58, 0.4, 0.18, 0.9)
			# worn double scope ring, fixed size like old glass (no pulse)
			_ret_arc(c, 20.0, 0, TAU, brass, 2.4)
			_ret_arc(c, 16.5, 0, TAU, worn, 1.2)
			# duplex crosshair: thick outer posts, thin inner lines, center gap
			for sgn in [-1.0, 1.0]:
				_ret_line(c + Vector2(20 * sgn, 0), c + Vector2(11 * sgn, 0), brass, 3.4)
				_ret_line(c + Vector2(11 * sgn, 0), c + Vector2(4.5 * sgn, 0), amber, 1.5)
				_ret_line(c + Vector2(0, 20 * sgn), c + Vector2(0, 11 * sgn), brass, 3.4)
				_ret_line(c + Vector2(0, 11 * sgn), c + Vector2(0, 4.5 * sgn), amber, 1.5)
			# mil/range hash marks: lower post ladder + side ticks
			for i in 3:
				var yy = 7.0 + float(i) * 4.5
				var hw = 3.6 - float(i) * 0.7
				_ret_line(c + Vector2(-hw, yy), c + Vector2(hw, yy), amber, 1.4)
			for sgn in [-1.0, 1.0]:
				for i in 2:
					var xx = (7.5 + float(i) * 4.5) * sgn
					_ret_line(c + Vector2(xx, -2.2), c + Vector2(xx, 2.2), worn, 1.3)
			# tiny worn screw heads on the ring at diagonals
			for i in 4:
				var a = PI * 0.25 + PI * 0.5 * float(i)
				_ret_dot(c + Vector2.from_angle(a) * 20.0, 1.7, worn)
		"glasswing": # Machines: crystal wing facets, ice shards
			for sgn in [-1.0, 1.0]:
				var wing = PackedVector2Array([c + Vector2(6 * sgn, -3), c + Vector2(20 * sgn, -13),
					c + Vector2(16 * sgn, 1), c + Vector2(21 * sgn, 10), c + Vector2(7 * sgn, 5)])
				draw_polyline(wing, Color(0.01, 0.02, 0.05, 0.85), 5.0, true)
				draw_polyline(wing, col, 2.4, true)
				_ret_line(c + Vector2(8 * sgn, -1), c + Vector2(17 * sgn, -8), Color(col, 0.6), 1.6)
			_ret_line(c + Vector2(0, -15), c + Vector2(0, -7), col, 2.2)
			_ret_line(c + Vector2(0, 7), c + Vector2(0, 15), col, 2.2)
		_: # Ember Runner / Planetfall: fragment diamond in ring
			_ret_arc(c, r, time * 0.6, time * 0.6 + TAU * 0.82, col, 2.4)
			var dia = PackedVector2Array([c + Vector2(0, -10), c + Vector2(6, 0),
				c + Vector2(0, 10), c + Vector2(-6, 0), c + Vector2(0, -10)])
			draw_polyline(dia, Color(0.01, 0.02, 0.05, 0.85), 5.0, true)
			draw_polyline(dia, col, 2.4, true)
	# exact aim point, always
	_ret_dot(c, 2.2, Color.WHITE)


func draw_background() -> void:
	if sprites.has("nebula"):
		# Painted nebula matte, slow parallax against camera (two depths:
		# far layer barely moves, wisps/stars below move faster).
		var tex = sprites["nebula"]
		var ts = tex.get_size()
		var cover = maxf((W + 160.0) / ts.x, (H + 160.0) / ts.y)
		var dw = ts.x * cover
		var dh = ts.y * cover
		var off = Vector2(-fmod(cam.x * 0.06 + 400.0, 80.0) - 40.0,
			-fmod(cam.y * 0.045 + 400.0, 80.0) - 40.0)
		# No sun in this system: Zone 1 base is cold starlight; warm light
		# only comes from fixtures, the Stoneheart fragment, Vespera canopy.
		var neb_tint = Color(0.45, 0.8, 0.78) if selected_stage == 1 else Color(0.55, 0.72, 0.98)
		draw_texture_rect(tex, Rect2(off + shake_offset, Vector2(dw, dh)), false, neb_tint)
		if quality < 2:
			# second, nearer nebula layer (GPU quad) for background depth
			var off2 = Vector2(-fmod(cam.x * 0.16 + 800.0, 160.0) - 80.0,
				-fmod(cam.y * 0.12 + 800.0, 160.0) - 80.0)
			var tint2 = Color(neb_tint.r, neb_tint.g, neb_tint.b, 0.32)
			draw_texture_rect(tex, Rect2(off2 + shake_offset, Vector2(dw * 1.35, dh * 1.35)), false, tint2)
		draw_rect(Rect2(-24, -24, W + 48, H + 48),
			Color(0.0, 0.09, 0.1, 0.44) if selected_stage == 1 else Color(0.01, 0.03, 0.09, 0.46))
	else:
		draw_sky_procedural()
	draw_far_scenery()
	draw_background_fx()


func draw_sky_procedural() -> void:
	# 5-stop sky, fine bands (smooth, no stepping)
	var sky = [Color(0.027, 0.012, 0.07), Color(0.086, 0.039, 0.2), Color(0.2, 0.063, 0.29), Color(0.36, 0.082, 0.25), Color(0.48, 0.12, 0.17)]
	var sky_t = [0.0, 0.34, 0.62, 0.84, 1.0]
	for i in 64:
		var t = float(i) / 63.0
		var c = sky[4]
		for k in 4:
			if t <= sky_t[k + 1]:
				c = sky[k].lerp(sky[k + 1], (t - sky_t[k]) / (sky_t[k + 1] - sky_t[k]))
				break
		draw_rect(Rect2(-24, t * H - 4, W + 48, H / 64.0 + 1.5), c)
	# toxic nebula haze + animated wisps (beyond HTML: drifting swirl arcs)
	var neb = [[Vector2(140, 110), 230.0, MAGENTA, 0.30], [Vector2(780, 190), 260.0, CYAN, 0.22],
		[Vector2(460, 540), 300.0, ORANGE, 0.24], [Vector2(110, 520), 190.0, DEEP_PURPLE, 0.36],
		[Vector2(840, 520), 200.0, MAGENTA, 0.20]]
	for nb in neb:
		var drift = Vector2(sin(time * 0.07 + nb[0].x * 0.01) * 18.0, cos(time * 0.05 + nb[0].y * 0.01) * 12.0)
		glow_disc(self, nb[0] + drift - cam * 0.10, nb[1], nb[2], nb[3] * (0.85 + 0.15 * sin(time * 0.4 + nb[0].x)))
		for wisp in 3:
			var wr = nb[1] * (0.35 + 0.2 * float(wisp))
			var a0 = time * 0.05 * (1.0 if wisp % 2 == 0 else -1.0) + float(wisp) * 2.1 + nb[0].x * 0.01
			draw_arc(nb[0] + drift - cam * 0.10, wr, a0, a0 + 1.5, 28, Color(nb[2], 0.05), 9.0, true)
	draw_gas_giant()
	draw_moon()
	draw_station_ring()


func draw_background_fx() -> void:
	# soft haze patches (Dec 24: full-width bands read as teal lines)
	for i in 6:
		var hp = Vector2(scatter01(i, 389) * W, scatter01(i, 397) * H)
		glow_disc(self, hp, 120.0 + scatter01(i, 401) * 150.0,
			Color(0.2, 0.5, 0.48) if selected_stage == 1 else Color(0.24, 0.16, 0.46), 0.1)
	# zone tint: cold dark belt (artificial pools) vs teal/rust graveyard
	draw_rect(Rect2(0, 0, W, H),
		Color(0.04, 0.34, 0.32, 0.21) if selected_stage == 1 else Color(0.04, 0.1, 0.26, 0.2))
	# far parallax star layer (hash scatter, slow; clustered density)
	for i in [90, 40, 18][quality]:
		var fx = fmod(scatter01(i, 11) * W + time * (5.0 + scatter01(i, 13) * 8.0), W)
		var fy = fmod(scatter01(i, 17) * H + time * (14.0 + scatter01(i, 19) * 16.0), H)
		var fa = 0.14 + scatter01(i, 23) * 0.34
		var fcol = Color(1.0, 0.9, 0.78, fa) if scatter01(i, 29) > 0.82 else Color(0.75, 0.85, 1.0, fa)
		draw_circle(Vector2(fx, fy), 0.6 + scatter01(i, 31) * 0.9, fcol)
	# anime speed lines (sparse, hash-scattered, varied length/alpha)
	for i in [10, 6, 0][quality]:
		var sx = scatter01(i, 37) * W
		var sy = fmod(scatter01(i, 41) * (H + 160.0) + time * (620.0 + scatter01(i, 43) * 480.0), H + 160.0) - 80.0
		var sl = 14.0 + scatter01(i, 47) * 34.0
		draw_line(Vector2(sx, sy), Vector2(sx, sy + sl), Color(1, 1, 1, 0.03 + scatter01(i, 53) * 0.06), 1.4, true)
	# stars as depth streaks with sparkle glints
	for st in stars:
		var dep = st.s / 2.6
		var stx = fmod(st.x - cam.x * (0.15 + dep * 0.35) + W * 4.0, W)
		var sty = fmod(st.y - cam.y * (0.15 + dep * 0.35) + H * 4.0, H)
		var col = Color(0.75, 0.92, 1.0, 0.55 * (0.2 + dep * 0.8))
		# pinpoint stars; only the nearest layer streaks, briefly
		if dep > 0.72:
			draw_line(Vector2(stx, sty), Vector2(stx, sty + 3.0 + dep * 6.0), col, st.s * 0.8, true)
		else:
			draw_circle(Vector2(stx, sty), 0.5 + dep * 0.9, col)
	# foreground embers / dust
	for i in [36, 16, 6][quality]:
		var ex = fmod(scatter01(i, 59) * W + time * (16.0 + scatter01(i, 61) * 44.0), W)
		var ey = fmod(scatter01(i, 67) * (H + 30.0) + time * (70.0 + scatter01(i, 71) * 90.0), H + 30.0) - 15.0
		draw_circle(Vector2(ex, ey), 0.7 + scatter01(i, 73) * 1.7,
			Color(0.4, 0.95, 0.85, 0.4) if selected_stage == 1 and i % 3 != 0 else (Color(0.0, 0.9, 1.0, 0.4) if i % 5 == 0 else Color(0.72, 0.82, 1.0, 0.3)))


func draw_gas_giant() -> void:
	# Painted planet (Dec 24 art SOP): Vespera art warm-tinted, dimmed.
	var gp = Vector2(786, 98)
	glow_disc(self, gp, 86.0, Color(0.95, 0.7, 0.45), 0.3)
	if sprites.has("vespera"):
		draw_sprite("vespera", gp, -PI / 2.0, 118.0, Color(0.82, 0.72, 0.66, 0.92), Vector2.ZERO)
	else:
		draw_circle(gp, 50, Color(0.42, 0.3, 0.3))


func draw_moon() -> void:
	# Painted moon: cratered asteroid art, pale tint (no flat disc).
	var mp = Vector2(96, 150)
	glow_disc(self, mp, 46.0, Color(0.75, 0.85, 1.0), 0.28)
	if sprites.has("asteroid2"):
		draw_sprite("asteroid2", mp, -PI / 2.0 + 0.4, 68.0, Color(0.78, 0.84, 0.96, 0.95), Vector2.ZERO)
	else:
		draw_circle(mp, 30, Color(0.4, 0.44, 0.52))


func draw_station_ring() -> void:
	# Painted derelict station wreck (no procedural ring glyph).
	var c = Vector2(150, 470)
	if sprites.has("prop_derelict"):
		draw_sprite("prop_derelict", c, -PI / 2.0 + 0.35, 230.0, Color(0.66, 0.74, 0.92, 0.9), Vector2.ZERO)
		var beacon = c + Vector2(58, -30)
		if int(time * 1.4) % 2 == 0:
			glow_disc(self, beacon, 14.0, RED, 0.6)
		draw_circle(beacon, 3.2, Color(1.0, 0.3, 0.38))


func draw_corridor() -> void:
	var y0 = cam.y - 70.0
	var y1 = cam.y + H + 70.0
	var pts_l = PackedVector2Array()
	var pts_r = PackedVector2Array()
	for i in 25:
		var y = y0 + float(i) / 24.0 * (y1 - y0)
		pts_l.append(Vector2(WORLD_CX - corridor_half(y), y))
		pts_r.append(Vector2(WORLD_CX + corridor_half(y), y))
	# gradient trench walls (dark outward, translucent at rail)
	var wall_dark = Color(0.05, 0.11, 0.12) if selected_stage == 1 else Color(0.035, 0.05, 0.09)
	var wall_edge = Color(0.1, 0.22, 0.23) if selected_stage == 1 else Color(0.09, 0.13, 0.2)
	var wall_l = PackedVector2Array([Vector2(WORLD_CX - 580.0, y0)]) # outer beyond max half (520): no bowtie/triangulation error
	wall_l.append_array(pts_l)
	wall_l.append(Vector2(WORLD_CX - 580.0, y1))
	var cols_l = PackedColorArray()
	cols_l.append(wall_dark)
	for p in pts_l:
		cols_l.append(wall_edge)
	cols_l.append(wall_dark)
	draw_polygon(wall_l, cols_l)
	var rev = pts_r.duplicate()
	rev.reverse()
	var wall_r = PackedVector2Array([Vector2(WORLD_CX + 580.0, y0), Vector2(WORLD_CX + 580.0, y1)])
	wall_r.append_array(rev)
	var cols_r = PackedColorArray([wall_dark, wall_dark])
	for p in rev:
		cols_r.append(wall_edge)
	draw_polygon(wall_r, cols_r)
	# end caps: corridor terminates in gate structures
	for cap_y in [0.0, WORLD_H]:
		if cap_y > y0 - 220.0 and cap_y < y1 + 220.0 and sprites.has("gate"):
			var gtex = sprites["gate"]
			var gw = 760.0
			var gh = gw * gtex.get_size().y / gtex.get_size().x
			var gy = cap_y - gh * 0.5
			draw_texture_rect(gtex, Rect2(Vector2(WORLD_CX - gw * 0.5, gy), Vector2(gw, gh)),
				false, Color(0.9, 0.92, 1.0, 0.96))
		if cap_y > y0 - 40.0 and cap_y < y1 + 40.0:
			var half_c = corridor_half(cap_y)
			draw_line(Vector2(WORLD_CX - half_c, cap_y), Vector2(WORLD_CX + half_c, cap_y), Color(MAGENTA, 0.85), 4.0, true)
			draw_line(Vector2(WORLD_CX - half_c, cap_y), Vector2(WORLD_CX + half_c, cap_y), Color(MAGENTA, 0.25), 11.0, true)
	# panel seams + gantry ribs fixed in world space (scroll past as you roam)
	var rib = floorf(y0 / 108.0) * 108.0
	while rib < y1:
		var half = corridor_half(rib)
		draw_line(Vector2(WORLD_CX - half - 64.0, rib + 10), Vector2(WORLD_CX - half - 6.0, rib + 14), Color(0.35, 0.45, 0.75, 0.1), 1.4, true)
		draw_line(Vector2(WORLD_CX + half + 64.0, rib + 10), Vector2(WORLD_CX + half + 6.0, rib + 14), Color(0.35, 0.45, 0.75, 0.1), 1.4, true)
		draw_line(Vector2(WORLD_CX - half, rib + 54.0), Vector2(WORLD_CX - half + 26, rib + 74.0), Color(0.24, 0.47, 1.0, 0.55), 2.0, true)
		draw_line(Vector2(WORLD_CX + half, rib + 54.0), Vector2(WORLD_CX + half - 26, rib + 74.0), Color(0.24, 0.47, 1.0, 0.55), 2.0, true)
		# solid margin wall plates: plated trench walls with seams and bolts
		for wside in [-1.0, 1.0]:
			var whalf = corridor_half(rib + 54.0)
			var wx0 = WORLD_CX + wside * (whalf + 26.0)
			var wx1 = WORLD_CX + wside * (whalf + 240.0)
			var wcol = Color(0.09, 0.18, 0.19) if selected_stage == 1 else Color(0.12, 0.15, 0.21)
			if int(rib / 108.0) % 2 == 0:
				wcol = wcol.lightened(0.16)
			draw_rect(Rect2(minf(wx0, wx1), rib + 3.0, absf(wx1 - wx0), 102.0), wcol)
			draw_line(Vector2(wx0, rib + 3.0), Vector2(wx1, rib + 3.0), Color(0, 0, 0, 0.5), 2.4, true)
			draw_line(Vector2(wx0, rib + 6.0), Vector2(wx1, rib + 6.0), Color(1, 1, 1, 0.13), 1.4, true)
			for wbolt in 3:
				var bx = wx0 + wside * (36.0 + float(wbolt) * 68.0)
				draw_circle(Vector2(bx, rib + 16.0), 2.6, Color(0.04, 0.05, 0.07))
				draw_circle(Vector2(bx - 0.8, rib + 15.2), 1.1, Color(0.85, 0.9, 0.94, 0.7))
		rib += 108.0
	# neon rails: artificial rail lighting (fixtures, not sunlight)
	var rail_col = Color(0.2, 0.95, 0.82) if selected_stage == 1 else Color(1.0, 0.62, 0.28)
	draw_polyline(pts_l, Color(rail_col, 0.32), 8.0, true)
	draw_polyline(pts_r, Color(rail_col, 0.32), 8.0, true)
	draw_polyline(pts_l, Color(rail_col, 0.92), 3.0, true)
	draw_polyline(pts_r, Color(rail_col, 0.92), 3.0, true)
	for side in [-1.0, 1.0]:
		for k in 9:
			var y = cam.y - 40.0 + fmod(float(k) * 97.0 + time * 420.0, H + 80.0)
			var x = WORLD_CX + side * corridor_half(y)
			draw_line(Vector2(x, y), Vector2(x, y + 22), Color(0.8, 1.0, 0.96, 0.75) if selected_stage == 1 else Color(1.0, 0.88, 0.62, 0.75), 2.2, true)
	draw_mid_scenery(y0, y1)
	draw_near_debris(y0, y1)
	draw_rail_detail(y0, y1)
	# scenery OUTSIDE rails only, deterministic per world row: asteroids in
	# Zone 1, dead hulls / cargo pods / debris in the Derelict Fleet.
	var row = int(floorf(y0 / 150.0)) - 1
	while row < int(floorf(y1 / 150.0)) + 2:
		for side in [-1.0, 1.0]:
			var hsh = absi(row * 37 + (11 if side > 0.0 else 5))
			var y = float(row) * 150.0 + scatter01(row * 2 + (1 if side > 0.0 else 0), 179) * 170.0 - 25.0
			var x = WORLD_CX + side * (corridor_half(y) + 48.0 + scatter01(row * 2 + (1 if side > 0.0 else 0), 181) * 130.0)
			if selected_stage == 1:
				if sprites.has("prop_derelict"):
					draw_sprite("prop_derelict", Vector2(x, y), -PI / 2.0 + float(hsh % 7 - 3) * 0.09, 215.0, Color(0.9, 0.95, 1.02), shake_offset - cam)
					if hsh % 2 == 0:
						var on = int(time * 1.3 + float(hsh % 5)) % 2 == 0
						if on:
							glow_disc(self, Vector2(x, y), 16.0, RED, 0.5)
						draw_circle(Vector2(x, y), 3.2, RED if on else Color(0.45, 0.13, 0.16))
				elif not _blit_prop(_prop_key(["der", hsh % 3, int(side), (hsh / 3) % 3]), Vector2(x, y)):
					draw_derelict_margin(Vector2(x, y), side, hsh)
				else:
					if hsh % 2 == 0:
						var on = int(time * 1.3 + float(hsh % 5)) % 2 == 0
						if on:
							glow_disc(self, Vector2(x, y), 16.0, RED, 0.5)
						draw_circle(Vector2(x, y), 3.2, RED if on else Color(0.45, 0.13, 0.16))
					if hsh % 4 == 1:
						# sweeping searchlight stays dynamic over baked hull
						var sweep_a = -side * PI * 0.5 + sin(time * 0.45 + float(hsh)) * 0.55
						var cone = PackedVector2Array([Vector2(x, y),
							Vector2(x, y) + Vector2.from_angle(sweep_a - 0.16) * 330.0,
							Vector2(x, y) + Vector2.from_angle(sweep_a + 0.16) * 330.0])
						draw_colored_polygon(cone, Color(0.75, 0.95, 0.9, 0.05))
						draw_line(Vector2(x, y), Vector2(x, y) + Vector2.from_angle(sweep_a) * 330.0, Color(0.75, 0.95, 0.9, 0.13), 2.0, true)
			else:
				var ar = 17.0 + float(hsh % 20)
				draw_asteroid(Vector2(x, y), ar, hsh % 14)
		if row % 6 == 3 and sprites.has("wreck"):
			var wside = 1.0 if (row / 6) % 2 == 0 else -1.0
			var wy = float(row) * 150.0 + 60.0
			var wx = WORLD_CX + wside * (corridor_half(wy) + 190.0)
			draw_sprite("wreck", Vector2(wx, wy), wside * 0.35 - PI / 2.0, 210.0,
				Color(0.62, 0.66, 0.8, 0.9), shake_offset - cam)
		row += 1


# --- Finished scenery artwork helpers (Dec 24) ---------------------------
# Rule: scenery is solid finished art, never placeholder outlines. Every
# prop gets a solid gradient-shaded fill, facet/panel detail, texture
# marks and a dark ink edge; rim light only on the lit edge. Scenery
# stays dimmer than gameplay by value, not by transparency.
func sc_centroid(pts: PackedVector2Array) -> Vector2:
	var acc = Vector2.ZERO
	for p in pts:
		acc += p
	return acc / maxf(1.0, float(pts.size()))


func sc_scaled(pts: PackedVector2Array, f: float, shift: Vector2) -> PackedVector2Array:
	var ctr = sc_centroid(pts)
	var out = PackedVector2Array()
	for p in pts:
		out.append(ctr + (p - ctr) * f + shift)
	return out


func sc_poly(c: Vector2, locals: Array, rot: float) -> PackedVector2Array:
	var out = PackedVector2Array()
	for lp in locals:
		out.append(c + lp.rotated(rot))
	return out


func sc_rect(c: Vector2, half: Vector2, rot: float) -> PackedVector2Array:
	return sc_poly(c, [Vector2(-half.x, -half.y), Vector2(half.x, -half.y),
		Vector2(half.x, half.y), Vector2(-half.x, half.y)], rot)



# Procedural-scenery wrappers (main canvas); _ci versions render into
# any CanvasItem so props can be pre-rendered to GPU textures.
func solid_poly(pts: PackedVector2Array, base: Color, rim: Color, seed_i: int = 0) -> void:
	solid_poly_ci(self, pts, base, rim, seed_i)


func sc_marks(c: Vector2, rot: float, seed_i: int, spread: Vector2, dark: Color, light: Color, n: int = 10) -> void:
	sc_marks_ci(self, c, rot, seed_i, spread, dark, light, n)


func sc_panels(c: Vector2, rot: float, half: Vector2, seed_i: int, seam: Color, n: int = 4) -> void:
	sc_panels_ci(self, c, rot, half, seed_i, seam, n)


func sc_windows(c: Vector2, rot: float, y: float, x0: float, x1: float, seed_i: int, lit_col: Color) -> void:
	sc_windows_ci(self, c, rot, y, x0, x1, seed_i, lit_col)


func sc_frost(c: Vector2, rot: float, seed_i: int, spread: Vector2, n: int = 4) -> void:
	sc_frost_ci(self, c, rot, seed_i, spread, n)


func draw_derelict_margin(c: Vector2, side: float, hsh: int) -> void:
	draw_derelict_margin_ci(self, c, side, hsh)


func draw_asteroid_procedural(c: Vector2, r: float, seed_i: int) -> void:
	draw_asteroid_procedural_ci(self, c, r, seed_i)


func draw_light_cone(from_p: Vector2, to_p: Vector2, half_w: float, col: Color, alpha: float) -> void:
	draw_light_cone_ci(self, from_p, to_p, half_w, col, alpha)


func draw_scenery_overlay(c: Vector2, side: float, hsh: int, r: float) -> void:
	draw_scenery_overlay_ci(self, c, side, hsh, r)


func solid_poly_ci(ci, pts: PackedVector2Array, base: Color, rim: Color, seed_i: int = 0) -> void:
	if pts.size() < 3:
		return
	var shadow = PackedVector2Array()
	var ymin = pts[0].y
	var ymax = pts[0].y
	for p in pts:
		shadow.append(p + Vector2(7, 9))
		ymin = minf(ymin, p.y)
		ymax = maxf(ymax, p.y)
	ci.draw_colored_polygon(shadow, Color(0.0, 0.0, 0.02, 0.4))
	var solid = Color(base.r, base.g, base.b, 1.0)
	grad_poly(ci, pts, solid.lightened(0.3), solid.darkened(0.42), ymin, ymax,
		2.4, Color(0.015, 0.02, 0.045))
	ci.draw_colored_polygon(sc_scaled(pts, 0.8, Vector2(-2, -3)), solid.lightened(0.1))
	if quality < 2:
		ci.draw_colored_polygon(sc_scaled(pts, 0.52, Vector2(-3, -5)), solid.lightened(0.26))
	if quality == 0:
		var ctr = sc_centroid(pts)
		for i in pts.size():
			if (i + seed_i) % 2 == 0:
				ci.draw_line(ctr, pts[i], Color(0, 0, 0, 0.22), 1.4, true)
	# rim light on the two highest vertices (lit top edge only)
	var top_a = pts[0]
	var top_b = pts[0]
	for p in pts:
		if p.y < top_a.y:
			top_b = top_a
			top_a = p
		elif p.y < top_b.y:
			top_b = p
	ci.draw_line(top_a, top_b, Color(rim, 0.9), 2.6, true)
	# seeded texture marks: scratches, chips, rust/rock speckle
	if quality == 2:
		return
	var inner = sc_scaled(pts, 0.72, Vector2.ZERO)
	for m in (7 if quality == 0 else 3):
		var a = inner[(seed_i + m * 2) % inner.size()]
		var b = inner[(seed_i + m * 2 + 1) % inner.size()]
		var mp = a.lerp(b, lvl_hash(seed_i * 31 + m * 17))
		var ms = 2.0 + lvl_hash(seed_i * 7 + m) * 4.0
		var mcol = solid.darkened(0.5) if m % 2 == 0 else solid.lightened(0.45)
		ci.draw_colored_polygon(PackedVector2Array([mp + Vector2(-ms, 0), mp + Vector2(0, -ms * 0.6),
			mp + Vector2(ms, 0), mp + Vector2(0, ms * 0.6)]), Color(mcol, 0.75))


func sc_marks_ci(ci, c: Vector2, rot: float, seed_i: int, spread: Vector2, dark: Color, light: Color, n: int = 10) -> void:
	n = [n, n / 2, 0][quality]
	for m in n:
		var lx = (lvl_hash(seed_i * 13 + m * 29) * 2.0 - 1.0) * spread.x
		var ly = (lvl_hash(seed_i * 19 + m * 37) * 2.0 - 1.0) * spread.y
		var mp = c + Vector2(lx, ly).rotated(rot)
		var ms = 2.5 + lvl_hash(seed_i + m * 11) * 6.0
		var mcol = dark if m % 3 != 0 else light
		var quad = sc_poly(mp, [Vector2(-ms, -ms * 0.35), Vector2(ms, -ms * 0.2),
			Vector2(ms * 0.7, ms * 0.45), Vector2(-ms * 0.8, ms * 0.35)], rot + float(m) * 0.4)
		ci.draw_colored_polygon(quad, Color(mcol, 0.8))


func sc_panels_ci(ci, c: Vector2, rot: float, half: Vector2, seed_i: int, seam: Color, n: int = 4) -> void:
	if quality == 2:
		n = 1
	for i in n:
		var fx = -half.x + (float(i) + 1.0) * (2.0 * half.x) / float(n + 1)
		ci.draw_line(c + Vector2(fx, -half.y + 2).rotated(rot),
			c + Vector2(fx, half.y - 2).rotated(rot), Color(seam, 0.55), 1.6, true)
		ci.draw_line(c + Vector2(fx + 1.6, -half.y + 2).rotated(rot),
			c + Vector2(fx + 1.6, half.y - 2).rotated(rot), Color(1, 1, 1, 0.16), 1.0, true)
	ci.draw_line(c + Vector2(-half.x + 2, 0).rotated(rot),
		c + Vector2(half.x - 2, 0).rotated(rot), Color(seam, 0.45), 1.6, true)
	for corner in [Vector2(-half.x + 5, -half.y + 5), Vector2(half.x - 5, -half.y + 5),
			Vector2(half.x - 5, half.y - 5), Vector2(-half.x + 5, half.y - 5)]:
		var rp = c + corner.rotated(rot)
		ci.draw_circle(rp, 2.0, Color(0.05, 0.06, 0.09))
		ci.draw_circle(rp + Vector2(-0.6, -0.6), 0.9, Color(0.85, 0.9, 0.95, 0.8))
	# vent slats
	var vent_c = c + Vector2(half.x * 0.45, half.y * 0.45).rotated(rot)
	ci.draw_colored_polygon(sc_rect(vent_c, Vector2(11, 7), rot), Color(0.04, 0.05, 0.08))
	for v in 3:
		var vy = -4.0 + float(v) * 4.0
		ci.draw_line(vent_c + Vector2(-9, vy).rotated(rot), vent_c + Vector2(9, vy).rotated(rot),
			Color(seam, 0.7), 1.6, true)


func sc_windows_ci(ci, c: Vector2, rot: float, y: float, x0: float, x1: float, seed_i: int, lit_col: Color) -> void:
	var count = maxi(2, int((x1 - x0) / (20.0 if quality == 0 else 34.0)))
	for i in count:
		var wx = x0 + (float(i) + 0.5) * (x1 - x0) / float(count)
		var wp = c + Vector2(wx, y).rotated(rot)
		ci.draw_colored_polygon(sc_rect(wp, Vector2(5.5, 4.0), rot), Color(0.03, 0.04, 0.07))
		var lit = (i + seed_i) % 3 != 0
		var inner_col = Color(lit_col, 0.65 + 0.3 * sin(time * 1.7 + float(i * 2 + seed_i))) if lit else Color(0.1, 0.16, 0.2)
		ci.draw_colored_polygon(sc_rect(wp, Vector2(4.0, 2.6), rot), inner_col)
		ci.draw_line(wp + Vector2(0, -2.6).rotated(rot), wp + Vector2(0, 2.6).rotated(rot),
			Color(0.03, 0.04, 0.07, 0.8), 1.2, true)


func sc_frost_ci(ci, c: Vector2, rot: float, seed_i: int, spread: Vector2, n: int = 4) -> void:
	n = [n, 2, 0][quality]
	for i in n:
		var lx = (lvl_hash(seed_i * 23 + i * 41) * 2.0 - 1.0) * spread.x
		var ly = (lvl_hash(seed_i * 29 + i * 43) * 2.0 - 1.0) * spread.y
		var fp = c + Vector2(lx, ly).rotated(rot)
		var fr = 6.0 + lvl_hash(seed_i + i * 7) * 9.0
		var patch = PackedVector2Array()
		for k in 7:
			var a = TAU * float(k) / 7.0 + float(i)
			patch.append(fp + Vector2.from_angle(a) * fr * (0.65 + lvl_hash(seed_i + i * 13 + k) * 0.5))
		ci.draw_colored_polygon(patch, Color(0.82, 0.93, 0.96, 0.88))
		ci.draw_colored_polygon(sc_scaled(patch, 0.55, Vector2(-1, -2)), Color(0.95, 0.99, 1.0, 0.9))


func draw_derelict_margin_ci(ci, c: Vector2, side: float, hsh: int) -> void:
	# Dead-ship scenery, finished solid art: broken twin-boom hulls with
	# plating/windows/engines, ribbed cargo pods, bent debris plates.
	var kind = hsh % 3
	var rot = side * (0.5 + float(hsh % 40) / 90.0)
	var hull_col = Color(0.34, 0.45, 0.47)
	var rust_col = Color(0.56, 0.36, 0.22)
	if kind == 0:
		for boom in [-1.0, 1.0]:
			var bp = c + Vector2(0, boom * 27).rotated(rot)
			if boom > 0.0 and hsh % 2 == 0:
				# sheared boom: solid jagged stub with exposed decks
				var stub = sc_poly(bp, [Vector2(-74, -10), Vector2(-6, -13), Vector2(4, -4),
					Vector2(-8, 2), Vector2(2, 9), Vector2(-14, 13), Vector2(-74, 10)], rot)
				solid_poly_ci(ci, stub, hull_col.darkened(0.12), Color(0.55, 0.92, 0.88), hsh)
				for di in 3:
					var dy = -7.0 + float(di) * 7.0
					ci.draw_line(bp + Vector2(-66, dy).rotated(rot), bp + Vector2(-12, dy).rotated(rot),
						Color(0.12, 0.18, 0.2), 2.0, true)
				sc_windows_ci(ci, bp, rot, -3.0, -64.0, -20.0, hsh, Color(1.0, 0.78, 0.45))
				continue
			var pts = sc_poly(bp, [Vector2(-74, -10), Vector2(36, -14), Vector2(76, -2),
				Vector2(70, 9), Vector2(30, 14), Vector2(-70, 11)], rot)
			solid_poly_ci(ci, pts, hull_col, Color(0.55, 0.92, 0.88), hsh + int(boom))
			sc_panels_ci(ci, bp, rot, Vector2(58, 10), hsh, Color(0.1, 0.16, 0.18), 5)
			sc_windows_ci(ci, bp, rot, -4.0, -58.0, 48.0, hsh + int(boom), Color(1.0, 0.78, 0.45))
			sc_marks_ci(ci, bp, rot, hsh + 31, Vector2(56, 8), Color(0.5, 0.3, 0.17), Color(0.55, 0.66, 0.66), 8)
			ci.draw_line(bp + Vector2(-68, 9).rotated(rot), bp + Vector2(62, 5).rotated(rot),
				Color(0.82, 0.44, 0.2), 4.0, true)
			var ep = bp + Vector2(-80, 0).rotated(rot)
			solid_poly_ci(ci, sc_poly(ep, [Vector2(6, -7), Vector2(-11, -10), Vector2(-15, 0),
				Vector2(-11, 10), Vector2(6, 7)], rot), Color(0.24, 0.32, 0.35), Color(0.5, 0.88, 0.85), hsh + 3)
			ci.draw_circle(ep + Vector2(-12, 0).rotated(rot), 4.6, Color(0.04, 0.06, 0.08))
		var spine = sc_rect(c + Vector2(-14, 0).rotated(rot), Vector2(19, 36), rot)
		solid_poly_ci(ci, spine, rust_col, Color(0.95, 0.68, 0.4), hsh + 5)
		sc_panels_ci(ci, c + Vector2(-14, 0).rotated(rot), rot, Vector2(16, 32), hsh + 5,
			Color(0.16, 0.1, 0.06), 2)
		solid_poly_ci(ci, sc_rect(c + Vector2(-14, -8).rotated(rot), Vector2(12, 9), rot),
			Color(0.42, 0.52, 0.53), Color(0.6, 0.94, 0.9), hsh + 9)
		sc_windows_ci(ci, c + Vector2(-14, -8).rotated(rot), rot, 0.0, -9.0, 9.0, hsh, Color(0.65, 0.95, 0.92))
		var cable = PackedVector2Array()
		for cseg in 9:
			var ct = float(cseg) / 8.0
			cable.append(c + Vector2(-84 - ct * 92.0, sin(ct * 5.0 + time * 0.6 + float(hsh)) * 14.0).rotated(rot))
		ci.draw_polyline(cable, Color(0.16, 0.2, 0.22), 3.6, true)
		ci.draw_polyline(cable, Color(0.62, 0.72, 0.72), 1.7, true)
	elif kind == 1:
		for pi in 3:
			var pp = c + Vector2(float(pi - 1) * 47.0, float((pi + hsh) % 2) * 30.0 - 15.0).rotated(rot)
			var prot = rot + float(pi) * 0.22
			var pod_col = rust_col if pi % 2 == 0 else Color(0.3, 0.46, 0.47)
			solid_poly_ci(ci, sc_rect(pp, Vector2(23, 16), prot), pod_col, Color(0.6, 0.94, 0.9), hsh + pi)
			for ri in 5:
				var rx = -16.0 + float(ri) * 8.0
				ci.draw_line(pp + Vector2(rx, -14).rotated(prot), pp + Vector2(rx, 14).rotated(prot),
					Color(0, 0, 0, 0.4), 2.4, true)
				ci.draw_line(pp + Vector2(rx + 2.2, -14).rotated(prot), pp + Vector2(rx + 2.2, 14).rotated(prot),
					Color(1, 1, 1, 0.22), 1.2, true)
			ci.draw_colored_polygon(sc_rect(pp + Vector2(14, 0).rotated(prot), Vector2(6, 12), prot),
				pod_col.darkened(0.35))
			for hi in 3:
				var hy = -10.0 + float(hi) * 10.0
				ci.draw_line(pp + Vector2(-22, hy + 6).rotated(prot), pp + Vector2(-8, hy - 4).rotated(prot),
					Color(0.95, 0.76, 0.2), 3.4, true)
			sc_marks_ci(ci, pp, prot, hsh + pi * 7, Vector2(18, 11), Color(0.34, 0.2, 0.12),
				Color(0.7, 0.76, 0.74), 6)
	else:
		for di in 7:
			var dp = c + Vector2(float((hsh * (di + 3)) % 136) - 68.0,
				float((hsh * (di + 7)) % 96) - 48.0)
			var ds = 9.0 + float((hsh + di * 13) % 17)
			var dpts = PackedVector2Array()
			for dk in 5:
				var da = rot + float(di) * 1.3 + TAU * float(dk) / 5.0
				dpts.append(dp + Vector2.from_angle(da) * ds * (0.75 + lvl_hash(hsh + di * 9 + dk) * 0.45))
			solid_poly_ci(ci, dpts, hull_col if di % 2 == 0 else rust_col,
				Color(0.55, 0.92, 0.88), hsh + di * 3)
			ci.draw_circle(dp, 2.2, Color(0.06, 0.08, 0.1))
			ci.draw_circle(dp + Vector2(-0.7, -0.7), 1.0, Color(0.85, 0.92, 0.94, 0.85))
	if hsh % 2 == 0:
		var on = int(time * 1.3 + float(hsh % 5)) % 2 == 0
		if on:
			glow_disc(ci, c, 16.0, RED, 0.5)
		ci.draw_circle(c, 4.4, Color(0.12, 0.14, 0.17))
		ci.draw_circle(c, 3.2, RED if on else Color(0.45, 0.13, 0.16))
	# parity detail: claim stencil, nav lights, hanging cable hook
	if quality < 2:
		var stp = c + Vector2(-52, 34).rotated(rot)
		ci.draw_set_transform(stp, rot, Vector2.ONE)
		text_ci(ci, "HELION CLAIM" if hsh % 2 == 0 else "LOT " + str(3 + hsh % 40),
			Vector2(-60, 4), 11, Color(0.9, 0.96, 0.93, 0.75), HORIZONTAL_ALIGNMENT_CENTER, 120.0)
		ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		for nli in 3:
			var nlp = c + Vector2(-64.0 + nli * 58.0, -30.0).rotated(rot)
			var non = int(time * 1.3 + float(nli + hsh)) % 3 != 0
			ci.draw_circle(nlp, 3.4, Color(0.08, 0.12, 0.14))
			ci.draw_circle(nlp, 2.2, Color(0.55, 0.98, 0.92) if non else Color(0.18, 0.32, 0.34))
		sc_marks_ci(ci, c, rot, hsh + 77, Vector2(62, 26), Color(0.46, 0.28, 0.16),
			Color(0.66, 0.78, 0.76), 8)
	if hsh % 4 == 1 and not prop_capture:
		var sweep_a = -side * PI * 0.5 + sin(time * 0.45 + float(hsh)) * 0.55
		var cone = PackedVector2Array([c,
			c + Vector2.from_angle(sweep_a - 0.16) * 330.0,
			c + Vector2.from_angle(sweep_a + 0.16) * 330.0])
		ci.draw_colored_polygon(cone, Color(0.75, 0.95, 0.9, 0.05))
		ci.draw_line(c, c + Vector2.from_angle(sweep_a) * 330.0, Color(0.75, 0.95, 0.9, 0.13), 2.0, true)


func draw_asteroid(c: Vector2, r: float, seed_i: int) -> void:
	var aname = "asteroid" + str(seed_i % 3 + 1)
	if sprites.has(aname):
		var arot = float(seed_i) * 1.7 + time * 0.05
		draw_sprite(aname, c, arot - PI / 2.0, r * 2.7, Color(0.68, 0.76, 0.94), shake_offset - cam)
		return
	draw_asteroid_procedural(c, r, seed_i)


func draw_asteroid_procedural_ci(ci, c: Vector2, r: float, seed_i: int) -> void:
	var rot = float(seed_i) * 1.7 + time * 0.1
	var pts = PackedVector2Array()
	for i in 11:
		var a = TAU * float(i) / 11.0
		var rr = r * (0.74 + float((seed_i * 17 + i * 11) % 15) / 50.0)
		pts.append(c + Vector2(cos(a) * rr, sin(a) * rr * 0.86).rotated(rot))
	solid_poly_ci(ci, pts, Color(0.4, 0.39, 0.38), Color(0.78, 0.87, 1.0), seed_i)
	# solid facet planes: lit, mid and shadow rock faces
	for f in 6:
		var fx = float((seed_i * 31 + f * 47) % 60 - 30) / 60.0 * r
		var fy = float((seed_i * 13 + f * 61) % 60 - 30) / 60.0 * r * 0.8
		var ctr = c + Vector2(fx, fy).rotated(rot)
		var tri = PackedVector2Array([ctr, ctr + Vector2(r * 0.44, r * 0.1).rotated(rot + f),
			ctr + Vector2(r * 0.08, r * 0.42).rotated(rot + f)])
		var fcol = Color(0.56, 0.55, 0.53) if f % 3 == 0 else (Color(0.38, 0.37, 0.37) if f % 3 == 1 else Color(0.22, 0.22, 0.24))
		ci.draw_colored_polygon(tri, fcol)
		ci.draw_line(tri[0], tri[1], Color(0.1, 0.08, 0.07, 0.6), 1.4, true)
	var sc = r / 24.0
	for cr in [[-6.0, -4.0, 5.5], [8.0, 6.0, 3.8], [3.0, -11.0, 2.8], [-11.0, 7.0, 3.2]]:
		var cc = c + (Vector2(cr[0], cr[1]) * sc).rotated(rot)
		ci.draw_circle(cc, cr[2] * sc, Color(0.16, 0.13, 0.11))
		ci.draw_circle(cc + Vector2(-cr[2] * 0.25, -cr[2] * 0.3) * sc, cr[2] * 0.62 * sc,
			Color(0.3, 0.25, 0.2))
		ci.draw_arc(cc, cr[2] * sc, PI * 0.85, PI * 1.75, 14, Color(0.8, 0.87, 1.0), 1.6, true)
	sc_marks_ci(ci, c, rot, seed_i * 3 + 1, Vector2(r * 0.66, r * 0.52), Color(0.2, 0.2, 0.22),
		Color(0.66, 0.68, 0.72), 10)
	for vein in [[ [Vector2(-14, 8), Vector2(-5, 2), Vector2(2, 7), Vector2(11, -2)], Color(0.3, 0.95, 1.0)],
			[ [Vector2(-9, -12), Vector2(-2, -6), Vector2(6, -9)], Color(1.0, 0.5, 0.85)]]:
		var vp = PackedVector2Array()
		for p in vein[0]:
			vp.append(c + (p * sc).rotated(rot))
		ci.draw_polyline(vp, Color(vein[1], 0.35), 3.6, true)
		ci.draw_polyline(vp, vein[1], 1.7, true)
	var rim = PackedVector2Array()
	for i in range(3, 9):
		rim.append(pts[i % 11])
	ci.draw_polyline(rim, Color(0.72, 0.83, 1.0, 0.85), 2.2, true)


func lvl_hash(i: int) -> float:
	return absf(detail_hash(i))


# Uncorrelated deterministic scatter (Dec 24 linear-debris fix).
# Arithmetic progressions (i * 197 mod W, i * 149 mod H) put every
# background speck on diagonal lattice lines -- the weird linear
# debris squares. Integer hash: x/y/size salts are independent, so
# fields read as natural scatter/clusters, never rows.
func scatter01(i: int, salt: int) -> float:
	var h: int = (i + 1) * 374761393 + (salt + 1) * 668265263
	h = (h ^ (h >> 13)) * 1274126177
	h = h ^ (h >> 16)
	return float(h & 0xffffff) / float(0x1000000)


func draw_light_cone_ci(ci, from_p: Vector2, to_p: Vector2, half_w: float, col: Color, alpha: float) -> void:
	# Artificial floodlight cone from a visible fixture to its pool.
	var dir = (to_p - from_p).normalized()
	var perp = Vector2(-dir.y, dir.x)
	for layer in [3, 2, 1][quality]:
		var f = 1.0 - float(layer) * 0.28
		ci.draw_colored_polygon(PackedVector2Array([from_p,
			to_p + perp * half_w * f, to_p - perp * half_w * f]),
			Color(col, alpha * (0.35 + float(layer) * 0.3)))
	glow_disc(ci, to_p, half_w * 0.95, col, alpha * 1.5)
	ci.draw_circle(from_p, 3.2, Color(0.1, 0.1, 0.12))
	ci.draw_circle(from_p, 2.2, Color(1.0, 0.88, 0.62))


func draw_far_scenery() -> void:
	if state in ["title", "options", "stages", "ships", "meta", "records", "intro"]:
		return
	var px = -cam.x * 0.10
	if selected_stage == 1:
		# Broken ring-station: solid shaded arc, module blocks, lit windows.
		var rc = Vector2(-210.0 + px, 330.0)
		for seg in 3:
			var a0 = -1.15 + float(seg) * 0.78
			draw_arc(rc, 310.0, a0, a0 + 0.58, 40, Color(0.1, 0.17, 0.2), 34.0, true)
			draw_arc(rc, 310.0, a0, a0 + 0.58, 40, Color(0.26, 0.4, 0.42), 24.0, true)
			draw_arc(rc, 300.0, a0, a0 + 0.58, 40, Color(0.42, 0.58, 0.58), 6.0, true)
			draw_arc(rc, 324.0, a0, a0 + 0.58, 40, Color(0.05, 0.09, 0.11), 3.0, true)
		for li in 9:
			var la = -1.05 + float(li) * 0.26
			var lp = rc + Vector2.from_angle(la) * 310.0
			solid_poly(sc_rect(lp, Vector2(15, 11), la + PI * 0.5), Color(0.3, 0.44, 0.46),
				Color(0.55, 0.92, 0.88), li * 3)
			var on = int(time * 1.1 + float(li)) % 3 != 0
			draw_circle(lp, 2.8, Color(0.55, 0.98, 0.92) if on else Color(0.16, 0.28, 0.3))
			draw_rect(Rect2(lp + Vector2(-7, 4), Vector2(14, 3)), Color(0.5, 0.32, 0.2))
		glow_disc(self, Vector2(120.0 + px, 74.0), 54.0, Color(0.65, 0.9, 0.95), 0.3)
		if sprites.has(fragment_icon(selected_stage)):
			draw_sprite(fragment_icon(selected_stage), Vector2(120.0 + px, 74.0), -PI / 2.0, 34.0,
				Color(0.8, 0.92, 1.0, 0.8), Vector2.ZERO)
		for fi in [5, 4, 2][quality]:
			var fp2 = Vector2(scatter01(fi, 409) * W,
				fmod(scatter01(fi, 419) * (H + 200.0) + time * 12.0, H + 200.0) - 100.0)
			glow_disc(self, fp2, 130.0 + scatter01(fi, 421) * 130.0, Color(0.35, 0.65, 0.62), 0.09)
	else:
		# Vespera limb: painted frozen planet, dimmed, corner-cropped;
		# canopy city lights are in the art (no flat disc/bands).
		var pc = Vector2(892.0 + px, -58.0)
		glow_disc(self, pc + Vector2(-70, 60), 190.0, Color(0.45, 0.65, 0.95), 0.22)
		if sprites.has("vespera"):
			draw_sprite("vespera", pc, -PI / 2.0, 340.0, Color(0.52, 0.58, 0.74, 0.94), Vector2.ZERO)
		else:
			draw_circle(pc, 168.0, Color(0.16, 0.17, 0.24))
		# Stoneheart fragment: distant earth sun-shard, subtle until boss.
		var frag_f = clampf(run_time / maxf(1.0, zone_boss_time()), 0.0, 1.0)
		if state == "boss":
			frag_f = 1.0
		var sc2 = Vector2(118.0 + px, 96.0)
		var pulse = 0.75 + 0.25 * sin(time * 1.8)
		glow_disc(self, sc2, (30.0 + 52.0 * frag_f) * pulse, GOLD, 0.16 + 0.34 * frag_f)
		glow_disc(self, sc2, (16.0 + 24.0 * frag_f) * pulse, Color(1.0, 0.9, 0.6), 0.28 + 0.36 * frag_f)
		if sprites.has(fragment_icon(selected_stage)):
			draw_sprite(fragment_icon(selected_stage), sc2, -PI / 2.0 + sin(time * 0.7) * 0.08,
				44.0 + 30.0 * frag_f, Color(1, 1, 1, 0.55 + 0.45 * frag_f), Vector2.ZERO)
	draw_ambient_motes()


func draw_ambient_motes() -> void:
	# Zone 1 cold dust in starlight; Zone 2 ice motes sinking.
	var n = [64, 32, 12][quality]
	for i in n:
		var h1 = scatter01(i, 79)
		var h2 = scatter01(i, 83)
		var mx = fmod(h1 * W + time * (6.0 + h2 * 14.0), W)
		var my = 0.0
		var col = Color(0.72, 0.82, 1.0, 0.3)
		if selected_stage == 1:
			my = fmod(h2 * H + time * (16.0 + h1 * 22.0), H)
			col = Color(0.72, 0.95, 0.94, 0.4)
		else:
			my = fmod(h2 * H - time * (10.0 + h1 * 16.0) + H * 4.0, H)
		draw_circle(Vector2(mx, my), 0.9 + h2 * 1.6, col)
		if i % 9 == 0:
			var tw = 0.35 + 0.3 * sin(time * 3.0 + float(i))
			draw_line(Vector2(mx - 4, my), Vector2(mx + 4, my), Color(col, tw), 1.0, true)
			draw_line(Vector2(mx, my - 4), Vector2(mx, my + 4), Color(col, tw), 1.0, true)


func draw_mid_scenery(y0: float, y1: float) -> void:
	# World-space margin props; set rotates by sector for run variation.
	var row = int(floorf(y0 / 260.0)) - 1
	while row < int(floorf(y1 / 260.0)) + 2:
		var sector = absi(int(floorf(float(row) * 260.0 / 540.0))) % 3
		for side in [-1.0, 1.0]:
			var hsh = absi(row * 53 + (17 if side > 0.0 else 7) + sector * 101)
			if hsh % 4 == 0:
				continue
			var y = float(row) * 260.0 + scatter01(row * 2 + (1 if side > 0.0 else 0), 89) * 230.0 - 40.0
			var x = WORLD_CX + side * (corridor_half(y) + 44.0 + scatter01(row * 2 + (1 if side > 0.0 else 0), 97) * 72.0)
			var kind = (hsh + sector) % 3
			var pc = Vector2(x, y)
			var prop_name = ["prop_deck", "prop_containers", "prop_shuttle"][kind] if selected_stage == 1 else ["prop_rig", "prop_buoy", "prop_crystal"][kind]
			if sprites.has(prop_name):
				# Painted prop sprite (Dec 24 flat-scenery fix); hash varies
				# rotation/tint, beacon overlay stays dynamic below.
				var plen = [205.0, 185.0, 185.0][kind] if selected_stage == 1 else [200.0, 155.0, 180.0][kind]
				var ptint = [Color(0.92, 0.96, 1.05), Color(1.05, 0.95, 0.88), Color(0.88, 1.0, 0.96)][hsh % 3]
				draw_sprite(prop_name, pc, -PI / 2.0 + side * 0.06 + float(hsh % 5 - 2) * 0.035, plen, ptint, shake_offset - cam)
				if selected_stage == 0 and kind == 1:
					var blink = int(time * 1.8 + float(hsh % 3)) % 2 == 0
					if blink:
						glow_disc(self, pc + Vector2(0, -62), 18.0, RED, 0.6)
					draw_circle(pc + Vector2(0, -62), 3.8, RED if blink else Color(0.48, 0.16, 0.18))
				elif selected_stage == 0 and kind == 0:
					var lamp_on = int(time * 1.6 + float(hsh % 4)) % 2 == 0
					if lamp_on:
						glow_disc(self, pc + Vector2(6, -58), 15.0, ORANGE, 0.55)
					draw_circle(pc + Vector2(6, -58), 3.4, ORANGE if lamp_on else Color(0.5, 0.27, 0.15))
			elif _blit_prop(_prop_key(["mid", selected_stage, kind, int(side), hsh % 3]), pc):
				# dynamic beacon overlay (baked art is static)
				if selected_stage == 0 and kind == 1:
					var blink = int(time * 1.8 + float(hsh % 3)) % 2 == 0
					if blink:
						glow_disc(self, pc + Vector2(0, -40), 18.0, RED, 0.6)
					draw_circle(pc + Vector2(0, -40), 3.8, RED if blink else Color(0.48, 0.16, 0.18))
				elif selected_stage == 0 and kind == 0:
					var lamp_on = int(time * 1.6 + float(hsh % 4)) % 2 == 0
					if lamp_on:
						glow_disc(self, pc + Vector2(6, -58), 15.0, ORANGE, 0.55)
					draw_circle(pc + Vector2(6, -58), 3.4, ORANGE if lamp_on else Color(0.5, 0.27, 0.15))
			elif selected_stage == 1:
				if kind == 0:
					draw_deck_wreck_ci(self, pc, side, hsh)
				elif kind == 1:
					draw_container_stack_ci(self, pc, side, hsh)
				else:
					draw_frozen_shuttle_ci(self, pc, side, hsh)
			else:
				if kind == 0:
					draw_mining_rig_ci(self, pc, side, hsh)
				elif kind == 1:
					draw_warning_buoy_ci(self, pc, side, hsh)
				else:
					draw_crystal_rock_ci(self, pc, side, hsh)
		row += 1


func draw_mining_rig_ci(ci, c: Vector2, side: float, hsh: int) -> void:
	var rock_c = c + Vector2(side * 38.0, 30.0)
	draw_asteroid_procedural_ci(ci, rock_c, 32.0, hsh % 14)
	# sodium floodlights: visible fixtures, cones, warm pools on the rock
	for fx in [-44.0, 30.0]:
		var fixture = c + Vector2(fx, 2.0)
		ci.draw_line(fixture + Vector2(0, 8), fixture, Color(0.2, 0.22, 0.28), 3.4, true)
		draw_light_cone_ci(ci, fixture, rock_c + Vector2(-side * 10.0, -6.0), 30.0, Color(1.0, 0.7, 0.36), 0.15)
	ci.draw_arc(rock_c, 33.0, PI * 0.75, PI * 1.45, 20, Color(1.0, 0.74, 0.42, 0.8), 2.6, true)
	# solid plated deck with cabin, tanks, crane and legs
	solid_poly_ci(ci, sc_poly(c, [Vector2(-56, 6), Vector2(42, 6), Vector2(34, 24), Vector2(-48, 24)], 0.0),
		Color(0.32, 0.35, 0.42), Color(0.78, 0.87, 1.0), hsh)
	sc_panels_ci(ci, c + Vector2(-6, 15), 0.0, Vector2(42, 7), hsh, Color(0.08, 0.1, 0.14), 5)
	for li in 4:
		var lx = c.x - 42.0 + float(li) * 26.0
		ci.draw_line(Vector2(lx, c.y + 24), Vector2(lx + 7, c.y + 44), Color(0.16, 0.18, 0.24), 6.0, true)
		ci.draw_line(Vector2(lx, c.y + 24), Vector2(lx + 7, c.y + 44), Color(0.5, 0.54, 0.62), 3.0, true)
		ci.draw_colored_polygon(sc_rect(Vector2(lx + 8, c.y + 46), Vector2(8, 3), 0.0),
			Color(0.26, 0.29, 0.36))
	solid_poly_ci(ci, sc_rect(c + Vector2(-34, -8), Vector2(17, 14), 0.0), Color(0.4, 0.43, 0.5),
		Color(0.8, 0.88, 1.0), hsh + 2)
	sc_windows_ci(ci, c + Vector2(-34, -11), 0.0, 0.0, -13.0, 13.0, hsh, Color(1.0, 0.8, 0.5))
	ci.draw_line(c + Vector2(-51, 2), c + Vector2(-17, 2), Color(0.95, 0.76, 0.2), 3.4, true)
	for ti in 2:
		var tc = c + Vector2(24 + ti * 15, -4)
		ci.draw_circle(tc, 9.5, Color(0.14, 0.16, 0.2))
		ci.draw_circle(tc, 8.5, Color(0.48, 0.51, 0.58))
		ci.draw_circle(tc + Vector2(-2.5, -2.5), 5.0, Color(0.66, 0.7, 0.78))
		ci.draw_arc(tc, 8.5, PI * 0.7, PI * 1.6, 16, Color(0.82, 0.89, 1.0), 2.0, true)
	ci.draw_line(c + Vector2(-8, 6), c + Vector2(6, -54), Color(0.16, 0.18, 0.24), 7.0, true)
	ci.draw_line(c + Vector2(24, 6), c + Vector2(6, -54), Color(0.16, 0.18, 0.24), 7.0, true)
	ci.draw_line(c + Vector2(-8, 6), c + Vector2(6, -54), Color(0.62, 0.66, 0.74), 3.6, true)
	ci.draw_line(c + Vector2(24, 6), c + Vector2(6, -54), Color(0.62, 0.66, 0.74), 3.6, true)
	for cseg in 3:
		var cy = -12.0 - float(cseg) * 15.0
		ci.draw_line(c + Vector2(-2 + cseg * 2, cy), c + Vector2(18 - cseg * 3, cy), Color(0.54, 0.58, 0.66), 2.6, true)
	var bit = c + Vector2(16, 4) + Vector2(sin(time * 22.0 + float(hsh)) * 2.0, 0)
	ci.draw_line(c + Vector2(6, -46), bit, Color(0.55, 0.58, 0.62), 5.0, true)
	ci.draw_line(c + Vector2(6, -46), bit, Color(0.95, 0.96, 0.98), 2.4, true)
	solid_poly_ci(ci, sc_poly(bit, [Vector2(-6, -8), Vector2(7, -4), Vector2(2, 9), Vector2(-5, 5)], 0.4),
		Color(0.62, 0.66, 0.7), Color(1, 1, 1), hsh + 4)
	if int(time * 6.0 + float(hsh)) % 2 == 0:
		ci.draw_circle(bit + Vector2(side * 9.0, 9.0), 2.4, Color(1.0, 0.82, 0.45))
		ci.draw_circle(bit + Vector2(side * 15.0, 4.0), 1.7, Color(1.0, 0.68, 0.34))
	var lamp_on = int(time * 1.6 + float(hsh % 4)) % 2 == 0
	if lamp_on:
		glow_disc(ci, c + Vector2(6, -58), 15.0, ORANGE, 0.55)
	ci.draw_circle(c + Vector2(6, -58), 4.6, Color(0.16, 0.11, 0.08))
	ci.draw_circle(c + Vector2(6, -58), 3.4, ORANGE if lamp_on else Color(0.5, 0.27, 0.15))
	var da = time * 0.9 + float(hsh)
	var dp = c + Vector2(cos(da) * 62.0, sin(da) * 21.0 - 20.0)
	solid_poly_ci(ci, sc_poly(dp, [Vector2(-9, 0), Vector2(-3, -6), Vector2(8, -4), Vector2(11, 2),
		Vector2(2, 6), Vector2(-7, 5)], da * 0.3), Color(0.38, 0.41, 0.48), Color(0.8, 0.88, 1.0), hsh + 6)
	ci.draw_circle(dp, 2.6, Color(1.0, 0.88, 0.58))
	ci.draw_arc(dp, 12.0, da, da + PI * 1.3, 18, Color(0.78, 0.87, 1.0, 0.6), 1.8, true)
	# work-drone spotlight on the drill point (artificial pool)
	draw_light_cone_ci(ci, dp + Vector2(0, 5), bit + Vector2(side * 6.0, 8.0), 17.0, Color(1.0, 0.72, 0.38), 0.16)


func draw_warning_buoy_ci(ci, c: Vector2, side: float, hsh: int) -> void:
	var cable = PackedVector2Array()
	for cseg in 8:
		var ct = float(cseg) / 7.0
		cable.append(c + Vector2(sin(ct * 4.0 + time * 0.7 + float(hsh)) * 10.0, 18.0 + ct * 98.0))
	ci.draw_polyline(cable, Color(0.12, 0.14, 0.18), 3.8, true)
	ci.draw_polyline(cable, Color(0.52, 0.56, 0.64), 1.8, true)
	var bob = sin(time * 1.3 + float(hsh)) * 4.0
	var bc = c + Vector2(0, bob)
	# solid faceted buoy hull: lit face, shadow face, plated equator band
	solid_poly_ci(ci, PackedVector2Array([bc + Vector2(0, -27), bc + Vector2(19, 0),
		bc + Vector2(0, 27), bc + Vector2(-19, 0)]), Color(0.58, 0.36, 0.2),
		Color(0.82, 0.89, 1.0), hsh)
	ci.draw_colored_polygon(PackedVector2Array([bc + Vector2(0, -27), bc + Vector2(0, 27),
		bc + Vector2(-19, 0)]), Color(0.72, 0.46, 0.27))
	ci.draw_colored_polygon(PackedVector2Array([bc + Vector2(0, -27), bc + Vector2(19, 0),
		bc + Vector2(0, 27)]), Color(0.4, 0.26, 0.16))
	ci.draw_line(bc + Vector2(0, -27), bc + Vector2(0, 27), Color(0.2, 0.12, 0.07), 2.0, true)
	solid_poly_ci(ci, sc_rect(bc, Vector2(19, 6), 0.0), Color(0.3, 0.28, 0.3), Color(0.82, 0.89, 1.0), hsh + 2)
	for si in 4:
		var sx = -14.0 + float(si) * 9.0
		ci.draw_line(bc + Vector2(sx, 5), bc + Vector2(sx + 6, -5), Color(0.97, 0.78, 0.2), 3.6, true)
	for fi in [-1.0, 1.0]:
		solid_poly_ci(ci, sc_poly(bc + Vector2(fi * 20, 8), [Vector2(0, -8), Vector2(fi * 13, 2),
			Vector2(0, 10)], 0.0), Color(0.46, 0.32, 0.22), Color(0.82, 0.89, 1.0), hsh + int(fi))
	sc_marks_ci(ci, bc, 0.0, hsh + 8, Vector2(11, 16), Color(0.36, 0.2, 0.1), Color(0.78, 0.82, 0.9), 7)
	ci.draw_line(bc + Vector2(0, -27), bc + Vector2(0, -36), Color(0.3, 0.2, 0.13), 4.0, true)
	var blink = int(time * 1.8 + float(hsh % 3)) % 2 == 0
	if blink:
		glow_disc(ci, bc + Vector2(0, -40), 18.0, RED, 0.6)
		ci.draw_arc(bc, 34.0 + fmod(time * 26.0 + float(hsh * 7), 26.0), 0, TAU, 28,
			Color(1.0, 0.45, 0.3, 0.32), 1.8, true)
	ci.draw_circle(bc + Vector2(0, -40), 5.0, Color(0.16, 0.1, 0.1))
	ci.draw_circle(bc + Vector2(0, -40), 3.8, RED if blink else Color(0.48, 0.16, 0.18))
	ci.draw_circle(bc + Vector2(-1.2, -41.4), 1.3, Color(1, 1, 1, 0.9))
	text_ci(ci, "KEEP CLEAR", bc + Vector2(-45, 48), 10, Color(0.85, 0.9, 1.0),
		HORIZONTAL_ALIGNMENT_CENTER, 90.0)


func draw_crystal_rock_ci(ci, c: Vector2, side: float, hsh: int) -> void:
	draw_asteroid_procedural_ci(ci, c, 36.0, hsh % 14)
	# solid faceted crystals: dark face, lit face, white edge, inner core
	for ki in 5:
		var ka = -PI * 0.5 + (float(ki) - 2.0) * 0.34 + side * 0.2
		var base = c + Vector2.from_angle(ka) * 14.0
		var tip = c + Vector2.from_angle(ka) * (48.0 + float((hsh + ki * 7) % 20))
		var perp = Vector2.from_angle(ka + PI * 0.5) * 7.5
		var kcol = Color(0.2, 0.78, 0.88) if ki % 2 == 0 else Color(0.9, 0.42, 0.72)
		solid_poly_ci(ci, PackedVector2Array([base - perp, tip, base + perp]), kcol,
			Color(1, 1, 1), hsh + ki)
		ci.draw_colored_polygon(PackedVector2Array([base, tip, base - perp]), kcol.lightened(0.38))
		ci.draw_colored_polygon(PackedVector2Array([base, tip, base + perp]), kcol.darkened(0.3))
		ci.draw_line(base, tip, Color(1, 1, 1, 0.92), 2.0, true)
		ci.draw_line(base - perp * 0.55, tip.lerp(base, 0.3), Color(1, 1, 1, 0.45), 1.2, true)
		if ki % 2 == 0:
			glow_disc(ci, tip, 12.0, kcol, 0.4 + 0.2 * sin(time * 2.4 + float(ki + hsh)))


func draw_deck_wreck_ci(ci, c: Vector2, side: float, hsh: int) -> void:
	var rot = side * 0.22
	var hull = sc_poly(c, [Vector2(-82, -21), Vector2(50, -28), Vector2(88, -7),
		Vector2(62, 17), Vector2(-42, 24), Vector2(-88, 7)], rot)
	solid_poly_ci(ci, hull, Color(0.34, 0.46, 0.48), Color(0.6, 0.94, 0.9), hsh)
	solid_poly_ci(ci, sc_rect(c + Vector2(-24, -34).rotated(rot), Vector2(30, 11), rot),
		Color(0.42, 0.54, 0.55), Color(0.65, 0.95, 0.92), hsh + 2)
	sc_windows_ci(ci, c + Vector2(-24, -34).rotated(rot), rot, 0.0, -24.0, 24.0, hsh, Color(0.7, 0.96, 0.94))
	solid_poly_ci(ci, sc_rect(c + Vector2(30, -30).rotated(rot), Vector2(16, 9), rot),
		Color(0.58, 0.38, 0.23), Color(0.95, 0.68, 0.4), hsh + 4)
	sc_panels_ci(ci, c, rot, Vector2(66, 17), hsh, Color(0.1, 0.17, 0.19), 6)
	sc_windows_ci(ci, c, rot, -13.0, -68.0, 52.0, hsh, Color(1.0, 0.78, 0.45))
	sc_windows_ci(ci, c, rot, 7.0, -60.0, 44.0, hsh + 3, Color(0.65, 0.95, 0.92))
	sc_marks_ci(ci, c, rot, hsh + 21, Vector2(64, 15), Color(0.52, 0.32, 0.18), Color(0.6, 0.72, 0.7), 12)
	ci.draw_line(c + Vector2(-76, 16).rotated(rot), c + Vector2(56, 9).rotated(rot),
		Color(0.2, 0.82, 0.78), 5.0, true)
	# torn bow: solid exposed deck layers glowing from inside
	for ti in 4:
		var ty = -20.0 + float(ti) * 11.0
		var deck_pts = sc_poly(c, [Vector2(56, ty), Vector2(86 - ti * 5, ty + 4),
			Vector2(80 - ti * 4, ty + 9), Vector2(54, ty + 8)], rot)
		solid_poly_ci(ci, deck_pts, Color(0.48, 0.34, 0.2) if ti % 2 == 0 else Color(0.36, 0.46, 0.47),
			Color(0.95, 0.78, 0.5), hsh + ti)
	ci.draw_line(c + Vector2(60, -18).rotated(rot), c + Vector2(78, 14).rotated(rot),
		Color(1.0, 0.72, 0.36), 3.0, true)
	sc_frost_ci(ci, c, rot, hsh + 9, Vector2(58, 14), 4)
	if quality < 2:
		for si in 4:
			var st = fmod(time * 0.9 + lvl_hash(hsh + si * 31), 1.0)
			var sp = c + Vector2(72, -8).rotated(rot) + Vector2(side * st * 30.0, st * st * 64.0)
			ci.draw_circle(sp, 1.8 * (1.0 - st) + 0.6, Color(1.0, 0.82, 0.45, 0.9 * (1.0 - st)))
	text_ci(ci, "HELION CLAIM", c + Vector2(-50, 44), 10, Color(0.66, 0.94, 0.92),
		HORIZONTAL_ALIGNMENT_CENTER, 100.0)


func draw_container_stack_ci(ci, c: Vector2, side: float, hsh: int) -> void:
	var palette = [Color(0.62, 0.38, 0.2), Color(0.26, 0.5, 0.52), Color(0.68, 0.5, 0.22),
		Color(0.34, 0.44, 0.58)]
	for pi in 4:
		var px = float(pi % 2) * 56.0 - 28.0
		var py = float(pi / 2) * 37.0 - 18.0
		var prot = side * (0.08 + float(pi) * 0.05)
		var pp = c + Vector2(px, py)
		var bcol = palette[(pi + hsh) % 4]
		solid_poly_ci(ci, sc_rect(pp, Vector2(27, 17), prot), bcol, Color(0.72, 0.95, 0.93), hsh + pi * 3)
		for ri in 6:
			var rx = -20.0 + float(ri) * 8.0
			ci.draw_line(pp + Vector2(rx, -15).rotated(prot), pp + Vector2(rx, 15).rotated(prot),
				Color(0, 0, 0, 0.42), 2.8, true)
			ci.draw_line(pp + Vector2(rx + 2.6, -15).rotated(prot), pp + Vector2(rx + 2.6, 15).rotated(prot),
				Color(1, 1, 1, 0.26), 1.4, true)
		# door end: frame, hinges, locking bars
		ci.draw_colored_polygon(sc_rect(pp + Vector2(18, 0).rotated(prot), Vector2(7, 14), prot),
			bcol.darkened(0.32))
		for lb in [-4.0, 3.0]:
			ci.draw_line(pp + Vector2(18 + lb, -13).rotated(prot), pp + Vector2(18 + lb, 13).rotated(prot),
				Color(0.78, 0.82, 0.84), 2.2, true)
		for corner in [Vector2(-25, -15), Vector2(25, -15), Vector2(25, 15), Vector2(-25, 15)]:
			ci.draw_colored_polygon(sc_rect(pp + corner.rotated(prot), Vector2(3.4, 3.4), prot),
				Color(0.14, 0.16, 0.19))
		sc_marks_ci(ci, pp, prot, hsh + pi * 11, Vector2(20, 12), Color(0.36, 0.22, 0.13),
			Color(0.82, 0.86, 0.84), 6)
		# solid frost cap on top edge
		var frost_top = sc_poly(pp, [Vector2(-27, -17), Vector2(27, -17), Vector2(22, -12),
			Vector2(8, -15), Vector2(-6, -11), Vector2(-19, -14)], prot)
		ci.draw_colored_polygon(frost_top, Color(0.88, 0.95, 0.97))
	text_ci(ci, "07", c + Vector2(-56, 4), 14, Color(0.97, 0.93, 0.84),
		HORIZONTAL_ALIGNMENT_CENTER, 40.0)
	var cable = PackedVector2Array()
	for cseg in 8:
		var ct = float(cseg) / 7.0
		cable.append(c + Vector2(side * ct * 112.0, -34.0 - ct * 42.0 +
			sin(ct * 5.0 + time * 0.8 + float(hsh)) * 8.0))
	ci.draw_polyline(cable, Color(0.14, 0.18, 0.2), 3.8, true)
	ci.draw_polyline(cable, Color(0.6, 0.72, 0.72), 1.8, true)


func draw_frozen_shuttle_ci(ci, c: Vector2, side: float, hsh: int) -> void:
	var rot = side * (0.7 + lvl_hash(hsh) * 0.5)
	for boom in [-1.0, 1.0]:
		var bp = c + Vector2(0, boom * 18).rotated(rot)
		var pts = sc_poly(bp, [Vector2(-48, -8), Vector2(24, -10), Vector2(52, 0),
			Vector2(24, 10), Vector2(-48, 8)], rot)
		solid_poly_ci(ci, pts, Color(0.4, 0.54, 0.57), Color(0.68, 0.96, 0.94), hsh + int(boom))
		sc_panels_ci(ci, bp, rot, Vector2(34, 6), hsh, Color(0.13, 0.2, 0.22), 4)
		sc_windows_ci(ci, bp, rot, -2.0, -34.0, 30.0, hsh + int(boom), Color(0.7, 0.96, 0.94))
		var ep = bp + Vector2(-54, 0).rotated(rot)
		solid_poly_ci(ci, sc_poly(ep, [Vector2(6, -6), Vector2(-10, -8), Vector2(-13, 0),
			Vector2(-10, 8), Vector2(6, 6)], rot), Color(0.28, 0.38, 0.41), Color(0.6, 0.92, 0.9), hsh + 3)
		ci.draw_circle(ep + Vector2(-11, 0).rotated(rot), 3.8, Color(0.05, 0.07, 0.09))
	var cab = sc_poly(c, [Vector2(-18, -22), Vector2(12, -22), Vector2(22, 0),
		Vector2(14, 22), Vector2(-12, 22), Vector2(-22, 0)], rot)
	solid_poly_ci(ci, cab, Color(0.47, 0.6, 0.62), Color(0.72, 0.97, 0.95), hsh + 5)
	# cockpit glass, solid with highlight streak
	var glass = sc_poly(c, [Vector2(2, -13), Vector2(16, -5), Vector2(16, 7), Vector2(2, 13)], rot)
	ci.draw_colored_polygon(glass, Color(0.12, 0.32, 0.42))
	ci.draw_colored_polygon(sc_scaled(glass, 0.62, Vector2(-2, -3)), Color(0.45, 0.78, 0.88))
	ci.draw_line(c + Vector2(4, -10).rotated(rot), c + Vector2(13, 4).rotated(rot),
		Color(1, 1, 1, 0.85), 2.0, true)
	sc_marks_ci(ci, c, rot, hsh + 13, Vector2(16, 16), Color(0.5, 0.33, 0.2), Color(0.7, 0.8, 0.8), 7)
	sc_frost_ci(ci, c, rot, hsh + 17, Vector2(26, 20), 5)
	# solid faceted ice spikes
	for ii in 4:
		var ia = rot + float(ii) * 1.5 + 0.4
		var ib = c + Vector2.from_angle(ia) * 22.0
		var it = c + Vector2.from_angle(ia) * 44.0
		var ip = Vector2.from_angle(ia + PI * 0.5) * 5.0
		solid_poly_ci(ci, PackedVector2Array([ib - ip, it, ib + ip]), Color(0.62, 0.85, 0.92),
			Color(1, 1, 1), hsh + ii)
		ci.draw_colored_polygon(PackedVector2Array([ib, it, ib - ip]), Color(0.86, 0.96, 0.99))
	var dying = 0.3 + 0.65 * pow(0.5 + 0.5 * sin(time * 0.9 + float(hsh)), 3.0)
	ci.draw_circle(c + Vector2(34, 0).rotated(rot), 4.2, Color(0.14, 0.16, 0.18))
	ci.draw_circle(c + Vector2(34, 0).rotated(rot), 2.9, Color(1.0, 0.8, 0.45, dying))


func draw_near_debris(y0: float, y1: float) -> void:
	# Painted tumbling rocks just outside the rails: near parallax layer.
	# Natural clustered scatter (Dec 24 linear-debris fix): each world
	# band holds 0-3 rocks at hash-jittered spots with wide size spread
	# and real gaps -- never one-per-row linear spacing.
	var row = int(floorf(y0 / 150.0)) - 1
	while row < int(floorf(y1 / 150.0)) + 2:
		for side in [-1.0, 1.0]:
			var band = row * 2 + (1 if side > 0.0 else 0)
			var count = int(scatter01(band, 101) * 3.6) # 0..3, gaps included
			for j in count:
				var seed_i = band * 4 + j
				var y = float(row) * 150.0 + scatter01(seed_i, 103) * 190.0 - 20.0
				var x = WORLD_CX + side * (corridor_half(y) + 16.0 + scatter01(seed_i, 107) * 64.0)
				var r = 4.0 + pow(scatter01(seed_i, 109), 1.6) * 15.0
				var rot = scatter01(seed_i, 113) * TAU + time * (0.1 + scatter01(seed_i, 127) * 0.35) * (1.0 if scatter01(seed_i, 131) > 0.5 else -1.0)
				var rock = "asteroid" + str(1 + int(scatter01(seed_i, 137) * 2.99))
				if sprites.has(rock):
					var tint = Color(0.55, 0.66, 0.72) if selected_stage == 1 else Color(0.58, 0.64, 0.82)
					tint = tint.lerp(Color.WHITE, scatter01(seed_i, 139) * 0.25)
					draw_sprite(rock, Vector2(x, y), rot - PI / 2.0, r * 2.9, tint, shake_offset - cam)
				else:
					var pts = PackedVector2Array()
					for k in 7:
						var a = rot + TAU * float(k) / 7.0
						pts.append(Vector2(x, y) + Vector2.from_angle(a) * r * (0.62 + scatter01(seed_i * 8 + k, 149) * 0.6))
					var fill = Color(0.42, 0.56, 0.58) if selected_stage == 1 else Color(0.4, 0.42, 0.46)
					var rim = Color(0.6, 0.96, 0.92) if selected_stage == 1 else Color(0.78, 0.87, 1.0)
					solid_poly(pts, fill, rim, seed_i)
		row += 1
	# dust-lane speckles hugging the margins (hash scatter, varied count)
	if quality < 2:
		var lane = int(floorf(y0 / 110.0)) - 1
		while lane < int(floorf(y1 / 110.0)) + 2:
			for side2 in [-1.0, 1.0]:
				var band2 = lane * 2 + (1 if side2 > 0.0 else 0)
				var speckles = 2 + int(scatter01(band2, 151) * 5.0)
				for sp in speckles:
					var seed2 = band2 * 8 + sp
					var sy = float(lane) * 110.0 + scatter01(seed2, 157) * 130.0 - 10.0
					var sx = WORLD_CX + side2 * (corridor_half(sy) + 10.0 + scatter01(seed2, 163) * 72.0)
					var scol = Color(0.55, 0.85, 0.82, 0.28 + scatter01(seed2, 167) * 0.3) if selected_stage == 1 else Color(0.72, 0.82, 1.0, 0.24 + scatter01(seed2, 167) * 0.28)
					draw_circle(Vector2(sx, sy), 0.7 + scatter01(seed2, 173) * 1.9, scol)
			lane += 1


func draw_rail_detail(y0: float, y1: float) -> void:
	# Solid pylon plates, hazard tabs, edge lights, sector signage.
	var accent = Color(0.25, 0.95, 0.84) if selected_stage == 1 else Color(1.0, 0.62, 0.28)
	var plate_col = Color(0.22, 0.34, 0.36) if selected_stage == 1 else Color(0.28, 0.32, 0.4)
	var post = floorf(y0 / 108.0) * 108.0
	while post < y1:
		for side in [-1.0, 1.0]:
			var px = WORLD_CX + side * (corridor_half(post + 54.0) + 11.0)
			var pc = Vector2(px, post + 54.0)
			solid_poly(sc_rect(pc, Vector2(9, 17), 0.0), plate_col, accent, int(post / 108.0))
			draw_line(pc + Vector2(-6, -6), pc + Vector2(6, -6), Color(0, 0, 0, 0.45), 2.0, true)
			draw_line(pc + Vector2(-6, 3), pc + Vector2(6, 3), Color(0, 0, 0, 0.45), 2.0, true)
			for bolt in [Vector2(-5, -13), Vector2(5, -13), Vector2(-5, 13), Vector2(5, 13)]:
				draw_circle(pc + bolt, 1.9, Color(0.06, 0.07, 0.1))
				draw_circle(pc + bolt + Vector2(-0.6, -0.6), 0.9, Color(0.88, 0.92, 0.96, 0.85))
			var idx = int(post / 108.0)
			if idx % 3 == 0:
				for hi in 3:
					var hy = -9.0 + float(hi) * 9.0
					draw_line(pc + Vector2(-7, hy + 5), pc + Vector2(7, hy - 2),
						Color(0.96, 0.77, 0.2), 3.2, true)
			var lit = int(time * 2.0 + float(idx) + (0.0 if side > 0.0 else 1.0)) % 2 == 0
			draw_circle(Vector2(px, post + 32.0), 4.0, Color(0.08, 0.1, 0.13))
			if lit and selected_stage == 0 and quality < 2:
				glow_disc(self, Vector2(px, post + 32.0), 17.0, accent, 0.3)
			draw_circle(Vector2(px, post + 32.0), 2.9, Color(accent, 0.98) if lit else Color(accent, 0.35))
		post += 108.0
	var sec = int(floorf(y0 / 540.0)) - 1
	while sec < int(floorf(y1 / 540.0)) + 2:
		var sy = float(sec) * 540.0 + 270.0
		if sy > -80.0 and sy < WORLD_H + 80.0:
			var side3 = 1.0 if sec % 2 == 0 else -1.0
			var sx = WORLD_CX + side3 * (corridor_half(sy) + 40.0)
			if sprites.has("prop_sign"):
				draw_texture_rect(sprites["prop_sign"], Rect2(sx - 42, sy - 21, 84, 42), false, Color(0.75, 0.82, 0.95))
			else:
				solid_poly(sc_rect(Vector2(sx, sy), Vector2(38, 20), 0.0),
					Color(0.16, 0.26, 0.28) if selected_stage == 1 else Color(0.2, 0.24, 0.32),
					accent, sec * 3)
			draw_rect(Rect2(sx - 38, sy - 18, 76, 36), Color(0, 0, 0, 0.45))
			draw_rect(Rect2(sx - 34, sy - 16, 68, 32), Color(accent, 0.85), false, 1.8)
			for bolt2 in [Vector2(-33, -15), Vector2(33, -15), Vector2(-33, 15), Vector2(33, 15)]:
				draw_circle(Vector2(sx, sy) + bolt2, 2.0, Color(0.07, 0.09, 0.11))
			var zone_name = "FLEET" if selected_stage == 1 else "BELT"
			text(zone_name + " " + str(absi(sec) % 9 + 1).pad_zeros(2),
				Vector2(sx - 34.0, sy + 1.0), 12, Color(accent, 0.98),
				HORIZONTAL_ALIGNMENT_CENTER, 68.0)
			text("PLANETFALL", Vector2(sx - 34.0, sy + 13.0), 8,
				Color(0.88, 0.92, 0.96, 0.8), HORIZONTAL_ALIGNMENT_CENTER, 68.0)
		sec += 1


func draw_scenery_overlay_ci(ci, c: Vector2, side: float, hsh: int, r: float, stage: int = -1) -> void:
	if (selected_stage if stage < 0 else stage) == 1:
		sc_frost_ci(ci, c, side * 0.4, hsh + 3, Vector2(r * 0.7, r * 0.5), 3)
		# faction graffiti stripe with paint drips, solid paint
		ci.draw_line(c + Vector2(-r, r * 0.5), c + Vector2(r, r * 0.2), Color(0.92, 0.5, 0.2), 5.0, true)
		ci.draw_line(c + Vector2(-r, r * 0.5), c + Vector2(r, r * 0.2), Color(1.0, 0.72, 0.36), 2.0, true)
		for di in 4:
			var dx = -r * 0.7 + float(di) * r * 0.45
			var dy = r * 0.44 - float(di) * r * 0.07
			ci.draw_line(c + Vector2(dx, dy), c + Vector2(dx, dy + 9.0 + float(di % 2) * 6.0),
				Color(0.92, 0.5, 0.2, 0.85), 2.6, true)
		if hsh % 5 == 0 and quality < 2:
			for si in 3:
				var st = fmod(time * 1.3 + lvl_hash(hsh + si * 17), 1.0)
				var sp = c + Vector2(side * r * 0.6, -r * 0.4) + Vector2(side * st * 16.0, st * st * 42.0)
				ci.draw_circle(sp, 1.6 * (1.0 - st) + 0.5, Color(0.65, 0.98, 0.95, 0.9 * (1.0 - st)))
	else:
		# small solid crystal shards embedded in the margin rock
		for gi in 3:
			var ga = float(hsh + gi * 2) * 1.31
			var gp = c + Vector2.from_angle(ga) * r * 0.68
			var gcol = Color(0.24, 0.82, 0.9) if gi % 2 == 0 else Color(0.92, 0.46, 0.76)
			var tip = gp + Vector2.from_angle(ga) * 13.0
			var perp = Vector2.from_angle(ga + PI * 0.5) * 4.2
			solid_poly_ci(ci, PackedVector2Array([gp - perp, tip, gp + perp]), gcol, Color(1, 1, 1), hsh + gi)
			ci.draw_line(gp, tip, Color(1, 1, 1, 0.9), 1.4, true)
			if gi == 0:
				glow_disc(ci, tip, 10.0, gcol, 0.35 + 0.2 * sin(time * 2.2 + float(hsh)))
		ci.draw_arc(c, r * 1.04, PI * 0.15, PI * 0.85, 22, Color(0.75, 0.85, 1.0, 0.6), 2.4, true)


func draw_hero(pos: Vector2, angle: float, tint: Color, scale_f: float = 0.8, ship_id: String = "") -> void:
	var ship = ship_def(ship_id if ship_id != "" else str(player.get("ship_id", selected_ship)))
	var base = shake_offset - cam
	if state in ["title", "options", "stages", "ships", "intro", "meta", "records"]:
		base = shake_offset
	var ship_tint: Color = ship.tint
	var vtint = Color(tint.r * ship_tint.r, tint.g * ship_tint.g, tint.b * ship_tint.b, tint.a)
	if ship.id == "wraith" and state in ["playing", "boss", "warning"] and float(player.get("cloak_t", 0.0)) > 0.0:
		vtint.a *= 0.45
	if sprites.has("ship_" + str(ship.id)):
		# Painted hull per ship (Dec 24 art SOP) — no tinted-clone + flat
		# overlay polygons. Exhaust + nav glow stay as FX.
		for side in [-1.0, 1.0]:
			draw_exhaust(pos, angle, scale_f, scale_f, Vector2(-33, side * 13), 30.0, 3.4,
				Color(0.55, 0.78, 1.0), tint)
		var hpos2 = pos
		var htint2 = tint
		if state not in ["title", "options", "stages", "ships", "meta", "records"] and any_overclock():
			hpos2 += Vector2(randf_range(-1.6, 1.6), randf_range(-1.6, 1.6))
			htint2 = tint.lerp(Color(1.25, 0.85, 0.6, tint.a), randf_range(0.1, 0.4))
		var len_f = {"bastion": 1.18, "carrier": 1.12, "lancer": 1.08,
			"glasswing": 1.06, "pyre": 1.08, "wraith": 1.1}.get(str(ship.id), 1.0)
		draw_sprite("ship_" + str(ship.id), hpos2, angle, 80.0 * scale_f / 0.8 * len_f, htint2, base)
		return
	if sprites.has("hero"):
		# exhaust plumes behind booms (sprite has no flame)
		for side in [-1.0, 1.0]:
			draw_exhaust(pos, angle, scale_f * float(ship.sx), scale_f * float(ship.sy), Vector2(-33, side * 13), 30.0, 3.4,
				Color(0.55, 0.78, 1.0), vtint)
		var hpos = pos
		var htint = vtint
		if state not in ["title", "options", "stages", "ships", "meta", "records"] and any_overclock():
			hpos += Vector2(randf_range(-1.6, 1.6), randf_range(-1.6, 1.6))
			htint = vtint.lerp(Color(1.25, 0.85, 0.6, vtint.a), randf_range(0.1, 0.4))
		draw_sprite_scaled("hero", hpos, angle, 80.0 * scale_f / 0.8, htint, base, float(ship.sx), float(ship.sy))
		draw_ship_overlay(hpos, angle, vtint, scale_f, ship)
		# nav lights at fin tips
		var phase = int(time * 1000.0 / 420.0) % 2
		var lp = hp_pt(Vector2(-30, -25.6), pos, angle, scale_f, scale_f)
		var rp = hp_pt(Vector2(-30, 25.6), pos, angle, scale_f, scale_f)
		draw_circle(lp, 2.2, tinted(RED if phase == 0 else Color(0.36, 0.07, 0.14), tint))
		draw_circle(rp, 2.2, tinted(GREEN if phase != 0 else Color(0.07, 0.23, 0.14), tint))
		return
	draw_hero_procedural(pos, angle, vtint, scale_f)
	draw_ship_overlay(pos, angle, vtint, scale_f, ship)


func draw_ship_overlay(pos: Vector2, angle: float, tint: Color, scale_f: float, ship: Dictionary) -> void:
	# Distinct silhouette add-ons over the painted hero sprite: spear, armor
	# plates, crescent wings, carrier pods, furnace fins, cargo scoops, crystal wings.
	var sx = scale_f * float(ship.sx)
	var sy = scale_f * float(ship.sy)
	match ship.id:
		"lancer":
			hp_poly([Vector2(58, 0), Vector2(34, -4), Vector2(38, 0), Vector2(34, 4)], pos, angle, sx, sy, CYAN, 1.6, INK)
			for side in [-1.0, 1.0]:
				hp_poly([Vector2(8, side * 10), Vector2(-30, side * 30), Vector2(-38, side * 28), Vector2(-12, side * 8)], pos, angle, sx, sy, Color(0.35, 0.65, 1.0, tint.a), 1.6, INK)
		"bastion":
			for side in [-1.0, 1.0]:
				hp_poly([Vector2(24, side * 8), Vector2(4, side * 30), Vector2(-28, side * 30), Vector2(-34, side * 10)], pos, angle, sx, sy, Color(0.95, 0.78, 0.38, 0.92 * tint.a), 2.0, INK)
				hp_poly([Vector2(12, side * 14), Vector2(-2, side * 26), Vector2(-22, side * 24), Vector2(-18, side * 12)], pos, angle, sx, sy, Color(0.72, 0.58, 0.3, tint.a), 1.4, INK)
			draw_arc(pos, 42.0 * scale_f, time * 1.4, time * 1.4 + TAU * 0.82, 36, Color(GOLD, 0.55 * tint.a), 2.4, true)
		"wraith":
			for side in [-1.0, 1.0]:
				hp_poly([Vector2(18, side * 7), Vector2(-6, side * 34), Vector2(-34, side * 38), Vector2(-24, side * 12), Vector2(-2, side * 8)], pos, angle, sx, sy, Color(0.42, 0.25, 0.72, 0.88 * tint.a), 1.6, INK)
			draw_circle(hp_pt(Vector2(8, 0), pos, angle, sx, sy), 5.0 * scale_f, Color(0.85, 0.65, 1.0, tint.a))
		"carrier":
			for side in [-1.0, 1.0]:
				hp_poly([Vector2(16, side * 22), Vector2(-24, side * 26), Vector2(-34, side * 18), Vector2(-18, side * 12), Vector2(12, side * 13)], pos, angle, sx, sy, Color(0.25, 0.72, 0.68, tint.a), 1.8, INK)
				draw_circle(hp_pt(Vector2(-4, side * 20), pos, angle, sx, sy), 4.5 * scale_f, Color(GREEN, tint.a))
			draw_arc(pos, 46.0 * scale_f, -time * 2.0, -time * 2.0 + TAU * 0.7, 36, Color(GREEN, 0.5 * tint.a), 2.0, true)
		"pyre":
			for side in [-1.0, 1.0]:
				hp_poly([Vector2(2, side * 9), Vector2(-28, side * 32), Vector2(-40, side * 24), Vector2(-20, side * 7)], pos, angle, sx, sy, Color(1.0, 0.42, 0.16, tint.a), 1.7, INK)
			draw_circle(hp_pt(Vector2(-2, 0), pos, angle, sx, sy), 8.0 * scale_f, Color(2.2, 0.9, 0.3, tint.a))
			draw_circle(hp_pt(Vector2(-2, 0), pos, angle, sx, sy), 4.0 * scale_f, Color(1, 1, 1, tint.a))
		"scavenger_ship":
			for side in [-1.0, 1.0]:
				hp_poly([Vector2(22, side * 16), Vector2(-18, side * 28), Vector2(-36, side * 20), Vector2(-24, side * 10)], pos, angle, sx, sy, Color(0.48, 0.72, 0.34, tint.a), 1.7, INK)
				hp_rect(-16, side * 18 - 4, 18, 8, pos, angle, sx, sy, Color(0.72, 0.55, 0.28, tint.a), 1.3, INK)
			hp_poly([Vector2(48, -12), Vector2(36, 0), Vector2(48, 12), Vector2(42, 0)], pos, angle, sx, sy, Color(0.65, 0.9, 0.45, tint.a), 1.5, INK)
		"glasswing":
			for side in [-1.0, 1.0]:
				hp_poly([Vector2(16, side * 6), Vector2(-12, side * 42), Vector2(-30, side * 36), Vector2(-8, side * 8)], pos, angle, sx, sy, Color(0.65, 0.95, 1.0, 0.55 * tint.a), 1.6, Color(1, 1, 1, tint.a))
				hp_poly([Vector2(2, side * 8), Vector2(-24, side * 30), Vector2(-34, side * 22), Vector2(-14, side * 7)], pos, angle, sx, sy, Color(0.85, 0.65, 1.0, 0.42 * tint.a), 1.2, Color(1, 1, 1, tint.a))
			draw_circle(hp_pt(Vector2(12, 0), pos, angle, sx, sy), 4.0 * scale_f, Color(1.6, 2.0, 2.2, tint.a))



# --- Menu presentation (Dec 23): slick dystopian space-anime chrome ---
# Nebula shows through a lighter veil; gold/cyan hairlines, corner brackets,
# drifting shards and diagonal speed-lines tie every menu to the game art.
# --- Signature detail language (Dec 23 detail pass) -------------------------
# Slick space-UI chrome in the ship-art form: ink outlines, panel lines,
# rivets, hatch, rim-lit edges, layered glow, ember/fragment motifs,
# gold hairlines + cyan brackets, Japanese stencil accents. All positions
# seeded/deterministic; scenery lives in margins, never over text.

func detail_hash(i: int) -> float:
	return fmod(sin(float(i) * 127.1 + 311.7) * 43758.5453, 1.0)


func detail_rivets(r: Rect2, col: Color) -> void:
	var pts = [r.position + Vector2(7, 7), r.position + Vector2(r.size.x - 7, 7),
		r.position + Vector2(7, r.size.y - 7), r.position + Vector2(r.size.x - 7, r.size.y - 7)]
	for p in pts:
		draw_circle(p, 2.1, Color(col, 0.75))
		draw_circle(p + Vector2(-0.6, -0.6), 0.8, Color(1, 1, 1, 0.8))


func detail_hazard(pos: Vector2, length: float, col: Color) -> void:
	var n = int(length / 9.0)
	for i in n:
		var x = pos.x + float(i) * 9.0
		draw_line(Vector2(x, pos.y + 5.0), Vector2(x + 5.0, pos.y), Color(col, 0.8), 2.6, true)


func detail_blueprint(r: Rect2, accent: Color) -> void:
	# faint blueprint grid + diagonal hatch in two corners, inside a panel
	var gx = r.position.x + 18.0
	while gx < r.position.x + r.size.x - 8.0:
		draw_line(Vector2(gx, r.position.y + 6), Vector2(gx, r.position.y + r.size.y - 6),
			Color(accent, 0.045), 1.0)
		gx += 26.0
	var gy = r.position.y + 18.0
	while gy < r.position.y + r.size.y - 8.0:
		draw_line(Vector2(r.position.x + 6, gy), Vector2(r.position.x + r.size.x - 6, gy),
			Color(accent, 0.045), 1.0)
		gy += 26.0
	for i in 5:
		var o = float(i) * 7.0
		draw_line(r.position + Vector2(2 + o, 30), r.position + Vector2(30, 2 + o),
			Color(accent, 0.16), 1.2, true)
		draw_line(r.position + r.size - Vector2(2 + o, 30), r.position + r.size - Vector2(30, 2 + o),
			Color(accent, 0.16), 1.2, true)


func detail_panel_chrome(r: Rect2, accent: Color, label: String) -> void:
	# beveled double frame, rivets, hazard tab, stencil label — call right
	# after the panel fill, before its text
	detail_blueprint(r, accent)
	outline_pts(self, rounded_pts(r.grow(-4.0), 10.0), Color(accent, 0.28), 1.2)
	outline_pts(self, rounded_pts(r.grow(3.0), 15.0), Color(GOLD, 0.22), 1.0)
	detail_rivets(r, accent)
	detail_hazard(r.position + Vector2(r.size.x - 58, 5), 46.0, GOLD)
	if label != "":
		text(label, r.position + Vector2(14, 15), 8, Color(accent, 0.62),
			HORIZONTAL_ALIGNMENT_LEFT, 260.0)


func detail_scanlines(r: Rect2, alpha: float) -> void:
	var y = r.position.y + 8.0
	while y < r.position.y + r.size.y - 6.0:
		draw_line(Vector2(r.position.x + 8, y), Vector2(r.position.x + r.size.x - 8, y),
			Color(0.6, 0.95, 1.0, alpha), 1.0)
		y += 7.0
	# moving hologram sweep band
	var sy = r.position.y + fmod(time * 46.0, r.size.y)
	draw_line(Vector2(r.position.x + 8, sy), Vector2(r.position.x + r.size.x - 8, sy),
		Color(CYAN, alpha * 3.2), 1.6, true)


func detail_reticle(c: Vector2, r: float, col: Color) -> void:
	for i in 4:
		var a = PI / 4.0 + float(i) * PI / 2.0 + time * 0.18
		var d = Vector2.from_angle(a)
		draw_line(c + d * (r - 7.0), c + d * r, Color(col, 0.85), 2.0, true)
		draw_line(c + d * r, c + d * r + Vector2(-d.y, d.x) * 7.0, Color(col, 0.85), 2.0, true)
	draw_arc(c, r * 0.72, time * 0.5, time * 0.5 + TAU * 0.8, 36, Color(col, 0.35), 1.4, true)


func detail_divider(y: float, x0: float, x1: float, col: Color) -> void:
	var mid = (x0 + x1) * 0.5
	draw_line(Vector2(x0, y), Vector2(mid - 16, y), Color(col, 0.55), 1.6, true)
	draw_line(Vector2(mid + 16, y), Vector2(x1, y), Color(col, 0.55), 1.6, true)
	draw_circle(Vector2(x0, y), 2.4, Color(col, 0.8))
	draw_circle(Vector2(x1, y), 2.4, Color(col, 0.8))


func detail_nebula_dust() -> void:
	pass # flat ellipse dust removed Dec 24 sweep


func detail_debris() -> void:
	# Painted rock clusters drifting through menu margins (Dec 24 art
	# SOP + linear-debris fix): clustered hash scatter, wide size
	# spread, dimmed by value -- no flat shards, no even spacing.
	for cluster in 7:
		var cx = fmod(scatter01(cluster, 191) * (W + 240.0) + time * (4.0 + scatter01(cluster, 193) * 7.0), W + 240.0) - 120.0
		var cy = scatter01(cluster, 197) * H + sin(time * 0.5 + float(cluster) * 2.3) * 7.0
		var members = 2 + int(scatter01(cluster, 199) * 3.0)
		for j in members:
			var seed_i = cluster * 5 + j
			var off = Vector2((scatter01(seed_i, 211) + scatter01(seed_i, 223) - 1.0) * 74.0,
				(scatter01(seed_i, 227) + scatter01(seed_i, 229) - 1.0) * 46.0)
			var sc = 9.0 + pow(scatter01(seed_i, 233), 1.7) * 34.0
			var rot = scatter01(seed_i, 239) * TAU + time * (0.05 + scatter01(seed_i, 241) * 0.12)
			var rock = "asteroid" + str(1 + int(scatter01(seed_i, 251) * 2.99))
			if sprites.has(rock):
				draw_sprite(rock, Vector2(cx, cy) + off, rot - PI / 2.0, sc,
					Color(0.5, 0.56, 0.72, 0.85), Vector2.ZERO)
			else:
				var pts = PackedVector2Array()
				for k in 7:
					var a = rot + TAU * float(k) / 7.0
					pts.append(Vector2(cx, cy) + off + Vector2.from_angle(a) * sc * 0.5 * (0.62 + scatter01(seed_i * 8 + k, 257) * 0.6))
				solid_poly(pts, Color(0.3, 0.38, 0.5), Color(0.75, 0.92, 1.0), seed_i)


func detail_derelict(c: Vector2, sc: float, flip: float, alpha: float) -> void:
	# Painted derelict sprite (Dec 24: title outline ship replaced) —
	# dimmed wreck art, blinking nav light stays dynamic.
	if sprites.has("prop_derelict"):
		var tint = Color(0.62, 0.7, 0.88, alpha)
		draw_sprite("prop_derelict", c, (0.12 * flip) - PI / 2.0, 210.0 * sc, tint, Vector2.ZERO)
		if fmod(time, 1.8) < 0.22:
			glow_disc(self, c + Vector2(52.0 * flip, -18.0) * sc, 10.0 * sc, RED, 0.9)
		draw_circle(c + Vector2(52.0 * flip, -18.0) * sc, 2.6 * sc, Color(1.0, 0.35, 0.3, alpha))
		return
	var hull = Color(0.045, 0.06, 0.11, alpha)
	var edge = Color(0.45, 0.75, 1.0, alpha * 0.55)
	var body = PackedVector2Array()
	for p in [Vector2(-70, -8), Vector2(-30, -20), Vector2(38, -15), Vector2(78, -3),
			Vector2(52, 8), Vector2(-8, 14), Vector2(-58, 10)]:
		body.append(c + Vector2(p.x * flip, p.y) * sc)
	ink_poly(self, body, hull, 1.6, edge)

func detail_seal(c: Vector2, r: float) -> void:
	# Painted Planetfall contract seal (Dec 24 art SOP).
	glow_disc(self, c, r * 1.5, GOLD, 0.4)
	if sprites.has("seal_planetfall"):
		var tex = sprites["seal_planetfall"]
		var ts = tex.get_size()
		var k = r * 2.3 / maxf(ts.x, ts.y)
		draw_texture_rect(tex, Rect2(c - ts * k * 0.5, ts * k), false)
		text("PLANETFALL", c + Vector2(-r, r + 16), 9, Color(GOLD, 0.85),
			HORIZONTAL_ALIGNMENT_CENTER, r * 2.0)
		text("COMMAND", c + Vector2(-r, r + 28), 9, Color(CYAN, 0.8),
			HORIZONTAL_ALIGNMENT_CENTER, r * 2.0)
		return
	draw_arc(c, r, 0, TAU, 48, Color(GOLD, 0.85), 2.4, true)
	draw_arc(c, r * 0.8, 0, TAU, 44, Color(CYAN, 0.6), 1.6, true)
	for i in 24:
		var a = TAU * float(i) / 24.0 + time * 0.1
		draw_line(c + Vector2.from_angle(a) * r * 0.88, c + Vector2.from_angle(a) * r * 0.97,
			Color(GOLD, 0.65), 1.4, true)
	ink_poly(self, star_pts(c, r * 0.58, r * 0.26, 8, time * 0.2), Color(GOLD, 0.92), 1.8)
	draw_circle(c, r * 0.2, Color(1.0, 0.62, 0.2, 0.95))
	draw_circle(c, r * 0.1, Color.WHITE)
	text("PLANETFALL", c + Vector2(-r, r + 16), 9, Color(GOLD, 0.85),
		HORIZONTAL_ALIGNMENT_CENTER, r * 2.0)
	text("COMMAND", c + Vector2(-r, r + 28), 9, Color(CYAN, 0.8),
		HORIZONTAL_ALIGNMENT_CENTER, r * 2.0)


func detail_vertical_jp(x: float, y: float, s: String, col: Color) -> void:
	for i in s.length():
		text(s[i], Vector2(x, y + float(i) * 21.0), 15, Color(col, 0.66),
			HORIZONTAL_ALIGNMENT_CENTER, 24.0)
	draw_line(Vector2(x + 12, y - 16), Vector2(x + 12, y + float(s.length()) * 21.0),
		Color(col, 0.35), 1.2, true)


func detail_faction_emblem(c: Vector2, id: String, col: Color, sc: float) -> void:
	# Painted faction medallions (Dec 24 art SOP); glyphs below fallback.
	var painted = {"lancer": "emblem_iron", "bastion": "emblem_dawn",
		"wraith": "emblem_listener", "carrier": "emblem_wakeborn",
		"pyre": "emblem_helion", "scavenger_ship": "emblem_cartel",
		"glasswing": "emblem_machine"}.get(id, "emblem_planetfall")
	if sprites.has(painted):
		var tex = sprites[painted]
		var ts = tex.get_size()
		var k = 52.0 * sc / maxf(ts.x, ts.y)
		draw_texture_rect(tex, Rect2(c - ts * k * 0.5, ts * k), false,
			Color(1, 1, 1, col.a))
		return
	match id:
		"lancer": # Iron Concord: anvil chevrons
			for i in 3:
				var y = c.y + (float(i) - 1.0) * 8.0 * sc
				draw_polyline(PackedVector2Array([c + Vector2(-11, -4) * sc + Vector2(0, y - c.y),
					c + Vector2(0, 4) * sc + Vector2(0, y - c.y),
					c + Vector2(11, -4) * sc + Vector2(0, y - c.y)]), Color(col, 0.95), 2.6 * sc, true)
		"bastion": # Dawnbound: rising sun over horizon
			draw_arc(c, 10.0 * sc, PI, TAU, 24, Color(col, 0.95), 2.6 * sc, true)
			for i in 5:
				var a = PI + PI * float(i) / 4.0
				draw_line(c + Vector2.from_angle(a) * 13.0 * sc,
					c + Vector2.from_angle(a) * 17.0 * sc, Color(col, 0.9), 2.2 * sc, true)
			draw_line(c + Vector2(-15, 3) * sc, c + Vector2(15, 3) * sc, Color(col, 0.95), 2.6 * sc, true)
		"carrier": # Wakeborn: ark crescent
			draw_arc(c, 12.0 * sc, -PI * 0.42, PI * 0.62, 28, Color(col, 0.95), 2.8 * sc, true)
			draw_arc(c + Vector2(6, 0) * sc, 10.0 * sc, -PI * 0.4, PI * 0.6, 24,
				Color(col, 0.55), 2.0 * sc, true)
			draw_circle(c + Vector2(-9, -9) * sc, 2.2 * sc, Color(col, 0.95))
		"pyre": # Helion: corporate ring + core
			draw_arc(c, 12.0 * sc, 0, TAU, 32, Color(col, 0.95), 2.8 * sc, true)
			draw_arc(c, 7.0 * sc, time * 0.8, time * 0.8 + TAU * 0.7, 24, Color(col, 0.7), 2.0 * sc, true)
			draw_circle(c, 3.0 * sc, Color(col, 0.95))
		"scavenger_ship": # Cartel: claw marks
			for sgn in [-1.0, 1.0]:
				draw_line(c + Vector2(-10 * sgn, -12) * sc, c + Vector2(8 * sgn, 12) * sc,
					Color(col, 0.95), 3.0 * sc, true)
				draw_circle(c + Vector2(-10 * sgn, -12) * sc, 3.4 * sc, Color(col, 0.9))
		"wraith", "glasswing": # Listener eye / machine core spiral
			draw_arc(c, 12.0 * sc, 0, TAU * 0.85, 32, Color(col, 0.95), 2.4 * sc, true)
			draw_arc(c, 7.5 * sc, TAU * 0.3, TAU * 1.15, 28, Color(col, 0.75), 2.2 * sc, true)
			draw_circle(c, 2.6 * sc, Color.WHITE)
		_: # Planetfall / Ember Runner: fragment diamond in ring
			draw_arc(c, 13.0 * sc, 0, TAU, 32, Color(col, 0.8), 2.0 * sc, true)
			ink_poly(self, PackedVector2Array([c + Vector2(0, -11) * sc, c + Vector2(7, 0) * sc,
				c + Vector2(0, 11) * sc, c + Vector2(-7, 0) * sc]), Color(col, 0.95), 1.6)
			draw_circle(c, 2.4 * sc, Color.WHITE)


func detail_zone_vignette(i: int, c: Vector2, unlocked: bool) -> void:
	# scenic motif per zone, drawn behind/around the node
	var a = 0.9 if unlocked else 0.55
	match i:
		0: # Asteroid Belt: tumbling rocks with rim light
			for k in 7:
				var ang = float(k) * 2.4 + time * 0.05
				var p = c + Vector2.from_angle(ang) * (30.0 + detail_hash(k) * 16.0)
				var sc = 3.5 + detail_hash(k + 40) * 5.0
				var pts = PackedVector2Array()
				for j in 6:
					var aa = time * 0.2 + float(k) + TAU * float(j) / 6.0
					pts.append(p + Vector2.from_angle(aa) * sc * (0.65 + detail_hash(k * 9 + j) * 0.5))
				ink_poly(self, pts, Color(0.14, 0.11, 0.1, a), 1.3, Color(0.02, 0.02, 0.04, a))
				draw_line(pts[4], pts[5], Color(ICE, 0.7 * a), 1.5, true)
		1: # Derelict Fleet: mini wrecks
			detail_derelict(c + Vector2(-26, -20), 0.34, 1.0, 0.85 * a)
			detail_derelict(c + Vector2(30, 18), 0.26, -1.0, 0.7 * a)
			detail_derelict(c + Vector2(6, -34), 0.2, 1.0, 0.55 * a)
		2: # Nebula Shallows: swirling gas wisps
			for k in 4:
				var rr = 20.0 + float(k) * 9.0
				draw_arc(c, rr, time * (0.22 + float(k) * 0.06) + float(k),
					time * (0.22 + float(k) * 0.06) + float(k) + TAU * 0.55, 36,
					Color(PURPLE, (0.5 - float(k) * 0.09) * a), 3.2 - float(k) * 0.5, true)
			glow_disc(self, c, 30.0, PURPLE, 0.4 * a)
		3: # Ice Ring: crystal glints + ring band
			ink_poly(self, ellipse_pts(c, 46.0, 13.0, -0.28, 40), Color(ICE, 0.1 * a), 1.4,
				Color(ICE, 0.5 * a))
			for k in 8:
				var ang = float(k) * TAU / 8.0 + time * 0.14
				var p = c + Vector2(cos(ang) * 46.0, sin(ang) * 13.0).rotated(-0.28)
				var tw = 0.4 + 0.6 * absf(sin(time * 2.6 + float(k) * 1.8))
				ink_poly(self, PackedVector2Array([p + Vector2(0, -6), p + Vector2(3, 0),
					p + Vector2(0, 6), p + Vector2(-3, 0)]), Color(ICE, 0.85 * tw * a), 0.0)
		4: # Solar Flare Run: corona rays
			for k in 12:
				var ang = TAU * float(k) / 12.0 + time * 0.1
				var len = 30.0 + 12.0 * sin(time * 3.0 + float(k) * 1.7)
				draw_line(c + Vector2.from_angle(ang) * 20.0,
					c + Vector2.from_angle(ang) * (20.0 + len),
					Color(ORANGE, 0.55 * a), 2.4, true)
			glow_disc(self, c, 42.0, ORANGE, 0.55 * a)
		5: # Black Market Port: station ring + docked pods
			draw_arc(c, 34.0, time * 0.25, time * 0.25 + TAU, 44, Color(0.3, 0.95, 0.82, 0.65 * a), 3.0, true)
			draw_arc(c, 25.0, -time * 0.35, -time * 0.35 + TAU * 0.8, 40,
				Color(GOLD, 0.55 * a), 2.0, true)
			for k in 4:
				var ang = TAU * float(k) / 4.0 + time * 0.25
				var p = c + Vector2.from_angle(ang) * 34.0
				draw_rect(Rect2(p - Vector2(5, 4), Vector2(10, 8)), Color(0.08, 0.12, 0.16, a))
				draw_rect(Rect2(p - Vector2(5, 4), Vector2(10, 8)), Color(0.3, 0.95, 0.82, 0.8 * a), false, 1.2)
				draw_circle(p, 1.8, Color(1.0, 0.8, 0.4, a))
		6: # Dead Star: accretion swirl into black core
			for k in 3:
				var rr = 18.0 + float(k) * 11.0
				draw_arc(c, rr, -time * (0.9 - float(k) * 0.2) + float(k) * 2.1,
					-time * (0.9 - float(k) * 0.2) + float(k) * 2.1 + TAU * 0.62, 40,
					Color(0.72, 0.5, 1.0, (0.75 - float(k) * 0.18) * a), 3.4 - float(k) * 0.8, true)
			draw_circle(c, 13.0, Color(0, 0, 0, 0.97))
			draw_arc(c, 13.0, 0, TAU, 36, Color(0.85, 0.65, 1.0, 0.9 * a), 1.8, true)
		7: # Gatekeeper Door: monumental gate glyph
			var gw = 30.0
			var gh = 44.0
			ink_poly(self, PackedVector2Array([c + Vector2(-gw, gh * 0.6), c + Vector2(-gw, -gh * 0.35),
				c + Vector2(0, -gh * 0.62), c + Vector2(gw, -gh * 0.35), c + Vector2(gw, gh * 0.6),
				c + Vector2(gw * 0.62, gh * 0.6), c + Vector2(gw * 0.62, -gh * 0.22),
				c + Vector2(0, -gh * 0.4), c + Vector2(-gw * 0.62, -gh * 0.22),
				c + Vector2(-gw * 0.62, gh * 0.6)]), Color(0.1, 0.08, 0.18, 0.92 * a), 2.0,
				Color(0.85, 0.65, 1.0, 0.85 * a))
			draw_line(c + Vector2(0, -gh * 0.4), c + Vector2(0, gh * 0.6),
				Color(ICE, (0.5 + 0.4 * sin(time * 2.2)) * a), 2.2, true)
			glow_disc(self, c, 26.0, PURPLE, 0.45 * a)


func detail_vespera(c: Vector2) -> void:
	# Painted frozen home planet (Dec 24 art SOP); procedural fallback.
	glow_disc(self, c, 34.0, Color(0.45, 0.75, 1.0), 0.6)
	if sprites.has("vespera"):
		var tex = sprites["vespera"]
		var ts = tex.get_size()
		var k = 42.0 / maxf(ts.x, ts.y)
		draw_texture_rect(tex, Rect2(c - ts * k * 0.5, ts * k), false)
	else:
		draw_circle(c, 14.0, Color(0.16, 0.34, 0.72))
		draw_circle(c + Vector2(-4, -4), 10.5, Color(0.35, 0.58, 0.95))
		draw_arc(c, 19.0, time * 0.5, time * 0.5 + TAU * 0.72, 36, Color(GOLD, 0.8), 2.0, true)
	# tiny moon: painted cratered rock on orbit
	var mp = c + Vector2.from_angle(time * 0.35) * 27.0
	if sprites.has("asteroid3"):
		draw_sprite("asteroid3", mp, time * 0.35, 11.0, Color(0.82, 0.88, 1.0), Vector2.ZERO)
	else:
		draw_circle(mp, 3.2, Color(0.75, 0.82, 0.95))


func detail_compass(c: Vector2) -> void:
	draw_arc(c, 21.0, 0, TAU, 40, Color(CYAN, 0.55), 1.6, true)
	draw_arc(c, 15.0, 0, TAU, 36, Color(CYAN, 0.3), 1.2, true)
	for i in 8:
		var a = TAU * float(i) / 8.0
		var len = 19.0 if i % 2 == 0 else 12.0
		draw_line(c, c + Vector2.from_angle(a) * len,
			Color(GOLD if i == 6 else CYAN, 0.85), 2.0 if i % 2 == 0 else 1.2, true)
	ink_poly(self, PackedVector2Array([c + Vector2(0, -24), c + Vector2(4, -15),
		c + Vector2(-4, -15)]), GOLD, 1.0)
	text("COREWARD", c + Vector2(-32, 36), 8, Color(CYAN, 0.75),
		HORIZONTAL_ALIGNMENT_CENTER, 64.0)


func detail_hangar(r: Rect2, fcol: Color) -> void:
	# gantry silhouettes, light cones, floor grid, drifting steam/embers
	for sgn in [0.0, 1.0]:
		var gx = r.position.x + 16.0 + sgn * (r.size.x - 44.0)
		draw_rect(Rect2(gx, r.position.y + 58, 12, r.size.y - 128), Color(0.03, 0.045, 0.09, 0.92))
		draw_rect(Rect2(gx, r.position.y + 58, 12, r.size.y - 128), Color(fcol, 0.4), false, 1.4)
		for i in 7:
			var y = r.position.y + 70.0 + float(i) * 38.0
			draw_line(Vector2(gx, y), Vector2(gx + 12, y + 18), Color(fcol, 0.32), 1.4, true)
			draw_line(Vector2(gx + 12, y), Vector2(gx, y + 18), Color(fcol, 0.32), 1.4, true)
		# work lights down the gantry
		for i in 4:
			var lp = Vector2(gx + 6, r.position.y + 92.0 + float(i) * 66.0)
			var blink = 0.45 + 0.55 * absf(sin(time * 2.4 + float(i) * 1.6 + sgn * 3.0))
			glow_disc(self, lp, 11.0, Color(1.0, 0.8, 0.45), 0.55 * blink)
	# overhead crane beam + hanging cables
	draw_rect(Rect2(r.position.x + 16, r.position.y + 52, r.size.x - 32, 8), Color(0.03, 0.045, 0.09, 0.92))
	draw_rect(Rect2(r.position.x + 16, r.position.y + 52, r.size.x - 32, 8), Color(fcol, 0.4), false, 1.4)
	detail_hazard(r.position + Vector2(24, 53), 70.0, GOLD)
	detail_hazard(r.position + Vector2(r.size.x - 94, 53), 70.0, GOLD)
	for i in 3:
		var cx = r.position.x + 90.0 + float(i) * 128.0
		var sway = sin(time * 0.9 + float(i) * 2.1) * 5.0
		draw_line(Vector2(cx, r.position.y + 60), Vector2(cx + sway, r.position.y + 108),
			Color(0.5, 0.62, 0.8, 0.55), 1.6, true)
		draw_circle(Vector2(cx + sway, r.position.y + 112), 3.4, Color(GOLD, 0.85))
	# light cones from top corners
	for sgn in [0.0, 1.0]:
		var apex = r.position + Vector2(40.0 + sgn * (r.size.x - 80.0), 62.0)
		var base_c = r.position + Vector2(r.size.x * (0.34 + sgn * 0.32), r.size.y - 66.0)
		ink_poly(self, PackedVector2Array([apex, base_c + Vector2(-78, 0), base_c + Vector2(78, 0)]),
			Color(1.0, 0.88, 0.6, 0.045), 0.0)
	# floor: perspective grid + reflection sheen
	var fy = r.position.y + r.size.y - 62.0
	draw_line(Vector2(r.position.x + 12, fy), Vector2(r.position.x + r.size.x - 12, fy),
		Color(fcol, 0.65), 2.0, true)
	for i in 9:
		var fx = r.position.x + 30.0 + float(i) * (r.size.x - 60.0) / 8.0
		draw_line(Vector2(fx, fy), Vector2(r.position.x + r.size.x * 0.5 + (fx - r.position.x - r.size.x * 0.5) * 1.35, fy + 34.0),
			Color(CYAN, 0.16), 1.2, true)
	for i in 3:
		var gy = fy + 9.0 + float(i) * 10.0
		draw_line(Vector2(r.position.x + 20, gy), Vector2(r.position.x + r.size.x - 20, gy),
			Color(CYAN, 0.12), 1.2, true)
	# steam puffs at floor vents
	for i in 6:
		var vx = r.position.x + 52.0 + float(i) * 66.0
		var ph = fmod(time * 0.32 + detail_hash(i + 77), 1.0)
		draw_circle(Vector2(vx + sin(time + float(i)) * 4.0, fy - ph * 42.0),
			5.0 + ph * 13.0, Color(0.75, 0.85, 1.0, 0.1 * (1.0 - ph)))


func detail_grain() -> void:
	# film grain specks (seeded, reshuffled by frame bucket) + edge vignette
	var bucket = int(time * 9.0)
	for i in 90:
		var p = Vector2(scatter01(i + bucket * 131, 263) * W, scatter01(i + bucket * 131, 269) * H)
		draw_circle(p, 0.9, Color(1, 1, 1, 0.05))
	for i in 6:
		var a = 0.16 - float(i) * 0.024
		draw_rect(Rect2(0, float(i) * 7.0, W, 7), Color(0.0, 0.0, 0.03, a))
		draw_rect(Rect2(0, H - float(i + 1) * 7.0, W, 7), Color(0.0, 0.0, 0.03, a))
		draw_rect(Rect2(float(i) * 7.0, 0, 7, H), Color(0.0, 0.0, 0.03, a))
		draw_rect(Rect2(W - float(i + 1) * 7.0, 0, 7, H), Color(0.0, 0.0, 0.03, a))



func draw_menu_backdrop(veil: float = 0.62) -> void:
	# Painted key art (Dec 24 art SOP) under the veil on every menu screen.
	if sprites.has("menu_keyart"):
		var ka = sprites["menu_keyart"]
		var ks = maxf(W / ka.get_size().x, H / ka.get_size().y) * 1.04
		var kpos = Vector2(W, H) * 0.5 + Vector2(sin(time * 0.05) * 8.0, cos(time * 0.04) * 6.0)
		draw_texture_rect(ka, Rect2(kpos - ka.get_size() * ks * 0.5, ka.get_size() * ks), false,
			Color(0.85, 0.88, 0.95))
	draw_rect(Rect2(0, 0, W, H), Color(0.008, 0.0, 0.045, veil))
	detail_debris()
	# (Dec 24: diagonal teal speed-lines removed -- read as scratches
	# across the key art; painted debris clusters carry the motion)
	# letterbox hairlines + frame brackets
	draw_line(Vector2(0, 26), Vector2(W, 26), Color(GOLD, 0.35), 1.6)
	draw_line(Vector2(0, H - 26), Vector2(W, H - 26), Color(GOLD, 0.35), 1.6)
	draw_corner_brackets(Rect2(14, 14, W - 28, H - 28), Color(CYAN, 0.5), 26.0, 2.2)
	# reticle ticks + stencil labels: signature contract-board frame
	for i in 12:
		var tx = 70.0 + float(i) * 74.0
		draw_line(Vector2(tx, 20), Vector2(tx, 27 if i % 3 == 0 else 24), Color(CYAN, 0.4), 1.4, true)
		draw_line(Vector2(tx, H - 20), Vector2(tx, H - 27 if i % 3 == 0 else H - 24), Color(CYAN, 0.4), 1.4, true)
	text("PLANETFALL COMMAND // CONTRACT BOARD", Vector2(34, H - 34), 8, Color(CYAN, 0.5),
		HORIZONTAL_ALIGNMENT_LEFT, 300.0)
	text("VESPERA RELIEF · FRAGMENT RECOVERY", Vector2(W - 334, H - 34), 8, Color(GOLD, 0.5),
		HORIZONTAL_ALIGNMENT_RIGHT, 300.0)
	detail_grain()


func draw_corner_brackets(r: Rect2, col: Color, ln: float, w: float) -> void:
	var c = [r.position, Vector2(r.position.x + r.size.x, r.position.y),
		Vector2(r.position.x, r.position.y + r.size.y), r.position + r.size]
	var d = [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]
	for i in 4:
		draw_line(c[i], c[i] + Vector2(d[i].x * ln, 0), col, w, true)
		draw_line(c[i], c[i] + Vector2(0, d[i].y * ln), col, w, true)


func draw_card_frame(r: Rect2, selected: bool, border: Color, fill: Color) -> void:
	if selected:
		var pulse = 0.55 + 0.45 * sin(time * 5.0)
		ink_poly(self, rounded_pts(r.grow(5.0), 15.0), Color(GOLD, 0.10 + 0.08 * pulse), 0.0)
	ink_poly(self, rounded_pts(r, 12.0), fill, 3.4 if selected else 1.8,
		Color.WHITE if selected else border)
	# top accent bar
	draw_line(r.position + Vector2(14, 3), r.position + Vector2(r.size.x - 14, 3),
		Color(border, 0.85 if selected else 0.45), 2.4, true)
	outline_pts(self, rounded_pts(r.grow(-3.5), 9.0), Color(border, 0.3 if selected else 0.16), 1.0)
	detail_rivets(r, border)
	# panel-line ticks down the left edge, ship-hull style
	for i in 3:
		var ty = r.position.y + 9.0 + float(i) * (r.size.y - 18.0) / 2.0
		draw_line(Vector2(r.position.x + 3, ty), Vector2(r.position.x + 8, ty),
			Color(border, 0.55), 1.4, true)
	if selected:
		draw_corner_brackets(r.grow(3.0), Color(GOLD, 0.9), 18.0, 2.6)
		detail_hazard(r.position + Vector2(r.size.x - 52, r.size.y - 8), 40.0, GOLD)



func draw_stages() -> void:
	draw_menu_backdrop(0.58)
	text_ink("STAR MAP — CONTRACT ROUTE", Vector2(0, 50), 36, GOLD, 7)
	text("Eight shards. Eight factions. Eight mercs. One sun.", Vector2(0, 78), 15, Color(0.87, 0.96, 1.0))
	text("D-pad/stick chart · A: choose zone · X: daily contract · B: back" if pad_active else "Arrows/WASD chart · Enter/click: choose zone · C: daily contract · ESC: back", Vector2(0, 98), 12, Color(0.55, 0.62, 0.75))
	var map_r = Rect2(28, 108, 628, 438)
	ink_poly(self, rounded_pts(map_r, 14.0), Color(0.01, 0.025, 0.09, 0.72), 1.8, Color(CYAN, 0.45))
	detail_panel_chrome(map_r, CYAN, "CHART 07 // SHATTERED-SUN CORRIDOR")
	draw_corner_brackets(map_r.grow(3.0), Color(GOLD, 0.65), 20.0, 2.2)
	# coordinate labels + compass + scale bar
	for i in 6:
		text("R%d" % (i * 2), Vector2(52 + i * 112, 126), 8, Color(CYAN, 0.5),
			HORIZONTAL_ALIGNMENT_CENTER, 40.0)
		text("Θ%d" % (i * 15), Vector2(36, 168 + i * 74), 8, Color(CYAN, 0.5),
			HORIZONTAL_ALIGNMENT_LEFT, 40.0)
	detail_compass(Vector2(612, 152))
	draw_line(Vector2(470, 532), Vector2(620, 532), Color(CYAN, 0.65), 2.0, true)
	for i in 4:
		draw_line(Vector2(470 + i * 50, 526), Vector2(470 + i * 50, 538), Color(CYAN, 0.65), 2.0, true)
	text("1 FRAGMENT-LENGTH", Vector2(470, 522), 8, Color(CYAN, 0.6),
		HORIZONTAL_ALIGNMENT_CENTER, 150.0)
	# Faction influence regions (subtle chart washes + labels).
	# Label positions only (flat region discs removed Dec 24); all eight
	# factions named on the chart (Dec 25 ship=faction mapping).
	var regions = [
		[Vector2(150, 506), 0.0, 0.0, GOLD, "VESPERA · PLANETFALL"],
		[Vector2(252, 290), 0.0, 0.0, Color(0.35, 0.9, 0.72), "WAKEBORN DRIFT"],
		[Vector2(348, 452), 0.0, 0.0, Color(1.0, 0.72, 0.3), "DAWNBOUND SACRED REACH"],
		[Vector2(428, 240), 0.0, 0.0, Color(0.42, 0.68, 1.0), "IRON CONCORD BLOCKADE"],
		[Vector2(540, 424), 0.0, 0.0, Color(0.3, 0.95, 0.95), "HELION CLAIM"],
		[Vector2(586, 304), 0.0, 0.0, Color(0.95, 0.72, 0.3), "CARTEL MARKET"],
		[Vector2(408, 128), 0.0, 0.0, Color(0.72, 0.96, 1.0), "MACHINE GRAVEYARD"],
		[Vector2(352, 152), 0.0, 0.0, Color(0.72, 0.5, 1.0), "LISTENER DARK"],
	]
	for rgi in regions.size():
		var rg = regions[rgi]
		text(str(rg[4]), rg[0] + Vector2(-120, rg[2]), 9, Color(rg[3], 0.62), HORIZONTAL_ALIGNMENT_CENTER, 240.0)
	# Chart grid + twinkling field stars.
	for gx in range(88, 650, 56):
		draw_line(Vector2(gx, 116), Vector2(gx, 538), Color(CYAN, 0.055), 1.0)
	for gy in range(148, 540, 52):
		draw_line(Vector2(36, gy), Vector2(648, gy), Color(CYAN, 0.055), 1.0)
	for i in 90:
		var sp = Vector2(42.0 + fmod(scatter01(i, 293) * 600.0 + time * (0.8 + scatter01(i, 307) * 2.2), 600.0), 118.0 + scatter01(i, 311) * 414.0)
		var tw = 0.25 + 0.75 * absf(sin(time * (1.1 + float(i % 5) * 0.23) + float(i) * 1.7))
		draw_circle(sp, 1.1 + float(i % 3) * 0.45, Color(0.85, 0.93, 1.0, 0.5 * tw))
	for i in 46:
		var sp2 = Vector2(42.0 + fmod(scatter01(i, 313) * 600.0 - time * (2.0 + scatter01(i, 317) * 3.4) + 600.0, 600.0), 118.0 + scatter01(i, 331) * 414.0)
		var tw2 = 0.3 + 0.7 * absf(sin(time * 1.9 + float(i) * 2.9))
		draw_circle(sp2, 1.7, Color(1.0, 0.94, 0.82, 0.55 * tw2))
		if i % 9 == 0:
			draw_line(sp2 + Vector2(-5, 0), sp2 + Vector2(5, 0), Color(1, 1, 1, 0.35 * tw2), 1.0, true)
			draw_line(sp2 + Vector2(0, -5), sp2 + Vector2(0, 5), Color(1, 1, 1, 0.35 * tw2), 1.0, true)
	# Vespera home marker + dashed departure route.
	var vespera = Vector2(92, 478)
	detail_vespera(vespera)
	draw_arc(vespera, 24.0 + fmod(time * 9.0, 14.0), 0, TAU, 40, Color(GOLD, 0.35 * (1.0 - fmod(time * 9.0, 14.0) / 14.0)), 1.6, true)
	ink_poly(self, rounded_pts(Rect2(vespera + Vector2(-58, 20), Vector2(116, 34)), 6.0), Color(0.02, 0.03, 0.1, 0.72), 1.0, Color(GOLD, 0.4))
	text("VESPERA", vespera + Vector2(-55, 34), 11, GOLD, HORIZONTAL_ALIGNMENT_CENTER, 110.0)
	text("home is freezing", vespera + Vector2(-65, 49), 9, Color(0.72, 0.82, 0.95), HORIZONTAL_ALIGNMENT_CENTER, 130.0)
	for seg in 7:
		var a = vespera.lerp(stage_node_pos(0), float(seg) / 7.0)
		var b = vespera.lerp(stage_node_pos(0), float(seg) / 7.0 + 0.07)
		draw_line(a, b, Color(GOLD, 0.65), 2.0, true)
	# Progression route: solid into Zone 1, dashed/locked beyond.
	for i in STAGES.size() - 1:
		var a2 = stage_node_pos(i)
		var b2 = stage_node_pos(i + 1)
		var route_open = zone_unlocked(i + 1)
		for seg2 in 12:
			var t0 = float(seg2) / 12.0
			var pulse = 0.5 + 0.5 * sin(time * 3.0 - t0 * 9.0 - float(i))
			var col = Color(CYAN, 0.24 + 0.34 * pulse) if route_open else Color(0.62, 0.68, 0.85, 0.2 + 0.18 * pulse)
			draw_line(a2.lerp(b2, t0), a2.lerp(b2, t0 + 0.045), Color(col, col.a * 0.35), 5.0 if route_open else 3.4, true)
			draw_line(a2.lerp(b2, t0), a2.lerp(b2, t0 + 0.045), col, 2.2 if route_open else 1.6, true)
			# traveling energy pulse along the route
		var pt = fmod(time * 0.22 + float(i) * 0.37, 1.0)
		var pp = a2.lerp(b2, pt)
		glow_disc(self, pp, 9.0, GOLD if route_open else CYAN, 0.75 if route_open else 0.4)
		# direction chevron at route midpoint
		var mid_r = a2.lerp(b2, 0.5)
		var rdir = (b2 - a2).normalized()
		var rperp = Vector2(-rdir.y, rdir.x)
		draw_polyline(PackedVector2Array([mid_r - rdir * 6.0 + rperp * 6.0, mid_r + rdir * 7.0,
			mid_r - rdir * 6.0 - rperp * 6.0]), Color(GOLD, 0.85) if route_open else Color(CYAN, 0.5), 2.2, true)
	# Zone nodes. Selected node eases up in scale/glow (map_sel_t).
	var sel_ease = 1.0 - pow(1.0 - map_sel_t, 3.0)
	for i in STAGES.size():
		var st: Dictionary = STAGES[i]
		var c = stage_node_pos(i)
		var unlocked: bool = zone_unlocked(i)
		var selected = i == stage_sel
		var node_col = GOLD if unlocked else Color(0.58, 0.64, 0.78)
		var nscale = 1.0 + (0.22 * sel_ease if selected else 0.0)
		if sprites.has("zone" + str(i)):
			var ztint = Color.WHITE if unlocked else Color(0.55, 0.6, 0.72)
			if selected:
				ztint = Color(1.15, 1.1, 1.0)
			draw_sprite("zone" + str(i), c, -PI / 2.0, 62.0 * nscale, ztint, Vector2.ZERO)
		else:
			detail_zone_vignette(i, c, unlocked)
		if selected:
			glow_disc(self, c, 48.0 * nscale, GOLD if unlocked else CYAN, 0.72)
			draw_arc(c, 34.0 * nscale + sin(time * 5.0) * 2.0, time * 1.8, time * 1.8 + TAU * 0.82, 40, Color(GOLD, 0.95), 2.6, true)
		elif unlocked:
			glow_disc(self, c, 38.0 + sin(time * 3.2) * 4.0, GOLD, 0.62)
		# slowly rotating tick ring on every node
		for tk in 12:
			var ta = time * (0.35 if unlocked else 0.15) + TAU * float(tk) / 12.0
			var tr = (27.0 if unlocked else 23.0) * nscale
			draw_line(c + Vector2.from_angle(ta) * tr, c + Vector2.from_angle(ta) * (tr + 4.0), Color(node_col, 0.75 if selected else 0.4), 1.6, true)
		var nr = (21.0 if unlocked else 17.0) * nscale
		if not sprites.has("zone" + str(i)):
			draw_circle(c, nr, Color(0.05, 0.05, 0.12, 0.96))
			draw_arc(c, nr, 0, TAU, 36, node_col, 2.4, true)
			# Fragment diamond core + sparkle (fallback only).
			var fr = (10.0 if unlocked else 7.5) * nscale
			ink_poly(self, PackedVector2Array([c + Vector2(0, -fr * 1.5), c + Vector2(fr, 0), c + Vector2(0, fr * 1.5), c + Vector2(-fr, 0)]), Color(1.0, 0.72, 0.3, 1.0) if unlocked else Color(0.42, 0.46, 0.58, 0.9), 1.4, INK)
			draw_colored_polygon(PackedVector2Array([c + Vector2(0, -fr * 1.5), c + Vector2(0, fr * 1.5), c + Vector2(-fr, 0)]),
				Color(1.0, 0.88, 0.55, 1.0) if unlocked else Color(0.58, 0.62, 0.72, 0.9))
			draw_line(c + Vector2(0, -fr * 1.5), c + Vector2(0, fr * 1.5), Color(1, 1, 1, 0.85 if unlocked else 0.4), 1.4, true)
			draw_circle(c, 3.0, Color(1, 1, 1, 0.95 if unlocked else 0.45))
		var spark = 0.5 + 0.5 * sin(time * 3.4 + float(i) * 2.1)
		if unlocked or selected:
			var sl = (7.0 + 6.0 * spark) * nscale
			draw_line(c + Vector2(-sl, 0), c + Vector2(sl, 0), Color(1, 1, 1, 0.5 * spark), 1.4, true)
			draw_line(c + Vector2(0, -sl), c + Vector2(0, sl), Color(1, 1, 1, 0.5 * spark), 1.4, true)
		# number badge
		var badge = c + Vector2(-nr * 0.78, -nr * 0.78)
		draw_circle(badge, 9.0, Color(0.03, 0.04, 0.12, 0.95))
		draw_arc(badge, 9.0, 0, TAU, 24, node_col, 1.6, true)
		text(str(i + 1), badge + Vector2(-9, 4), 11, GOLD if unlocked else Color(0.7, 0.75, 0.88), HORIZONTAL_ALIGNMENT_CENTER, 18.0)
		# label plate for legibility over chart art
		var label_y = c.y + 38.0
		var plate_h = 30.0 if not unlocked else 17.0
		var plate_y = label_y - 13.0
		var plate_x = clampf(c.x - 78.0, 34.0, 494.0)
		ink_poly(self, rounded_pts(Rect2(plate_x, plate_y, 156, plate_h), 6.0), Color(0.02, 0.03, 0.1, 0.78 if selected else 0.62), 1.0, Color(GOLD, 0.75) if selected else Color(node_col, 0.35))
		text(str(st.name), Vector2(plate_x + 2, label_y), 11, Color.WHITE if unlocked or selected else Color(0.72, 0.77, 0.88), HORIZONTAL_ALIGNMENT_CENTER, 152.0)
		if not unlocked:
			text("◆ BEAT ZONE 1" if i == 1 else "◆ LOCKED", Vector2(plate_x + 33, label_y + 15), 9, Color(0.88, 0.6, 0.52), HORIZONTAL_ALIGNMENT_CENTER, 90.0)
	# Gliding selection reticle travels between nodes.
	if map_cursor_pos.x > -100.0:
		var cp = map_cursor_pos
		draw_corner_brackets(Rect2(cp - Vector2(40, 40), Vector2(80, 80)), Color(GOLD, 0.9), 15.0, 2.4)
		draw_arc(cp, 44.0, -time * 1.2, -time * 1.2 + TAU * 0.3, 24, Color(CYAN, 0.8), 2.0, true)
		draw_arc(cp, 44.0, -time * 1.2 + PI, -time * 1.2 + PI + TAU * 0.3, 24, Color(CYAN, 0.8), 2.0, true)
	# Selected-zone detail panel.
	var sel: Dictionary = STAGES[stage_sel]
	var sel_unlocked = zone_unlocked(stage_sel)
	var panel_ease = 1.0 - pow(1.0 - map_panel_t, 3.0)
	var panel = Rect2(672 + (1.0 - panel_ease) * 18.0, 108, 260, 438)
	ink_poly(self, rounded_pts(panel, 14.0), Color(0.02, 0.03, 0.1, 0.95), 1.8, Color(GOLD, 0.6))
	detail_panel_chrome(panel, GOLD, "CONTRACT DOSSIER")
	detail_scanlines(panel, 0.028)
	# painted zone medallion, top-right of dossier
	if sprites.has("zone" + str(stage_sel)):
		draw_sprite("zone" + str(stage_sel), panel.position + Vector2(208, 52), -PI / 2.0, 84.0,
			Color.WHITE if sel_unlocked else Color(0.6, 0.65, 0.78), Vector2.ZERO)
	draw_corner_brackets(panel.grow(3.0), Color(CYAN, 0.65), 18.0, 2.2)
	text("ZONE %d / 8" % (stage_sel + 1), panel.position + Vector2(18, 30), 12, CYAN, HORIZONTAL_ALIGNMENT_LEFT, 224.0)
	text_ink(str(sel.name), panel.position + Vector2(18, 62), 23, GOLD if sel_unlocked else Color(0.78, 0.82, 0.92), 5, HORIZONTAL_ALIGNMENT_LEFT, 224.0)
	text("FRAGMENT", panel.position + Vector2(18, 92), 10, Color(0.62, 0.72, 0.88), HORIZONTAL_ALIGNMENT_LEFT, 224.0)
	text(str(sel.fragment), panel.position + Vector2(18, 114), 19, Color(1.0, 0.78, 0.42), HORIZONTAL_ALIGNMENT_LEFT, 224.0)
	text("BOSS", panel.position + Vector2(18, 142), 10, Color(0.62, 0.72, 0.88), HORIZONTAL_ALIGNMENT_LEFT, 224.0)
	text(str(sel.boss), panel.position + Vector2(18, 164), 17, Color(1.0, 0.72, 0.55), HORIZONTAL_ALIGNMENT_LEFT, 224.0)
	text("THREAT", panel.position + Vector2(18, 192), 10, Color(0.62, 0.72, 0.88), HORIZONTAL_ALIGNMENT_LEFT, 90.0)
	for pip in 5:
		var pc = panel.position + Vector2(92 + pip * 24, 188)
		draw_circle(pc, 6.0, Color(1.0, 0.45, 0.3) if pip < int(sel.threat) else Color(1, 1, 1, 0.14))
	text("EST. POWER SHARDS  ◆%d–%d" % [300 + int(sel.threat) * 150, 700 + int(sel.threat) * 350], panel.position + Vector2(18, 212), 11, Color(0.95, 0.85, 0.55), HORIZONTAL_ALIGNMENT_LEFT, 224.0)
	draw_wrapped_text(str(sel.faction), panel.position + Vector2(18, 234), 12, CYAN, 224.0)
	draw_wrapped_text(str(sel.note), panel.position + Vector2(18, 262), 13, Color.WHITE, 224.0)
	draw_wrapped_text(str(sel.lore), panel.position + Vector2(18, 306), 12, Color(0.78, 0.85, 0.96), 224.0)
	draw_wrapped_text("\"" + str(sel.taunt) + "\"", panel.position + Vector2(18, 368), 12, Color(1.0, 0.82, 0.55), 224.0)
	var lock_txt = "BEAT ZONE 1 TO UNLOCK" if stage_sel == 1 else "LOCKED — DEMO"
	var action = "ENTER / A — CHOOSE SHIP" if sel_unlocked else lock_txt
	if pad_active and sel_unlocked:
		action = "A — CHOOSE SHIP"
	draw_card_frame(Rect2(panel.position + Vector2(18, 398), Vector2(224, 30)), sel_unlocked, GREEN if sel_unlocked else Color(0.65, 0.45, 0.45), Color(0.04, 0.12, 0.08, 0.95) if sel_unlocked else Color(0.08, 0.04, 0.06, 0.95))
	text(action, panel.position + Vector2(18, 418), 12, GREEN if sel_unlocked else Color(0.85, 0.62, 0.58), HORIZONTAL_ALIGNMENT_CENTER, 224.0)
	# dossier stamp, rotated, bottom-right of panel
	var stamp_col = GREEN if sel_unlocked else Color(0.92, 0.42, 0.38)
	var stamp_txt = "CONTRACT AVAILABLE" if sel_unlocked else lock_txt
	draw_set_transform(panel.position + Vector2(178, 372), -0.21, Vector2.ONE)
	draw_rect(Rect2(-72, -14, 144, 28), Color(stamp_col, 0.14), true)
	draw_rect(Rect2(-72, -14, 144, 28), Color(stamp_col, 0.85), false, 2.2)
	draw_rect(Rect2(-68, -10, 136, 20), Color(stamp_col, 0.5), false, 1.0)
	text(stamp_txt, Vector2(-72, 5), 12, Color(stamp_col, 0.95), HORIZONTAL_ALIGNMENT_CENTER, 144.0)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# Daily contract preserved.
	var dc2 = daily_contract()
	var cr = contract_rect()
	draw_card_frame(cr, contract_on, GOLD if contract_on else Color(1, 1, 1, 0.3), Color(0.16, 0.12, 0.02, 0.95) if contract_on else Color(0.03, 0.05, 0.12, 0.94))
	var done_txt = " · BONUS CLAIMED TODAY" if bool(contract_done.get(today_key(), false)) else ""
	text("DAILY CONTRACT %s: %s (+◆%d on win)%s" % ["ON" if contract_on else "OFF", dc2.name, int(dc2.bonus), done_txt], cr.position + Vector2(12, 24), 15, GOLD if contract_on else Color(0.75, 0.8, 0.9), HORIZONTAL_ALIGNMENT_CENTER, cr.size.x - 24)
	text("%s  [%s to toggle]" % [dc2.desc, "X" if pad_active else "C / click"], cr.position + Vector2(12, 46), 12, Color(0.82, 0.88, 0.97), HORIZONTAL_ALIGNMENT_CENTER, cr.size.x - 24)



func draw_ships() -> void:
	draw_menu_backdrop(0.6)
	var browse = ships_return != "stages"
	text_ink("SHIP SELECT", Vector2(0, 42), 36, GOLD, 7)
	text("Power Shards ◆ %d · flying: %s (%s) · %s" % [salvage, str(ship_def().name), str(ship_def().faction), "browse / buy / select your merc" if browse else "Zone %d — choose your merc" % (selected_stage + 1)], Vector2(0, 66), 14, Color(0.87, 0.96, 1.0))
	text("D-pad/stick choose · A: %s · B/Y: back" % ("select / unlock" if browse else "launch / unlock") if pad_active else "Arrows/WASD choose · Enter/click: %s · ESC: back" % ("select / unlock" if browse else "launch / unlock"), Vector2(0, 86), 12, Color(0.55, 0.62, 0.75))
	var sel: Dictionary = SHIPS[ship_sel]
	var sel_owned = ship_unlocked(sel.id)
	var sel_locked = not sel_owned and not bool(sel.get("demo", true))
	var fcol = ship_faction_color(str(sel.id))
	# Hero showcase.
	var show = Rect2(28, 100, 438, 398)
	ink_poly(self, rounded_pts(show, 16.0), Color(0.015, 0.025, 0.09, 0.9), 1.8, Color(fcol, 0.65))
	detail_panel_chrome(show, fcol, "HANGAR BAY 07 // LIVE FEED")
	detail_hangar(show, fcol)
	draw_corner_brackets(show.grow(3.0), Color(GOLD, 0.7), 22.0, 2.4)
	ink_poly(self, PackedVector2Array([show.position + Vector2(18, 16), show.position + Vector2(300, 16), show.position + Vector2(272, 48), show.position + Vector2(18, 48)]), Color(fcol, 0.82), 1.4, INK)
	text(str(sel.faction).to_upper(), show.position + Vector2(30, 38), 13, Color(0.02, 0.03, 0.08), HORIZONTAL_ALIGNMENT_LEFT, 250.0)
	detail_faction_emblem(show.position + Vector2(show.size.x - 44, 32), str(sel.id), fcol, 1.15)
	var center = show.position + Vector2(show.size.x * 0.5, 218 + sin(time * 2.0) * 7.0)
	glow_disc(self, center, 132.0, fcol, 0.5)
	draw_arc(center, 118.0, time * 0.7, time * 0.7 + TAU * 0.78, 56, Color(fcol, 0.55), 2.4, true)
	draw_arc(center, 96.0, -time * 1.1, -time * 1.1 + TAU * 0.62, 48, Color(GOLD, 0.42), 1.8, true)
	for tick in 24:
		var ta = TAU * float(tick) / 24.0 + time * 0.12
		draw_line(center + Vector2.from_angle(ta) * 126.0, center + Vector2.from_angle(ta) * (136.0 if tick % 6 == 0 else 131.0), Color(CYAN, 0.4), 1.4, true)
	# engine idle flicker + floor reflection sheen under the hull
	var flick = 0.75 + 0.25 * sin(time * 23.0) * sin(time * 7.3)
	glow_disc(self, center + Vector2(-34, 74), 26.0 * flick, Color(0.45, 0.78, 1.0), 0.65)
	glow_disc(self, center + Vector2(34, 74), 26.0 * flick, Color(0.45, 0.78, 1.0), 0.65)
	ink_poly(self, ellipse_pts(Vector2(center.x, show.position.y + show.size.y - 58), 118.0, 13.0, 0, 36),
		Color(fcol, 0.13), 0.0)
	detail_reticle(center, 142.0, Color(fcol, 0.8))
	# Dec 25, 2026: all ships unlocked for purchase — full hull shown
	# before buying, no silhouette lock.
	draw_hero(center, -PI / 2, Color.WHITE, 2.0, str(sel.id))
	text("???" if sel_locked else str(sel.name), show.position + Vector2(18, 366), 30, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, show.size.x - 36)
	var state_txt = "SELECTED" if selected_ship == sel.id else ("OWNED" if sel_owned else ("LOCKED — FOR NOW" if sel_locked else "UNLOCK ◆ %d" % int(sel.cost)))
	text(state_txt, show.position + Vector2(18, 390), 13, GOLD if selected_ship == sel.id else (GREEN if sel_owned else (Color(0.85, 0.62, 0.58) if sel_locked else CYAN)), HORIZONTAL_ALIGNMENT_CENTER, show.size.x - 36)
	# Detail panel.
	var panel = Rect2(482, 100, 450, 398)
	ink_poly(self, rounded_pts(panel, 16.0), Color(0.02, 0.03, 0.1, 0.95), 1.8, Color(GOLD, 0.55))
	detail_panel_chrome(panel, GOLD, "MERC FILE // FACTION ON RECORD")
	detail_scanlines(panel, 0.03)
	detail_faction_emblem(panel.position + Vector2(panel.size.x - 42, 44), str(sel.id), fcol, 1.5)
	draw_corner_brackets(panel.grow(3.0), Color(CYAN, 0.6), 20.0, 2.2)
	if sel_locked:
		text_ink("???", panel.position + Vector2(24, 58), 34, Color(0.72, 0.78, 0.9), 6, HORIZONTAL_ALIGNMENT_LEFT, 402.0)
		text(str(sel.faction) + " hired this merc", panel.position + Vector2(24, 92), 15, fcol, HORIZONTAL_ALIGNMENT_LEFT, 402.0)
		draw_wrapped_text(str(sel.plan), panel.position + Vector2(24, 122), 14, GOLD, 402.0)
		draw_wrapped_text("Ship name, perks, and special stay locked — for now. The faction and its plan are on record.", panel.position + Vector2(24, 166), 14, Color(0.78, 0.85, 0.96), 402.0)
		text("LOCKED — FOR NOW", panel.position + Vector2(24, 356), 18, Color(0.85, 0.62, 0.58), HORIZONTAL_ALIGNMENT_LEFT, 402.0)
	else:
		text_ink(str(sel.name), panel.position + Vector2(24, 46), 28, Color.WHITE, 6, HORIZONTAL_ALIGNMENT_LEFT, 402.0)
		text(str(sel.faction) + "  ·  " + str(sel.loadout), panel.position + Vector2(24, 72), 13, fcol, HORIZONTAL_ALIGNMENT_LEFT, 402.0)
		draw_wrapped_text(str(sel.story), panel.position + Vector2(24, 96), 13, Color(0.84, 0.9, 0.98), 402.0)
		draw_wrapped_text(str(sel.plan), panel.position + Vector2(24, 142), 13, GOLD, 402.0)
		draw_wrapped_text("PERK  " + str(sel.perk), panel.position + Vector2(24, 182), 13, Color(0.62, 0.95, 0.8), 402.0)
		text("WEAKNESS  " + str(sel.weak), panel.position + Vector2(24, 216), 12, Color(1.0, 0.72, 0.55), HORIZONTAL_ALIGNMENT_LEFT, 402.0)
		draw_wrapped_text("SPECIAL x3  %s — %s" % [str(sel.special), str(sel.special_desc)], panel.position + Vector2(24, 240), 13, GOLD, 402.0)
		var bars = ship_stat_bars(str(sel.id))
		var grow = ship_bar_t * ship_bar_t * (3.0 - 2.0 * ship_bar_t)
		for bi in bars.size():
			var by = panel.position.y + 280 + bi * 15
			text(str(bars[bi][0]), Vector2(panel.position.x + 24, by + 4), 10, Color(0.65, 0.78, 0.92), HORIZONTAL_ALIGNMENT_LEFT, 62.0)
			var bx = panel.position.x + 92
			draw_rect(Rect2(bx, by - 6, 300, 10), Color(1, 1, 1, 0.1))
			var frac = float(bars[bi][1]) * grow
			var bcol = fcol if bi % 2 == 0 else GOLD
			draw_rect(Rect2(bx, by - 6, 300.0 * frac, 10), Color(bcol, 0.92))
			draw_rect(Rect2(bx, by - 6, 300.0 * frac, 3), Color(1, 1, 1, 0.38))
			for seg_i in 15:
				var sx2 = bx + float(seg_i + 1) * 20.0
				draw_line(Vector2(sx2, by - 6), Vector2(sx2, by + 4), Color(0.02, 0.03, 0.08, 0.85), 2.0)
			outline_pts(self, rounded_pts(Rect2(bx, by - 6, 300, 10), 3.0), Color(bcol, 0.5), 1.0)
			text("%d" % int(roundf(float(bars[bi][1]) * 100.0)), Vector2(bx + 306, by + 4), 10,
				Color(bcol, 0.95), HORIZONTAL_ALIGNMENT_LEFT, 40.0)
	# Action button.
	var action2 = "LOCKED — FOR NOW"
	if not sel_locked:
		if not sel_owned:
			action2 = "UNLOCK ◆ %d%s" % [int(sel.cost), "" if salvage >= int(sel.cost) else " — NEED ◆%d MORE" % (int(sel.cost) - salvage)]
		elif browse:
			action2 = "SELECTED" if selected_ship == sel.id else "SELECT SHIP"
		else:
			action2 = "LAUNCH"
	var action_rect = ship_action_rect()
	var action_hover = action_rect.has_point(get_global_mouse_position())
	draw_card_frame(action_rect, action_hover or not sel_locked, GREEN if sel_owned else (GOLD if not sel_locked else Color(0.65, 0.45, 0.45)), Color(0.07, 0.2, 0.13, 0.98) if action_hover and sel_owned else (Color(0.04, 0.12, 0.08, 0.95) if sel_owned else Color(0.08, 0.06, 0.03, 0.95)))
	text(action2, panel.position + Vector2(24, 376), 14, GREEN if sel_owned else GOLD, HORIZONTAL_ALIGNMENT_CENTER, 402.0)
	# Roster strip.
	for i in SHIPS.size():
		var ship: Dictionary = SHIPS[i]
		var r = ship_card_rect(i)
		var owned = ship_unlocked(ship.id)
		var demo_locked = not owned and not bool(ship.get("demo", true))
		var active = selected_ship == ship.id
		var col = ship_faction_color(str(ship.id))
		draw_card_frame(r, i == ship_sel, GOLD if active else (GREEN if owned else col), Color(0.16, 0.12, 0.02, 0.95) if active else Color(0.03, 0.05, 0.12, 0.94))
		draw_line(r.position + Vector2(8, 5), r.position + Vector2(r.size.x - 8, 5), Color(col, 0.9), 3.0, true)
		draw_hero(r.position + Vector2(r.size.x / 2, 33), -PI / 2, Color.WHITE, 0.52, str(ship.id))
		text("???" if demo_locked else str(ship.name), r.position + Vector2(4, 64), 11, Color.WHITE if owned else Color(0.62, 0.67, 0.78), HORIZONTAL_ALIGNMENT_CENTER, r.size.x - 8)
		text(str(ship.faction_short), r.position + Vector2(2, 77), 8, Color(col, 0.95), HORIZONTAL_ALIGNMENT_CENTER, r.size.x - 4)
		var foot = "SELECTED" if active else ("OWNED" if owned else ("LOCKED" if demo_locked else "◆ %d" % int(ship.cost)))
		text(foot, r.position + Vector2(4, 90), 10, GOLD if active else (GREEN if owned else (Color(0.8, 0.6, 0.56) if demo_locked else CYAN)), HORIZONTAL_ALIGNMENT_CENTER, r.size.x - 8)


func draw_hero_procedural(pos: Vector2, angle: float, tint: Color, scale_f: float = 0.8) -> void:
	# white twin-boom ship, red tips, "07" — HTML geometry via hp_* transform
	var s = scale_f
	var white_top = tinted(Color.WHITE, tint)
	var white_bot = tinted(Color(0.43, 0.47, 0.56), tint)
	var red = tinted(HULL_RED, tint)
	var ink = tinted(INK_HERO, tint)
	var panel_col = Color(0.09, 0.12, 0.19, 0.5 * tint.a)
	# exhaust plumes behind booms, random flicker
	for side in [-1.0, 1.0]:
		draw_exhaust(pos, angle, s, s, Vector2(-33, side * 13), 30.0, 3.4, Color(0.55, 0.78, 1.0), tint)
	# wing-root fairings + tail fins first
	for side in [-1.0, 1.0]:
		hp_grad([Vector2(10, side * 6), Vector2(-6, side * 12.4), Vector2(-20, side * 12), Vector2(-16, side * 6.4)],
			pos, angle, s, s, white_top, white_bot, -12.4, 12.4, 1.8, ink)
		hp_line(Vector2(2, side * 8), Vector2(-14, side * 11), pos, angle, s, s, panel_col, 1.0)
		hp_rivets(Vector2(4, side * 9), Vector2(-14, side * 10.6), 6, pos, angle, s, s, Color(0.09, 0.12, 0.19, 0.55 * tint.a), 0.85)
		hp_grad([Vector2(-24, side * 17), Vector2(-34, side * 26), Vector2(-27, side * 26.6), Vector2(-17, side * 18)],
			pos, angle, s, s, white_top, white_bot, -26.6, 26.6, 1.8, ink)
		hp_poly([Vector2(-30, side * 23), Vector2(-34, side * 26), Vector2(-27, side * 26.6), Vector2(-25, side * 23.4)],
			pos, angle, s, s, red, 1.4, ink)
	# twin booms
	for side in [-1.0, 1.0]:
		var by = side * 13.0
		var boom = [Vector2(44, by - side * 1.5), Vector2(30, by - side * 4.6), Vector2(-16, by - side * 5.6),
			Vector2(-33, by - side * 3.4), Vector2(-33, by + side * 3.4), Vector2(-14, by + side * 5.2),
			Vector2(30, by + side * 4.2), Vector2(44, by + side * 1.5)]
		hp_grad(boom, pos, angle, s, s, white_top, white_bot, by - 7.0, by + 7.0, 1.9, ink)
		hp_poly([Vector2(44, by - side * 1.5), Vector2(35, by - side * 3.9), Vector2(35, by + side * 3.7), Vector2(44, by + side * 1.5)],
			pos, angle, s, s, red, 1.6, ink)
		hp_rect(36.5, by - side * 3.4 if side > 0 else by - 3.0, 2.0, 6.4, pos, angle, s, s, Color(1, 1, 1, 0.75 * tint.a), 0.0)
		hp_line(Vector2(34, by), Vector2(-24, by), pos, angle, s, s, tinted(Color(0.08, 0.09, 0.14), tint), 2.0)
		for px in [18.0, -2.0, -22.0]:
			hp_line(Vector2(px, by - 4.6), Vector2(px, by + 4.6), pos, angle, s, s, panel_col, 1.0)
		hp_line(Vector2(28, by - side * 4.4), Vector2(8, by - side * 1.2), pos, angle, s, s, panel_col, 1.0)
		hp_line(Vector2(8, by + side * 4.8), Vector2(26, by + side * 1.4), pos, angle, s, s, panel_col, 1.0)
		hp_rivets(Vector2(30, by - 3.6), Vector2(-26, by - 3.6), 9, pos, angle, s, s, Color(0.09, 0.12, 0.19, 0.6 * tint.a), 0.85)
		hp_rivets(Vector2(30, by + 3.4), Vector2(-26, by + 3.4), 9, pos, angle, s, s, Color(0.09, 0.12, 0.19, 0.6 * tint.a), 0.85)
		# intake vent + slats
		hp_rect(-14, by - 3, 10, 6, pos, angle, s, s, tinted(Color(0.1, 0.13, 0.19), tint), 1.4, ink)
		for vi in 4:
			hp_line(Vector2(-12 + vi * 2.6, by - 2.4), Vector2(-12 + vi * 2.6, by + 2.4), pos, angle, s, s, Color(0.63, 0.75, 0.9, 0.7 * tint.a), 1.0)
		# engine block + nozzle + glow core
		hp_rect(-33, by - 4.4, 7, 8.8, pos, angle, s, s, tinted(Color(0.22, 0.25, 0.35), tint), 1.6, ink)
		hp_ellipse(Vector2(-33, by), 2.2, 3.6, 0.0, pos, angle, s, s, tinted(Color(0.05, 0.06, 0.1), tint), 1.2, ink)
		hp_ellipse(Vector2(-33.6, by), 1.2, 2.2, 0.0, pos, angle, s, s, Color(0.55, 0.78, 1.0, 0.9 * tint.a), 0.0)
	# center fuselage + dorsal hump
	hp_grad([Vector2(30, 0), Vector2(16, -6.4), Vector2(-2, -8.6), Vector2(-20, -7), Vector2(-28, -3.4),
		Vector2(-28, 3.4), Vector2(-20, 7), Vector2(-2, 8.6), Vector2(16, 6.4)],
		pos, angle, s, s, white_top, white_bot, -10.0, 10.0, 2.0, ink)
	hp_grad([Vector2(8, -4.6), Vector2(-8, -5.6), Vector2(-18, -3), Vector2(-18, 3), Vector2(-8, 5.6), Vector2(8, 4.6), Vector2(14, 0)],
		pos, angle, s, s, tinted(Color(0.91, 0.93, 0.96), tint), tinted(Color(0.68, 0.72, 0.8), tint), -5.6, 5.6, 1.4, ink)
	for px in [6.0, -6.0, -16.0]:
		hp_line(Vector2(px, -6.4), Vector2(px, 6.4), pos, angle, s, s, panel_col, 1.0)
	hp_rivets(Vector2(12, -6.1), Vector2(-24, -6.1), 8, pos, angle, s, s, Color(0.09, 0.12, 0.19, 0.55 * tint.a), 0.85)
	hp_rivets(Vector2(12, 6.1), Vector2(-24, 6.1), 8, pos, angle, s, s, Color(0.09, 0.12, 0.19, 0.55 * tint.a), 0.85)
	# canopy gradient + specular + frame
	hp_grad([Vector2(26, 0), Vector2(17, -3.8), Vector2(8, -3.4), Vector2(6, 0), Vector2(8, 3.4), Vector2(17, 3.8)],
		pos, angle, s, s, tinted(Color(0.62, 0.85, 1.0), tint), tinted(Color(0.02, 0.04, 0.09), tint), -4.0, 4.0, 1.7, ink)
	hp_line(Vector2(22, -1.6), Vector2(13, -2.4), pos, angle, s, s, Color(0.9, 0.97, 1.0, 0.9 * tint.a), 1.6)
	hp_line(Vector2(15, -3.6), Vector2(15, 3.6), pos, angle, s, s, Color(ink, 0.8 * tint.a), 1.2)
	# nose probe + red dot
	hp_line(Vector2(30, 0), Vector2(40, 0), pos, angle, s, s, tinted(Color(0.22, 0.25, 0.35), tint), 1.8)
	draw_circle(hp_pt(Vector2(40, 0), pos, angle, s, s), 1.5 * s + 0.6, red)
	# red side flashes + rescue stripes
	for side in [-1.0, 1.0]:
		hp_poly([Vector2(-4, side * 8.4), Vector2(6, side * 7.6), Vector2(2, side * 4.8), Vector2(-8, side * 5.6)],
			pos, angle, s, s, red, 1.4, ink)
		hp_rect(-24, side * 5.2 - 0.8, 6, 1.6, pos, angle, s, s, Color(red, 0.9 * tint.a), 0.0)
	# "07" both sides, rotated with ship
	for side in [-1.0, 1.0]:
		var tp = hp_pt(Vector2(-13, side * 6.4), pos, angle, s, s)
		draw_set_transform(tp + shake_offset - cam, angle + PI / 2, Vector2.ONE)
		var fsize = maxi(7, int(8.0 * s))
		draw_string(font, Vector2(-9, fsize * 0.36), "07", HORIZONTAL_ALIGNMENT_CENTER, 18.0, fsize, Color(0.08, 0.09, 0.14, tint.a))
	draw_set_transform(wbase(), 0.0, wzoomv())
	# nav lights alternating 420ms with dim states, at fin tips
	var phase = int(time * 1000.0 / 420.0) % 2
	var red_on = phase == 0
	var lp = hp_pt(Vector2(-30, -25.6), pos, angle, s, s)
	var rp = hp_pt(Vector2(-30, 25.6), pos, angle, s, s)
	if red_on:
		glow_disc(self, lp, 9.0, RED, 0.55 * tint.a)
	else:
		glow_disc(self, rp, 9.0, GREEN, 0.55 * tint.a)
	draw_circle(lp, 2.2, tinted(RED if red_on else Color(0.36, 0.07, 0.14), tint))
	draw_circle(rp, 2.2, tinted(GREEN if not red_on else Color(0.07, 0.23, 0.14), tint))


func enemy_sprite_len(type: String, r: float, reactor: bool) -> float:
	if reactor:
		return 104.0
	match type:
		"drifter": return 54.0 * r / 16.0
		"dart": return 60.0 * r / 11.0
		"weaver": return 58.0 * r / 15.0
		"bulwark": return 88.0 * r / 27.0
		"mine": return 48.0 * r / 13.0
		"scrap": return 46.0 * r / 10.0
		"boarder": return 56.0 * r / 13.0
		"welder": return 58.0 * r / 15.0
		"sniper": return 70.0 * r / 13.0
		"tug": return 64.0 * r / 24.0
		"minelayer": return 56.0 * r / 18.0
		"magnet": return 58.0 * r / 22.0
		"fuelpod": return 48.0 * r / 15.0
		"scrapmine": return 46.0 * r / 12.0
	return r * 3.4


const Z2_TYPES := ["scrap", "boarder", "welder", "sniper", "tug", "minelayer",
	"scrapmine", "magnet", "fuelpod"]


func overshield_radius(body_r: float) -> float:
	# Christopher Dec 24/25: bubble off the unit, and Dec 25 the WHOLE
	# ship/unit must fit inside with an air gap — body_r is the visual
	# extent (sprite half-length / part extent), not the hit radius.
	return body_r + 24.0

func enemy_visual_radius(e: Dictionary) -> float:
	# Painted sprite half-length (carrier barge sprite is 196 long,
	# far beyond its r=30 hit radius — that was the too-small bubble).
	if e.type == "carrier":
		return 98.0
	return enemy_sprite_len(e.type, e.r, e.get("reactor", false)) * 0.5

func boss_visual_radius() -> float:
	# Farthest visual extent incl. articulated art (Dec 26 redesign).
	if boss.get("def_id", "") == "salvage_baron":
		return 282.0
	return 258.0 if sprites.has("daidara_body") else 224.0


func draw_visible_shield(pos: Vector2, r: float, frac: float, col: Color, flash: float, hit_a: float = 999.0) -> void:
	# Translucent energy BUBBLE around the enemy, off the body: thin
	# iridescent rim, specular highlight, subtle refraction tint, and
	# light hex/energy detail so the bubble reads first and the unit
	# stays fully visible inside. Integrity: <60% cracks/dim patches
	# on the bubble surface; <30% flickering failing sections. Hit =
	# ripple across the bubble from the impact point.
	var pulse = 0.5 + 0.5 * sin(time * 5.0 + pos.x * 0.01)
	var fail = 1.0
	if frac < 0.3:
		fail = 0.55 + 0.45 * sin(time * 26.0 + pos.y * 0.05) # failing flicker
	var sr = overshield_radius(r) + pulse * 2.0
	var bright = col.lerp(Color.WHITE, 0.35 + flash * 0.6)
	# soft halo just outside the bubble skin (not a filled disc)
	glow_disc(self, pos, sr * 1.16, col, (0.20 + 0.10 * pulse + 0.35 * flash) * fail)
	# soap-bubble body: very light tint so the unit reads through it,
	# with an offset refraction sheen toward the upper-left light
	draw_circle(pos, sr, Color(col, (0.10 + 0.04 * pulse + 0.22 * flash) * fail))
	draw_circle(pos + Vector2(-sr * 0.14, -sr * 0.16), sr * 0.76,
		Color(bright, 0.055 * fail))
	draw_arc(pos, sr * 0.88, 0.65, 2.15, 28, Color(col, 0.16 * fail), 5.0, true)
	# specular highlight spot + crescent — the bubble tell
	draw_circle(pos + Vector2(-sr * 0.42, -sr * 0.50), sr * 0.13,
		Color(1, 1, 1, (0.38 + 0.25 * flash) * fail))
	draw_circle(pos + Vector2(-sr * 0.42, -sr * 0.50), sr * 0.055,
		Color(1, 1, 1, 0.75 * fail))
	draw_arc(pos, sr * 0.93, -2.65, -1.85, 22, Color(1, 1, 1, 0.55 * fail), 3.4, true)
	draw_arc(pos, sr * 0.80, 0.95, 1.55, 16, Color(1, 1, 1, 0.20 * fail), 2.4, true)
	# light hex cells near the bubble surface only; cells die as
	# integrity falls. Kept faint so the bubble reads first.
	var cell = clampf(sr * 0.24, 8.0, 18.0)
	for ring_i in [2, 1, 0][quality]:
		var rr = sr * (0.79 + 0.14 * float(ring_i))
		var count = maxi(8, int(TAU * rr / (cell * 1.7)))
		for ci in count:
			var ca = TAU * float(ci) / float(count) + float(ring_i) * 0.42 + time * 0.10
			var cp = pos + Vector2.from_angle(ca) * rr
			var alive_cell = fmod(float(ci * 7 + ring_i * 13) * 0.618, 1.0)
			if alive_cell > frac + 0.25:
				continue # dead cell: integrity lost here
			var hex_pts = PackedVector2Array()
			for hk in 7:
				hex_pts.append(cp + Vector2.from_angle(TAU * float(hk % 6) / 6.0 + 0.52) * cell * 0.5)
			var cell_a = (0.16 + 0.14 * pulse) * fail
			if frac < 0.3 and alive_cell > frac:
				cell_a *= 0.4 + 0.6 * absf(sin(time * 18.0 + float(ci)))
			draw_polyline(hex_pts, Color(bright, cell_a), 1.3, true)
	# energy flow: bright sweeps racing around the bubble skin
	for sweep in [3, 2, 1][quality]:
		var sa = time * (1.7 + float(sweep) * 0.55) + TAU * float(sweep) / 3.0
		draw_arc(pos, sr - 2.0, sa, sa + 0.85, 14, Color(1, 1, 1, 0.45 * fail), 2.6, true)
		draw_circle(pos + Vector2.from_angle(sa + 0.85) * (sr - 2.0), 3.0, Color(1, 1, 1, 0.85 * fail))
	# thin iridescent rim: white-hot edge with cyan/magenta/gold
	# soap-film segments drifting around it
	var film_cols = [Color(0.45, 0.95, 1.0), Color(1.0, 0.55, 0.95),
		Color(1.0, 0.85, 0.45), Color(0.55, 1.0, 0.8)]
	var rim_segs = [8, 6, 4][quality]
	for seg in rim_segs:
		if frac < 0.3 and seg % 3 == int(time * 7.0) % 3:
			continue # failing rim section drops out
		var a0 = time * 0.35 + TAU * float(seg) / float(rim_segs)
		draw_arc(pos, sr, a0, a0 + TAU / float(rim_segs) - 0.07, 12,
			Color(bright, 0.95 * fail), 3.6, true)
		if quality < 2:
			draw_arc(pos, sr + 2.6, a0 + 0.05, a0 + TAU / float(rim_segs) - 0.12, 12,
				Color(film_cols[seg % 4], 0.5 * fail), 1.8, true)
	draw_arc(pos, sr - 4.0, -time * 0.5, -time * 0.5 + TAU * 0.8, 24,
		Color(1, 1, 1, 0.30 * fail), 1.6, true)
	# dim patches + cracks on the bubble surface as integrity falls
	if frac < 0.6:
		for ci in 3:
			var ca = pos.x * 0.013 + float(ci) * 2.1
			draw_circle(pos + Vector2.from_angle(ca) * sr * 0.86, sr * 0.20,
				Color(0.02, 0.05, 0.08, 0.22))
			draw_line(pos + Vector2.from_angle(ca) * (sr * 0.68),
				pos + Vector2.from_angle(ca + 0.5) * sr, Color(1, 1, 1, 0.55), 1.8, true)
			draw_line(pos + Vector2.from_angle(ca + 0.28) * (sr * 0.8),
				pos + Vector2.from_angle(ca + 0.72) * (sr * 0.97), Color(0, 0, 0, 0.6), 1.6, true)
	if frac < 0.3:
		for ci in 3:
			var ca2 = pos.y * 0.017 + float(ci) * 2.3 + 1.0
			draw_line(pos + Vector2.from_angle(ca2) * (sr * 0.62),
				pos + Vector2.from_angle(ca2 - 0.6) * sr, Color(1, 1, 1, 0.7), 2.2, true)
		if int(time * 6.0) % 2 == 0:
			draw_arc(pos, sr + 6.0, 0, TAU, 44, Color(1.0, 0.35, 0.3, 0.7), 2.4, true)
	# impact ripple: rings expand across the bubble from the hit point
	if flash > 0.02 and hit_a < 900.0:
		var ip = pos + Vector2.from_angle(hit_a) * sr
		glow_disc(self, ip, 30.0 * flash + 8.0, Color(1, 1, 1), 0.95 * flash)
		draw_circle(ip, 5.0 + 4.0 * flash, Color(1, 1, 1, flash))
		for ri in 3:
			var rip_r = (1.0 - flash) * sr * 1.5 + float(ri) * 13.0
			if rip_r > 4.0:
				draw_arc(ip, rip_r, 0, TAU, 36, Color(bright, flash * (0.75 - float(ri) * 0.2)), 3.0 - float(ri) * 0.7, true)



func draw_status_fx(ent: Dictionary, visual_r: float) -> void:
	# Boss combat status visuals (Dec 26, 2026) — NO bubble, NO flames:
	# RAGE = deep crimson glow + crimson outline on the hull and a
	# pulsing red aura ring at its base (danger — it ignores damage;
	# the tremble/shudder is in status_tick); WEAKENED = dimmed hull
	# wash, crack ticks (burst window); DEFENSIVE = steel guard
	# brackets at the hull corners (braced, half damage).
	# A plain label sits above so the state reads at a glance.
	var pos: Vector2 = ent.pos
	var label := ""
	var label_col := Color.WHITE
	if float(ent.get("rage_t", 0.0)) > 0.0:
		var pulse = 0.5 + 0.5 * sin(time * 9.0 + pos.x * 0.02)
		var crim = Color(0.72, 0.04, 0.12)
		var crim_hot = Color(1.0, 0.16, 0.24)
		# deep crimson glow hugging the hull
		glow_disc(self, pos, visual_r * (1.12 + 0.08 * pulse), crim, 0.34 + 0.14 * pulse)
		# pulsing red aura ring at the base (flattened ellipse under him)
		var base_c = pos + Vector2(0, visual_r * 0.58)
		for ring_i in 2:
			var rr = (1.0 + 0.10 * pulse - float(ring_i) * 0.16) * visual_r
			var base_pts = PackedVector2Array()
			for pi in 41:
				var pa = TAU * float(pi) / 40.0
				base_pts.append(base_c + Vector2(cos(pa) * rr, sin(pa) * rr * 0.34))
			draw_polyline(base_pts, Color(crim_hot, 0.55 - float(ring_i) * 0.22 + 0.25 * pulse),
				3.4 - float(ring_i) * 1.2, true)
		# crimson outline on the hull itself: bright rim + darker outer rim
		draw_arc(pos, visual_r * 0.99, 0, TAU, 64, Color(crim, 0.85), 6.0, true)
		draw_arc(pos, visual_r * 0.97, 0, TAU, 64, Color(crim_hot, 0.75 + 0.25 * pulse), 3.0, true)
		label = "RAGE"
		label_col = Color(1.0, 0.3, 0.32)
	elif float(ent.get("status_weak_t", 0.0)) > 0.0:
		# dimmed + slumped: dark wash over the hull, crack ticks, smoke tint
		draw_circle(pos, visual_r * 0.98, Color(0.03, 0.03, 0.05, 0.38))
		for ci in 3:
			var ca = pos.x * 0.013 + float(ci) * 2.1
			draw_line(pos + Vector2.from_angle(ca) * visual_r * 0.3,
				pos + Vector2.from_angle(ca + 0.4) * visual_r * 0.85,
				Color(0.85, 0.85, 0.88, 0.7), 2.0, true)
		label = "WEAKENED"
		label_col = Color(1.0, 0.82, 0.4)
	if float(ent.get("def_t", 0.0)) > 0.0:
		# braced: steel corner brackets framing the hull (not a bubble)
		var br = visual_r + 12.0
		var bl = visual_r * 0.42
		var bcol = Color(0.65, 0.8, 1.0, 0.9)
		for sx in [-1.0, 1.0]:
			for sy in [-1.0, 1.0]:
				var corner = pos + Vector2(sx * br, sy * br)
				draw_line(corner, corner + Vector2(-sx * bl, 0), bcol, 4.0, true)
				draw_line(corner, corner + Vector2(0, -sy * bl), bcol, 4.0, true)
		if label == "":
			label = "GUARDED"
			label_col = Color(0.65, 0.8, 1.0)
	if label != "":
		text_ink(label, pos + Vector2(-40, -visual_r - 16.0), 13, label_col, 3,
			HORIZONTAL_ALIGNMENT_CENTER, 80.0)


func draw_shield_overlay(e: Dictionary) -> void:
	var pos: Vector2 = e.pos
	if float(e.get("shield_hp", 0.0)) > 0.0:
		var smax = maxf(1.0, float(e.get("shield_max", e.shield_hp)))
		var frac = clampf(float(e.shield_hp) / smax, 0.0, 1.0)
		var col = Color(0.35, 0.95, 0.85) if selected_stage == 1 else Color(0.45, 0.85, 1.0)
		draw_visible_shield(pos, enemy_visual_radius(e), frac, col, clampf(float(e.get("shield_flash", 0.0)), 0.0, 1.0), float(e.get("shield_hit_a", 999.0)))
		# shield pips above hull bar
		var pw = 44.0
		var pip_y = pos.y - overshield_radius(enemy_visual_radius(e)) - 14.0
		draw_rect(Rect2(pos.x - pw / 2, pip_y, pw, 5), Color(0, 0, 0, 0.65))
		draw_rect(Rect2(pos.x - pw / 2 + 1, pip_y + 1, (pw - 2) * frac, 3), col)
	elif float(e.get("vuln_t", 0.0)) > 0.0:
		# vulnerable: gold dashed ring, shrinking with the window
		var vf = clampf(float(e.vuln_t) / 3.0, 0.0, 1.0)
		for seg in 8:
			var a0 = -time * 2.2 + TAU * float(seg) / 8.0
			draw_arc(pos, e.r + 10.0, a0, a0 + TAU / 8.0 - 0.22, 12,
				Color(1.0, 0.82, 0.4, 0.35 + 0.6 * vf), 3.0, true)


func draw_carrier(e: Dictionary) -> void:
	# Painted reactor barge sprite (Dec 24, Christopher: same treatment
	# as Zone 2) — gold asteroid hauler Z1 / rust-teal tug-barge Z2,
	# composited from painted parts (tools/make_reactor_sprites.py).
	# Label, rotating containment rings, core pulse, engine flare and
	# hull bar stay as code FX over the sprite. Procedural = fallback.
	var sname = "reactor_barge_z2" if selected_stage == 1 else "reactor_barge"
	if sprites.has(sname):
		var pos: Vector2 = e.pos
		var ang = float(e.get("face", 0.0))
		var fwd = Vector2.from_angle(ang)
		var side_v = fwd.orthogonal()
		var flash = clampf(e.flash, 0.0, 1.0)
		var boost = e.get("boosted", false)
		var flare = (40.0 if boost else 24.0) * (0.85 + 0.3 * sin(time * 17.0 + e.seed * 9.0))
		for sd in [-1.0, 1.0]:
			var ep = pos - fwd * 88.0 + side_v * sd * 34.0
			ink_poly(self, PackedVector2Array([ep + side_v * 9.0, ep - fwd * flare, ep - side_v * 9.0]),
				Color(1.0, 0.62, 0.2, 0.7), 1.2)
			ink_poly(self, PackedVector2Array([ep + side_v * 5.0, ep - fwd * flare * 0.62, ep - side_v * 5.0]),
				Color(1.0, 0.92, 0.6, 0.9), 0.0)
		var tint = Color.WHITE.lerp(Color(2.4, 2.4, 2.4), flash * 0.85)
		draw_sprite(sname, pos, ang, 196.0, tint, shake_offset - cam)
		var core_pulse = 0.5 + 0.5 * sin(time * 4.2 + e.seed * 8.0)
		glow_disc(self, pos, 40.0 + core_pulse * 10.0, Color(0.78, 0.57, 1.0), 0.26)
		draw_circle(pos, 6.0 + core_pulse * 1.5, Color(1.0, 0.95, 1.0, 0.7))
		for ring_i in 2:
			var rr = 30.0 + float(ring_i) * 10.0
			var ra0 = time * (1.4 if ring_i == 0 else -1.0) + e.seed * 5.0
			for seg in 3:
				draw_arc(pos, rr, ra0 + TAU * float(seg) / 3.0, ra0 + TAU * float(seg) / 3.0 + 1.35,
					20, Color(1.0, 0.82, 0.4, 0.95), 3.4, true)
				draw_circle(pos + Vector2.from_angle(ra0 + TAU * float(seg) / 3.0) * rr, 3.2,
					Color(0.35, 0.95, 0.85) if selected_stage == 1 else Color(1.0, 0.62, 0.25))
		text_ink("◆ REACTOR", pos + Vector2(-70, -overshield_radius(98.0) - 26.0), 15,
			Color(GOLD, 0.95), 4, HORIZONTAL_ALIGNMENT_CENTER, 140.0)
		if e.hp < e.max_hp:
			var bw = 64.0
			var by = pos.y - overshield_radius(98.0) - 20.0
			draw_rect(Rect2(pos.x - bw / 2, by, bw, 6), Color(0, 0, 0, 0.65))
			draw_rect(Rect2(pos.x - bw / 2 + 1, by + 1, (bw - 2) * clampf(e.hp / e.max_hp, 0.0, 1.0), 4), GOLD)
			draw_rect(Rect2(pos.x - bw / 2, by, bw, 6), INK, false, 1.0)
		return
	# Gold reactor barge: elongated tanker hull, glowing core in
	# rotating containment rings, warning stripes, side tanks.
	# Zone 1 asteroid hauler (rock clamps) / Zone 2 derelict tug-barge
	# (rust + teal, broken boom, blinking nav lights).
	var pos: Vector2 = e.pos
	var ang = float(e.get("face", 0.0))
	var fwd = Vector2.from_angle(ang)
	var side_v = fwd.orthogonal()
	var z2 = selected_stage == 1
	var hull = Color(0.42, 0.34, 0.22) if z2 else Color(0.55, 0.42, 0.2)
	var trim = Color(0.35, 0.95, 0.85) if z2 else Color(1.0, 0.62, 0.25)
	var flash = clampf(e.flash, 0.0, 1.0)
	# engine flare (bigger when boosting away)
	var boost = e.get("boosted", false)
	var flare = (34.0 if boost else 20.0) * (0.85 + 0.3 * sin(time * 17.0 + e.seed * 9.0))
	ink_poly(self, PackedVector2Array([pos - fwd * 44.0 + side_v * 13.0,
		pos - fwd * (44.0 + flare), pos - fwd * 44.0 - side_v * 13.0]),
		Color(1.0, 0.62, 0.2, 0.75), 1.2)
	ink_poly(self, PackedVector2Array([pos - fwd * 44.0 + side_v * 7.0,
		pos - fwd * (44.0 + flare * 0.62), pos - fwd * 44.0 - side_v * 7.0]),
		Color(1.0, 0.92, 0.6, 0.9), 0.0)
	# side tanks / pods
	for sd in [-1.0, 1.0]:
		var tp = pos + side_v * sd * 30.0 - fwd * 6.0
		ink_poly(self, PackedVector2Array([tp + fwd * 30.0, tp + fwd * 18.0 + side_v * sd * 11.0,
			tp - fwd * 30.0 + side_v * sd * 11.0, tp - fwd * 38.0,
			tp - fwd * 30.0 - side_v * sd * 11.0, tp + fwd * 18.0 - side_v * sd * 11.0]),
			hull.darkened(0.25).lerp(Color.WHITE, flash * 0.7), 2.2)
		# warning stripes on tanks
		for si in 3:
			var sp = tp + fwd * (-22.0 + float(si) * 20.0)
			draw_line(sp - side_v * sd * 10.0, sp + side_v * sd * 10.0 + fwd * 8.0,
				Color(1.0, 0.82, 0.4, 0.9), 4.0, true)
	# main hull: long barge, blunt bow
	ink_poly(self, PackedVector2Array([pos + fwd * 52.0, pos + fwd * 34.0 + side_v * 24.0,
		pos - fwd * 30.0 + side_v * 26.0, pos - fwd * 48.0 + side_v * 14.0,
		pos - fwd * 48.0 - side_v * 14.0, pos - fwd * 30.0 - side_v * 26.0,
		pos + fwd * 34.0 - side_v * 24.0]),
		hull.lerp(Color.WHITE, flash * 0.7), 2.6)
	# hull detail: panel seams, framed windows, bridge, rust streaks
	for pi2 in 5:
		var pp2 = pos + fwd * (38.0 - float(pi2) * 19.0)
		draw_line(pp2 - side_v * 23.0, pp2 + side_v * 23.0, Color(0, 0, 0, 0.4), 2.2, true)
		draw_line(pp2 - side_v * 23.0 + fwd * 2.0, pp2 + side_v * 23.0 + fwd * 2.0, Color(1, 1, 1, 0.18), 1.2, true)
	for wi in 6:
		var wp = pos + fwd * (34.0 - float(wi) * 15.0) + side_v * 17.0
		draw_colored_polygon(sc_rect(wp, Vector2(4.5, 3.2), ang), Color(0.05, 0.07, 0.1))
		draw_colored_polygon(sc_rect(wp, Vector2(3.2, 2.1), ang),
			Color(1.0, 0.8, 0.48, 0.65 + 0.3 * sin(time * 2.0 + float(wi))) if wi % 3 != 0 else Color(0.14, 0.2, 0.24))
	solid_poly(sc_poly(pos + fwd * 40.0, [Vector2(-12, -13), Vector2(10, -13), Vector2(16, 0),
		Vector2(10, 13), Vector2(-12, 13)], ang), hull.lightened(0.18).lerp(Color.WHITE, flash * 0.6), trim, 21)
	sc_marks(pos, ang, 37, Vector2(38, 17), Color(0.5, 0.3, 0.16), Color(0.72, 0.62, 0.44), 10)
	# deck plating + gold spine
	draw_line(pos + fwd * 46.0, pos - fwd * 42.0, Color(1.0, 0.82, 0.4, 0.85), 5.0, true)
	for pi in 4:
		var pp = pos + fwd * (30.0 - float(pi) * 20.0)
		draw_line(pp - side_v * 22.0, pp + side_v * 22.0, Color(0, 0, 0, 0.35), 2.0, true)
	if z2:
		# broken boom + rust patches + blinking nav lights
		draw_line(pos + fwd * 20.0 + side_v * 20.0, pos + fwd * 58.0 + side_v * 44.0,
			Color(0.3, 0.24, 0.18), 5.0, true)
		draw_circle(pos - fwd * 18.0 + side_v * 12.0, 9.0, Color(0.62, 0.32, 0.16, 0.8))
		draw_circle(pos + fwd * 26.0 - side_v * 10.0, 7.0, Color(0.62, 0.32, 0.16, 0.7))
		if int(time * 2.0 + e.seed * 4.0) % 2 == 0:
			draw_circle(pos + fwd * 50.0, 3.4, Color(1.0, 0.3, 0.3))
			draw_circle(pos - fwd * 46.0 + side_v * 14.0, 3.0, trim)
	else:
		# asteroid chunks clamped to the hauler's flanks
		for sd2 in [-1.0, 1.0]:
			var rp = pos + side_v * sd2 * 40.0 + fwd * 22.0
			var rock = PackedVector2Array()
			for ri in 7:
				var ra = TAU * float(ri) / 7.0 + e.seed * 6.0
				rock.append(rp + Vector2.from_angle(ra) * (11.0 + 4.0 * sin(ra * 3.0)))
			solid_poly(rock, Color(0.52, 0.44, 0.37).lerp(Color.WHITE, flash * 0.5), Color(1.0, 0.74, 0.44), int(e.seed * 91.0) + int(sd2))
	# glowing core + rotating containment rings (the prize)
	var core_pulse = 0.5 + 0.5 * sin(time * 4.2 + e.seed * 8.0)
	glow_disc(self, pos, 40.0 + core_pulse * 10.0, Color(0.78, 0.57, 1.0), 0.55)
	draw_circle(pos, 17.0, Color(0.16, 0.08, 0.3))
	draw_circle(pos, 12.5 + core_pulse * 2.0, Color(0.78, 0.57, 1.0))
	draw_circle(pos, 7.0 + core_pulse * 1.6, Color(1.0, 0.95, 1.0))
	for ring_i in 2:
		var rr = 21.0 + float(ring_i) * 7.0
		var ra0 = time * (1.4 if ring_i == 0 else -1.0) + e.seed * 5.0
		for seg in 3:
			draw_arc(pos, rr, ra0 + TAU * float(seg) / 3.0, ra0 + TAU * float(seg) / 3.0 + 1.35,
				20, Color(1.0, 0.82, 0.4, 0.95), 3.4, true)
			draw_circle(pos + Vector2.from_angle(ra0 + TAU * float(seg) / 3.0) * rr, 3.2, trim)
	# plain label above the bubble
	text_ink("◆ REACTOR", pos + Vector2(-70, -overshield_radius(enemy_visual_radius(e)) - 26.0), 15,
		Color(GOLD, 0.95), 4, HORIZONTAL_ALIGNMENT_CENTER, 140.0)
	# hull bar under label when damaged
	if e.hp < e.max_hp:
		var bw = 64.0
		var by = pos.y - overshield_radius(enemy_visual_radius(e)) - 20.0
		draw_rect(Rect2(pos.x - bw / 2, by, bw, 6), Color(0, 0, 0, 0.65))
		draw_rect(Rect2(pos.x - bw / 2 + 1, by + 1, (bw - 2) * clampf(e.hp / e.max_hp, 0.0, 1.0), 4), GOLD)
		draw_rect(Rect2(pos.x - bw / 2, by, bw, 6), INK, false, 1.0)


func draw_reactor_markers() -> void:
	# Gold edge markers so the prize ship / dropped core can be hunted
	# when off-screen. Plain diamond + label, clamped to the viewport.
	if state not in ["playing", "boss", "warning"]:
		return
	var targets: Array = []
	for e in enemies:
		if e.get("reactor", false) and not e.get("dead", false):
			targets.append(e.pos)
	for pk in pickups:
		if pk.get("reactor", false):
			targets.append(pk.pos)
	for tp in targets:
		var sp: Vector2 = tp - cam
		if sp.x > 30.0 and sp.x < W - 30.0 and sp.y > 30.0 and sp.y < H - 30.0:
			continue # on screen: label/bubble already reads
		var mp = Vector2(clampf(sp.x, 42.0, W - 42.0), clampf(sp.y, 92.0, H - 42.0))
		var pulse = 0.75 + 0.25 * sin(time * 6.0)
		if sprites.has("pickup_reactor"):
			draw_sprite("pickup_reactor", mp, -PI / 2.0, 34.0 * pulse, Color.WHITE, Vector2.ZERO)
		else:
			draw_circle(mp, 9.0 * pulse, Color(0.78, 0.57, 1.0, 0.95))
		text_ink("◆ REACTOR", mp + Vector2(-60, 30), 13, GOLD, 4,
			HORIZONTAL_ALIGNMENT_CENTER, 120.0)


func cryo_ice_len(e: Dictionary) -> float:
	# Frozen ice draw length for an enemy: sized from the ship's FULL
	# painted-sprite extent + margin — never just the hit radius and
	# never capped (Christopher Dec 26: the ice only covered the middle
	# of the bigger ships; same lesson as the overshield bubbles).
	return maxf(float(e.r) * 3.6, enemy_visual_radius(e) * 2.0 + 28.0)


func draw_cryo_overlay(pos: Vector2, r: float, stacks: int, frozen: bool, seed_v: float = 0.0, vr: float = -1.0) -> void:
	if stacks <= 0 and not frozen:
		return
	# Coverage radius: the ship's visual extent when the caller knows
	# it, so the ice/frost hug the WHOLE hull, not the hit circle.
	var cov = maxf(r, vr)
	if frozen:
		# Painted ice encasing the whole ship (Sub-Zero crystal art):
		# two crossed crystal layers sized from the full sprite extent
		# + margin, uncapped — the second layer is turned 90° so its
		# long axis covers the first layer's narrow axis.
		var ice = maxf(r * 3.6, cov * 2.0 + 28.0)
		draw_sprite("weapon_subzero", pos, seed_v, ice, Color(0.9, 1.0, 1.0, 0.96), shake_offset - cam)
		draw_sprite("fragment_palecrown", pos, -seed_v + PI / 2.0, ice * 0.94, Color(0.8, 0.97, 1.0, 0.72), shake_offset - cam)
	var n = 7 if frozen else mini(6, 2 + stacks)
	# Frost shell: solid ice facets on the hull, not a translucent blob.
	draw_arc(pos, cov + (6.0 if frozen else 3.0), seed_v, seed_v + TAU * (0.95 if frozen else 0.45 + 0.12 * float(stacks)), 28, Color(0.68, 0.97, 1.0, 0.95), 3.2 if frozen else 2.2, true)
	for i in n:
		var a = seed_v + TAU * float(i) / float(n) + sin(time * 1.7 + float(i)) * 0.05
		var base = pos + Vector2.from_angle(a) * cov * 0.8
		var tip = pos + Vector2.from_angle(a) * (cov + (18.0 if frozen else 8.0 + float(stacks) * 1.6))
		var side = Vector2.from_angle(a).orthogonal() * (5.0 if frozen else 3.6)
		draw_colored_polygon(PackedVector2Array([base + side, tip, base - side]), Color(0.72, 0.97, 1.0))
		draw_line(base, tip, Color.WHITE, 1.5, true)
	if stacks > 0 and not frozen:
		for i in stacks:
			draw_circle(pos + Vector2((float(i) - float(stacks - 1) * 0.5) * 9.0, -cov - 12.0), 3.0, Color(0.68, 0.97, 1.0))


func draw_lancer_slow_overlay(pos: Vector2, r: float, slow_t: float) -> void:
	if slow_t <= 0.0:
		return
	# Crackling blue disruption ring: slowed ships read at a glance.
	var pts = PackedVector2Array()
	for i in 17:
		var a = TAU * float(i) / 16.0
		var rr = r + 6.0 + sin(time * 31.0 + float(i) * 2.7) * 3.0
		pts.append(pos + Vector2.from_angle(a) * rr)
	draw_polyline(pts, Color(0.45, 0.82, 1.0, 0.9), 2.2, true)
	draw_arc(pos, r + 10.0, time * 5.0, time * 5.0 + PI * 1.25, 28, Color(0.85, 0.96, 1.0, 0.75), 1.6, true)


func draw_enemy(e: Dictionary) -> void:
	if e.type == "carrier":
		draw_carrier(e)
		draw_cryo_overlay(e.pos, e.r, int(e.get("cryo_stacks", 0)), float(e.get("frozen_t", 0.0)) > 0.0, float(e.get("seed", 0.0)) * TAU, enemy_visual_radius(e))
		draw_lancer_slow_overlay(e.pos, e.r, float(e.get("lancer_slow_t", 0.0)))
		draw_shield_overlay(e)
		return
	if e.type in Z2_TYPES and not e.get("reactor", false):
		draw_enemy_z2(e)
		draw_cryo_overlay(e.pos, e.r, int(e.get("cryo_stacks", 0)), float(e.get("frozen_t", 0.0)) > 0.0, float(e.get("seed", 0.0)) * TAU, enemy_visual_radius(e))
		draw_lancer_slow_overlay(e.pos, e.r, float(e.get("lancer_slow_t", 0.0)))
		draw_shield_overlay(e)
		return
	var ename = "miniboss" if e.get("reactor", false) else e.type
	if sprites.has(ename):
		var pos: Vector2 = e.pos
		var ang = e.t * 1.2 if e.type == "mine" else (player.pos - pos).angle()
		# engine glow behind hull
		if e.type != "mine":
			var back = pos - Vector2.from_angle(ang) * e.r * 1.15
			draw_circle(back, e.r * 0.42, Color(0.4, 0.7, 1.0, 0.30))
			draw_circle(back, e.r * 0.22, Color(0.8, 0.93, 1.0, 0.55))
		var variant_tints = [Color.WHITE, Color(1.08, 0.96, 0.85), Color(0.9, 1.05, 0.95), Color(1.05, 0.88, 0.95)]
		var etint = variant_tints[e.get("variant", 0) % 4]
		if e.flash > 0.0:
			var f = clampf(e.flash, 0.0, 1.0)
			etint = etint.lerp(Color(2.4, 2.4, 2.4), f * 0.85)
		draw_sprite(ename, pos, ang, enemy_sprite_len(e.type, e.r, e.get("reactor", false)),
			etint, shake_offset - cam)
		if e.type == "mine":
			var blink_on = int(time * 1000.0 / 300.0) % 2 == 0
			if blink_on:
				draw_circle(pos, e.r * 0.5, Color(1.0, 0.15, 0.25, 0.35))
		if e.type == "bulwark" and e.hp < e.max_hp:
			draw_rect(Rect2(pos.x - 26, pos.y - e.r - 16, 52, 6), Color(0, 0, 0, 0.6))
			draw_rect(Rect2(pos.x - 25, pos.y - e.r - 15, 50.0 * clampf(e.hp / e.max_hp, 0.0, 1.0), 4), ORANGE)
			draw_rect(Rect2(pos.x - 26, pos.y - e.r - 16, 52, 6), INK, false, 1.0)
		if e.flash > 0.0:
			var ring = PackedVector2Array()
			for i in 12:
				ring.append(pos + Vector2.from_angle(e.t * 4.0 + TAU * float(i) / 12.0) * (e.r + 3.0))
			outline_pts(self, ring, Color(1, 1, 1, clampf(e.flash, 0.0, 1.0)), 1.8)
		draw_cryo_overlay(e.pos, e.r, int(e.get("cryo_stacks", 0)), float(e.get("frozen_t", 0.0)) > 0.0, float(e.get("seed", 0.0)) * TAU, enemy_visual_radius(e))
		draw_lancer_slow_overlay(e.pos, e.r, float(e.get("lancer_slow_t", 0.0)))
		draw_shield_overlay(e)
		return
	draw_enemy_procedural(e)
	draw_cryo_overlay(e.pos, e.r, int(e.get("cryo_stacks", 0)), float(e.get("frozen_t", 0.0)) > 0.0, float(e.get("seed", 0.0)) * TAU, enemy_visual_radius(e))
	draw_lancer_slow_overlay(e.pos, e.r, float(e.get("lancer_slow_t", 0.0)))
	draw_shield_overlay(e)


func draw_enemy_procedural(e: Dictionary) -> void:
	var variant: int = e.get("variant", 0)
	var palettes = [[Color(0.54, 0.58, 0.72), Color(0.29, 0.32, 0.47), Color(0.14, 0.16, 0.28)],
		[Color(0.69, 0.53, 0.31), Color(0.43, 0.32, 0.15), Color(0.22, 0.16, 0.06)],
		[Color(0.48, 0.62, 0.49), Color(0.27, 0.38, 0.29), Color(0.12, 0.2, 0.14)],
		[Color(0.66, 0.42, 0.48), Color(0.43, 0.23, 0.29), Color(0.2, 0.09, 0.12)]]
	var pal = palettes[variant]
	if e.get("reactor", false):
		pal = [Color(1.0, 0.85, 0.45), Color(0.85, 0.62, 0.16), Color(0.45, 0.3, 0.06)]
	var hi = pal[0]
	var mid = pal[1]
	var lo = pal[2]
	var pos: Vector2 = e.pos
	var r: float = e.r
	var ang = 0.0
	if e.type == "mine":
		ang = e.t * 1.2
	else:
		ang = (player.pos - pos).angle()
	var size_sc = r / 27.0 if e.type == "bulwark" else 1.0
	var sx = (0.92 + variant * 0.07) * size_sc
	var sy = (1.08 - variant * 0.06) * size_sc
	var panel_col = Color(0.04, 0.05, 0.09, 0.5)
	match e.type:
		"drifter":
			draw_exhaust(pos, ang, sx, sy, Vector2(-19, 0), 20.0, 3.6, Color(0.55, 0.75, 1.0))
			hp_grad([Vector2(25, 0), Vector2(13, -6), Vector2(-4, -8.6), Vector2(-18, -6), Vector2(-21, 0),
				Vector2(-18, 6.6), Vector2(-2, 8.6), Vector2(13, 6)], pos, ang, sx, sy, hi, lo, -9.0, 9.0, 2.6)
			hp_rect(-16, -11, 15, 5.4, pos, ang, sx, sy, lo, 2.0)
			hp_rect(4, 3.4, 13, 4.6, pos, ang, sx, sy, BRASS, 2.0)
			hp_ellipse(Vector2(13, -1), 5.6, 3.0, 0.0, pos, ang, sx, sy, CYAN, 1.8)
			hp_ellipse(Vector2(15, -2.2), 2.0, 1.0, -0.4, pos, ang, sx, sy, Color(1, 1, 1, 0.85), 0.0)
			draw_antenna(pos, ang, sx, sy, Vector2(-12, -8), Vector2(-19, -19), variant)
			hp_rect(-8, -8.4, 7, 3, pos, ang, sx, sy, Color(0.85, 0.02, 0.16), 1.4)
			hp_line(Vector2(-12, -7), Vector2(-12, 7), pos, ang, sx, sy, panel_col, 1.0)
			hp_line(Vector2(4, -7), Vector2(4, 7), pos, ang, sx, sy, panel_col, 1.0)
			hp_rivets(Vector2(-14, 6.2), Vector2(10, 6.2), 6, pos, ang, sx, sy)
			hp_hatch(Vector2(-8, 3.5), 16.0, 4.0, pos, ang, sx, sy)
		"dart":
			draw_exhaust(pos, ang, sx, sy, Vector2(-16, 0), 24.0, 3.2, Color(0.55, 0.75, 1.0))
			hp_grad([Vector2(28, 0), Vector2(8, -4), Vector2(-4, -6), Vector2(-18, -19), Vector2(-13, -3),
				Vector2(-19, 0), Vector2(-13, 3), Vector2(-18, 19), Vector2(-4, 6), Vector2(8, 4)],
				pos, ang, sx, sy, hi, lo, -11.0, 11.0, 2.6)
			hp_poly([Vector2(28, 0), Vector2(11, -2.8), Vector2(11, 2.8)], pos, ang, sx, sy, Color(0.08, 0.08, 0.12), 1.8)
			for side in [-1.0, 1.0]:
				hp_rect(-2, side * 11 - 1.7, 15, 3.4, pos, ang, sx, sy, GOLD, 1.8)
			hp_ellipse(Vector2(3, 0), 5.4, 2.6, 0.0, pos, ang, sx, sy, RED, 1.8)
			hp_ellipse(Vector2(4.5, -0.8), 1.8, 0.8, -0.3, pos, ang, sx, sy, Color(1, 1, 1, 0.85), 0.0)
			draw_antenna(pos, ang, sx, sy, Vector2(-10, -5), Vector2(-19, -15), variant)
			hp_line(Vector2(-8, -5), Vector2(-8, 5), pos, ang, sx, sy, panel_col, 1.0)
			hp_line(Vector2(6, -4), Vector2(6, 4), pos, ang, sx, sy, panel_col, 1.0)
			hp_rivets(Vector2(-12, 3.4), Vector2(8, 3.4), 5, pos, ang, sx, sy, Color(BRASS, 0.8), 0.9)
		"weaver":
			for side in [-1.0, 1.0]:
				draw_exhaust(pos, ang, sx, sy, Vector2(-20, side * 11), 18.0, 3.4, Color(0.55, 0.75, 1.0))
				hp_grad([Vector2(15, side * 11), Vector2(2, side * 5.6), Vector2(-17, side * 6), Vector2(-21, side * 11),
					Vector2(-17, side * 16), Vector2(2, side * 16.4)], pos, ang, sx, sy, hi, lo, -16.0, 16.0, 2.6)
				hp_rect(11, side * 11 - 2.2, 14, 4.4, pos, ang, sx, sy, BRASS, 1.8)
				var muzzle = hp_pt(Vector2(26, side * 11), pos, ang, sx, sy)
				glow_disc(self, muzzle, 8.0 + 2.0 * sin(time * 6.0 + side), PINK, 0.5)
				draw_circle(muzzle, 3.0, PINK)
				draw_antenna(pos, ang, sx, sy, Vector2(-8, side * 7), Vector2(-16, side * 19), variant)
			hp_grad([Vector2(21, 0), Vector2(6, -8), Vector2(-12, -7), Vector2(-18, 0), Vector2(-12, 7), Vector2(6, 8)],
				pos, ang, sx, sy, hi, lo, -8.0, 8.0, 2.6)
			hp_ellipse(Vector2(9, 0), 6.0, 3.2, 0.0, pos, ang, sx, sy, CYAN, 1.8)
			hp_ellipse(Vector2(11, -1.2), 2.2, 1.0, -0.4, pos, ang, sx, sy, Color(1, 1, 1, 0.85), 0.0)
			hp_rect(-14, -3, 8, 6, pos, ang, sx, sy, Color(0.85, 0.02, 0.16), 1.6)
			hp_line(Vector2(-10, -7), Vector2(-10, 7), pos, ang, sx, sy, panel_col, 1.0)
			hp_line(Vector2(2, -8), Vector2(2, 8), pos, ang, sx, sy, panel_col, 1.0)
			hp_rivets(Vector2(-14, 6), Vector2(10, 6), 6, pos, ang, sx, sy)
			hp_hatch(Vector2(-6, 3.5), 14.0, 4.0, pos, ang, sx, sy)
		"bulwark":
			draw_exhaust(pos, ang, sx, sy, Vector2(-34, -10), 22.0, 3.8, Color(0.55, 0.75, 1.0))
			draw_exhaust(pos, ang, sx, sy, Vector2(-34, 10), 22.0, 3.8, Color(0.55, 0.75, 1.0))
			draw_exhaust(pos, ang, sx, sy, Vector2(-36, 0), 26.0, 4.2, Color(0.55, 0.75, 1.0))
			hp_grad([Vector2(42, 0), Vector2(24, -12), Vector2(2, -17), Vector2(-24, -19), Vector2(-35, -8),
				Vector2(-30, 0), Vector2(-35, 8), Vector2(-24, 19), Vector2(2, 17), Vector2(24, 12)],
				pos, ang, sx, sy, hi, lo, -20.0, 20.0, 2.8)
			hp_rect(-20, -15, 17, 11, pos, ang, sx, sy, lo, 2.0)
			hp_rect(4, 5, 16, 10, pos, ang, sx, sy, hi, 2.0)
			hp_rect(-6, -6, 13, 9, pos, ang, sx, sy, Color(0.43, 0.23, 0.08), 2.0)
			for side in [-1.0, 1.0]:
				for gi in 3:
					hp_rect(-14 + gi * 15, side * 14.5 - 2.6, 12, 5.2, pos, ang, sx, sy, BRASS, 1.8)
				draw_antenna(pos, ang, sx, sy, Vector2(-24, side * 16), Vector2(-34, side * 29), variant)
			var eye = hp_pt(Vector2(-16, 0), pos, ang, sx, sy)
			glow_disc(self, eye, 20.0, ORANGE, 0.5)
			draw_circle(eye, 7.6 * size_sc, ORANGE)
			outline_pts(self, ellipse_pts(eye, 7.6 * size_sc, 7.6 * size_sc), INK, 2.2)
			draw_circle(eye, 3.2 * size_sc, Color.WHITE)
			hp_ellipse(Vector2(24, 0), 6.4, 3.4, 0.0, pos, ang, sx, sy, CYAN, 1.8)
			for wi in 5:
				hp_rect(-28 + wi * 7, -1.6, 3.6, 3.2, pos, ang, sx, sy, Color(GOLD, 0.85), 0.0)
			hp_line(Vector2(-24, -16), Vector2(-24, 16), pos, ang, sx, sy, panel_col, 1.0)
			hp_line(Vector2(12, -14), Vector2(12, 14), pos, ang, sx, sy, panel_col, 1.0)
			hp_rivets(Vector2(-28, -12.4), Vector2(24, -12.4), 9, pos, ang, sx, sy)
			hp_rivets(Vector2(-28, 12.4), Vector2(24, 12.4), 9, pos, ang, sx, sy)
			hp_hatch(Vector2(-14, 10), 24.0, 6.0, pos, ang, sx, sy)
			if e.hp < e.max_hp:
				draw_rect(Rect2(pos.x - 26, pos.y - r - 16, 52, 6), Color(0, 0, 0, 0.6))
				draw_rect(Rect2(pos.x - 25, pos.y - r - 15, 50.0 * clampf(e.hp / e.max_hp, 0.0, 1.0), 4), ORANGE)
				draw_rect(Rect2(pos.x - 26, pos.y - r - 16, 52, 6), INK, false, 1.0)
		"mine":
			for i in 8:
				var a = TAU * float(i) / 8.0
				var spike = [Vector2.from_angle(a) * 9.0, Vector2.from_angle(a + 0.26) * 9.0, Vector2.from_angle(a + 0.13) * 21.0]
				hp_poly(spike, pos, ang, 1.0, 1.0, mid, 2.2)
				draw_circle(hp_pt(Vector2.from_angle(a + 0.13) * 20.0, pos, ang, 1.0, 1.0), 1.8, RED)
			grad_poly(self, ellipse_pts(pos, 13.5, 13.5, 0, 32), hi, lo, pos.y - 13.5, pos.y + 13.5, 2.6)
			draw_arc(pos, 10.5, 0, TAU, 36, BRASS, 2.6, true)
			hp_line(Vector2(-8, -8), Vector2(8, 8), pos, ang, 1.0, 1.0, Color(0.04, 0.04, 0.09, 0.45), 1.0)
			hp_line(Vector2(-8, 8), Vector2(8, -8), pos, ang, 1.0, 1.0, Color(0.04, 0.04, 0.09, 0.45), 1.0)
			hp_rivets(Vector2(-8, -11), Vector2(8, -11), 5, pos, ang, 1.0, 1.0)
			var blink_on = int(time * 1000.0 / 300.0) % 2 == 0
			hp_ellipse(Vector2(0, 0), 6.4, 4.2, 0.0, pos, ang, 1.0, 1.0, RED if blink_on else Color(0.54, 0.06, 0.13), 1.8)
			hp_ellipse(Vector2(1.8, 0), 1.6, 3.2, 0.0, pos, ang, 1.0, 1.0, INK, 0.0)
			if blink_on:
				glow_disc(self, pos, 16.0, RED, 0.35)
	# variant fittings (non-mine)
	if e.type != "mine":
		if variant == 1:
			hp_poly([Vector2(r + 15, 0), Vector2(r + 2, -4), Vector2(r + 2, 4)], pos, ang, sx, sy, Color(0.78, 0.8, 0.85), 2.0)
		elif variant == 2:
			for side in [-1.0, 1.0]:
				hp_line(Vector2(-r, side * r * 0.55), Vector2(r * 0.8, side * r * 0.55), pos, ang, sx, sy, GOLD, 3.0)
		elif variant == 3:
			hp_rect(-0.7 * r, -0.8 * r, 0.9 * r, 5, pos, ang, sx, sy, Color(0.08, 0.08, 0.12), 1.6)
			for li in 3:
				hp_rect(-0.62 * r + li * 0.28 * r, -0.8 * r + 1.2, 3.4, 2.6, pos, ang, sx, sy, RED, 0.0)
		# detail pass 2: panels, rivets, vent, hull number, warning stripe, specular
		hp_line(Vector2(r * 0.7, -r * 0.34), Vector2(-r * 0.8, -r * 0.4), pos, ang, sx, sy, panel_col, 1.0)
		hp_line(Vector2(r * 0.7, r * 0.34), Vector2(-r * 0.8, r * 0.4), pos, ang, sx, sy, panel_col, 1.0)
		hp_line(Vector2(r * 0.25, -r * 0.52), Vector2(r * 0.25, r * 0.52), pos, ang, sx, sy, panel_col, 1.0)
		hp_line(Vector2(-r * 0.35, -r * 0.55), Vector2(-r * 0.35, r * 0.55), pos, ang, sx, sy, panel_col, 1.0)
		hp_rivets(Vector2(r * 0.65, -r * 0.3), Vector2(r * 0.65 - 6 * r * 0.21, -r * 0.3), 7, pos, ang, sx, sy)
		hp_rivets(Vector2(r * 0.65, r * 0.3), Vector2(r * 0.65 - 6 * r * 0.21, r * 0.3), 7, pos, ang, sx, sy)
		hp_rect(-0.62 * r, -0.2 * r, 0.34 * r, 0.4 * r, pos, ang, sx, sy, Color(0.08, 0.09, 0.14), 1.2)
		for vi in 3:
			hp_line(Vector2(-0.56 * r + vi * 0.11 * r, -0.14 * r), Vector2(-0.56 * r + vi * 0.11 * r, 0.14 * r),
				pos, ang, sx, sy, Color(0.67, 0.78, 0.94, 0.65), 1.0)
		hp_rect(0.42 * r, 0.4 * r, 0.3 * r, 2.4, pos, ang, sx, sy, Color(0.91, 0.71, 0.0), 0.0)
		for ti in 3:
			hp_line(Vector2(0.46 * r + ti * 0.1 * r, 0.4 * r), Vector2(0.43 * r + ti * 0.1 * r, 0.4 * r + 2.4),
				pos, ang, sx, sy, INK, 1.2)
		hp_line(Vector2(r * 0.55, -r * 0.12), Vector2(r * 0.3, -r * 0.2), pos, ang, sx, sy, Color(0.92, 0.98, 1.0, 0.85), 1.4)
		var np = hp_pt(Vector2(-0.05 * r, -0.42 * r), pos, ang, sx, sy)
		draw_set_transform(np + shake_offset - cam, ang + PI / 2, Vector2.ONE)
		var nsize = maxi(7, int(r * 0.42))
		draw_string(font, Vector2(-14, nsize * 0.36), str(11 + variant * 17), HORIZONTAL_ALIGNMENT_CENTER, 28.0, nsize, Color(0.94, 0.96, 1.0, 0.85))
		draw_set_transform(wbase(), 0.0, wzoomv())
	# hit-flash spinning ring
	if e.flash > 0.0:
		draw_circle(pos, r, Color(1, 1, 1, e.flash * 0.28))
		var ring = PackedVector2Array()
		for i in 12:
			ring.append(pos + Vector2.from_angle(e.t * 4.0 + TAU * float(i) / 12.0) * (r + 3.0))
		outline_pts(self, ring, INK, 3.4)
		outline_pts(self, ring, Color(1, 1, 1, clampf(e.flash, 0.0, 1.0)), 1.8)




func draw_z2_detail(e: Dictionary, ang: float) -> void:
	# Zone 2 parity pass (Dec 24): Zone 1 enemies are painted sprites
	# plus a procedural detail pass (variants, panels, rivets, vents,
	# hull numbers, warning stripes, specular). Zone 2 hulls were
	# single-palette procedural — this overlay gives every derelict
	# craft the same finish: variant fittings, rust streaks, lit
	# windows, faction stencil, damage cracks. Quality-gated.
	if quality == 2:
		return
	var pos: Vector2 = e.pos
	var r: float = e.r
	var variant: int = int(e.get("variant", 0)) % 4
	var seed_i = int(float(e.get("seed", 0.0)) * 997.0)
	var frac = clampf(float(e.hp) / maxf(1.0, float(e.max_hp)), 0.0, 1.0)
	var panel_col = Color(0.03, 0.06, 0.07, 0.55)
	var rust = Color(0.58, 0.36, 0.2)
	var accent = [Color(0.35, 0.95, 0.85), Color(1.0, 0.62, 0.25),
		Color(0.55, 0.85, 1.0), Color(0.95, 0.45, 0.55)][variant]
	if e.type in ["scrap", "scrapmine"]:
		# teeth ring + core housing bolts + warning chevrons
		for ti in 8:
			var ta = e.t * 2.0 + TAU * float(ti) / 8.0
			var tp = pos + Vector2.from_angle(ta) * (r * 0.78)
			draw_colored_polygon(PackedVector2Array([tp,
				tp + Vector2.from_angle(ta + 2.7) * 6.0,
				tp + Vector2.from_angle(ta - 2.7) * 6.0]), Color(0.72, 0.78, 0.8))
		for bi in 6:
			var bp = pos + Vector2.from_angle(TAU * float(bi) / 6.0 + 0.3) * (r * 0.6)
			draw_circle(bp, 1.7, Color(0.1, 0.14, 0.16))
			draw_circle(bp + Vector2(-0.5, -0.5), 0.8, Color(0.9, 0.95, 0.96, 0.9))
		if quality == 0:
			hp_rivets(Vector2(-r * 0.7, r * 0.55), Vector2(r * 0.7, r * 0.55), 5, pos, ang, 1.0, 1.0)
	else:
		# panel seams, rivet rows, vent, specular — mirrors Z1 detail pass 2
		hp_line(Vector2(r * 0.72, -r * 0.36), Vector2(-r * 0.85, -r * 0.44), pos, ang, 1.0, 1.0, panel_col, 1.0)
		hp_line(Vector2(r * 0.72, r * 0.36), Vector2(-r * 0.85, r * 0.44), pos, ang, 1.0, 1.0, panel_col, 1.0)
		hp_line(Vector2(r * 0.22, -r * 0.58), Vector2(r * 0.22, r * 0.58), pos, ang, 1.0, 1.0, panel_col, 1.0)
		hp_line(Vector2(-r * 0.38, -r * 0.6), Vector2(-r * 0.38, r * 0.6), pos, ang, 1.0, 1.0, panel_col, 1.0)
		hp_rivets(Vector2(r * 0.66, -r * 0.3), Vector2(-r * 0.72, -r * 0.36), 7, pos, ang, 1.0, 1.0)
		hp_rivets(Vector2(r * 0.66, r * 0.3), Vector2(-r * 0.72, r * 0.36), 7, pos, ang, 1.0, 1.0)
		hp_rect(-0.66 * r, -0.22 * r, 0.36 * r, 0.44 * r, pos, ang, 1.0, 1.0, Color(0.05, 0.08, 0.1), 1.2)
		for vi in 3:
			hp_line(Vector2(-0.6 * r + vi * 0.12 * r, -0.15 * r), Vector2(-0.6 * r + vi * 0.12 * r, 0.15 * r),
				pos, ang, 1.0, 1.0, Color(0.45, 0.9, 0.85, 0.6), 1.0)
		hp_line(Vector2(r * 0.58, -r * 0.14), Vector2(r * 0.3, -r * 0.24), pos, ang, 1.0, 1.0,
			Color(0.92, 1.0, 0.98, 0.85), 1.4)
		# rust streaks bleeding aft + chipped paint speckle (seeded)
		for m in (6 if quality == 0 else 3):
			var lx = (lvl_hash(seed_i + m * 29) * 1.5 - 0.85) * r
			var ly = (lvl_hash(seed_i + m * 41) * 1.1 - 0.55) * r
			hp_line(Vector2(lx, ly), Vector2(lx - r * (0.22 + lvl_hash(seed_i + m) * 0.3), ly + 1.5),
				pos, ang, 1.0, 1.0, Color(rust, 0.55), 2.2)
			var cp = hp_pt(Vector2(lx + 3.0, ly - 2.0), pos, ang, 1.0, 1.0)
			draw_circle(cp, 1.6, Color(0.78, 0.84, 0.84, 0.7))
		# lit portholes + faction stripe in variant accent
		for wi in 3:
			var wp = hp_pt(Vector2(-0.1 * r + wi * 0.3 * r, -0.48 * r), pos, ang, 1.0, 1.0)
			draw_circle(wp, 2.3, Color(0.04, 0.07, 0.08))
			draw_circle(wp, 1.5, Color(1.0, 0.8, 0.45) if (wi + variant) % 3 != 0 else Color(0.2, 0.34, 0.36))
		hp_rect(0.38 * r, 0.42 * r, 0.34 * r, 2.6, pos, ang, 1.0, 1.0, accent, 0.0)
		for ti in 3:
			hp_line(Vector2(0.43 * r + ti * 0.11 * r, 0.42 * r), Vector2(0.4 * r + ti * 0.11 * r, 0.42 * r + 2.6),
				pos, ang, 1.0, 1.0, INK, 1.2)
		# variant fittings, like Z1: ram prow / gold rails / light bar / antenna
		if variant == 1:
			hp_poly([Vector2(r + 14, 0), Vector2(r + 1, -4.5), Vector2(r + 1, 4.5)], pos, ang, 1.0, 1.0, rust, 2.0)
		elif variant == 2:
			for side in [-1.0, 1.0]:
				hp_line(Vector2(-r * 0.95, side * r * 0.62), Vector2(r * 0.75, side * r * 0.62), pos, ang, 1.0, 1.0, accent, 2.6)
		elif variant == 3:
			hp_rect(-0.72 * r, -0.85 * r, 0.92 * r, 5, pos, ang, 1.0, 1.0, Color(0.06, 0.09, 0.11), 1.6)
			for li in 3:
				hp_rect(-0.64 * r + li * 0.3 * r, -0.85 * r + 1.2, 3.6, 2.6, pos, ang, 1.0, 1.0, accent, 0.0)
		else:
			draw_antenna(pos, ang, 1.0, 1.0, Vector2(-r * 0.55, -r * 0.5), Vector2(-r * 0.95, -r * 0.95), variant)
		# hull stencil number, readable at play size on big hulls
		if r >= 15.0 and quality == 0:
			var np = hp_pt(Vector2(-0.02 * r, 0.52 * r), pos, ang, 1.0, 1.0)
			draw_set_transform(np + shake_offset - cam, ang + PI / 2, Vector2.ONE)
			var nsize = maxi(7, int(r * 0.4))
			draw_string(font, Vector2(-14, nsize * 0.36), "S" + str(7 + variant * 13 + seed_i % 40),
				HORIZONTAL_ALIGNMENT_CENTER, 28.0, nsize, Color(0.88, 0.97, 0.94, 0.8))
			draw_set_transform(wbase(), 0.0, wzoomv())
	# per-type fittings
	match e.type:
		"boarder":
			# harpoon cable spool + grapple teeth on the claws
			hp_ellipse(Vector2(-12, 0), 6.0, 6.0, 0.0, pos, ang, 1.0, 1.0, Color(0.16, 0.2, 0.22), 1.8)
			hp_ellipse(Vector2(-12, 0), 3.2, 3.2, 0.0, pos, ang, 1.0, 1.0, rust, 0.0)
			for side in [-1.0, 1.0]:
				for gi in 3:
					hp_line(Vector2(18 + gi * 3, side * (8 + gi * 1.6)), Vector2(24 + gi * 3, side * (11 + gi * 1.6)),
						pos, ang, 1.0, 1.0, Color(0.85, 0.9, 0.9), 1.6)
		"welder":
			# gas tanks + pressure gauges + cable to the cutting arm
			for side in [-1.0, 1.0]:
				hp_rect(-17, side * 7 - 3.4, 15, 6.8, pos, ang, 1.0, 1.0,
					Color(0.3, 0.62, 0.6) if side < 0.0 else rust, 1.8)
				var gp = hp_pt(Vector2(-4, side * 7), pos, ang, 1.0, 1.0)
				draw_circle(gp, 2.8, Color(0.92, 0.95, 0.9))
				draw_line(gp, gp + Vector2.from_angle(time * 3.0 + side) * 2.2, RED, 1.2, true)
			hp_line(Vector2(-8, 5), Vector2(10, 2), pos, ang, 1.0, 1.0, Color(0.12, 0.14, 0.16), 2.4)
		"sniper":
			# scope, muzzle brake, stabilizer fins, rangefinder blink
			hp_rect(2, -6.5, 13, 4.4, pos, ang, 1.0, 1.0, Color(0.14, 0.18, 0.24), 1.6)
			var sp = hp_pt(Vector2(16, -4.3), pos, ang, 1.0, 1.0)
			draw_circle(sp, 2.6, Color(0.55, 0.85, 1.0))
			draw_circle(sp + Vector2(-0.8, -0.8), 1.0, Color.WHITE)
			for bi in 3:
				hp_rect(28 + bi * 4, -3.2, 2.2, 6.4, pos, ang, 1.0, 1.0, Color(0.36, 0.42, 0.48), 1.2)
			for side in [-1.0, 1.0]:
				hp_poly([Vector2(-14, side * 9), Vector2(-24, side * 19), Vector2(-6, side * 13)],
					pos, ang, 1.0, 1.0, Color(0.3, 0.46, 0.48), 1.8)
		"tug":
			# tow hook, hanging chains, container clamps, beacon
			var hook = hp_pt(Vector2(-30, 0), pos, ang, 1.0, 1.0)
			draw_arc(hook, 6.0, ang + 2.4, ang + 5.6, 14, Color(0.8, 0.84, 0.86), 3.0, true)
			for side in [-1.0, 1.0]:
				var chain = PackedVector2Array()
				for cseg in 7:
					var ct = float(cseg) / 6.0
					chain.append(hp_pt(Vector2(-24 - ct * 14.0, side * (12.0 - ct * 5.0) + sin(ct * PI) * 4.0),
						pos, ang, 1.0, 1.0))
				draw_polyline(chain, Color(0.14, 0.17, 0.19), 3.2, true)
				draw_polyline(chain, Color(0.66, 0.74, 0.74), 1.5, true)
				hp_rect(-2, side * 15 - 3, 12, 6, pos, ang, 1.0, 1.0, rust, 1.6)
			var bc = hp_pt(Vector2(-6, -15), pos, ang, 1.0, 1.0)
			var bon = int(time * 1000.0 / 420.0) % 2 == 0
			glow_disc(self, bc, 11.0, Color(1.0, 0.62, 0.25), 0.6 if bon else 0.12)
			draw_circle(bc, 2.8, Color(1.0, 0.72, 0.35) if bon else Color(0.45, 0.28, 0.14))
		"minelayer":
			# mine rack rails + loading crane + hazard chevrons aft
			for side in [-1.0, 1.0]:
				hp_line(Vector2(-20, side * 11), Vector2(8, side * 11), pos, ang, 1.0, 1.0,
					Color(0.7, 0.76, 0.76), 2.4)
			hp_line(Vector2(4, -12), Vector2(-14, -18), pos, ang, 1.0, 1.0, rust, 4.0)
			hp_line(Vector2(-14, -18), Vector2(-14, -10), pos, ang, 1.0, 1.0, Color(0.7, 0.72, 0.7), 1.8)
			for hi in 4:
				hp_line(Vector2(-21 + hi * 2.0, -8 + hi * 5.0), Vector2(-16 + hi * 2.0, -12 + hi * 5.0),
					pos, ang, 1.0, 1.0, Color(0.95, 0.76, 0.2), 2.6)
		"magnet":
			# copper coil windings on the poles + capacitor bank + cables
			for side in [-1.0, 1.0]:
				for wi in 4:
					hp_line(Vector2(10 + wi * 4.2, side * 8), Vector2(10 + wi * 4.2, side * 18),
						pos, ang, 1.0, 1.0, Color(0.85, 0.52, 0.25), 2.4)
				hp_line(Vector2(6, side * 10), Vector2(-14, side * 6), pos, ang, 1.0, 1.0,
					Color(0.12, 0.14, 0.18), 2.6)
			for ci2 in 3:
				hp_rect(-20, -9 + ci2 * 7, 8, 5.4, pos, ang, 1.0, 1.0, Color(0.42, 0.3, 0.62), 1.4)
				var lp = hp_pt(Vector2(-16, -6.3 + ci2 * 7), pos, ang, 1.0, 1.0)
				draw_circle(lp, 1.6, Color(0.85, 0.65, 1.0) if int(time * 3.0 + ci2) % 3 != 0 else Color(0.3, 0.2, 0.45))
		"fuelpod":
			# pressure gauge, valve wheel, feed pipes, flame stencil
			var gp2 = hp_pt(Vector2(10, -8), pos, ang, 1.0, 1.0)
			draw_circle(gp2, 4.2, Color(0.92, 0.94, 0.9))
			outline_pts(self, ellipse_pts(gp2, 4.2, 4.2), INK, 1.4)
			draw_line(gp2, gp2 + Vector2.from_angle(-2.2 + frac * 2.6) * 3.2, RED, 1.4, true)
			var vw = hp_pt(Vector2(-14, 9), pos, ang, 1.0, 1.0)
			draw_arc(vw, 5.0, 0, TAU, 18, Color(0.85, 0.25, 0.2), 2.4, true)
			for spi in 3:
				draw_line(vw, vw + Vector2.from_angle(TAU * float(spi) / 3.0 + time * 0.4) * 5.0,
					Color(0.85, 0.25, 0.2), 1.8, true)
			hp_line(Vector2(-12, -9), Vector2(12, -9), pos, ang, 1.0, 1.0, Color(0.35, 0.4, 0.42), 3.0)
			hp_line(Vector2(-12, 9), Vector2(12, 9), pos, ang, 1.0, 1.0, Color(0.35, 0.4, 0.42), 3.0)
	# damage state: scorch + cracks as hull falls (Z1 bosses crack too)
	if frac < 0.62:
		var cracks = 2 if frac > 0.34 else 4
		for k in cracks:
			var ca2 = lvl_hash(seed_i + k * 53) * TAU
			var cp3 = pos + Vector2.from_angle(ca2) * r * 0.4
			draw_polyline(PackedVector2Array([cp3,
				cp3 + Vector2.from_angle(ca2 + 0.6) * r * 0.34,
				cp3 + Vector2.from_angle(ca2 + 0.1) * r * 0.62]),
				Color(0.05, 0.05, 0.07, 0.8), 1.8, true)
			draw_circle(cp3, r * 0.2, Color(0.08, 0.07, 0.07, 0.4))
		if frac < 0.34 and quality == 0:
			var ember = pos + Vector2.from_angle(lvl_hash(seed_i + 7) * TAU) * r * 0.45
			glow_disc(self, ember, 12.0, Color(1.0, 0.5, 0.18), 0.5 + 0.3 * sin(time * 13.0 + seed_i))


func draw_enemy_z2_sprite(e: Dictionary, pos: Vector2, r: float, ang: float) -> void:
	# Painted hull + gameplay overlays only (telegraphs, exhaust, hp bar,
	# shield plate, blink rings, damage cracks). No flat body shapes.
	var dashing = e.type == "boarder" and float(e.get("dash_t", 0.0)) > 0.0
	if dashing:
		ang = e.get("dash_dir", Vector2.DOWN).angle()
	# --- telegraphs under hull ---
	match e.type:
		"welder":
			if e.get("beam_state", "") == "charge":
				var bd: Vector2 = e.get("beam_dir", Vector2.DOWN)
				draw_line(pos, pos + bd * 400.0, Color(1.0, 0.85, 0.3, 0.35 + 0.3 * sin(time * 24.0)), 2.0, true)
			elif e.get("beam_state", "") == "fire":
				var bd2: Vector2 = e.get("beam_dir", Vector2.DOWN)
				draw_line(pos, pos + bd2 * 400.0, Color(1.0, 0.7, 0.2, 0.35), 11.0, true)
				draw_line(pos, pos + bd2 * 400.0, Color(1.0, 0.95, 0.75), 3.4, true)
				glow_disc(self, pos + bd2 * 26.0, 22.0, Color(1.0, 0.85, 0.3), 0.8)
		"sniper":
			if e.get("aim_state", "") == "aim":
				var ad: Vector2 = e.get("aim_dir", Vector2.DOWN)
				draw_line(pos, pos + ad * 640.0, Color(1.0, 0.25, 0.3, 0.4 + 0.3 * sin(time * 18.0)), 1.6, true)
				draw_circle(pos + ad * 640.0, 4.0, Color(1.0, 0.25, 0.3, 0.8))
		"magnet":
			for ri in 2:
				var rr = 30.0 + fmod(time * 46.0 + float(ri) * 23.0, 46.0)
				draw_arc(pos, rr, 0, TAU, 36, Color(0.75, 0.45, 1.0, 0.4 * (1.0 - (rr - 30.0) / 46.0)), 2.2, true)
		"fuelpod":
			var pulse = 1.0 + sin(time * 9.0 + e.seed * 20.0) * 0.08
			glow_disc(self, pos, 30.0 * pulse, Color(1.0, 0.5, 0.18), 0.5)
		"scrapmine":
			var armed = float(e.get("arm_t", 0.0)) <= 0.0
			if armed and int(time * 1000.0 / 260.0) % 2 == 0:
				glow_disc(self, pos, 17.0, RED, 0.4)
				draw_arc(pos, 74.0, 0, TAU, 40, Color(1.0, 0.3, 0.3, 0.22), 1.6, true)
	# engine glow + exhaust behind hull (not for mine/pod)
	if e.type not in ["scrapmine", "fuelpod", "scrap"]:
		var back = pos - Vector2.from_angle(ang) * r * 1.25
		draw_circle(back, r * 0.42, Color(0.4, 0.85, 0.8, 0.30))
		draw_circle(back, r * 0.22, Color(0.85, 1.0, 0.95, 0.55))
	# --- painted hull ---
	var variant_tints = [Color.WHITE, Color(1.08, 0.96, 0.85), Color(0.9, 1.05, 0.95), Color(1.05, 0.88, 0.95)]
	var etint = variant_tints[int(e.get("variant", 0)) % 4]
	if e.flash > 0.0:
		etint = etint.lerp(Color(2.4, 2.4, 2.4), clampf(e.flash, 0.0, 1.0) * 0.85)
	var sang = e.t * 0.8 if e.type == "scrapmine" else ang
	if e.type == "scrap":
		sang = ang + sin(e.t * 3.0) * 0.25
	draw_sprite("z2_" + e.type, pos, sang, enemy_sprite_len(e.type, r, false),
		etint, shake_offset - cam)
	# --- overlays over hull ---
	if e.type == "scrap" and e.get("latched", false):
		draw_arc(pos, r + 6.0, 0, TAU, 28, Color(0.35, 0.95, 0.85, 0.8), 2.4, true)
	if e.type == "tug" and float(e.get("shield_hp", 0.0)) > 0.0:
		var sh_frac = clampf(float(e["shield_hp"]) / maxf(1.0, float(e.get("shield_max", 12.0))), 0.0, 1.0)
		var plate = PackedVector2Array()
		for lp in [Vector2(30, -24), Vector2(40, -14), Vector2(40, 14), Vector2(30, 24), Vector2(26, 0)]:
			plate.append(hp_pt(lp, pos, ang, 1.0, 1.0))
		solid_poly(plate, Color(0.55, 0.34, 0.2).darkened(0.25 * (1.0 - sh_frac)), Color(0.4, 0.96, 0.88), 43)
		if sh_frac < 0.55:
			draw_line(hp_pt(Vector2(32, -18), pos, ang, 1.0, 1.0),
				hp_pt(Vector2(38, 6), pos, ang, 1.0, 1.0), Color(0, 0, 0, 0.6), 1.6, true)
	if e.type in ["tug", "magnet"] and e.hp < e.max_hp:
		var bar_col = Color(0.35, 0.95, 0.85) if e.type == "tug" else Color(0.75, 0.45, 1.0)
		draw_rect(Rect2(pos.x - 26, pos.y - r - 16, 52, 6), Color(0, 0, 0, 0.6))
		draw_rect(Rect2(pos.x - 25, pos.y - r - 15, 50.0 * clampf(e.hp / e.max_hp, 0.0, 1.0), 4), bar_col)
		draw_rect(Rect2(pos.x - 26, pos.y - r - 16, 52, 6), INK, false, 1.0)
	# subtle damage cracks only (painted hull carries the detail now)
	var frac = clampf(float(e.hp) / maxf(1.0, float(e.max_hp)), 0.0, 1.0)
	if frac < 0.62 and quality != 2:
		var seed_i = int(float(e.get("seed", 0.0)) * 997.0)
		var cracks = 2 if frac > 0.34 else 4
		for k in cracks:
			var ca2 = lvl_hash(seed_i + k * 53) * TAU
			var cp3 = pos + Vector2.from_angle(ca2) * r * 0.4
			draw_polyline(PackedVector2Array([cp3,
				cp3 + Vector2.from_angle(ca2 + 0.6) * r * 0.34,
				cp3 + Vector2.from_angle(ca2 + 0.1) * r * 0.62]),
				Color(0.05, 0.05, 0.07, 0.8), 1.8, true)
			draw_circle(cp3, r * 0.2, Color(0.08, 0.07, 0.07, 0.4))
	if e.flash > 0.0:
		var ring = PackedVector2Array()
		for i in 12:
			ring.append(pos + Vector2.from_angle(e.t * 4.0 + TAU * float(i) / 12.0) * (r + 3.0))
		outline_pts(self, ring, Color(1, 1, 1, clampf(e.flash, 0.0, 1.0)), 1.8)


func draw_enemy_z2(e: Dictionary) -> void:
	# Derelict Fleet PAINTED sprites (Dec 24 art SOP: same pipeline/style
	# as Zone 1 — Christopher: procedural hulls "look like a whole
	# different art style"). Telegraphs/FX/hp bars stay as overlays;
	# procedural hulls below are fallback only if a texture is missing.
	var pos: Vector2 = e.pos
	var r: float = e.r
	var ang = (player.pos - pos).angle()
	if sprites.has("z2_" + e.type):
		draw_enemy_z2_sprite(e, pos, r, ang)
		return
	var hi = Color(0.42, 0.62, 0.62)
	var mid = Color(0.24, 0.4, 0.42)
	var lo = Color(0.1, 0.18, 0.2)
	var rust = Color(0.55, 0.34, 0.2)
	var panel_col = Color(0.03, 0.06, 0.07, 0.55)
	match e.type:
		"scrap":
			# latch drone: claw ring that visibly clamps when attached
			var claw = 0.5 if e.get("latched", false) else 1.0
			for ci in 6:
				var ca = e.t * 3.0 + TAU * float(ci) / 6.0
				var tip = pos + Vector2.from_angle(ca) * (r + 7.0 * claw)
				var elbow2 = pos.lerp(tip, 0.55) + Vector2.from_angle(ca + 0.7) * 5.0
				draw_line(pos, elbow2, Color(0.32, 0.4, 0.42), 5.0, true)
				draw_line(elbow2, tip, Color(0.62, 0.7, 0.72), 3.6, true)
				draw_circle(elbow2, 3.4, Color(0.2, 0.28, 0.3))
				draw_circle(elbow2, 1.8, Color(0.8, 0.86, 0.88))
				draw_colored_polygon(PackedVector2Array([tip,
					tip + Vector2.from_angle(ca + 2.5) * 7.0,
					tip + Vector2.from_angle(ca - 2.5) * 7.0]), Color(0.78, 0.84, 0.86))
				draw_circle(tip, 2.4, Color(0.35, 0.95, 0.85))
			grad_poly(self, ellipse_pts(pos, r, r * 0.85, ang, 24), hi, lo, pos.y - r, pos.y + r, 2.4)
			draw_circle(pos, r * 0.42, Color(0.35, 0.95, 0.85))
			outline_pts(self, ellipse_pts(pos, r * 0.42, r * 0.42), INK, 1.8)
			draw_circle(pos + Vector2(-2, -2), 2.0, Color.WHITE)
		"boarder":
			var dashing = float(e.get("dash_t", 0.0)) > 0.0
			if dashing:
				ang = e.get("dash_dir", Vector2.DOWN).angle()
			draw_exhaust(pos, ang, 1.0, 1.0, Vector2(-17, 0), 26.0 if dashing else 15.0, 3.6, Color(1.0, 0.6, 0.3))
			hp_grad([Vector2(24, 0), Vector2(10, -7), Vector2(-14, -9), Vector2(-20, 0),
				Vector2(-14, 9), Vector2(10, 7)], pos, ang, 1.0, 1.0, hi, lo, -10.0, 10.0, 2.6)
			for side in [-1.0, 1.0]:
				hp_poly([Vector2(16, side * 6), Vector2(26, side * 13), Vector2(8, side * 12)],
					pos, ang, 1.0, 1.0, rust, 2.0) # boarding claws
			hp_rect(-6, -5, 12, 10, pos, ang, 1.0, 1.0, rust, 2.0)
			hp_ellipse(Vector2(12, 0), 5.0, 2.8, 0.0, pos, ang, 1.0, 1.0, Color(1.0, 0.55, 0.25), 1.8)
			hp_line(Vector2(-10, -7), Vector2(-10, 7), pos, ang, 1.0, 1.0, panel_col, 1.0)
			hp_rivets(Vector2(-12, 5.5), Vector2(8, 5.5), 5, pos, ang, 1.0, 1.0)
		"welder":
			if e.get("beam_state", "") == "charge":
				var bd: Vector2 = e.get("beam_dir", Vector2.DOWN)
				draw_line(pos, pos + bd * 400.0, Color(1.0, 0.85, 0.3, 0.35 + 0.3 * sin(time * 24.0)), 2.0, true)
			elif e.get("beam_state", "") == "fire":
				var bd2: Vector2 = e.get("beam_dir", Vector2.DOWN)
				draw_line(pos, pos + bd2 * 400.0, Color(1.0, 0.7, 0.2, 0.35), 11.0, true)
				draw_line(pos, pos + bd2 * 400.0, Color(1.0, 0.95, 0.75), 3.4, true)
				glow_disc(self, pos + bd2 * 26.0, 22.0, Color(1.0, 0.85, 0.3), 0.8)
			draw_exhaust(pos, ang, 1.0, 1.0, Vector2(-18, 0), 16.0, 3.4, Color(0.4, 0.9, 0.85))
			hp_grad([Vector2(18, 0), Vector2(8, -11), Vector2(-16, -10), Vector2(-20, 0),
				Vector2(-16, 10), Vector2(8, 11)], pos, ang, 1.0, 1.0, hi, lo, -12.0, 12.0, 2.6)
			hp_rect(8, -3, 18, 6, pos, ang, 1.0, 1.0, rust, 2.0) # cutting arm
			var tip2 = hp_pt(Vector2(27, 0), pos, ang, 1.0, 1.0)
			glow_disc(self, tip2, 13.0, Color(1.0, 0.85, 0.3), 0.65)
			draw_circle(tip2, 3.4, Color(1.0, 0.95, 0.75))
			hp_ellipse(Vector2(2, 0), 5.6, 3.0, 0.0, pos, ang, 1.0, 1.0, Color(0.35, 0.95, 0.85), 1.8)
			hp_hatch(Vector2(-14, 4), 16.0, 4.5, pos, ang, 1.0, 1.0)
			hp_rivets(Vector2(-14, -6), Vector2(6, -6), 5, pos, ang, 1.0, 1.0)
		"sniper":
			if e.get("aim_state", "") == "aim":
				var ad: Vector2 = e.get("aim_dir", Vector2.DOWN)
				draw_line(pos, pos + ad * 640.0, Color(1.0, 0.25, 0.3, 0.4 + 0.3 * sin(time * 18.0)), 1.6, true)
				draw_circle(pos + ad * 640.0, 4.0, Color(1.0, 0.25, 0.3, 0.8))
			draw_exhaust(pos, ang, 1.0, 1.0, Vector2(-20, 0), 18.0, 3.0, Color(0.5, 0.8, 1.0))
			hp_grad([Vector2(30, 0), Vector2(6, -5), Vector2(-18, -13), Vector2(-13, -3),
				Vector2(-20, 0), Vector2(-13, 3), Vector2(-18, 13), Vector2(6, 5)],
				pos, ang, 1.0, 1.0, hi, lo, -13.0, 13.0, 2.6)
			hp_rect(12, -1.8, 26, 3.6, pos, ang, 1.0, 1.0, Color(0.2, 0.24, 0.3), 1.8) # long barrel
			hp_ellipse(Vector2(0, 0), 6.0, 3.0, 0.0, pos, ang, 1.0, 1.0, Color(0.55, 0.85, 1.0), 1.8)
			hp_line(Vector2(-8, -5), Vector2(-8, 5), pos, ang, 1.0, 1.0, panel_col, 1.0)
			hp_rivets(Vector2(-12, 3.6), Vector2(6, 3.6), 5, pos, ang, 1.0, 1.0)
		"tug":
			draw_exhaust(pos, ang, 1.0, 1.0, Vector2(-26, -9), 20.0, 3.8, Color(0.4, 0.9, 0.85))
			draw_exhaust(pos, ang, 1.0, 1.0, Vector2(-26, 9), 20.0, 3.8, Color(0.4, 0.9, 0.85))
			hp_grad([Vector2(24, 0), Vector2(12, -16), Vector2(-20, -18), Vector2(-27, 0),
				Vector2(-20, 18), Vector2(12, 16)], pos, ang, 1.0, 1.0, hi, lo, -19.0, 19.0, 2.8)
			hp_rect(-16, -12, 16, 24, pos, ang, 1.0, 1.0, rust, 2.0)
			hp_ellipse(Vector2(8, 0), 6.4, 3.6, 0.0, pos, ang, 1.0, 1.0, Color(1.0, 0.75, 0.4), 1.8)
			hp_hatch(Vector2(-14, 9), 22.0, 5.0, pos, ang, 1.0, 1.0)
			hp_rivets(Vector2(-18, -13), Vector2(10, -13), 7, pos, ang, 1.0, 1.0)
			if float(e.get("shield_hp", 0.0)) > 0.0:
				# debris shield plate held in front, cracks as it weakens
				var sh_frac = clampf(float(e["shield_hp"]) / maxf(1.0, float(e.get("shield_max", 12.0))), 0.0, 1.0)
				var plate = PackedVector2Array()
				for lp in [Vector2(30, -24), Vector2(40, -14), Vector2(40, 14), Vector2(30, 24), Vector2(26, 0)]:
					plate.append(hp_pt(lp, pos, ang, 1.0, 1.0))
				solid_poly(plate, rust.darkened(0.25 * (1.0 - sh_frac)), Color(0.4, 0.96, 0.88), 43)
				if sh_frac < 0.55:
					draw_line(hp_pt(Vector2(32, -18), pos, ang, 1.0, 1.0),
						hp_pt(Vector2(38, 6), pos, ang, 1.0, 1.0), Color(0, 0, 0, 0.6), 1.6, true)
			if e.hp < e.max_hp:
				draw_rect(Rect2(pos.x - 26, pos.y - r - 16, 52, 6), Color(0, 0, 0, 0.6))
				draw_rect(Rect2(pos.x - 25, pos.y - r - 15, 50.0 * clampf(e.hp / e.max_hp, 0.0, 1.0), 4), Color(0.35, 0.95, 0.85))
				draw_rect(Rect2(pos.x - 26, pos.y - r - 16, 52, 6), INK, false, 1.0)
		"minelayer":
			draw_exhaust(pos, ang, 1.0, 1.0, Vector2(-22, 0), 17.0, 4.0, Color(0.4, 0.9, 0.85))
			hp_grad([Vector2(20, 0), Vector2(10, -13), Vector2(-18, -14), Vector2(-23, 0),
				Vector2(-18, 14), Vector2(10, 13)], pos, ang, 1.0, 1.0, hi, lo, -15.0, 15.0, 2.6)
			for mi in 3:
				var mp = hp_pt(Vector2(-14 + mi * 4, -8 + mi * 8), pos, ang, 1.0, 1.0)
				draw_circle(mp, 5.4, Color(0.3, 0.34, 0.36))
				outline_pts(self, ellipse_pts(mp, 5.4, 5.4), INK, 1.6)
				draw_circle(mp, 2.0, RED if int(time * 2.0 + mi) % 2 == 0 else Color(0.4, 0.1, 0.12))
			hp_ellipse(Vector2(10, 0), 5.4, 3.0, 0.0, pos, ang, 1.0, 1.0, Color(0.6, 0.9, 0.45), 1.8)
			hp_hatch(Vector2(-16, 7), 18.0, 4.5, pos, ang, 1.0, 1.0)
		"scrapmine":
			var armed = float(e.get("arm_t", 0.0)) <= 0.0
			for i in 7:
				var a = e.t * 0.8 + TAU * float(i) / 7.0
				var spike = [pos + Vector2.from_angle(a) * 7.0,
					pos + Vector2.from_angle(a + 0.3) * 7.0,
					pos + Vector2.from_angle(a + 0.15) * 18.0]
				ink_poly(self, PackedVector2Array(spike), mid, 2.0)
			grad_poly(self, ellipse_pts(pos, 11.5, 11.5, 0, 28), hi, lo, pos.y - 11.5, pos.y + 11.5, 2.4)
			draw_arc(pos, 8.6, 0, TAU, 32, rust, 2.4, true)
			var blink = armed and int(time * 1000.0 / 260.0) % 2 == 0
			draw_circle(pos, 4.6, RED if blink else Color(0.45, 0.12, 0.14))
			if blink:
				glow_disc(self, pos, 17.0, RED, 0.4)
				draw_arc(pos, 74.0, 0, TAU, 40, Color(1.0, 0.3, 0.3, 0.22), 1.6, true)
		"magnet":
			# horseshoe magnet rig: pull field rings contract inward
			for ri in 2:
				var rr = 30.0 + fmod(time * 46.0 + float(ri) * 23.0, 46.0)
				draw_arc(pos, rr, 0, TAU, 36, Color(0.75, 0.45, 1.0, 0.4 * (1.0 - (rr - 30.0) / 46.0)), 2.2, true)
			draw_exhaust(pos, ang, 1.0, 1.0, Vector2(-24, 0), 19.0, 4.2, Color(0.75, 0.45, 1.0))
			hp_grad([Vector2(20, 0), Vector2(10, -17), Vector2(-19, -18), Vector2(-25, 0),
				Vector2(-19, 18), Vector2(10, 17)], pos, ang, 1.0, 1.0, hi, lo, -19.0, 19.0, 2.8)
			for side in [-1.0, 1.0]:
				hp_rect(8, side * 13 - 5, 17, 10, pos, ang, 1.0, 1.0,
					Color(0.85, 0.2, 0.25) if side < 0.0 else Color(0.9, 0.92, 0.95), 2.0)
			hp_ellipse(Vector2(-4, 0), 7.0, 4.0, 0.0, pos, ang, 1.0, 1.0, Color(0.75, 0.45, 1.0), 1.8)
			glow_disc(self, pos, 26.0, Color(0.75, 0.45, 1.0), 0.4)
			hp_rivets(Vector2(-16, -13), Vector2(8, -13), 6, pos, ang, 1.0, 1.0)
			if e.hp < e.max_hp:
				draw_rect(Rect2(pos.x - 26, pos.y - r - 16, 52, 6), Color(0, 0, 0, 0.6))
				draw_rect(Rect2(pos.x - 25, pos.y - r - 15, 50.0 * clampf(e.hp / e.max_hp, 0.0, 1.0), 4), Color(0.75, 0.45, 1.0))
				draw_rect(Rect2(pos.x - 26, pos.y - r - 16, 52, 6), INK, false, 1.0)
		"fuelpod":
			var pulse = 1.0 + sin(time * 9.0 + e.seed * 20.0) * 0.08
			glow_disc(self, pos, 30.0 * pulse, Color(1.0, 0.5, 0.18), 0.5)
			hp_grad([Vector2(17, 0), Vector2(8, -11), Vector2(-14, -11), Vector2(-18, 0),
				Vector2(-14, 11), Vector2(8, 11)], pos, ang, pulse, pulse, rust, lo, -12.0, 12.0, 2.6)
			hp_rect(-10, -7, 16, 14, pos, ang, pulse, pulse, Color(1.0, 0.55, 0.18), 2.0)
			hp_line(Vector2(-2, -7), Vector2(-2, 7), pos, ang, pulse, pulse, panel_col, 1.4)
			var fp = hp_pt(Vector2(-2, 0), pos, ang, pulse, pulse)
			text("FUEL", fp + Vector2(-16, 3), 8, Color(0.1, 0.05, 0.02), HORIZONTAL_ALIGNMENT_CENTER, 32.0)
	draw_z2_detail(e, ang)
	if e.flash > 0.0:
		draw_circle(pos, r, Color(1, 1, 1, e.flash * 0.28))
		var ring = PackedVector2Array()
		for i in 12:
			ring.append(pos + Vector2.from_angle(e.t * 4.0 + TAU * float(i) / 12.0) * (r + 3.0))
		outline_pts(self, ring, Color(1, 1, 1, clampf(e.flash, 0.0, 1.0)), 1.8)


# Boss defense readability: combat status FX (crimson rage / weakened
# dim / guard brackets via draw_status_fx), charge telegraph lane,
# radial burst warning ring, exposed flash during charge recovery.
func draw_boss_parts() -> void:
	# Breakable hardware overlay: solid spires/crown/tank art, damage
	# cracks + smoke-darkening as part HP falls, scorched stubs once
	# broken, small HP arc over damaged parts. GPU-cheap: <=7 parts.
	if boss.is_empty():
		return
	if bool(boss.get("enter_hide", false)):
		return
	var hide_art = (str(boss.get("def_id", "")) == "boulder_king" and sprites.has("daidara_body")) or (str(boss.get("def_id", "")) == "salvage_baron" and sprites.has("raiju_torso"))
	var c: Vector2 = boss.pos + boss_draw_offset()
	draw_cryo_overlay(c, float(boss.r) * 0.9, int(boss.get("cryo_stacks", 0)), float(boss.get("frozen_t", 0.0)) > 0.0, 0.7, boss_visual_radius())
	draw_lancer_slow_overlay(c, float(boss.r) * 0.95, float(boss.get("lancer_slow_t", 0.0)))
	for part in boss.get("parts", []):
		var pp = boss_part_pos(part)
		var pid = str(part.id)
		var pfrac = clampf(float(part.hp) / maxf(1.0, float(part.max_hp)), 0.0, 1.0)
		if bool(part.broken):
			# scorched socket / stub where the part tore away
			solid_poly(ellipse_pts(pp, float(part.r) * 0.55, float(part.r) * 0.42, 0.3, 14),
				Color(0.16, 0.13, 0.12), Color(1.0, 0.55, 0.25), int(pp.x))
			draw_circle(pp, 5.0, Color(0.03, 0.03, 0.04))
			for tk in 4:
				var ta = TAU * float(tk) / 4.0 + 0.4
				draw_line(pp, pp + Vector2.from_angle(ta) * float(part.r) * 0.62, Color(0.3, 0.26, 0.24), 3.4, true)
			continue
		if hide_art and pid in ["spire_l", "spire_r", "crown", "tank", "antenna"]:
			pass
		else:
			match pid:
				"spire_l", "spire_r":
					var sdir = -1.0 if pid == "spire_l" else 1.0
					var spire = PackedVector2Array([pp + Vector2(-18, 28), pp + Vector2(sdir * 6, -47),
						pp + Vector2(18, 28), pp + Vector2(0, 14)])
					solid_poly(spire, Color(0.55, 0.85, 0.95), Color(0.9, 1.0, 1.0), int(pp.x))
					draw_line(pp + Vector2(0, 16), pp + Vector2(sdir * 6, -41), Color(1, 1, 1, 0.85), 3.0, true)
					glow_disc(self, pp + Vector2(sdir * 6, -41), 27.0, Color(0.55, 0.9, 1.0), 0.5)
				"crown":
					var crown_pts = PackedVector2Array()
					for ck in 7:
						var ca = PI + PI * float(ck) / 6.0
						crown_pts.append(pp + Vector2(cos(ca) * 52.0, sin(ca) * 33.0 + (14.0 if ck % 2 == 0 else -6.0)))
					solid_poly(crown_pts, Color(0.62, 0.5, 0.34), Color(1.0, 0.82, 0.4), 7)
					for ck in 5:
						draw_circle(pp + Vector2(-38 + ck * 19, 3), 4.2, Color(0.9, 0.92, 0.96))
				"tank":
					solid_poly(sc_rect(pp, Vector2(46, 23), 0.0), Color(0.62, 0.34, 0.18), Color(1.0, 0.62, 0.25), 11)
					for tk in 4:
						draw_line(pp + Vector2(-35 + tk * 23, -20), pp + Vector2(-35 + tk * 23, 20), Color(0.12, 0.08, 0.06, 0.7), 3.0, true)
					text("FUEL", pp + Vector2(-27, 6), 15, Color(0.1, 0.05, 0.02), HORIZONTAL_ALIGNMENT_CENTER, 54.0)
				"antenna":
					if not boss_part_broken("antenna"):
						draw_arc(pp + Vector2(0, -8), 33.0, PI * 1.08, PI * 1.92, 24, Color(0.75, 0.82, 0.84), 5.0, true)
						draw_line(pp + Vector2(0, -6), pp + Vector2(0, 14), Color(0.6, 0.68, 0.7), 3.4, true)
						glow_disc(self, pp + Vector2(0, -16), 16.0, RED, 0.55)
						draw_circle(pp + Vector2(0, -16), 4.2, RED)
		if pfrac < 0.75:
			var cracks_n = 2 if pfrac > 0.45 else 4
			for ck in cracks_n:
				var ca2 = float(ck) * 1.7 + pp.x * 0.01
				var c0 = pp + Vector2.from_angle(ca2) * float(part.r) * 0.25
				draw_polyline(PackedVector2Array([c0, c0 + Vector2.from_angle(ca2 + 0.5) * 12.0,
					c0 + Vector2.from_angle(ca2 - 0.3) * 22.0]), Color(0.05, 0.04, 0.04, 0.85), 2.0, true)
		if float(part.flash) > 0.0:
			draw_circle(pp, float(part.r) * 0.8, Color(1, 1, 1, float(part.flash) * 0.4))
		draw_cryo_overlay(pp, float(part.r) * 0.82, int(part.get("cryo_stacks", 0)), false, pp.x * 0.01)
		if pfrac < 0.999:
			var hp_y = pp.y - float(part.r) - 12.0
			draw_rect(Rect2(pp.x - 31, hp_y, 62, 6), Color(0, 0, 0, 0.65))
			draw_rect(Rect2(pp.x - 30, hp_y + 1, 60.0 * pfrac, 4), Color(1.0, 0.62, 0.25) if pfrac > 0.35 else RED)


func draw_weak_point() -> void:
	if boss.is_empty() or float(boss.get("weak_t", 0.0)) <= 0.0:
		return
	var wp = boss_weak_pos()
	var pulse = 1.0 + sin(time * 11.0) * 0.14
	var wr = maxf(42.0, float(boss.r) * 0.66)
	glow_disc(self, wp, wr * 1.45 * pulse, Color(1.0, 0.72, 0.25), 0.75)
	draw_arc(wp, wr * pulse, -time * 3.2, -time * 3.2 + TAU * 0.82, 36, Color(1.0, 0.82, 0.4), 4.2, true)
	draw_arc(wp, wr * 0.75 * pulse, time * 4.4, time * 4.4 + TAU * 0.7, 30, Color(1, 1, 1, 0.9), 2.6, true)
	for tk in 4:
		var ta = time * 2.0 + TAU * float(tk) / 4.0
		draw_line(wp + Vector2.from_angle(ta) * (wr + 7.0), wp + Vector2.from_angle(ta) * (wr + 20.0), Color(1.0, 0.82, 0.4), 3.4, true)
	var remain = clampf(float(boss.weak_t) / maxf(0.1, float(boss.get("weak_max", 4.5))), 0.0, 1.0)
	draw_arc(wp, wr + 9.0, -PI / 2.0, -PI / 2.0 + TAU * remain, 36, Color(1.0, 0.5, 0.2), 3.0, true)
	text_ink("WEAK POINT", wp + Vector2(-55, -wr - 20.0), 15, Color(1.0, 0.85, 0.45), 4, HORIZONTAL_ALIGNMENT_CENTER, 110.0)



func draw_boss_defenses() -> void:
	if boss.is_empty():
		return
	if state == "warning":
		return
	draw_shard_strikes() # shard-infusion telegraphs, both bosses
	if boss.get("def_id", "") == "salvage_baron":
		draw_baron_defenses()
		return
	var c: Vector2 = boss.pos
	var face = float(boss.get("face", PI / 2.0))
	var phase = int(boss.get("phase", 1))
	# charge telegraph lane
	if boss.get("charge_state", "") == "windup":
		var dir: Vector2 = boss.charge_dir
		var perp = dir.orthogonal()
		var blink = 0.10 + 0.08 * sin(time * 22.0)
		# painted chevrons down the charge lane (was flat red polygon);
		# translucent lane wash + edges remain as timing telegraph only
		draw_line(c, c + dir * 720.0, Color(1.0, 0.15, 0.2, blink), 172.0, true)
		draw_line(c + perp * 86.0, c + dir * 720.0 + perp * 86.0,
			Color(1.0, 0.3, 0.3, 0.8), 3.0, true)
		draw_line(c - perp * 86.0, c + dir * 720.0 - perp * 86.0,
			Color(1.0, 0.3, 0.3, 0.8), 3.0, true)
		for k in 7:
			var d0 = 110.0 + fmod(float(k) * 104.0 + time * 260.0, 650.0)
			draw_sprite("boss_chevron", c + dir * d0, dir.angle() - PI / 2.0,
				96.0, Color(1, 1, 1, 0.82), shake_offset - cam)
	# seismic rock slam telegraphs: ring + shrinking inner + falling rock
	for hz in rock_slams:
		var sfrac = 1.0 - clampf(float(hz.life) / float(hz.max), 0.0, 1.0)
		# painted boulder shadow growing on the impact point (was flat disc)
		draw_sprite_scaled("asteroid1", hz.pos, hz.pos.x * 0.01,
			float(hz.r) * lerpf(1.15, 2.05, sfrac),
			Color(0.05, 0.04, 0.05, 0.34 + 0.3 * sfrac), shake_offset - cam, 1.0, 0.62)
		draw_arc(hz.pos, float(hz.r), 0, TAU, 44, Color(1.0, 0.45, 0.22, 0.95), 4.0, true)
		draw_arc(hz.pos, float(hz.r) * (1.0 - sfrac * 0.72), 0, TAU, 44, Color(1.0, 0.8, 0.45, 0.95), 3.0, true)
		for tk in 4:
			var ta4 = TAU * float(tk) / 4.0 + PI / 4.0
			draw_line(hz.pos + Vector2.from_angle(ta4) * (float(hz.r) - 14.0),
				hz.pos + Vector2.from_angle(ta4) * (float(hz.r) + 8.0), Color(1.0, 0.5, 0.25, 0.95), 3.6, true)
		var rock_p = hz.pos + Vector2(0, -190.0 * (1.0 - sfrac))
		var rock_r = lerpf(16.0, 44.0, sfrac)
		# painted boulder falling in (was flat polygon, Dec 25 fix)
		var sname = "asteroid1"
		if not draw_sprite(sname, rock_p, time * 2.2, rock_r * 2.2,
				Color(1.08, 0.94, 0.82), shake_offset - cam):
			draw_asteroid(rock_p, rock_r, int(hz.pos.x) % 14)
		glow_disc(self, rock_p, rock_r * 0.9, Color(1.0, 0.62, 0.28), 0.4)
	if float(boss.get("vuln_t", 0.0)) > 0.0:
		for seg in 10:
			var va0 = -time * 2.0 + TAU * float(seg) / 10.0
			draw_arc(c, boss.r + 30.0, va0, va0 + TAU / 10.0 - 0.2, 14,
				Color(1.0, 0.82, 0.4, 0.85), 4.0, true) # VULNERABLE gold ring
	if boss.get("charge_state", "") == "recover":
		# exposed: pulsing cyan ring during charge recovery
		draw_arc(c, boss.r + 26.0, 0, TAU, 48,
			Color(0.49, 0.98, 1.0, 0.55 + 0.35 * sin(time * 14.0)), 4.0, true)
	# combat status FX (crimson rage / weakened dim / guard brackets)
	draw_status_fx(boss, boss_visual_radius())
	# radial burst warning: ring contracts onto the boss in the last 0.45s
	if phase >= 2 and boss.get("charge_state", "") == "":
		var rt = float(boss.get("radial_t", 9.0))
		if rt < 0.45:
			var rr2 = lerpf(boss.r + 95.0, boss.r + 34.0, 1.0 - rt / 0.45)
			draw_arc(c, rr2, 0, TAU, 48, Color(1.0, 0.4, 0.25, 0.85), 3.6, true)
	# hit flash
	if float(boss.get("flash", 0.0)) > 0.0:
		draw_circle(c, boss.r + 8.0, Color(1, 1, 1, float(boss.flash) * 0.18))


func fragment_glow_color() -> Color:
	# Glow follows the shard's type of magic (Dec 25 redesign).
	return fragment_magic(selected_stage).col


func draw_fragment_seep() -> void:
	# Fragment glow seeping into EVERY boss arena: light leaking from
	# behind/around the boss, through cracks and vents, pulsing along
	# the arena edges. Intensifies as boss HP falls. Reusable for all
	# future bosses (color from fragment_glow_color()).
	if boss.is_empty():
		return
	var c: Vector2 = boss.pos
	var frac = clampf(float(boss.hp) / maxf(1.0, float(boss.max_hp)), 0.0, 1.0)
	var inten = minf(1.35, 0.35 + 0.65 * (1.0 - frac) + float(boss.get("seep_boost", 0.0)) * 0.16)
	if state == "warning":
		inten = 0.55
	var pulse = 0.82 + 0.18 * sin(time * (2.2 + inten * 2.4))
	var col = fragment_glow_color()
	var br = float(boss.get("r", 80.0))
	# seep from behind the boss: layered halo wider than the hull
	glow_disc(self, c + Vector2(0, -br * 0.25), (br * 2.6 + 90.0 * inten) * pulse, col, 0.16 + 0.3 * inten)
	glow_disc(self, c, br * 1.7 * pulse, Color(1.0, 0.85, 0.55), 0.14 + 0.26 * inten)
	# light leaking through cracks: radial streaks escaping the silhouette
	var streaks = [14, 10, 6][quality]
	for i in streaks:
		var a = TAU * float(i) / float(streaks) + sin(time * 0.6 + float(i) * 1.7) * 0.08
		var inner = c + Vector2.from_angle(a) * br * 0.82
		var outer = c + Vector2.from_angle(a) * br * (1.35 + 0.55 * inten) * (0.85 + 0.3 * lvl_hash(i * 13 + int(frac * 10.0)))
		draw_line(inner, outer, Color(col, (0.1 + 0.3 * inten) * pulse), 5.0, true)
		draw_line(inner, outer, Color(1.0, 0.9, 0.65, (0.12 + 0.34 * inten) * pulse), 2.0, true)
	# arena edge seep: glow bleeding in from rails near the boss
	for side in [-1.0, 1.0]:
		for k in 5:
			var ey = c.y - 260.0 + float(k) * 130.0
			var ex = WORLD_CX + side * corridor_half(ey)
			var fall = clampf(1.0 - absf(ey - c.y) / 340.0, 0.0, 1.0)
			glow_disc(self, Vector2(ex, ey), 54.0 + 40.0 * inten, col, (0.05 + 0.16 * inten) * fall * pulse)
	# vent motes drifting off the boss, brighter as it weakens
	var motes = [22, 14, 8][quality]
	for i in motes:
		var t = fmod(time * (0.12 + 0.1 * inten) + lvl_hash(i * 17 + 3), 1.0)
		var ma = lvl_hash(i * 23 + 5) * TAU + time * 0.15
		var mp = c + Vector2.from_angle(ma) * br * (0.7 + t * 1.5) + Vector2(0, -t * 46.0)
		draw_circle(mp, 1.4 + 2.0 * (1.0 - t), Color(1.0, 0.82, 0.5, (1.0 - t) * (0.25 + 0.55 * inten)))


func draw_fragment_reveal(center: Vector2) -> void:
	# Victory: the recovered fragment itself, glowing openly at last.
	var col = fragment_glow_color()
	var pulse = 0.85 + 0.15 * sin(time * 2.6)
	glow_disc(self, center, 74.0 * pulse, col, 0.55)
	glow_disc(self, center, 36.0 * pulse, Color(1.0, 0.9, 0.62), 0.7)
	if sprites.has(fragment_icon(selected_stage)):
		draw_sprite(fragment_icon(selected_stage), center, -PI / 2.0 + sin(time * 1.6) * 0.08, 92.0 * pulse,
			Color(1.15, 1.05, 0.9), Vector2.ZERO)
		return
	solid_poly(PackedVector2Array([center + Vector2(0, -26), center + Vector2(13, 0),
		center + Vector2(0, 30), center + Vector2(-13, 0)]), Color(0.98, 0.76, 0.34),
		Color(1.0, 0.96, 0.82), 3)
	draw_colored_polygon(PackedVector2Array([center + Vector2(0, -26),
		center + Vector2(0, 30), center + Vector2(-13, 0)]), Color(1.0, 0.9, 0.55))
	draw_line(center + Vector2(0, -26), center + Vector2(0, 30), Color(1, 1, 1, 0.9), 2.0, true)
	for i in 8:
		var a = TAU * float(i) / 8.0 + time * 0.4
		draw_line(center + Vector2.from_angle(a) * 20.0,
			center + Vector2.from_angle(a) * (34.0 + 8.0 * pulse), Color(col, 0.75), 2.2, true)


func draw_daidara_plates(c: Vector2, btint: Color) -> void:
	var st = str(boss.get("plate_state", ""))
	if st == "thrown":
		return # plates are live ebullets right now
	for pid in ["turret_l", "turret_r"]:
		if boss_part_broken(pid):
			continue
		var pp = boss_part_pos(boss_part(pid))
		var prot = sin(time * 0.9) * 0.08
		if st == "orbit":
			var idx = 0 if pid == "turret_l" else 1
			pp = c + Vector2.from_angle(float(boss.get("plate_a", 0.0)) + float(idx) * PI) * 218.0
			prot = float(boss.get("plate_a", 0.0)) + float(idx) * PI
		draw_part("daidara_plate", pp, prot + PI / 2.0, 168.0, btint, Vector2(0.5, 0.5))


func draw_daidara() -> void:
	var c: Vector2 = boss.pos + boss_draw_offset()
	var frac = clampf(boss.hp / boss.max_hp, 0.0, 1.0)
	var es = float(boss.get("enter_scale", 1.0))
	var sway = sin(time * 0.7) * 0.045
	var btint = Color.WHITE.lerp(Color(1.2, 0.75, 0.6), (1.0 - frac) * 0.45)
	# Crown spire crest rides the head (gone once the part breaks).
	if not boss_part_broken("crown"):
		draw_part("daidara_crown", c + Vector2(0, -126), -PI / 2.0 + sway * 0.6, 196.0 * es, btint, Vector2(0.5, 0.95))
	# Articulated tectonic arms: shoulder pivots, poses lerped in
	# update_boss (anticipation / swing / recovery, never snapped).
	draw_part("daidara_arm", c + Vector2(-138, -60), float(boss.get("arm_l", 1.95)), 302.0 * es, btint, Vector2(0.55, 0.03), true)
	draw_part("daidara_arm", c + Vector2(138, -60), float(boss.get("arm_r", 1.19)), 302.0 * es, btint, Vector2(0.55, 0.03), false)
	# Torso / head / legs mass.
	if not draw_sprite("daidara_body", c, -PI / 2.0 + sway, 470.0 * es, btint, shake_offset - cam):
		draw_sprite("boss", c, -PI / 2.0 + sway, 470.0 * es, btint, shake_offset - cam)
	# Stoneheart burning in the open chest.
	var pulse = 26.0 + sin(time * 8.0) * 4.0 + (1.0 - frac) * 8.0
	glow_disc(self, c + Vector2(-8, -14), pulse * 1.9, Color(1.0, 0.62, 0.2), 0.5)
	draw_circle(c + Vector2(-8, -14), pulse * 0.5, Color(1.0, 0.8, 0.4, 0.5))
	draw_daidara_plates(c, btint)
	# Loyal rocks orbit the mountain.
	for i in 3:
		var oa = time * (0.35 + float(i) * 0.07) + float(i) * TAU / 3.0
		var op = c + Vector2.from_angle(oa) * (240.0 + sin(time * 0.8 + float(i) * 2.1) * 14.0)
		draw_sprite("asteroid" + str(1 + i % 3), op, time * 0.7 + float(i) * 1.9, 44.0 + float(i) * 9.0, Color(0.9, 0.85, 0.8), shake_offset - cam)


func draw_boss() -> void:
	if bool(boss.get("enter_hide", false)):
		return
	if boss.get("def_id", "") == "salvage_baron":
		draw_baron()
		return
	if sprites.has("daidara_body"):
		draw_daidara()
		return
	if sprites.has("boss"):
		var c: Vector2 = boss.pos
		var frac = clampf(boss.hp / boss.max_hp, 0.0, 1.0)
		var sway = sin(time * 0.7) * 0.045
		var btint = Color.WHITE.lerp(Color(1.2, 0.75, 0.6), (1.0 - frac) * 0.45)
		draw_sprite("boss", c, -PI / 2.0 + sway, 428.0, btint, shake_offset - cam) # 1.38x scale-up Dec 24
		# furnace core pulse over painted core
		var pulse = 28.0 + sin(time * 8.0) * 4.0 + (1.0 - frac) * 8.0
		draw_circle(c + Vector2(0, 2), pulse, Color(1.0, 0.45, 0.12, 0.30))
		draw_circle(c + Vector2(0, 2), pulse * 0.55, Color(1.0, 0.8, 0.4, 0.5))
		# tracking turret barrels + beacons (gameplay readability)
		for side in [-1.0, 1.0]:
			if boss_part_broken("turret_l" if side < 0.0 else "turret_r"):
				continue
			var tp = c + Vector2(side * 121, 47)
			var aim = (player.pos - tp).angle()
			var barrel = PackedVector2Array()
			for bp in [Vector2(6, -7.5), Vector2(58, -7.5), Vector2(58, 7.5), Vector2(6, 7.5)]:
				barrel.append(tp + bp.rotated(aim))
			grad_poly(self, barrel, Color(0.54, 0.58, 0.67), Color(0.16, 0.19, 0.27), tp.y - 8, tp.y + 8, 2.2, INK_BOSS)
			draw_circle(tp, 19.0, Color(0.22, 0.25, 0.35))
			outline_pts(self, ellipse_pts(tp, 19, 19, 0, 28), INK_BOSS, 3.2)
			var mdot = tp + Vector2.from_angle(aim) * 58.0
			glow_disc(self, mdot, 11.0, RED, 0.5)
			draw_circle(mdot, 4.4, RED)
			var on = int(time * 1000.0 / 300.0) % 2 == 0
			var bcol = RED if (on == (side > 0)) else GOLD
			glow_disc(self, c + Vector2(side * 132, -132), 19.0, bcol, 0.55)
			draw_circle(c + Vector2(side * 132, -132), 6.4, bcol)
		return # damage smoke spawns in update_boss, not _draw
	draw_boss_procedural()


func draw_boss_procedural() -> void:
	# 1.38x scale-up (Dec 24) via transform about his center, matching
	# the painted sprite path and scaled part positions/radii.
	var c: Vector2 = boss.pos
	var bs = 1.38
	draw_set_transform(wbase() + view_zoom * c * (1.0 - bs), 0.0, Vector2(bs, bs) * view_zoom)
	var frac = clampf(boss.hp / boss.max_hp, 0.0, 1.0)
	var plate_top = Color(0.49, 0.42, 0.35)
	var plate_bot = Color(0.11, 0.09, 0.13)
	# claw wings: filled quads + pale tips + rivets
	for side in [-1.0, 1.0]:
		for i in 3:
			var quad = [c + Vector2(side * (48 + i * 10), -34 + i * 24), c + Vector2(side * (104 + i * 12), -52 + i * 30),
				c + Vector2(side * (88 + i * 10), -16 + i * 24), c + Vector2(side * (58 + i * 8), -8 + i * 20)]
			grad_poly(self, PackedVector2Array(quad), plate_top, plate_bot, c.y - 60, c.y + 60, 3.0, INK_BOSS)
			var tip = [quad[1], c + Vector2(side * (118 + i * 12), -46 + i * 30), quad[2]]
			ink_poly(self, PackedVector2Array(tip), Color(0.85, 0.87, 0.91), 2.2, INK_BOSS)
			draw_line(quad[0].lerp(quad[3], 0.5), quad[1].lerp(quad[2], 0.5), Color(0.04, 0.04, 0.09, 0.5), 1.0, true)
			for rv in 5:
				draw_circle(quad[0].lerp(quad[1], 0.15 + 0.17 * float(rv)) + Vector2(0, 6), 1.1, Color(0.94, 0.86, 0.75, 0.5))
	# crown spikes with pale tips
	for i in range(-2, 3):
		var tip_y = -88.0 - float(2 - absi(i)) * 8.0
		var tri = PackedVector2Array([c + Vector2(i * 22 - 9, -50), c + Vector2(i * 26, tip_y), c + Vector2(i * 22 + 9, -50)])
		grad_poly(self, tri, plate_top, plate_bot, c.y - 104, c.y - 40, 2.6, INK_BOSS)
		var pale = PackedVector2Array([c + Vector2(i * 26 - 4, tip_y + 16), c + Vector2(i * 26, tip_y), c + Vector2(i * 26 + 4, tip_y + 16)])
		ink_poly(self, pale, Color(0.91, 0.93, 0.96), 1.6, INK_BOSS)
	# main hull 11-gon plate gradient
	var hull_local = [Vector2(0, 72), Vector2(34, 34), Vector2(72, 40), Vector2(92, -12), Vector2(58, -48),
		Vector2(18, -58), Vector2(-26, -54), Vector2(-62, -42), Vector2(-90, -8), Vector2(-70, 38), Vector2(-32, 32)]
	var hull = PackedVector2Array()
	for p in hull_local:
		hull.append(c + p)
	grad_poly(self, hull, plate_top, plate_bot, c.y - 58, c.y + 72, 3.6, INK_BOSS)
	# facet triangles
	for f in 14:
		var fx = float((f * 47) % 150 - 75)
		var fy = float((f * 61) % 110 - 52)
		var ctr = c + Vector2(fx * 0.82, fy * 0.82)
		var tri = PackedVector2Array([ctr, ctr + Vector2(26, 6), ctr + Vector2(6, 24)])
		draw_colored_polygon(tri, Color(1.0, 0.88, 0.75, 0.10) if f % 2 == 0 else Color(0, 0, 0, 0.32))
	# craters
	for cr in [[-46.0, -24.0, 11.0], [52.0, 16.0, 9.0], [-58.0, 22.0, 7.0], [38.0, -36.0, 6.0]]:
		var cc = c + Vector2(cr[0], cr[1])
		draw_circle(cc, cr[2], Color(0, 0, 0, 0.6))
		draw_arc(cc, cr[2], PI * 0.9, PI * 1.7, 18, Color(1.0, 0.86, 0.71, 0.4), 1.6, true)
	# lava cracks brighten/orange as HP falls + glow under-stroke
	var lava = Color(1.0, (90.0 + (1.0 - frac) * 60.0) / 255.0, 0.12, 0.45 + (1.0 - frac) * 0.55)
	var cracks = [[Vector2(-70, -30), Vector2(-44, -14), Vector2(-52, 8), Vector2(-30, 26)],
		[Vector2(66, -34), Vector2(44, -16), Vector2(56, 6), Vector2(34, 30)],
		[Vector2(-16, -54), Vector2(-6, -34), Vector2(-18, -16)],
		[Vector2(20, 58), Vector2(8, 38), Vector2(18, 20)]]
	for crack in cracks:
		var line = PackedVector2Array()
		for p in crack:
			line.append(c + p)
		draw_polyline(line, Color(lava, lava.a * 0.3), 5.5, true)
		draw_polyline(line, lava, 2.2, true)
	# bolted armor plates (rotated rounded rects)
	var plates = [[-66.0, -40.0, 44.0, 30.0, -0.16], [30.0, -46.0, 42.0, 28.0, 0.12],
		[-74.0, 8.0, 36.0, 30.0, 0.1], [44.0, 6.0, 38.0, 30.0, -0.08]]
	for pl in plates:
		var rect = Rect2(pl[0], pl[1], pl[2], pl[3])
		var pts = PackedVector2Array()
		for p in rounded_pts(rect, 5.0):
			pts.append(c + p.rotated(pl[4]))
		grad_poly(self, pts, Color(0.35, 0.39, 0.47), Color(0.09, 0.11, 0.17), c.y + pl[1], c.y + pl[1] + pl[3], 2.6, INK_BOSS)
		for bolt in [Vector2(pl[0] + 6, pl[1] + 6), Vector2(pl[0] + pl[2] - 6, pl[1] + 6),
				Vector2(pl[0] + 6, pl[1] + pl[3] - 6), Vector2(pl[0] + pl[2] - 6, pl[1] + pl[3] - 6)]:
			var bp = c + bolt.rotated(pl[4])
			draw_circle(bp, 2.6, Color(0.78, 0.82, 0.89))
			outline_pts(self, ellipse_pts(bp, 2.6, 2.6, 0, 12), INK_BOSS, 1.2)
		draw_line(c + Vector2(pl[0] + 4, pl[1] + pl[3] * 0.5).rotated(pl[4]),
			c + Vector2(pl[0] + pl[2] - 4, pl[1] + pl[3] * 0.5).rotated(pl[4]), Color(0.78, 0.84, 0.94, 0.35), 1.0, true)
	# hazard stripe band + hull number
	var hz = PackedVector2Array()
	for p in [Vector2(-38, 52), Vector2(14, 52), Vector2(14, 62), Vector2(-38, 62)]:
		hz.append(c + p.rotated(-0.06))
	ink_poly(self, hz, Color(0.91, 0.71, 0.0), 2.0, INK_BOSS)
	for i in 6:
		var a = c + Vector2(-34 + i * 8, 62).rotated(-0.06)
		var b = c + Vector2(-28 + i * 8, 52).rotated(-0.06)
		draw_line(a, b, INK_BOSS, 3.4, true)
	text("K-01", c + Vector2(18, -44), 17, Color(0.94, 0.96, 1.0, 0.9), HORIZONTAL_ALIGNMENT_LEFT, 60.0)
	# turrets tracking player: base, barrel, brass band, red dot, bolts
	for side in [-1.0, 1.0]:
		if boss_part_broken("turret_l" if side < 0.0 else "turret_r"):
			continue
		var tp = c + Vector2(side * 70, 26)
		var aim = (player.pos - tp).angle()
		var barrel = PackedVector2Array()
		for p in [Vector2(6, -5.4), Vector2(40, -5.4), Vector2(40, 5.4), Vector2(6, 5.4)]:
			barrel.append(tp + p.rotated(aim))
		grad_poly(self, barrel, Color(0.54, 0.58, 0.67), Color(0.16, 0.19, 0.27), tp.y - 8, tp.y + 8, 2.2, INK_BOSS)
		var band = PackedVector2Array()
		for p in [Vector2(30, -6.6), Vector2(38, -6.6), Vector2(38, 6.6), Vector2(30, 6.6)]:
			band.append(tp + p.rotated(aim))
		ink_poly(self, band, BRASS, 1.8, INK_BOSS)
		draw_circle(tp, 15.0, Color(0.22, 0.25, 0.35))
		outline_pts(self, ellipse_pts(tp, 15, 15, 0, 28), INK_BOSS, 2.6)
		for bi in 6:
			draw_circle(tp + Vector2.from_angle(TAU * float(bi) / 6.0) * 11.0, 1.8, Color(0.85, 0.87, 0.91))
		var mdot = tp + Vector2.from_angle(aim) * 40.0
		glow_disc(self, mdot, 11.0, RED, 0.5)
		draw_circle(mdot, 4.4, RED)
	# antennae + alternating beacons
	for side in [-1.0, 1.0]:
		draw_line(c + Vector2(side * 52, -44), c + Vector2(side * 72, -80), Color(0.78, 0.8, 0.85), 3.0, true)
		var on = int(time * 1000.0 / 300.0) % 2 == 0
		var col = RED if (on == (side > 0)) else GOLD
		glow_disc(self, c + Vector2(side * 72, -82), 14.0, col, 0.55)
		draw_circle(c + Vector2(side * 72, -82), 4.6, col)
	# core ring: 8 runed segments + orbs
	var eye_c = c + Vector2(0, 2)
	for seg in 8:
		var a0 = time * 0.9 + TAU * float(seg) / 8.0
		var col = BRASS if seg % 2 == 0 else GOLD
		draw_arc(eye_c, 36.0, a0, a0 + TAU / 8.0 - 0.12, 16, col, 6.0, true)
		var orb = eye_c + Vector2.from_angle(a0 + TAU / 16.0) * 36.0
		draw_circle(orb, 6.4, ORANGE)
		outline_pts(self, ellipse_pts(orb, 6.4, 6.4, 0, 18), INK_BOSS, 2.0)
		draw_circle(orb + Vector2(-1.6, -1.6), 2.0, Color(1.0, 0.95, 0.85))
	# pulsing gradient iris (no sclera), slit pupil tracking player
	var pulse = 17.0 + sin(time * 8.0) * 2.6 + (1.0 - frac) * 4.0
	draw_circle(eye_c, pulse, Color(0.17, 0.02, 0.07))
	draw_circle(eye_c, pulse * 0.82, Color(0.56, 0.05, 0.19))
	draw_circle(eye_c + Vector2(-2, -2), pulse * 0.58, RED)
	draw_circle(eye_c + Vector2(-4, -3), pulse * 0.34, Color(1.0, 0.84, 0.87))
	outline_pts(self, ellipse_pts(eye_c, pulse, pulse, 0, 36), INK_BOSS, 3.0)
	var look = (player.pos - eye_c).normalized()
	var pupil_c = eye_c + look * 5.0
	ink_poly(self, ellipse_pts(pupil_c, pulse * 0.30, pulse * 0.78, look.angle() + PI / 2, 24), Color(0.04, 0.01, 0.03), 0.0)
	draw_circle(eye_c + Vector2(-5, -6), 2.6, Color(1, 1, 1, 0.95))
	# brow plates
	for side in [-1.0, 1.0]:
		var brow = PackedVector2Array([c + Vector2(side * 34, -26), c + Vector2(side * 8, -15),
			c + Vector2(side * 12, -26), c + Vector2(side * 30, -34)])
		grad_poly(self, brow, plate_top, plate_bot, c.y - 36, c.y - 12, 2.6, INK_BOSS)
	# damage smoke spawns in update_boss, not _draw
	draw_set_transform(wbase(), 0.0, wzoomv())



func draw_baron_defenses() -> void:
	# Baron telegraphs: weld channel, welder sweep, fuel vent zones,
	# debris-rain warning rings. No armor plates, no shell.
	var c: Vector2 = boss.pos
	for hz in hazard_zones:
		var fade = clampf(float(hz.life) / float(hz.max), 0.0, 1.0)
		if hz.get("rain", false):
			# painted debris falling onto the ring (was flat shadow disc)
			draw_sprite_scaled("boss_debris", hz.pos, hz.pos.x * 0.01,
				lerpf(150.0, 62.0, fade), Color(0.05, 0.04, 0.05, 0.42),
				shake_offset - cam, 1.0, 0.55)
			draw_sprite("boss_debris", hz.pos + Vector2(0, -205.0 * fade),
				hz.pos.x * 0.01 + (1.0 - fade) * 2.4, lerpf(118.0, 58.0, fade),
				Color.WHITE, shake_offset - cam)
			draw_arc(hz.pos, float(hz.r), 0, TAU, 40,
				Color(1.0, 0.45, 0.25, 0.85), 3.0, true)
			draw_arc(hz.pos, float(hz.r) * fade, 0, TAU, 40,
				Color(1.0, 0.75, 0.4, 0.9), 2.4, true)
			continue
		# Painted burning fuel pool + volumetric flame puffs (Dec 26 flat
		# audit; was layered flat polygons + triangle flame tongues).
		var flick = 0.94 + 0.08 * sin(time * 9.0 + hz.pos.x * 0.03)
		if not draw_sprite("boss_fuel_pool", hz.pos, hz.pos.x * 0.01,
				float(hz.r) * 2.45 * flick, Color(1, 1, 1, 0.96 * fade),
				shake_offset - cam):
			draw_circle(hz.pos, float(hz.r), Color(0.42, 0.16, 0.05, 0.9 * fade))
		for fi in 5:
			var fa = time * 1.7 + TAU * float(fi) / 5.0 + hz.pos.x * 0.02
			var fp2 = hz.pos + Vector2.from_angle(fa) * float(hz.r) * 0.46
			draw_sprite("flame_cloud", fp2, fa + time * 0.8,
				float(hz.r) * (0.78 + 0.16 * sin(time * 11.0 + fi * 2.0)),
				Color(1.05, 0.9, 0.75, 0.55 * fade), shake_offset - cam)
		draw_arc(hz.pos, float(hz.r), 0, TAU, 44, Color(1.0, 0.62, 0.22, 0.9 * fade), 3.4, true)
	if float(boss.get("vuln_t", 0.0)) > 0.0:
		for seg in 10:
			var va0 = -time * 2.0 + TAU * float(seg) / 10.0
			draw_arc(c, boss.r + 34.0, va0, va0 + TAU / 10.0 - 0.2, 14,
				Color(1.0, 0.82, 0.4, 0.85), 4.0, true)
	# combat status FX (crimson rage / weakened dim / guard brackets)
	draw_status_fx(boss, boss_visual_radius())
	if boss.get("crane_state", "") == "grab":
		draw_arc(c, boss.r + 52.0, -time * 2.0, -time * 2.0 + TAU * 0.7, 40,
			Color(0.35, 0.95, 0.85, 0.85), 3.0, true)
	if str(boss.get("throw_state", "")) == "windup":
		# junk telegraph: dashed arc to the locked target + shrinking
		# ring + the chunk shaking in the magnet. Dodge after the lock.
		var origin = baron_junk_origin()
		var tgt: Vector2 = boss.throw_target
		var wfrac = 1.0 - clampf(float(boss.throw_windup) / maxf(0.01, float(boss.throw_windup_max)), 0.0, 1.0)
		var locked = float(boss.throw_windup) <= 0.28
		var tcol = Color(1.0, 0.32, 0.2) if locked else Color(1.0, 0.62, 0.25)
		var ctrl = origin.lerp(tgt, 0.5) + Vector2(0, -90.0)
		for seg in 16:
			if seg % 2 == 1:
				continue
			var t0 = float(seg) / 16.0
			var t1 = float(seg + 1) / 16.0
			var p0 = origin.lerp(ctrl, t0).lerp(ctrl.lerp(tgt, t0), t0)
			var p1 = origin.lerp(ctrl, t1).lerp(ctrl.lerp(tgt, t1), t1)
			draw_line(p0, p1, Color(tcol, 0.35 + 0.45 * wfrac), 3.0, true)
		var ring_r = lerpf(96.0, 118.0 if str(boss.throw_kind) == "slam" else 52.0, wfrac)
		draw_arc(tgt, ring_r, 0, TAU, 44, Color(tcol, 0.9), 3.6, true)
		draw_arc(tgt, ring_r * (1.0 - wfrac * 0.55), 0, TAU, 44, Color(1, 1, 1, 0.75), 2.2, true)
		for tk in 4:
			var ta2 = TAU * float(tk) / 4.0 + PI / 4.0
			draw_line(tgt + Vector2.from_angle(ta2) * (ring_r - 12.0),
				tgt + Vector2.from_angle(ta2) * (ring_r + 6.0), Color(tcol, 0.95), 3.4, true)
		draw_sprite("boss_chevron", tgt, PI / 2.0, 30.0 + wfrac * 14.0,
			Color(1, 1, 1, 0.95), shake_offset - cam)
		var held_r = lerpf(14.0, 30.0 if str(boss.throw_kind) == "slam" else 21.0, wfrac)
		var shake_p = origin + Vector2(randf_range(-3, 3), randf_range(-3, 3)) * wfrac
		glow_disc(self, shake_p, held_r * 2.0, Color(0.75, 0.45, 1.0), 0.5)
		draw_junk_chunk(shake_p, held_r, "container" if str(boss.throw_kind) == "slam" else "engine", time * 3.0)
	if float(boss.get("weld_on", 0.0)) > 0.0:
		# welding arcs + shrinking channel ring
		draw_arc(c, boss.r + 26.0, -PI / 2.0,
			-PI / 2.0 + TAU * clampf(float(boss.weld_on) / 3.2, 0.0, 1.0),
			44, Color(0.45, 1.0, 0.55, 0.9), 4.0, true)
		for wi in 3:
			var wa = time * 9.0 + TAU * float(wi) / 3.0
			var wp = c + Vector2.from_angle(wa) * (boss.r * 0.72)
			glow_disc(self, wp, 26.0, Color(1.0, 0.85, 0.35), 0.9)
			draw_sprite("boss_lightning", wp + Vector2.from_angle(wa + 2.4) * 17.0,
				wa + 2.4 - PI / 2.0, 58.0, Color(1.2, 1.05, 0.75, 0.95),
				shake_offset - cam)
	if boss.get("beam_state", "") == "sweep":
		var bd = Vector2.from_angle(float(boss.beam_a))
		# painted lightning/flame beam body (was flat lines), core line
		# kept only as a thin readability spine inside the painted beam
		draw_sprite_stretched("boss_lightning", c + bd * 310.0,
			float(boss.beam_a) + PI / 2.0, 92.0, 620.0, Color(1.25, 1.0, 0.72, 0.92))
		draw_sprite_stretched("flame_cloud", c + bd * 310.0,
			float(boss.beam_a), 620.0, 74.0, Color(1.1, 0.82, 0.55, 0.5))
		draw_line(c, c + bd * 620.0, Color(1.0, 0.95, 0.75, 0.85), 3.0, true)
		glow_disc(self, c + bd * 70.0, 30.0, Color(1.0, 0.85, 0.3), 0.8)
	if float(boss.get("flash", 0.0)) > 0.0:
		draw_circle(c, boss.r + 10.0, Color(1, 1, 1, float(boss.flash) * 0.18))



func draw_baron_detail(c: Vector2, frac: float) -> void:
	# Baron parity pass (Dec 24): Boulder King is a painted sprite with
	# turrets/beacons/core pulse; the Baron was flatter procedural.
	# Same finish here: rust streaks, panel seams, lit windows, faction
	# stencil, hanging chains/hooks, exhaust stacks, damage cracks.
	# Called inside draw_baron's 1.38x transform (local coords).
	if quality == 2:
		return
	var rust = Color(0.58, 0.36, 0.22)
	var panel_col = Color(0.03, 0.07, 0.08, 0.55)
	for lx in [-52.0, -18.0, 18.0, 52.0]:
		draw_line(c + Vector2(lx, -62), c + Vector2(lx * 1.12, 58), panel_col, 1.6, true)
	draw_line(c + Vector2(-78, -18), c + Vector2(78, -18), panel_col, 1.6, true)
	draw_line(c + Vector2(-72, 34), c + Vector2(72, 34), panel_col, 1.6, true)
	for m in (14 if quality == 0 else 7):
		var sx = (lvl_hash(m * 37 + 5) * 2.0 - 1.0) * 68.0
		var sy = (lvl_hash(m * 53 + 9) * 2.0 - 1.0) * 52.0
		draw_line(c + Vector2(sx, sy), c + Vector2(sx + 3.0, sy + 16.0 + lvl_hash(m) * 22.0),
			Color(rust, 0.5), 3.0, true)
		draw_circle(c + Vector2(sx + 6.0, sy - 4.0), 2.0, Color(0.8, 0.86, 0.86, 0.65))
	for wi in 7:
		var wp = c + Vector2(-57.0 + wi * 19.0, -30.0)
		draw_rect(Rect2(wp - Vector2(5.5, 4), Vector2(11, 8)), Color(0.03, 0.06, 0.07))
		var lit = (wi * 2 + int(time * 0.7)) % 5 != 0
		draw_rect(Rect2(wp - Vector2(4, 2.6), Vector2(8, 5.2)),
			Color(1.0, 0.8, 0.45, 0.92) if lit else Color(0.14, 0.26, 0.28))
	text("HELION CLAIM 07", c + Vector2(-96, 22), 13, Color(0.92, 0.97, 0.94, 0.85),
		HORIZONTAL_ALIGNMENT_LEFT, 150.0)
	text("NO REFUNDS", c + Vector2(30, 50), 11, Color(0.95, 0.76, 0.3, 0.85),
		HORIZONTAL_ALIGNMENT_LEFT, 90.0)
	# hanging chains + hooks off the gantry beam, swaying
	for hx in [-118.0, -84.0, 96.0, 128.0]:
		var sway = sin(time * 0.9 + hx) * 5.0
		var chain = PackedVector2Array()
		for cseg in 8:
			var ct = float(cseg) / 7.0
			chain.append(c + Vector2(hx + sway * ct, -112.0 + ct * 62.0))
		draw_polyline(chain, Color(0.13, 0.16, 0.18), 4.2, true)
		draw_polyline(chain, Color(0.68, 0.76, 0.76), 2.0, true)
		var hook_p = chain[7]
		draw_arc(hook_p + Vector2(0, 7), 8.0, 2.6, 6.0, 16, Color(0.82, 0.86, 0.88), 3.6, true)
	# exhaust stacks with heat shimmer caps + warning beacons
	for side in [-1.0, 1.0]:
		var stack = c + Vector2(side * 34, -78)
		solid_poly(sc_rect(stack, Vector2(9, 16), side * 0.06), Color(0.32, 0.42, 0.44),
			Color(0.55, 0.92, 0.88), int(side * 7.0))
		draw_rect(Rect2(stack + Vector2(-9, -19), Vector2(18, 5)), Color(0.1, 0.13, 0.15))
		glow_disc(self, stack + Vector2(0, -20), 15.0, Color(1.0, 0.55, 0.22),
			0.32 + 0.14 * sin(time * 9.0 + side * 2.0))
		var bon = int(time * 1000.0 / 380.0) % 2 == 0
		var bp2 = c + Vector2(side * 86, -52)
		glow_disc(self, bp2, 15.0, Color(1.0, 0.62, 0.25), 0.65 if bon == (side > 0) else 0.12)
		draw_circle(bp2, 3.6, Color(1.0, 0.72, 0.35) if bon == (side > 0) else Color(0.45, 0.28, 0.14))
	# rivet rows along hull edges
	for ri in 11:
		var rx = -66.0 + ri * 13.2
		draw_circle(c + Vector2(rx, -58), 1.9, Color(0.08, 0.12, 0.14))
		draw_circle(c + Vector2(rx - 0.6, -58.6), 0.9, Color(0.9, 0.95, 0.96, 0.85))
		draw_circle(c + Vector2(rx, 62), 1.9, Color(0.08, 0.12, 0.14))
	# damage cracks + scorch as HP falls, ember glow late
	if frac < 0.66:
		var cracks = 3 if frac > 0.36 else 6
		for k in cracks:
			var ca = lvl_hash(k * 61 + 3) * TAU
			var cp = c + Vector2.from_angle(ca) * 42.0
			draw_polyline(PackedVector2Array([cp,
				cp + Vector2.from_angle(ca + 0.7) * 30.0,
				cp + Vector2.from_angle(ca + 0.15) * 54.0]),
				Color(0.04, 0.05, 0.06, 0.85), 2.6, true)
			draw_circle(cp, 15.0, Color(0.07, 0.06, 0.06, 0.38))
		if frac < 0.36 and quality == 0:
			glow_disc(self, c + Vector2(-30, 18), 26.0, Color(1.0, 0.5, 0.18),
				0.45 + 0.25 * sin(time * 12.0))
			glow_disc(self, c + Vector2(38, -24), 20.0, Color(1.0, 0.5, 0.18),
				0.4 + 0.25 * sin(time * 10.0 + 2.0))


func draw_baron_painted() -> void:
	# Painted Baron (Dec 24 art SOP): hull+gantry sprite, painted part
	# sprites at the breakable-part positions; procedural draw_baron is
	# fallback only. Eye pulse / beacons / damage cracks stay overlays.
	var c: Vector2 = boss.pos
	var frac = clampf(boss.hp / boss.max_hp, 0.0, 1.0)
	var phase = int(boss.phase)
	var btint = Color.WHITE.lerp(Color(1.2, 0.75, 0.6), (1.0 - frac) * 0.45)
	draw_sprite("z2_baron", c + Vector2(0, -14), -PI / 2.0, 470.0, btint, shake_offset - cam)
	# eye pulse over painted cyclops eye
	var eye_c = c + Vector2(0, 12)
	var epulse = 30.0 + sin(time * 6.0) * 3.0 + (1.0 - frac) * 8.0
	glow_disc(self, eye_c, epulse * 1.7, Color(0.35, 0.95, 0.85), 0.5)
	draw_circle(eye_c, epulse * 0.42, Color(0.85, 1.0, 0.97, 0.55))
	# painted parts (skip broken — draw_boss_parts draws scorched stubs)
	for part in boss.get("parts", []):
		if bool(part.broken):
			continue
		var pp = boss_part_pos(part)
		var ptint = Color.WHITE
		if float(part.flash) > 0.0:
			ptint = ptint.lerp(Color(2.4, 2.4, 2.4), clampf(float(part.flash), 0.0, 1.0) * 0.85)
		match str(part.id):
			"pod_l", "pod_r":
				draw_sprite("z2_pod", pp, -PI / 2.0, 98.0, ptint, shake_offset - cam)
				glow_disc(self, pp, 40.0, Color(0.35, 0.95, 0.85), 0.45 + 0.15 * sin(time * 7.0))
			"crane":
				if phase < 2:
					# crane boom from hull shoulder to painted magnet head
					var shoulder = c + Vector2(80, -80)
					var elbow = c + Vector2(190, -163) + Vector2(sin(time * 0.9) * 11.0, cos(time * 0.7) * 8.0)
					draw_line(shoulder, elbow, Color(0.16, 0.2, 0.22), 17.0, true)
					draw_line(shoulder, elbow, Color(0.45, 0.55, 0.56), 11.0, true)
					draw_line(elbow, pp + Vector2(0, -30), Color(0.16, 0.2, 0.22), 13.0, true)
					draw_line(elbow, pp + Vector2(0, -30), Color(0.45, 0.55, 0.56), 8.0, true)
					draw_circle(elbow, 13.0, Color(0.25, 0.34, 0.36))
					outline_pts(self, ellipse_pts(elbow, 13, 13, 0, 24), INK_BOSS, 2.6)
					draw_sprite("z2_cranehead", pp, -PI / 2.0 + sin(time * 0.9) * 0.08, 96.0, ptint, shake_offset - cam)
					glow_disc(self, pp + Vector2(0, 34), 34.0, Color(0.75, 0.45, 1.0), 0.45)
			"weld_arm":
				var haim = (player.pos - pp).angle()
				draw_sprite("z2_weldarm", pp, haim + 2.25, 92.0, ptint, shake_offset - cam)
			"welder":
				var waim = (player.pos - pp).angle()
				draw_sprite("z2_weldarm", pp, waim + 2.25, 92.0, ptint, shake_offset - cam)
				glow_disc(self, pp + Vector2.from_angle(waim) * 44.0, 17.0, Color(1.0, 0.85, 0.3), 0.55)
			"tank":
				draw_sprite("z2_tank", pp, -PI / 2.0, 92.0, ptint, shake_offset - cam)
			"antenna":
				pass # painted gantry masts carry it; part ring/HUD marks it
	# crane shear stub + sparks once gone (phase 2+ or broken)
	if phase >= 2 or boss_part_broken("crane"):
		var stub = c + Vector2(80, -80)
		draw_line(stub, stub + Vector2(46, -34), Color(0.16, 0.2, 0.22), 16.0, true)
		draw_line(stub, stub + Vector2(46, -34), Color(0.4, 0.48, 0.49), 10.0, true)
		if randf() < 0.5:
			burst(stub + Vector2(52, -40), Color(1.0, 0.85, 0.4), 2, 190.0)
	# alternating beacons + stencil (identity, subtle over paint)
	for side in [-1.0, 1.0]:
		var on = int(time * 1000.0 / 300.0) % 2 == 0
		var bcol = RED if (on == (side > 0)) else Color(0.35, 0.95, 0.85)
		var bp = c + Vector2(side * 150, -196)
		glow_disc(self, bp, 16.0, bcol, 0.55)
		draw_circle(bp, 4.6, bcol)
	text("LOT 07 — AS IS", c + Vector2(-150, 118), 14, Color(0.9, 0.97, 0.95, 0.75), HORIZONTAL_ALIGNMENT_LEFT, 130.0)
	# damage cracks as HP falls
	if frac < 0.66 and quality != 2:
		var cracks = 3 if frac > 0.36 else 6
		for k in cracks:
			var ca = lvl_hash(k * 61 + 3) * TAU
			var cp = c + Vector2.from_angle(ca) * 58.0
			draw_polyline(PackedVector2Array([cp,
				cp + Vector2.from_angle(ca + 0.7) * 40.0,
				cp + Vector2.from_angle(ca + 0.15) * 72.0]),
				Color(0.04, 0.05, 0.06, 0.85), 2.6, true)
			draw_circle(cp, 19.0, Color(0.07, 0.06, 0.06, 0.38))


func draw_raiju() -> void:
	var c: Vector2 = boss.pos + boss_draw_offset()
	var frac = clampf(boss.hp / boss.max_hp, 0.0, 1.0)
	var es = float(boss.get("enter_scale", 1.0))
	var btint = Color.WHITE.lerp(Color(1.2, 0.75, 0.6), (1.0 - frac) * 0.45)
	var face = float(boss.face)
	# Cable tail sways behind the body (faster when enraged).
	var tail_sway = sin(boss.t * 2.1) * 0.28 * (1.6 if boss.enraged else 1.0)
	draw_part("raiju_tail", c - Vector2.from_angle(face) * 132.0 * es, face + PI + tail_sway, 262.0 * es, btint, Vector2(0.30, 0.02))
	# Four plated legs on body-space pivots; forelegs raise for the
	# pounce (leg_raise is lerped in update_baron — no snapping).
	var leg_ph = float(boss.get("leg_ph", 0.0))
	var leg_raise = float(boss.get("leg_raise", 0.0))
	for i in 4:
		var front = i < 2
		var side = -1.0 if i % 2 == 0 else 1.0
		var off = Vector2(side * (64.0 if front else 68.0), -92.0 if front else 102.0)
		var pivot = c + off.rotated(face + PI / 2.0) * es
		var step = sin(leg_ph + (0.0 if i % 3 == 0 else PI)) * 0.10
		var lvec = Vector2(side * 0.34, -0.35 if front else 0.55)
		if front:
			lvec.y -= leg_raise * 0.8
			lvec.x += side * leg_raise * 0.15
		var ldir = lvec.rotated(face + PI / 2.0).angle() + step
		var ltint = btint if front else btint * Color(0.82, 0.82, 0.88)
		draw_part("raiju_leg", pivot, ldir, (240.0 if front else 220.0) * es, ltint, Vector2(0.45, 0.03), side < 0.0)
	# Torso with the Keelstar ribcage.
	draw_sprite("raiju_torso", c, face, 330.0 * es, btint, shake_offset - cam)
	var chest = c + Vector2.from_angle(face) * 8.0
	var pulse = 24.0 + sin(time * 7.0) * 3.0 + (1.0 - frac) * 7.0
	glow_disc(self, chest, pulse * 1.8, Color(0.55, 0.8, 1.0), 0.55)
	draw_circle(chest, pulse * 0.45, Color(0.8, 0.95, 1.0, 0.5))
	# Head on its neck pivot, tracking the player with weight.
	var neck = c + Vector2.from_angle(face) * 118.0 * es
	var head_a = float(boss.get("head_a", face))
	draw_part("raiju_head", neck, head_a, 252.0 * es, btint, Vector2(0.5, 0.97))
	# Horn arcs crawl while the storm builds.
	if str(boss.get("pounce_state", "")) == "tell" or str(boss.get("over_state", "")) == "charge" or randf() < 0.25:
		for s in [-1.0, 1.0]:
			var hp2 = neck + Vector2.from_angle(head_a) * 205.0 * es + Vector2.from_angle(head_a + PI / 2.0) * s * 34.0
			draw_sprite("boss_lightning", hp2, head_a - PI / 2.0, 74.0, Color(1, 1, 1, 0.5), shake_offset - cam)
	# Pounce lane telegraph (timing overlay; the bolt body is painted).
	if str(boss.get("pounce_state", "")) == "tell":
		var dir = Vector2.from_angle(float(boss.get("pounce_dir", face)))
		var a2 = c + dir * 120.0
		var b2 = c + dir * 760.0
		var blink = 0.10 + 0.10 * sin(time * 22.0)
		draw_line(a2, b2, Color(0.55, 0.75, 1.0, blink), 96.0, true)
		draw_line(a2 + dir.orthogonal() * 48.0, b2 + dir.orthogonal() * 48.0, Color(0.65, 0.85, 1.0, 0.8), 3.0, true)
		draw_line(a2 - dir.orthogonal() * 48.0, b2 - dir.orthogonal() * 48.0, Color(0.65, 0.85, 1.0, 0.8), 3.0, true)
		draw_sprite("boss_chevron", c + dir * 300.0, float(boss.get("pounce_dir", face)) - PI / 2.0, 60.0, Color(1, 1, 1, 0.7), shake_offset - cam)
		draw_sprite("boss_chevron", c + dir * 520.0, float(boss.get("pounce_dir", face)) - PI / 2.0, 60.0, Color(1, 1, 1, 0.5), shake_offset - cam)


func draw_baron() -> void:
	if sprites.has("raiju_torso"):
		draw_raiju()
		return
	# Salvage Baron silhouette: wide anchored salvage mech — wreck-spine
	# gantry behind, magnet crane arm (shears off at phase 2), reactor pods
	# as glowing weak points, welder arms, price-tag stencil.
	# Scaled up 1.38x (Christopher, Dec 24) so parts read and hit easier:
	# whole body drawn through a transform about his center; part
	# positions/radii in boss_make_parts are scaled to match.
	if sprites.has("z2_baron"):
		draw_baron_painted()
		return
	var c: Vector2 = boss.pos
	var bs = 1.38
	draw_set_transform(wbase() + view_zoom * c * (1.0 - bs), 0.0, Vector2(bs, bs) * view_zoom)
	var frac = clampf(boss.hp / boss.max_hp, 0.0, 1.0)
	var phase = int(boss.phase)
	var hi = Color(0.4, 0.58, 0.58)
	var lo = Color(0.09, 0.16, 0.18)
	var rust = Color(0.58, 0.36, 0.22)
	# wreck spine gantry he is anchored to: solid plated beams + bolts
	for gx in [-150.0, 150.0]:
		solid_poly(sc_rect(c + Vector2(gx, -35), Vector2(11, 158), 0.0),
			Color(0.3, 0.44, 0.46), Color(0.55, 0.92, 0.88), int(gx))
		for gy in 6:
			draw_line(c + Vector2(gx - 17, -170 + gy * 52), c + Vector2(gx + 17, -140 + gy * 52),
				Color(0.36, 0.52, 0.54), 5.0, true)
			draw_circle(c + Vector2(gx, -160 + gy * 52), 3.0, Color(0.08, 0.12, 0.14))
			draw_circle(c + Vector2(gx - 1, -161 + gy * 52), 1.4, Color(0.88, 0.94, 0.96, 0.85))
	solid_poly(sc_rect(c + Vector2(0, -120), Vector2(162, 10), 0.0),
		Color(0.34, 0.48, 0.5), Color(0.55, 0.92, 0.88), 31)
	sc_panels(c + Vector2(0, -120), 0.0, Vector2(150, 7), 31, Color(0.08, 0.14, 0.16), 8)
	for side in [-1.0, 1.0]:
		draw_line(c + Vector2(side * 150, -120), c + Vector2(side * 60, -40), Color(0.16, 0.2, 0.22), 5.0, true)
		draw_line(c + Vector2(side * 150, -120), c + Vector2(side * 60, -40), Color(0.78, 0.82, 0.82), 2.2, true)
	# reactor pods (weak points) — bright teal cores in rust housings
	for side in [-1.0, 1.0]:
		var pod = c + Vector2(side * 98, 18)
		var pod_dead = boss_part_broken("pod_l" if side < 0.0 else "pod_r")
		grad_poly(self, ellipse_pts(pod, 30, 36, side * 0.2, 28), Color(0.2, 0.16, 0.14) if pod_dead else rust, lo, pod.y - 36, pod.y + 36, 3.0, INK_BOSS)
		var ppulse = 13.0 + sin(time * 7.0 + side) * 2.4 + (1.0 - frac) * 4.0
		if pod_dead:
			draw_circle(pod, ppulse * 0.8, Color(0.05, 0.06, 0.07))
		else:
			glow_disc(self, pod, 34.0, Color(0.35, 0.95, 0.85), 0.65)
			draw_circle(pod, ppulse, Color(0.2, 0.95, 0.85))
			draw_circle(pod, ppulse * 0.55, Color(0.85, 1.0, 0.97))
		outline_pts(self, ellipse_pts(pod, ppulse, ppulse, 0, 28), INK_BOSS, 2.4)
		for bi in 6:
			draw_circle(pod + Vector2.from_angle(TAU * float(bi) / 6.0) * 26.0, 2.4, Color(0.85, 0.87, 0.91))
	# main hull: broad salvage barge-mech, not a rock
	var hull_local = [Vector2(0, 78), Vector2(52, 52), Vector2(84, 6), Vector2(70, -44),
		Vector2(30, -66), Vector2(-30, -66), Vector2(-70, -44), Vector2(-84, 6), Vector2(-52, 52)]
	var hull = PackedVector2Array()
	for lp in hull_local:
		hull.append(c + lp)
	grad_poly(self, hull, hi, lo, c.y - 66, c.y + 78, 3.6, INK_BOSS)
	for f in 12:
		var fx = float((f * 53) % 140 - 70)
		var fy = float((f * 67) % 110 - 50)
		var ctr = c + Vector2(fx * 0.85, fy * 0.85)
		draw_colored_polygon(PackedVector2Array([ctr, ctr + Vector2(24, 5), ctr + Vector2(5, 22)]),
			Color(0.7, 1.0, 0.95, 0.08) if f % 2 == 0 else Color(0, 0, 0, 0.3))
	# bolted plates + hazard band + stencil
	for pl in [[-64.0, -52.0, 46.0, 30.0, -0.1], [22.0, -54.0, 44.0, 28.0, 0.08],
			[-70.0, 16.0, 38.0, 30.0, 0.06], [36.0, 14.0, 38.0, 30.0, -0.05]]:
		var rect = Rect2(pl[0], pl[1], pl[2], pl[3])
		var pts = PackedVector2Array()
		for pp in rounded_pts(rect, 5.0):
			pts.append(c + pp.rotated(pl[4]))
		grad_poly(self, pts, Color(0.36, 0.46, 0.47), Color(0.1, 0.16, 0.18),
			c.y + pl[1], c.y + pl[1] + pl[3], 2.6, INK_BOSS)
		for bolt in [Vector2(pl[0] + 6, pl[1] + 6), Vector2(pl[0] + pl[2] - 6, pl[1] + 6),
				Vector2(pl[0] + 6, pl[1] + pl[3] - 6), Vector2(pl[0] + pl[2] - 6, pl[1] + pl[3] - 6)]:
			draw_circle(c + bolt.rotated(pl[4]), 2.6, Color(0.82, 0.88, 0.9))
	var hz = PackedVector2Array()
	for pp2 in [Vector2(-44, 56), Vector2(20, 56), Vector2(20, 67), Vector2(-44, 67)]:
		hz.append(c + pp2)
	ink_poly(self, hz, Color(0.91, 0.71, 0.0), 2.0, INK_BOSS)
	for i in 7:
		draw_line(c + Vector2(-40 + i * 9, 67), c + Vector2(-34 + i * 9, 56), INK_BOSS, 3.4, true)
	text("LOT 07 — AS IS", c + Vector2(24, -38), 14, Color(0.9, 0.97, 0.95, 0.9), HORIZONTAL_ALIGNMENT_LEFT, 110.0)
	# magnet crane arm (gone from phase 2 — sheared stub + sparks)
	if phase < 2 and not boss_part_broken("crane"):
		var shoulder = c + Vector2(58, -58)
		var elbow = c + Vector2(138, -118) + Vector2(sin(time * 0.9) * 8.0, cos(time * 0.7) * 6.0)
		var magnet_p = elbow + Vector2(26, 54)
		draw_line(shoulder, elbow, Color(0.45, 0.55, 0.56), 13.0, true)
		draw_line(elbow, magnet_p, Color(0.45, 0.55, 0.56), 10.0, true)
		draw_line(elbow, magnet_p + Vector2(0, 34), Color(0.7, 0.72, 0.7), 2.6, true)
		draw_circle(shoulder, 13.0, Color(0.25, 0.34, 0.36))
		outline_pts(self, ellipse_pts(shoulder, 13, 13, 0, 24), INK_BOSS, 2.6)
		draw_circle(elbow, 10.0, Color(0.25, 0.34, 0.36))
		outline_pts(self, ellipse_pts(elbow, 10, 10, 0, 24), INK_BOSS, 2.4)
		# horseshoe magnet head
		draw_arc(magnet_p + Vector2(0, 34), 20.0, PI * 0.95, PI * 2.05, 28, Color(0.85, 0.2, 0.25), 11.0, true)
		glow_disc(self, magnet_p + Vector2(0, 40), 30.0, Color(0.75, 0.45, 1.0), 0.45)
	else:
		var stub = c + Vector2(58, -58)
		draw_line(stub, stub + Vector2(34, -26), Color(0.4, 0.48, 0.49), 12.0, true)
		if randf() < 0.5:
			burst(c + (stub + Vector2(38, -30) - c) * 1.38, Color(1.0, 0.85, 0.4), 2, 190.0)
	# weld arm (left)
	var hp_pos = c + Vector2(-72, 34)
	var haim = (player.pos - hp_pos).angle()
	var hbarrel = PackedVector2Array()
	for bp in [Vector2(4, -6), Vector2(48, -6), Vector2(48, 6), Vector2(4, 6)]:
		hbarrel.append(hp_pos + bp.rotated(haim))
	grad_poly(self, hbarrel, Color(0.5, 0.56, 0.58), Color(0.14, 0.2, 0.22), hp_pos.y - 8, hp_pos.y + 8, 2.4, INK_BOSS)
	draw_circle(hp_pos, 15.0, Color(0.22, 0.32, 0.34))
	outline_pts(self, ellipse_pts(hp_pos, 15, 15, 0, 28), INK_BOSS, 2.6)
	var htip = hp_pos + Vector2.from_angle(haim) * 52.0
	ink_poly(self, PackedVector2Array([htip, htip + Vector2.from_angle(haim + 2.6) * 13.0,
		htip + Vector2.from_angle(haim - 2.6) * 13.0]), Color(0.88, 0.9, 0.92), 2.0, INK_BOSS)
	# welder arm (right) + cockpit eye
	var wp_pos = c + Vector2(72, 38)
	draw_line(c + Vector2(44, 20), wp_pos, Color(0.45, 0.55, 0.56), 10.0, true)
	draw_circle(wp_pos, 11.0, Color(0.25, 0.34, 0.36))
	outline_pts(self, ellipse_pts(wp_pos, 11, 11, 0, 24), INK_BOSS, 2.4)
	glow_disc(self, wp_pos + Vector2(14, 6), 16.0, Color(1.0, 0.85, 0.3), 0.55)
	draw_circle(wp_pos + Vector2(14, 6), 3.6, Color(1.0, 0.95, 0.75))
	var eye_c = c + Vector2(0, -6)
	var epulse = 15.0 + sin(time * 6.0) * 2.0 + (1.0 - frac) * 4.0
	draw_circle(eye_c, epulse + 7.0, Color(0.12, 0.2, 0.22))
	outline_pts(self, ellipse_pts(eye_c, epulse + 7.0, epulse + 7.0, 0, 32), INK_BOSS, 3.0)
	draw_circle(eye_c, epulse, Color(0.1, 0.5, 0.48))
	draw_circle(eye_c, epulse * 0.62, Color(0.35, 0.95, 0.85))
	var look = (player.pos - eye_c).normalized()
	draw_circle(eye_c + look * 5.0, epulse * 0.3, Color(0.03, 0.08, 0.09))
	draw_circle(eye_c + Vector2(-5, -6), 2.6, Color(1, 1, 1, 0.95))
	# antennae + alternating beacons
	for side in [-1.0, 1.0]:
		draw_line(c + Vector2(side * 40, -62), c + Vector2(side * 58, -98), Color(0.75, 0.82, 0.84), 3.0, true)
		var on = int(time * 1000.0 / 300.0) % 2 == 0
		var bcol = RED if (on == (side > 0)) else Color(0.35, 0.95, 0.85)
		glow_disc(self, c + Vector2(side * 58, -100), 14.0, bcol, 0.55)
		draw_circle(c + Vector2(side * 58, -100), 4.6, bcol)
	draw_baron_detail(c, frac)
	draw_set_transform(wbase(), 0.0, wzoomv())


func _draw_additive() -> void:
	draw_fx_layer(additive)


# All glow FX, drawn on additive child (or main canvas as fallback).
func draw_fx_layer(ci) -> void:
	var alive = state in ["playing", "boss", "warning", "upgrade"]
	# boss engine wash + eye glow under everything else in FX layer
	if not boss.is_empty() and state in ["boss", "warning", "upgrade"]:
		glow_disc(ci, boss.pos + Vector2(0, -52), 110.0, Color(1.0, 0.47, 0.24), 0.42)
		var frac = clampf(boss.hp / boss.max_hp, 0.0, 1.0)
		glow_disc(ci, boss.pos + Vector2(0, 2), 58.0, Color(1.0, 0.24, 0.35), 0.5 + (1.0 - frac) * 0.3)
	# engine wash only — Dec 25, 2026 (Christopher): no red/magenta
	# aura glow around player ships (all 8). Engine trails stay.
	if alive and state != "upgrade":
		if any_overclock():
			# overclocked hardware barely holding together: sparks only,
			# no orange/red halo disc around the hull
			for k in 5:
				var sp = player.pos + Vector2(randf_range(-34, 34), randf_range(-30, 30))
				ci.draw_line(sp, sp + Vector2(randf_range(-16, 16), randf_range(-16, 16)), Color(1.0, 0.75, 0.3, randf_range(0.4, 0.95)), 2.0, true)
		var dir = Vector2.from_angle(player.angle)
		glow_disc(ci, player.pos - dir * 34.0, 36.0, Color(0.55, 0.78, 1.0), 0.28)
	# Afterburner solar fire trail: layered painted volumetric flame
	# puffs (Dec 26, 2026, Christopher: flat star polygons rejected).
	# Three rotating flame-cloud sprites per node at different scales/
	# depths + rising embers; no flat polygons, no flat discs.
	for node in solar_trail:
		var nf = clampf(float(node.life) / maxf(float(node.max), 0.01), 0.0, 1.0)
		var nr = float(node.r) * (0.85 + 0.3 * nf)
		var flick = 0.92 + 0.13 * sin(time * 11.0 + float(node.seed) * 3.0)
		glow_disc(ci, node.pos, nr * 1.6, Color(1.0, 0.5, 0.18), 0.30 * nf)
		# deep ember-red base puff, slow counter-rotation
		if not weapon_sprite(ci, "flame_cloud", node.pos, float(node.seed) - time * 0.35, nr * 2.45 * flick, Color(0.85, 0.42, 0.30, 0.65 * nf)):
			glow_disc(ci, node.pos, nr, Color(1.0, 0.5, 0.18), 0.6 * nf)
		# main gold-orange body, offset so puffs overlap like real fire
		var off1 = Vector2.from_angle(float(node.seed) * 2.0 + time * 0.6) * nr * 0.28
		weapon_sprite(ci, "flame_cloud", node.pos + off1, float(node.seed) * 1.7 + time * 0.55, nr * 1.9 * flick, Color(1.05, 0.88, 0.72, 0.80 * nf))
		# white-hot core puff, smaller and brighter, fastest churn
		var off2 = Vector2.from_angle(float(node.seed) * 3.0 - time * 0.9) * nr * 0.16
		weapon_sprite(ci, "flame_cloud", node.pos + off2, float(node.seed) * 2.9 - time * 0.85, nr * 1.2 * (2.0 - flick), Color(1.25, 1.1, 0.9, 0.85 * nf))
		if quality == 0:
			# rising ember particles curling up out of the flame
			for ember in 5:
				var cyc = fmod(time * 0.9 + float(node.seed) + float(ember) * 0.37, 1.0)
				var ea = float(node.seed) * 3.0 + float(ember) * 2.4 + cyc * 2.2
				var ep = node.pos + Vector2(cos(ea) * nr * (0.75 - cyc * 0.35), -cyc * nr * 1.5 + sin(ea) * nr * 0.3)
				weapon_sprite(ci, "flame_cloud", ep, ea + time * 2.0, nr * 0.34 * (1.0 - cyc * 0.6), Color(1.2, 0.85, 0.5, 0.8 * nf * (1.0 - cyc)))
	# Acid Bomb aerosol clouds: painted cloud puffs, layered + drifting.
	for c in acid_clouds:
		var cf = clampf(float(c.life) / maxf(float(c.max), 0.01), 0.0, 1.0)
		var grow = 1.0 - 0.25 * cf
		glow_disc(ci, c.pos, float(c.r) * 1.25, Color(0.45, 1.0, 0.3), 0.22 * cf)
		for puff in 3:
			var pa = float(c.seed) + TAU * float(puff) / 3.0 + time * 0.12 * (1.0 if puff % 2 == 0 else -1.0)
			var pp = c.pos + Vector2.from_angle(pa) * float(c.r) * 0.34
			var ps = float(c.r) * 2.0 * grow * (1.0 if puff == 0 else 0.72)
			if not weapon_sprite(ci, "acid_cloud", pp, float(c.rot) + time * 0.08 * (1.0 if puff % 2 == 0 else -1.0), ps, Color(1, 1, 1, 0.62 * cf)):
				ci.draw_circle(pp, ps * 0.32, Color(0.5, 1.0, 0.32, 0.4 * cf))
		if quality == 0:
			for drop in 4:
				var da = float(c.seed) * 2.0 + time * 1.7 + TAU * float(drop) / 4.0
				ci.draw_circle(c.pos + Vector2.from_angle(da) * float(c.r) * 0.8, 2.4, Color(0.7, 1.0, 0.4, 0.85 * cf))
	# Melted ships drip acid.
	for e in enemies:
		if float(e.get("acid_t", 0.0)) > 0.0 and not e.get("dead", false):
			glow_disc(ci, e.pos, e.r * 1.5, Color(0.5, 1.0, 0.3), 0.3)
			for drip in 3:
				var dx = sin(time * 6.0 + float(drip) * 2.1 + e.pos.x) * e.r * 0.6
				ci.draw_circle(e.pos + Vector2(dx, e.r * 0.7 + fmod(time * 60.0 + float(drip) * 17.0, 22.0)), 2.2, Color(0.65, 1.0, 0.35, 0.9))
	# Acid bombs in flight: painted canister arcing to target.
	for b in acid_bombs:
		var bf = clampf(float(b.t) / float(b.fuse), 0.0, 1.0)
		var arc_h = sin(bf * PI) * 90.0
		var bp = b.pos + Vector2(0, -arc_h)
		var heading = (b.target - b.start).angle()
		ci.draw_circle(b.target, 26.0 + 10.0 * sin(time * 10.0), Color(0.55, 1.0, 0.35, 0.16))
		outline_pts(ci, ellipse_pts(b.target, 34.0, 34.0, 0.0, 28), Color(0.55, 1.0, 0.35, 0.65), 2.0)
		if not weapon_sprite(ci, "weapon_acidbomb", bp, heading, 62.0 + arc_h * 0.22):
			ci.draw_circle(bp, 13.0, Color(0.55, 1.0, 0.35))
	# engine trail ribbon (tapered segments)
	for i in range(1, trail.size()):
		var a = trail[i - 1]
		var b = trail[i]
		var f = clampf(b.life / b.max, 0.0, 1.0)
		var base_col = Color(0.35, 0.65, 1.0)
		var col = Color(0.49, 0.98, 1.0) if b.get("hot", false) else base_col
		ci.draw_line(a.pos, b.pos, Color(col, f * 0.35), 2.0 + f * 9.0, true)
		ci.draw_line(a.pos, b.pos, Color(1, 1, 1, f * 0.5), 1.0 + f * 3.0, true)
		if quality == 0 and i % 3 == 0:
			var tw = (b.pos - a.pos).orthogonal().normalized() * (4.0 + f * 7.0)
			ci.draw_line(a.pos + tw, b.pos + tw * 0.6, Color(col, f * 0.22), 1.6, true)
			ci.draw_line(a.pos - tw, b.pos - tw * 0.6, Color(col, f * 0.22), 1.6, true)
			ci.draw_circle(b.pos, 1.6 + f * 2.2, Color(1.0, 0.82, 0.45, f * 0.7))
	# dash ghosts: detailed ship silhouette (fuselage, booms, canopy,
	# engine flames) fading out — finished art, not an outline dart
	for g in ghosts:
		var a = clampf(g.life / g.max, 0.0, 1.0) * 0.6
		var gdir = Vector2.from_angle(g.angle)
		var gperp = gdir.orthogonal()
		for side in [-1.0, 1.0]:
			var boom = PackedVector2Array()
			for lp in [Vector2(30, side * 11), Vector2(12, side * 15), Vector2(-22, side * 15),
					Vector2(-30, side * 11), Vector2(-22, side * 7), Vector2(14, side * 7)]:
				boom.append(g.pos + (gdir * lp.x + gperp * lp.y) * 0.8)
			ci.draw_colored_polygon(boom, Color(0.35, 0.85, 1.0, a * 0.55))
			ci.draw_colored_polygon(PackedVector2Array([
				g.pos + (gdir * -30.0 + gperp * side * 13.5) * 0.8,
				g.pos + (gdir * -52.0 + gperp * side * 11.0) * 0.8,
				g.pos + (gdir * -30.0 + gperp * side * 8.5) * 0.8]),
				Color(0.55, 0.9, 1.0, a * 0.7))
		var fus = PackedVector2Array()
		for lp2 in [Vector2(38, 0), Vector2(14, -7), Vector2(-18, -6), Vector2(-26, 0),
				Vector2(-18, 6), Vector2(14, 7)]:
			fus.append(g.pos + (gdir * lp2.x + gperp * lp2.y) * 0.8)
		ci.draw_colored_polygon(fus, Color(0.65, 0.95, 1.0, a * 0.8))
		ci.draw_colored_polygon(sc_scaled(fus, 0.55, gdir * 4.0), Color(1, 1, 1, a * 0.85))
		outline_pts(ci, fus, Color(0.49, 0.98, 1.0, a), 2.0)
		for gl in [-14.0, 0.0, 14.0]:
			var gp0 = g.pos + gperp * gl - gdir * 18.0
			ci.draw_line(gp0, gp0 - gdir * (34.0 + a * 46.0), Color(0.49, 0.98, 1.0, a * 0.55), 1.8, true)
	# pickup glow
	for p in pickups:
		glow_disc(ci, p.pos, 26.0 if p.reactor else 15.0, PURPLE if p.reactor else GOLD, 0.4)
		if quality < 2:
			for pk in 3:
				var pa = time * 3.4 + TAU * float(pk) / 3.0 + p.pos.x * 0.01
				ci.draw_circle(p.pos + Vector2.from_angle(pa) * (17.0 if p.reactor else 12.0), 1.8,
					Color(0.91, 0.84, 1.0, 0.9) if p.reactor else Color(1.0, 0.9, 0.55, 0.9))
	# gravity vortices: 3 spiral arms + black core + accretion ellipse
	for v in vortices:
		var a = clampf(v.life / v.max, 0.0, 1.0)
		var oc_grav = oc("gravity")
		var arms = 5 if oc_grav else 3
		for arm in arms:
			var pts = PackedVector2Array()
			for i in 14:
				var t = float(i) / 13.0
				var ang = float(arm) * TAU / float(arms) + t * (6.2 if oc_grav else 4.6) + time * (22.0 if oc_grav else 12.0)
				var rr = v.r * (1.0 - t * 0.92) * (randf_range(0.88, 1.14) if oc_grav else 1.0)
				pts.append(v.pos + Vector2(cos(ang) * rr, sin(ang) * rr * 0.72))
			glow_polyline(ci, pts, Color(1.0, 0.75, 0.45) if oc_grav and arm == 0 else (Color(0.91, 0.84, 1.0) if arm == 0 else PURPLE),
				(5.0 if arm == 0 else 3.4) if oc_grav else (3.4 if arm == 0 else 2.4), a)
		if oc_grav:
			for k in 8:
				var da = randf() * TAU
				var d0 = v.pos + Vector2.from_angle(da) * v.r * randf_range(0.75, 1.1)
				ci.draw_line(d0, d0.lerp(v.pos, 0.45), Color(0.91, 0.84, 1.0, 0.75 * a), 2.4, true)
		ci.draw_circle(v.pos, (38.0 + randf_range(-7.0, 9.0)) if oc_grav else 26.0, Color(0.08, 0.02, 0.16, 0.9 * a))
		ci.draw_circle(v.pos, 19.0 if oc_grav else 13.0, Color(0, 0, 0, a))
		var acc = ellipse_pts(v.pos, 20, 7, 0.3, 32)
		acc.append(acc[0])
		ci.draw_polyline(acc, Color(0.91, 0.84, 1.0, a), 2.0, true)
	# ion beam(s): main firing mode; Split Shot splits the beam
	if ion_active() and state in ["playing", "boss", "warning"]:
		var n_beams = ion_beam_count()
		for bi in n_beams:
			var dir = Vector2.from_angle(player.angle + ion_beam_spread(bi, n_beams))
			var start_p = player.pos + dir * 26.0
			var end_p = player.pos + dir * 760.0
			var oc_ion = oc("ion")
			var bw = [10.0, 23.0, 37.0, 52.0][clampi(player.ion - 1, 0, 3)] * maxf(0.55, 1.0 / sqrt(float(n_beams))) * (randf_range(0.62, 1.5) if oc_ion else (0.85 + randf() * 0.3))
			if oc_ion:
				# UNSTABLE: segmented beam, violent perpendicular jitter, orange-hot core
				var perp = Vector2(-dir.y, dir.x)
				var seg_pts = PackedVector2Array()
				for i in 13:
					var t = float(i) / 12.0
					var jitter = randf_range(-1.0, 1.0) * bw * 0.55 * sin(t * PI)
					seg_pts.append(start_p.lerp(end_p, t) + perp * jitter)
				ci.draw_polyline(seg_pts, Color(1.0, 0.45, 0.12, 0.30), bw * 2.7, true)
				ci.draw_polyline(seg_pts, Color(0.0, 0.78, 1.0, 0.42), bw * 1.8, true)
				ci.draw_polyline(seg_pts, Color(0.55, 0.95, 1.0, 0.85), bw, true)
				ci.draw_polyline(seg_pts, Color(1.0, 0.92, 0.75, 0.98), bw * 0.45, true)
			else:
				ci.draw_line(start_p, end_p, Color(0.0, 0.55, 1.0, 0.16), bw * 2.6, true)
				ci.draw_line(start_p, end_p, Color(0.0, 0.78, 1.0, 0.32), bw * 1.7, true)
				ci.draw_line(start_p, end_p, Color(0.47, 0.92, 1.0, 0.75), bw, true)
				ci.draw_line(start_p, end_p, Color(1, 1, 1, 0.95), bw * 0.42, true)
			var ion_gold = upgrades.get("tempestbeam", 0) > 0 or upgrades.get("stormfield", 0) > 0 or upgrades.get("lanceofdawn", 0) > 0 or upgrades.get("zeus", 0) > 0 or upgrades.get("horizon", 0) > 0 or upgrades.get("skyfall", 0) > 0
			for pulse_i in maxi(2, [7, 5, 3][quality] / n_beams):
				var pt = fposmod(time * 1.9 + float(pulse_i) / 7.0, 1.0)
				var pp2 = start_p.lerp(end_p, pt)
				glow_disc(ci, pp2, bw * (1.5 - pt * 0.6), GOLD if ion_gold else CYAN, 0.55)
				ci.draw_circle(pp2, bw * 0.3, Color(1, 1, 1, 0.8))
			ci.draw_arc(start_p, bw * 1.15, time * 6.0, time * 6.0 + PI * 1.4, 24, Color(GOLD if ion_gold else CYAN, 0.85), 2.6, true)
			glow_disc(ci, start_p, bw * (2.1 if oc_ion else 1.6), ORANGE if oc_ion else CYAN, 0.85)
			glow_disc(ci, player.pos + dir * 560.0, bw * 2.2, CYAN, 0.65)
			for k in maxi(2, (11 if oc_ion else (3 + player.ion * 2)) / n_beams):
				var base = player.pos + dir * randf_range(60.0, 520.0)
				var off = Vector2(-dir.y, dir.x) * randf_range(-1.7, 1.7) * bw
				ci.draw_line(base, base + off + dir * randf_range(-24.0, 24.0), Color(1.0, 0.8, 0.45, 0.95) if oc_ion else Color(0.75, 0.96, 1.0, 0.85), 2.6 if oc_ion else 1.8, true)
	# Repulser Shield: ready tell arcs orbit the hull while armed; while
	# reflecting, a full bubble encloses the whole ship with a rim that
	# drains as the 2.5s window runs out.
	if effective_level("repulser") > 0 and state in ["playing", "boss", "warning"]:
		var rep_active = float(player.get("repulser_active_t", 0.0))
		if rep_active > 0.0:
			var rp2 = repulser_params()
			var bubble_r = float(rp2.radius)
			var frac_left = clampf(rep_active / float(rp2.duration), 0.0, 1.0)
			ci.draw_circle(player.pos, bubble_r, Color(0.49, 0.98, 1.0, 0.07 + 0.04 * sin(time * 10.0)))
			ci.draw_arc(player.pos, bubble_r, 0, TAU, 64, Color(0.49, 0.98, 1.0, 0.35), 5.0, true)
			ci.draw_arc(player.pos, bubble_r, -PI / 2.0, -PI / 2.0 + TAU * frac_left, 64, Color(0.75, 0.98, 1.0, 0.95), 3.0, true)
			for seg_i in 8:
				var sa = time * 2.2 + TAU * float(seg_i) / 8.0
				ci.draw_arc(player.pos, bubble_r * 0.92, sa, sa + 0.4, 10, Color(0.55, 0.95, 1.0, 0.7), 2.4, true)
		else:
			var rep_ready = float(player.get("repulser_cd", 0.0)) <= 0.0
			var rep_a = 0.55 + 0.25 * sin(time * 5.0) if rep_ready else 0.14
			for seg_i in 6:
				var sa = time * 1.4 + TAU * float(seg_i) / 6.0
				ci.draw_arc(player.pos, 34.0, sa, sa + 0.62, 10, Color(0.49, 0.98, 1.0, rep_a), 2.6, true)
	# Tesla Shield bubble: hex energy shell, dashed rotating rim, surface crackle.
	# Drawn radius matches tesla_radius(), the actual shock-damage range.
	if player.get("tesla", 0) > 0 and state in ["playing", "boss", "warning"]:
		var radius = tesla_radius()
		var oc_tesla = oc("tesla")
		var tesla_asc = upgrades.get("stormfield", 0) > 0 or upgrades.get("razorstorm", 0) > 0
		var bubble_col = Color(1.0, 0.62, 0.25) if oc_tesla else Color(0.72, 0.45, 1.0)
		ci.draw_circle(player.pos, radius, Color(bubble_col, 0.045 if oc_tesla else 0.035))
		ci.draw_circle(player.pos, radius * 0.95, Color(bubble_col, 0.035))
		ci.draw_arc(player.pos, radius * 0.97, 0, TAU, 72, Color(bubble_col, 0.24 if tesla_asc else 0.20), radius * 0.07, true)
		for ring_i in 3:
			var rr = radius * [0.38, 0.68, 0.94][ring_i]
			var rot = time * (0.25 if ring_i % 2 == 0 else -0.18) + float(ring_i) * 0.35
			var hex_pts = PackedVector2Array()
			for i in 7:
				var ha = rot + TAU * float(i % 6) / 6.0
				hex_pts.append(player.pos + Vector2.from_angle(ha) * rr)
			ci.draw_polyline(hex_pts, Color(bubble_col, 0.10 + float(ring_i) * 0.035), 1.6, true)
		var dash_off = -time * 0.42
		for i in 28:
			var a0 = dash_off + TAU * float(i) / 28.0
			ci.draw_arc(player.pos, radius, a0, a0 + TAU / 28.0 * 0.58, 8, Color(bubble_col, 0.65), 2.4 if oc_tesla else 2.2, true)
		var node_n = [10, 8, 6][quality] + player.tesla * 2
		for ni in node_n:
			var na = -time * 0.9 + TAU * float(ni) / float(node_n)
			var np = player.pos + Vector2.from_angle(na) * radius
			ci.draw_circle(np, 3.2, Color(1, 1, 1, 0.9))
			glow_disc(ci, np, 11.0, bubble_col, 0.65)
			if quality == 0 and ni % 2 == 0:
				ci.draw_line(player.pos + Vector2.from_angle(na) * radius * 0.55, np, Color(bubble_col, 0.16), 1.6, true)
		for k in (12 if oc_tesla else (6 if tesla_asc else 4)):
			var a0 = randf() * TAU
			var span = randf_range(0.5, 1.3)
			var p0 = player.pos + Vector2.from_angle(a0) * radius
			var p1 = player.pos + Vector2.from_angle(a0 + span) * radius
			var mid = player.pos + Vector2.from_angle(a0 + span * 0.5) * (radius - randf_range(16.0, 38.0))
			glow_polyline(ci, PackedVector2Array([p0, mid, p1]), Color(1.0, 0.85, 0.5) if oc_tesla else Color(0.85, 0.7, 1.0), 3.4 if oc_tesla else 1.8, 0.9)
		if oc_tesla:
			for k in 10:
				var sa = randf() * TAU
				var s0 = player.pos + Vector2.from_angle(sa) * radius
				var s1 = player.pos + Vector2.from_angle(sa + randf_range(-0.14, 0.14)) * radius * randf_range(1.12, 1.34)
				var smid = s0.lerp(s1, 0.5) + Vector2(randf_range(-14, 14), randf_range(-14, 14))
				ci.draw_polyline(PackedVector2Array([s0, smid, s1]), Color(1.0, 0.72, 0.35, 0.95), 3.4, true)
	# Pyre gun heat glow: nose heats up, white-hot while overheated
	if str(player.get("ship_id", "")) == "pyre" and alive and float(player.get("pyre_heat", 0.0)) > 0.04:
		var pyre_nose = player.pos + Vector2.from_angle(player.angle) * 34.0
		var pyre_hot_glow = bool(player.get("pyre_overheated", false))
		glow_disc(ci, pyre_nose, (30.0 if pyre_hot_glow else 12.0 + 16.0 * float(player.pyre_heat)), Color(1.0, 0.42, 0.16) if pyre_hot_glow else ORANGE, 0.75 if pyre_hot_glow else 0.3 + 0.4 * float(player.pyre_heat))
	# Overdrive heat glow on ship/cannons
	if player.get("overdrive", 0) > 0 and alive and player.heat > 0.04:
		glow_disc(ci, player.pos, 34.0 + 34.0 * player.heat, ORANGE, 0.25 + 0.55 * player.heat)
		var nose2 = player.pos + Vector2.from_angle(player.angle) * 34.0
		glow_disc(ci, nose2, 12.0 + 22.0 * player.heat, Color(1.0, 0.72, 0.3), 0.4 + 0.55 * player.heat)
		if player.heat > 0.75:
			for k in 3:
				var hp0 = player.pos + Vector2(randf_range(-24, 24), randf_range(-24, 24))
				ci.draw_line(hp0, hp0 + Vector2(randf_range(-16, 16), randf_range(-16, 16)), Color(1.0, 0.8, 0.45, 0.9), 2.0, true)
	# Tempest Engine crackle around the ship
	if player.get("tempest", 0) > 0 and alive:
		glow_disc(ci, player.pos, 40.0, PURPLE, 0.28)
		for k in 3:
			var ta = randf() * TAU
			var tp0 = player.pos + Vector2.from_angle(ta) * randf_range(18.0, 30.0)
			var tp1 = player.pos + Vector2.from_angle(ta + randf_range(-0.7, 0.7)) * randf_range(34.0, 52.0)
			var tmid = tp0.lerp(tp1, 0.5) + Vector2(randf_range(-9, 9), randf_range(-9, 9))
			ci.draw_polyline(PackedVector2Array([tp0, tmid, tp1]), Color(0.88, 0.78, 1.0, 0.85), 1.9, true)
	# Triple Ascension aura: rotating halo rings, color by form
	if alive:
		var triple_col = Color(0, 0, 0, 0)
		if upgrades.get("zeus", 0) > 0:
			triple_col = Color(0.85, 0.9, 1.0)
		elif upgrades.get("solar", 0) > 0:
			triple_col = Color(1.0, 0.8, 0.35)
		elif upgrades.get("skyfall", 0) > 0:
			triple_col = Color(1.0, 0.62, 0.25)
		elif upgrades.get("abszero", 0) > 0:
			triple_col = Color(0.68, 0.97, 1.0)
		elif upgrades.get("horizon", 0) > 0:
			triple_col = PURPLE
		elif upgrades.get("glassstar", 0) > 0:
			triple_col = Color(1.0, 0.95, 0.8)
		elif upgrades.get("slipstreamsov", 0) > 0:
			triple_col = Color(0.49, 0.98, 1.0)
		elif upgrades.get("carriongod", 0) > 0:
			triple_col = GREEN
		elif upgrades.get("swarmsovereign", 0) > 0:
			triple_col = Color(0.22, 1.0, 0.6)
		elif upgrades.get("bloodengine", 0) > 0:
			triple_col = Color(1.0, 0.25, 0.3)
		if triple_col.a > 0.0:
			glow_disc(ci, player.pos, 86.0, triple_col, 0.4)
			for ring_i in 2:
				var rr = 52.0 + ring_i * 16.0
				ci.draw_arc(player.pos, rr, time * (2.2 if ring_i == 0 else -1.6), time * (2.2 if ring_i == 0 else -1.6) + PI * 1.45, 40, Color(triple_col, 0.85), 3.2, true)
			for k in 4:
				var ta = time * 3.0 + TAU * float(k) / 4.0
				ci.draw_circle(player.pos + Vector2.from_angle(ta) * 60.0, 3.4, Color(triple_col, 0.95))
	# shield glow ring
	if player.get("shield", 0) > 0 and alive:
		ci.draw_arc(player.pos, 32.0, 0, TAU, 48, Color(CYAN, 0.22), 7.0, true)
		for si in mini(int(player.shield), 6):
			var sa2 = time * 2.6 + TAU * float(si) / 6.0
			ci.draw_circle(player.pos + Vector2.from_angle(sa2) * 38.0, 3.0, Color(0.49, 0.98, 1.0, 0.95))
	if alive and float(player.get("overheal", 0.0)) > 0.0:
		var ofrac = clampf(float(player.overheal) / maxf(overheal_cap(), 1.0), 0.0, 1.0)
		ci.draw_arc(player.pos, 44.0, -PI / 2, -PI / 2 + TAU * ofrac, 40, Color(GREEN, 0.8), 4.0, true)
	if alive and effective_level("crit") > 0 and quality < 2:
		var cpa = time * 3.2
		var cpp = player.pos + Vector2.from_angle(cpa) * 46.0
		ci.draw_colored_polygon(star_pts(cpp, 6.0, 2.4, 4, time * 5.0), Color(1.0, 0.82, 0.4, 0.95))
	if alive and effective_level("scavenger") > 0 and player.hp < player.max_hp and quality == 0:
		for mk in 4:
			var ma = time * 2.2 + TAU * float(mk) / 4.0
			var mr2 = 52.0 - fposmod(time * 26.0 + float(mk) * 13.0, 30.0)
			ci.draw_circle(player.pos + Vector2.from_angle(ma) * mr2, 2.2, Color(GREEN, 0.75))
	# railgun charge: plasma orb grows at the nose, ship glow builds, aim line
	if player.get("railgun", 0) > 0 and player.rail_charge_t > 0.0 and state in ["playing", "boss", "warning"]:
		var rdir = Vector2.from_angle(player.angle)
		var god_ch = upgrades.get("homingsun", 0) > 0 or upgrades.get("solar", 0) > 0
		var sun_ch = sun_tier()
		var unstable_ch = oc("railgun") or upgrades.get("horizon", 0) > 0
		var full_r = rail_orb_radius(rail_level_idx(), god_ch)
		var nose = player.pos + rdir * (36.0 + full_r * 0.35)
		var frac = 1.0 - clampf(player.rail_charge_t / player.rail_charge_max, 0.0, 1.0)
		var rcol = rail_shell_color(unstable_ch, god_ch or sun_ch > 0)
		# ship glow intensifies with charge (unstable flickers); a forming
		# sun floods the whole ship in gold long before it fires
		var ship_glow = (0.2 + frac * 0.55) * (randf_range(0.75, 1.25) if unstable_ch else 1.0)
		if sun_ch > 0:
			ship_glow = 0.35 + frac * (0.85 if sun_ch >= 2 else 0.65)
		glow_disc(ci, player.pos, (52.0 + full_r * frac) * (1.0 + float(sun_ch) * 0.45), rcol, ship_glow)
		# converging ring collapses into the orb as charge completes
		ci.draw_arc(nose, lerpf(full_r + 52.0, full_r * 1.12, frac), 0, TAU, 44,
			Color(rcol, 0.2 + frac * 0.6), 3.0, true)
		if sun_ch > 0:
			ci.draw_arc(nose, lerpf(full_r + 88.0, full_r * 1.45, frac), time * 2.4, time * 2.4 + PI * 1.5, 40,
				Color(1.0, 0.72, 0.25, 0.25 + frac * 0.55), 3.4, true)
		for ring_i in 2:
			var epts = ellipse_pts(nose, full_r * (1.25 + float(ring_i) * 0.28), full_r * (0.45 + float(ring_i) * 0.16),
				player.angle + time * (3.4 if ring_i == 0 else -2.6), 36)
			epts.append(epts[0])
			ci.draw_polyline(epts, Color(rcol, 0.35 + frac * 0.5), 2.4, true)
		ci.draw_arc(nose, full_r * 1.5, -PI / 2, -PI / 2 + TAU * frac, 40, Color(1, 1, 1, 0.85), 3.2, true)
		if quality == 0:
			for sk in 6:
				var sa3 = time * 5.0 + TAU * float(sk) / 6.0
				var sp0 = nose + Vector2.from_angle(sa3) * (full_r + 44.0)
				ci.draw_line(sp0, sp0.lerp(nose, 0.45), Color(rcol, 0.55), 2.0, true)
		var orb_r = full_r * lerpf(0.3, 1.0, pow(frac, 0.65))
		draw_plasma_orb(ci, nose, orb_r, player.angle, rail_level_idx() + 1, unstable_ch, god_ch, sun_ch)
		for seg in 9:
			var d0 = 70.0 + full_r + float(seg) * 62.0
			ci.draw_line(player.pos + rdir * d0, player.pos + rdir * (d0 + 30.0), Color(rcol, 0.06 + frac * 0.2), 2.5, true)
	# Plasma Saw: white-hot core, cyan-magenta plasma, arcs, afterimages
	if effective_level("saw") > 0 and state in ["playing", "boss", "warning"]:
		var sp = saw_params()
		var dash_slash = player.dash_time > 0.0
		ci.draw_arc(player.pos, float(sp.orbit_r), 0, TAU, 64, Color(0.3, 0.95, 1.0, 0.20 if dash_slash else 0.12), 2.5, true)
		ci.draw_arc(player.pos, float(sp.orbit_r), time * 1.7, time * 1.7 + 1.9, 28, Color(0.55, 0.98, 1.0, 0.4), 3.5, true)
		if upgrades.get("razorstorm", 0) > 0 or upgrades.get("grinderfield", 0) > 0:
			ci.draw_arc(player.pos, float(sp.orbit_r) + 9.0, -time * 2.3, -time * 2.3 + 2.4, 30, Color(GOLD, 0.55), 3.0, true)
		for g in saw_trail:
			var ga = clampf(float(g.life) / 0.22, 0.0, 1.0) * 0.30
			ci.draw_colored_polygon(star_pts(g.pos, float(g.r) * 1.05, float(g.r) * 0.66, 9, float(g.rot)), Color(0.3, 0.95, 1.0, ga))
		for i in int(sp.count):
			var bp = saw_blade_pos(i, sp)
			var br = float(sp.blade_r) * (1.18 if dash_slash else 1.0)
			var spin = time * (34.0 if dash_slash else 22.0) + float(i) * 1.7
			glow_disc(ci, bp, br * 1.9, Color(0.25, 0.9, 1.0), 0.5 if dash_slash else 0.34)
			glow_disc(ci, bp, br * 1.45, Color(0.3, 0.85, 1.0), 0.40)
			# energy filaments crackling off the rim (seeded by time slice)
			for k in 3:
				var fa = spin * 0.9 + float(k) * 2.1 + sin(time * 31.0 + float(k * 7 + i * 3)) * 0.5
				var f0 = bp + Vector2.from_angle(fa) * br * 0.95
				var f1 = bp + Vector2.from_angle(fa + 0.35) * br * 1.45
				var fm = (f0 + f1) * 0.5 + Vector2.from_angle(fa + PI / 2.0) * sin(time * 47.0 + float(k)) * 5.0
				ci.draw_polyline(PackedVector2Array([f0, fm, f1]), Color(0.75, 1.0, 1.0, 0.85), 2.0, true)
	# Singularity Mines: dark core, pull ring, fuse flash
	var mine_mp = mine_params() if not sing_mines.is_empty() else {}
	for m in sing_mines:
		var mp = mine_mp
		var fusing = float(m.fuse_t) >= 0.0
		if float(m.arm_t) <= 0.0:
			ci.draw_arc(m.pos, float(mp.pull_r), 0, TAU, 48, Color(0.78, 0.57, 1.0, 0.30 if fusing else 0.12), 2.0, true)
		if quality == 0 and float(m.arm_t) <= 0.0:
			for sk in 6:
				var sa4 = time * 1.4 + TAU * float(sk) / 6.0
				var spts = PackedVector2Array()
				for step in 5:
					var st = float(step) / 4.0
					spts.append(m.pos + Vector2.from_angle(sa4 + st * 0.9) * lerpf(float(mp.pull_r) * 0.85, 18.0, st))
				ci.draw_polyline(spts, Color(0.78, 0.57, 1.0, 0.28 if fusing else 0.15), 1.8, true)
		glow_disc(ci, m.pos, 44.0 if fusing else 30.0, PURPLE, 0.6 if fusing else 0.4)
		if fusing:
			ci.draw_arc(m.pos, 24.0, -PI / 2, -PI / 2 + TAU * clampf(float(m.fuse_t) / 0.55, 0.0, 1.0), 32, Color(1.0, 0.5, 0.3, 0.95), 3.4, true)
		if fusing and int(time * 16.0) % 2 == 0:
			ci.draw_circle(m.pos, 6.0, Color.WHITE)
	# Hullborer bugs draw solid in the normal layer (draw_weapon_bodies):
	# additive washed the dark beetle out to a glow blob (Dec 25).
	draw_blackhole_charge(ci)
	draw_black_holes(ci)
	# Cluster bomblets pending: solid bomblet body, fins, fuse ring
	for pb in pending_blasts:
		var pfrac = clampf(float(pb.t) / 0.45, 0.0, 1.0)
		ci.draw_arc(pb.pos, float(pb.radius) * clampf(pfrac, 0.2, 1.0), 0, TAU, 36, Color(1.0, 0.82, 0.4, 0.85), 2.4, true)
		ci.draw_arc(pb.pos, float(pb.radius) * clampf(pfrac, 0.2, 1.0) * 0.72, time * 4.0, time * 4.0 + PI * 1.4, 28, Color(1.0, 0.6, 0.25, 0.7), 2.0, true)
		glow_disc(ci, pb.pos, 22.0, ORANGE, 0.65)
		ci.draw_colored_polygon(ellipse_pts(pb.pos, 10.0, 7.5, time * 3.0, 20), Color(0.85, 0.5, 0.18))
		ci.draw_colored_polygon(ellipse_pts(pb.pos + Vector2(-2, -2), 6.0, 4.0, time * 3.0, 16), Color(1.0, 0.78, 0.38))
		for fk in 4:
			var fa = time * 3.0 + TAU * float(fk) / 4.0
			ci.draw_colored_polygon(PackedVector2Array([pb.pos + Vector2.from_angle(fa) * 8.0,
				pb.pos + Vector2.from_angle(fa + 0.4) * 15.0,
				pb.pos + Vector2.from_angle(fa - 0.15) * 12.0]), Color(0.55, 0.32, 0.14))
		ci.draw_circle(pb.pos, 3.6, Color.WHITE)
	# Lancer cryo bomb: ice dome holding the freeze beat before shatter.
	# Solid crystal spikes on the rim, frost facets, timer arc closing.
	for cb in cryo_bombs:
		var cfrac = clampf(float(cb.t) / 0.55, 0.0, 1.0)
		var cr = float(cb.radius)
		glow_disc(ci, cb.pos, cr * 0.72, Color(0.45, 0.85, 1.0), 0.35)
		ci.draw_arc(cb.pos, cr, 0, TAU, 64, Color(0.68, 0.97, 1.0, 0.9), 3.4, true)
		ci.draw_arc(cb.pos, cr * 0.82, time * 1.6, time * 1.6 + PI * 1.5, 48, Color(0.85, 0.98, 1.0, 0.65), 2.2, true)
		ci.draw_arc(cb.pos, cr * (0.25 + 0.75 * cfrac), -PI / 2, -PI / 2 + TAU * cfrac, 48, Color.WHITE, 3.0, true)
		var spikes = 18 if quality == 0 else 12
		for sk in spikes:
			var sa5 = TAU * float(sk) / float(spikes) + sin(time * 2.0 + float(sk)) * 0.03
			var sbase = cb.pos + Vector2.from_angle(sa5) * cr * 0.96
			var stip = cb.pos + Vector2.from_angle(sa5) * (cr + 30.0 + 14.0 * sin(float(sk) * 2.7))
			var sside = Vector2.from_angle(sa5).orthogonal() * 9.0
			ci.draw_colored_polygon(PackedVector2Array([sbase + sside, stip, sbase - sside]), Color(0.72, 0.97, 1.0, 0.95))
			ci.draw_line(sbase, stip, Color.WHITE, 1.6, true)
		for fk in 8:
			var fa5 = TAU * float(fk) / 8.0 + time * 0.7
			var fpos = cb.pos + Vector2.from_angle(fa5) * cr * 0.55
			ci.draw_colored_polygon(PackedVector2Array([
				fpos + Vector2.from_angle(fa5) * 22.0,
				fpos + Vector2.from_angle(fa5 + 0.5) * 12.0,
				fpos + Vector2.from_angle(fa5 + PI) * 16.0,
				fpos + Vector2.from_angle(fa5 - 0.5) * 12.0]), Color(0.62, 0.93, 1.0, 0.5))
	# Dec 25: drone glow/trail dots removed (stray blue dot); painted drone only
	# player bullets: long additive comets, heavy-gold variant
	var oc_bullets = oc("rapid") or oc("split") or oc("afterburner") or oc("damage") or oc("explosive") or oc("pierce") or oc("torpedo") or oc("reactor")
	for b in bullets:
		if b.get("delay", 0.0) > 0.0:
			if b.get("lance", false) and quality < 2:
				var ldir2 = b.vel.normalized()
				ci.draw_line(b.pos, b.pos + ldir2 * 760.0, Color(0.6, 0.88, 1.0, 0.13), 3.0, true)
				ci.draw_circle(b.pos, 5.0, Color(0.85, 0.95, 1.0, 0.8))
			continue
		var dir = b.vel.normalized()
		if b.get("lance", false):
			var lpos: Vector2 = b.pos
			var lperp = Vector2(-dir.y, dir.x)
			ci.draw_line(lpos - dir * 330.0, lpos + dir * 30.0, Color(0.45, 0.75, 1.0, 0.16), 17.0, true)
			ci.draw_line(lpos - dir * 270.0, lpos + dir * 34.0, Color(0.6, 0.88, 1.0, 0.4), 8.0, true)
			ci.draw_line(lpos - dir * 210.0, lpos + dir * 38.0, Color(1, 1, 1, 0.9), 3.2, true)
			ci.draw_colored_polygon(PackedVector2Array([
				lpos + dir * 52.0, lpos + lperp * 9.0 - dir * 6.0,
				lpos - dir * 26.0, lpos - lperp * 9.0 - dir * 6.0]), Color(0.85, 0.95, 1.0))
			glow_disc(ci, lpos, 30.0, Color(0.55, 0.85, 1.0), 0.7)
			# crackling energy arcs writhing along the lance shaft
			for arc in 2:
				var apts = PackedVector2Array()
				for ai in 9:
					var at = float(ai) / 8.0
					var alat = sin(time * 34.0 + at * 15.0 + float(arc) * PI) * (7.0 - at * 4.0)
					apts.append(lpos + dir * (44.0 - at * 300.0) + lperp * alat)
				glow_polyline(ci, apts, Color(0.55, 0.9, 1.0), 2.0, 0.8)
			continue
		if b.get("rail", false):
			# charged plasma orb with spiral energy-wisp trail (not a tracer)
			var b_level = int(b.get("rail_level", 1))
			var b_unstable = b.get("unstable", false)
			var b_god = b.get("god", false)
			var b_sun = int(b.get("sun", 0))
			var scol = rail_shell_color(b_unstable, b_god or b_sun > 0)
			var spos: Vector2 = b.pos
			var perp = Vector2(-dir.y, dir.x)
			# trailing wisps: sine-spiral ribbons unwinding behind the orb
			var trail_wisps = [5, 4, 3][quality] if b_level >= 3 else [4, 3, 2][quality]
			if b_unstable:
				trail_wisps += 1
			if b_sun > 0:
				# sun trail: wide fire ribbons behind the star, not wisps
				for layer in 3:
					var tw2 = b.r * [1.15, 0.8, 0.48][layer]
					var tlen3 = b.r * [6.5, 5.2, 3.8][layer] * (1.25 if b_sun >= 2 else 1.0)
					ci.draw_colored_polygon(PackedVector2Array([
						spos + perp * tw2, spos - dir * tlen3, spos - perp * tw2]),
						Color(2.0, 0.85, 0.22, [0.14, 0.22, 0.34][layer]))
				trail_wisps += 2
			for w in trail_wisps:
				var wpts = PackedVector2Array()
				var phase = TAU * float(w) / float(trail_wisps)
				for i in 10:
					var t = float(i) / 9.0
					var lat = sin(phase + t * 7.0 - time * 16.0) * b.r * (0.75 - t * 0.45)
					if b_unstable:
						lat += randf_range(-4.0, 4.0) * t
					wpts.append(spos - dir * (b.r * 0.5 + t * b.r * 5.2) + perp * lat)
				var wcol = Color(1.0, 0.6, 0.16) if b_sun > 0 and w % 2 == 0 else scol
				glow_polyline(ci, wpts, wcol,
					lerpf(4.2, 1.6, float(w) / float(maxi(1, trail_wisps))) * (1.0 + float(b_sun) * 0.4), 0.75)
			draw_plasma_orb(ci, spos, b.r, dir.angle(), b_level, b_unstable, b_god, b_sun)
			continue
		if b.get("flak", false):
			# Space flak (Dec 25): armored proximity airburst shell, sensor
			# ring pinging faster as the fuse runs down, plasma core glow.
			var fpos: Vector2 = b.pos
			var fuse_frac = clampf(float(b.get("fuse", 0.0)) / maxf(float(b.get("fuse_max", 1.0)), 0.01), 0.0, 1.0)
			glow_disc(ci, fpos, 30.0, ORANGE, 0.7)
			ci.draw_line(fpos - dir * 52.0, fpos - dir * 10.0, Color(1.0, 0.62, 0.25, 0.30), 6.0, true)
			ci.draw_line(fpos - dir * 40.0, fpos - dir * 8.0, Color(0.35, 0.95, 0.9, 0.35), 2.4, true)
			# proximity sensor ring: teal pings expanding off the shell
			var ping = fmod(time * (1.6 + (1.0 - fuse_frac) * 3.2) + fpos.x * 0.01, 1.0)
			ci.draw_arc(fpos, 16.0 + ping * 30.0, 0.0, TAU, 40, Color(0.35, 0.95, 0.9, (1.0 - ping) * 0.55), 2.0, true)
			# painted shell body is solid-layer (draw_weapon_bodies):
			# additive washed the dark armored shell invisible.
			# fuse arc + sensor-node blink, accelerating to airburst
			ci.draw_arc(fpos, 21.0, -PI / 2, -PI / 2 + TAU * fuse_frac, 28, Color(1.0, 0.82, 0.4, 0.9), 2.4, true)
			if int(time * (10.0 + (1.0 - fuse_frac) * 26.0)) % 2 == 0:
				ci.draw_circle(fpos + dir * 14.0, 3.6, Color.WHITE)
				ci.draw_circle(fpos - dir * 2.0, 2.8, Color(1.0, 0.82, 0.4))
			continue
		if b.get("cryo", false):
			var cpos: Vector2 = b.pos
			var cperp = dir.orthogonal()
			glow_disc(ci, cpos, 24.0, Color(0.68, 0.97, 1.0), 0.65)
			ci.draw_line(cpos - dir * 42.0, cpos, Color(0.68, 0.97, 1.0, 0.35), 5.0, true)
			if not weapon_sprite(ci, "weapon_subzero", cpos, dir.angle() + PI / 2.0, 72.0):
				ci.draw_circle(cpos, 7.0, Color(0.78, 0.98, 1.0))
			continue
		if b.get("shrapnel", false):
			var spos3: Vector2 = b.pos
			ci.draw_line(spos3 - dir * 30.0, spos3, Color(1.0, 0.62, 0.25, 0.3), 4.2, true)
			ci.draw_line(spos3 - dir * 22.0, spos3, Color(1.0, 0.82, 0.4, 0.8), 2.6, true)
			var shard_perp = dir.orthogonal()
			ci.draw_colored_polygon(PackedVector2Array([spos3 + dir * 9.0, spos3 + shard_perp * 3.2 - dir * 3.0, spos3 - dir * 7.0, spos3 - shard_perp * 3.2 - dir * 3.0]), Color(0.85, 0.92, 0.95))
			ci.draw_line(spos3 + dir * 7.0, spos3 - dir * 5.0, Color(1.0, 0.82, 0.4, 0.95), 2.0, true)
			ci.draw_circle(spos3, 2.2, Color.WHITE)
			continue
		if b.get("slug", false):
			var spos2: Vector2 = b.pos
			ci.draw_line(spos2 - dir * 130.0, spos2, Color(1.0, 0.62, 0.25, 0.18), b.r * 2.2, true)
			ci.draw_line(spos2 - dir * 95.0, spos2, Color(1.0, 0.72, 0.3, 0.42), b.r * 1.3, true)
			ci.draw_line(spos2 - dir * 64.0, spos2, Color(1, 1, 1, 0.8), b.r * 0.55, true)
			glow_disc(ci, spos2, b.r * 3.4, ORANGE, 0.8)
			ci.draw_arc(spos2 + dir * b.r * 1.2, b.r * 1.5, dir.angle() - 1.05, dir.angle() + 1.05, 20, Color(1.0, 0.82, 0.45, 0.85), 3.0, true)
			ci.draw_colored_polygon(ellipse_pts(spos2 + dir * b.r * 0.6, b.r * 2.1, b.r * 0.72, dir.angle(), 24), Color.WHITE)
			ci.draw_colored_polygon(ellipse_pts(spos2 - dir * b.r * 0.4, b.r * 1.4, b.r * 0.5, dir.angle(), 20), Color(1.0, 0.62, 0.25, 0.95))
			continue
		if str(b.get("gun", "")) != "":
			# Painted ship-gun projectile + faction-color trail
			var gpos: Vector2 = b.pos
			var gcol = {"standard07": Color(1.0, 0.62, 0.25), "lancer": Color(0.45, 0.8, 1.0),
				"bastion": Color(1.0, 0.82, 0.4), "wraith": Color(0.72, 0.45, 1.0),
				"carrier": Color(0.3, 0.95, 0.85), "pyre": Color(1.0, 0.5, 0.16),
				"scavenger_ship": Color(1.0, 0.62, 0.25), "glasswing": Color.WHITE}.get(str(b.gun), Color.WHITE)
			if str(b.gun) == "glasswing":
				# Prism Repeater pulse: one short straight white beam
				# segment per shot, clear gap before the next pulse —
				# a repeater like the normal weapons, never a solid beam
				# (Christopher Dec 26, 2026). Same beam that shoots off
				# the struck ship, just in discrete pulses.
				var seg_tail = gpos - dir * 64.0
				var seg_head = gpos + dir * 6.0
				ci.draw_line(seg_tail, seg_head, Color(1, 1, 1, 0.16), 11.0, true)
				ci.draw_line(seg_tail, seg_head, Color(1, 1, 1, 0.55), 5.0, true)
				ci.draw_line(seg_tail, seg_head, Color(1, 1, 1, 1.0), 2.4, true)
				glow_disc(ci, seg_head, 13.0, Color.WHITE, 0.55)
				continue
			if str(b.gun) == "carrier":
				# Unguided missile: exhaust flame glow at the tail only;
				# the smoke trail is particles, no energy comet.
				glow_disc(ci, gpos - dir * 16.0, 10.0, Color(1.0, 0.62, 0.25), 0.75)
				ci.draw_circle(gpos - dir * 17.0, 2.4, Color(1.0, 0.88, 0.55))
				continue
			# Lancer bolts stay discrete; Jackal .45 rounds get only a
			# short, subtle amber tracer behind the physical bullet.
			var jackal_round = str(b.gun) == "scavenger_ship"
			var trail_len = 24.0 if str(b.gun) == "lancer" else (22.0 if jackal_round else 44.0)
			ci.draw_line(gpos - dir * trail_len, gpos - dir * 10.0, Color(gcol, 0.20 if jackal_round else 0.32), b.r * (0.75 if jackal_round else 1.1), true)
			glow_disc(ci, gpos, b.r * (2.2 if str(b.gun) == "lancer" else (1.45 if jackal_round else 3.0)), gcol, 0.32 if jackal_round else 0.55)
			# painted body drawn solid in draw_weapon_bodies
			if not jackal_round:
				ci.draw_circle(gpos + dir * b.r, 2.2, Color.WHITE)
			continue
		if b.get("seeker", false):
			var mpos: Vector2 = b.pos
			var mperp = dir.orthogonal()
			var mlen = 30.0 if oc("seeker") else 23.0
			var mwid = b.r * 0.95
			# exhaust flame (layered) + glow
			var flame_boost = 2.2 if b.get("flyoff", false) else 1.0
			ci.draw_colored_polygon(PackedVector2Array([mpos - dir * mlen * 0.4 + mperp * mwid * 0.7,
				mpos - dir * (mlen + randf_range(12.0, 26.0) * flame_boost), mpos - dir * mlen * 0.4 - mperp * mwid * 0.7]),
				Color(1.0, 0.5, 0.14, 0.75))
			ci.draw_colored_polygon(PackedVector2Array([mpos - dir * mlen * 0.4 + mperp * mwid * 0.4,
				mpos - dir * (mlen + randf_range(4.0, 12.0)), mpos - dir * mlen * 0.4 - mperp * mwid * 0.4]),
				Color(1.0, 0.88, 0.55, 0.95))
			glow_disc(ci, mpos, b.r * 2.7, Color(1.0, 0.59, 0.27), 0.6)
			if not weapon_sprite(ci, "weapon_seeker", mpos, dir.angle() + PI / 2.0, 64.0):
				ci.draw_circle(mpos, 8.0, Color(0.96, 0.9, 0.82))
			# lock glint: blinking seeker eye + faint lock line to target
			if int(time * 9.0 + mpos.x * 0.05) % 2 == 0:
				ci.draw_circle(mpos + dir * mlen * 0.55, 2.6, Color.WHITE)
			var mtgt = b.get("target", null)
			if mtgt == null and not b.get("flyoff", false):
				# searching: rotating amber arc, no lock line
				ci.draw_arc(mpos, 17.0, time * 5.0, time * 5.0 + PI * 0.9, 16, Color(1.0, 0.7, 0.28, 0.55), 2.0, true)
			if quality == 0 and mtgt != null and not mtgt.get("dead", false):
				ci.draw_line(mpos + dir * mlen * 0.62, mtgt.pos, Color(1.0, 0.59, 0.27, 0.10), 1.6, true)
				ci.draw_arc(mtgt.pos, 14.0, time * 4.0, time * 4.0 + PI * 1.3, 20, Color(1.0, 0.59, 0.27, 0.5), 2.0, true)
			continue
		var r: float = b.r * (1.3 if oc_bullets and not b.get("seeker", false) else 1.0)
		var bpos: Vector2 = b.pos
		if oc_bullets or (b.get("seeker", false) and oc("seeker")):
			bpos += Vector2(randf_range(-2.6, 2.6), randf_range(-2.6, 2.6))
		var tempest_b = b.get("cannon", false) and player.get("tempest", 0) > 0
		var col = Color(1.0, 0.59, 0.27) if b.get("seeker", false) else (Color(0.82, 0.68, 1.0) if tempest_b else (Color(1.0, 0.75, 0.31) if r > 5.0 else Color(0.24, 0.88, 1.0)))
		if tempest_b:
			var perp2 = dir.orthogonal()
			for k in 2:
				var a0 = bpos - dir * randf_range(4.0, 20.0)
				var mid2 = a0 + perp2 * randf_range(-13.0, 13.0) - dir * 9.0
				var a1 = a0 - dir * randf_range(14.0, 30.0) + perp2 * randf_range(-8.0, 8.0)
				ci.draw_polyline(PackedVector2Array([a0, mid2, a1]), Color(0.88, 0.78, 1.0, 0.9), 1.8, true)
		if oc_bullets and not b.get("seeker", false):
			glow_disc(ci, bpos, r * randf_range(3.2, 4.6), ORANGE, 0.5)
		if b.get("seeker", false) and oc("seeker"):
			var flame_len = randf_range(34.0, 58.0)
			ci.draw_colored_polygon(ellipse_pts(bpos - dir * flame_len * 0.5, flame_len * 0.55, r * 0.85, dir.angle(), 18), Color(1.0, 0.45, 0.14, 0.75))
			glow_disc(ci, bpos, r * 3.4, ORANGE, 0.7)
		for k in 4:
			var f = float(k) / 3.0
			var c = bpos - dir * r * (6.0 - f * 4.5)
			ci.draw_colored_polygon(ellipse_pts(c, r * (5.0 - f * 2.6), r * 0.8, dir.angle(), 20),
				Color(col, 0.10 + f * 0.30))
		glow_disc(ci, bpos, r * 2.6, col, 0.55)
		ci.draw_colored_polygon(ellipse_pts(bpos + dir * r * 0.6, r * 1.9, r * 0.5, dir.angle(), 20), Color.WHITE)
		ci.draw_line(bpos - dir * r * 7.5, bpos + dir * r * 2.6, Color(1, 1, 1, 0.75), 1.6, true)
		if b.ricochet > 0 and quality < 2:
			for hk in 4:
				var ht = float(hk) / 3.0
				var hp2 = bpos - dir * r * (1.0 + ht * 5.0) + dir.orthogonal() * sin(time * 26.0 + ht * 9.0) * r * 0.9
				ci.draw_circle(hp2, 1.9, Color(1.0, 0.82, 0.4, 0.9))
		if upgrades.get("glasscannon", 0) > 0 or upgrades.get("glassstar", 0) > 0:
			ci.draw_colored_polygon(star_pts(bpos, r * 2.3, r * 0.8, 4, time * 9.0), Color(1.0, 0.95, 0.8, 0.55))
	# enemy bullet halos
	for b in ebullets:
		glow_disc(ci, b.pos, b.r * (1.5 if b.get("boulder", false) else 2.4),
			Color(1.0, 0.55, 0.25) if b.get("junk", false) or b.get("boulder", false) else PINK,
			0.22 if b.get("boulder", false) else 0.4)
		if not b.get("wreck", false) and not b.get("junk", false) and not b.get("junk_shard", false) and not b.get("boulder", false):
			var edir = b.vel.normalized()
			ci.draw_line(b.pos - edir * b.r * 3.2, b.pos, Color(1.0, 0.3, 0.55, 0.35), b.r * 0.9, true)
			ci.draw_arc(b.pos, b.r * 1.45, time * 7.0 + b.pos.x * 0.02, time * 7.0 + b.pos.x * 0.02 + PI * 1.2, 18, Color(1.0, 0.55, 0.75, 0.55), 1.8, true)
	# chain/tesla arcs: re-jittered live, branches, impact glow
	for a in arcs:
		var alpha = clampf(a.life / a.max, 0.0, 1.0)
		var pts = PackedVector2Array()
		var perp = (a.to - a.from).normalized().orthogonal()
		for i in 12:
			var t = float(i) / 11.0
			var p = a.from.lerp(a.to, t)
			if i > 0 and i < 11:
				p += perp * randf_range(-13.0, 13.0) * (a.width / 3.5) + Vector2(randf_range(-5, 5), randf_range(-5, 5))
			pts.append(p)
		glow_polyline(ci, pts, a.color, a.width, alpha)
		ci.draw_polyline(pts, Color(1, 1, 1, 0.85 * alpha), maxf(1.2, a.width * 0.34), true)
		glow_disc(ci, a.from, 30.0 if a.width > 4.5 else 20.0, a.color, 0.5 * alpha)
		for bt in ([0.18, 0.34, 0.5, 0.66, 0.82] if a.width > 4.5 else [0.3, 0.5, 0.7]):
			var base = a.from.lerp(a.to, bt)
			var endp = base + Vector2(randf_range(-55, 55), randf_range(-55, 55))
			var midp = base.lerp(endp, 0.5) + Vector2(randf_range(-10, 10), randf_range(-10, 10))
			ci.draw_polyline(PackedVector2Array([base, midp, endp]), Color(1.0, 0.85, 0.3, 0.8 * alpha) if a.color.b > 0.9 and a.color.r < 0.5 else Color(a.color, 0.8 * alpha), 2.0, true)
			if quality == 0:
				var sub_end = midp + Vector2(randf_range(-34, 34), randf_range(-34, 34))
				ci.draw_polyline(PackedVector2Array([midp, midp.lerp(sub_end, 0.5) + Vector2(randf_range(-7, 7), randf_range(-7, 7)), sub_end]), Color(a.color, 0.55 * alpha), 1.4, true)
		glow_disc(ci, a.to, 52.0 if a.width > 4.5 else 34.0, a.color, 0.6 * alpha)
	# rings: shockwaves with irregular leading edge, dust segments, ticks
	for r in rings:
		var alpha = clampf(r.life / r.max, 0.0, 1.0)
		ci.draw_arc(r.pos, r.r, 0, TAU, 56, Color(r.color, alpha * 0.3), 9.0, true)
		ci.draw_arc(r.pos, r.r, 0, TAU, 56, Color(r.color, alpha), 3.6, true)
		ci.draw_arc(r.pos, maxf(1.0, r.r - 4.5), 0, TAU, 56, Color(1, 1, 1, alpha * 0.9), 1.5, true)
		if quality < 2:
			for seg in 10:
				var sa = TAU * float(seg) / 10.0 + r.pos.x * 0.01
				var sr = r.r * (0.9 + 0.16 * sin(sa * 3.0 + r.pos.y * 0.02))
				ci.draw_arc(r.pos, sr, sa, sa + 0.34, 10, Color(r.color, alpha * 0.55), 5.5, true)
		if r.r > 90.0 and quality < 2:
			for tk in 12:
				var ta3 = TAU * float(tk) / 12.0 + time * 0.7
				ci.draw_line(r.pos + Vector2.from_angle(ta3) * (r.r - 9.0), r.pos + Vector2.from_angle(ta3) * (r.r + 5.0), Color(r.color, alpha * 0.8), 2.2, true)
	# flashes: layered irregular fireballs — outer flame tongues, shaded
	# blob body, white-hot core (explosions are finished art, not discs)
	for f in flashes:
		var alpha = clampf(f.life / f.max, 0.0, 1.0)
		var grow = 1.0 + (1.0 - alpha) * 0.55
		var fr = f.r * grow
		var seed_a = f.pos.x * 0.013 + f.pos.y * 0.017
		glow_disc(ci, f.pos, fr * 1.5, f.color, 0.5 * alpha)
		var btex = fx_tex.get("blast", null)
		if btex != null:
			# baked fireball texture, slowly rotating, tinted per explosion
			ci.draw_set_transform(f.pos, seed_a + time * 1.4, Vector2.ONE)
			ci.draw_texture_rect(btex, Rect2(Vector2(-fr, -fr), Vector2(fr * 2.0, fr * 2.0)),
				false, Color(f.color.r, f.color.g, f.color.b, alpha * 0.95))
			ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		else:
			ci.draw_circle(f.pos, fr * 0.7, Color(f.color, alpha * 0.9))
		ci.draw_circle(f.pos, fr * 0.24, Color(1, 1, 1, alpha))
	# drone beams: layered core, crackle segments, endpoint starbursts
	for bm in beams:
		var alpha = clampf(bm.life / bm.max, 0.0, 1.0)
		if bm.get("prism", false):
			# Glasswing Prism: perfectly straight white beam segment,
			# no crackle, no jitter, no lightning branches
			# (Christopher Dec 26, 2026).
			var pw = 0.55 if int(bm.get("prism_tier", 1)) >= 2 else 1.0
			ci.draw_line(bm.from, bm.to, Color(1, 1, 1, alpha * 0.16), 11.0 * pw, true)
			ci.draw_line(bm.from, bm.to, Color(1, 1, 1, alpha * 0.55), 5.0 * pw, true)
			ci.draw_line(bm.from, bm.to, Color(1, 1, 1, alpha), 2.4 * pw, true)
			glow_disc(ci, bm.from, 16.0 * pw, Color.WHITE, 0.55 * alpha)
			glow_disc(ci, bm.to, 16.0 * pw, Color.WHITE, 0.55 * alpha)
			continue
		var bcol = ORANGE if oc("drone") else bm.color
		ci.draw_line(bm.from, bm.to, Color(bcol, alpha * 0.28), 18.0 if oc("drone") else 12.0, true)
		ci.draw_line(bm.from, bm.to, Color(bcol, alpha * 0.85), 8.0 if oc("drone") else 5.5, true)
		ci.draw_line(bm.from, bm.to, Color(1, 1, 1, alpha), 2.6, true)
		if quality < 2:
			var bperp = (bm.to - bm.from).normalized().orthogonal()
			var bpts = PackedVector2Array()
			for bi in 7:
				var bt = float(bi) / 6.0
				bpts.append(bm.from.lerp(bm.to, bt) + bperp * sin(bt * 12.0 + time * 30.0) * 4.5 * sin(bt * PI))
			ci.draw_polyline(bpts, Color(bcol.lightened(0.5), alpha * 0.8), 1.8, true)
		glow_disc(ci, bm.to, 20.0, bcol, 0.75 * alpha)
		for sk in 4:
			var sa = time * 5.0 + TAU * float(sk) / 4.0
			ci.draw_line(bm.to, bm.to + Vector2.from_angle(sa) * 13.0, Color(1, 1, 1, alpha * 0.8), 1.8, true)
	# crit starbursts
	for sb in starbursts:
		var alpha = clampf(sb.life / sb.max, 0.0, 1.0)
		for i in 8:
			var a = time * 4.0 + TAU * float(i) / 8.0
			ci.draw_line(sb.pos + Vector2.from_angle(a) * sb.r * 0.35,
				sb.pos + Vector2.from_angle(a) * sb.r, Color(sb.color, alpha), 2.6, true)
		glow_disc(ci, sb.pos, sb.r * (1.25 if oc("crit") or oc("targeting") else 0.7), sb.color, 0.5 * alpha)
	# hot particles: textured GPU quads (spark streak / ember glow /
	# flame teardrop), smoke handled in main pass
	for p in particles:
		var pkind = p.get("kind", "spark") # Dec 26 optimization: one get per particle (was 2)
		if pkind == "smoke":
			continue
		var alpha = clampf(p.life / p.max, 0.0, 1.0)
		if pkind == "crystal":
			# painted crystal + glow + tapered sparkle trail
			var cdir = p.vel.normalized() if p.vel.length_squared() > 1.0 else Vector2.UP
			for ti in 2:
				glow_disc(ci, p.pos - cdir * float(ti + 1) * p.r * 0.9,
					p.r * (1.2 - float(ti) * 0.35), GOLD, alpha * (0.22 - float(ti) * 0.07))
			glow_disc(ci, p.pos, p.r * 1.4, GOLD, alpha * 0.45)
			if sprites.has("pickup_shard"):
				var tex = sprites["pickup_shard"]
				var ts = tex.get_size()
				var k = p.r * 2.0 / ts.y
				ci.draw_set_transform(p.pos, float(p.get("rot", 0.0)), Vector2(k, k))
				ci.draw_texture(tex, -ts * 0.5, Color(1, 1, 1, alpha))
				ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			else:
				ci.draw_colored_polygon(star_pts(p.pos, p.r, p.r * 0.42, 4, float(p.get("rot", 0.0))), Color(1.0, 0.82, 0.4, alpha))
			var tw = 0.5 + 0.5 * sin(time * 11.0 + p.pos.x * 0.2)
			ci.draw_line(p.pos + Vector2(-p.r, 0), p.pos + Vector2(p.r, 0), Color(1, 1, 1, alpha * tw * 0.8), 1.2, true)
			continue
		if pkind == "ember":
			alpha *= 0.55 + 0.45 * sin(time * 13.0 + p.pos.x * 0.11 + p.pos.y * 0.07)
			glow_disc(ci, p.pos, p.r * 2.4, p.color, alpha * 0.9)
			continue
		if pkind == "fire":
			var ftex = fx_tex.get("flame", null)
			if ftex != null:
				var fh = p.r * (2.6 + alpha * 1.6)
				ci.draw_texture_rect(ftex,
					Rect2(p.pos + Vector2(-p.r * 1.15, -fh), Vector2(p.r * 2.3, fh + p.r)),
					false, Color(p.color.r, p.color.g, p.color.b, alpha * 0.95))
			else:
				ci.draw_circle(p.pos, p.r, Color(p.color, alpha))
			continue
		var sptex = fx_tex.get("spark", null)
		if sptex != null:
			var sang = p.vel.angle() if p.vel.length_squared() > 1.0 else 0.0
			ci.draw_set_transform(p.pos, sang, Vector2.ONE)
			ci.draw_texture_rect(sptex,
				Rect2(Vector2(-p.r * 1.8, -p.r * 1.1), Vector2(p.r * 3.6, p.r * 2.2)),
				false, Color(p.color.r, p.color.g, p.color.b, alpha))
			ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		else:
			ci.draw_circle(p.pos, p.r, Color(p.color, alpha))


func draw_junk_chunk(pos: Vector2, r: float, kind: String, rot: float) -> void:
	# Painted space junk (Dec 26 flat audit; was procedural solid_poly):
	# wreck plate / engine block / cargo container / splinter shard.
	var spr = {"container": "boss_junk_container", "engine": "boss_junk_engine",
		"shard": "boss_junk_shard"}.get(kind, "boss_junk_plate")
	var size = r * (5.2 if kind == "shard" else (3.15 if kind == "container" else 3.45))
	# shard art tip points down-right (~0.9 rad); other art faces right
	var ang = rot - (0.9 if kind == "shard" else 0.0) - PI / 2.0
	if draw_sprite(spr, pos, ang, size, Color.WHITE, shake_offset - cam):
		return
	# Missing-asset fallback only: shaded chunk, never in shipped build.
	var dir = Vector2.from_angle(rot)
	var perp = dir.orthogonal()
	var pts = PackedVector2Array()
	for lp in [Vector2(-1.3, -0.55), Vector2(-0.4, -0.95), Vector2(0.9, -0.8),
			Vector2(1.35, 0.1), Vector2(0.6, 0.85), Vector2(-0.8, 0.75)]:
		pts.append(pos + (dir * lp.x + perp * lp.y) * r)
	solid_poly(pts, Color(0.58, 0.42, 0.3), Color(0.4, 0.96, 0.88), int(pos.x) % 13)


func draw_ebullet(b: Dictionary) -> void:
	if b.get("plate", false):
		# Daidara's hurled shoulder plate: the painted part itself.
		if not draw_sprite("daidara_plate", b.pos, float(b.get("rot", 0.0)), float(b.r) * 3.4, Color(1.05, 0.95, 0.85), shake_offset - cam):
			draw_asteroid(b.pos, float(b.r), 1)
		return
	if b.get("boulder", false):
		# hurled painted boulder: painted shadow, dust trail, earth rim
		draw_sprite_scaled("asteroid1", b.pos + Vector2(10, 16), float(b.get("rot", 0.0)),
			float(b.r) * 2.0, Color(0.05, 0.04, 0.05, 0.42), shake_offset - cam, 1.0, 0.55)
		var bscale = 2.15 + float(int(b.get("seed", 0)) % 3) * 0.18
		if not draw_sprite("asteroid1", b.pos, float(b.get("rot", 0.0)),
				float(b.r) * bscale, Color(1.1, 0.98, 0.86), shake_offset - cam):
			draw_asteroid(b.pos, float(b.r), int(b.get("seed", 0)))
		return
	if b.get("junk", false) or b.get("junk_shard", false):
		if b.get("slam", false):
			# painted container shadow on the locked impact point + ring
			var tgt: Vector2 = b.get("target", b.pos)
			draw_sprite_scaled("boss_junk_container", tgt, float(b.get("rot", 0.0)) - PI / 2.0,
				188.0, Color(0.05, 0.04, 0.05, 0.20), shake_offset - cam, 1.0, 0.62)
			draw_arc(tgt, 118.0, 0, TAU, 44, Color(1.0, 0.4, 0.22, 0.9), 3.6, true)
			draw_line(b.pos, tgt, Color(1.0, 0.55, 0.3, 0.4), 2.4, true)
		draw_junk_chunk(b.pos, float(b.r), str(b.get("kind", "plate")), float(b.get("rot", 0.0)))
		return
	if b.get("wreck", false):
		# painted debris cluster (was faceted procedural polygon)
		if not draw_sprite("boss_debris", b.pos, time * 2.6 + b.pos.x * 0.01,
				float(b.r) * 3.6, Color.WHITE, shake_offset - cam):
			draw_junk_chunk(b.pos, float(b.r), "plate", time * 2.6)
		return
	# Painted spiked plasma orb (Dec 26 flat audit; was triangles+discs).
	# Boss fan/radial/spiral and enemy shots share this body.
	var pulse = 1.0 + sin(time * 20.0 + b.pos.x) * 0.14
	if draw_sprite("boss_plasma", b.pos, time * 3.0 + b.pos.x * 0.02,
			float(b.r) * 5.4 * pulse, Color.WHITE, shake_offset - cam):
		return
	draw_circle(b.pos, float(b.r), PINK)
	draw_circle(b.pos, float(b.r) * 0.34, Color.WHITE)


func draw_shield_hex() -> void:
	# Shield-charge hex: faceted energy plates, inner hex, node bolts,
	# crackle arcs — a built shield, not an outline hexagon.
	var oc_shield = false # Aegis accessory removed Dec 24; shield charges are ship-special only
	var scol = Color(1.0, 0.66, 0.28) if oc_shield else Color(0.35, 0.9, 1.0)
	var base_r = 40.0 if oc_shield else 30.0
	var rot = time * (3.2 if oc_shield else 1.5)
	var pts = PackedVector2Array()
	for i in 6:
		var rr = base_r + (randf_range(-5.0, 7.0) if oc_shield else sin(time * 4.0 + float(i)) * 1.6)
		pts.append(player.pos + Vector2.from_angle(rot + TAU * float(i) / 6.0) * rr)
	draw_colored_polygon(pts, Color(scol, 0.16))
	for i in 6:
		var facet = PackedVector2Array([player.pos, pts[i], pts[(i + 1) % 6]])
		draw_colored_polygon(facet, Color(scol, 0.2 if i % 2 == 0 else 0.07))
		draw_line(player.pos, pts[i], Color(scol, 0.5), 1.6, true)
	outline_pts(self, pts, Color(scol.lightened(0.35), 0.98), 3.4 if oc_shield else 2.6)
	var inner = sc_scaled(pts, 0.66, Vector2.ZERO)
	draw_colored_polygon(inner, Color(scol, 0.13))
	outline_pts(self, inner, Color(1, 1, 1, 0.55), 1.6)
	draw_arc(player.pos, base_r * 0.8, rot - 2.4, rot - 1.1, 20, Color(1, 1, 1, 0.7), 2.0, true)
	for i in 6:
		draw_circle(pts[i], 3.4, Color(0.08, 0.12, 0.16))
		draw_circle(pts[i], 2.5, Color(scol.lightened(0.45), 0.98))
		draw_circle(pts[i] + Vector2(-0.8, -0.8), 1.0, Color.WHITE)
	if quality < 2:
		for k in 3:
			var ka = randf() * TAU
			var kp0 = player.pos + Vector2.from_angle(ka) * base_r * 0.55
			var kp1 = player.pos + Vector2.from_angle(ka + randf_range(0.5, 1.1)) * base_r * 0.92
			var kmid = kp0.lerp(kp1, 0.5) + Vector2(randf_range(-7, 7), randf_range(-7, 7))
			draw_polyline(PackedVector2Array([kp0, kmid, kp1]), Color(1, 1, 1, 0.75), 1.6, true)


func draw_drone(pos: Vector2) -> void:
	if sprites.has("drone"):
		var oc_d = oc("drone")
		var dpos = pos
		if oc_d:
			dpos += Vector2(randf_range(-2.5, 2.5), randf_range(-2.5, 2.5))
			for k in 3:
				var sp = dpos + Vector2(randf_range(-18, 18), randf_range(-14, 14))
				draw_line(sp, sp + Vector2(randf_range(-13, 13), randf_range(-13, 13)), Color(0.55, 1.0, 0.65, 0.9), 2.0, true)
		draw_sprite("drone", dpos, player.angle, 46.0 if oc_d else 36.0,
			Color(1.15, 0.95, 0.8) if oc_d else Color.WHITE, shake_offset - cam)
		return
	draw_drone_procedural(pos)


func draw_drone_procedural(pos: Vector2) -> void:
	var ang = player.angle
	var oc_drone = oc("drone")
	var sc = 0.82 if oc_drone else 0.62
	var fl = (22.0 + randf() * 26.0) if oc_drone else (10.0 + randf() * 8.0)
	if oc_drone:
		pos += Vector2(randf_range(-2.5, 2.5), randf_range(-2.5, 2.5))
		for k in 3:
			var sp = pos + Vector2(randf_range(-18, 18), randf_range(-14, 14))
			draw_line(sp, sp + Vector2(randf_range(-13, 13), randf_range(-13, 13)), Color(0.55, 1.0, 0.65, 0.9), 2.0, true)
	var flame = [Vector2(-12, -4), Vector2(-14 - fl, 0), Vector2(-12, 4)]
	var fw = hp_pts(flame, pos, ang, sc, sc)
	draw_polygon(fw, PackedColorArray([Color(ORANGE, 0.95), Color(ORANGE, 0.0), Color(ORANGE, 0.95)]) if oc_drone else PackedColorArray([Color(GREEN, 0.9), Color(GREEN, 0.0), Color(GREEN, 0.9)]))
	for side in [-1.0, 1.0]:
		hp_poly([Vector2(2, side * 4), Vector2(-16, side * 19), Vector2(-10, side * 4)],
			pos, ang, sc, sc, Color(0.12, 0.62, 0.39), 2.4)
	hp_grad([Vector2(24, 0), Vector2(7, -7), Vector2(-13, -6), Vector2(-9, 0), Vector2(-13, 6), Vector2(7, 7)],
		pos, ang, sc, sc, Color(0.92, 1.0, 0.95), Color(0.55, 0.75, 0.65), -7.0, 7.0, 2.4)
	hp_poly([Vector2(24, 0), Vector2(13, -3.2), Vector2(13, 3.2)], pos, ang, sc, sc, GREEN, 1.6)
	var eye = hp_pt(Vector2(4, 0), pos, ang, sc, sc)
	draw_circle(eye, 3.6 * sc + 0.8, INK)
	draw_circle(eye, 2.0 * sc + 0.5, GREEN)
	draw_circle(eye + Vector2(-0.8, -0.8), 0.9, Color.WHITE)


func draw_pickup(p: Dictionary) -> void:
	# Painted pickups (Dec 24 art SOP); procedural below is fallback.
	var pk = "pickup_medkit" if float(p.get("repair", 0.0)) > 0.0 else ("pickup_reactor" if p.reactor else "pickup_shard")
	if sprites.has(pk):
		var bobp = Vector2(0, sin(time * 3.6 + p.pos.x * 0.05) * 3.0)
		var cp = p.pos + bobp
		var pulsep = 1.0 + sin(time * 6.0 + p.pos.x * 0.1) * 0.07
		draw_circle(cp + Vector2(3, 6), 16.0 * pulsep, Color(0, 0, 0, 0.35))
		if p.reactor:
			glow_disc(self, cp, 30.0 * pulsep, PURPLE, 0.7)
		elif float(p.get("repair", 0.0)) <= 0.0:
			glow_disc(self, cp, 13.0 * pulsep, GOLD, 0.4)
		var plen = (44.0 if p.reactor else (40.0 if float(p.get("repair", 0.0)) > 0.0 else 27.0)) * pulsep
		# Dec 24 tune: single crystal per pickup (was main + 2 orbiting
		# satellites = triple clusters carpeting dense fights)
		draw_sprite(pk, cp, -PI / 2.0 + sin(time * 2.2 + p.pos.x) * 0.12, plen, Color.WHITE, shake_offset - cam)
		if pk == "pickup_shard":
			var glint = 0.5 + 0.5 * sin(time * 7.0 + p.pos.x * 0.13)
			var gl = 7.0 + glint * 8.0
			draw_line(cp + Vector2(-gl, -8), cp + Vector2(gl, -8), Color(1, 1, 1, 0.25 + glint * 0.6), 1.4, true)
			draw_line(cp + Vector2(0, -8 - gl * 0.7), cp + Vector2(0, -8 + gl * 0.7), Color(1, 1, 1, 0.25 + glint * 0.6), 1.4, true)
		if float(p.get("repair", 0.0)) > 0.0:
			text_ink("+" + str(int(p.repair)), cp + Vector2(-30, 36), 11, GREEN, 4, HORIZONTAL_ALIGNMENT_CENTER, 60.0)
		elif p.reactor:
			text_ink("FUSION REACTOR", cp + Vector2(-60, 44), 11, Color(0.91, 0.84, 1.0), 4, HORIZONTAL_ALIGNMENT_CENTER, 120.0)
		return
	if float(p.get("repair", 0.0)) > 0.0:
		# solid medkit case: shaded body, lid seam, handle, latches, cross
		var pulse = 1.0 + sin(time * 6.0) * 0.08
		var bob = Vector2(0, sin(time * 3.4 + p.pos.x * 0.05) * 3.0)
		var c = p.pos + bob
		draw_circle(c + Vector2(3, 5), 15.0 * pulse, Color(0, 0, 0, 0.35))
		solid_poly(sc_rect(c, Vector2(16, 13) * pulse, 0.0), Color(0.16, 0.42, 0.26),
			Color(0.55, 1.0, 0.72), 7)
		draw_rect(Rect2(c + Vector2(-16, -3) * pulse, Vector2(32, 3) * pulse), Color(0.05, 0.14, 0.09))
		draw_arc(c + Vector2(0, -13) * pulse, 8.0 * pulse, PI, TAU, 18, Color(0.75, 0.9, 0.8), 3.2, true)
		for lx in [-11.0, 11.0]:
			draw_colored_polygon(sc_rect(c + Vector2(lx, -3) * pulse, Vector2(3, 4.5) * pulse, 0.0),
				Color(0.82, 0.86, 0.88))
		draw_rect(Rect2(c + Vector2(-3.2, -10) * pulse, Vector2(6.4, 20) * pulse), Color(0.92, 1.0, 0.94))
		draw_rect(Rect2(c + Vector2(-10, -3.2) * pulse, Vector2(20, 6.4) * pulse), Color(0.92, 1.0, 0.94))
		draw_rect(Rect2(c + Vector2(-3.2, -10) * pulse, Vector2(6.4, 20) * pulse), GREEN, false, 1.6)
		draw_rect(Rect2(c + Vector2(-10, -3.2) * pulse, Vector2(20, 6.4) * pulse), GREEN, false, 1.6)
		text_ink("+" + str(int(p.repair)), c + Vector2(-30, 34), 11, GREEN, 4, HORIZONTAL_ALIGNMENT_CENTER, 60.0)
	elif p.reactor:
		# fusion core canister: armored housing, glass chamber, live core,
		# containment rings, warning stripes — the prize, built
		var pulse = 1.0 + sin(time * 7.0) * 0.1
		var bob2 = Vector2(0, sin(time * 3.0 + p.pos.x * 0.04) * 3.5)
		var c2 = p.pos + bob2
		draw_circle(c2 + Vector2(3, 6), 17.0 * pulse, Color(0, 0, 0, 0.38))
		solid_poly(sc_poly(c2, [Vector2(-13, -18), Vector2(13, -18), Vector2(16, -8),
			Vector2(16, 14), Vector2(9, 20), Vector2(-9, 20), Vector2(-16, 14), Vector2(-16, -8)], 0.0),
			Color(0.34, 0.26, 0.48), Color(0.85, 0.7, 1.0), 11)
		for hy in [-16.0, 15.0]:
			for hi in 4:
				var hx = -13.0 + float(hi) * 8.0
				draw_line(c2 + Vector2(hx, hy + 4) * pulse, c2 + Vector2(hx + 5, hy) * pulse,
					Color(0.95, 0.76, 0.2), 3.0, true)
		draw_colored_polygon(ellipse_pts(c2, 10.5 * pulse, 13.5 * pulse, 0, 26), Color(0.1, 0.05, 0.2))
		glow_disc(self, c2, 26.0 * pulse, PURPLE, 0.75)
		draw_circle(c2, 8.5 * pulse, Color(0.62, 0.42, 1.0))
		draw_circle(c2 + Vector2(-2, -3) * pulse, 5.5 * pulse, Color(0.85, 0.72, 1.0))
		draw_circle(c2, 3.4 * pulse, Color.WHITE)
		outline_pts(self, ellipse_pts(c2, 10.5 * pulse, 13.5 * pulse, 0, 26), Color(0.85, 0.72, 1.0), 2.2)
		draw_line(c2 + Vector2(-6, -11) * pulse, c2 + Vector2(-3, 9) * pulse, Color(1, 1, 1, 0.55), 2.4, true)
		for ring_i in 2:
			var rr = (20.0 + float(ring_i) * 5.0) * pulse
			var ra0 = time * (2.6 if ring_i == 0 else -1.9)
			draw_arc(c2, rr, ra0, ra0 + PI * 1.35, 30, Color(PURPLE, 0.9), 2.6, true)
			draw_circle(c2 + Vector2.from_angle(ra0) * rr, 3.0, Color(0.91, 0.84, 1.0))
		text_ink("FUSION REACTOR", c2 + Vector2(-60, 42), 11, Color(0.91, 0.84, 1.0), 4,
			HORIZONTAL_ALIGNMENT_CENTER, 120.0)
	else:
		# salvage shard: faceted crystal-metal chunk with inner facets
		var rot = sin(time * 5.0 + p.pos.x) * 0.5
		var bob3 = Vector2(0, sin(time * 4.2 + p.pos.x * 0.06) * 2.5)
		var c3 = p.pos + bob3
		var pts = PackedVector2Array()
		for local in [Vector2(0, -11), Vector2(7, -3), Vector2(5, 8), Vector2(0, 12), Vector2(-6, 6), Vector2(-7, -4)]:
			pts.append(c3 + local.rotated(rot))
		solid_poly(pts, Color(0.92, 0.68, 0.22), Color(1.0, 0.94, 0.7), int(p.pos.x) % 17)
		draw_colored_polygon(PackedVector2Array([c3 + Vector2(0, -11).rotated(rot),
			c3 + Vector2(0, 12).rotated(rot), c3 + Vector2(-7, -4).rotated(rot)]),
			Color(1.0, 0.86, 0.45))
		draw_line(c3 + Vector2(0, -11).rotated(rot), c3 + Vector2(0, 12).rotated(rot),
			Color(1, 1, 1, 0.9), 1.8, true)
		var glint = 0.5 + 0.5 * sin(time * 6.0 + p.pos.x * 0.1)
		var gl = 6.0 + glint * 9.0
		draw_line(c3 + Vector2(-gl, 0), c3 + Vector2(gl, 0), Color(1, 1, 1, 0.25 + glint * 0.65), 1.4, true)
		draw_line(c3 + Vector2(0, -gl), c3 + Vector2(0, gl), Color(1, 1, 1, 0.25 + glint * 0.65), 1.4, true)
		draw_arc(c3, 15.0, time * 2.8 + p.pos.x * 0.01, time * 2.8 + p.pos.x * 0.01 + PI * 1.25, 20, Color(GOLD, 0.6), 1.8, true)


func draw_low_hull_vignette() -> void:
	# Pulsing red edge vignette under 25% hull, heartbeat-synced-ish.
	var frac = clampf(player.hp / player.max_hp, 0.0, 0.25)
	var urgency = 1.0 - frac / 0.25
	var pulse = 0.5 + 0.5 * sin(time * lerpf(5.5, 9.0, urgency))
	draw_rect(Rect2(0, 0, W, H), Color(0.1, 0.02, 0.05, 0.10 + 0.10 * pulse + 0.08 * urgency))
	for k in 5:
		var f = float(k) / 4.0
		var pts = ellipse_pts(Vector2(W / 2, H / 2), lerpf(W * 0.36, W * 0.63, f), lerpf(H * 0.34, H * 0.74, f), 0, 48)
		pts.append(pts[0])
		draw_polyline(pts, Color(0.9, 0.05, 0.12, (0.05 + 0.16 * pulse) * f * (0.6 + 0.6 * urgency)), 40.0, true)


func draw_damage_direction() -> void:
	# Red arc on the screen edge toward the attacker, fading over 0.6s.
	var a = clampf(dmg_dir_t / 0.6, 0.0, 1.0) * dmg_dir_strength
	var center = Vector2(W / 2, H / 2)
	var dirv = Vector2.from_angle(dmg_dir_angle)
	# place arc center on the screen-edge ellipse in the attack direction
	var edge = center + Vector2(dirv.x * W * 0.47, dirv.y * H * 0.47)
	var arc_r = 120.0
	var mid = (center - edge).angle()
	for k in 3:
		var rr = arc_r + float(k) * 26.0
		draw_arc(edge, rr, mid - 0.62, mid + 0.62, 36,
			Color(1.0, 0.12, 0.2, a * (0.75 - float(k) * 0.22)), 13.0 - float(k) * 3.0, true)
	# chevron pointing outward toward the threat
	var tip = edge + dirv * 6.0
	var side = Vector2(-dirv.y, dirv.x)
	draw_colored_polygon(PackedVector2Array([tip + dirv * 20.0,
		tip - dirv * 10.0 + side * 15.0, tip - dirv * 10.0 - side * 15.0]),
		Color(1.0, 0.2, 0.28, a * 0.9))


func draw_hurt_flash() -> void:
	# radial hurt vignette + chromatic red/cyan edge offset (beyond HTML)
	var a = clampf(hurt_flash, 0.0, 1.0)
	for k in 6:
		var f = float(k) / 5.0
		var pts = ellipse_pts(Vector2(W / 2, H / 2), lerpf(W * 0.34, W * 0.62, f), lerpf(H * 0.32, H * 0.72, f), 0, 56)
		pts.append(pts[0])
		draw_polyline(pts, Color(1.0, 0.0, 0.16, a * 0.75 * f * 0.34), 42.0, true)
	var red_pts = ellipse_pts(Vector2(W / 2 - 5, H / 2), W * 0.60, H * 0.70, 0, 56)
	red_pts.append(red_pts[0])
	draw_polyline(red_pts, Color(1.0, 0.1, 0.2, a * 0.35), 5.0, true)
	var cyan_pts = ellipse_pts(Vector2(W / 2 + 5, H / 2), W * 0.60, H * 0.70, 0, 56)
	cyan_pts.append(cyan_pts[0])
	draw_polyline(cyan_pts, Color(0.0, 0.9, 1.0, a * 0.28), 5.0, true)


func draw_vignette() -> void:
	# cheaper: fewer ellipse passes, scanlines coarser / off at low quality
	# (was 6x64pt polylines + 160 rects every frame)
	var passes = [5, 4, 3][quality]
	for k in passes:
		var f = float(k) / float(maxi(1, passes - 1))
		var pts = ellipse_pts(Vector2(W / 2, H / 2), lerpf(W * 0.44, W * 0.74, f), lerpf(H * 0.42, H * 0.90, f), 0, 40)
		pts.append(pts[0])
		draw_polyline(pts, Color(0.0, 0.05, 0.055, 0.09 + f * 0.12) if selected_stage == 1 else Color(0.01, 0.025, 0.07, 0.09 + f * 0.12), 44.0, true)
	if quality < 2:
		var y = 0.0
		var step = 4.0 if quality == 0 else 6.0
		while y < H:
			draw_rect(Rect2(0, y, W, 1), Color(0, 0, 0, 0.09))
			y += step


func draw_sector_card() -> void:
	var a = clampf(sector_t, 0.0, 1.0)
	draw_rect(Rect2(0, H / 2 - 92, W, 184), Color(0.02, 0.0, 0.08, 0.62 * a))
	draw_line(Vector2(0, H / 2 - 92), Vector2(W, H / 2 - 92), Color(GOLD, 0.7 * a), 2.0)
	draw_line(Vector2(0, H / 2 + 92), Vector2(W, H / 2 + 92), Color(GOLD, 0.7 * a), 2.0)
	if selected_stage == 1:
		text("ZONE 2 // PLANETFALL COMMAND CONTRACT", Vector2(0, H / 2 - 58), 15, Color(CYAN, a))
		text_ink("DERELICT FLEET", Vector2(0, H / 2 - 6), 54, Color(0.55, 0.98, 0.88, a), 8)
		text("Target: RAIJU-9  ·  Fragment: KEELSTAR", Vector2(0, H / 2 + 28), 19, Color(1, 1, 1, a))
		text("JUNE PARK: \"Helion filed a claim. Wakeborn families live in those hulls. Get Keelstar first.\"", Vector2(0, H / 2 + 56), 14, Color(0.85, 0.95, 0.92, a))
		text("RAIJU-9: \"Every wreck is mine. So is the storm.\"", Vector2(0, H / 2 + 80), 14, Color(1.0, 0.82, 0.55, a))
	else:
		text("ZONE 1 // PLANETFALL COMMAND CONTRACT", Vector2(0, H / 2 - 48), 15, Color(CYAN, a))
		text_ink("ASTEROID BELT", Vector2(0, H / 2 + 4), 54, Color(GOLD, a), 8)
		text("Target: DAIDARA  ·  Fragment: STONEHEART", Vector2(0, H / 2 + 38), 19, Color(1, 1, 1, a))
		text("Recover the fragment. Bring Vespera a sunrise.", Vector2(0, H / 2 + 66), 16, Color(0.85, 0.9, 1.0, a))


func draw_hud() -> void:
	if special_flash_t > 0.0:
		draw_rect(Rect2(0, 0, W, H), Color(special_flash_col, special_flash_t * 0.55))
	# backing panels
	ink_poly(self, rounded_pts(Rect2(12, 10, 252, 104), 8.0), Color(0.02, 0.0, 0.08, 0.55), 1.2, Color(CYAN, 0.35))
	ink_poly(self, rounded_pts(Rect2(W - 264, 10, 252, 58), 8.0), Color(0.02, 0.0, 0.08, 0.55), 1.2, Color(CYAN, 0.35))
	var frac = clampf(player.hp / player.max_hp, 0.0, 1.0)
	draw_rect(Rect2(18, 16, 240, 16), Color(0.13, 0.13, 0.13, 0.9))
	var hc = GREEN if frac > 0.3 else RED
	grad_poly(self, PackedVector2Array([Vector2(20, 18), Vector2(20 + 236.0 * frac, 18),
		Vector2(20 + 236.0 * frac, 30), Vector2(20, 30)]), Color(hc, 1.0).lightened(0.25), hc, 18, 30, 0.0)
	draw_rect(Rect2(18, 16, 240, 16), INK, false, 1.4)
	for i in range(1, 10):
		draw_line(Vector2(18 + i * 24, 16), Vector2(18 + i * 24, 32), Color(0, 0, 0, 0.45), 1.4)
	text("HULL %d/%d" % [int(player.hp), int(player.max_hp)], Vector2(18, 52), 15, Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT, 240.0)
	if frac <= 0.3:
		var a = 0.55 + sin(time * 12.0) * 0.35
		text_ink("HULL CRITICAL", Vector2(0, 66), 20, Color(RED, a), 5)
	if player.shield > 0:
		text("SHIELD x%d" % player.shield, Vector2(18, 76), 15, ICE, HORIZONTAL_ALIGNMENT_LEFT, 240.0)
	if player.get("overheal", 0.0) > 0.0:
		text("OVERHEAL %d" % int(player.overheal), Vector2(130, 76), 15, GREEN, HORIZONTAL_ALIGNMENT_LEFT, 180.0)
	text("SHIP  " + str(ship_def(str(player.get("ship_id", selected_ship))).name), Vector2(18, 96), 13, GOLD, HORIZONTAL_ALIGNMENT_LEFT, 240.0)
	if player.get("ship_id", "") == "pyre":
		var pyre_hot_hud = bool(player.get("pyre_overheated", false))
		text("OVERHEATED" if pyre_hot_hud else "GUN HEAT %d%%" % int(float(player.get("pyre_heat", 0.0)) * 100.0), Vector2(150, 96), 13, Color(1.0, 0.42, 0.16) if pyre_hot_hud else ORANGE, HORIZONTAL_ALIGNMENT_LEFT, 110.0)
	# dash bar + ready glow
	draw_rect(Rect2(18, H - 26, 90, 8), Color(0, 0, 0, 0.55))
	var dash_f = 1.0 - player.dash_cd / player.dash_cd_max
	draw_rect(Rect2(19, H - 25, 88.0 * dash_f, 6), ICE if dash_f >= 1.0 else Color(0.35, 0.6, 0.8))
	if player.get("overdrive", 0) > 0:
		var heat_f: float = clampf(player.heat, 0.0, 1.0)
		draw_rect(Rect2(18, H - 50, 140, 10), Color(0, 0, 0, 0.55))
		var heat_col = Color(1.0, 0.82, 0.4).lerp(Color(1.0, 0.3, 0.15), heat_f)
		if heat_f > 0.85 and int(time * 10.0) % 2 == 0:
			heat_col = Color.WHITE
		draw_rect(Rect2(19, H - 49, 138.0 * heat_f, 8), heat_col)
		draw_rect(Rect2(18, H - 50, 140, 10), INK, false, 1.2)
		text("HEAT — RELEASE TO VENT" if heat_f > 0.15 else "HEAT", Vector2(164, H - 41), 12, heat_col, HORIZONTAL_ALIGNMENT_LEFT, 190.0)
	elif player.get("ship_id", "") == "pyre":
		var pyre_f: float = clampf(float(player.get("pyre_heat", 0.0)), 0.0, 1.0)
		var pyre_hot_bar = bool(player.get("pyre_overheated", false))
		draw_rect(Rect2(18, H - 50, 140, 10), Color(0, 0, 0, 0.55))
		var pyre_col = Color(1.0, 0.82, 0.4).lerp(Color(1.0, 0.3, 0.12), pyre_f)
		if pyre_hot_bar and int(time * 10.0) % 2 == 0:
			pyre_col = Color.WHITE
		draw_rect(Rect2(19, H - 49, 138.0 * pyre_f, 8), pyre_col)
		draw_rect(Rect2(18, H - 50, 140, 10), INK, false, 1.2)
		text("OVERHEATED" if pyre_hot_bar else ("GUN COOLING..." if pyre_f > 0.02 and not player.was_firing else "GUN HEAT"), Vector2(164, H - 41), 12, pyre_col, HORIZONTAL_ALIGNMENT_LEFT, 300.0)
	var spec_ship = ship_def(str(player.get("ship_id", selected_ship)))
	text("%s  [Q]" % str(spec_ship.get("special", "SPECIAL")), Vector2(18, H - 62), 13,
		GOLD if special_charges > 0 else Color(0.55, 0.5, 0.45), HORIZONTAL_ALIGNMENT_LEFT, 230.0)
	for i in maxi(3, special_charges):
		var pip = Vector2(26 + i * 24, H - 46)
		draw_circle(pip, 6.5, GOLD if i < special_charges else Color(1, 1, 1, 0.14))
	text(("DASH READY x%d" % int(player.dash_charges)) if int(player.dash_charges) > 0 else "DASH", Vector2(114, H - 18), 13,
		ICE if dash_f >= 1.0 else Color(0.8, 0.85, 0.95), HORIZONTAL_ALIGNMENT_LEFT, 110.0)
	if effective_level("repulser") > 0:
		var rp_hud = repulser_params()
		var rep_active_hud = float(player.get("repulser_active_t", 0.0))
		var rep_cd_left = float(player.get("repulser_cd", 0.0))
		draw_rect(Rect2(190, H - 26, 90, 8), Color(0, 0, 0, 0.55))
		if rep_active_hud > 0.0:
			var act_f = clampf(rep_active_hud / float(rp_hud.duration), 0.0, 1.0)
			draw_rect(Rect2(191, H - 25, 88.0 * act_f, 6), Color(0.75, 0.98, 1.0))
			text("REFLECTING %.1fs" % rep_active_hud, Vector2(286, H - 18), 13, Color(0.75, 0.98, 1.0), HORIZONTAL_ALIGNMENT_LEFT, 150.0)
		elif rep_cd_left > 0.0:
			var cd_f = 1.0 - clampf(rep_cd_left / float(rp_hud.cd), 0.0, 1.0)
			draw_rect(Rect2(191, H - 25, 88.0 * cd_f, 6), Color(0.3, 0.55, 0.75))
			text("REPULSER %.0fs" % ceilf(rep_cd_left), Vector2(286, H - 18), 13, Color(0.8, 0.85, 0.95), HORIZONTAL_ALIGNMENT_LEFT, 150.0)
		else:
			draw_rect(Rect2(191, H - 25, 88.0, 6), Color(0.49, 0.98, 1.0))
			text("REPULSER READY", Vector2(286, H - 18), 13, Color(0.55, 0.95, 1.0), HORIZONTAL_ALIGNMENT_LEFT, 150.0)
	# score / shards / multiplier (trimmed)
	text("SCORE %d" % score, Vector2(W - 258, 36), 19, Color.WHITE, HORIZONTAL_ALIGNMENT_RIGHT, 240.0)
	var mult_s = ("x%.2f" % multiplier).trim_suffix("0").trim_suffix(".")
	if mult_s == "x":
		mult_s = "x1"
	text("POWER SHARDS ◆ %d   %s" % [shards, mult_s], Vector2(W - 258, 60), 15, GOLD, HORIZONTAL_ALIGNMENT_RIGHT, 240.0)
	if streak >= 10:
		var pop = 1.0 + 0.35 * clampf(streak_pop_t / 0.18, 0.0, 1.0)
		var streak_col = GOLD if streak < 50 else ORANGE
		if streak >= 100:
			streak_col = Color(1.0, 0.45, 0.75)
		var fade = clampf(streak_t / 0.8, 0.35, 1.0)
		text_ink("STREAK x%d" % streak, Vector2(W - 258, 92), int(21.0 * pop),
			Color(streak_col, fade), 5, HORIZONTAL_ALIGNMENT_RIGHT, 240.0)
		draw_rect(Rect2(W - 138, 98, 120, 4), Color(1, 1, 1, 0.14))
		draw_rect(Rect2(W - 138, 98, 120.0 * clampf(streak_t / 3.0, 0.0, 1.0), 4), Color(streak_col, fade))
	if state == "playing":
		ink_poly(self, rounded_pts(Rect2(W / 2 - 196, 10, 392, 64), 8.0), Color(0.02, 0.0, 0.08, 0.55), 1.2, Color(MAGENTA, 0.4))
		draw_rect(Rect2(W / 2 - 190, 16, 380, 13), Color(1, 1, 1, 0.14))
		grad_poly(self, PackedVector2Array([Vector2(W / 2 - 188, 18), Vector2(W / 2 - 188 + 376.0 * float(kills) / float(zone_goal()), 18),
			Vector2(W / 2 - 188 + 376.0 * float(kills) / float(zone_goal()), 27), Vector2(W / 2 - 188, 27)]),
			Color(1.0, 0.45, 0.75), MAGENTA, 18, 27, 0.0)
		draw_rect(Rect2(W / 2 - 190, 16, 380, 13), INK, false, 1.2)
		text("%s  %d / %d" % [str(STAGES[selected_stage].name), kills, zone_goal()], Vector2(W / 2 - 190, 50), 15, Color(0.87, 0.96, 1.0), HORIZONTAL_ALIGNMENT_CENTER, 380.0)
		var remain = maxi(0, int(zone_boss_time() - run_time))
		text("%s by %d:%02d" % [str(STAGES[selected_stage].boss), remain / 60, remain % 60], Vector2(W / 2 - 190, 68), 13, Color(0.8, 0.8, 0.9), HORIZONTAL_ALIGNMENT_CENTER, 380.0)
		# Next-draft progress: threshold widens every draft taken.
		var dspan = maxi(1, next_upgrade_at - draft_prev_at)
		var dprog = clampf(float(kills - draft_prev_at) / float(dspan), 0.0, 1.0)
		draw_rect(Rect2(W / 2 - 110, 76, 220, 5), Color(1, 1, 1, 0.14))
		draw_rect(Rect2(W / 2 - 110, 76, 220.0 * dprog, 5), GOLD)
		text("NEXT POWERUP %d/%d" % [mini(kills - draft_prev_at, dspan), dspan],
			Vector2(W / 2 - 190, 94), 11, Color(GOLD, 0.9), HORIZONTAL_ALIGNMENT_CENTER, 380.0)
		if pending_draft > 0:
			text("POWERUP QUEUED x%d" % pending_draft, Vector2(W / 2 - 190, 110), 11,
				Color(0.55, 0.98, 0.88), HORIZONTAL_ALIGNMENT_CENTER, 380.0)
	if state == "boss" and not boss.is_empty():
		var bw = 560.0
		var bx = W / 2 - bw / 2
		text_ink(str(boss_def().name), Vector2(bx, 34), 20, GOLD if selected_stage == 0 else Color(0.55, 0.98, 0.88), 5, HORIZONTAL_ALIGNMENT_CENTER, bw)
		var segs = 20
		var filled = int(ceil(clampf(boss.hp / boss.max_hp, 0.0, 1.0) * segs))
		for i in segs:
			var sx = bx + float(i) * (bw / segs)
			var seg_pts = PackedVector2Array([Vector2(sx + 3, 58), Vector2(sx + bw / segs - 1, 58),
				Vector2(sx + bw / segs - 5, 42), Vector2(sx - 1, 42)])
			if i < filled:
				grad_poly(self, seg_pts, Color(1.0, 0.55, 0.3), RED, 42, 58, 1.2)
			else:
				ink_poly(self, seg_pts, Color(0.25, 0.12, 0.14, 0.8), 1.2)
		# Combat status line (Dec 26, 2026): rage / weakened / defensive
		# read at a glance; VULNERABLE is the part-break window.
		if float(boss.get("rage_t", 0.0)) > 0.0:
			text("RAGE — INVULNERABLE!", Vector2(bx, 78), 15, Color(1.0, 0.4, 0.18), HORIZONTAL_ALIGNMENT_CENTER, bw)
		elif float(boss.get("status_weak_t", 0.0)) > 0.0:
			text("WEAKENED — HIT HIM NOW!", Vector2(bx, 78), 15, GOLD, HORIZONTAL_ALIGNMENT_CENTER, bw)
		elif float(boss.get("def_t", 0.0)) > 0.0:
			text("DEFENSIVE — HALF DAMAGE", Vector2(bx, 78), 15, Color(0.65, 0.8, 1.0), HORIZONTAL_ALIGNMENT_CENTER, bw)
		elif float(boss.get("vuln_t", 0.0)) > 0.0:
			text("VULNERABLE!", Vector2(bx, 78), 15, GOLD, HORIZONTAL_ALIGNMENT_CENTER, bw)
		# Breakable-part pips: gold = weak point now, grey X = broken off
		var parts_hud: Array = boss.get("parts", [])
		if not parts_hud.is_empty():
			var pw = 64.0
			var px0 = W / 2 - pw * float(parts_hud.size()) / 2.0
			for pi in parts_hud.size():
				var hp_part = parts_hud[pi]
				var cxp = px0 + pw * float(pi) + pw / 2.0
				var is_weak = float(boss.get("weak_t", 0.0)) > 0.0 and str(boss.get("weak_id", "")) == str(hp_part.id)
				var pcol = Color(0.45, 0.45, 0.5) if bool(hp_part.broken) else (Color(1.0, 0.82, 0.4) if is_weak else Color(0.75, 0.9, 0.95))
				draw_circle(Vector2(cxp, 97), 6.5, pcol)
				if bool(hp_part.broken):
					draw_line(Vector2(cxp - 5, 92), Vector2(cxp + 5, 102), RED, 2.0, true)
					draw_line(Vector2(cxp + 5, 92), Vector2(cxp - 5, 102), RED, 2.0, true)
				elif float(hp_part.hp) < float(hp_part.max_hp):
					draw_rect(Rect2(cxp - 14, 106, 28.0 * clampf(float(hp_part.hp) / float(hp_part.max_hp), 0.0, 1.0), 3), Color(1.0, 0.62, 0.25))
				text(str(hp_part.short), Vector2(cxp - 32, 122), 10, pcol, HORIZONTAL_ALIGNMENT_CENTER, 64.0)
		# Plain HP bar only — phases are discovered, not announced (Dec 23)
	draw_reactor_markers()
	if run_time < 26.0 and state == "playing" and run_zones_cleared == 0:
		var hints = ["Left stick move — right stick aim + fire", "A dash through danger",
			"Powers cap at LV3 — 3 weapons + 3 accessories", "Gold carriers + mini-bosses drop Fusion Reactors"] if pad_active else ["WASD move — mouse aim — hold click fire", "SHIFT / SPACE dash through danger",
			"Powers cap at LV3 — 3 weapons + 3 accessories", "Gold carriers + mini-bosses drop Fusion Reactors"]
		var hi = int(run_time / 6.5) % 4
		var fade = clampf(26.0 - run_time, 0.0, 1.0)
		ink_poly(self, rounded_pts(Rect2(W / 2 - 330, H - 58, 660, 34), 10.0), Color(0.02, 0.0, 0.08, 0.55 * fade), 1.0, Color(CYAN, 0.3 * fade))
		text(hints[hi], Vector2(0, H - 36), 16, Color(0.87, 0.96, 1.0, fade))


# ---------------------------------------------------------------- intro
# Cinematic story intro (Dec 25 rewrite): 7 beats, typewriter panel,
# painted visuals matched to each approved line. No stray icons,
# diamonds, or decorative lines. Any key/click/A completes the line
# then advances; hold or ESC/B skips.

func intro_type_dur(beat: int) -> float:
	var chars = 0
	for ln in INTRO_BEATS[beat].lines:
		chars += str(ln).length()
	return float(chars) / 30.0 + 0.25


func intro_enter_beat(beat: int) -> void:
	intro_beat = clampi(beat, 0, INTRO_BEATS.size() - 1)
	intro_beat_t = 0.0
	# The dedicated score carries the beats; SFX cues only fill in when
	# music is off, so nothing doubles over the composed hits.
	if music_on:
		return
	match intro_beat:
		1: # the sun cracks
			if snd_boom_big != null:
				play_sfx(snd_boom_big, -7.0, 0.82, 4)
		3: # changed guardians
			if snd_sting_boss_intro != null:
				play_sfx(snd_sting_boss_intro, -11.0, 1.0, 3)
		4: # eight factions
			if snd_sting_armor_break != null:
				play_sfx(snd_sting_armor_break, -10.0, 1.0, 3)
		6: # launch into the title handoff
			if snd_launch != null:
				play_sfx(snd_launch, -6.0, 0.92, 4)


func intro_advance() -> void:
	if state != "intro" or intro_out_t >= 0.0:
		return
	if intro_beat_t < intro_type_dur(intro_beat):
		intro_beat_t = intro_type_dur(intro_beat) # complete the line first
	elif intro_beat < INTRO_BEATS.size() - 1:
		intro_enter_beat(intro_beat + 1)
	else:
		intro_finish()


func intro_finish() -> void:
	if intro_out_t >= 0.0:
		return
	intro_out_t = 0.0
	if not intro_seen:
		intro_seen = true
		persist_save()


func update_intro(delta: float) -> void:
	intro_elapsed += delta
	intro_beat_t += delta
	if intro_out_t >= 0.0:
		intro_out_t += delta
		if intro_out_t >= 0.5:
			intro_out_t = -1.0
			state = "title"
		return
	# Hold advance input ~0.8s to skip the whole intro.
	var held = Input.is_key_pressed(KEY_SPACE) or Input.is_key_pressed(KEY_ENTER) \
		or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) \
		or (pad_id >= 0 and Input.is_joy_button_pressed(pad_id, JOY_BUTTON_A))
	intro_hold_t = intro_hold_t + delta if held else 0.0
	if intro_hold_t > 0.8:
		intro_finish()
		return
	var dur = float(INTRO_BEATS[intro_beat].dur)
	if intro_seen:
		dur *= 0.8 # returning players get a brisker cut, still skippable
	if intro_beat_t >= dur:
		if intro_beat < INTRO_BEATS.size() - 1:
			intro_enter_beat(intro_beat + 1)
		else:
			intro_finish()


func fragment_icon(idx: int) -> String:
	# Great shards redesigned by type of magic (Dec 25, Christopher):
	# earth / lightning / water / ice / fire / time / death / light
	# (boss order; types: fire lightning water ice earth time death light). Painted sprites,
	# tools/slice_magic_shards.py.
	return ["fragment_stoneheart", "fragment_keelstar", "fragment_veilfire",
		"fragment_palecrown", "fragment_forgeheart", "fragment_gildedseed",
		"fragment_widowseye", "fragment_firstlight"][clampi(idx, 0, 7)]


func fragment_magic(idx: int) -> Dictionary:
	# Name, magic type and glow color per great shard, zone order.
	return [
		{"name": "STONEHEART", "magic": "EARTH", "col": Color(0.62, 0.85, 0.4)},
		{"name": "KEELSTAR", "magic": "LIGHTNING", "col": Color(0.45, 0.65, 1.0)},
		{"name": "VEILFIRE", "magic": "WATER", "col": Color(0.25, 0.8, 0.95)},
		{"name": "PALE CROWN", "magic": "ICE", "col": Color(0.55, 0.82, 1.0)},
		{"name": "FORGEHEART", "magic": "FIRE", "col": Color(1.0, 0.5, 0.16)},
		{"name": "GILDED SEED", "magic": "TIME", "col": Color(1.0, 0.82, 0.42)},
		{"name": "WIDOW'S EYE", "magic": "DEATH · VOID", "col": Color(0.62, 0.35, 1.0)},
		{"name": "FIRST LIGHT", "magic": "LIGHT", "col": Color(1.0, 0.88, 0.55)},
	][clampi(idx, 0, 7)]


func intro_painted(name: String, c: Vector2, size: float, tint: Color = Color.WHITE) -> void:
	# Painted sprite centered at c, longest side = size, aspect kept.
	if not sprites.has(name):
		return
	var tex = sprites[name]
	var ts = tex.get_size()
	var k = size / maxf(ts.x, ts.y)
	draw_texture_rect(tex, Rect2(c - ts * k * 0.5, ts * k), false, tint)


func draw_intro_visual() -> void:
	var c = Vector2(W / 2, 212)
	var bt = intro_beat_t
	match intro_beat:
		0: # Planetfall ring mining the sun (Dec 25, Christopher):
			# reactors encircle the star like a dystopian industrial
			# ring, plasma streams draining into fusion plants,
			# transport ships hauling energy away. Painted backdrop.
			if sprites.has("intro_reactor_ring"):
				var drift = sin(time * 0.22) * 6.0
				var zoom = 1.0 + clampf(bt / 6.0, 0.0, 1.0) * 0.045
				var bw = W * zoom
				var bh = 384.0 * zoom
				draw_texture_rect(sprites["intro_reactor_ring"],
					Rect2((W - bw) * 0.5 + drift, 46.0 - (bh - 384.0) * 0.5,
						bw, bh), false)
				# Living pulse over the sun's core in the painting.
				glow_disc(self, Vector2(596 + drift, 208), 150.0,
					Color(1.0, 0.66, 0.26),
					0.16 + sin(time * 2.2) * 0.05)
			else:
				var sun = c + Vector2(150, -6)
				glow_disc(self, sun, 168.0, Color(1.0, 0.66, 0.26), 0.72)
				intro_painted("sun_intact", sun, 310.0)
				var rigs = [Vector2(232, 116), Vector2(188, 252),
					Vector2(326, 332)]
				for i in rigs.size():
					var rp: Vector2 = rigs[i]
					rp.y += sin(time * 1.3 + float(i) * 2.1) * 4.0
					glow_disc(self, rp, 66.0, Color(1.0, 0.62, 0.22), 0.36)
					intro_painted("planetfall_reactor", rp,
						148.0 - float(i) * 16.0)
			# Label on a dark plate, clear of the art and the panel.
			draw_rect(Rect2(24, 380, 302, 30), Color(0.0, 0.0, 0.02, 0.78))
			draw_rect(Rect2(24, 380, 302, 30), Color(GOLD, 0.55), false, 1.2)
			text("PLANETFALL SOLAR REACTORS", Vector2(24, 400), 12,
				Color(GOLD, 0.95), HORIZONTAL_ALIGNMENT_CENTER, 302.0)
		1: # Catastrophic shatter (Dec 25, Christopher): same reactor
			# ring as beat 1, sun cracking/exploding, ring burning and
			# breaking apart, then the eight great shards disperse
			# outward down the corridor with trails, spreading to
			# their zones. Painted backdrop + animated shard icons.
			var sun = Vector2(596, 222)
			if sprites.has("intro_sun_shatter"):
				var shake = clampf(1.0 - bt / 1.6, 0.0, 1.0)
				var jx = sin(time * 47.0) * 3.0 * shake
				var jy = cos(time * 39.0) * 2.4 * shake
				var zoom2 = 1.06 - clampf(bt / 4.4, 0.0, 1.0) * 0.06
				var bw2 = W * zoom2
				var bh2 = 384.0 * zoom2
				draw_texture_rect(sprites["intro_sun_shatter"],
					Rect2((W - bw2) * 0.5 + jx, 46.0 - (bh2 - 384.0) * 0.5 + jy,
						bw2, bh2), false)
				# Flash + shockwave ring tearing outward early on.
				var flash = clampf(1.0 - bt / 0.7, 0.0, 1.0)
				if flash > 0.0:
					glow_disc(self, sun, 300.0, Color(1.0, 0.8, 0.45),
						0.5 * flash)
				var wave = clampf(bt / 2.6, 0.0, 1.0)
				if wave > 0.0 and wave < 1.0:
					draw_arc(sun, 90.0 + wave * 560.0, 0.0, TAU, 96,
						Color(1.0, 0.72, 0.34, 0.4 * (1.0 - wave)),
						3.0 + 5.0 * (1.0 - wave))
				# Eight shards disperse: burst from the sun, ease out
				# along fanned paths to spread endpoints (their zones),
				# shrinking slightly as they fall down the corridor.
				var ends = [Vector2(92, 118), Vector2(244, 92),
					Vector2(424, 104), Vector2(884, 100),
					Vector2(900, 224), Vector2(846, 348),
					Vector2(566, 380), Vector2(158, 356)]
				for i in 8:
					var delay = 0.35 + float(i) * 0.09
					var k = clampf((bt - delay) / 3.1, 0.0, 1.0)
					if k <= 0.0:
						continue
					var ease = 1.0 - pow(1.0 - k, 3.0)
					var endp: Vector2 = ends[i]
					var sp = sun.lerp(endp, ease)
					sp.y -= sin(ease * PI) * 26.0
					# Fiery trail back along the path travelled.
					for tstep in 7:
						var tk = clampf(ease - float(tstep + 1) * 0.045,
							0.0, 1.0)
						var tp = sun.lerp(endp, tk)
						tp.y -= sin(tk * PI) * 26.0
						glow_disc(self, tp, 26.0 - float(tstep) * 2.8,
							Color(1.0, 0.62, 0.24),
							0.5 * (1.0 - float(tstep) / 7.0) * k)
					var ssize = lerpf(72.0, 52.0, ease)
					glow_disc(self, sp, 40.0, Color(1.0, 0.7, 0.3), 0.8)
					intro_painted(fragment_icon(i), sp, ssize,
						Color(1, 1, 1, clampf(k * 3.0, 0.0, 1.0)))
			else:
				glow_disc(self, sun, 176.0, Color(1.0, 0.62, 0.24), 0.78)
				intro_painted("shattered_sun", sun, 330.0)
				for i in 8:
					var a = -0.72 + float(i) * 0.19
					var dist = 196.0 + clampf(bt / 3.6, 0.0, 1.0) * (54.0 + float(i % 3) * 22.0)
					var sp2 = sun + Vector2(cos(a), sin(a)) * dist
					glow_disc(self, sp2, 25.0, Color(1.0, 0.7, 0.3), 0.58)
					intro_painted(fragment_icon(i), sp2, 42.0)
		2: # Eight shards, eight kinds of magic (Dec 25, Christopher):
			# two readable rows, each shard labelled with its magic.
			# No giant generic rock dominating the beat.
			for i in 8:
				var appear = clampf((bt - float(i) * 0.24) * 2.4, 0.0, 1.0)
				if appear <= 0.0:
					continue
				var fm = fragment_magic(i)
				var sp = Vector2(150.0 + float(i % 4) * 220.0,
					142.0 + float(i / 4) * 172.0
					+ sin(time * 1.4 + float(i) * 1.9) * 4.0)
				glow_disc(self, sp, 74.0, fm.col, 0.4 * appear)
				intro_painted(fragment_icon(i), sp, 132.0,
					Color(1, 1, 1, appear))
				text(str(fm.name), sp + Vector2(-90, 84), 12,
					Color(0.95, 0.96, 1.0, appear),
					HORIZONTAL_ALIGNMENT_CENTER, 180.0)
				text(str(fm.magic), sp + Vector2(-90, 100), 10,
					Color(fm.col, 0.95 * appear),
					HORIZONTAL_ALIGNMENT_CENTER, 180.0)
		3: # changed guardians: ALL eight bosses, shadowed and
			# mysterious (Dec 25, Christopher). No name labels; the
			# Listener looms largest, center-back and darkest.
			var guardians = [
				# sprite, center, size, core glow, shadow depth
				["boss_listener", Vector2(480, 198), 302.0,
					Color(0.85, 0.82, 0.7), 0.16],
				["boss_witch", Vector2(152, 142), 182.0,
					Color(0.55, 0.4, 1.0), 0.3],
				["boss_admiral", Vector2(808, 142), 182.0,
					Color(0.45, 0.8, 1.0), 0.3],
				["boss_tyrant", Vector2(262, 298), 176.0,
					Color(1.0, 0.5, 0.16), 0.3],
				["boss_dockmaster", Vector2(698, 298), 176.0,
					Color(1.0, 0.78, 0.3), 0.3],
				["boss_reaper", Vector2(480, 322), 172.0,
					Color(0.62, 0.35, 1.0), 0.28],
				["boss_daidara", Vector2(118, 312), 214.0,
					Color(1.0, 0.55, 0.2), 0.36],
				["boss_raiju", Vector2(842, 312), 214.0,
					Color(0.2, 0.9, 0.82), 0.36],
			]
			for i in guardians.size():
				var g = guardians[i]
				var appear = clampf((bt - float(i) * 0.28) * 1.6, 0.0, 1.0)
				if appear <= 0.0:
					continue
				var gp: Vector2 = g[1]
				gp.y += sin(time * 0.9 + float(i) * 1.7) * 3.0
				var depth = float(g[4])
				glow_disc(self, gp, float(g[2]) * 0.52, g[3],
					0.3 * appear)
				intro_painted(str(g[0]), gp, float(g[2]),
					Color(depth, depth * 1.06, depth * 1.45, appear))
		4: # eight factions, clean painted logo grid, nothing between
			var factions = [
				["emblem_planetfall", "PLANETFALL"],
				["emblem_iron", "IRON CONCORD"],
				["emblem_dawn", "DAWNBOUND"],
				["emblem_helion", "HELION"],
				["emblem_wakeborn", "WAKEBORN"],
				["emblem_listener", "LISTENER"],
				["emblem_cartel", "CARTEL"],
				["emblem_machine", "MACHINES"],
			]
			for i in factions.size():
				var appear = clampf((bt - float(i) * 0.22) * 2.8, 0.0, 1.0)
				if appear <= 0.0:
					continue
				var ec = Vector2(150.0 + float(i % 4) * 220.0,
					142.0 + float(i / 4) * 168.0)
				glow_disc(self, ec, 62.0, Color(0.55, 0.72, 1.0), 0.28 * appear)
				intro_painted(str(factions[i][0]), ec, 104.0,
					Color(1, 1, 1, appear))
				text(str(factions[i][1]), ec + Vector2(-90, 72), 11,
					Color(0.9, 0.94, 1.0, appear),
					HORIZONTAL_ALIGNMENT_CENTER, 180.0)
		5: # you are one of them: the eight merc ships, hero forward
			var ships = ["ship_standard07", "ship_lancer", "ship_bastion",
				"ship_wraith", "ship_carrier", "ship_pyre",
				"ship_scavenger_ship", "ship_glasswing"]
			for i in ships.size():
				var sx = 112.0 + float(i) * 105.0
				var sy = 252.0 + sin(time * 1.7 + float(i) * 1.4) * 5.0
				var hero = i == 0
				if hero:
					glow_disc(self, Vector2(sx, sy - 54), 82.0, GOLD, 0.46)
				intro_painted(ships[i], Vector2(sx, sy - 54),
					168.0 if hero else 118.0,
					Color.WHITE if hero else Color(0.72, 0.78, 0.92, 0.94))
			text("EIGHT MERCS", Vector2(330, 386), 12, Color(GOLD, 0.92),
				HORIZONTAL_ALIGNMENT_CENTER, 300.0)
		6: # launch toward a sunrise, title handoff
			var ign = clampf(bt / 1.7, 0.0, 1.0)
			intro_painted("vespera", Vector2(196, 302), 150.0,
				Color(0.78, 0.88, 1.0, 0.96))
			var sun = Vector2(742, 150)
			glow_disc(self, sun, 132.0 * (0.55 + ign * 0.45),
				Color(1.0, 0.68, 0.28), 0.72)
			intro_painted("shattered_sun", sun, 218.0)
			var hp = Vector2(390.0 + ign * 110.0, 226 + sin(time * 2.0) * 4.0)
			glow_disc(self, hp + Vector2(-58, 0), 66.0 * ign,
				Color(0.5, 0.8, 1.0), 0.78 * ign)
			draw_hero(hp, 0.0, Color(0.62, 0.68, 0.82).lerp(Color.WHITE, ign), 2.05)


func draw_intro() -> void:
	# Painted beats over a dimmed backdrop; clean typewriter panel below.
	draw_menu_backdrop(0.88)
	var dark = [0.34, 0.12, 0.24, 0.3, 0.22, 0.24, 0.16][intro_beat]
	draw_rect(Rect2(0, 0, W, H), Color(0.0, 0.0, 0.02, dark))
	draw_intro_visual()
	# Letterbox bars animate in.
	var lb = 46.0 * clampf(intro_elapsed / 0.8, 0.0, 1.0)
	draw_rect(Rect2(0, 0, W, lb), Color.BLACK)
	draw_rect(Rect2(0, H - lb, W, lb), Color.BLACK)
	# Typewriter panel. No scanline sweep, sun logo, diamonds, or
	# decorative side text on the intro (Dec 24-25, Christopher).
	var panel = Rect2(120, 424, W - 240, 146)
	ink_poly(self, rounded_pts(panel, 14.0), Color(0.015, 0.02, 0.08, 0.9), 1.6,
		Color(GOLD, 0.5))
	var beat = INTRO_BEATS[intro_beat]
	text("%02d / %02d — %s" % [intro_beat + 1, INTRO_BEATS.size(), str(beat.kicker)],
		panel.position + Vector2(28, 38), 11, Color(CYAN, 0.85),
		HORIZONTAL_ALIGNMENT_LEFT, 340.0)
	var budget = int(intro_beat_t * 30.0)
	var rise = (1.0 - clampf(intro_beat_t * 3.0, 0.0, 1.0)) * 8.0
	var final = intro_beat == INTRO_BEATS.size() - 1
	var line_count = beat.lines.size()
	var sz = 28 if final else (20 if line_count > 2 else 22)
	var start_y = 76.0 if line_count > 2 else 84.0
	var step_y = 31.0 if line_count > 2 else 38.0
	for li in line_count:
		var full = str(beat.lines[li])
		var shown = full.substr(0, clampi(budget, 0, full.length()))
		budget -= full.length()
		var col = GOLD if final else Color(0.93, 0.95, 1.0)
		if shown != "":
			text_ink(shown, Vector2(panel.position.x + 40,
				panel.position.y + start_y + float(li) * step_y + rise),
				sz, col, 5, HORIZONTAL_ALIGNMENT_LEFT, panel.size.x - 80.0)
		if budget < 0 and li == 0:
			break
	var hint = "ENTER / CLICK — NEXT · HOLD / ESC — SKIP"
	if pad_active:
		hint = "A — NEXT · HOLD A / B — SKIP"
	text(hint, Vector2(0, H - 58), 12,
		Color(0.65, 0.72, 0.85, 0.7 + sin(time * 4.0) * 0.2))
	if intro_out_t >= 0.0: # fade to black into the title screen
		draw_rect(Rect2(0, 0, W, H), Color(0, 0, 0, clampf(intro_out_t / 0.5, 0.0, 1.0)))


func draw_title() -> void:
	draw_menu_backdrop(0.34)
	# margin derelicts + vertical Japanese accents + contract seal
	detail_derelict(Vector2(128, 300 + sin(time * 0.6) * 5.0), 0.95, 1.0, 0.9)
	detail_derelict(Vector2(842, 210 + sin(time * 0.5 + 2.0) * 5.0), 0.72, -1.0, 0.8)
	detail_derelict(Vector2(868, 452 + sin(time * 0.45 + 4.0) * 4.0), 0.5, -1.0, 0.62)
	detail_vertical_jp(30, 238, "星屑回廊契約", ICE)
	detail_vertical_jp(906, 300, "太陽を取り戻せ", GOLD)
	detail_seal(Vector2(838, 368), 34.0)
	text("EST. VESPERA · YEAR OF THE LONG NIGHT", Vector2(688, 492), 8, Color(CYAN, 0.55),
		HORIZONTAL_ALIGNMENT_CENTER, 300.0)
	# Parallax field stars over the nebula.
	for i in 110:
		var px = fmod(scatter01(i, 337) * W + time * (2.0 + scatter01(i, 347) * 7.0), W)
		var py = scatter01(i, 349) * H
		var tw = 0.3 + 0.7 * absf(sin(time * 1.6 + float(i) * 2.1))
		draw_circle(Vector2(px, py), 0.8 + float(i % 3) * 0.55, Color(0.86, 0.93, 1.0, 0.55 * tw))
	# Selected-ship flyby behind the menu.
	var ft = fmod(time * 0.09, 1.35)
	var fx = -150.0 + ft * (W + 300.0)
	var fy = 548.0 + sin(time * 2.0) * 8.0
	for trail_i in 12:
		var tx = fx - 62.0 - float(trail_i) * 13.0
		draw_circle(Vector2(tx, fy + sin(time * 6.0 + float(trail_i)) * 2.0), 4.5 - float(trail_i) * 0.28, Color(0.45, 0.78, 1.0, 0.34 - float(trail_i) * 0.024))
	draw_hero(Vector2(fx, fy), 0.0, Color.WHITE, 1.35)
	# Logo treatment.
	for g in 3:
		text("STARFALL CORRIDOR", Vector2(0, 112), 64 + g * 5, Color(1.0, 0.55, 0.2, 0.10))
	text_ink("STARFALL CORRIDOR", Vector2(0, 114), 64, Color(1.0, 0.47, 0.28), 9)
	text("STARFALL CORRIDOR", Vector2(0, 112), 64, GOLD)
	text("STARFALL CORRIDOR", Vector2(0, 110), 64, Color(1.0, 0.97, 0.9))
	text("ス タ ー フ ォ ー ル 回 廊", Vector2(0, 146), 20, ICE)
	# Dec 24: diagonal shine lines over the title removed (looped forever)
	text("THE DARK IS FOREVER // GET PAID. CHOOSE A SIDE. BRING BACK A SUNRISE.", Vector2(0, 172), 13, Color(CYAN, 0.9))
	draw_line(Vector2(W / 2 - 220, 190), Vector2(W / 2 + 220, 190), Color(GOLD, 0.65), 2.0, true)
	text("DEMO · ZONE 1 ASTEROID BELT", Vector2(34, 48), 12, MAGENTA, HORIZONTAL_ALIGNMENT_LEFT, 300.0)
	text("POWER SHARDS ◆ %d" % salvage, Vector2(W - 334, 48), 14, GOLD, HORIZONTAL_ALIGNMENT_RIGHT, 300.0)
	if best_score > 0:
		text("BEST score %d · kills %d" % [best_score, best_kills], Vector2(W - 334, 70), 12, Color(0.78, 0.85, 0.96), HORIZONTAL_ALIGNMENT_RIGHT, 300.0)
	text("FLYING: %s · %s" % [str(ship_def().name), str(ship_def().faction).to_upper()], Vector2(34, 70), 12, Color(0.78, 0.85, 0.96), HORIZONTAL_ALIGNMENT_LEFT, 340.0)
	# Main menu.
	var items = [
		["START CONTRACT", "star map → ship → Zone 1"],
		["SHIPS", "browse, buy, select your hull"],
		["MERC LOADOUT", "Captain · Ship · Crew"],
		["RECORDS", "contracts, kills, clear times"],
		["OPTIONS", "audio, shake, display, quality"],
		["QUIT", "return to the dark"],
	]
	for i in items.size():
		var r = title_menu_rect(i)
		var selected = i == title_sel
		if selected:
			r.position.x += 12.0 + sin(time * 5.0) * 2.0
			glow_disc(self, r.position + Vector2(18, 18), 34.0, GOLD, 0.55)
		draw_card_frame(r, selected, GOLD if selected else Color(CYAN, 0.55), Color(0.16, 0.12, 0.02, 0.94) if selected else Color(0.025, 0.04, 0.11, 0.9))
		text("›" if selected else "·", r.position + Vector2(8, 26), 22, GOLD, HORIZONTAL_ALIGNMENT_CENTER, 28.0)
		text(str(items[i][0]), r.position + Vector2(38, 25), 19 if selected else 17, Color.WHITE if selected else Color(0.78, 0.85, 0.96), HORIZONTAL_ALIGNMENT_LEFT, 170.0)
		text(str(items[i][1]), r.position + Vector2(205, 24), 10, Color(0.62, 0.72, 0.88), HORIZONTAL_ALIGNMENT_LEFT, 112.0)
		text("0%d" % (i + 1), r.position + Vector2(r.size.x - 30, 13), 8, Color(GOLD, 0.6),
			HORIZONTAL_ALIGNMENT_CENTER, 24.0)
	detail_divider(558, 250, 710, GOLD)
	var dc = daily_contract()
	var dc_done = bool(contract_done.get(today_key(), false))
	text("DAILY CONTRACT: %s — %s (+◆%d on win%s)" % [dc.name, dc.desc, int(dc.bonus), ", DONE TODAY" if dc_done else ", toggle on star map"], Vector2(70, 574), 13, Color(1.0, 0.82, 0.4), HORIZONTAL_ALIGNMENT_CENTER, W - 140.0)
	text("D-pad/stick choose · A select · Y ships · X loadout · Back records" if pad_active else "Arrows/WASD choose · Enter/click select · U loadout · R records · M music", Vector2(0, 604), 12, Color(0.62, 0.7, 0.84))
	text("WASD move · mouse aim/fire · SHIFT/SPACE dash · Q special x3 · P pause", Vector2(0, 624), 11, Color(0.5, 0.58, 0.72))


func draw_options() -> void:
	draw_menu_backdrop(0.52)
	detail_derelict(Vector2(112, 330 + sin(time * 0.55) * 5.0), 0.8, 1.0, 0.8)
	detail_derelict(Vector2(856, 300 + sin(time * 0.5 + 1.0) * 5.0), 0.66, -1.0, 0.72)
	detail_vertical_jp(36, 250, "船体調整", ICE)
	detail_vertical_jp(902, 250, "回廊仕様", GOLD)
	var opt_panel = Rect2(240, 152, 480, 452)
	ink_poly(self, rounded_pts(opt_panel, 16.0), Color(0.015, 0.025, 0.09, 0.82), 1.6, Color(CYAN, 0.4))
	detail_panel_chrome(opt_panel, CYAN, "SHIP SYSTEMS // TUNING BAY")
	detail_scanlines(opt_panel, 0.022)
	text_ink("OPTIONS", Vector2(0, 72), 42, GOLD, 8)
	text("Tune the ship. The corridor stays hostile.", Vector2(0, 102), 15, Color(0.87, 0.96, 1.0))
	text("D-pad/stick choose · ◀ ▶ adjust · A cycle · B back" if pad_active else "Arrows/WASD choose · ◀ ▶ adjust · Enter cycle · ESC back", Vector2(0, 126), 12, Color(0.55, 0.62, 0.75))
	var music_pct = int(roundf((music_vol_db + 24.0) / 26.0 * 100.0))
	var sfx_pct = int(roundf((sfx_vol_db + 24.0) / 30.0 * 100.0))
	var quality_txt = "AUTO (Q%d)" % quality if quality_auto else ["HIGH", "MEDIUM", "LOW"][quality]
	var rows = [
		["MUSIC", "ON" if music_on else "OFF", "M key"],
		["MUSIC VOLUME", "%d%%" % music_pct, ", / . keys"],
		["SOUND EFFECTS", "ON" if sfx_on else "OFF", "V key"],
		["SFX VOLUME", "%d%%" % sfx_pct, "all weapons + UI"],
		["SCREEN SHAKE", "ON" if shake_on else "OFF", "X key"],
		["CONTROLLER RUMBLE", "ON" if rumble_on else "OFF", "pad feedback"],
		["FULLSCREEN", "ON" if DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN else "OFF", "G key"],
		["QUALITY", quality_txt, "particles / lights / glow"],
		["SHIP RETICLE", "ON" if reticle_on else "OFF", "unique aim reticle per ship"],
		["BACK", "title screen", "ESC / B"],
	]
	for i in rows.size():
		var r = options_rect(i)
		var selected = i == options_sel
		if selected:
			r.position.x += 10.0 + sin(time * 5.0) * 2.0
		draw_card_frame(r, selected, GOLD if selected else Color(CYAN, 0.5), Color(0.16, 0.12, 0.02, 0.94) if selected else Color(0.025, 0.04, 0.11, 0.92))
		text("›" if selected else "·", r.position + Vector2(8, 25), 22, GOLD, HORIZONTAL_ALIGNMENT_CENTER, 28.0)
		text(str(rows[i][0]), r.position + Vector2(42, 24), 16, Color.WHITE if selected else Color(0.8, 0.87, 0.97), HORIZONTAL_ALIGNMENT_LEFT, 190.0)
		if i == 1 or i == 3:
			var frac = float(music_pct if i == 1 else sfx_pct) / 100.0
			draw_rect(Rect2(r.position + Vector2(238, 13), Vector2(104, 10)), Color(1, 1, 1, 0.12))
			draw_rect(Rect2(r.position + Vector2(238, 13), Vector2(104.0 * frac, 10)), Color(GOLD if selected else CYAN, 0.92))
		text(str(rows[i][1]), r.position + Vector2(348, 24), 15, GOLD if selected else CYAN, HORIZONTAL_ALIGNMENT_CENTER, 86.0)
		text(str(rows[i][2]), r.position + Vector2(42, 35), 8, Color(0.55, 0.64, 0.78), HORIZONTAL_ALIGNMENT_LEFT, 190.0)
	text("Settings save automatically.", Vector2(0, 622), 12, Color(0.62, 0.7, 0.84))


func draw_warning() -> void:
	var elapsed = warning_dur - warning_t
	var lb = minf(64.0, minf(elapsed * 160.0, warning_t * 160.0))
	draw_rect(Rect2(0, 0, W, lb), Color.BLACK)
	draw_rect(Rect2(0, H - lb, W, lb), Color.BLACK)
	if elapsed > 2.7:
		return # destruction + pull-back play in letterbox, banner gone
	var flash_on = int(time * 1000.0 / 220.0) % 2 == 0
	var band = Color(0.47, 0.0, 0.08, 0.72) if flash_on else Color(0.16, 0.0, 0.04, 0.72)
	draw_rect(Rect2(0, H / 2 - 92, W, 184), band)
	draw_rect(Rect2(8, H / 2 - 84, W - 16, 168), RED, false, 4.0)
	text_ink("警 告", Vector2(0, H / 2 + 8), 76, Color.WHITE, 10)
	if selected_stage == 1:
		text_ink("WARNING — RAIJU-9 APPROACHING", Vector2(0, H / 2 + 52), 30, Color(0.55, 0.98, 0.88), 7)
		text("RAIJU-9: \"Every wreck is mine. So is the storm.\"", Vector2(0, H / 2 + 82), 16, Color(1.0, 0.82, 0.55))
	else:
		text_ink("WARNING — DAIDARA APPROACHING", Vector2(0, H / 2 + 52), 30, GOLD, 7)
		text("DAIDARA: \"YOU ARE STANDING ON ME.\"", Vector2(0, H / 2 + 82), 16, Color(1.0, 0.82, 0.55))



func draw_bug_body(ci, pos: Vector2, ang: float, sc: float, freeze: bool, gold: bool, latched: bool = false) -> void:
	# Robotic insect (Christopher Dec 24): segmented armored abdomen,
	# thorax with wing cases, head with glowing compound eyes, curved
	# antennae, chewing mandibles, six jointed legs gripping the hull.
	# Latched pose: legs splayed flat, mandibles gnawing, abdomen
	# pulsing. Flying pose: wing cases open, translucent wings blur.
	# Sized up so the insect reads clearly at play speed.
	var shell = Color(0.68, 0.97, 1.0) if freeze else (Color(1.0, 0.8, 0.38) if gold else Color(0.42, 0.26, 0.18))
	var dark = Color(0.1, 0.3, 0.34) if freeze else (Color(0.42, 0.28, 0.08) if gold else Color(0.13, 0.08, 0.06))
	var steel = Color(0.62, 0.7, 0.74)
	var fwd = Vector2.from_angle(ang)
	var side = fwd.orthogonal()
	var chew = sin(time * 22.0 + pos.x * 0.05) if latched else 0.0
	var bob = chew * 0.9 * sc
	glow_disc(ci, pos, 24.0 * sc, shell, 0.45)
	# six jointed legs: hip -> raised knee -> claw foot gripping hull
	for sd in [-1.0, 1.0]:
		for lk in 3:
			var gait = sin(time * (10.0 if latched else 26.0) + float(lk) * 2.1 + sd * 1.7)
			var hip = pos + fwd * (float(lk) - 1.0) * 7.0 * sc + side * sd * 5.0 * sc
			var knee = hip + side * sd * (11.0 if latched else 9.0) * sc + fwd * gait * 2.6 * sc - Vector2(0, 2.5 * sc)
			var foot = knee + side * sd * (7.0 if latched else 5.0) * sc - fwd * (5.0 - gait * 2.0) * sc
			ci.draw_polyline(PackedVector2Array([hip, knee, foot]), dark, 3.0 * sc, true)
			ci.draw_polyline(PackedVector2Array([hip, knee, foot]), steel, 1.4 * sc, true)
			ci.draw_circle(knee, 2.2 * sc, dark)
			ci.draw_circle(knee, 1.1 * sc, shell)
			# claw toes splayed on the hull when latched
			for toe in [-0.5, 0.0, 0.5]:
				ci.draw_line(foot, foot + (side * sd + fwd * toe).normalized() * 4.0 * sc, steel, 1.4 * sc, true)
	# wings: open + blurred in flight, folded cases when latched
	if not latched:
		for sd in [-1.0, 1.0]:
			var flap = sin(time * 60.0 + sd) * 0.35
			var wing = PackedVector2Array([pos + fwd * 2.0 * sc,
				pos - fwd * 12.0 * sc + side * sd * (15.0 + flap * 6.0) * sc,
				pos - fwd * 16.0 * sc + side * sd * 6.0 * sc])
			ci.draw_colored_polygon(wing, Color(0.85, 0.98, 1.0, 0.4))
			ci.draw_polyline(PackedVector2Array([wing[0], wing[1], wing[2]]), Color(0.9, 1.0, 1.0, 0.65), 1.2 * sc, true)
	# segmented abdomen: three armored plates, pulsing while chewing
	var abd = pos - fwd * (6.0 - bob * 0.4) * sc
	for seg in 3:
		var seg_c = abd - fwd * float(seg) * 6.5 * sc
		var seg_r = (8.5 - float(seg) * 1.7) * sc * (1.0 + chew * 0.05)
		ci.draw_colored_polygon(ellipse_pts(seg_c, seg_r, seg_r * 0.78, ang, 20),
			shell.darkened(0.14 * float(seg)))
		outline_pts(ci, ellipse_pts(seg_c, seg_r, seg_r * 0.78, ang, 20), dark, 1.8 * sc)
		ci.draw_arc(seg_c, seg_r * 0.72, ang - 1.1, ang + 1.1, 14, Color(1, 1, 1, 0.55), 1.6 * sc, true)
	# stinger / exhaust tip
	ci.draw_colored_polygon(PackedVector2Array([abd - fwd * 19.0 * sc,
		abd - fwd * 12.0 * sc + side * 3.4 * sc, abd - fwd * 12.0 * sc - side * 3.4 * sc]), dark)
	ci.draw_circle(abd - fwd * 18.0 * sc, 1.8 * sc, shell)
	# thorax + wing cases (elytra) with center seam and rivets
	var thorax = pos + fwd * (3.0 + bob) * sc
	ci.draw_colored_polygon(ellipse_pts(thorax, 9.5 * sc, 7.6 * sc, ang, 22), shell)
	outline_pts(ci, ellipse_pts(thorax, 9.5 * sc, 7.6 * sc, ang, 22), dark, 2.0 * sc)
	for sd in [-1.0, 1.0]:
		var case_c = thorax - fwd * 2.0 * sc + side * sd * 3.6 * sc
		ci.draw_colored_polygon(ellipse_pts(case_c, 8.0 * sc, 3.8 * sc, ang + sd * (0.12 if latched else 0.42), 18),
			shell.lightened(0.22))
		outline_pts(ci, ellipse_pts(case_c, 8.0 * sc, 3.8 * sc, ang + sd * (0.12 if latched else 0.42), 18), dark, 1.5 * sc)
		for rv in 3:
			ci.draw_circle(case_c + fwd * (float(rv) - 1.0) * 4.4 * sc, 1.0 * sc, dark)
	ci.draw_line(thorax - fwd * 8.0 * sc, thorax + fwd * 7.0 * sc, dark, 1.8 * sc, true)
	ci.draw_circle(thorax + fwd * 4.0 * sc - side * 3.0 * sc, 1.8 * sc, Color(1, 1, 1, 0.85))
	# head: armored dome, glowing compound eyes, antennae, mandibles
	var head = pos + fwd * (13.0 + bob) * sc
	ci.draw_colored_polygon(ellipse_pts(head, 6.4 * sc, 5.6 * sc, ang, 20), dark.lightened(0.3))
	outline_pts(ci, ellipse_pts(head, 6.4 * sc, 5.6 * sc, ang, 20), dark, 2.0 * sc)
	for sd in [-1.0, 1.0]:
		var eye = head + fwd * 3.2 * sc + side * sd * 3.4 * sc
		glow_disc(ci, eye, 6.5 * sc, Color(1.0, 0.35, 0.25), 0.7)
		ci.draw_circle(eye, 2.5 * sc, Color(1.0, 0.3, 0.22))
		ci.draw_circle(eye + Vector2(-0.8, -0.8) * sc, 1.0 * sc, Color.WHITE)
		ci.draw_circle(eye + fwd * 1.4 * sc + side * sd * 1.2 * sc, 0.9 * sc, Color(1.0, 0.75, 0.6))
		# curved antenna with sensor tip, waving
		var wave = sin(time * 9.0 + sd * 2.0 + pos.y * 0.04) * 2.4 * sc
		var a_base = head + fwd * 4.0 * sc + side * sd * 2.6 * sc
		var a_mid = a_base + fwd * 6.0 * sc + side * sd * (5.0 * sc + wave)
		var a_tip = a_mid + fwd * 4.0 * sc + side * sd * (3.0 * sc - wave)
		ci.draw_polyline(PackedVector2Array([a_base, a_mid, a_tip]), dark, 1.8 * sc, true)
		ci.draw_circle(a_tip, 1.9 * sc, shell)
		ci.draw_circle(a_tip, 0.9 * sc, Color.WHITE)
		# mandible: curved pincer that opens/closes chewing
		var open_amt = (0.55 + chew * 0.4) if latched else 0.8
		var m_base = head + fwd * 5.0 * sc + side * sd * 3.0 * sc
		var m_mid = m_base + fwd * 6.0 * sc + side * sd * 5.0 * sc * open_amt
		var m_tip = m_mid + fwd * 6.0 * sc - side * sd * 3.4 * sc * open_amt
		ci.draw_polyline(PackedVector2Array([m_base, m_mid, m_tip]), steel, 2.8 * sc, true)
		ci.draw_polyline(PackedVector2Array([m_base, m_mid, m_tip]), dark, 1.2 * sc, true)
		ci.draw_colored_polygon(PackedVector2Array([m_tip,
			m_tip - fwd * 4.0 * sc + side * sd * 2.0 * sc,
			m_tip - fwd * 4.0 * sc - side * sd * 1.0 * sc]), steel)
	if latched and quality == 0:
		# chew sparks at the mandible bite point
		var bite = head + fwd * 15.0 * sc
		for spi in 3:
			var sa = ang + sin(time * 31.0 + float(spi) * 2.4) * 0.9
			ci.draw_line(bite, bite + Vector2.from_angle(sa) * (4.0 + float(spi) * 2.0) * sc,
				Color(1.0, 0.85, 0.4, 0.9), 1.4 * sc, true)


func weapon_sprite(ci, name: String, pos: Vector2, rot: float, size: float,
		tint: Color = Color.WHITE) -> bool:
	# Painted weapon sprite centered at pos; head/nose points up in the
	# art, so callers pass heading + PI / 2. Returns false if missing.
	if not sprites.has(name):
		return false
	var tex = sprites[name]
	var ts = tex.get_size()
	var k = size / maxf(ts.x, ts.y)
	# Additive child carries shake-cam in its node position; the main
	# layer carries it in the draw transform. Compose, then restore.
	var base = Vector2.ZERO if ci == additive else shake_offset - cam
	ci.draw_set_transform(pos + base, rot, Vector2(k, k))
	ci.draw_texture(tex, -ts * 0.5, tint)
	ci.draw_set_transform(base, 0.0, Vector2.ONE)
	return true


func draw_weapon_bodies() -> void:
	# Ship-gun painted projectiles (solid, not additive-washed)
	for b in bullets:
		if str(b.get("gun", "")) != "" and str(b.get("gun", "")) != "glasswing" and float(b.get("delay", 0.0)) <= 0.0: # glasswing pulse is the beam segment itself, no crystal body
			var gspr2 = {"standard07": "proj_ember", "lancer": "proj_lance", "bastion": "proj_light",
				"wraith": "proj_void", "carrier": "proj_missile", "pyre": "proj_solar",
				"scavenger_ship": "proj_ballistic", "glasswing": "proj_prism"}.get(str(b.gun), "proj_ember")
			weapon_sprite(self, gspr2, b.pos, b.vel.angle() + PI / 2.0, ((72.0 if str(b.gun) == "bastion" else (54.0 if str(b.gun) == "lancer" else (16.0 if str(b.gun) == "scavenger_ship" else (36.0 if str(b.gun) == "carrier" else (34.0 if str(b.gun) == "pyre" else 54.0))))) + b.r * 5.0) * (1.3 if b.get("overheated", false) else 1.0), Color(1.35, 0.8, 0.5) if b.get("overheated", false) else Color.WHITE)
	# Solid painted weapon bodies in the NORMAL layer (Dec 25 audit):
	# additive glow washed dark art (Hullborer beetle, saw teeth, mine
	# and black-hole cores) out to blobs that did not match the icons.
	# Glows/arcs/rings stay in the additive FX layer above.
	# Flak proximity shells: painted armored airburst canister, solid.
	for b in bullets:
		if b.get("flak", false) and float(b.get("delay", 0.0)) <= 0.0:
			if not weapon_sprite(self, "weapon_flak", b.pos, b.vel.angle() + PI / 2.0, 82.0):
				draw_circle(b.pos, 7.0, Color(1.0, 0.72, 0.3))
	# Ion emitter crystal at the nose, like the icon.
	if ion_active():
		var idir = Vector2.from_angle(player.angle)
		weapon_sprite(self, "weapon_ion", player.pos + idir * 34.0,
			player.angle + PI / 2.0, 58.0)
	# Plasma Saw blades: steel toothed disc, cyan ring (icon match).
	if effective_level("saw") > 0:
		var sp = saw_params()
		for i in int(sp.count):
			var bp = saw_blade_pos(i, sp)
			var br = float(sp.blade_r) * (1.18 if player.dash_time > 0.0 else 1.0)
			var spin = time * (34.0 if player.dash_time > 0.0 else 22.0) + float(i) * 1.7
			if not weapon_sprite(self, "weapon_saw", bp, spin, br * 2.55):
				draw_circle(bp, br, Color(0.3, 0.72, 0.82))
	# Singularity Mines: purple accretion disc (icon match).
	for m in sing_mines:
		var fusing = float(m.fuse_t) >= 0.0
		var pulse = 1.0 + (0.12 * sin(time * 26.0) if fusing else 0.04 * sin(time * 3.0 + m.pos.x * 0.05))
		if not weapon_sprite(self, "weapon_singmine", m.pos, time * 1.6, 92.0 * pulse):
			draw_circle(m.pos, 13.0, Color(0.05, 0.01, 0.1))
	# Black Hole charge: painted vortex grows at the nose (Dec 25)
	var bh_frac = blackhole_charge_frac()
	if bh_frac > 0.0:
		var bh_cr = float(blackhole_params().core_r)
		var bh_nose = player.pos + Vector2.from_angle(player.angle) * (34.0 + bh_cr * lerpf(0.3, 1.0, bh_frac) * 0.4)
		weapon_sprite(self, "weapon_blackhole", bh_nose, time * lerpf(2.0, 7.0, bh_frac), bh_cr * 5.4 * lerpf(0.3, 1.0, bh_frac), Color(1, 1, 1, lerpf(0.45, 1.0, bh_frac)))
	# Black holes: violet spiral vortex, black center (icon match).
	for h in black_holes:
		if not on_screen(h.pos, 160.0):
			continue
		var cr = float(blackhole_params().core_r)
		weapon_sprite(self, "weapon_blackhole", h.pos,
			time * 3.2 + float(h.seed), cr * 5.4)
	# Chain Lightning orb at each struck node (blue arcs only; Tesla
	# arcs are purple and get no orb).
	for a in arcs:
		if a.color.b > 0.9 and a.color.r < 0.5:
			var alpha = clampf(a.life / a.max, 0.0, 1.0)
			weapon_sprite(self, "weapon_chain", a.to, time * 2.0, 46.0,
				Color(1, 1, 1, alpha))
	draw_hull_bugs()


func draw_hull_bugs() -> void:
	# Painted top-down robotic beetle matching the description icon:
	# dark rust segmented shell, orange eyes, claw arms. Drawn SOLID
	# in the normal layer at readable size (Dec 25: the swarm did not
	# look like the picture — additive glow + 40px icon was the cause).
	for b in hull_bugs:
		if not on_screen(b.pos, 70.0):
			continue
		var latched = str(b.state) != "fly"
		var heading: float
		if latched:
			# Head into the hull it is chewing, tilted by crawl drift.
			heading = float(b.angle) + PI + float(b.get("crawl", 0.0)) * 0.35
		elif b.vel.length() > 10.0:
			heading = b.vel.angle()
		else:
			heading = float(b.angle)
		var chew = 1.0 + (0.05 * sin(time * 22.0 + b.pos.x * 0.05) if latched else 0.0)
		# Dec 25: beetles ~45% smaller (Christopher: too big), still readable
		var size = (36.0 if bool(b.get("boss", false)) else 31.0) * chew
		var tint = Color(0.65, 0.9, 1.1) if bool(b.get("freeze", false)) else (Color(1.25, 1.05, 0.7) if bool(b.get("judge", false)) else Color.WHITE)
		if not weapon_sprite(self, "weapon_hullborer", b.pos,
				heading + PI / 2.0, size, tint):
			draw_bug_body(self, b.pos, heading, 0.72,
				bool(b.get("freeze", false)), bool(b.get("judge", false)), latched)
		if latched and quality == 0:
			var bite = b.pos + Vector2.from_angle(heading) * size * 0.42
			for spi in 3:
				var sa = heading + sin(time * 31.0 + float(spi) * 2.4) * 0.9
				draw_line(bite, bite + Vector2.from_angle(sa) * (4.0 + float(spi) * 2.0),
					Color(1.0, 0.85, 0.4, 0.9), 1.4, true)


func icon_poly(center: Vector2, sc: float, pts: Array, fill: Color, w: float = 2.4) -> void:
	# shaded icon shape: gradient fill, inner facet, highlight edge —
	# every upgrade icon reads as finished art, not a flat silhouette
	var out = PackedVector2Array()
	for p in pts:
		out.append(center + p * sc)
	var solid = Color(fill.r, fill.g, fill.b, maxf(fill.a, 0.92))
	var ymin = out[0].y
	var ymax = out[0].y
	for p in out:
		ymin = minf(ymin, p.y)
		ymax = maxf(ymax, p.y)
	grad_poly(self, out, solid.lightened(0.34), solid.darkened(0.4), ymin, ymax,
		w * sc if sc < 1.0 else w, INK)
	if out.size() >= 3:
		draw_colored_polygon(sc_scaled(out, 0.62, Vector2(-1.5, -2.5) * sc),
			Color(solid.lightened(0.3), 0.75))
		var ctr = sc_centroid(out)
		for i in out.size():
			if i % 2 == 0:
				draw_line(ctr, out[i], Color(0, 0, 0, 0.2), 1.2, true)


func icon_line(center: Vector2, sc: float, a: Vector2, b: Vector2, col: Color, w: float = 3.0) -> void:
	draw_line(center + a * sc, center + b * sc, col, w * sc, true)


func draw_upgrade_icon(id: String, center: Vector2, sc: float) -> void:
	# Painted icon (Dec 24 art SOP); procedural glyphs below are fallback
	# for Ascension/Triple/hybrid ids without a painted emblem.
	var alias = {"fuse": "pickup_reactor", "overclock": "icon_rapid",
		"ascend_weapon": "emblem_weapons", "ascend_accessory": "emblem_accessories",
		"ascend_triple": "fragment", "surge": "fragment",
		"salvage": "pickup_shard", "repair": "pickup_medkit",
		"tempestbeam": "icon_ion", "stormfield": "icon_tesla",
		"homingsun": "icon_railgun", "clustersun": "icon_flak",
		"skyfallswarm": "icon_hullborer", "razorstorm": "icon_saw",
		"judgementstorm": "icon_chain", "minefield": "icon_singmines",
		"grinderfield": "icon_saw", "lanceofdawn": "icon_ion",
		"twinsing": "icon_blackhole", "cryostorm": "icon_subzero",
		"glasscannon": "icon_crit", "harvestfield": "icon_magnet",
		"pinball": "icon_afterburner", "carrier": "icon_drone",
		"overdrive": "icon_rapid", "slipstream": "icon_dash",
		"hive": "icon_drone", "bulletstorm": "icon_afterburner",
		"clusterrounds": "icon_detonator", "phaseassassin": "icon_dash",
		"tractorwing": "icon_magnet", "shockwave": "icon_repulser",
		"zeus": "icon_tesla", "solar": "icon_railgun",
		"horizon": "icon_blackhole", "skyfall": "icon_hullborer",
		"abszero": "icon_subzero", "glassstar": "icon_crit",
		"slipstreamsov": "icon_dash", "carriongod": "icon_scavenger",
		"swarmsovereign": "icon_drone", "bloodengine": "icon_detonator", "frozensing": "icon_blackhole", "staticbrood2": "icon_saw",
		"blastwave": "icon_repulser", "thornharvest": "icon_repulser", "frozenhorizon": "icon_subzero", "corrosionbarrage": "icon_acidbomb", "meltingbrood": "icon_acidbomb", "meltdown": "icon_acidbomb",
		"grindercat": "icon_saw", "staticswarm": "icon_chain", "thornsov": "icon_repulser"
		}.get(id, "icon_" + id)
	if sprites.has(alias):
		var tex = sprites[alias]
		var ts = tex.get_size()
		var k = 74.0 * sc / maxf(ts.x, ts.y)
		draw_texture_rect(tex, Rect2(center - ts * k * 0.5, ts * k), false)
		return
	match id:
		"rapid":
			for i in 3:
				var x = -22.0 + i * 22.0
				icon_poly(center, sc, [Vector2(x, -26), Vector2(x + 14, 18), Vector2(x - 14, 18)], GOLD)
		"split", "swarm", "skyfallswarm":
			for i in 5:
				var a = -PI / 2 + (float(i) - 2.0) * 0.42
				icon_line(center, sc, Vector2(0, 22), Vector2.from_angle(a) * 34.0 + Vector2(0, 8), CYAN, 4.0)
			draw_circle(center + Vector2(0, 22) * sc, 8.0 * sc, Color.WHITE)
			outline_pts(self, ellipse_pts(center + Vector2(0, 22) * sc, 8 * sc, 8 * sc, 0, 18), INK, 2.0)
		"afterburner", "pinball", "bulletstorm":
			icon_line(center, sc, Vector2(-34, -30), Vector2(-34, 30), Color(0.6, 0.65, 0.8), 3.0)
			icon_line(center, sc, Vector2(34, -30), Vector2(34, 30), Color(0.6, 0.65, 0.8), 3.0)
			var zig = PackedVector2Array()
			for p in [Vector2(-28, 22), Vector2(-6, -18), Vector2(14, 10), Vector2(28, -24)]:
				zig.append(center + p * sc)
			draw_polyline(zig, GOLD, 4.5 * sc, true)
			for p in [Vector2(-28, 22), Vector2(-6, -18), Vector2(14, 10), Vector2(28, -24)]:
				draw_circle(center + p * sc, 5.0 * sc, Color.WHITE)
		"damage", "godslug":
			ink_poly(self, ellipse_pts(center, 30 * sc, 13 * sc, -0.5, 28), ORANGE, 2.6)
			ink_poly(self, ellipse_pts(center + Vector2(-8, -6) * sc, 14 * sc, 5 * sc, -0.5, 20), Color(1, 1, 1, 0.8), 0.0)
		"explosive", "supernova":
			ink_poly(self, star_pts(center, 34 * sc, 15 * sc, 8, time * 0.4), ORANGE, 2.6)
			draw_circle(center, 13.0 * sc, GOLD)
			draw_circle(center, 6.0 * sc, Color.WHITE)
		"pierce", "railstorm":
			icon_poly(center, sc, [Vector2(0, -36), Vector2(7, 10), Vector2(0, 30), Vector2(-7, 10)], GREEN)
			icon_poly(center, sc, [Vector2(0, -36), Vector2(4, -14), Vector2(-4, -14)], Color.WHITE, 1.6)
			for i in 2:
				var y = -2.0 + i * 18.0
				draw_arc(center + Vector2(0, y) * sc, 15.0 * sc, 0, TAU, 28, MAGENTA, 3.0 * sc, true)
			if id == "railstorm":
				icon_line(center, sc, Vector2(-30, 28), Vector2(-8, -30), GREEN, 4.0)
				icon_line(center, sc, Vector2(30, 28), Vector2(8, -30), GREEN, 4.0)
		"chain", "stormnova", "ionstorm", "tempestbeam", "judgementstorm":
			if id == "stormnova":
				draw_arc(center, 34.0 * sc, 0, TAU, 40, ORANGE, 4.0 * sc, true)
			if id == "ionstorm" or id == "tempestbeam":
				draw_arc(center, 34.0 * sc, 0, TAU, 40, CYAN, 4.0 * sc, true)
			icon_poly(center, sc, [Vector2(8, -30), Vector2(-14, 4), Vector2(-2, 4), Vector2(-10, 30), Vector2(16, -6), Vector2(3, -6)], PURPLE)
		"drone", "carrier", "hive", "swarmsovereign":
			var orbit = ellipse_pts(center, 36 * sc, 20 * sc, -0.4, 40)
			for i in range(0, 40, 4):
				draw_line(orbit[i], orbit[(i + 2) % 40], GREEN, 2.4 * sc, true)
			icon_poly(center, sc, [Vector2(0, -16), Vector2(12, 12), Vector2(0, 6), Vector2(-12, 12)], Color(0.92, 1.0, 0.95))
			draw_circle(center + Vector2(30, -12) * sc, 6.0 * sc, GREEN)
			if id != "drone":
				draw_circle(center + Vector2(-30, 12) * sc, 6.0 * sc, GREEN)
				draw_circle(center + Vector2(0, 24) * sc, 6.0 * sc, GOLD)
		"speed":
			for i in 4:
				var y = -18.0 + i * 12.0
				icon_line(center, sc, Vector2(-34, y), Vector2(-6, y), CYAN, 4.0)
			icon_poly(center + Vector2(12, 0) * sc, sc, [Vector2(22, 0), Vector2(-10, -13), Vector2(-4, 0), Vector2(-10, 13)], Color.WHITE)
		"magnet", "tractorwing", "harvestfield", "singularity":
			if id == "singularity":
				draw_circle(center, 16.0 * sc, Color(0.05, 0.01, 0.1))
				var acc = ellipse_pts(center, 34 * sc, 12 * sc, 0.3, 36)
				acc.append(acc[0])
				draw_polyline(acc, PURPLE, 3.5 * sc, true)
			else:
				draw_arc(center + Vector2(0, -6) * sc, 22.0 * sc, PI, TAU, 28, RED, 13.0 * sc, true)
				icon_line(center, sc, Vector2(-22, -6), Vector2(-22, 24), RED, 13.0)
				icon_line(center, sc, Vector2(22, -6), Vector2(22, 24), RED, 13.0)
				icon_line(center, sc, Vector2(-22, 14), Vector2(-22, 26), Color(0.9, 0.93, 0.96), 13.0)
				icon_line(center, sc, Vector2(22, 14), Vector2(22, 26), Color(0.9, 0.93, 0.96), 13.0)
		"repulser", "shockwave":
			# finished icon: shaded shield plate inside expanding shock rings
			for ring_i in 3:
				draw_arc(center, (16.0 + float(ring_i) * 9.0) * sc, -2.5, 0.6, 28, Color(CYAN, 0.9 - float(ring_i) * 0.25), 3.2 * sc, true)
				draw_arc(center, (16.0 + float(ring_i) * 9.0) * sc, PI - 2.5, PI + 0.6, 28, Color(CYAN, 0.9 - float(ring_i) * 0.25), 3.2 * sc, true)
			icon_poly(center, sc, [Vector2(0, -24), Vector2(17, -16), Vector2(17, 6), Vector2(0, 26), Vector2(-17, 6), Vector2(-17, -16)], Color(0.2, 0.65, 0.85))
			icon_poly(center, sc, [Vector2(0, -15), Vector2(9, -9), Vector2(9, 4), Vector2(0, 16), Vector2(-9, 4), Vector2(-9, -9)], Color(0.75, 0.97, 1.0), 1.6)
			draw_circle(center + Vector2(0, -2) * sc, 4.5 * sc, Color.WHITE)
		"dash", "slipstream", "phaseassassin", "slipstreamsov":
			for i in 3:
				var x = -26.0 + i * 24.0
				icon_line(center, sc, Vector2(x, -22), Vector2(x + 16, 0), CYAN, 6.0)
				icon_line(center, sc, Vector2(x + 16, 0), Vector2(x, 22), CYAN, 6.0)
		"crit", "executioner", "glasscannon", "glassstar":
			ink_poly(self, star_pts(center, 31 * sc, 13 * sc, 5, -PI / 2), GOLD if id == "crit" else RED, 2.6)
			draw_circle(center, 7.0 * sc, RED if id == "crit" else GOLD)
			if id == "executioner":
				text_ink("5x", center + Vector2(-20, 34) * sc, int(22 * sc), Color.WHITE, 4, HORIZONTAL_ALIGNMENT_CENTER, 40.0 * sc)
		"heal":
			icon_poly(center, sc, [Vector2(-8, -28), Vector2(8, -28), Vector2(8, -8), Vector2(28, -8), Vector2(28, 8),
				Vector2(8, 8), Vector2(8, 28), Vector2(-8, 28), Vector2(-8, 8), Vector2(-28, 8), Vector2(-28, -8), Vector2(-8, -8)], GREEN)
		"ion", "lanceofdawn":
			icon_line(center, sc, Vector2(0, 30), Vector2(0, -30), Color(0.0, 0.55, 1.0, 0.5), 20.0)
			icon_line(center, sc, Vector2(0, 30), Vector2(0, -30), CYAN, 10.0)
			icon_line(center, sc, Vector2(0, 30), Vector2(0, -30), Color.WHITE, 4.0)
			glow_disc(self, center + Vector2(0, -30) * sc, 20.0 * sc, CYAN, 0.7)
			glow_disc(self, center + Vector2(0, 30) * sc, 16.0 * sc, CYAN, 0.7)
		"railgun":
			icon_line(center, sc, Vector2(-26, 30), Vector2(26, -30), Color(0.6, 0.65, 0.8), 5.0)
			icon_line(center, sc, Vector2(-18, 34), Vector2(34, -18), Color(0.6, 0.65, 0.8), 5.0)
			ink_poly(self, ellipse_pts(center + Vector2(8, -8) * sc, 22 * sc, 8 * sc, -PI / 4, 24), ICE, 2.4)
			draw_circle(center + Vector2(26, -26) * sc, 5.0 * sc, Color.WHITE)
		"seeker", "homingsun":
			icon_poly(center, sc, [Vector2(0, -34), Vector2(10, -8), Vector2(20, 16), Vector2(8, 12), Vector2(8, 28),
				Vector2(-8, 28), Vector2(-8, 12), Vector2(-20, 16), Vector2(-10, -8)], Color(0.92, 0.93, 0.96))
			icon_poly(center, sc, [Vector2(0, -34), Vector2(7, -16), Vector2(-7, -16)], ORANGE, 1.8)
			draw_circle(center, 6.0 * sc, CYAN)
			icon_poly(center, sc, [Vector2(-7, 28), Vector2(0, 40), Vector2(7, 28)], AMBER, 1.6)
		"gravity":
			for arm in 3:
				var pts = PackedVector2Array()
				for i in 12:
					var t = float(i) / 11.0
					var a = float(arm) * TAU / 3.0 + t * 4.2
					var rr = 34.0 * (1.0 - t * 0.85) * sc
					pts.append(center + Vector2(cos(a) * rr, sin(a) * rr * 0.78))
				draw_polyline(pts, PURPLE, 3.4 * sc, true)
			draw_circle(center, 9.0 * sc, Color(0.05, 0.01, 0.1))
			outline_pts(self, ellipse_pts(center, 9 * sc, 9 * sc, 0, 20), PURPLE, 2.0)
		"tesla", "stormfield":
			draw_arc(center, 32.0 * sc, 0, TAU, 44, Color(CYAN, 0.75), 3.0 * sc, true)
			icon_poly(center, sc, [Vector2(0, -27), Vector2(23, -14), Vector2(23, 14), Vector2(0, 27), Vector2(-23, 14), Vector2(-23, -14)], Color(0.14, 0.4, 0.52), 2.0)
			icon_poly(center, sc, [Vector2(6, -22), Vector2(-10, 3), Vector2(-1, 3), Vector2(-7, 22), Vector2(12, -4), Vector2(2, -4)], ICE)
			draw_circle(center, 4.0 * sc, Color.WHITE)
		"torpedo":
			ink_poly(self, ellipse_pts(center, 30 * sc, 14 * sc, -0.4, 28), AMBER, 2.6)
			icon_poly(center + Vector2(-24, 10) * sc, sc, [Vector2(0, 0), Vector2(-14, -12), Vector2(-8, 6), Vector2(-16, 14)], ORANGE, 2.0)
			draw_circle(center + Vector2(16, -7) * sc, 6.0 * sc, RED)
		"zeus":
			draw_arc(center, 34.0 * sc, 0, TAU, 44, Color(0.85, 0.9, 1.0), 3.5 * sc, true)
			icon_poly(center, sc, [Vector2(10, -34), Vector2(-16, 6), Vector2(-2, 6), Vector2(-12, 34), Vector2(20, -8), Vector2(4, -8)], Color(0.92, 0.85, 1.0))
			ink_poly(self, star_pts(center + Vector2(24, -24) * sc, 11 * sc, 5 * sc, 4, time * 0.8), GOLD, 1.6)
		"solar", "clustersun":
			glow_disc(self, center, 38.0 * sc, Color(1.0, 0.8, 0.35), 0.9)
			draw_circle(center, 20.0 * sc, Color(1.0, 0.82, 0.4))
			draw_circle(center, 11.0 * sc, Color.WHITE)
			for i in 8:
				var a = TAU * float(i) / 8.0 + time * 0.7
				icon_line(center, sc, Vector2.from_angle(a) * 24.0, Vector2.from_angle(a) * 36.0, GOLD, 3.5)
		"horizon":
			draw_circle(center, 15.0 * sc, Color(0.03, 0.0, 0.08))
			for ring_i in 3:
				var acc = ellipse_pts(center, (34.0 - ring_i * 6.0) * sc, (13.0 - ring_i * 2.0) * sc, -0.35 + ring_i * 0.3, 40)
				acc.append(acc[0])
				draw_polyline(acc, Color(0.78, 0.57, 1.0) if ring_i == 0 else GOLD, 3.0 * sc, true)
		"fuse", "ascend_triple", "ascend_weapon", "ascend_accessory":
			draw_circle(center + Vector2(-16, 0) * sc, 17.0 * sc, Color(0.16, 0.62, 0.78))
			draw_circle(center + Vector2(-21, -5) * sc, 10.0 * sc, Color(0.45, 0.9, 1.0))
			draw_circle(center + Vector2(16, 0) * sc, 17.0 * sc, Color(0.78, 0.22, 0.58))
			draw_circle(center + Vector2(11, -5) * sc, 10.0 * sc, Color(1.0, 0.55, 0.85))
			outline_pts(self, ellipse_pts(center + Vector2(-16, 0) * sc, 17 * sc, 17 * sc, 0, 28), CYAN, 2.6)
			outline_pts(self, ellipse_pts(center + Vector2(16, 0) * sc, 17 * sc, 17 * sc, 0, 28), MAGENTA, 2.6)
			ink_poly(self, star_pts(center, 13 * sc, 6 * sc, 4, time * 0.8), GOLD if id.begins_with("ascend") else Color.WHITE, 1.8)
		"overclock":
			ink_poly(self, star_pts(center, 36 * sc, 16 * sc, 8, time * 0.6), ORANGE, 2.6)
			icon_poly(center, sc, [Vector2(8, -26), Vector2(-14, 4), Vector2(-2, 4), Vector2(-10, 28), Vector2(16, -6), Vector2(3, -6)], Color.WHITE)
		"reactor", "fission", "surge":
			draw_circle(center, 24.0 * sc, Color(0.16, 0.06, 0.26))
			draw_arc(center, 24.0 * sc, 0, TAU, 36, PURPLE, 3.5 * sc, true)
			for i in 3:
				var a = TAU * float(i) / 3.0 + 0.5
				var orb = ellipse_pts(center, 32 * sc, 12 * sc, a, 36)
				orb.append(orb[0])
				draw_polyline(orb, Color(PURPLE, 0.8), 2.2 * sc, true)
			draw_circle(center, 7.0 * sc, GOLD)
		"targeting":
			draw_arc(center, 26.0 * sc, 0, TAU, 40, RED, 3.5 * sc, true)
			draw_arc(center, 13.0 * sc, 0, TAU, 32, RED, 2.6 * sc, true)
			for a in [0.0, PI / 2, PI, PI * 1.5]:
				icon_line(center, sc, Vector2.from_angle(a) * 18.0, Vector2.from_angle(a) * 36.0, RED, 4.0)
			draw_circle(center, 4.0 * sc, Color.WHITE)
		"tempest":
			draw_arc(center, 34.0 * sc, time * 1.6, time * 1.6 + PI * 1.5, 40, PURPLE, 4.0 * sc, true)
			draw_arc(center, 34.0 * sc, time * 1.6 + PI, time * 1.6 + PI * 2.5, 40, Color(0.88, 0.78, 1.0), 4.0 * sc, true)
			icon_poly(center, sc, [Vector2(9, -30), Vector2(-15, 5), Vector2(-2, 5), Vector2(-11, 30), Vector2(17, -7), Vector2(3, -7)], Color(0.92, 0.85, 1.0))
			for i in 3:
				var x2 = -20.0 + i * 20.0
				icon_poly(center + Vector2(x2, 30) * sc, sc * 0.55, [Vector2(0, -12), Vector2(9, 10), Vector2(-9, 10)], GOLD)
		"overdrive":
			draw_arc(center, 30.0 * sc, PI * 0.75, PI * 2.25, 40, Color(0.45, 0.5, 0.65), 6.0 * sc, true)
			draw_arc(center, 30.0 * sc, PI * 0.75, PI * 0.75 + PI * 1.5 * (0.55 + 0.4 * sin(time * 3.0)), 40, ORANGE, 6.0 * sc, true)
			ink_poly(self, ellipse_pts(center + Vector2(0, 4) * sc, 24 * sc, 10 * sc, -0.5, 28), ORANGE, 2.6)
			icon_poly(center, sc, [Vector2(6, -24), Vector2(-11, 2), Vector2(-1, 2), Vector2(-7, 22), Vector2(12, -5), Vector2(2, -5)], Color.WHITE, 1.6)
		"flak", "clustercat", "minefield":
			ink_poly(self, star_pts(center + Vector2(0, -6) * sc, 26 * sc, 11 * sc, 8, time * 0.5), ORANGE, 2.4)
			draw_circle(center + Vector2(0, -6) * sc, 9.0 * sc, GOLD)
			for i in 5:
				var a = PI * 0.15 + float(i) * PI * 0.175
				icon_line(center, sc, Vector2(0, 26), Vector2.from_angle(a + PI) * -30.0 + Vector2(0, 10), Color(1.0, 0.82, 0.4), 3.0)
			if id == "clustercat" or id == "minefield":
				for p in [Vector2(-26, 22), Vector2(0, 30), Vector2(26, 22)]:
					draw_circle(center + p * sc, 6.0 * sc, GOLD)
		"saw", "buzzsaw", "razorstorm", "grinderfield":
			draw_arc(center, 32.0 * sc, 0, TAU, 40, Color(0.22, 1.0, 0.6, 0.5), 2.4 * sc, true)
			ink_poly(self, star_pts(center, 24 * sc, 15 * sc, 9, time * 2.2), Color(0.75, 1.0, 0.85), 2.4)
			draw_circle(center, 7.0 * sc, Color(0.22, 1.0, 0.6))
			if id == "buzzsaw" or id == "razorstorm" or id == "grinderfield":
				draw_circle(center + Vector2(30, -18) * sc, 8.0 * sc, Color(0.75, 1.0, 0.85))
				draw_circle(center + Vector2(-30, 18) * sc, 8.0 * sc, Color(0.75, 1.0, 0.85))
		"singmines", "fortress":
			draw_circle(center, 15.0 * sc, Color(0.05, 0.01, 0.1))
			draw_arc(center, 15.0 * sc, 0, TAU, 32, PURPLE, 3.2 * sc, true)
			var acc2 = ellipse_pts(center, 33 * sc, 12 * sc, 0.35, 36)
			acc2.append(acc2[0])
			draw_polyline(acc2, Color(0.91, 0.84, 1.0), 2.6 * sc, true)
			if id == "fortress":
				icon_poly(center, sc, [Vector2(0, -34), Vector2(26, -22), Vector2(20, 24), Vector2(0, 34), Vector2(-20, 24), Vector2(-26, -22)], Color(0.42, 0.5, 0.63), 2.4)
		"hullborer", "judgement", "skyfall":
			# finished bug icon: segmented shell, legs, mandibles, eye glow
			for side in [-1.0, 1.0]:
				for lk in 3:
					var ly = -14.0 + float(lk) * 14.0
					icon_line(center, sc, Vector2(side * 10.0, ly), Vector2(side * 30.0, ly - 8.0), Color(0.25, 0.55, 0.25), 4.0)
					icon_line(center, sc, Vector2(side * 30.0, ly - 8.0), Vector2(side * 34.0, ly + 6.0), Color(0.25, 0.55, 0.25), 3.4)
			ink_poly(self, ellipse_pts(center, 17 * sc, 27 * sc, 0, 28), Color(0.32, 0.72, 0.3), 2.6)
			ink_poly(self, ellipse_pts(center + Vector2(-4, -6) * sc, 10 * sc, 18 * sc, 0, 24), Color(0.55, 0.95, 0.42), 0.0)
			for sy in [-12.0, 0.0, 12.0]:
				icon_line(center, sc, Vector2(-14, sy), Vector2(14, sy), Color(0.12, 0.34, 0.14), 3.0)
			icon_line(center, sc, Vector2(0, -26), Vector2(0, 26), Color(0.12, 0.34, 0.14), 3.0)
			draw_circle(center + Vector2(0, -30) * sc, 10.0 * sc, Color(0.2, 0.5, 0.22))
			icon_line(center, sc, Vector2(-6, -38), Vector2(-14, -46), GOLD, 3.4)
			icon_line(center, sc, Vector2(6, -38), Vector2(14, -46), GOLD, 3.4)
			draw_circle(center + Vector2(-4, -32) * sc, 2.8 * sc, Color(1.0, 0.85, 0.3))
			draw_circle(center + Vector2(4, -32) * sc, 2.8 * sc, Color(1.0, 0.85, 0.3))
			if id == "skyfall":
				draw_circle(center + Vector2(-28, -28) * sc, 6.0 * sc, Color(0.55, 0.95, 0.42))
				draw_circle(center + Vector2(28, -28) * sc, 6.0 * sc, Color(0.55, 0.95, 0.42))
		"scavenger", "harvestfield", "carriongod":
			icon_poly(center, sc, [Vector2(-8, -28), Vector2(8, -28), Vector2(8, -8), Vector2(28, -8), Vector2(28, 8),
				Vector2(8, 8), Vector2(8, 28), Vector2(-8, 28), Vector2(-8, 8), Vector2(-28, 8), Vector2(-28, -8), Vector2(-8, -8)], GREEN if id == "scavenger" else Color(1.0, 0.36, 0.88))
			draw_arc(center, 34.0 * sc, time, time + PI * 1.4, 32, GOLD, 3.0 * sc, true)
		"detonator", "chainreaction", "clusterrounds", "bloodengine":
			ink_poly(self, star_pts(center, 32 * sc, 14 * sc, 8, time * 0.6), RED, 2.6)
			draw_circle(center, 11.0 * sc, ORANGE)
			draw_circle(center, 5.0 * sc, Color.WHITE)
			if id == "chainreaction" or id == "clusterrounds" or id == "bloodengine":
				icon_poly(center + Vector2(22, -22) * sc, sc * 0.6, [Vector2(6, -20), Vector2(-10, 3), Vector2(-1, 3), Vector2(-7, 22), Vector2(12, -4), Vector2(2, -4)], PURPLE)
		"subzero", "cryostorm":
			if id == "cryostorm":
				draw_arc(center, 34.0 * sc, 0, TAU, 44, Color(CYAN, 0.8), 3.2 * sc, true)
			for i in 6:
				var a = -PI / 2 + TAU * float(i) / 6.0
				icon_line(center, sc, Vector2.ZERO, Vector2.from_angle(a) * 31.0, ICE, 4.2)
				icon_line(center + Vector2.from_angle(a) * 20.0 * sc, sc, Vector2.from_angle(a + 2.5) * 10.0, Vector2.ZERO, Color.WHITE, 2.6)
				icon_line(center + Vector2.from_angle(a) * 20.0 * sc, sc, Vector2.from_angle(a - 2.5) * 10.0, Vector2.ZERO, Color.WHITE, 2.6)
			icon_poly(center, sc, [Vector2(0, -13), Vector2(11, 0), Vector2(0, 13), Vector2(-11, 0)], Color(0.78, 0.98, 1.0), 2.0)
			draw_circle(center, 4.5 * sc, Color.WHITE)
		"blackhole", "twinsing":
			# finished icon: black core, accretion rings, debris spiral
			glow_disc(self, center, 36.0 * sc, PURPLE, 0.75)
			for ring_i in 3:
				var acc3 = ellipse_pts(center, (36.0 - ring_i * 6.0) * sc, (13.0 - ring_i * 2.0) * sc, -0.35 + ring_i * 0.45, 40)
				acc3.append(acc3[0])
				draw_polyline(acc3, GOLD if ring_i == 1 else Color(0.78, 0.57, 1.0), 3.2 * sc, true)
			draw_circle(center, 15.0 * sc, Color(0.02, 0.0, 0.05))
			draw_arc(center, 15.0 * sc, 0, TAU, 36, Color(0.91, 0.84, 1.0), 2.6 * sc, true)
			for dk in 6:
				var da = time * 2.4 + TAU * float(dk) / 6.0
				draw_circle(center + Vector2(cos(da) * 27.0, sin(da) * 11.0) * sc, 2.6 * sc, Color.WHITE)
			if id == "twinsing":
				draw_circle(center + Vector2(28, 24) * sc, 7.0 * sc, Color(0.02, 0.0, 0.05))
				draw_arc(center + Vector2(28, 24) * sc, 7.0 * sc, 0, TAU, 24, PURPLE, 2.2 * sc, true)
		"abszero":
			draw_arc(center, 32.0 * sc, 0, TAU, 44, Color(0.68, 0.97, 1.0), 3.2 * sc, true)
			for i in 6:
				var a = TAU * float(i) / 6.0
				icon_line(center, sc, Vector2.ZERO, Vector2.from_angle(a) * 28.0, ICE, 3.4)
				icon_line(center + Vector2.from_angle(a) * 20.0 * sc, sc, Vector2(-6, -6), Vector2(6, 6), ICE, 2.4)
			draw_circle(center, 5.0 * sc, Color.WHITE)
		_:
			draw_circle(center, 22.0 * sc, GOLD)
			outline_pts(self, ellipse_pts(center, 22 * sc, 22 * sc, 0, 28), INK, 2.6)
			draw_circle(center + Vector2(-7, -7) * sc, 6.0 * sc, Color(1, 1, 1, 0.8))



# --- Upgrade screens: signature chrome (Dec 24 stylize pass) -------------
func upgrade_rarity(u: Dictionary, lvl: int) -> Array:
	# [label, color] tier coding: new / level / Ascended / Triple / hybrid
	if u.cat == "TRIPLE":
		return ["★★★ TRIPLE", Color(1.0, 0.9, 0.45)]
	if u.cat == "ASCENSION" or u.id.begins_with("asc:"):
		return ["★ ASCENDED", GOLD]
	if u.cat == "FUSION" or u.id.begins_with("fused:"):
		return ["◆ SUPERWEAPON", PURPLE]
	if u.cat == "OVERCLOCK":
		return ["▲ OVERCLOCK", ORANGE]
	if u.cat == "SURGE":
		return ["✦ SURGE", MAGENTA]
	if u.id == "salvage":
		return ["◆ POWER SHARDS", GOLD]
	if lvl <= 0:
		return ["✦ NEW", Color(0.55, 1.0, 0.75)]
	return ["▲ LEVEL UP", CYAN if u.cat == "WEAPON" else GREEN]


func upgrade_gain_text(u: Dictionary, lvl: int) -> String:
	if u.id == "salvage":
		return "▲ +◆ POWER SHARDS · REPAIR · SCORE"
	if u.id.begins_with("asc:"):
		var aid = u.id.trim_prefix("asc:")
		return "▲ TIER " + ROMAN[clampi(lvl, 0, ROMAN.size() - 1)] + " → " + ROMAN[clampi(lvl + 1, 0, ROMAN.size() - 1)] + " · +DMG +RATE +CRIT"
	if u.cat == "TRIPLE":
		return "▲ CONSUMES 3 · RUN-DEFINING"
	if u.cat == "ASCENSION":
		return "▲ CONSUMES PAIR · ONE SLOT"
	if u.cat == "FUSION":
		return "▲ MERGE 2 LV3+ · FREES SLOT"
	if u.cat == "OVERCLOCK":
		return "▲ +1 TIER · SACRIFICE 1"
	if u.cat == "SURGE":
		return "▲ RANDOM LEVELS ×1-5"
	if lvl <= 0:
		return "▲ NEW POWER · LV1"
	return "▲ LV%d → LV%d" % [lvl, lvl + 1]


func draw_upgrade_pips(c: Vector2, lvl: int, total: int, col: Color) -> void:
	if total <= 0:
		return
	var x0 = c.x - float(total - 1) * 7.0
	for i in total:
		var pc = Vector2(x0 + float(i) * 14.0, c.y)
		var on = i < lvl
		var nxt = i == lvl
		if nxt:
			glow_disc(self, pc, 11.0, GOLD, 0.55 + 0.3 * sin(time * 6.0))
		draw_circle(pc, 4.6 if nxt else 4.0, GOLD if nxt else (col if on else Color(1, 1, 1, 0.16)))
		outline_pts(self, ellipse_pts(pc, 4.6, 4.6, 0, 14), Color(INK, 0.65), 1.0)


func draw_upgrade_header(title: String, sub: String, accent: Color) -> void:
	detail_vertical_jp(18.0, 120.0, "強化選択", Color(accent, 0.55))
	detail_vertical_jp(W - 30.0, 120.0, "契約更新", Color(GOLD, 0.5))
	detail_seal(Vector2(66, 58), 24.0)
	text_ink(title, Vector2(130, 62), 37, ICE, 7, HORIZONTAL_ALIGNMENT_CENTER, 700.0)
	detail_divider(76.0, 300.0, W - 300.0, accent)
	text(sub, Vector2(100, 96), 14, Color(0.78, 0.94, 1.0),
		HORIZONTAL_ALIGNMENT_CENTER, 760.0)


func upgrade_deal(i: int) -> float:
	# 0..1 staggered deal-in ease per card/row
	var t = clampf((time - upgrade_open_t - float(i) * 0.07) / 0.34, 0.0, 1.0)
	return 1.0 - pow(1.0 - t, 3.0)


func draw_upgrade() -> void:
	draw_menu_backdrop(0.9) # deep veil: frozen battle barely shows
	card_sel_visual = lerpf(card_sel_visual, float(card_sel), 0.32)
	if overclock_step > 0:
		draw_overclock_list()
		if overclock_options().size() <= 4:
			draw_loadout() # grid cards (5+) use the full height instead
		return
	var accent = PURPLE if reactor_mode else CYAN
	draw_upgrade_header("FUSION REACTOR" if reactor_mode else "CHOOSE AN UPGRADE",
		("Triple / Weapon Ascend / Accessory Ascend / Fuse / Overclock / Surge." if reactor_mode else "Base powers and superweapons cap LV3. Ascended I already beats LV3 — Ascended tiers cap at III."), accent)
	text(("D-pad + A to pick." if pad_active else ("Pick 1-6 or click." if reactor_mode else "Pick 1-3 or click.")), Vector2(0, 116), 13, Color(0.6, 0.78, 0.92))
	if not reactor_mode:
		for btn in [[reroll_rect(), "↻ REROLL ×" + str(rerolls) + (" (X)" if pad_active else " (R)"), rerolls > 0],
				[banish_rect(), "✕ BANISH ×" + str(banishes) + (" (Y)" if pad_active else " (B)"), banishes > 0]]:
			var br: Rect2 = btn[0]
			var bcol = CYAN if btn[2] else Color(1, 1, 1, 0.25)
			draw_card_frame(br, false, bcol, Color(0.04, 0.1, 0.22, 0.94) if btn[2] else Color(0.05, 0.05, 0.08, 0.7))
			text(btn[1], br.position + Vector2(0, 20), 13, Color.WHITE if btn[2] else Color(1, 1, 1, 0.4),
				HORIZONTAL_ALIGNMENT_CENTER, br.size.x)
	var mouse = get_global_mouse_position()
	for i in choices.size():
		var u: Dictionary = choices[i]
		var r = card_rect(i)
		var deal = upgrade_deal(i)
		r.position.y += (1.0 - deal) * 44.0
		var hover = r.has_point(mouse) or i == card_sel
		var lvl: int = effective_level(u.id)
		if u.id.begins_with("fused:"):
			lvl = int(fusions[int(u.id.trim_prefix("fused:"))].level)
		if u.id.begins_with("asc:"):
			lvl = int(upgrades.get(u.id.trim_prefix("asc:"), 0))
		var rar = upgrade_rarity(u, lvl)
		var cat_color: Color = rar[1]
		var fill = Color(0.04, 0.1, 0.22, 0.985)
		if u.cat == "PASSIVE":
			fill = Color(0.055, 0.18, 0.13, 0.95)
		elif u.cat == "TRIPLE":
			fill = Color(0.42, 0.3, 0.0, 0.97)
		elif u.cat == "ASCENSION":
			fill = Color(0.31, 0.22, 0.0, 0.96)
		elif u.cat == "OVERCLOCK":
			fill = Color(0.34, 0.13, 0.02, 0.96)
		elif u.cat == "FUSION":
			fill = Color(0.2, 0.08, 0.34, 0.96)
		elif u.cat == "SURGE":
			fill = Color(0.3, 0.05, 0.2, 0.96)
		if hover:
			r = r.grow(5.0)
			r.position.y -= 14.0
			glow_disc(self, r.get_center(), r.size.x * 0.66, cat_color, 0.3)
		else:
			r = r.grow(-2.0)
		draw_card_frame(r, hover, cat_color, fill)
		detail_panel_chrome(r, cat_color, "")
		detail_scanlines(r, 0.028 if hover else 0.016)
		# rarity banner strip
		ink_poly(self, rounded_pts(Rect2(r.position + Vector2(8, 8), Vector2(r.size.x - 16, 22)), 7.0),
			Color(cat_color, 0.2 if hover else 0.13), 1.2, Color(cat_color, 0.75))
		text(str(rar[0]) + "  ·  " + ("ACCESSORY" if u.cat == "PASSIVE" else u.cat),
			r.position + Vector2(0, 24), 12, cat_color, HORIZONTAL_ALIGNMENT_CENTER, r.size.x)
		if u.id.begins_with("asc:"):
			var aid4 = u.id.trim_prefix("asc:")
			text(asc_tier_label(aid4, lvl) + " → " + ROMAN[clampi(lvl, 0, ROMAN.size() - 1)] + " / " + ROMAN[asc_max_level(aid4) - 1],
				r.position + Vector2(0, 42), 13, GOLD, HORIZONTAL_ALIGNMENT_CENTER, r.size.x)
			draw_upgrade_pips(r.position + Vector2(r.size.x / 2, 50), lvl, asc_max_level(aid4), GOLD)
		elif lvl > 0 and u.cat in ["WEAPON", "PASSIVE", "FUSION"]:
			var tot = (HYBRID_OVERCLOCK_LEVEL if lvl >= HYBRID_OVERCLOCK_LEVEL else HYBRID_MAX_LEVEL) if u.cat == "FUSION" else 3
			text("LV %d / %d" % [lvl, tot], r.position + Vector2(0, 42), 13, GOLD, HORIZONTAL_ALIGNMENT_CENTER, r.size.x)
			draw_upgrade_pips(r.position + Vector2(r.size.x / 2, 50), lvl, tot, cat_color)
		elif lvl <= 0 and u.cat in ["WEAPON", "PASSIVE"]:
			draw_upgrade_pips(r.position + Vector2(r.size.x / 2, 46), 0, 3, cat_color)
		# icon medallion: glow ring, rotating dashed arc, reticle when selected
		var med = r.position + Vector2(r.size.x / 2, 88)
		glow_disc(self, med, 48.0, cat_color, 0.5 if hover else 0.3)
		draw_circle(med, 38.0, Color(0.02, 0.04, 0.1, 0.85))
		draw_arc(med, 38.0, 0, TAU, 44, Color(cat_color, 0.8), 2.2, true)
		for k in 6:
			var a0 = time * (0.9 if hover else 0.4) + TAU * float(k) / 6.0
			draw_arc(med, 43.0, a0, a0 + 0.55, 10, Color(GOLD, 0.75 if hover else 0.4), 2.4, true)
		if hover:
			detail_reticle(med, 52.0, Color(GOLD, 0.85))
		if u.id.begins_with("fused:"):
			var comps: Array = fusions[int(u.id.trim_prefix("fused:"))].comps
			draw_upgrade_icon(comps[0], med + Vector2(-21, 0), 0.62)
			if comps.size() > 1:
				draw_upgrade_icon(comps[1], med + Vector2(21, 0), 0.62)
			text("+", med + Vector2(-10, 8), 22, GOLD, HORIZONTAL_ALIGNMENT_CENTER, 20.0)
		elif u.id.begins_with("asc:"):
			var comps3 = ascension_components(u.id.trim_prefix("asc:"))
			draw_upgrade_icon(comps3[0], med + Vector2(-21, 0), 0.62)
			if comps3.size() > 1:
				draw_upgrade_icon(comps3[1], med + Vector2(21, 0), 0.62)
			text("★", med + Vector2(-10, -28), 20, GOLD, HORIZONTAL_ALIGNMENT_CENTER, 20.0)
		else:
			draw_upgrade_icon(u.id, med, 0.9 if hover else 0.82)
		var narrow = r.size.x < 190.0
		# Reserved zones (Dec 24 overlap fix): name 1 line, description
		# auto-shrinking to fit an 84px zone, gain strip pinned at bottom.
		# Description can never reach the gain strip.
		draw_wrapped_text_fit(u.name, r.position + Vector2(10, 140), 15 if narrow else 19, Color.WHITE, r.size.x - 20, true, 1, 11)
		draw_wrapped_text_fit(u.desc, r.position + Vector2(14, 158), 10 if narrow else 12,
			Color(0.8, 0.94, 1.0), r.size.x - 28, true, 8, 9, 84.0)
		# gain strip + key hint
		ink_poly(self, rounded_pts(Rect2(r.position + Vector2(8, r.size.y - 42), Vector2(r.size.x - 16, 20)), 6.0),
			Color(GOLD, 0.14 if hover else 0.08), 1.0, Color(GOLD, 0.55))
		text(upgrade_gain_text(u, lvl), r.position + Vector2(0, r.size.y - 28), 10 if narrow else 11,
			GOLD, HORIZONTAL_ALIGNMENT_CENTER, r.size.x)
		text("[ %d ]" % (i + 1), r.position + Vector2(0, r.size.y - 8), 14, Color.WHITE if hover else GOLD,
			HORIZONTAL_ALIGNMENT_CENTER, r.size.x)
	draw_loadout()

func reactor_option_icon(id: String, center: Vector2, sc: float) -> void:
	# One representative icon for any option id (plain / asc: / fused:).
	if id.begins_with("fused:"):
		var fi = int(id.trim_prefix("fused:"))
		if fi >= 0 and fi < fusions.size() and fusions[fi].comps.size() > 0:
			draw_upgrade_icon(str(fusions[fi].comps[0]), center, sc)
			return
	if id.begins_with("asc:"):
		var comps = ascension_components(id.trim_prefix("asc:"))
		if comps.size() > 0:
			draw_upgrade_icon(str(comps[0]), center, sc)
			return
	draw_upgrade_icon(id, center, sc)


func draw_reactor_medallion(u: Dictionary, med: Vector2, med_r: float, accent: Color, hover: bool) -> void:
	# Same medallion as draft cards; pairing screens show
	# component + component -> result inside it.
	glow_disc(self, med, med_r + 10.0, accent, 0.5 if hover else 0.3)
	draw_circle(med, med_r, Color(0.02, 0.04, 0.1, 0.85))
	draw_arc(med, med_r, 0, TAU, 44, Color(accent, 0.8), 2.2, true)
	for k in 6:
		var a0 = time * (0.9 if hover else 0.4) + TAU * float(k) / 6.0
		draw_arc(med, med_r + 5.0, a0, a0 + 0.55, 10, Color(GOLD, 0.75 if hover else 0.4), 2.4, true)
	if hover:
		detail_reticle(med, med_r + 14.0, Color(GOLD, 0.85))
	var pair_scale = med_r / 66.0
	if list_mode.begins_with("ascend"):
		var comps = ascension_components(u.id)
		if comps.size() >= 3:
			reactor_option_icon(str(comps[0]), med + Vector2(-med_r * 0.62, -med_r * 0.3), pair_scale * 0.82)
			reactor_option_icon(str(comps[1]), med + Vector2(0, -med_r * 0.48), pair_scale * 0.82)
			reactor_option_icon(str(comps[2]), med + Vector2(med_r * 0.62, -med_r * 0.3), pair_scale * 0.82)
		elif comps.size() == 2:
			reactor_option_icon(str(comps[0]), med + Vector2(-med_r * 0.58, -med_r * 0.24), pair_scale)
			reactor_option_icon(str(comps[1]), med + Vector2(med_r * 0.58, -med_r * 0.24), pair_scale)
			text("+", med + Vector2(-10, -med_r * 0.24 + 7), 18, GOLD, HORIZONTAL_ALIGNMENT_CENTER, 20.0)
		text("→", med + Vector2(-10, med_r * 0.42), 16, GOLD, HORIZONTAL_ALIGNMENT_CENTER, 20.0)
		draw_upgrade_icon(u.id, med + Vector2(0, med_r * 0.62), pair_scale * 0.72)
	elif list_mode == "fuse" and overclock_step == 2 and overclock_target != "":
		reactor_option_icon(overclock_target, med + Vector2(-med_r * 0.58, -med_r * 0.24), pair_scale)
		reactor_option_icon(u.id, med + Vector2(med_r * 0.58, -med_r * 0.24), pair_scale)
		text("+", med + Vector2(-10, -med_r * 0.24 + 7), 18, PURPLE, HORIZONTAL_ALIGNMENT_CENTER, 20.0)
		text("→ ◆", med + Vector2(-20, med_r * 0.72), 17, PURPLE, HORIZONTAL_ALIGNMENT_CENTER, 40.0)
	elif u.id.begins_with("fused:"):
		var comps2: Array = fusions[int(u.id.trim_prefix("fused:"))].comps
		reactor_option_icon(str(comps2[0]), med + Vector2(-med_r * 0.5, 0), pair_scale)
		if comps2.size() > 1:
			reactor_option_icon(str(comps2[1]), med + Vector2(med_r * 0.5, 0), pair_scale)
			text("+", med + Vector2(-10, 7), 18, PURPLE, HORIZONTAL_ALIGNMENT_CENTER, 20.0)
	elif u.id.begins_with("asc:"):
		var comps3 = ascension_components(u.id.trim_prefix("asc:"))
		if comps3.size() >= 2:
			reactor_option_icon(str(comps3[0]), med + Vector2(-med_r * 0.5, 0), pair_scale)
			reactor_option_icon(str(comps3[1]), med + Vector2(med_r * 0.5, 0), pair_scale)
			text("★", med + Vector2(-10, -med_r * 0.62), 18, GOLD, HORIZONTAL_ALIGNMENT_CENTER, 20.0)
		else:
			reactor_option_icon(u.id, med, pair_scale * 1.3)
	else:
		draw_upgrade_icon(u.id, med, pair_scale * 1.45 if hover else pair_scale * 1.32)
	if list_mode == "overclock" and overclock_step == 2:
		# Sacrifice: red X over the medallion, unmistakable.
		var xr = med_r * 0.72
		draw_line(med + Vector2(-xr, -xr), med + Vector2(xr, xr), Color(RED, 0.9), 4.0, true)
		draw_line(med + Vector2(xr, -xr), med + Vector2(-xr, xr), Color(RED, 0.9), 4.0, true)


func draw_overclock_list() -> void:
	# Reactor choices as cards, same design as draft cards
	# (Christopher, Dec 24: "should look like all of the other cards").
	var opts = overclock_options()
	var mouse = get_global_mouse_position()
	if list_mode.begins_with("ascend"):
		var ascend_title = "★★★ TRIPLE ASCEND" if list_mode == "ascend_triple" else ("WEAPON ASCEND" if list_mode == "ascend_weapon" else "ACCESSORY ASCEND")
		draw_upgrade_header(ascend_title, "Components are CONSUMED. The Ascension takes one slot. Tracks stay separate.", GOLD)
	elif list_mode == "fuse" and overclock_step == 1:
		draw_upgrade_header("FUSE — CHOOSE FIRST LV3", "Two LV3 powers fuse to a LV1 superweapon, cap LV3. No power lost.", PURPLE)
	elif list_mode == "fuse":
		draw_upgrade_header("FUSE — CHOOSE SECOND LV3", "LV1 superweapon keeps both full LV3 abilities. Cap LV3, no power lost.", PURPLE)
	elif overclock_step == 1:
		draw_upgrade_header("OVERCLOCK — CHOOSE POWER", "Push a LV3 power, Ascended III, or LV3 superweapon one tier beyond cap.", ORANGE)
	else:
		draw_upgrade_header("CHOOSE SACRIFICE", power_name(overclock_target) + " climbs one tier. The sacrificed power is lost entirely.", ORANGE)
	var br = back_rect()
	var br_hover = br.has_point(mouse)
	ink_poly(self, rounded_pts(br, 8.0), Color(0.1, 0.16, 0.3, 0.95) if br_hover else Color(0.04, 0.05, 0.12, 0.92),
		2.4 if br_hover else 1.6, Color.WHITE if br_hover else ICE)
	text("< BACK" + ("  (B)" if pad_active else "  (ESC)"), br.position + Vector2(0, 21), 14, Color.WHITE,
		HORIZONTAL_ALIGNMENT_CENTER, br.size.x)
	text("D-pad + A pick — B: BACK to Reactor menu (not consumed)." if pad_active else "Click / 1-8 pick — ESC / right-click / BACK: Reactor menu (not consumed).",
		Vector2(180, 124), 12, Color(0.55, 0.62, 0.75), HORIZONTAL_ALIGNMENT_CENTER, 752.0)
	for i in opts.size():
		var u: Dictionary = opts[i]
		var r = reactor_card_rect(i, opts.size())
		var deal = upgrade_deal(i)
		r.position.y += (1.0 - deal) * 40.0
		var hover = r.has_point(mouse) or i == card_sel
		var compact = r.size.y < 260.0
		var sacrifice = list_mode == "overclock" and overclock_step == 2
		var accent = GOLD if list_mode.begins_with("ascend") else (PURPLE if list_mode == "fuse" else (RED if sacrifice else ORANGE))
		var fill = Color(0.31, 0.22, 0.0, 0.96) if list_mode.begins_with("ascend") else (
			Color(0.2, 0.08, 0.34, 0.96) if list_mode == "fuse" else (
			Color(0.32, 0.05, 0.05, 0.96) if sacrifice else Color(0.34, 0.13, 0.02, 0.96)))
		if list_mode == "ascend_triple":
			fill = Color(0.42, 0.3, 0.0, 0.97)
		if hover:
			r = r.grow(5.0)
			r.position.y -= 6.0 if compact else 12.0
			glow_disc(self, r.get_center(), r.size.x * 0.66, accent, 0.3)
		else:
			r = r.grow(-2.0)
		draw_card_frame(r, hover, accent, fill)
		detail_panel_chrome(r, accent, "")
		detail_scanlines(r, 0.028 if hover else 0.016)
		# banner: mode + category, like draft rarity banner
		var cat_label = "ACCESSORY" if u.cat == "PASSIVE" else str(u.cat)
		var banner = ""
		if list_mode == "ascend_triple":
			banner = "★★★ TRIPLE · " + cat_label
		elif list_mode.begins_with("ascend"):
			banner = "★ ASCENDED · " + cat_label
		elif list_mode == "fuse":
			banner = "◆ FUSE · " + cat_label
		elif sacrifice:
			banner = "✕ SACRIFICE · " + cat_label
		else:
			banner = "▲ OVERCLOCK · " + cat_label
		ink_poly(self, rounded_pts(Rect2(r.position + Vector2(8, 8), Vector2(r.size.x - 16, 22)), 7.0),
			Color(accent, 0.2 if hover else 0.13), 1.2, Color(accent, 0.75))
		text(banner, r.position + Vector2(8, 24), 11 if compact else 12, accent,
			HORIZONTAL_ALIGNMENT_CENTER, r.size.x - 16)
		# tier label + level pips
		var tier_label = ""
		var pip_lvl = 0
		var pip_total = 0
		if list_mode.begins_with("ascend"):
			pip_total = asc_max_level(u.id)
			tier_label = asc_tier_label(u.id, 1) + " · beats " + ("three LV3s" if is_triple_ascension(u.id) else "LV3")
		elif u.id.begins_with("asc:"):
			var aid = u.id.trim_prefix("asc:")
			pip_lvl = int(upgrades.get(aid, 0))
			pip_total = asc_max_level(aid)
			tier_label = asc_tier_label(aid, pip_lvl)
			if list_mode == "overclock" and overclock_step == 1:
				tier_label += " → " + ROMAN[clampi(pip_lvl, 0, ROMAN.size() - 1)]
		elif u.id.begins_with("fused:"):
			pip_lvl = int(fusions[int(u.id.trim_prefix("fused:"))].level)
			pip_total = HYBRID_OVERCLOCK_LEVEL if pip_lvl >= HYBRID_OVERCLOCK_LEVEL else HYBRID_MAX_LEVEL
			if list_mode == "overclock" and overclock_step == 1:
				pip_total = HYBRID_OVERCLOCK_LEVEL
				tier_label = "SUPERWEAPON LV3 / 3 → LV4"
			else:
				tier_label = "SUPERWEAPON LV%d / %d — both LV3 abilities" % [pip_lvl, pip_total]
		else:
			pip_lvl = 3
			pip_total = 4 if list_mode == "overclock" and overclock_step == 1 else 3
			tier_label = "LV3 → LV4" if pip_total == 4 else "LV3"
		text(tier_label, r.position + Vector2(8, 36 if compact else 42), 12 if compact else 13, GOLD,
			HORIZONTAL_ALIGNMENT_CENTER, r.size.x - 16)
		draw_upgrade_pips(r.position + Vector2(r.size.x / 2, 44 if compact else 50), pip_lvl, pip_total, accent)
		# icon medallion with pairing visuals
		var med = r.position + Vector2(r.size.x / 2, 76 if compact else 92)
		draw_reactor_medallion(u, med, 30.0 if compact else 40.0, accent, hover)
		# name + description in reserved zones (never reach gain strip)
		draw_wrapped_text_fit(u.name, r.position + Vector2(10, 114 if compact else 146),
			15 if compact else 19, Color.WHITE, r.size.x - 20, true, 1, 11)
		var detail: String = str(u.get("desc", ""))
		var gain = ""
		if list_mode.begins_with("ascend"):
			detail = asc_plain_desc(u.id) + (" Consumes all 3, one slot." if is_triple_ascension(u.id) else " Consumes both, one slot.")
			gain = "▲ CONSUMES 3 · RUN-DEFINING" if is_triple_ascension(u.id) else "▲ CONSUMES PAIR · ONE SLOT"
		elif list_mode == "fuse" and overclock_step == 1:
			gain = "▲ PICK FIRST · THEN PARTNER"
		elif list_mode == "fuse":
			detail += " Merges with first pick; frees slot."
			gain = "▲ MERGE · FREES A SLOT"
		elif sacrifice:
			detail = "Lose all levels and effects of this power. Its slot is freed."
			gain = "✕ LOST ENTIRELY · SLOT FREED"
		else:
			detail = str(OVERCLOCK_DESC.get(u.id, detail))
			gain = "▲ +1 TIER · SACRIFICE NEXT"
		draw_wrapped_text_fit(detail, r.position + Vector2(14, 126 if compact else 164),
			11 if compact else 12, Color(0.8, 0.94, 1.0), r.size.x - 28, true, 8, 9,
			56.0 if compact else 86.0)
		# gain strip + key hint, pinned to card bottom like draft cards
		ink_poly(self, rounded_pts(Rect2(r.position + Vector2(8, r.size.y - 42), Vector2(r.size.x - 16, 20)), 6.0),
			Color(GOLD, 0.14 if hover else 0.08), 1.0, Color(GOLD, 0.55))
		text(gain, r.position + Vector2(8, r.size.y - 28), 11, GOLD,
			HORIZONTAL_ALIGNMENT_CENTER, r.size.x - 16)
		text("[ %d ]" % (i + 1), r.position + Vector2(0, r.size.y - 8), 14,
			Color.WHITE if hover else GOLD, HORIZONTAL_ALIGNMENT_CENTER, r.size.x)


func wrapped_lines(s: String, width: float, size: int) -> Array:
	var lines: Array = []
	for para in s.split("\n"):
		var line = ""
		for w in para.split(" "):
			if w == "":
				continue
			var trial: String = w if line == "" else line + " " + w
			if font.get_string_size(trial, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > width and line != "":
				lines.append(line)
				line = w
			else:
				line = trial
		if line != "":
			lines.append(line)
	return lines


func draw_wrapped_text(s: String, pos: Vector2, size: int, color: Color, width: float, centered: bool = false) -> float:
	var y = pos.y
	for ln in wrapped_lines(s, width, size):
		if centered:
			text(ln, Vector2(pos.x, y), size, color, HORIZONTAL_ALIGNMENT_CENTER, width)
		else:
			text(ln, Vector2(pos.x, y), size, color, HORIZONTAL_ALIGNMENT_LEFT, width)
		y += size + 5
	return y - pos.y


func draw_wrapped_text_fit(s: String, pos: Vector2, size: int, color: Color, width: float, centered: bool, max_lines: int, min_size: int = 9, max_height: float = 0.0) -> float:
	# Bounded text for cards/rows: shrink until it fits max_lines;
	# if still too long at min_size, truncate last line with ellipsis.
	# Text drawn here can never spill past its reserved zone.
	var use_size = size
	var lines = wrapped_lines(s, width, use_size)
	while (lines.size() > max_lines or (max_height > 0.0 and float(lines.size() * (use_size + 4) - 4) > max_height)) and use_size > min_size:
		use_size -= 1
		lines = wrapped_lines(s, width, use_size)
	var allowed = max_lines
	if max_height > 0.0:
		allowed = mini(allowed, maxi(1, int((max_height + 4.0) / float(use_size + 4))))
	if lines.size() > allowed:
		lines = lines.slice(0, allowed)
		max_lines = allowed
		var last: String = lines[max_lines - 1]
		while last.length() > 0 and font.get_string_size(last + "…", HORIZONTAL_ALIGNMENT_LEFT, -1, use_size).x > width:
			last = last.left(last.length() - 1).strip_edges()
		lines[max_lines - 1] = last + "…"
	var y = pos.y
	for ln in lines:
		if centered:
			text(ln, Vector2(pos.x, y), use_size, color, HORIZONTAL_ALIGNMENT_CENTER, width)
		else:
			text(ln, Vector2(pos.x, y), use_size, color, HORIZONTAL_ALIGNMENT_LEFT, width)
		y += use_size + 4
	return y - pos.y


func draw_loadout() -> void:
	var y = 462.0
	var load_r = Rect2(70, y, W - 140, 150)
	ink_poly(self, rounded_pts(load_r, 12.0), Color(0.024, 0.012, 0.086, 0.92), 1.8, Color(0.49, 0.98, 1.0, 0.5))
	detail_panel_chrome(load_r, CYAN, "LOADOUT MANIFEST // PLANETFALL COMMAND")
	detail_scanlines(load_r, 0.014)
	draw_corner_brackets(load_r.grow(3.0), Color(GOLD, 0.55), 18.0, 2.0)
	text("YOUR SHIP — " + str(ship_def(str(player.get("ship_id", selected_ship))).name), Vector2(90, y + 28), 15, ICE, HORIZONTAL_ALIGNMENT_LEFT, 300.0)
	text("Hull %d/%d   DMG %.1f   Fire %.1f/s   Crit %d%%" % [
		int(player.hp), int(player.max_hp), player.damage * float(player.get("ship_cannon_mult", 1.0)), player.fire_rate, int(player.crit * 100.0)],
		Vector2(250, y + 28), 12, Color(0.56, 0.72, 0.85), HORIZONTAL_ALIGNMENT_LEFT, 560.0)
	draw_slots("WEAPON", y + 40)
	draw_slots("PASSIVE", y + 84)
	var owned_asc: Array = []
	for ev in EVOLUTIONS:
		if upgrades.get(ev[0], 0) > 0:
			owned_asc.append("★ " + ev[1])
	for tr in TRIPLE_ASCENSIONS:
		if upgrades.get(tr[0], 0) > 0:
			owned_asc.append("★★★ " + tr[1])
	var ready: Array = []
	for tr in available_triples():
		ready.append("★★★ " + tr.name.replace("TRIPLE: ", ""))
	for e in available_evolutions("WEAPON"):
		ready.append("★W " + e.name.replace("ASCENSION: ", ""))
	for e in available_evolutions("PASSIVE"):
		ready.append("★A " + e.name.replace("ASCENSION: ", ""))
	if ready.size() > 0:
		text("ASCENSION READY (consumes components): " + ", ".join(PackedStringArray(ready)),
			Vector2(90, y + 140), 13, GOLD, HORIZONTAL_ALIGNMENT_LEFT, W - 180)
	elif owned_asc.size() > 0:
		text("ASCENDED: " + "  ·  ".join(PackedStringArray(owned_asc)) + "  (each takes one slot in its category)",
			Vector2(90, y + 140), 12, GOLD, HORIZONTAL_ALIGNMENT_LEFT, W - 180)
	else:
		text("◇ Reactors ~0:55 / 1:20 / 2:40 / 3:20: Weapon/Accessory Ascend (separate), Triple, Fuse, Overclock, Surge.",
			Vector2(90, y + 140), 12, Color(0.55, 0.62, 0.75), HORIZONTAL_ALIGNMENT_LEFT, W - 180)


func draw_slots(cat: String, y: float) -> void:
	normalize_fusions()
	var cat_color = CYAN if cat == "WEAPON" else GREEN
	text("WEAPONS" if cat == "WEAPON" else "ACCESSORIES", Vector2(82, y + 24), 11, cat_color, HORIZONTAL_ALIGNMENT_LEFT, 100.0)
	var owned: Array = [] # {name, lvl, icons: [ids], hybrid: bool}
	for u in UPGRADES:
		if u.cat == cat and upgrades.get(u.id, 0) > 0:
			owned.append({"name": u.name, "lvl": int(upgrades[u.id]), "icons": [u.id], "hybrid": false})
	for f in fusions:
		if f.cat == cat:
			owned.append({"name": fused_name(f), "lvl": int(f.level), "icons": f.comps, "hybrid": true})
	for ev in EVOLUTIONS:
		if ev[5] == cat and upgrades.get(ev[0], 0) > 0:
			owned.append({"name": "★ " + ev[1], "lvl": int(upgrades[ev[0]]), "icons": [ev[2], ev[3]], "hybrid": true, "asc": ev[0]})
	for tr in TRIPLE_ASCENSIONS:
		if tr[6] == cat and upgrades.get(tr[0], 0) > 0:
			owned.append({"name": "★★★ " + tr[1], "lvl": int(upgrades[tr[0]]), "icons": [tr[2], tr[3]], "hybrid": true, "asc": tr[0]})
	for i in (weapon_slots if cat == "WEAPON" else passive_slots):
		var slot_w = 705.0 / float(weapon_slots if cat == "WEAPON" else passive_slots)
		var x = 185.0 + i * slot_w
		var rect = Rect2(x, y, slot_w - 10.0, 38)
		if i < owned.size():
			var o: Dictionary = owned[i]
			var lvl: int = o.lvl
			var border = PURPLE if o.hybrid else (ORANGE if lvl >= 4 else (GOLD if lvl >= 3 else cat_color))
			ink_poly(self, rounded_pts(rect, 9.0), Color(1, 1, 1, 0.07), 2.0, border)
			draw_upgrade_icon(o.icons[0], Vector2(x + 20, y + 19), 0.42)
			var tx = x + 38.0
			if o.hybrid and o.icons.size() > 1:
				draw_upgrade_icon(o.icons[1], Vector2(x + 48, y + 19), 0.42)
				text("+", Vector2(x + 28, y + 24), 13, GOLD, HORIZONTAL_ALIGNMENT_CENTER, 14.0)
				tx = x + 66.0
			var label: String = o.name
			if label.length() > 24:
				label = label.substr(0, 24)
			text(label, Vector2(tx, y + 17), 11, Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT, x + slot_w - 10.0 - tx)
			var pip_total = asc_max_level(str(o.asc)) if o.has("asc") else ((HYBRID_OVERCLOCK_LEVEL if lvl >= HYBRID_OVERCLOCK_LEVEL else HYBRID_MAX_LEVEL) if o.hybrid else (4 if lvl >= 4 else 3))
			for p in pip_total:
				var pc = Vector2(tx + 8 + p * 13, y + 29)
				var pip_color = GOLD if o.has("asc") else (ORANGE if p >= 3 else (PURPLE if o.hybrid else (GOLD if lvl >= 3 else cat_color)))
				draw_circle(pc, 4.0, pip_color if p < lvl else Color(1, 1, 1, 0.18))
				outline_pts(self, ellipse_pts(pc, 4.0, 4.0, 0, 14), Color(INK, 0.6), 1.0)
			if o.has("asc"):
				text(asc_tier_label(str(o.asc), lvl), Vector2(tx + 8 + pip_total * 13 + 4, y + 33), 9, GOLD, HORIZONTAL_ALIGNMENT_LEFT, 90.0)
			elif lvl >= 4:
				text("LV4", Vector2(x + 180, y + 33), 10, ORANGE, HORIZONTAL_ALIGNMENT_LEFT, 40.0)
			elif lvl >= 3 and not o.hybrid:
				text("MAX", Vector2(x + 180, y + 33), 10, GOLD, HORIZONTAL_ALIGNMENT_LEFT, 40.0)
		else:
			ink_poly(self, rounded_pts(rect, 9.0), Color(1, 1, 1, 0.02), 1.4, Color(1, 1, 1, 0.16))
			text("— EMPTY SLOT —", Vector2(x, y + 24), 11, Color(1, 1, 1, 0.4), HORIZONTAL_ALIGNMENT_CENTER, slot_w - 10.0)


func meta_node_pos(i: int) -> Vector2:
	return META_POS[i]


func meta_node_radius(i: int) -> float:
	# Capstone-priced nodes read as bigger stars.
	return 13.0 + clampf(float(int(META_NODES[i].cost) - 240) / 660.0, 0.0, 1.0) * 6.0


func meta_branch_color(kind: String) -> Color:
	match kind:
		"ship": return ORANGE
		"crew": return GREEN
		_: return CYAN # captain


func meta_node_icon(id: String) -> String:
	match id:
		"swift_hands": return "speed"
		"second_wind": return "dash"
		"ghost_step": return "abszero"
		"near_miss": return "crit"
		"ace": return "dash"
		"wide_scoop": return "magnet"
		"rapid_cycler": return "rapid"
		"reinforced_frame": return "repair"
		"extra_cell": return "reactor"
		"reactor_tuner": return "fuse"
		"gunner": return "split"
		"engineer": return "repair"
		"navigator": return "seeker"
		"scavenger_crew": return "scavenger"
		"quartermaster": return "fuse"
		_: return "crit"


func meta_move(dir: Vector2) -> void:
	# Spatial selection: nearest node in the pressed direction, penalizing
	# sideways drift so D-pad/arrows walk the constellation predictably.
	var from = meta_node_pos(meta_sel)
	var best = -1
	var best_score = 1e9
	for i in META_NODES.size():
		if i == meta_sel:
			continue
		var d = meta_node_pos(i) - from
		var along = d.dot(dir)
		if along < 12.0:
			continue
		var side = absf(d.dot(Vector2(-dir.y, dir.x)))
		var score = along + side * 2.2
		if score < best_score:
			best_score = score
			best = i
	if best >= 0:
		meta_sel = best


func meta_selected(node_id: String) -> bool:
	return node_id in meta_loadout


func meta_activate(i: int) -> void:
	if i < 0 or i >= META_NODES.size():
		return
	if meta_buy_guard_t > 0.0 and i == meta_buy_idx:
		return # swallow the double-click right after a purchase
	var node: Dictionary = META_NODES[i]
	if not meta_unlocks.has(node.id):
		if salvage < int(node.cost):
			play_sfx(snd_hit, -6.0, 0.7)
			rumble(0.25, 0.0, 0.12)
			return
		meta_salvage_shown = float(salvage) # counter animates down from here
		salvage -= int(node.cost)
		meta_unlocks[node.id] = true
		meta_buy_idx = i
		meta_buy_t = 0.9
		meta_buy_guard_t = 0.4
		play_sfx(snd_meta_buy if snd_meta_buy != null else snd_evolution, -4.0, 1.0)
		rumble(0.4, 0.7, 0.35)
		if meta_loadout.size() < META_LOADOUT_MAX:
			meta_loadout.append(node.id) # buy + equip when a slot is free
	elif node.id in meta_loadout:
		meta_loadout.erase(node.id) # unequip
		play_sfx(snd_ui_confirm, -6.0, 0.9)
	elif meta_loadout.size() < META_LOADOUT_MAX:
		meta_loadout.append(node.id) # equip
		play_sfx(snd_ui_confirm, -6.0, 1.05)
	else:
		play_sfx(snd_hit, -6.0, 0.7) # loadout full: unequip something first
		rumble(0.25, 0.0, 0.12)
	persist_save()


func draw_meta_link(a: Vector2, b: Vector2, col: Color, strength: float, seed: float) -> void:
	# strength: 0 = dormant, 1 = one end owned, 2 = both owned (energy flows)
	if strength >= 2.0:
		glow_polyline(self, PackedVector2Array([a, b]), Color(GOLD, 0.85), 2.2, 0.8)
		var t = fmod(time * 0.45 + seed, 1.0)
		var p = a.lerp(b, t)
		glow_disc(self, p, 9.0, GOLD, 0.85)
		var perp = Vector2(-(b - a).normalized().y, (b - a).normalized().x)
		for sp_i in 3:
			var st2 = fmod(t + float(sp_i) * 0.33, 1.0)
			var spp = a.lerp(b, st2) + perp * sin(time * 6.0 + seed * 9.0 + float(sp_i) * 2.1) * 5.0
			draw_circle(spp, 1.7, Color(1.0, 0.9, 0.6, 0.85))
	elif strength >= 1.0:
		draw_line(a, b, Color(col, 0.55), 1.8, true)
		var t2 = fmod(time * 0.3 + seed, 1.0)
		draw_circle(a.lerp(b, t2), 2.4, Color(col, 0.8))
	else:
		draw_line(a, b, Color(col, 0.16), 1.2, true)


func draw_meta() -> void:
	draw_menu_backdrop(0.42)
	detail_derelict(Vector2(96, 300 + sin(time * 0.5) * 4.0), 0.55, 1.0, 0.55)
	detail_derelict(Vector2(872, 290 + sin(time * 0.55 + 2.0) * 4.0), 0.5, -1.0, 0.5)
	detail_vertical_jp(24, 190, "契約星図", ICE)
	detail_vertical_jp(912, 190, "欠片回収", GOLD)
	# twinkling field stars behind the constellation
	for i in 90:
		var sx = scatter01(i, 353) * W
		var sy = scatter01(i, 359) * (H - 170.0) + 8.0
		var tw = 0.25 + 0.75 * absf(sin(time * (0.7 + float(i % 5) * 0.23) + float(i) * 1.71))
		draw_circle(Vector2(sx, sy), 1.0 + float(i % 3) * 0.55, Color(0.82, 0.92, 1.0, 0.5 * tw))
	# header
	text_ink("MERC SHARDWORKS", Vector2(0, 46), 34, GOLD, 7)
	text("Captain · Ship · Crew — unlock all 15, equip only 5", Vector2(0, 70), 13, Color(0.62, 0.72, 0.88))
	text("Trillions of power shards infused everything when the sun exploded.", Vector2(0, 89), 11, Color(1.0, 0.82, 0.45, 0.85))
	text("\"No refunds. No questions. Shards only.\"", Vector2(0, 107), 11, Color(1.0, 0.55, 0.45, 0.9))
	var owned_count = 0
	for node in META_NODES:
		if meta_unlocks.has(node.id):
			owned_count += 1
	text("STARS LIT  %d / %d" % [owned_count, META_NODES.size()], Vector2(34, 46), 15, ICE,
		HORIZONTAL_ALIGNMENT_LEFT, 220.0)
	text("LOADOUT  %d / %d EQUIPPED" % [meta_loadout.size(), META_LOADOUT_MAX],
		Vector2(34, 68), 15, GOLD if meta_loadout.size() >= META_LOADOUT_MAX else ICE,
		HORIZONTAL_ALIGNMENT_LEFT, 260.0)
	if meta_refund_notice > 0:
		text("Retired loadout nodes refunded: +◆%d Power Shards" % meta_refund_notice, Vector2(34, 466), 11,
			GREEN, HORIZONTAL_ALIGNMENT_LEFT, 300.0)
	# contract-pay balance, prominent top-right with shard glyph
	var bal = Rect2(W - 252, 22, 218, 46)
	ink_poly(self, rounded_pts(bal, 10.0), Color(0.05, 0.04, 0.12, 0.92), 1.8, Color(GOLD, 0.75))
	draw_corner_brackets(bal.grow(2.0), Color(GOLD, 0.65), 13.0, 2.0)
	var shard_c = bal.position + Vector2(30, 23)
	if sprites.has("pickup_shard"):
		draw_sprite("pickup_shard", shard_c, -PI / 2.0, 34.0, Color.WHITE, Vector2.ZERO)
	text("POWER SHARDS", bal.position + Vector2(52, 19), 10, Color(0.68, 0.78, 0.95),
		HORIZONTAL_ALIGNMENT_LEFT, 150.0)
	text_ink("◆ %d" % int(roundf(meta_salvage_shown)), bal.position + Vector2(52, 41), 21, GOLD, 4,
		HORIZONTAL_ALIGNMENT_LEFT, 160.0)
	# orbit rings (cost tiers) behind everything
	for ring_r in [120.0, 170.0, 220.0, 258.0]:
		var ring = ellipse_pts(META_CORE, ring_r * 1.66, ring_r * 0.78, 0.0, 72)
		ring.append(ring[0])
		draw_polyline(ring, Color(CYAN, 0.07), 1.2, true)
	# branch sector labels + painted emblems (Dec 24 art SOP)
	for emb in [["emblem_agency", Vector2(108, 104)], ["emblem_weapons", Vector2(852, 104)]]:
		if sprites.has(emb[0]):
			draw_sprite(emb[0], emb[1], -PI / 2.0, 44.0, Color(1, 1, 1, 0.92), Vector2.ZERO)
	if sprites.has("shattered_sun"):
		draw_sprite("shattered_sun", META_CORE, -PI / 2.0 + sin(time * 0.8) * 0.06,
			104.0 + sin(time * 2.4) * 4.0, Color.WHITE, Vector2.ZERO)
	# energy links: core spokes, then branch chains
	for idx in META_CORE_LINKS:
		var spoke_node: Dictionary = META_NODES[idx]
		var spoke_owned = meta_unlocks.has(spoke_node.id)
		draw_meta_link(META_CORE, meta_node_pos(idx), meta_branch_color(spoke_node.kind),
			2.0 if spoke_owned else 0.0, float(idx) * 0.37)
	for li in META_LINKS.size():
		var pair: Array = META_LINKS[li]
		var na: Dictionary = META_NODES[pair[0]]
		var nb: Dictionary = META_NODES[pair[1]]
		var oa = meta_unlocks.has(na.id)
		var ob = meta_unlocks.has(nb.id)
		var strength = 2.0 if (oa and ob) else (1.0 if (oa or ob) else 0.0)
		draw_meta_link(meta_node_pos(pair[0]), meta_node_pos(pair[1]),
			meta_branch_color(na.kind), strength, float(li) * 0.61)
	# selected node's links flare white-gold on top
	for li in META_LINKS.size():
		var pair2: Array = META_LINKS[li]
		if meta_sel == pair2[0] or meta_sel == pair2[1]:
			glow_polyline(self, PackedVector2Array([meta_node_pos(pair2[0]), meta_node_pos(pair2[1])]),
				Color(1.0, 0.95, 0.8, 0.9), 2.0, 0.55 + 0.3 * sin(time * 5.0))
	if meta_sel in META_CORE_LINKS:
		glow_polyline(self, PackedVector2Array([META_CORE, meta_node_pos(meta_sel)]),
			Color(1.0, 0.95, 0.8, 0.9), 2.0, 0.55 + 0.3 * sin(time * 5.0))
	# contract core: the shattered-sun heart every branch hangs from
	var core_pulse = 0.5 + 0.5 * sin(time * 2.1)
	glow_disc(self, META_CORE, 52.0 + core_pulse * 8.0, ORANGE, 0.75)
	ink_poly(self, star_pts(META_CORE, 25.0, 11.0, 8, time * 0.25), GOLD, 2.2)
	draw_circle(META_CORE, 10.5, Color(1.0, 0.62, 0.2))
	draw_circle(META_CORE, 5.5, Color.WHITE)
	draw_arc(META_CORE, 33.0, time * 0.7, time * 0.7 + TAU * 0.72, 40, Color(GOLD, 0.8), 2.4, true)
	draw_arc(META_CORE, 39.0, -time * 0.5, -time * 0.5 + TAU * 0.55, 40, Color(CYAN, 0.55), 1.8, true)
	# layered corona prominences + reticle around the core
	for k in 9:
		var ca = TAU * float(k) / 9.0 + time * 0.16
		var clen = 44.0 + 14.0 * sin(time * 2.6 + float(k) * 1.9)
		draw_line(META_CORE + Vector2.from_angle(ca) * 30.0,
			META_CORE + Vector2.from_angle(ca) * clen, Color(ORANGE, 0.5), 2.6, true)
		draw_circle(META_CORE + Vector2.from_angle(ca) * clen, 2.4, Color(1.0, 0.8, 0.45, 0.8))
	detail_reticle(META_CORE, 58.0, Color(GOLD, 0.75))
	text("SHARDWORKS CORE", META_CORE + Vector2(-70, 56), 10, Color(GOLD, 0.85),
		HORIZONTAL_ALIGNMENT_CENTER, 140.0)
	# constellation nodes
	for i in META_NODES.size():
		var node: Dictionary = META_NODES[i]
		var pos = meta_node_pos(i)
		var owned = meta_unlocks.has(node.id)
		var active = meta_selected(node.id)
		var afford = salvage >= int(node.cost)
		var sel = i == meta_sel
		var col = meta_branch_color(node.kind)
		var r = meta_node_radius(i) * (1.22 + 0.07 * sin(time * 5.0) if sel else 1.0)
		if owned:
			glow_disc(self, pos, r * 2.5, GOLD if active else col, 0.85)
		elif afford:
			glow_disc(self, pos, r * 2.1, col, 0.5 + 0.3 * sin(time * 3.4 + float(i)))
		else:
			glow_disc(self, pos, r * 1.5, col, 0.22)
		# rotating dashed halo ring on affordable / selected
		if sel or (afford and not owned):
			for seg in 6:
				var a0 = time * (1.6 if sel else 0.8) + float(seg) * TAU / 6.0
				draw_arc(pos, r + 6.0, a0, a0 + TAU / 9.0, 10,
					Color.WHITE if sel else Color(col, 0.75), 2.2 if sel else 1.6, true)
		ink_poly(self, ellipse_pts(pos, r, r, 0, 36),
			Color(0.16, 0.12, 0.02, 0.96) if active else Color(0.03, 0.05, 0.13, 0.96),
			3.0 if sel else 1.8, Color.WHITE if sel else (GOLD if active else (GREEN if owned else col)))
		if active:
			draw_arc(pos, r + 3.5, 0, TAU, 40, GOLD, 2.0, true)
		if owned or sel:
			for tick_i in 12:
				var ta2 = TAU * float(tick_i) / 12.0 + time * 0.3
				draw_line(pos + Vector2.from_angle(ta2) * (r + 8.5),
					pos + Vector2.from_angle(ta2) * (r + 12.0), Color(col, 0.65), 1.5, true)
		draw_upgrade_icon(meta_node_icon(node.id), pos, r / 34.0)
		if not owned and not afford:
			draw_circle(pos, r, Color(0.01, 0.01, 0.05, 0.55))
		if owned:
			var badge = pos + Vector2(r * 0.78, -r * 0.78)
			draw_circle(badge, 8.0, GREEN)
			outline_pts(self, ellipse_pts(badge, 8.0, 8.0, 0, 18), INK, 1.4)
			draw_polyline(PackedVector2Array([badge + Vector2(-4, 0), badge + Vector2(-1, 3.4),
				badge + Vector2(4.4, -3.6)]), Color(0.02, 0.1, 0.05), 2.4, true)
		if sel:
			draw_corner_brackets(Rect2(pos - Vector2(r + 13, r + 13), Vector2((r + 13) * 2, (r + 13) * 2)),
				Color(GOLD, 0.95), 13.0, 2.6)
		# name + cost label (above the star for the bottom row)
		var short_name: String = node.name
		var above = pos.y > 408.0
		var ly = pos.y - r - 24.0 if above else pos.y + r + 15.0
		text_ink(short_name, Vector2(pos.x - 46, ly), 11 if sel else 9,
			Color.WHITE if sel else (Color(0.9, 0.95, 1.0) if owned or afford else Color(0.55, 0.6, 0.72)),
			3, HORIZONTAL_ALIGNMENT_CENTER, 92.0)
		if not owned:
			text("◆ %d" % int(node.cost), Vector2(pos.x - 40, ly + 13.0), 10,
				GOLD if afford else Color(1.0, 0.45, 0.45), HORIZONTAL_ALIGNMENT_CENTER, 80.0)
		elif active:
			text("EQUIPPED", Vector2(pos.x - 40, ly + 13.0), 10, GOLD, HORIZONTAL_ALIGNMENT_CENTER, 80.0)
		elif owned:
			text("OWNED", Vector2(pos.x - 40, ly + 13.0), 10, GREEN, HORIZONTAL_ALIGNMENT_CENTER, 80.0)
	# branch labels on top: dark backing plates so they read over the
	# constellation, parked in clear space (Dec 25: plates must not cover
	# nodes — Captain left of Second Wind, Ship right of Rapid Cycler and
	# narrowed to its text, Crew below the core label, above the crew arc)
	for bl in [["CAPTAIN — IMPLANTS", Vector2(118, 148), CYAN, 176.0],
			["SHIP — MODS", Vector2(838, 148), ORANGE, 132.0],
			["CREW — CONTRACTS", Vector2(480, 350), GREEN, 176.0]]:
		var bl_w: float = bl[3]
		var bl_rect = Rect2(bl[1] - Vector2(bl_w * 0.5, 20), Vector2(bl_w, 28))
		ink_poly(self, rounded_pts(bl_rect, 8.0), Color(0.02, 0.02, 0.07, 0.92), 1.6, Color(bl[2], 0.9))
		text_ink(bl[0], bl[1] - Vector2(bl_w * 0.5, 0), 14, Color(bl[2]).lightened(0.25), 4, HORIZONTAL_ALIGNMENT_CENTER, bl_w)
	# purchase ceremony: shockwave ring + shard burst
	if meta_buy_t > 0.0 and meta_buy_idx >= 0:
		var bp = meta_node_pos(meta_buy_idx)
		var bt = 1.0 - meta_buy_t / 0.9
		draw_arc(bp, 18.0 + bt * 95.0, 0, TAU, 48, Color(GOLD, (1.0 - bt) * 0.9), 3.5, true)
		draw_arc(bp, 10.0 + bt * 58.0, 0, TAU, 40, Color(CYAN, (1.0 - bt) * 0.7), 2.4, true)
		for s_i in 18:
			var sa = float(s_i) * TAU / 18.0 + 0.3
			var sp = bp + Vector2.from_angle(sa) * (16.0 + bt * (62.0 + float(s_i % 4) * 13.0))
			var ss = 3.4 * (1.0 - bt) + 0.8
			draw_circle(sp, ss, Color(1.0, 0.82, 0.4, 1.0 - bt))
	# detail panel for the selected star
	var sel_node: Dictionary = META_NODES[meta_sel]
	var sel_owned = meta_unlocks.has(sel_node.id)
	var sel_active = meta_selected(sel_node.id)
	var sel_afford = salvage >= int(sel_node.cost)
	var sel_col = meta_branch_color(sel_node.kind)
	var panel = Rect2(52, 482, W - 104, 126)
	ink_poly(self, rounded_pts(panel, 12.0), Color(0.02, 0.03, 0.1, 0.94), 1.8, Color(sel_col, 0.65))
	detail_panel_chrome(panel, sel_col, "STAR FILE // MERC SHARDWORKS")
	detail_scanlines(panel, 0.026)
	draw_corner_brackets(panel.grow(3.0), Color(GOLD, 0.8), 17.0, 2.4)
	draw_line(panel.position + Vector2(14, 3), panel.position + Vector2(panel.size.x - 14, 3),
		Color(sel_col, 0.85), 2.4, true)
	var icon_c = panel.position + Vector2(62, 58)
	glow_disc(self, icon_c, 46.0, sel_col, 0.6)
	draw_arc(icon_c, 40.0, time * 0.9, time * 0.9 + TAU * 0.75, 44, Color(sel_col, 0.8), 2.2, true)
	draw_upgrade_icon(meta_node_icon(sel_node.id), icon_c, 1.05)
	text_ink(sel_node.name, panel.position + Vector2(122, 36), 23, Color.WHITE, 5,
		HORIZONTAL_ALIGNMENT_LEFT, 470.0)
	var branch_flavor = {"captain": "CAPTAIN · CYBERNETICS & IMPLANTS", "ship": "SHIP · BLACK-MARKET MODS", "crew": "CREW · HIRE CONTRACTS"}
	text(str(branch_flavor.get(sel_node.kind, sel_node.kind)), panel.position + Vector2(122, 58),
		11, Color(sel_col, 0.95), HORIZONTAL_ALIGNMENT_LEFT, 420.0)
	draw_wrapped_text(sel_node.desc, panel.position + Vector2(122, 82), 14,
		Color(0.82, 0.9, 0.98), 470.0)
	var status = "EQUIPPED %d/%d" % [meta_loadout.size(), META_LOADOUT_MAX] if sel_active else ("OWNED" if sel_owned else
		("◆ %d" % int(sel_node.cost)))
	text_ink(status, panel.position + Vector2(panel.size.x - 238, 44), 24,
		GOLD if sel_active or sel_afford else (GREEN if sel_owned else Color(1.0, 0.45, 0.45)), 5,
		HORIZONTAL_ALIGNMENT_CENTER, 220.0)
	var prompt = ""
	if sel_owned:
		if sel_active:
			prompt = "Enter / A / click: unequip"
		elif meta_loadout.size() >= META_LOADOUT_MAX:
			prompt = "LOADOUT FULL — unequip first"
		else:
			prompt = "Enter / A / click: equip (%d/%d)" % [meta_loadout.size(), META_LOADOUT_MAX]
	elif sel_afford:
		prompt = "Enter / A / click: UNLOCK" + (" + equip" if meta_loadout.size() < META_LOADOUT_MAX else "")
	else:
		prompt = "Need ◆ %d more" % (int(sel_node.cost) - salvage)
	text(prompt, panel.position + Vector2(panel.size.x - 238, 74), 13,
		Color(0.75, 0.85, 0.97), HORIZONTAL_ALIGNMENT_CENTER, 220.0)
	text("Only equipped nodes apply at launch.",
		panel.position + Vector2(panel.size.x - 238, 98), 10, Color(0.5, 0.58, 0.72),
		HORIZONTAL_ALIGNMENT_CENTER, 220.0)
	text("Arrows / WASD / D-pad: travel · Enter / A / click: unlock / equip / unequip · ESC / B: back" if not pad_active else
		"D-pad / stick: travel · A: unlock / equip / unequip · B: back",
		Vector2(0, H - 12), 12, Color(0.55, 0.62, 0.75))



func draw_pause() -> void:
	draw_menu_backdrop(0.88) # same deep veil as the draft
	text_ink("PAUSED", Vector2(0, 62), 40, GOLD, 8)
	text("D-pad choose    A select    B / Start resume    Back restart" if pad_active else "Arrows / A D choose    Enter select    P / ESC resume    R restart", Vector2(0, 90), 16, Color(0.87, 0.96, 1.0))
	text("Music (M): %s    SFX (V): %s    Autofire (F): %s    Shake (X): %s" % [
		"ON" if music_on else "OFF", "ON" if sfx_on else "OFF",
		"ON" if autofire else "OFF", "ON" if shake_on else "OFF"], Vector2(0, 114), 14, Color(0.75, 0.78, 0.9))
	# build view panel
	var panel = Rect2(60, 130, W - 120, 300)
	ink_poly(self, rounded_pts(panel, 12.0), Color(0.02, 0.03, 0.1, 0.94), 1.8, Color(CYAN, 0.5))
	detail_panel_chrome(panel, CYAN, "LOADOUT MANIFEST // HOLDING PATTERN")
	detail_scanlines(panel, 0.024)
	detail_faction_emblem(panel.position + Vector2(panel.size.x - 40, 34),
		str(player.get("ship_id", selected_ship)), GOLD, 1.3)
	draw_corner_brackets(panel.grow(3.0), Color(GOLD, 0.7), 18.0, 2.2)
	text("YOUR BUILD — " + str(ship_def(str(player.get("ship_id", selected_ship))).name) + " · " + str(ship_def(str(player.get("ship_id", selected_ship))).faction),
		panel.position + Vector2(20, 30), 16, ICE, HORIZONTAL_ALIGNMENT_LEFT, 420.0)
	text("Hull %d/%d  DMG %.1f  Fire %.1f/s  Crit %d%%  Speed %d  Special x%d" % [
		int(player.hp), int(player.max_hp), player.damage * float(player.get("ship_cannon_mult", 1.0)),
		player.fire_rate, int(player.crit * 100.0), int(player.speed), special_charges],
		panel.position + Vector2(20, 54), 13, Color(0.75, 0.85, 0.97), HORIZONTAL_ALIGNMENT_LEFT, panel.size.x - 40)
	var entries = build_entries()
	if entries.is_empty():
		text("No powers drafted yet.", panel.position + Vector2(20, 92), 14, Color(0.6, 0.68, 0.82),
			HORIZONTAL_ALIGNMENT_LEFT, 400.0)
	for i in entries.size():
		var e: Dictionary = entries[i]
		var col = i % 3
		var row = i / 3
		var x = panel.position.x + 20 + col * 272
		var y = panel.position.y + 72 + row * 44
		var border = CYAN if e.cat == "WEAPON" else GREEN
		ink_poly(self, rounded_pts(Rect2(x, y, 258, 38), 8.0), Color(1, 1, 1, 0.06), 1.6, border)
		draw_upgrade_icon(e.icons[0], Vector2(x + 20, y + 19), 0.42)
		var tx = x + 38.0
		if e.icons.size() > 1:
			draw_upgrade_icon(e.icons[1], Vector2(x + 48, y + 19), 0.42)
			tx = x + 66.0
		var label: String = e.name
		if label.length() > 26:
			label = label.substr(0, 26)
		text(label, Vector2(tx, y + 17), 11, Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT, x + 254 - tx)
		if e.has("asc"):
			var pdesc: String = str(e.get("desc", ""))
			if pdesc.length() > 44:
				pdesc = pdesc.substr(0, 44) + "…"
			text(asc_tier_label(str(e.asc), int(e.lvl)) + " · " + pdesc, Vector2(tx, y + 32), 8, GOLD,
				HORIZONTAL_ALIGNMENT_LEFT, x + 254 - tx)
		else:
			text("LV%d" % int(e.lvl), Vector2(tx, y + 32), 10, GOLD if int(e.lvl) >= 3 else Color(0.7, 0.8, 0.92),
				HORIZONTAL_ALIGNMENT_LEFT, 60.0)
	# Ascension recipes you're partway to
	var recipes: Array = []
	for ev in EVOLUTIONS:
		if upgrades.get(ev[0], 0) > 0:
			continue
		var la = int(upgrades.get(ev[2], 0))
		var lb = int(upgrades.get(ev[3], 0))
		if (la > 0) != (lb > 0):
			recipes.append("★ %s: have %s LV%d, need %s LV3" % [ev[1],
				power_name(ev[2] if la > 0 else ev[3]), maxi(la, lb),
				power_name(ev[3] if la > 0 else ev[2])])
		elif la > 0 and lb > 0 and (la < 3 or lb < 3):
			recipes.append("★ %s: %s LV%d + %s LV%d (both LV3 + Reactor)" % [ev[1], power_name(ev[2]), la, power_name(ev[3]), lb])
	for tr in TRIPLE_ASCENSIONS:
		if upgrades.get(tr[0], 0) > 0:
			continue
		var have = 0
		var need: Array = []
		for ci in [2, 3, 4]:
			if int(upgrades.get(tr[ci], 0)) > 0:
				have += 1
			else:
				need.append(power_name(tr[ci]))
		if have >= 1 and have < 3:
			recipes.append("★★★ %s: need %s" % [tr[1], ", ".join(PackedStringArray(need))])
	var ry = 72 + int(ceil(float(maxi(1, entries.size())) / 3.0)) * 44 + 14 # panel-relative
	text("ASCENSION PATHS", panel.position + Vector2(20, ry), 13, GOLD, HORIZONTAL_ALIGNMENT_LEFT, 300.0)
	var max_lines = clampi(int((panel.size.y - 14 - (ry + 20)) / 16.0) + 1, 0, 4)
	if recipes.is_empty() and max_lines > 0:
		text("Draft a power to reveal its Ascension partners.", panel.position + Vector2(20, ry + 20), 12,
			Color(0.6, 0.68, 0.82), HORIZONTAL_ALIGNMENT_LEFT, panel.size.x - 40)
	var shown = mini(max_lines, recipes.size())
	for i in shown:
		var line: String = recipes[i]
		if i == shown - 1 and recipes.size() > shown:
			line = "+%d more Ascension paths" % (recipes.size() - shown + 1)
		text(line, panel.position + Vector2(20, ry + 20 + i * 16), 12, Color(0.85, 0.9, 0.98),
			HORIZONTAL_ALIGNMENT_LEFT, panel.size.x - 40)
	text("Score %d · Kills %d · Time %s · F3 FPS · Quality Q%d" % [score, run_kills, fmt_time(total_run_time + run_time), quality],
		Vector2(0, 456), 15, GOLD)
	var pause_labels = ["RESUME", "RESTART RUN", "QUIT TO TITLE", "QUIT GAME"]
	for i in 4:
		var br = pause_button_rect(i)
		var armed = pause_confirm == i
		var sel = pause_sel == i
		var edge = RED if armed else (GOLD if sel else Color(CYAN, 0.45))
		ink_poly(self, rounded_pts(br, 9.0), Color(0.35, 0.05, 0.08, 0.96) if armed else (Color(0.08, 0.1, 0.2, 0.96) if sel else Color(0.02, 0.03, 0.1, 0.92)), 2.2 if sel or armed else 1.4, edge)
		if sel:
			draw_corner_brackets(br.grow(3.0), Color(GOLD, 0.85), 13.0, 2.0)
		text("CONFIRM QUIT?" if armed else pause_labels[i], br.position + Vector2(0, 28), 15 if not armed else 14,
			Color.WHITE if sel or armed else Color(0.75, 0.85, 0.97), HORIZONTAL_ALIGNMENT_CENTER, br.size.x)
	text("Quit ends this run. Press a quit button twice to confirm." if pause_confirm < 0 else "Press again to confirm — ESC / B cancels.",
		Vector2(0, 552), 13, Color(1.0, 0.65, 0.6) if pause_confirm >= 0 else Color(0.6, 0.68, 0.82))
	if contract_active:
		text("DAILY CONTRACT ACTIVE: %s" % str(daily_contract().name), Vector2(0, 578), 14, Color(1.0, 0.82, 0.4))


func draw_end(won: bool) -> void:
	draw_menu_backdrop(0.62)
	if won:
		draw_fragment_reveal(Vector2(W - 92.0, 58.0))
	text_ink("FRAGMENT RECOVERED" if won else "SHIP DESTROYED", Vector2(0, 64), 44, GREEN if won else RED, 9)
	var flown: Dictionary = ship_def(str(player.get("ship_id", selected_ship)))
	if won:
		text("%s secured for %s. %s" % [str(STAGES[selected_stage].fragment), str(flown.faction), str(flown.plan)],
			Vector2(60, 92), 14, CYAN, HORIZONTAL_ALIGNMENT_CENTER, W - 120.0)
	else:
		text("Contract insurance recovered your core. %s still needs its shards. Fly again." % str(flown.faction),
			Vector2(60, 92), 14, Color(0.88, 0.9, 0.96), HORIZONTAL_ALIGNMENT_CENTER, W - 120.0)
	# summary panel
	var panel = Rect2(70, 108, W - 140, 348)
	ink_poly(self, rounded_pts(panel, 14.0), Color(0.02, 0.03, 0.1, 0.94), 1.8, Color(GOLD, 0.55))
	detail_panel_chrome(panel, GOLD, "CONTRACT DEBRIEF // " + str(flown.faction).to_upper())
	detail_scanlines(panel, 0.024)
	if won:
		detail_faction_emblem(panel.position + Vector2(panel.size.x - 58, 62),
			str(player.get("ship_id", selected_ship)), GOLD, 1.5)
	else:
		detail_derelict(panel.position + Vector2(panel.size.x - 86, 54), 0.5, -1.0, 0.75)
	draw_corner_brackets(panel.grow(3.0), Color(CYAN, 0.65), 20.0, 2.2)
	var ship_name = str(ship_def(str(player.get("ship_id", selected_ship))).name)
	text("RUN SUMMARY — %s · %s · %s%s" % [ship_name, str(flown.faction), str(STAGES[selected_stage].name), " · ZONES CLEARED %d" % run_zones_cleared if run_zones_cleared > 0 else ""], panel.position + Vector2(22, 32), 15, ICE,
		HORIZONTAL_ALIGNMENT_LEFT, 660.0)
	var stats = [
		["KILLS", str(run_kills)], ["TIME", fmt_time(total_run_time + run_time)],
		["SCORE", str(score)], ["BEST STREAK", "x%d" % best_chain],
		["POWER SHARDS", "◆ %d" % shards], ["SPECIALS USED", str(run_specials_used)],
		["ASCENSIONS", str(evo_count)], ["FUSIONS / OVERCLOCKS", "%d / %d" % [fusion_count, oc_count]],
	]
	for i in stats.size():
		var x = panel.position.x + 22 + (i % 4) * 196
		var y = panel.position.y + 66 + (i / 4) * 52
		text(str(stats[i][0]), Vector2(x, y), 11, Color(0.6, 0.72, 0.88), HORIZONTAL_ALIGNMENT_LEFT, 186.0)
		text(str(stats[i][1]), Vector2(x, y + 26), 22, Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT, 186.0)
	var pay = "POWER SHARDS ◆ %d    BANKED TOTAL ◆ %d" % [last_salvage, salvage]
	if last_auto_salvage > 0:
		pay += "    (includes bonus Power Shards ◆ %d)" % last_auto_salvage
	if contract_bonus_paid > 0:
		pay += "    (includes daily contract bonus ◆ %d Power Shards)" % contract_bonus_paid
	elif contract_active:
		pay += "    (daily contract: %s)" % ("bonus already claimed today" if won else "win to claim the bonus")
	text(pay, panel.position + Vector2(22, 196), 15, GOLD, HORIZONTAL_ALIGNMENT_LEFT, panel.size.x - 44)
	if not new_records.is_empty():
		text("★ NEW RECORD: " + "   ·   ".join(PackedStringArray(new_records)),
			panel.position + Vector2(22, 220), 14, GREEN, HORIZONTAL_ALIGNMENT_LEFT, panel.size.x - 44)
	else:
		text("Best score %d · Best kills %d" % [best_score, best_kills],
			panel.position + Vector2(22, 220), 13, Color(0.7, 0.8, 0.92), HORIZONTAL_ALIGNMENT_LEFT, panel.size.x - 44)
	# Ending placeholder (Dec 25): faction ending at full completion;
	# secret living-sun ending only on a zero-damage full run.
	var untouched = run_damage_taken <= 0.0 and run_hits_taken == 0
	var ending_txt = ""
	if won and campaign_complete() and untouched:
		ending_txt = "SECRET ENDING — LIVING SUN: The shards choose you. You become a living sun."
	elif won and campaign_complete():
		ending_txt = "ENDING — %s: %s" % [str(flown.faction).to_upper(), str(flown.ending)]
	elif won:
		ending_txt = "ENDING LOCKED: collect all eight shards for %s. (%d/8 recovered)" % [str(flown.faction), fragments_recovered.size()]
	else:
		ending_txt = "ENDING LOCKED: %s" % str(flown.plan)
	if untouched:
		ending_txt += "  ·  UNTOUCHED RUN — zero damage."
	else:
		ending_txt += "  ·  Damage taken %d (%d hits)." % [int(roundf(run_damage_taken)), run_hits_taken]
	draw_wrapped_text(ending_txt, panel.position + Vector2(22, 238), 12,
		GOLD if won and campaign_complete() else Color(0.82, 0.88, 0.97), panel.size.x - 44)
	# build recap icons
	text("FINAL BUILD", panel.position + Vector2(22, 272), 12, GOLD, HORIZONTAL_ALIGNMENT_LEFT, 200.0)
	var entries = build_entries()
	if entries.is_empty():
		text("Stock cannons only.", panel.position + Vector2(22, 298), 13, Color(0.65, 0.72, 0.85),
			HORIZONTAL_ALIGNMENT_LEFT, 400.0)
	for i in entries.size():
		var e: Dictionary = entries[i]
		var x = panel.position.x + 22 + (i % 4) * 196
		var y = panel.position.y + 282 + (i / 4) * 34
		var border = CYAN if e.cat == "WEAPON" else GREEN
		ink_poly(self, rounded_pts(Rect2(x, y, 186, 32), 7.0), Color(1, 1, 1, 0.06), 1.4, border)
		draw_upgrade_icon(e.icons[0], Vector2(x + 17, y + 16), 0.38)
		var tx = x + 32.0
		if e.icons.size() > 1:
			draw_upgrade_icon(e.icons[1], Vector2(x + 43, y + 16), 0.38)
			tx = x + 58.0
		var label: String = e.name
		if label.length() > 20:
			label = label.substr(0, 20)
		text(("%s %s" % [label, ROMAN[clampi(int(e.lvl) - 1, 0, ROMAN.size() - 1)]]) if e.has("asc") else "%s LV%d" % [label, int(e.lvl)], Vector2(tx, y + 15 if e.has("asc") else y + 20), 10, GOLD if e.has("asc") else Color.WHITE,
			HORIZONTAL_ALIGNMENT_LEFT, x + 182 - tx)
		if e.has("asc"):
			var sdesc: String = str(e.get("desc", ""))
			if sdesc.length() > 34:
				sdesc = sdesc.substr(0, 34) + "…"
			text(sdesc, Vector2(tx, y + 27), 7, Color(0.75, 0.85, 0.95), HORIZONTAL_ALIGNMENT_LEFT, x + 182 - tx)
	var cheapest = -1
	for node in META_NODES:
		if not meta_unlocks.has(node.id) and salvage >= int(node.cost):
			cheapest = int(node.cost)
			break
	if cheapest >= 0:
		text("New Merc Loadout unlock available — U on the title screen.", Vector2(0, 468), 14, GREEN)
	text("Arrows/D-pad choose · Enter/A confirm · R run again · ESC/B title" if pad_active else "Arrows choose · Enter/click confirm · R run again · ESC title",
		Vector2(0, 496), 13, Color(0.55, 0.62, 0.75))
	if won:
		# Plain fresh-start terms (Christopher, Dec 24): no upgrade carry-over.
		var cont_note = "CONTINUE: fresh build in Zone 2 — upgrades do not carry over · same ship · Power Shards already banked" if can_continue() else "Zone 3 is not in this demo yet. Keelstar is secured."
		text(cont_note, Vector2(0, 526), 14, Color(0.85, 0.95, 0.92))
	var labels = summary_labels()
	for i in labels.size():
		var r = summary_button_rect(i)
		var locked_cont = won and i == 0 and not can_continue()
		draw_card_frame(r, i == summary_sel and not locked_cont, GOLD if i == 0 else CYAN, Color(0.04, 0.08, 0.18, 0.94))
		var lbl_col = Color(0.45, 0.5, 0.6) if locked_cont else (GOLD if i == summary_sel else Color.WHITE)
		text(labels[i], r.position + Vector2(0, 29), 15 if won else 16, lbl_col,
			HORIZONTAL_ALIGNMENT_CENTER, r.size.x)


func draw_records() -> void:
	draw_menu_backdrop(0.66)
	text_ink("RECORDS", Vector2(0, 56), 40, GOLD, 8)
	text("Every contract leaves a mark. ESC / B / click: back", Vector2(0, 84), 14, Color(0.65, 0.72, 0.85))
	var overall = record_for("overall")
	var panel = Rect2(70, 100, W - 140, 118)
	ink_poly(self, rounded_pts(panel, 12.0), Color(0.16, 0.12, 0.02, 0.94), 1.8, Color(GOLD, 0.6))
	detail_panel_chrome(panel, GOLD, "CONTRACT LEDGER // ALL RUNNERS")
	draw_corner_brackets(panel.grow(3.0), Color(CYAN, 0.6), 16.0, 2.0)
	text("OVERALL", panel.position + Vector2(20, 30), 17, GOLD, HORIZONTAL_ALIGNMENT_LEFT, 200.0)
	# Great-shard ledger: magic-type sprites, lit once recovered.
	for i in 8:
		var fid = ["emberheart", "keelstar", "veilfire", "palecrown",
			"forgeheart", "gildedseed", "widowseye", "firstlight"][i]
		var got_shard = bool(fragments_recovered.get(fid, false))
		intro_painted(fragment_icon(i),
			panel.position + Vector2(560 + i * 34, 24), 32.0,
			Color.WHITE if got_shard else Color(0.22, 0.24, 0.34, 0.85))
	text("Runs %d · Wins %d · Total kills %d · Best kills %d" % [int(overall.runs), int(overall.wins), int(overall.kills), int(overall.best_kills)],
		panel.position + Vector2(20, 56), 15, Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT, panel.size.x - 40)
	text("Fastest clear %s · Fastest boss kill %s · Longest survival %s · Best streak x%d" % [
		fmt_time(float(overall.best_clear)), fmt_time(float(overall.fastest_boss)),
		fmt_time(float(overall.longest)), int(overall.best_streak)],
		panel.position + Vector2(20, 80), 15, Color(0.85, 0.9, 0.98), HORIZONTAL_ALIGNMENT_LEFT, panel.size.x - 40)
	# Endings ledger: 8 faction endings + secret living sun (Dec 25).
	var ending_count = 0
	for ship_e in SHIPS:
		if bool(endings_unlocked.get(str(ship_e.faction_id), false)):
			ending_count += 1
	if bool(endings_unlocked.get("secret", false)):
		ending_count += 1
	text("ENDINGS %d/9" % ending_count, panel.position + Vector2(20, 104), 12, GOLD,
		HORIZONTAL_ALIGNMENT_LEFT, 110.0)
	for i in SHIPS.size():
		var ship_e2: Dictionary = SHIPS[i]
		var got = bool(endings_unlocked.get(str(ship_e2.faction_id), false))
		text(("★ " if got else "· ") + str(ship_e2.faction_short),
			panel.position + Vector2(118 + i * 78, 104), 9,
			GOLD if got else Color(0.5, 0.56, 0.68), HORIZONTAL_ALIGNMENT_CENTER, 78.0)
	var secret_got = bool(endings_unlocked.get("secret", false))
	text(("★ " if secret_got else "· ") + "LIVING SUN", panel.position + Vector2(118 + 8 * 78, 104), 9,
		Color(1.0, 0.85, 0.4) if secret_got else Color(0.5, 0.56, 0.68),
		HORIZONTAL_ALIGNMENT_CENTER, 78.0)
	for i in SHIPS.size():
		var ship: Dictionary = SHIPS[i]
		var r = Rect2(70 + (i % 2) * 420, 232 + (i / 2) * 92, 400, 86)
		var owned = ship_unlocked(ship.id)
		var demo_locked = not owned and not bool(ship.get("demo", true))
		ink_poly(self, rounded_pts(r, 10.0), Color(0.03, 0.05, 0.12, 0.93), 1.6,
			Color(GOLD, 0.7) if selected_ship == ship.id else Color(1, 1, 1, 0.22))
		detail_rivets(r, ship_faction_color(str(ship.id)))
		draw_line(r.position + Vector2(10, 3), r.position + Vector2(r.size.x - 10, 3),
			Color(ship_faction_color(str(ship.id)), 0.8), 2.4, true)
		detail_faction_emblem(r.position + Vector2(r.size.x - 30, 30), str(ship.id),
			ship_faction_color(str(ship.id)), 1.05)
		var tint = Color.WHITE if owned else Color(0.015, 0.015, 0.04, 0.97)
		if not owned:
			draw_hero(r.position + Vector2(46, 45), -PI / 2, Color(0.25, 0.75, 1.0, 0.4), 0.52, ship.id)
		draw_hero(r.position + Vector2(44, 43), -PI / 2, tint, 0.52, ship.id)
		text("???" if demo_locked else str(ship.name), r.position + Vector2(88, 26), 15,
			Color.WHITE if owned else Color(0.6, 0.64, 0.74), HORIZONTAL_ALIGNMENT_LEFT, 300.0)
		var ending_got = bool(endings_unlocked.get(str(ship.faction_id), false))
		text(str(ship.faction) + (" · ★ ENDING" if ending_got else ""),
			r.position + Vector2(88, 42), 10, GOLD if ending_got else Color(ship_faction_color(str(ship.id)), 0.95),
			HORIZONTAL_ALIGNMENT_LEFT, 300.0)
		if demo_locked:
			text("Locked hull. No records yet.", r.position + Vector2(88, 62), 12, Color(0.55, 0.6, 0.72),
				HORIZONTAL_ALIGNMENT_LEFT, 300.0)
		else:
			var rec = record_for(str(ship.id))
			if int(rec.runs) == 0:
				text("No runs yet. The contract board is blank.", r.position + Vector2(88, 62), 12,
					Color(0.65, 0.72, 0.85), HORIZONTAL_ALIGNMENT_LEFT, 300.0)
			else:
				text("Runs %d · Wins %d · Best kills %d · Streak x%d" % [int(rec.runs), int(rec.wins), int(rec.best_kills), int(rec.best_streak)],
					r.position + Vector2(88, 60), 12, Color(0.88, 0.92, 0.98), HORIZONTAL_ALIGNMENT_LEFT, 304.0)
				text("Clear %s · Boss %s · Survival %s" % [fmt_time(float(rec.best_clear)), fmt_time(float(rec.fastest_boss)), fmt_time(float(rec.longest))],
					r.position + Vector2(88, 78), 12, GOLD, HORIZONTAL_ALIGNMENT_LEFT, 304.0)
