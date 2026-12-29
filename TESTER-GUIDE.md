# Starfall Corridor — Tester Guide

Welcome, and thank you for testing. There are two ways to play. **Route 1 is the easy one** — most testers should use it.

---

## Route 1 — Just play (no installs)

You get a single file: `Starfall.Corridor.exe`. That's the whole game.

1. Download the `.exe` from the link you were sent.
2. Put it somewhere easy to find, like your Desktop.
3. Double-click it. The game opens.
   - Windows may pop up a blue box saying "Windows protected your PC." That's normal for a small indie game. Click **More info**, then **Run anyway**.
4. Press **G** in game for fullscreen.
5. Play.

**Checkpoint:** you should see a short story intro, then the title screen. If you see those, you're in.

No Godot, no setup, nothing to install. When a new version comes out, you just download the new `.exe` and replace the old one.

---

## Route 2 — Run it in Godot (optional)

Use this only if you want the project itself — for example, to look at how something works or report a bug with exact steps. It takes about 10 minutes the first time.

1. **Install Godot 4.3** (the game is built on this version — other versions may misbehave).
   - Go to https://godotengine.org/download and download **Godot Engine 4.3** for Windows (the standard version, not .NET).
   - It's a single `.exe` in a zip. Unzip it anywhere and double-click to run — Godot doesn't need a traditional install.
2. **Get the game project.**
   - Go to https://github.com/cnoteninja/starfall-corridor-godot
   - Click the green **Code** button → **Download ZIP**.
   - Unzip it somewhere you'll remember, like `Documents\StarfallCorridor`.
3. **Open the project.**
   - In Godot, click **Import**, browse to the unzipped folder, and select the `project.godot` file inside it.
   - Click **Import & Edit**. The project opens in the editor.
   - **First open only:** wait about a minute while Godot imports the art and sound. If anything looks missing the first time, close and reopen the project once.
4. **Play.**
   - Press **F5** (or the ▶ play button, top right). The game starts.
   - Press **G** in game for fullscreen.
5. **Stop** with **F8**, or just close the game window.

**Checkpoint:** F5 → story intro → title screen. You're running the game.

**Getting updates on Route 2:** download the ZIP again and replace the folder, then reopen. (If you know Git, cloning the repo and pulling is faster.)

---

## Controls

| Action | Keyboard / Mouse | Controller |
|---|---|---|
| Move | **W A S D** or arrow keys | Left stick |
| Aim | Mouse | Right stick |
| Fire | Hold **left mouse button** | Right trigger |
| Autofire on/off | **F** | Y |
| Dash | **Shift** or **Space** | A / triggers |
| Special (3 per run) | **Q** or **right mouse button** | Shoulder buttons |
| Pause | **Esc** | Start |
| Fullscreen | **G** | — |
| Music on/off | **M** | — |
| Sound effects on/off | **V** | — |

In menus: mouse, arrow keys + **Enter**, or the controller all work.

## How the game works (30 seconds)

- You fly a mercenary ship through zones, collecting **Power Shards** from kills.
- Collecting shards fills your upgrade bar — when it fills, you pick **1 of 3 upgrades**, right there in the fight.
- Shards you bank are spent in the **Shardworks** (from the title screen) on lasting upgrades. **Banked shards are never lost — but a run only banks what it earns if you CLEAR the zone.** If your ship dies, that run pays nothing: no shards, no bonuses. The one exception: your ship still keeps the **XP** it earned (1 kill = 1 XP), win or lose.
- **NEW — Zones 1–3 are corridor runs now:** a **4-minute** road to the boss, shown on the journey bar at the top of the screen. The corridor stays at **full width the whole run** — the walls never close in. Twice on the road the corridor **seals** and a gate mini-boss blocks you — at about **1:20** and **2:40**. Kill it to move on. Each zone has its OWN two gate mini-bosses, built from that zone's enemies at about **half the boss's strength** — real fights, not speed bumps:
  - **Zone 1 (Asteroid Belt):** the **Gravehauler**, then **The Surveyor**.
  - **Zone 2 (Derelict Fleet):** **The Galvanizer** (calls lightning down on your position — keep moving) and **The Rodkeeper** (plants zapping grounding rods and sheds storm drones).
  - **Zone 3 (Nebula Shallows):** **The Tollkeeper** (its bell-strike leaves burning denial water where it lands — don't stand in it) and **The Mistprowler** (vortex pools and mistwraiths).
  - Also new: **Stoneheart stomps in phase 1 now** — the ground under you is marked and FOLLOWS you before it erupts. Parking under him is no longer safe.
- **NEW — you launch from a carrier, and that's all it does.** Your run starts with a launch off the carrier's deck; then the carrier leaves. When the boss dies, it comes back and picks you up. There is nothing to defend and nothing behind you to protect — the only way to lose is your own ship.
- **NEW — they come from everywhere now (Zones 1–4):** enemies no longer arrive only from the front — they come in from the **sides and behind you** too, and the big surge waves close in as a ring. Expect to be **surrounded**. The road's side walls are **gone** as well: the field is open space now. There's still an invisible edge to the play area — you just can't see it, and it never hurts you.
- **NEW — the road escalates (Zones 1–4):** once the **first gate mini-boss dies**, every new enemy that arrives is **Elite** — look for the **winged crest** plate on the hull, painted in that zone's own colors (bronze and amber in the Belt, brass and lightning-blue in the Fleet, violet shell in the Shallows, ice crystal in the Ring). Elites are tougher, faster, shoot harder and ram harder. Once the **second gate dies**, new arrivals are **Rear Guard** — the **heavy spiked mantle** plate, again skinned for the zone it is in — a full step above Elite again. Enemies already on the field when a gate falls stay as they are; the upgrade applies to new arrivals. And Elite / Rear Guard hulls **resist burst damage**: no single blast, splash or special can take more than a chunk of their health at once — a pack hit by your biggest shot comes out hurt, not erased. Focused fire still kills them at a fair pace.
- **NEW — one ship, one life.** No spare lives, no respawns. If your hull hits zero, the run is over (your ship still banks its XP, as always).
- **NEW — intensity tiers (Zones 1–3):** every tier runs the same 4:00 road. **Turbo** and **Light Speed** don't shorten the level — enemies arrive **faster** and in nastier mixes (more darts, more elites), and a clear pays more (×1.25 / ×1.5).
- **NEW — CHARTED:** the first time a ship clears a zone, it has **CHARTED** that zone. Zone 2 opens when **2 different ships** have charted Zone 1.
- **The star map shows 8 zones.** Zones 1–3 are playable; Zones 4–8 are named but locked, and get their own conversions in future updates.
- **NEW — ship levels:** every ship levels up permanently from its kills (up to level 15), gaining small stat boosts. Levels are shown on the ship select screen.
- **Heads up:** this build resets all progression once — everyone starts over. Your settings are kept.
- Sometimes a big **reactor carrier** ship arrives with an escort. Kill it, grab the core it drops, and you can **fuse** two maxed-out powers into one stronger power — but only pairs whose mechanics actually fit together. If a combination makes no sense, the Reactor won't offer it. Happy with your build as-is? The Reactor always offers **Power Shards** too — scrap the core for +50 hull repair and +2000 score and keep your kit exactly as it is.
- **NEW — three new weapons (14 total now):**
  - **Parasite** — an anchor bolt latches onto an enemy and a green tether drains its life-force into your hull while the link holds. Drift too far away and the tether snaps; if the host dies, it's over — find a new host. At max level it can hold two hosts at once.
  - **Beam Scythe** — every few seconds it fires a wide cutting beam in your aim direction for about a second. It cuts through everything in the line, and you can sweep it while it burns. Your normal cannons keep firing the whole time — the beam never replaces them.
  - **Scattergun** — a cone of molten pellets. Devastating up close, weak at range — get in their faces. Point-blank hits shove smaller enemies backwards.
- **NEW — two accessories changed:** **Tribute Core is gone** (nothing can give you extra specials anymore — you get 3 per run, that's it) and **Onslaught** replaces it: kills build a damage bonus on your main guns that never fades during the run. **Reactor Core is gone** too, replaced by **Ricochet**: your main-gun shots bounce from enemy to enemy. Also, Crit Core is now called **Deadeye** and Giantslayer Core is now just **Giantslayer**.
- **NEW — Ricochet is gone.** The accessory, its bounce, and its Glass Cannon / GLASS STAR evolutions are removed entirely (11 accessories now). If you were running it, that build is retired — Deadeye keeps its Executioner evolution.
- **NEW — Ascension works differently now.** Fuse two powers into a superweapon. **Superweapons can't fuse further** — two superweapons **ascend** into an evolved power, and two superweapons plus one regular power make a **grand ascension** (the old Triple Ascensions live on as grands). A superweapon can still be overclocked, but it can **never be sacrificed** to overclock something else. Ascensions are prestige items now: one takes four maxed powers, a grand takes five — most runs end with strong superweapons, so plan for the one ascension you really want.
- **NEW — Parasite and Scattergun got real art and real effects.** Both have painted icons now (Parasite was a placeholder glyph before). Parasite's tether is a thick living strand with life-force visibly streaming into your ship, and tethered enemies visibly wither — when one dies drained, its remaining life-force rushes home. Scattergun pellets are molten slugs with tracers, a heavy muzzle blast, and point-blank hits that visibly shred. Numbers are unchanged — this is all feel.
- **NEW — the Extra Cell ship mod is gone from the Shardworks.** It was the last thing that could give a 4th special charge. Specials are **3 per run, fixed, no exceptions** — if you owned Extra Cell, its 700◆ was refunded automatically.
- **Renamed fusions:** Snare Dome → **Snare Field**, Tempest Dome → **Tempest Cage** (both are Tesla Shield fusions — the new names fit the family).
- Each zone ends with a **boss**. Beat it to move on.
- Killed enemies sometimes drop a **green repair cell** — fly over it with a damaged hull to restore hull. It waits on the field for a while, and it isn't used up if your hull is already full.

## What to test

Everything — but these help most:

- **Difficulty.** Too easy? Too hard? Which zone, and what killed you (or couldn't touch you)?
- **Anything that looks wrong.** Flat shapes, missing art, text cut off, things that look cheaper than the rest. Screenshots are gold.
- **Boss fights.** Could you camp in one spot? An attack you couldn't read or dodge?
- **Sound.** Anything silent that should make noise, or any annoying beep/buzz.
- **Performance.** Stutter or slowdown — note what was on screen when it happened.

## How to report back

For each thing you find, four lines is plenty:

1. **What happened** — one sentence.
2. **Where** — which zone / boss / menu screen.
3. **How often** — once, or every time.
4. **Screenshot or video** if you can (Win+Shift+S for a screenshot).

"This is broken" is fine. "Zone 2 boss, the lightning wolf's jump attack hit me when I was clearly out of the way, happened twice, screenshot attached" is *great*.

Send feedback to whoever sent you the build.

## Troubleshooting

- **Blue "Windows protected your PC" box** → More info → Run anyway. (Route 1.)
- **Game opens tiny / huge** → press **G** for fullscreen, or check Options on the title screen.
- **No sound** → check the Options screen first, and that **M** / **V** weren't pressed by accident.
- **Godot says the project is for a different version** → you need Godot **4.3** specifically. (Route 2.)
- **Godot project opens but art is missing** → close and reopen the project once so the import finishes. (Route 2.)
- **Controller not responding** → click the game window once so it has focus, then move a stick.
