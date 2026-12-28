# Beep Audit — Starfall Corridor (Dec 25, 2026)

Christopher: "there is a lot of beeping for things that don't really matter."
Audit only — no code changed. Sources: `scripts/main.gd` call sites/throttles,
`tools/render_sfx.py` + `tools/render_zone2_audio.py` sound recipes, asset durations.
Frequencies are estimates from code timers/throttles for a typical zone run,
not measured playtest counts. Volumes are the `play_sfx` dB argument (before
user SFX volume; positional sounds also attenuate with distance).

Scope: beep-like sounds = short tonal pings, chirps, klaxons, alarms, UI blips,
arpeggio chimes. Booms, shots, whooshes, roars excluded except where a beep
layer hides inside them.

## Ranked: most annoying / least necessary first

### 1. Mine proximity beep — REMOVE (or gut it)
- Sound: `sfx_mine_beep.ogg`, double sine beep 2093 Hz → 2637 Hz, 0.45 s, −8 dB positional.
- Trigger: every **0.55 s** whenever ANY entered mine/scrapmine is within 300 px
  of the player (`main.gd:2573`). One beep only (first mine found), but it never
  stops while a mine is near — up to **~109 beeps/min**, each one a double-beep.
- Why it doesn't matter: pitch/rate don't change with distance, so it carries no
  information beyond "a mine exists somewhere near" — and mines are visible,
  blinking on screen. Highest pitch in the game, most frequent alarm.
- Recommendation: **remove**. If kept at all: single soft tick, only <140 px,
  every 1.2 s, ~800 Hz, −16 dB.

### 2. Low-hull alarm — SOFTEN hard
- Sound: `sfx_low_hull.ogg`, double square-wave beep 659 Hz + 1318 Hz partial,
  0.85 s file, **−4 dB** (loud).
- Trigger: hull ≤25%, repeating every **0.7–1.15 s** (faster as hull drops)
  (`main.gd:2560`) — **52–86 alarms/min**, and the 0.85 s tail overlaps the
  next beep at low hull. It also stacks with the low-hull music muffle
  (lowpass to 850 Hz), which already signals danger continuously.
- Importance: real (you're dying), but the cadence + square wave + volume is
  punishment, not information. Hull bar + muffle already say it.
- Recommendation: **soften** — every 2.5 s, −12 dB, single low heartbeat thump
  instead of square beeps. Keep the muffle as the main signal.

### 3. UI hover blip — REMOVE for mouse, soften for keys/pad
- Sound: `sfx_ui_hover.ogg`, 1568 Hz sine blip, 0.3 s, −5/−6 dB, pitch rises
  with selection index.
- Trigger: **every selection change on every screen** — title, options, star
  map, ship select, Merc Shardworks, and draft cards (`main.gd:2527–2550`),
  including mouse hover sweeping across cards/nodes. Dozens per menu session;
  browsing a draft hand beeps per card crossed.
- Why it doesn't matter: the highlight already shows where you are. Pure noise.
- Recommendation: **remove mouse-hover beeps entirely**; keyboard/controller
  move tick at −16 dB and lower pitch, or remove that too.

### 4. Shard pickup ping — SOFTEN more (already softened Dec 23)
- Sound: `sfx_ping0–5.ogg`, low tick 392–523 Hz, 0.12 s, −12 to −15.5 dB,
  priority 0 (first dropped under load).
- Trigger: every Power Shard pickup, throttled to **8/sec max** (0.125 s,
  `main.gd:7008`). Vacuum streams after mass kills = hundreds per run.
- Importance: low. Shards visibly fly into the ship; the counter ticks up.
  This was the Dec 23 crystalline bell ladder, already replaced with a soft
  tick — but at 8/sec it's still a constant ticker under everything.
- Recommendation: **soften** — throttle to 0.25 s (4/sec), −18 dB. Or remove
  and keep only a milestone tick every 25 shards.

### 5. Enemy-hit tick (2050 Hz partial) — SOFTEN
- Sound: `sfx_enemy_hit1–3.ogg`, low thock + a **2050 Hz sine partial**, −5 dB.
- Trigger: every bullet hit, throttled to **~18/sec max** (0.055 s,
  `main.gd:6465`). Hundreds to thousands per run at high fire rate — the
  single most-played sound in the game. The thock body is fine; the high
  partial is the beep that cuts through.
- Importance: hit confirmation matters, but not 18 times a second.
- Recommendation: **soften** — throttle 0.09 s, −9 dB, drop the 2050 Hz
  partial from the recipe.

### 6. Boss klaxon reused for rock slams + charge — REMOVE the reuse
- Sound: `sfx_warn.ogg`, full klaxon: square/saw 740/554 Hz alternating,
  3 cycles, **1.85 s**, −2.5 dB at boss intro.
- Triggers: boss warning once (legit, keep) — but the SAME full klaxon also
  plays for **every Boulder King rock slam** (`main.gd:5290`, −8 dB, slams
  land 0.42 s apart, up to 4 per volley, so up to 4 overlapping 1.85 s
  klaxons) and every boss charge windup (`main.gd:5473`, −5 dB, pitch 1.2).
- Why it doesn't matter: slam telegraphs are big orange rings on the floor;
  a 1.85 s boss-intro klaxon per rock is wildly oversized.
- Recommendation: **keep full klaxon for boss intro only**. Slam/charge get
  one short low tick (0.15 s) or nothing — rings + floater already warn.

### 7. Surge warning klaxon — SOFTEN
- Sound: `sfx_surge_warn.ogg` = same klaxon recipe pitched low (554/415 Hz,
  3 cycles, 1.85 s), −4 dB.
- Trigger: every surge ring, first ~1:58 then **every 26 s** (`main.gd:4520`)
  — roughly **15–20 full klaxons per zone**, plus the "SURGE INCOMING" banner.
  Same file also fires quietly (−13 dB) as a music-transition stinger.
- Importance: medium-low. Surges are routine pressure, not an emergency;
  banner + ring of enemies arriving is self-evident.
- Recommendation: **soften** — single low horn note, −10 dB, 0.4 s. Or banner
  only.

### 8. Crit thock — SOFTEN
- Sound: `sfx_crit.ogg`, low crunch (200–600 Hz, no bell — fixed Dec 23), −7 dB.
- Trigger: every crit, throttled **5.5/sec max** (0.18 s). Dozens to hundreds
  per run with crit builds. Also reused pitch 1.35 for boss weak-point open.
- Importance: low per-crit (floater shows it); weak-point reuse is important.
- Recommendation: **soften** — throttle 0.35 s, or only on crit kills. Keep
  weak-point sting as-is.

### 9. Player-hit alarm layer — SOFTEN (remove the beep layer)
- Sound: `sfx_player_hit.ogg`, sub thud + saw dive + **double 880 Hz square
  alarm beeps** baked in, −1.4 dB (among the loudest SFX).
- Trigger: every hull hit taken. Importance of the hit sound: high. The
  880 Hz alarm layer on top of the thud: zero added information.
- Recommendation: **soften** — re-render without the alarm layer; thud alone
  reads clearly.

### 10. Zone 2 mine-arm chirps — REMOVE (double-counts #1)
- Sound: `sfx_z2_mine_arm.ogg`, clamp clunk + chirps 740/988 Hz + 1568 Hz
  final tick, −9 dB.
- Trigger: every scrapmine arming. Then the same mine starts the #1 proximity
  beep loop. Two beep systems for one mine.
- Recommendation: **remove chirps/tick**, keep the clamp clunk only — or
  remove whole sound if #1 goes.

### 11. Denied buzz = player-hit sound reused — REPLACE/REMOVE
- Sound: `sfx_player_hit.ogg` at pitch 0.7, −6 dB (alarm beeps included).
- Triggers: locked ship/zone, can't afford ship/node, loadout full, special
  pressed with 0 charges. Using the "you took damage" sound for "button
  doesn't work" is confusing and beepy.
- Recommendation: **replace** with one soft low buzz (−14 dB, no alarm layer)
  or silence + existing floater text.

### 12. UI confirm arpeggio — SOFTEN
- Sound: `sfx_ui_confirm.ogg`, two-note arp 587→880 Hz + tail, 1.0 s, −4 dB.
- Trigger: every confirm everywhere — title, options, stage/ship select,
  contract toggle, Merc Shardworks equip/unequip toggle, debrief buttons.
  Dozens per session; a 1-second chime for toggling a checkbox is oversized.
- Recommendation: **soften** — single short note, −12 dB, 0.15 s. Purchases
  already have their own buy chime (#17).

### 13. Upgrade arpeggio reuse — KEEP for draft pick, REMOVE reuses
- Sound: `sfx_upgrade.ogg`, 4-note arp 523–1046 Hz, 1.35 s, −3 dB.
- Triggers: draft pick (~11/zone — legit reward, keep), **plus** repair-kit
  pickup (pitch 1.25), maxed auto-salvage conversion, and stepping into
  Reactor list-mode / overclock step 2 (−6 dB). A full fanfare for picking
  up a medkit or opening a sub-list inflates it.
- Recommendation: **keep for draft pick** (maybe −6 dB), remove/soften the
  repair, auto-salvage, and list-step reuses.

### 14. Streak sting reuse for reactor barges — SOFTEN
- Sound: `sfx_streak.ogg`, low 3-note thock sting, −7 dB.
- Triggers: kill-streak milestones 25/50/100/150/200 (rare, legit), **plus**
  every reactor barge spawn (6/run, two variants) and surge fallback.
- Recommendation: **keep milestones**, remove barge-spawn reuse (banner +
  edge marker already announce it).

### 15. Shield chime — SOFTEN
- Sound: `sfx_shield.ogg`, bright arp 659→1975 Hz, 0.95 s. Player shield
  block −1.4 dB, Repulser proc −2 dB, enemy shield-down −5 dB.
- Importance: shield block/down are real events; brightness + length + volume
  are more than they need, especially Repulser procs.
- Recommendation: **soften** — shorter, lower arp, −8 dB; enemy shield-down
  keep distinct (it's a "now hit it" cue).

### 16. Sniper targeting tick — SOFTEN/REMOVE
- Sound: `sfx_z2_sniper.ogg` opens with a 2093 Hz tick before the shot crack.
- Trigger: every sniper skiff shot. The crack itself is the tell; the tick
  is a beep before a beep-adjacent sound.
- Recommendation: **remove tick layer**, keep crack.

## Keep as-is (beeps that earn it)

### 17. Buy chime — KEEP
`sfx_meta_buy.ogg` arp 988–1975 Hz, −4 dB. Ship/meta-node purchase only.
Rare, celebratory, player-initiated.

### 18. Reroll / banish — KEEP
`sfx_reroll.ogg` shuffle + note, `sfx_banish.ogg` down-sweep, −4 dB.
Player-initiated, max a few per run.

### 19. Reactor core drop/pickup — KEEP (maybe −2 dB)
`sfx_reactor_pickup.ogg` rising sweep + choir, 1.45 s, −2.5/−4 dB, up to
~12/run (6 carriers × drop + pickup). Run-defining event; sound matches.

### 20. Nova Blaster charge ticks — KEEP
`sfx_rail_charge.ogg` rising sweep + accelerating 1568 Hz ticks, −4.5 dB,
per rail shot. It's a timing telegraph the player aims by — the model for
the new Black Hole charge indicator. (Hidden reuse: quiet −15 dB riser
before music surge/boss transitions — inaudible as a beep, fine.)

### 21. Boss weak-point sting — KEEP
Crit sound pitch 1.35, −6 dB, every ~10.5–14 s in boss fights. "Shoot here
now" is exactly what a sting is for.

### 22. Boss intro stack — KEEP one, not three
Boss warning currently layers klaxon (#6) + boss-intro sting + roar fallback.
Keep sting + short klaxon, drop overlap. Once per zone, ceremony is fine.

## Not beeping (checked, silent — good)
Draft opening itself, dash-ready, special-ready, near-miss graze, contract
pay tally, daily contract. No sound on these; don't add any.

## Suggested cut list (if Christopher approves a pass)
1. Remove mine proximity beep (#1) and mine-arm chirps (#10).
2. Low-hull: 2.5 s cadence, −12 dB, heartbeat thump (#2).
3. UI hover: no mouse beeps; key/pad tick −16 dB or none (#3).
4. Shard ping: 4/sec, −18 dB (#4). Enemy-hit: drop 2050 Hz partial,
   0.09 s throttle, −9 dB (#5). Crit throttle 0.35 s (#8).
5. Full klaxon = boss intro only; slam/charge/surge get short low ticks
   or banner-only (#6, #7).
6. Strip 880 Hz alarm layer from player-hit (#9); denied = soft buzz (#11).
7. Confirm = short quiet note (#12); upgrade arp = draft pick only (#13);
   streak = milestones only (#14); shield chime shorter/quieter (#15);
   sniper tick layer out (#16).
