extends Node2D
## Starfall Corridor — Godot 4 port of the HTML5 demo.
## Demo scope: ONE zone (Asteroid Belt), 320 kills, Boulder King boss (guaranteed by 5:00).
## Ball x Pit rules: powers cap LV3, 4 weapon + 4 passive slots,
## evolutions only via Fusion Reactor dropped by mini-boss squadrons.
## Everything is procedural: _draw art + synthesized audio, no asset files.

const W := 960.0
const H := 640.0
const GOAL := 320
const BOSS_TIME := 300.0 # boss guaranteed by 5:00
const UPGRADE_EVERY := 25
const ENEMY_CAP := 48

const UPGRADES := [
	{"id": "ion", "cat": "WEAPON", "name": "Ion Cannon", "desc": "Constant thick ion beam in your aim direction. Each level: wider, stronger."},
	{"id": "railgun", "cat": "WEAPON", "name": "Railgun", "desc": "Shots pierce +1 enemy and hit 35% harder. One slug, whole line."},
	{"id": "seeker", "cat": "WEAPON", "name": "Seeker Missiles", "desc": "Launch homing missiles every 1.6s that hunt the nearest rogue."},
	{"id": "gravity", "cat": "WEAPON", "name": "Gravity Well", "desc": "Periodic gravity pulse drags enemies together and crushes them."},
	{"id": "tesla", "cat": "WEAPON", "name": "Tesla Coil", "desc": "Electric dome zaps enemies that get close. Personal space, enforced."},
	{"id": "torpedo", "cat": "WEAPON", "name": "Nova Torpedoes", "desc": "Hits detonate bigger. Splash damage up, crowds evaporate."},
	{"id": "rapid", "cat": "WEAPON", "name": "Overclocked Cannons", "desc": "Cannons cycle 55% faster. More bullets, more shredding."},
	{"id": "split", "cat": "WEAPON", "name": "Split Shot", "desc": "+1 projectile per volley in a widening fan."},
	{"id": "ricochet", "cat": "WEAPON", "name": "Ricochet Rounds", "desc": "Shots bounce off corridor walls, +45% damage per bounce."},
	{"id": "damage", "cat": "WEAPON", "name": "Heavy Pulse", "desc": "+85% damage and bigger glowing slugs."},
	{"id": "explosive", "cat": "WEAPON", "name": "Nova Rounds", "desc": "Every hit detonates, splashing nearby enemies."},
	{"id": "pierce", "cat": "WEAPON", "name": "Lance Rounds", "desc": "Shots punch straight through enemies. Line them up."},
	{"id": "chain", "cat": "WEAPON", "name": "Chain Lightning", "desc": "Hits arc purple lightning to +1 nearby enemy, 80% damage."},
	{"id": "drone", "cat": "WEAPON", "name": "Orbit Drone", "desc": "A drone orbits your ship and auto-fires at the nearest enemy."},
	{"id": "reactor", "cat": "PASSIVE", "name": "Reactor Core", "desc": "+18% fire rate and +10% damage."},
	{"id": "armor", "cat": "PASSIVE", "name": "Armor Plating", "desc": "+30 max hull and repair 30."},
	{"id": "targeting", "cat": "PASSIVE", "name": "Targeting Computer", "desc": "+12% crit chance. Weak points, highlighted."},
	{"id": "speed", "cat": "PASSIVE", "name": "Ion Thrusters", "desc": "+20% move speed. Outrun darts, thread bullet gaps."},
	{"id": "magnet", "cat": "PASSIVE", "name": "Shard Vacuum", "desc": "Shards fly to you from across the corridor."},
	{"id": "shield", "cat": "PASSIVE", "name": "Aegis Shield", "desc": "Blocks one hit completely, shockwaves enemy bullets away."},
	{"id": "dash", "cat": "PASSIVE", "name": "Dash Capacitor", "desc": "Dash recharges 45% faster. More i-frames, more style."},
	{"id": "crit", "cat": "PASSIVE", "name": "Crit Core", "desc": "+25% crit chance. Crits deal 3.5x, gold starburst."},
	{"id": "heal", "cat": "PASSIVE", "name": "Repair Nanites", "desc": "Restore 50 hull, +15 max hull. Tankier for the boss."},
]

# Evolutions/fusions: [id, name, component_a, component_b, desc]
const EVOLUTIONS := [
	["pinball", "Pinball Barrage", "split", "ricochet", "Shots bounce enemy-to-enemy, gaining damage. Pure chaos."],
	["stormnova", "Storm Nova", "explosive", "chain", "Nova explosions arc lightning onward. Every kill starts a storm."],
	["railstorm", "Railstorm", "pierce", "rapid", "Piercing shots 45% faster, 40% harder. A river of lances."],
	["carrier", "Carrier Wing", "split", "drone", "+2 orbit drones, drones fire split shots. Your squadron."],
	["executioner", "Executioner", "crit", "damage", "Crits deal 6x, crit chance +15%. Bosses fear you."],
	["ionstorm", "Ion Storm", "ion", "reactor", "Ion arcs jump +2 targets, fire rate +25%."],
	["godslug", "Godslug", "railgun", "targeting", "Railgun slugs pierce everything, crits 6x."],
	["swarm", "Missile Swarm", "seeker", "split", "+3 seeker launchers. The sky fills with missiles."],
	["singularity", "Singularity", "gravity", "magnet", "Gravity wells twice as strong, shards from everywhere."],
	["aegisfield", "Aegis Field", "tesla", "shield", "+1 shield, Tesla dome doubles. Nothing touches you."],
	["supernova", "Supernova", "torpedo", "explosive", "Every hit is a star going off. Splash +2, damage +30%."],
	["hive", "Hive Carrier", "drone", "reactor", "+2 drones, split drone shots, fire rate +15%."],
]

var state := "title" # title / playing / upgrade / warning / boss / dead / win
var paused := false
var player := {}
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
var boss := {}
var choices: Array = []
var upgrades := {}
var kills := 0
var run_kills := 0
var next_upgrade_at := UPGRADE_EVERY
var run_time := 0.0
var score := 0
var shards := 0
var multiplier := 1.0
var mult_timer := 0.0
var streak := 0
var streak_t := 0.0
var best_chain := 0
var evo_count := 0
var spawn_timer := 0.0
var banner_text := ""
var banner_t := 0.0
var warning_t := 0.0
var hurt_flash := 0.0
var shake := 0.0
var shake_on := true
var autofire := false
var music_on := true
var sfx_on := true
var reactor_mode := false
var pre_upgrade_state := "playing"
var time := 0.0
var best_score := 0
var best_kills := 0
var pickup_combo := 0
var pickup_combo_t := 0.0
var font: Font

var music_player: AudioStreamPlayer
var sfx_players: Array = []
var sfx_idx := 0
var snd_boom: AudioStreamWAV
var snd_boom_big: AudioStreamWAV
var snd_ping: AudioStreamWAV
var snd_shoot: AudioStreamWAV
var snd_hit: AudioStreamWAV
var snd_warn: AudioStreamWAV
var last_shoot_sfx := 0.0


func _ready() -> void:
	randomize()
	font = ThemeDB.fallback_font
	_load_best()
	_make_stars()
	_make_audio()
	reset_player()
	state = "title"


func _make_stars() -> void:
	stars.clear()
	for i in 130:
		stars.append({"x": randf() * W, "y": randf() * H, "s": 0.4 + randf() * 2.0, "v": 40.0 + randf() * 140.0})


func reset_player() -> void:
	player = {
		"pos": Vector2(W / 2, H - 110), "vel": Vector2.ZERO, "r": 14.0,
		"hp": 100.0, "max_hp": 100.0, "speed": 285.0, "fire_rate": 8.0, "fire_timer": 0.0,
		"damage": 1.25, "projectiles": 1, "ricochet": 0, "magnet": 70.0, "shield": 0,
		"crit": 0.05, "crit_mult": 3.0, "bullet_r": 4.0, "explosive": 0, "pierce": 0,
		"chain": 0, "drones": 0, "drone_split": 0, "drone_timer": 0.0, "storm_nova": 0,
		"ion": 0, "ion_tick": 0.0, "seekers": 0, "seeker_timer": 0.0,
		"gravity": 0, "gravity_timer": 0.0, "tesla": 0, "tesla_timer": 0.0,
		"dash_cd": 0.0, "dash_cd_max": 1.6, "dash_time": 0.0, "invuln": 0.0, "angle": -PI / 2,
	}


func start_run() -> void:
	reset_player()
	bullets.clear(); ebullets.clear(); enemies.clear(); particles.clear()
	pickups.clear(); floaters.clear(); rings.clear(); arcs.clear(); afterimages.clear()
	boss = {}; choices = []; upgrades = {}
	kills = 0; run_kills = 0; next_upgrade_at = UPGRADE_EVERY
	run_time = 0.0; score = 0; shards = 0; multiplier = 1.0; mult_timer = 0.0
	streak = 0; best_chain = 0; evo_count = 0; spawn_timer = 0.0
	banner_text = "ASTEROID BELT"; banner_t = 2.2
	paused = false
	state = "playing"
	if music_on and not music_player.playing:
		music_player.play()


func corridor_half(y: float) -> float:
	return 330.0 + sin(y * 0.006 + time * 0.25) * 45.0


# ---------------------------------------------------------------- input
func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		var k: int = event.keycode
		if state == "title" and (k == KEY_ENTER or k == KEY_SPACE):
			start_run()
		elif (state == "dead" or state == "win") and k == KEY_R:
			start_run()
		elif state == "upgrade" and k >= KEY_1 and k <= KEY_3:
			choose_upgrade(k - KEY_1)
		elif k == KEY_P or k == KEY_ESCAPE:
			if state in ["playing", "boss", "warning"]:
				paused = not paused
		elif k == KEY_F:
			autofire = not autofire
		elif k == KEY_M:
			music_on = not music_on
			if music_on:
				music_player.play()
			else:
				music_player.stop()
		elif k == KEY_V:
			sfx_on = not sfx_on
		elif k == KEY_X:
			shake_on = not shake_on
		elif k == KEY_G:
			var mode := DisplayServer.window_get_mode()
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if mode == DisplayServer.WINDOW_MODE_FULLSCREEN else DisplayServer.WINDOW_MODE_FULLSCREEN)
		elif paused and k == KEY_R:
			start_run()
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var mp: Vector2 = get_global_mouse_position()
		if state == "title":
			start_run()
		elif state == "upgrade":
			for i in choices.size():
				if card_rect(i).has_point(mp):
					choose_upgrade(i)
					break
		elif state in ["dead", "win"]:
			start_run()


func card_rect(i: int) -> Rect2:
	return Rect2(70 + i * 285, 190, 260, 240)


# ---------------------------------------------------------------- update
func _process(delta: float) -> void:
	time += delta
	if banner_t > 0.0:
		banner_t -= delta
	if hurt_flash > 0.0:
		hurt_flash -= delta * 2.0
	shake = maxf(0.0, shake - delta * 40.0)
	for s in stars:
		s.y = fmod(s.y + s.v * delta, H)
	if not paused:
		match state:
			"playing", "boss":
				run_time += delta
				update_player(delta)
				update_weapons(delta)
				update_enemies(delta)
				update_bullets(delta)
				update_pickups(delta)
				if state == "playing":
					update_spawning(delta)
					if run_time >= BOSS_TIME:
						spawn_boss()
				else:
					update_boss(delta)
			"warning":
				warning_t -= delta
				update_player(delta)
				update_bullets(delta)
				if warning_t <= 0.0:
					state = "boss"
	update_fx(delta)
	queue_redraw()


func update_player(delta: float) -> void:
	var dir := Vector2.ZERO
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT): dir.x -= 1
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT): dir.x += 1
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP): dir.y -= 1
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN): dir.y += 1
	dir = dir.normalized()
	var mouse := get_global_mouse_position()
	player.angle = (mouse - player.pos).angle()
	player.dash_cd = maxf(0.0, player.dash_cd - delta)
	player.invuln = maxf(0.0, player.invuln - delta)
	var dashing: bool = Input.is_key_pressed(KEY_SHIFT) or Input.is_key_pressed(KEY_SPACE)
	if dashing and player.dash_cd <= 0.0 and dir != Vector2.ZERO:
		player.dash_time = 0.18
		player.dash_cd = player.dash_cd_max
		player.vel = dir * player.speed * 3.4
	if player.dash_time > 0.0:
		player.dash_time -= delta
		afterimages.append({"pos": player.pos, "angle": player.angle, "life": 0.3})
	else:
		player.vel = player.vel.lerp(dir * player.speed, minf(1.0, delta * 10.0))
	player.pos += player.vel * delta
	var half := corridor_half(player.pos.y) - 24.0
	player.pos.x = clampf(player.pos.x, W / 2 - half, W / 2 + half)
	player.pos.y = clampf(player.pos.y, 70.0, H - 35.0)
	# main cannons
	player.fire_timer -= delta
	var firing: bool = autofire or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
	if firing and player.fire_timer <= 0.0:
		player.fire_timer = 1.0 / player.fire_rate
		fire_volley(player.pos, player.angle)
		if time - last_shoot_sfx > 0.09:
			last_shoot_sfx = time
			play_sfx(snd_shoot, -18.0)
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


func fire_volley(from: Vector2, angle: float) -> void:
	var n: int = player.projectiles
	for i in n:
		var spread := 0.0
		if n > 1:
			spread = lerpf(-0.14, 0.14, float(i) / float(n - 1)) * (1.0 + n * 0.25)
		var a := angle + spread
		bullets.append({
			"pos": from + Vector2.from_angle(a) * 18.0,
			"vel": Vector2.from_angle(a) * 720.0,
			"r": player.bullet_r, "dmg": player.damage, "pierce": player.pierce,
			"ricochet": player.ricochet, "life": 1.4, "hit": [],
		})


func update_weapons(delta: float) -> void:
	# Ion Cannon: constant thick beam in aim direction, wider/stronger per level
	if player.ion > 0:
		player.ion_tick -= delta
		if player.ion_tick <= 0.0:
			player.ion_tick = 0.1
			var dir := Vector2.from_angle(player.angle)
			var width := 10.0 + player.ion * 9.0
			for e in enemies.duplicate():
				var rel: Vector2 = e.pos - player.pos
				var along := rel.dot(dir)
				if along > 0.0 and along < 760.0 and absf(rel.cross(dir)) < width + e.r:
					damage_enemy(e, player.damage * (0.55 + player.ion * 0.45), false)
			if not boss.is_empty():
				var rel2: Vector2 = boss.pos - player.pos
				var along2 := rel2.dot(dir)
				if along2 > 0.0 and along2 < 760.0 and absf(rel2.cross(dir)) < width + boss.r:
					damage_boss(player.damage * (0.55 + player.ion * 0.45))
	# Tesla Coil dome
	if player.tesla > 0:
		player.tesla_timer -= delta
		if player.tesla_timer <= 0.0:
			player.tesla_timer = 0.32
			var radius := 150.0 + player.tesla * 30.0
			var targets: Array = []
			for e in enemies:
				if e.pos.distance_to(player.pos) < radius + e.r:
					targets.append(e)
			targets.sort_custom(func(a, b): return a.pos.distance_to(player.pos) < b.pos.distance_to(player.pos))
			for i in mini(targets.size(), 1 + player.tesla):
				var e = targets[i]
				add_arc(player.pos, e.pos, Color(0.49, 0.98, 1.0), 3.0)
				damage_enemy(e, player.damage * 1.1, false)
	# Seeker missiles
	if player.seekers > 0:
		player.seeker_timer -= delta
		if player.seeker_timer <= 0.0:
			player.seeker_timer = 1.6
			for i in player.seekers:
				bullets.append({
					"pos": player.pos, "vel": Vector2.from_angle(player.angle + randf_range(-0.7, 0.7)) * 260.0,
					"r": 6.0, "dmg": player.damage * 2.2, "pierce": 0, "ricochet": 0,
					"life": 3.0, "hit": [], "seeker": true,
				})
	# Gravity well pulse
	if player.gravity > 0:
		player.gravity_timer -= delta
		if player.gravity_timer <= 0.0:
			player.gravity_timer = 3.2
			var center := player.pos + Vector2.from_angle(player.angle) * 240.0
			rings.append({"pos": center, "r": 10.0, "grow": 420.0, "life": 0.45, "max": 0.45, "color": Color(0.7, 0.53, 1.0)})
			for e in enemies.duplicate():
				var d: float = e.pos.distance_to(center)
				if d < 230.0:
					e.pos = e.pos.lerp(center, 0.45)
					damage_enemy(e, player.damage * (1.2 + player.gravity), false)
	# Orbit drones
	if player.drones > 0:
		player.drone_timer -= delta
		if player.drone_timer <= 0.0:
			player.drone_timer = 0.55
			for i in player.drones:
				var dp := drone_pos(i)
				var target := nearest_enemy(dp)
				if target != null:
					var a: float = (target.pos - dp).angle()
					bullets.append({
						"pos": dp, "vel": Vector2.from_angle(a) * 680.0, "r": 3.5,
						"dmg": player.damage * 0.8, "pierce": 0, "ricochet": 0, "life": 1.2, "hit": [],
					})
					if player.drone_split > 0:
						bullets.append({
							"pos": dp, "vel": Vector2.from_angle(a + 0.16) * 680.0, "r": 3.5,
							"dmg": player.damage * 0.8, "pierce": 0, "ricochet": 0, "life": 1.2, "hit": [],
						})


func drone_pos(i: int) -> Vector2:
	var a := time * 2.4 + TAU * float(i) / float(maxi(1, player.drones))
	return player.pos + Vector2.from_angle(a) * 52.0


func nearest_enemy(from: Vector2):
	var best = null
	var bd := 1e9
	for e in enemies:
		var d: float = e.pos.distance_squared_to(from)
		if d < bd:
			bd = d
			best = e
	return best


# ---------------------------------------------------------------- enemies
func update_spawning(delta: float) -> void:
	spawn_timer -= delta
	var interval := clampf(0.85 - kills * 0.0016, 0.28, 0.85)
	if spawn_timer <= 0.0 and enemies.size() < ENEMY_CAP:
		spawn_timer = interval
		spawn_enemy()
		if kills > 140 and randf() < 0.5:
			spawn_enemy()


func spawn_enemy(force_type := "") -> Dictionary:
	var roll := randf()
	var type := "drifter"
	if force_type != "":
		type = force_type
	elif kills >= 120 and roll < 0.14:
		type = "bulwark"
	elif kills >= 70 and roll < 0.34:
		type = "weaver"
	elif kills >= 30 and roll < 0.58:
		type = "dart"
	elif roll < 0.68:
		type = "mine"
	var side := -1.0 if randf() < 0.5 else 1.0
	var e := {
		"pos": Vector2(W / 2 + side * randf() * 260.0, -30.0), "vel": Vector2.ZERO,
		"type": type, "t": randf() * TAU, "fire": 1.0 + randf() * 2.0,
		"variant": randi() % 4, "seed": randf(), "reactor": false, "flash": 0.0,
	}
	match type:
		"drifter": e.merge({"r": 16.0, "hp": 3.0, "speed": 62.0, "score": 100, "color": Color(1.0, 0.36, 0.88)})
		"dart": e.merge({"r": 11.0, "hp": 2.0, "speed": 155.0, "score": 150, "color": Color(1.0, 0.82, 0.4)})
		"weaver": e.merge({"r": 15.0, "hp": 5.0, "speed": 78.0, "score": 250, "color": Color(0.7, 0.53, 1.0)})
		"bulwark": e.merge({"r": 27.0, "hp": 16.0, "speed": 34.0, "score": 500, "color": Color(1.0, 0.47, 0.28)})
		"mine": e.merge({"r": 13.0, "hp": 2.0, "speed": 26.0, "score": 100, "color": Color(1.0, 0.22, 0.38)})
	e.hp = roundf(e.hp * (1.15 + kills * 0.004))
	e.max_hp = e.hp
	enemies.append(e)
	return e


func update_enemies(delta: float) -> void:
	for e in enemies.duplicate():
		e.t += delta
		e.flash = maxf(0.0, e.flash - delta * 6.0)
		var to_player: Vector2 = player.pos - e.pos
		match e.type:
			"drifter":
				e.vel = Vector2(sin(e.t * 1.7 + e.seed * 9.0) * 45.0, e.speed)
			"dart":
				e.vel = to_player.normalized() * e.speed
			"weaver":
				e.vel = Vector2(sin(e.t * 2.6) * 130.0, e.speed)
				e.fire -= delta
				if e.fire <= 0.0 and e.pos.y > 0.0:
					e.fire = 2.2 + randf()
					ebullets.append({"pos": e.pos, "vel": to_player.normalized() * 240.0, "r": 5.0, "life": 4.0})
			"bulwark":
				e.vel = Vector2(signf(to_player.x) * 18.0, e.speed)
				e.fire -= delta
				if e.fire <= 0.0 and e.pos.y > 0.0:
					e.fire = 2.8
					for a in [-0.25, 0.0, 0.25]:
						ebullets.append({"pos": e.pos + Vector2(0, 20), "vel": Vector2.from_angle(to_player.angle() + a) * 210.0, "r": 5.0, "life": 4.0})
			"mine":
				e.vel = to_player.normalized() * e.speed + Vector2(0, 18)
		e.pos += e.vel * delta
		if e.pos.y > H + 60.0:
			enemies.erase(e)
			continue
		if e.pos.distance_to(player.pos) < e.r + player.r:
			if e.type == "mine":
				burst(e.pos, e.color, 26, 300.0)
				enemies.erase(e)
			damage_player(14.0 if e.type == "bulwark" else 10.0)


func spawn_boss() -> void:
	if state == "boss" or state == "warning":
		return
	warning_t = 2.6
	state = "warning"
	play_sfx(snd_warn, -6.0)
	var bhp := 270.0
	boss = {"pos": Vector2(W / 2, 105.0), "r": 58.0, "hp": bhp, "max_hp": bhp, "t": 0.0, "fire": 1.5, "spawn": 3.0}


func update_boss(delta: float) -> void:
	if boss.is_empty():
		return
	boss.t += delta
	boss.pos.x = W / 2 + sin(boss.t * 0.45) * 190.0
	boss.pos.y = 105.0 + sin(boss.t * 0.9) * 22.0
	boss.fire -= delta
	if boss.fire <= 0.0:
		boss.fire = 1.15 if boss.hp > boss.max_hp * 0.5 else 0.8
		var base: float = (player.pos - boss.pos).angle()
		for a in [-0.35, -0.17, 0.0, 0.17, 0.35]:
			ebullets.append({"pos": boss.pos + Vector2(0, 40), "vel": Vector2.from_angle(base + a) * 225.0, "r": 6.0, "life": 5.0})
	boss.spawn -= delta
	if boss.spawn <= 0.0:
		boss.spawn = 4.5
		spawn_enemy("drifter")
		spawn_enemy("dart")
	if boss.pos.distance_to(player.pos) < boss.r + player.r:
		damage_player(18.0)


func damage_boss(amount: float) -> void:
	if boss.is_empty() or state != "boss":
		return
	boss.hp -= amount
	if boss.hp <= 0.0:
		burst(boss.pos, Color(1.0, 0.95, 0.69), 90, 420.0)
		burst(boss.pos, Color(1.0, 0.47, 0.28), 70, 340.0)
		rings.append({"pos": boss.pos, "r": 30.0, "grow": 900.0, "life": 0.6, "max": 0.6, "color": Color(1.0, 0.82, 0.4)})
		shake = maxf(shake, 12.0 if shake_on else 0.0)
		play_sfx(snd_boom_big, -2.0)
		score += 10000
		boss = {}
		ebullets.clear()
		enemies.clear()
		state = "win"
		save_best()


# ---------------------------------------------------------------- combat
func update_bullets(delta: float) -> void:
	for b in bullets.duplicate():
		b.life -= delta
		if b.get("seeker", false):
			var target = nearest_enemy(b.pos)
			if target != null:
				var want: Vector2 = (target.pos - b.pos).normalized() * 430.0
				b.vel = b.vel.lerp(want, minf(1.0, delta * 5.0))
			if randf() < 0.7:
				particles.append(mk_particle(b.pos, -b.vel * 0.15, Color(1.0, 0.6, 0.3), 0.3))
		b.pos += b.vel * delta
		# ricochet off corridor walls
		var half := corridor_half(b.pos.y)
		if absf(b.pos.x - W / 2) > half and b.ricochet > 0:
			b.ricochet -= 1
			b.vel.x = -b.vel.x
			b.dmg *= 1.45
			b.pos.x = W / 2 + signf(b.pos.x - W / 2) * half
		if b.life <= 0.0 or b.pos.y < -40.0 or b.pos.y > H + 40.0 or b.pos.x < -40.0 or b.pos.x > W + 40.0:
			bullets.erase(b)
			continue
		var consumed := false
		for e in enemies.duplicate():
			if e in b.hit:
				continue
			if b.pos.distance_to(e.pos) < b.r + e.r:
				b.hit.append(e)
				hit_enemy(e, b.dmg, b.pos)
				if b.pierce > 0:
					b.pierce -= 1
				else:
					consumed = true
				break
		if not consumed and not boss.is_empty() and state == "boss":
			if b.pos.distance_to(boss.pos) < b.r + boss.r:
				var crit := randf() < player.crit
				damage_boss(b.dmg * (player.crit_mult if crit else 1.0))
				consumed = true
		if consumed:
			bullets.erase(b)
	for b in ebullets.duplicate():
		b.life -= delta
		b.pos += b.vel * delta
		if b.life <= 0.0 or b.pos.y > H + 30.0 or b.pos.y < -30.0:
			ebullets.erase(b)
		elif b.pos.distance_to(player.pos) < b.r + player.r * 0.8:
			ebullets.erase(b)
			damage_player(9.0)


func hit_enemy(e: Dictionary, dmg: float, at: Vector2) -> void:
	var crit := randf() < player.crit
	var total := dmg * (player.crit_mult if crit else 1.0)
	if crit:
		floaters.append({"pos": at + Vector2(0, -14), "text": str(int(total * 10)), "color": Color(1.0, 0.82, 0.4), "life": 0.7})
	# Chain Lightning: purple arcs to nearby enemies
	if player.chain > 0:
		var from: Vector2 = e.pos
		var chained: Array = [e]
		for i in player.chain:
			var best = null
			var bd := 190.0
			for other in enemies:
				if other in chained:
					continue
				var d: float = other.pos.distance_to(from)
				if d < bd:
					bd = d
					best = other
			if best == null:
				break
			add_arc(from, best.pos, Color(0.78, 0.45, 1.0), 3.5)
			chained.append(best)
			from = best.pos
			damage_enemy(best, total * 0.8, true)
	# Nova splash
	if player.explosive > 0:
		var radius := 55.0 + player.explosive * 28.0
		rings.append({"pos": at, "r": 8.0, "grow": radius * 3.2, "life": 0.28, "max": 0.28, "color": Color(1.0, 0.6, 0.3)})
		for other in enemies.duplicate():
			if other != e and other.pos.distance_to(at) < radius + other.r:
				damage_enemy(other, total * 0.6, true)
				if player.storm_nova > 0 and randf() < 0.5:
					add_arc(at, other.pos, Color(0.78, 0.45, 1.0), 2.5)
	damage_enemy(e, total, false)


func damage_enemy(e: Dictionary, amount: float, _from_chain: bool) -> void:
	if not enemies.has(e):
		return
	e.hp -= amount
	e.flash = 1.0
	if e.hp <= 0.0:
		kill_enemy(e)


func kill_enemy(e: Dictionary) -> void:
	enemies.erase(e)
	run_kills += 1
	streak += 1
	streak_t = 3.0
	best_chain = maxi(best_chain, streak)
	var streak_names := {25: "RAMPAGE", 50: "MASSACRE", 100: "UNSTOPPABLE", 150: "GATEKEEPER BAIT", 200: "CORRIDOR LEGEND"}
	if streak_names.has(streak):
		banner_text = streak_names[streak] + "  x" + str(streak)
		banner_t = 1.8
	var big: bool = e.type == "bulwark"
	play_sfx(snd_boom_big if big else snd_boom, -8.0 if big else -13.0)
	burst(e.pos, Color(1.0, 0.95, 0.69), 26 if big else 14, 340.0 if big else 260.0)
	burst(e.pos, Color(1.0, 0.47, 0.28), 34 if big else 18, 300.0 if big else 230.0)
	burst(e.pos, e.color, 44 if big else 24, 380.0 if big else 300.0)
	rings.append({"pos": e.pos, "r": 26.0 if big else 16.0, "grow": 720.0 if big else 520.0, "life": 0.34, "max": 0.34, "color": Color(1.0, 0.82, 0.4)})
	rings.append({"pos": e.pos, "r": 8.0, "grow": 480.0 if big else 340.0, "life": 0.42, "max": 0.42, "color": Color(1.0, 0.47, 0.28)})
	shake = maxf(shake, (10.0 if big else 4.2) if shake_on else 0.0)
	score += int(e.score * multiplier)
	shards += 8 if big else 1
	multiplier = minf(9.0, multiplier + 0.25)
	mult_timer = 3.0
	if e.reactor:
		pickups.append({"pos": e.pos, "vel": Vector2(0, 26), "r": 13.0, "reactor": true})
	elif randf() < 0.55:
		pickups.append({"pos": e.pos, "vel": Vector2(randf_range(-30, 30), 40), "r": 5.0, "reactor": false})
	if state == "playing":
		kills += 1
		if kills % 100 == 0 and kills < GOAL:
			for k in 2:
				var mb := spawn_enemy("bulwark")
				mb.r = 30.0
				mb.hp = 90.0
				mb.max_hp = 90.0
				mb.speed = 30.0
				mb.score = 1000
				mb.color = Color(1.0, 0.82, 0.4)
				mb.reactor = true
			banner_text = "MINI-BOSS SQUADRON"
			banner_t = 1.6
		if kills >= GOAL:
			spawn_boss()
		elif kills >= next_upgrade_at:
			next_upgrade_at += UPGRADE_EVERY
			offer_upgrades(false)


func damage_player(amount: float) -> void:
	if player.invuln > 0.0 or player.dash_time > 0.0 or state in ["dead", "win"]:
		return
	if player.shield > 0:
		player.shield -= 1
		player.invuln = 1.2
		burst(player.pos, Color(0.49, 0.98, 1.0), 40, 340.0)
		ebullets = ebullets.filter(func(b): return b.pos.distance_to(player.pos) > 190.0)
		rings.append({"pos": player.pos, "r": 20.0, "grow": 620.0, "life": 0.35, "max": 0.35, "color": Color(0.49, 0.98, 1.0)})
		floaters.append({"pos": player.pos + Vector2(0, -34), "text": "AEGIS!", "color": Color(0.49, 0.98, 1.0), "life": 0.9})
		return
	play_sfx(snd_hit, -8.0)
	player.hp -= amount
	player.invuln = 0.8
	hurt_flash = 1.0
	multiplier = 1.0
	mult_timer = 0.0
	shake = maxf(shake, 8.0 if shake_on else 0.0)
	burst(player.pos, Color(1.0, 0.22, 0.38), 20, 240.0)
	if player.hp <= 0.0:
		player.hp = 0.0
		burst(player.pos, Color.WHITE, 70, 340.0)
		state = "dead"
		save_best()


func update_pickups(delta: float) -> void:
	for p in pickups.duplicate():
		var d: float = p.pos.distance_to(player.pos)
		if d < player.magnet:
			p.vel = (player.pos - p.pos).normalized() * 420.0
		p.pos += p.vel * delta
		if d < player.r + p.r + 6.0:
			pickups.erase(p)
			if p.reactor:
				offer_upgrades(true)
			else:
				shards += 1
				pickup_combo += 1
				pickup_combo_t = 1.2
				play_sfx(snd_ping, -16.0, 1.0 + mini(pickup_combo, 12) * 0.06)
		elif p.pos.y > H + 30.0:
			pickups.erase(p)


# ---------------------------------------------------------------- upgrades
func owned_count(cat: String) -> int:
	var n := 0
	for u in UPGRADES:
		if u.cat == cat and upgrades.get(u.id, 0) > 0:
			n += 1
	return n


func available_evolutions() -> Array:
	var out: Array = []
	for ev in EVOLUTIONS:
		if upgrades.get(ev[0], 0) == 0 and upgrades.get(ev[2], 0) >= 3 and upgrades.get(ev[3], 0) >= 3:
			out.append({"id": ev[0], "cat": "EVOLUTION", "name": "EVOLUTION: " + ev[1], "desc": ev[4]})
	return out


func offer_upgrades(from_reactor: bool) -> void:
	if state == "dead" or state == "win":
		return
	reactor_mode = from_reactor
	if state in ["playing", "boss"]:
		pre_upgrade_state = state
	ebullets.clear()
	if from_reactor:
		choices = [{"id": "fission", "cat": "EVOLUTION", "name": "FISSION",
			"desc": "REACTOR: randomly level up 3 of your weapons/passives (max LV3)."}]
		var evos := available_evolutions()
		evos.shuffle()
		choices.append_array(evos.slice(0, 2))
		while choices.size() < 3:
			choices.append({"id": "salvage_r", "cat": "EVOLUTION", "name": "Salvage",
				"desc": "No evolution ready (need two LV3 components). +50 hull, +2000 score."})
	else:
		var pool: Array = []
		for u in UPGRADES:
			var lvl: int = upgrades.get(u.id, 0)
			if lvl >= 3:
				continue # LV3 cap, like Ball x Pit
			if lvl == 0 and u.cat == "WEAPON" and owned_count("WEAPON") >= 4:
				continue # 4 weapon slots
			if lvl == 0 and u.cat == "PASSIVE" and owned_count("PASSIVE") >= 4:
				continue # 4 passive slots
			pool.append(u)
		pool.shuffle()
		choices = pool.slice(0, 3)
		while choices.size() < 3:
			choices.append({"id": "salvage", "cat": "PASSIVE", "name": "Salvage",
				"desc": "Everything is maxed. +50 hull repair and +2000 score."})
	state = "upgrade"


func choose_upgrade(i: int) -> void:
	if i < 0 or i >= choices.size():
		return
	var u: Dictionary = choices[i]
	apply_upgrade(u.id)
	upgrades[u.id] = upgrades.get(u.id, 0) + 1
	if u.cat == "EVOLUTION":
		evo_count += 1
	banner_text = u.name.to_upper()
	banner_t = 1.6
	burst(player.pos, Color(1.0, 0.82, 0.4), 46, 320.0)
	burst(player.pos, Color(0.49, 0.98, 1.0), 30, 220.0)
	choices = []
	reactor_mode = false
	state = pre_upgrade_state


func apply_upgrade(id: String) -> void:
	match id:
		"ion": player.ion += 1
		"railgun": player.pierce += 1; player.damage *= 1.35
		"seeker": player.seekers += 1
		"gravity": player.gravity += 1
		"tesla": player.tesla += 1
		"torpedo": player.explosive += 1; player.bullet_r += 1.0
		"rapid": player.fire_rate *= 1.55
		"split": player.projectiles += 1
		"ricochet": player.ricochet += 1
		"damage": player.damage *= 1.85; player.bullet_r += 2.0
		"explosive": player.explosive += 1
		"pierce": player.pierce += 1
		"chain": player.chain += 1
		"drone": player.drones += 1
		"reactor": player.fire_rate *= 1.18; player.damage *= 1.10
		"armor":
			player.max_hp += 30.0
			player.hp = minf(player.max_hp, player.hp + 30.0)
		"targeting": player.crit += 0.12
		"speed": player.speed *= 1.2
		"magnet": player.magnet += 170.0
		"shield": player.shield += 1
		"dash": player.dash_cd_max *= 0.55
		"crit":
			player.crit += 0.25
			player.crit_mult = maxf(player.crit_mult, 3.5)
		"heal":
			player.max_hp += 15.0
			player.hp = minf(player.max_hp, player.hp + 50.0)
		"salvage", "salvage_r":
			player.hp = minf(player.max_hp, player.hp + 50.0)
			score += 2000
		"fission":
			var pool: Array = []
			for u in UPGRADES:
				var lvl: int = upgrades.get(u.id, 0)
				if lvl > 0 and lvl < 3:
					pool.append(u)
			pool.shuffle()
			var n := 0
			for u in pool.slice(0, 3):
				apply_upgrade(u.id)
				upgrades[u.id] = upgrades.get(u.id, 0) + 1
				n += 1
			if n == 0:
				score += 3000
		"pinball": player.ricochet += 3; player.damage *= 1.4
		"stormnova": player.storm_nova = 1; player.chain += 1
		"railstorm": player.fire_rate *= 1.45; player.damage *= 1.4
		"carrier": player.drones += 2; player.drone_split = 1
		"executioner": player.crit += 0.15; player.crit_mult = 6.0
		"ionstorm": player.chain += 2; player.fire_rate *= 1.25
		"godslug": player.pierce += 3; player.crit_mult = 6.0; player.damage *= 1.3
		"swarm": player.seekers += 3
		"singularity": player.gravity += 2; player.magnet += 260.0
		"aegisfield": player.shield += 1; player.tesla += 2
		"supernova": player.explosive += 2; player.damage *= 1.3
		"hive": player.drones += 2; player.drone_split = 1; player.fire_rate *= 1.15


# ---------------------------------------------------------------- fx
func mk_particle(pos: Vector2, vel: Vector2, color: Color, life: float) -> Dictionary:
	return {"pos": pos, "vel": vel, "color": color, "life": life, "max": life, "r": 1.0 + randf() * 2.5}


func burst(pos: Vector2, color: Color, n: int, speed: float) -> void:
	if particles.size() > 420:
		particles = particles.slice(particles.size() - 420)
	for i in n:
		var a := randf() * TAU
		var s := (0.25 + randf()) * speed
		particles.append(mk_particle(pos, Vector2.from_angle(a) * s, color, 0.35 + randf() * 0.45))


func add_arc(from: Vector2, to: Vector2, color: Color, width: float) -> void:
	var pts := PackedVector2Array()
	var segs := 7
	for i in segs + 1:
		var t := float(i) / float(segs)
		var p := from.lerp(to, t)
		if i > 0 and i < segs:
			p += Vector2(randf_range(-14, 14), randf_range(-14, 14))
		pts.append(p)
	arcs.append({"pts": pts, "life": 0.16, "color": color, "width": width})


func update_fx(delta: float) -> void:
	for p in particles.duplicate():
		p.life -= delta
		p.pos += p.vel * delta
		p.vel *= 0.92
		if p.life <= 0.0:
			particles.erase(p)
	for r in rings.duplicate():
		r.life -= delta
		r.r += r.grow * delta
		if r.life <= 0.0:
			rings.erase(r)
	for a in arcs.duplicate():
		a.life -= delta
		if a.life <= 0.0:
			arcs.erase(a)
	for f in floaters.duplicate():
		f.life -= delta
		f.pos.y -= 42.0 * delta
		if f.life <= 0.0:
			floaters.erase(f)
	for a in afterimages.duplicate():
		a.life -= delta
		if a.life <= 0.0:
			afterimages.erase(a)


# ---------------------------------------------------------------- save
func save_best() -> void:
	best_score = maxi(best_score, score)
	best_kills = maxi(best_kills, run_kills)
	var cfg := ConfigFile.new()
	cfg.set_value("best", "score", best_score)
	cfg.set_value("best", "kills", best_kills)
	cfg.save("user://starfall_save.cfg")


func _load_best() -> void:
	var cfg := ConfigFile.new()
	if cfg.load("user://starfall_save.cfg") == OK:
		best_score = int(cfg.get_value("best", "score", 0))
		best_kills = int(cfg.get_value("best", "kills", 0))


# ---------------------------------------------------------------- audio
# Procedural synthesis, no audio files. Music: Eva-style orchestral march,
# 116 BPM, Dm - Bb - Gm - A chord pads + ostinato + timpani-ish pulse.
# Kill: chunky muffled 90s RTS boom (lowpassed noise + sub thump, no musical tone).
func _make_audio() -> void:
	music_player = AudioStreamPlayer.new()
	music_player.stream = _make_music_loop()
	music_player.volume_db = -13.0
	add_child(music_player)
	for i in 10:
		var p := AudioStreamPlayer.new()
		add_child(p)
		sfx_players.append(p)
	snd_boom = _make_boom(0.45, 0.8)
	snd_boom_big = _make_boom(0.8, 1.0)
	snd_ping = _make_ping()
	snd_shoot = _make_shoot()
	snd_hit = _make_hit()
	snd_warn = _make_warn()


func play_sfx(stream: AudioStreamWAV, vol_db: float, pitch := 1.0) -> void:
	if not sfx_on or stream == null:
		return
	var p: AudioStreamPlayer = sfx_players[sfx_idx]
	sfx_idx = (sfx_idx + 1) % sfx_players.size()
	p.stream = stream
	p.volume_db = vol_db
	p.pitch_scale = pitch
	p.play()


func _wav(samples: PackedFloat32Array, rate: int, loop := false) -> AudioStreamWAV:
	var data := PackedByteArray()
	data.resize(samples.size() * 2)
	for i in samples.size():
		var v := int(clampf(samples[i], -1.0, 1.0) * 32767.0)
		data.encode_s16(i * 2, v)
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.stereo = false
	wav.data = data
	if loop:
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		wav.loop_end = samples.size()
	return wav


func _make_music_loop() -> AudioStreamWAV:
	var rate := 22050
	var bpm := 116.0
	var beat := 60.0 / bpm
	var bars := 8
	var total := int(beat * 4.0 * bars * rate)
	var samples := PackedFloat32Array()
	samples.resize(total)
	var chords := [
		[293.66, 349.23, 440.0, 587.33], # Dm
		[233.08, 293.66, 349.23, 466.16], # Bb
		[196.0, 233.08, 293.66, 392.0], # Gm
		[220.0, 277.18, 329.63, 440.0], # A
	]
	var roots := [73.42, 58.27, 49.0, 55.0]
	for i in total:
		var t := float(i) / rate
		var bar := int(t / (beat * 4.0)) % 4
		var in_bar := fmod(t, beat * 4.0)
		var v := 0.0
		# choir/string pad
		for f in chords[bar]:
			v += sin(TAU * f * t) * 0.055 + sin(TAU * f * 2.0 * t) * 0.018
		# string ostinato, 8ths
		var step := int(in_bar / (beat / 2.0))
		var ost_f: float = chords[bar][step % 4] * 2.0
		var ost_t := fmod(in_bar, beat / 2.0)
		v += sin(TAU * ost_f * t) * 0.05 * exp(-ost_t * 9.0)
		# timpani pulse on beats 1 and 3, marching snare-ish noise on 2 and 4
		var beat_t := fmod(in_bar, beat)
		var beat_n := int(in_bar / beat)
		if beat_n % 2 == 0:
			v += sin(TAU * roots[bar] * t) * 0.34 * exp(-beat_t * 7.0)
		else:
			v += (randf() * 2.0 - 1.0) * 0.05 * exp(-beat_t * 22.0)
		# lonely piano-ish motif, first bar of each pair
		if bar == 0 and beat_n == 0:
			v += sin(TAU * 587.33 * t) * 0.09 * exp(-beat_t * 2.5)
		samples[i] = v
	return _wav(samples, rate, true)


func _make_boom(dur: float, gain: float) -> AudioStreamWAV:
	var rate := 22050
	var n := int(dur * rate)
	var samples := PackedFloat32Array()
	samples.resize(n)
	var lp := 0.0
	for i in n:
		var t := float(i) / rate
		var env := exp(-t * 9.0)
		lp += ((randf() * 2.0 - 1.0) - lp) * 0.08 # heavy lowpass: muffled, no static crackle
		var sub := sin(TAU * lerpf(90.0, 38.0, t / dur) * t) * 0.9
		samples[i] = (lp * 1.6 + sub) * env * gain
	return _wav(samples, rate)


func _make_ping() -> AudioStreamWAV:
	var rate := 22050
	var n := int(0.5 * rate)
	var samples := PackedFloat32Array()
	samples.resize(n)
	for i in n:
		var t := float(i) / rate
		var f := lerpf(1320.0, 1980.0, minf(1.0, t * 6.0))
		samples[i] = (sin(TAU * f * t) * 0.4 + sin(TAU * f * 1.5 * t) * 0.18) * exp(-t * 7.0)
	return _wav(samples, rate)


func _make_shoot() -> AudioStreamWAV:
	var rate := 22050
	var n := int(0.14 * rate)
	var samples := PackedFloat32Array()
	samples.resize(n)
	for i in n:
		var t := float(i) / rate
		var f := lerpf(1500.0, 420.0, t / 0.14)
		samples[i] = sin(TAU * f * t) * 0.35 * exp(-t * 18.0)
	return _wav(samples, rate)


func _make_hit() -> AudioStreamWAV:
	var rate := 22050
	var n := int(0.3 * rate)
	var samples := PackedFloat32Array()
	samples.resize(n)
	var lp := 0.0
	for i in n:
		var t := float(i) / rate
		lp += ((randf() * 2.0 - 1.0) - lp) * 0.25
		samples[i] = (lp * 0.9 + sin(TAU * 160.0 * t) * 0.5) * exp(-t * 11.0)
	return _wav(samples, rate)


func _make_warn() -> AudioStreamWAV:
	var rate := 22050
	var n := int(1.6 * rate)
	var samples := PackedFloat32Array()
	samples.resize(n)
	for i in n:
		var t := float(i) / rate
		var f := 440.0 if fmod(t, 0.4) < 0.2 else 587.33
		samples[i] = (sin(TAU * f * t) + sin(TAU * f * 2.0 * t) * 0.4) * 0.22 * minf(1.0, t * 8.0) * exp(-maxf(0.0, t - 1.2) * 4.0)
	return _wav(samples, rate)


# ---------------------------------------------------------------- drawing
func text(s: String, pos: Vector2, size: int, color: Color, align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_CENTER, width: float = W) -> void:
	draw_string(font, pos, s, align, width, size, color)


func _draw() -> void:
	var offset := Vector2.ZERO
	if shake > 0.0:
		offset = Vector2(randf_range(-shake, shake), randf_range(-shake, shake))
	draw_set_transform(offset, 0.0, Vector2.ONE)
	draw_background()
	draw_corridor()
	for p in pickups:
		draw_pickup(p)
	for a in afterimages:
		draw_hero(a.pos, a.angle, Color(0.49, 0.98, 1.0, a.life * 1.4))
	for e in enemies:
		draw_enemy(e)
	if not boss.is_empty() and state in ["boss", "upgrade"]:
		draw_boss()
	if player.ion > 0 and state in ["playing", "boss", "warning"]:
		draw_ion_beam()
	if player.tesla > 0 and state in ["playing", "boss", "warning"]:
		draw_tesla_dome()
	if state != "dead":
		var blink: bool = player.invuln > 0.0 and int(time * 18.0) % 2 == 0
		if not blink:
			draw_hero(player.pos, player.angle, Color.WHITE)
		for i in player.drones:
			draw_drone(drone_pos(i))
		if player.shield > 0:
			draw_arc(player.pos, 30.0, 0, TAU, 48, Color(0.49, 0.98, 1.0, 0.65), 2.5)
	for b in bullets:
		var c := Color(1.0, 0.65, 0.3) if b.get("seeker", false) else Color(0.49, 0.98, 1.0)
		draw_circle(b.pos, b.r + 3.0, Color(c, 0.3))
		draw_circle(b.pos, b.r, Color.WHITE)
		draw_line(b.pos, b.pos - b.vel.normalized() * 16.0, c, b.r * 1.1)
	for b in ebullets:
		draw_circle(b.pos, b.r + 3.0, Color(1.0, 0.36, 0.88, 0.35))
		draw_circle(b.pos, b.r, Color(1.0, 0.36, 0.88))
	for a in arcs:
		draw_polyline(a.pts, Color(a.color, clampf(a.life * 6.0, 0.0, 1.0)), a.width + 3.0)
		draw_polyline(a.pts, Color(1, 1, 1, clampf(a.life * 6.0, 0.0, 1.0)), a.width * 0.45)
	for r in rings:
		draw_arc(r.pos, r.r, 0, TAU, 56, Color(r.color, clampf(r.life / r.max, 0.0, 1.0)), 3.5)
	for p in particles:
		draw_circle(p.pos, p.r, Color(p.color, clampf(p.life / p.max, 0.0, 1.0)))
	for f in floaters:
		text(f.text, f.pos + Vector2(-60, 0), 17, Color(f.color, clampf(f.life, 0.0, 1.0)), HORIZONTAL_ALIGNMENT_CENTER, 120.0)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if hurt_flash > 0.0:
		draw_rect(Rect2(0, 0, W, H), Color(1.0, 0.1, 0.25, hurt_flash * 0.22))
	match state:
		"title": draw_title()
		"upgrade": draw_upgrade()
		"warning": draw_warning()
		"dead": draw_end(false)
		"win": draw_end(true)
		_: draw_hud()
	if banner_t > 0.0 and state in ["playing", "boss"]:
		text(banner_text, Vector2(0, 150), 34, Color(1.0, 0.82, 0.4, clampf(banner_t, 0.0, 1.0)))
	if paused:
		draw_pause()


func draw_background() -> void:
	# bruised ash-violet -> smog magenta -> furnace-red sky
	var top := Color(0.09, 0.04, 0.16)
	var mid := Color(0.32, 0.08, 0.28)
	var bot := Color(0.45, 0.13, 0.1)
	for i in 24:
		var t := float(i) / 23.0
		var c := top.lerp(mid, t * 2.0) if t < 0.5 else mid.lerp(bot, (t - 0.5) * 2.0)
		draw_rect(Rect2(0, t * H, W, H / 24.0 + 1.0), c)
	for s in stars:
		draw_circle(Vector2(s.x, s.y), s.s, Color(1, 1, 1, 0.55))
	# eclipsed banded gas giant with triple rings, top right
	var gp := Vector2(790, 105)
	for ring_i in 3:
		draw_arc(gp, 86.0 + ring_i * 13.0, PI * 0.08, PI * 0.92, 48, Color(1.0, 0.75, 0.55, 0.4 - ring_i * 0.1), 3.0)
	draw_circle(gp, 62.0, Color(0.55, 0.32, 0.3))
	for i in 5:
		var y := gp.y - 40.0 + i * 20.0
		var half := sqrt(maxf(0.0, 62.0 * 62.0 - (y - gp.y) * (y - gp.y)))
		draw_line(Vector2(gp.x - half, y), Vector2(gp.x + half, y), Color(0.75, 0.45, 0.35, 0.55), 7.0)
	draw_circle(gp + Vector2(20, 12), 13.0, Color(0.85, 0.35, 0.25, 0.8)) # storm eye
	draw_circle(gp + Vector2(-26, -18), 58.0, Color(0.05, 0.02, 0.09, 0.55)) # eclipse shadow
	# cratered dead moon, top left
	var mp := Vector2(120, 88)
	draw_circle(mp, 34.0, Color(0.62, 0.6, 0.66))
	for cr in [Vector2(-12, -8), Vector2(10, 6), Vector2(-2, 16), Vector2(16, -14)]:
		draw_circle(mp + cr, 6.0, Color(0.45, 0.44, 0.5))
	# broken station ring silhouette
	draw_arc(Vector2(150, 470), 74.0, PI * 0.15, PI * 1.15, 40, Color(0.08, 0.05, 0.12, 0.85), 13.0)
	draw_arc(Vector2(150, 470), 74.0, PI * 1.35, PI * 1.8, 24, Color(0.08, 0.05, 0.12, 0.85), 13.0)


func draw_corridor() -> void:
	# dark paneled trench walls outside neon magenta rails; asteroids OUTSIDE rails only
	var pts_l := PackedVector2Array()
	var pts_r := PackedVector2Array()
	for i in 17:
		var y := float(i) / 16.0 * H
		pts_l.append(Vector2(W / 2 - corridor_half(y), y))
		pts_r.append(Vector2(W / 2 + corridor_half(y), y))
	var wall_l := PackedVector2Array([Vector2(0, 0)])
	wall_l.append_array(pts_l)
	wall_l.append(Vector2(0, H))
	var wall_r := PackedVector2Array([Vector2(W, 0), Vector2(W, H)])
	var rev := pts_r.duplicate()
	rev.reverse()
	wall_r.append_array(rev)
	draw_colored_polygon(wall_l, Color(0.07, 0.04, 0.11, 0.78))
	draw_colored_polygon(wall_r, Color(0.07, 0.04, 0.11, 0.78))
	# wall ribs scrolling
	for i in 9:
		var y := fmod(float(i) * 90.0 + time * 130.0, H + 90.0) - 45.0
		var half := corridor_half(y)
		draw_line(Vector2(W / 2 - half - 66, y), Vector2(W / 2 - half, y + 22), Color(0.2, 0.12, 0.26, 0.8), 7.0)
		draw_line(Vector2(W / 2 + half + 66, y), Vector2(W / 2 + half, y + 22), Color(0.2, 0.12, 0.26, 0.8), 7.0)
	draw_polyline(pts_l, Color(1.0, 0.36, 0.88, 0.35), 7.0)
	draw_polyline(pts_r, Color(1.0, 0.36, 0.88, 0.35), 7.0)
	draw_polyline(pts_l, Color(1.0, 0.36, 0.88), 2.5)
	draw_polyline(pts_r, Color(1.0, 0.36, 0.88), 2.5)
	# faceted asteroids drifting outside the rails
	for i in 14:
		var side := 1.0 if i % 2 == 0 else -1.0
		var y := fmod(float(i * 131) + time * (24.0 + (i % 3) * 14.0), H + 140.0) - 70.0
		var x := W / 2 + side * (corridor_half(y) + 52.0 + float((i * 67) % 110))
		draw_asteroid(Vector2(x, y), 15.0 + float((i * 37) % 26), i)


func draw_asteroid(c: Vector2, r: float, seed_i: int) -> void:
	var pts := PackedVector2Array()
	for i in 8:
		var a := TAU * float(i) / 8.0 + float(seed_i)
		var rr := r * (0.72 + 0.28 * absf(sin(float(seed_i * 7 + i * 3))))
		pts.append(c + Vector2.from_angle(a) * rr)
	draw_colored_polygon(pts, Color(0.23, 0.18, 0.2))
	var lit := PackedVector2Array()
	for i in 4:
		lit.append(pts[i])
	lit.append(c)
	draw_colored_polygon(lit, Color(0.4, 0.3, 0.28))
	draw_circle(c + Vector2(r * 0.25, -r * 0.1), r * 0.2, Color(0.14, 0.11, 0.13))
	draw_line(c + Vector2(-r * 0.5, r * 0.3), c + Vector2(r * 0.4, -r * 0.45),
		Color(0.49, 0.98, 1.0, 0.75) if seed_i % 2 == 0 else Color(1.0, 0.36, 0.88, 0.75), 2.0)
	draw_arc(c, r, -0.7, 0.7, 16, Color(1.0, 0.55, 0.25, 0.8), 2.5) # furnace rim light


func ship_poly(pts: Array, pos: Vector2, angle: float, scale_f: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p in pts:
		out.append(pos + (p * scale_f).rotated(angle + PI / 2))
	return out


func draw_hero(pos: Vector2, angle: float, tint: Color) -> void:
	# white twin-boom anime ship, red tips, "07", at 0.8x
	var s := 0.8
	var white := Color(0.95, 0.95, 0.97) * tint
	var red := Color(0.9, 0.16, 0.22) * tint
	var dark := Color(0.1, 0.1, 0.14) * tint
	# exhaust plumes
	for bx in [-17.0, 17.0]:
		var tail := pos + (Vector2(bx, 30) * s).rotated(angle + PI / 2)
		var tip := pos + (Vector2(bx, 30 + 22 + sin(time * 30.0 + bx) * 5.0) * s).rotated(angle + PI / 2)
		draw_line(tail, tip, Color(0.35, 0.75, 1.0, 0.75), 7.0 * s)
		draw_line(tail, tip, Color(1, 1, 1, 0.85), 3.0 * s)
	# wings
	draw_colored_polygon(ship_poly([Vector2(-6, 2), Vector2(-40, 24), Vector2(-38, 30), Vector2(-8, 18)], pos, angle, s), white)
	draw_colored_polygon(ship_poly([Vector2(6, 2), Vector2(40, 24), Vector2(38, 30), Vector2(8, 18)], pos, angle, s), white)
	draw_colored_polygon(ship_poly([Vector2(-40, 24), Vector2(-38, 30), Vector2(-30, 27)], pos, angle, s), red)
	draw_colored_polygon(ship_poly([Vector2(40, 24), Vector2(38, 30), Vector2(30, 27)], pos, angle, s), red)
	# twin booms
	for bx in [-17.0, 17.0]:
		draw_colored_polygon(ship_poly(
			[Vector2(bx - 6, -26), Vector2(bx, -38), Vector2(bx + 6, -26), Vector2(bx + 6, 30), Vector2(bx - 6, 30)],
			pos, angle, s), white)
		draw_colored_polygon(ship_poly(
			[Vector2(bx - 6, -26), Vector2(bx, -38), Vector2(bx + 6, -26), Vector2(bx + 5, -18), Vector2(bx - 5, -18)],
			pos, angle, s), red) # red nose tips
		draw_line(pos + (Vector2(bx - 6, -6) * s).rotated(angle + PI / 2),
			pos + (Vector2(bx + 6, -6) * s).rotated(angle + PI / 2), dark, 2.0) # panel line
		draw_line(pos + (Vector2(bx - 6, 12) * s).rotated(angle + PI / 2),
			pos + (Vector2(bx + 6, 12) * s).rotated(angle + PI / 2), dark, 2.0)
	# center fuselage + canopy
	draw_colored_polygon(ship_poly(
		[Vector2(-8, -30), Vector2(0, -44), Vector2(8, -30), Vector2(9, 24), Vector2(-9, 24)],
		pos, angle, s), white)
	draw_colored_polygon(ship_poly(
		[Vector2(-5, -26), Vector2(0, -36), Vector2(5, -26), Vector2(5, -8), Vector2(-5, -8)],
		pos, angle, s), Color(0.08, 0.16, 0.28) * tint)
	draw_line(pos + (Vector2(-3, -30) * s).rotated(angle + PI / 2),
		pos + (Vector2(2, -14) * s).rotated(angle + PI / 2), Color(1, 1, 1, 0.8), 2.0) # canopy specular
	draw_colored_polygon(ship_poly([Vector2(-9, 8), Vector2(9, 8), Vector2(9, 14), Vector2(-9, 14)], pos, angle, s), red)
	# nose probe
	draw_line(pos + (Vector2(0, -44) * s).rotated(angle + PI / 2),
		pos + (Vector2(0, -54) * s).rotated(angle + PI / 2), dark, 2.0)
	# "07" marking (only readable when roughly upright)
	if absf(angle + PI / 2) < 0.6:
		text("07", pos + Vector2(-14, 26), 13, Color(0.15, 0.15, 0.2), HORIZONTAL_ALIGNMENT_CENTER, 28.0)
	# blinking nav lights
	if int(time * 2.0) % 2 == 0:
		draw_circle(pos + (Vector2(-39, 27) * s).rotated(angle + PI / 2), 2.6, Color(1, 0.25, 0.3))
		draw_circle(pos + (Vector2(39, 27) * s).rotated(angle + PI / 2), 2.6, Color(0.3, 1, 0.45))


func draw_enemy(e: Dictionary) -> void:
	var c: Color = e.color
	if e.flash > 0.4:
		c = Color.WHITE
	var ang: float = (player.pos - e.pos).angle() if e.type in ["dart", "mine"] else PI / 2
	match e.type:
		"drifter": # smuggler skiff
			draw_colored_polygon(ship_poly(
				[Vector2(0, -20), Vector2(13, 2), Vector2(18, 16), Vector2(6, 12), Vector2(-6, 12), Vector2(-18, 16), Vector2(-13, 2)],
				e.pos, ang, 1.0), Color(0.32, 0.3, 0.36))
			draw_colored_polygon(ship_poly([Vector2(0, -20), Vector2(7, 0), Vector2(-7, 0)], e.pos, ang, 1.0), c)
			draw_circle(e.pos, 4.5, Color(0.08, 0.14, 0.24))
		"dart": # bounty-hunter interceptor
			draw_colored_polygon(ship_poly(
				[Vector2(0, -18), Vector2(5, 4), Vector2(15, 15), Vector2(4, 11), Vector2(-4, 11), Vector2(-15, 15), Vector2(-5, 4)],
				e.pos, ang, 1.0), Color(0.4, 0.36, 0.3))
			draw_colored_polygon(ship_poly([Vector2(0, -18), Vector2(4, 2), Vector2(-4, 2)], e.pos, ang, 1.0), c)
		"weaver": # merc twin-engine gunship
			for bx in [-11.0, 11.0]:
				draw_colored_polygon(ship_poly(
					[Vector2(bx - 5, -14), Vector2(bx, -20), Vector2(bx + 5, -14), Vector2(bx + 5, 15), Vector2(bx - 5, 15)],
					e.pos, ang, 1.0), Color(0.3, 0.28, 0.38))
			draw_colored_polygon(ship_poly(
				[Vector2(-8, -12), Vector2(8, -12), Vector2(9, 14), Vector2(-9, 14)], e.pos, ang, 1.0), c)
			draw_circle(e.pos + Vector2(0, -4), 4.0, Color(0.08, 0.14, 0.24))
		"bulwark": # rogue dreadnought (gold = mini-boss reactor carrier)
			var hull := Color(0.36, 0.3, 0.28) if not e.reactor else Color(0.45, 0.36, 0.16)
			draw_colored_polygon(ship_poly(
				[Vector2(0, -32), Vector2(20, -14), Vector2(30, 18), Vector2(16, 28), Vector2(-16, 28), Vector2(-30, 18), Vector2(-20, -14)],
				e.pos, ang, 1.0), hull)
			draw_colored_polygon(ship_poly(
				[Vector2(0, -32), Vector2(13, -10), Vector2(-13, -10)], e.pos, ang, 1.0), c)
			for bx in [-19.0, 19.0]:
				draw_circle(e.pos + Vector2(bx, 6), 6.0, Color(0.16, 0.14, 0.16))
				draw_line(e.pos + Vector2(bx, 6), e.pos + Vector2(bx, -12), Color(0.16, 0.14, 0.16), 4.0)
			draw_circle(e.pos, 7.0, Color(1.0, 0.25, 0.3)) # red eye
			draw_circle(e.pos, 3.0, Color(0.1, 0.02, 0.04))
			if e.hp < e.max_hp:
				draw_rect(Rect2(e.pos.x - 26, e.pos.y - 42, 52, 5), Color(0, 0, 0, 0.6))
				draw_rect(Rect2(e.pos.x - 26, e.pos.y - 42, 52.0 * e.hp / e.max_hp, 5), Color(1.0, 0.47, 0.28))
		"mine":
			var pulse := 1.0 + sin(time * 6.0 + e.seed * 9.0) * 0.12
			for i in 8:
				var a := TAU * float(i) / 8.0 + e.t * 0.7
				draw_line(e.pos, e.pos + Vector2.from_angle(a) * e.r * 1.5 * pulse, Color(0.35, 0.32, 0.36), 3.5)
			draw_circle(e.pos, e.r * pulse, Color(0.3, 0.28, 0.34))
			draw_circle(e.pos, 5.0, c if int(time * 4.0) % 2 == 0 else Color(0.4, 0.08, 0.14))
	# panel rivets
	draw_circle(e.pos + Vector2(-e.r * 0.5, e.r * 0.4), 1.6, Color(0, 0, 0, 0.5))
	draw_circle(e.pos + Vector2(e.r * 0.5, e.r * 0.4), 1.6, Color(0, 0, 0, 0.5))


func draw_boss() -> void:
	# Boulder King: asteroid-rock dreadnought, lava cracks, claw wings, slit-pupil eye
	var c: Vector2 = boss.pos
	var frac: float = clampf(boss.hp / boss.max_hp, 0.0, 1.0)
	# claw wings
	for side in [-1.0, 1.0]:
		for i in 3:
			var base := c + Vector2(side * 52.0, -18.0 + i * 22.0)
			var tip := c + Vector2(side * (105.0 - i * 12.0), 26.0 + i * 16.0)
			draw_line(base, tip, Color(0.42, 0.4, 0.46), 9.0)
			draw_circle(tip, 5.0, Color(0.75, 0.78, 0.85))
	# crown spikes
	for i in 5:
		var x := c.x - 40.0 + i * 20.0
		draw_colored_polygon(PackedVector2Array([
			Vector2(x - 7, c.y - 46), Vector2(x, c.y - 78 - (12.0 if i == 2 else 0.0)), Vector2(x + 7, c.y - 46)]),
			Color(0.3, 0.26, 0.28))
	# rock body, faceted
	var pts := PackedVector2Array()
	for i in 12:
		var a := TAU * float(i) / 12.0
		var rr := boss.r * (0.85 + 0.15 * absf(sin(float(i * 3))))
		pts.append(c + Vector2.from_angle(a) * rr)
	draw_colored_polygon(pts, Color(0.3, 0.24, 0.22))
	var lit := PackedVector2Array()
	for i in 6:
		lit.append(pts[i])
	lit.append(c)
	draw_colored_polygon(lit, Color(0.45, 0.34, 0.28))
	# craters
	for cr in [Vector2(-34, -20), Vector2(30, -28), Vector2(-40, 18), Vector2(38, 22)]:
		draw_circle(c + cr, 9.0, Color(0.18, 0.14, 0.13))
		draw_arc(c + cr, 9.0, PI * 1.1, PI * 1.9, 12, Color(0.6, 0.48, 0.4), 2.0)
	# lava cracks brighten as HP falls
	var lava := Color(1.0, 0.45, 0.15, lerpf(1.0, 0.35, frac))
	for crack in [[Vector2(-44, 6), Vector2(-18, 16), Vector2(-4, 34)], [Vector2(42, -6), Vector2(20, 8), Vector2(10, 30)], [Vector2(-14, -42), Vector2(-4, -24)]]:
		var line := PackedVector2Array()
		for p in crack:
			line.append(c + p)
		draw_polyline(line, lava, 3.5)
	# bolted armor plates + hazard stripes
	draw_rect(Rect2(c.x - 52, c.y + 30, 34, 16), Color(0.38, 0.38, 0.44))
	draw_rect(Rect2(c.x + 18, c.y + 30, 34, 16), Color(0.38, 0.38, 0.44))
	for i in 4:
		draw_line(Vector2(c.x - 52 + i * 9, c.y + 46), Vector2(c.x - 44 + i * 9, c.y + 30), Color(1.0, 0.82, 0.4), 3.0)
		draw_line(Vector2(c.x + 18 + i * 9, c.y + 46), Vector2(c.x + 26 + i * 9, c.y + 30), Color(1.0, 0.82, 0.4), 3.0)
	text("K-01", c + Vector2(-20, 44), 14, Color(0.9, 0.9, 0.9), HORIZONTAL_ALIGNMENT_CENTER, 40.0)
	# twin turrets tracking player
	for side in [-1.0, 1.0]:
		var tp := c + Vector2(side * 44.0, 26.0)
		draw_circle(tp, 11.0, Color(0.2, 0.19, 0.23))
		draw_line(tp, tp + (player.pos - tp).normalized() * 26.0, Color(0.2, 0.19, 0.23), 6.0)
	# rotating core ring + red iris, slit pupil following player
	draw_arc(c, 30.0, time * 1.4, time * 1.4 + PI * 1.5, 32, Color(0.75, 0.78, 0.85), 4.0)
	draw_arc(c, 30.0, time * 1.4 + PI, time * 1.4 + PI * 1.7, 20, Color(1.0, 0.82, 0.4), 4.0)
	var look: Vector2 = (player.pos - c).normalized() * 6.0
	draw_circle(c, 21.0, Color(0.92, 0.88, 0.8))
	draw_circle(c + look, 13.0, Color(0.9, 0.14, 0.18))
	draw_line(c + look + Vector2(0, -10), c + look + Vector2(0, 10), Color(0.05, 0.0, 0.02), 4.5) # slit pupil
	# angry brow plates
	draw_colored_polygon(PackedVector2Array([c + Vector2(-26, -30), c + Vector2(-2, -18), c + Vector2(-26, -14)]), Color(0.22, 0.18, 0.18))
	draw_colored_polygon(PackedVector2Array([c + Vector2(26, -30), c + Vector2(2, -18), c + Vector2(26, -14)]), Color(0.22, 0.18, 0.18))
	if frac < 0.5 and randf() < 0.5:
		particles.append(mk_particle(c + Vector2(randf_range(-40, 40), -30), Vector2(0, -60), Color(0.25, 0.22, 0.22, 0.7), 0.9))


func draw_ion_beam() -> void:
	var dir := Vector2.from_angle(player.angle)
	var end := player.pos + dir * 760.0
	var width := 10.0 + player.ion * 9.0
	var flicker := 0.85 + randf() * 0.3
	draw_line(player.pos, end, Color(0.3, 0.7, 1.0, 0.28), width * 2.1 * flicker)
	draw_line(player.pos, end, Color(0.49, 0.98, 1.0, 0.75), width * flicker)
	draw_line(player.pos, end, Color.WHITE, width * 0.42 * flicker)
	draw_circle(player.pos + dir * 20.0, width * 0.8, Color(0.8, 0.98, 1.0, 0.9))


func draw_tesla_dome() -> void:
	var radius := 150.0 + player.tesla * 30.0
	draw_circle(player.pos, radius, Color(0.49, 0.98, 1.0, 0.05))
	draw_arc(player.pos, radius, 0, TAU, 64, Color(0.49, 0.98, 1.0, 0.55), 2.5)
	# rotating dashed ring
	for i in 12:
		var a0 := time * 1.8 + TAU * float(i) / 12.0
		draw_arc(player.pos, radius * 0.92, a0, a0 + 0.28, 8, Color(0.78, 0.45, 1.0, 0.6), 3.0)
	# crackling surface arcs
	for i in 3:
		var a := time * 3.1 + float(i) * 2.1
		var p0 := player.pos + Vector2.from_angle(a) * radius * 0.4
		var p1 := player.pos + Vector2.from_angle(a + 0.7) * radius * 0.95
		var mid := p0.lerp(p1, 0.5) + Vector2(sin(time * 23.0 + i * 7.0) * 12.0, cos(time * 19.0 + i * 5.0) * 12.0)
		draw_polyline(PackedVector2Array([p0, mid, p1]), Color(0.49, 0.98, 1.0, 0.7), 1.8)


func draw_drone(pos: Vector2) -> void:
	draw_colored_polygon(ship_poly(
		[Vector2(0, -11), Vector2(8, 7), Vector2(0, 4), Vector2(-8, 7)], pos, -PI / 2, 1.0),
		Color(0.85, 0.87, 0.92))
	draw_circle(pos, 3.0, Color(0.49, 0.98, 1.0))


func draw_pickup(p: Dictionary) -> void:
	if p.reactor:
		var pulse := 1.0 + sin(time * 7.0) * 0.18
		draw_circle(p.pos, p.r * 1.7 * pulse, Color(1.0, 0.82, 0.4, 0.3))
		draw_arc(p.pos, p.r * pulse, time * 3.0, time * 3.0 + PI * 1.6, 24, Color(1.0, 0.82, 0.4), 3.5)
		draw_circle(p.pos, 6.0, Color(1.0, 0.95, 0.69))
		text("FUSION REACTOR", p.pos + Vector2(-70, -24), 13, Color(1.0, 0.82, 0.4), HORIZONTAL_ALIGNMENT_CENTER, 140.0)
	else:
		var pts := PackedVector2Array([
			p.pos + Vector2(0, -8), p.pos + Vector2(5, 0), p.pos + Vector2(0, 8), p.pos + Vector2(-5, 0)])
		draw_colored_polygon(pts, Color(1.0, 0.82, 0.4))
		draw_circle(p.pos, 2.0, Color(1, 1, 1, 0.9))


func draw_hud() -> void:
	# hull bar
	draw_rect(Rect2(18, 16, 240, 16), Color(0, 0, 0, 0.55))
	var frac: float = clampf(player.hp / player.max_hp, 0.0, 1.0)
	var hc := Color(0.35, 0.95, 0.55) if frac > 0.3 else Color(1.0, 0.25, 0.3)
	draw_rect(Rect2(20, 18, 236.0 * frac, 12), hc)
	text("HULL %d/%d" % [int(player.hp), int(player.max_hp)], Vector2(18, 50), 15, Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT, 240.0)
	if frac < 0.3 and int(time * 3.0) % 2 == 0:
		text("HULL CRITICAL", Vector2(18, 72), 17, Color(1.0, 0.25, 0.3), HORIZONTAL_ALIGNMENT_LEFT, 240.0)
	if player.shield > 0:
		text("AEGIS x%d" % player.shield, Vector2(18, 92), 15, Color(0.49, 0.98, 1.0), HORIZONTAL_ALIGNMENT_LEFT, 240.0)
	# dash cooldown pip
	draw_rect(Rect2(18, H - 26, 90, 8), Color(0, 0, 0, 0.55))
	draw_rect(Rect2(19, H - 25, 88.0 * (1.0 - player.dash_cd / player.dash_cd_max), 6), Color(0.49, 0.98, 1.0))
	text("DASH", Vector2(114, H - 18), 13, Color(0.8, 0.85, 0.95), HORIZONTAL_ALIGNMENT_LEFT, 80.0)
	# score / shards / multiplier
	text("SCORE %d" % score, Vector2(W - 258, 34), 19, Color.WHITE, HORIZONTAL_ALIGNMENT_RIGHT, 240.0)
	text("SHARDS %d   x%.2f" % [shards, multiplier], Vector2(W - 258, 58), 15, Color(1.0, 0.82, 0.4), HORIZONTAL_ALIGNMENT_RIGHT, 240.0)
	# kill progress to Gatekeeper
	if state == "playing":
		draw_rect(Rect2(W / 2 - 190, 16, 380, 13), Color(0, 0, 0, 0.55))
		draw_rect(Rect2(W / 2 - 188, 18, 376.0 * float(kills) / float(GOAL), 9), Color(1.0, 0.36, 0.88))
		text("ASTEROID BELT  %d / %d" % [kills, GOAL], Vector2(W / 2 - 190, 48), 15, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, 380.0)
		var remain := maxi(0, int(BOSS_TIME - run_time))
		text("Gatekeeper by %d:%02d" % [remain / 60, remain % 60], Vector2(W / 2 - 190, 68), 13, Color(0.8, 0.8, 0.9), HORIZONTAL_ALIGNMENT_CENTER, 380.0)
	if state == "boss" and not boss.is_empty():
		# Eva-style segmented boss bar
		var bw := 560.0
		var bx := W / 2 - bw / 2
		text("BOULDER KING", Vector2(bx, 34), 20, Color(1.0, 0.82, 0.4), HORIZONTAL_ALIGNMENT_CENTER, bw)
		var segs := 20
		var filled := int(ceil(clampf(boss.hp / boss.max_hp, 0.0, 1.0) * segs))
		for i in segs:
			var sx := bx + float(i) * (bw / segs)
			var c := Color(1.0, 0.3, 0.25) if i < filled else Color(0.25, 0.12, 0.14, 0.8)
			draw_colored_polygon(PackedVector2Array([
				Vector2(sx + 3, 58), Vector2(sx + bw / segs - 1, 58),
				Vector2(sx + bw / segs - 5, 42), Vector2(sx - 1, 42)]), c)
	if run_time < 26.0 and state == "playing":
		text("WASD move - mouse aim - hold click fire - SHIFT dash - F autofire - P pause",
			Vector2(0, H - 44), 15, Color(1, 1, 1, 0.75))


func draw_title() -> void:
	draw_rect(Rect2(0, 0, W, H), Color(0.03, 0.01, 0.07, 0.45))
	text("STARFALL CORRIDOR", Vector2(0, 168), 58, Color(1.0, 0.95, 0.9))
	text("DEMO - ASTEROID BELT", Vector2(0, 206), 22, Color(1.0, 0.36, 0.88))
	text("SECTOR 7 // ROGUE TRAFFIC // NO LAW PAST THE RING", Vector2(0, 236), 15, Color(0.75, 0.78, 0.9))
	text("Survive the belt: 320 kills summons the Gatekeeper. Kill it to clear the demo.", Vector2(0, 292), 18, Color.WHITE)
	text("Powers cap at LV3. 4 weapons + 4 passives. Mini-boss squadrons drop Fusion Reactors:", Vector2(0, 322), 16, Color(0.85, 0.87, 0.95))
	text("two LV3 components + a Reactor = EVOLUTION.", Vector2(0, 346), 16, Color(0.85, 0.87, 0.95))
	text("WASD move - mouse aim - hold click fire - SHIFT/SPACE dash - 1-3 pick upgrade", Vector2(0, 392), 16, Color(0.75, 0.78, 0.9))
	text("F autofire - M music - V sfx - X shake - G fullscreen - P pause", Vector2(0, 416), 16, Color(0.75, 0.78, 0.9))
	if best_score > 0:
		text("BEST  score %d   kills %d" % [best_score, best_kills], Vector2(0, 462), 17, Color(1.0, 0.82, 0.4))
	if int(time * 1.6) % 2 == 0:
		text("CLICK OR PRESS ENTER TO LAUNCH", Vector2(0, 522), 24, Color(0.49, 0.98, 1.0))


func draw_warning() -> void:
	# letterbox bars + klaxon banner
	var bar := 74.0 * clampf(1.0 - warning_t / 2.6, 0.0, 1.0) + 30.0
	draw_rect(Rect2(0, 0, W, bar), Color.BLACK)
	draw_rect(Rect2(0, H - bar, W, bar), Color.BLACK)
	if int(time * 4.0) % 2 == 0:
		text("!! WARNING !!", Vector2(0, H / 2 - 30), 54, Color(1.0, 0.25, 0.2))
	text("GATEKEEPER APPROACHING - BOULDER KING", Vector2(0, H / 2 + 22), 22, Color(1.0, 0.82, 0.4))


func draw_upgrade() -> void:
	draw_rect(Rect2(0, 0, W, H), Color(0.03, 0.01, 0.07, 0.72))
	text("FUSION REACTOR" if reactor_mode else "UPGRADE", Vector2(0, 74), 36, Color(1.0, 0.82, 0.4))
	text("Pick 1-3 or click. Powers cap at LV3.", Vector2(0, 104), 16, Color(0.85, 0.87, 0.95))
	var mouse := get_global_mouse_position()
	for i in choices.size():
		var u: Dictionary = choices[i]
		var r := card_rect(i)
		var hover := r.has_point(mouse)
		if hover:
			r = r.grow(5.0)
			r.position.y -= 6.0
		var cat_color := Color(0.49, 0.98, 1.0)
		if u.cat == "PASSIVE":
			cat_color = Color(0.55, 0.95, 0.6)
		elif u.cat == "EVOLUTION":
			cat_color = Color(1.0, 0.82, 0.4)
		draw_rect(r, Color(0.1, 0.07, 0.17, 0.96))
		draw_rect(r, Color.WHITE if hover else cat_color, false, 3.0 if hover else 2.0)
		text(u.cat, r.position + Vector2(0, 36), 15, cat_color, HORIZONTAL_ALIGNMENT_CENTER, r.size.x)
		text(u.name, r.position + Vector2(8, 74), 21, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, r.size.x - 16)
		var lvl: int = upgrades.get(u.id, 0)
		if lvl > 0:
			text("OWNED LV%d -> LV%d" % [lvl, lvl + 1], r.position + Vector2(0, 102), 15, Color(1.0, 0.82, 0.4), HORIZONTAL_ALIGNMENT_CENTER, r.size.x)
		else:
			text("NEW", r.position + Vector2(0, 102), 15, Color(0.75, 0.78, 0.9), HORIZONTAL_ALIGNMENT_CENTER, r.size.x)
		draw_wrapped_text(u.desc, r.position + Vector2(16, 140), 15, Color(0.88, 0.9, 0.96), r.size.x - 32)
		text("[ %d ]" % (i + 1), r.position + Vector2(0, r.size.y - 18), 17, cat_color, HORIZONTAL_ALIGNMENT_CENTER, r.size.x)
	draw_loadout()


func draw_wrapped_text(s: String, pos: Vector2, size: int, color: Color, width: float) -> void:
	var words := s.split(" ")
	var line := ""
	var y := pos.y
	for w in words:
		var trial: String = w if line == "" else line + " " + w
		if font.get_string_size(trial, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > width and line != "":
			text(line, Vector2(pos.x, y), size, color, HORIZONTAL_ALIGNMENT_LEFT, width)
			y += size + 6
			line = w
		else:
			line = trial
	if line != "":
		text(line, Vector2(pos.x, y), size, color, HORIZONTAL_ALIGNMENT_LEFT, width)


func draw_loadout() -> void:
	# YOUR SHIP panel: slots, level pips, evolution tracker
	var y := 462.0
	draw_rect(Rect2(70, y, W - 140, 150), Color(0.07, 0.05, 0.13, 0.92))
	draw_rect(Rect2(70, y, W - 140, 150), Color(0.49, 0.98, 1.0, 0.6), false, 2.0)
	text("YOUR SHIP", Vector2(90, y + 30), 19, Color(0.49, 0.98, 1.0), HORIZONTAL_ALIGNMENT_LEFT, 200.0)
	text("Hull %d/%d   DMG %.1f   Fire %.1f/s   Crit %d%%" % [
		int(player.hp), int(player.max_hp), player.damage, player.fire_rate, int(player.crit * 100.0)],
		Vector2(250, y + 30), 15, Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT, 560.0)
	draw_slots("WEAPON", y + 58)
	draw_slots("PASSIVE", y + 96)
	var evos := available_evolutions()
	if evos.size() > 0:
		var names: Array = []
		for e in evos:
			names.append(e.name.replace("EVOLUTION: ", ""))
		text("EVOLUTION READY: " + ", ".join(PackedStringArray(names)),
			Vector2(90, y + 138), 15, Color(1.0, 0.82, 0.4), HORIZONTAL_ALIGNMENT_LEFT, W - 180)
	else:
		text("Evolution: two LV3 components + a Fusion Reactor from a mini-boss squadron.",
			Vector2(90, y + 138), 14, Color(0.75, 0.78, 0.9), HORIZONTAL_ALIGNMENT_LEFT, W - 180)


func draw_slots(cat: String, y: float) -> void:
	text(cat + "S", Vector2(90, y + 16), 14, Color(0.75, 0.78, 0.9), HORIZONTAL_ALIGNMENT_LEFT, 90.0)
	var owned: Array = []
	for u in UPGRADES:
		if u.cat == cat and upgrades.get(u.id, 0) > 0:
			owned.append(u)
	for i in 4:
		var x := 185.0 + i * 175.0
		draw_rect(Rect2(x, y, 165, 30), Color(0.12, 0.09, 0.2, 0.9))
		if i < owned.size():
			var u: Dictionary = owned[i]
			var lvl: int = upgrades[u.id]
			var pips := ""
			for p in 3:
				pips += "*" if p < lvl else "-"
			var label: String = u.name + " " + pips + (" MAX" if lvl >= 3 else "")
			text(label, Vector2(x + 6, y + 20), 13,
				Color(1.0, 0.82, 0.4) if lvl >= 3 else Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT, 156.0)
		else:
			text("- empty -", Vector2(x + 6, y + 20), 13, Color(0.5, 0.52, 0.62), HORIZONTAL_ALIGNMENT_LEFT, 156.0)


func draw_pause() -> void:
	draw_rect(Rect2(0, 0, W, H), Color(0.02, 0.01, 0.05, 0.7))
	text("PAUSED", Vector2(0, 220), 44, Color.WHITE)
	text("P / ESC resume    R restart", Vector2(0, 272), 19, Color(0.85, 0.87, 0.95))
	text("Music (M): %s    SFX (V): %s    Autofire (F): %s    Shake (X): %s" % [
		"ON" if music_on else "OFF", "ON" if sfx_on else "OFF",
		"ON" if autofire else "OFF", "ON" if shake_on else "OFF"], Vector2(0, 312), 16, Color(0.75, 0.78, 0.9))
	text("Kills %d   Score %d   Time %d:%02d" % [run_kills, score, int(run_time) / 60, int(run_time) % 60],
		Vector2(0, 352), 16, Color(1.0, 0.82, 0.4))


func draw_end(won: bool) -> void:
	draw_hud()
	draw_rect(Rect2(0, 0, W, H), Color(0.03, 0.01, 0.07, 0.66))
	text("CORRIDOR CLEARED" if won else "SHIP LOST", Vector2(0, 196), 50,
		Color(0.49, 0.98, 1.0) if won else Color(1.0, 0.3, 0.35))
	text("The Boulder King is rubble. Demo complete." if won else "The belt claims another rogue.",
		Vector2(0, 234), 18, Color(0.88, 0.9, 0.96))
	var lines := [
		"Score %d" % score,
		"Kills %d    Shards %d" % [run_kills, shards],
		"Time %d:%02d    Best chain x%d    Evolutions %d" % [int(run_time) / 60, int(run_time) % 60, best_chain, evo_count],
		"Best score %d    Best kills %d" % [best_score, best_kills],
	]
	for i in lines.size():
		text(lines[i], Vector2(0, 292 + i * 34), 20, Color.WHITE)
	if int(time * 1.6) % 2 == 0:
		text("PRESS R OR CLICK TO FLY AGAIN", Vector2(0, 482), 22, Color(1.0, 0.82, 0.4))
