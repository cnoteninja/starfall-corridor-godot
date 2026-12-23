# Starfall Corridor — Godot Edition

90s space-anime twin-stick roguelite. Godot 4 port of the single-file HTML5 demo
(https://cnoteninja.github.io/starfall-corridor/).

## How to open and run

1. Open **Godot 4** (4.3 or newer; built/tested against the 4.x line).
2. In the Project Manager, click **Import**, browse to this folder, and select
   **`project.godot`**, then **Import & Edit**.
3. Press **F5** (or the Play button, top right) to run the game.
4. Click or press Enter on the title screen to launch.

No asset downloads or plugins needed — all art is procedural (`_draw`) and all
audio is synthesized in code.

## Controls

| Input | Action |
|---|---|
| WASD / arrows | Move |
| Mouse | Aim |
| Hold left click | Fire |
| Shift / Space | Dash (i-frames) |
| 1–3 or click | Pick upgrade card |
| F | Autofire toggle |
| P / Esc | Pause |
| R | Restart (pause / end screens) |
| M / V / X / G | Music / SFX / screen-shake / fullscreen |

## The demo

- **One zone:** Asteroid Belt. **320 kills** summons the Gatekeeper, the
  **Boulder King** — and he shows up by **5:00** no matter what, so the level
  always ends. Kill him to clear the demo.
- **Ball x Pit power rules:** every power caps at **LV3**, **4 weapon slots +
  4 passive slots**, upgrade pick every **25 kills**. Evolutions/fusions need
  both components at LV3 **and** a **Fusion Reactor**, dropped by the gold
  mini-boss squadrons every 100 kills (or take Fission for random level-ups).
- Weapons include the constant thick **Ion Cannon** beam, purple **Chain
  Lightning**, the **Tesla Shield** shock bubble, seekers,
  orbit drones, ricochet/split rounds — 9 weapons, 9 passives,
  7 ascensions.
- Enemies: Drifters, Darts, Weavers (shoot back), Bulwarks, Mines.
- Kill-streak banners, shard pickups with crystalline ping, chunky 90s RTS
  kill boom, Eva-style 116 BPM orchestral march (Dm–Bb–Gm–A), best
  score/kills saved between runs.

## Project layout

- `project.godot` — project settings (960×640, GL Compatibility)
- `main.tscn` — single scene, one Node2D
- `scripts/main.gd` — the whole game: loop, combat, upgrades, procedural
  drawing, synthesized audio
- `icon.svg` — project icon

## Notes / differences from the HTML demo

- PC keyboard + mouse only for now (no touch/gamepad yet — the HTML build has
  those; they can be added in Godot input actions later).
- Art is a procedural approximation of the HTML look (white twin-boom hero
  with red tips and "07", asteroids outside the corridor rails, eclipsed gas
  giant, broken station ring), not a pixel-perfect copy.
- Music is a synthesized chord-pad/ostinato loop in the same key/tempo, not
  the full arranged WebAudio score.

## Parked

- **Lance Rounds, Heavy Pulse, Nova Rounds + Railstorm/Executioner/Storm Nova ascensions** — parked Dec 23, 2026 at Christopher's word ("lance, heavy and nova rounds can all be removed"). Code left inert in `main.gd`; re-add the UPGRADES/EVOLUTIONS entries to bring them back.

- **Nova Torpedoes + Supernova ascension** — parked Dec 23, 2026 at Christopher's word ("remove 6"). Code left inert in `main.gd`; re-add the UPGRADES/EVOLUTIONS entries to bring them back.
- **Gravity Well + Singularity ascension** — parked Dec 23, 2026 at Christopher's word ("remove this one for now"). Code left inert in `main.gd`; re-add the UPGRADES/EVOLUTIONS entries to bring them back.
