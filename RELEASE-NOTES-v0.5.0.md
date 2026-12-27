# Starfall Corridor — Demo v0.5.0

*Get paid. Choose a side. Bring back a sunrise.*

**This demo has two zones:** the Asteroid Belt (Stoneheart Titan, Stoneheart) and the Derelict Fleet (Tempest Fang, Keelstar). Zone 2 unlocks permanently once you recover the Stoneheart.

## What's new since v0.4.0

- **Power Shards now drive your upgrades** — this is the big one. Every shard you collect fills the NEXT UPGRADE bar on the HUD. When it fills, the 1-of-3 upgrade choice appears immediately, right in the fight. No more invisible kill counts, no more waiting, no queue. Shards still bank between runs and still spend in the Shardworks exactly as before
- **Fusion Reactors are events now** — a heavy reactor carrier arrives with an escort, announced in the field. Kill it, grab the core it drops, and the fusion menu opens on the spot. About 8 events per zone, spread across the whole run — and never two at once
- **Healing completely reworked** — repair pickups are gone from the levels. Instead, a white supply ship with red crosses may pass through a couple of times per zone (chance-based, max 2). Fly close with a damaged hull and it repairs 30% of your max hull, then leaves. Healing is now something you watch for, not something lying around
- **Black Hole is now Crush Core** — the round flies out, anchors, and pulls enemies into one point (never you), then crushes everything it's holding with damage that ramps up the longer they're held. When it expires it collapses in a burst — strongest at the center. Same name on the card: Black Hole. New behavior under it
- **Fusions and Ascensions pulled apart properly** — Fusion means two powers combined, working together in one slot. Ascension means those two powers evolve into something new and greater — and the evolved powers now genuinely do new things (Storm Field's beam feeds its dome, Carrier Wing launches squadron strikes, Glass Cannon becomes the Glass Star's crit fan, and more). Pairs that have an Ascension no longer show up in the Fuse menu. Overclocked Reactor Core IV got a real buff too
- **Harder game, both zones** — Jon said v0.4.0 was too easy, so: enemy HP ramps higher, spawns come faster and thicker, elites show up earlier and more often, and standard enemy bullets and contact hits each went up a point. Zone 2 also got its own step-up — denser spawns, tougher enemies, faster sniper and welder cycles, tankier mini-bosses — so it's now clearly harder than Zone 1 instead of barely
- **Pause menu shows your build** — pause now displays your full inventory: weapon and accessory icons, power levels, which powers are Fused or Ascended (and at what tier), and how many specials you have left
- **Whole new UI look — "Shardline"** — new fonts (Orbitron headers, Rajdhani body), shard-cut angled panels everywhere, a segmented hull bar that shifts green-to-red, a segmented boss bar in the boss's own element color, and a proper title treatment with the shattered sun. Menus, star map, hangar, Shardworks, draft cards, pause, debrief — all of it
- **Boss polish** — Stoneheart Titan and Tempest Fang are the bosses' final names. Tempest Fang's Keelstar strikes no longer use a bolt-in-a-circle telegraph: the strike point gathers charge, arcs crawling outward, then the bolt falls. His charged arc orbs are now proper painted lightning spheres with ghost trails instead of flat discs. The Acid Bomb cloud is fixed — it read as a rounded square at fusion scale; now it's a true round cloud. And the Bastion's exhaust plume no longer streams into its own hull

## Controls

| Input | Action |
|---|---|
| WASD / arrows | Move |
| Mouse | Aim |
| Hold left click | Fire |
| Shift / Space | Dash (i-frames) |
| Q | Ship special |
| 1–4 or click | Pick upgrade card |
| R / B (draft) | Reroll / banish |
| F | Autofire toggle |
| G | Fullscreen |
| P / Esc | Pause |
| M / V | Music / SFX mute |
| Controller | Left stick move, right stick aim+fire, A dash/pick, LB/RB special, Start pause |

## Install

Windows, single file — download `Starfall.Corridor.exe` and run it. No installer, no extra files.

Windows SmartScreen may warn because the build is unsigned: click **More info → Run anyway**. That's expected for an indie demo build.

New testers: the full step-by-step setup (including the optional Godot route) is in `TESTER-GUIDE.md` in this repo.

## Feedback wanted

- The new shard-driven upgrades — does the bar fill at a good pace? Do choices arrive when you want them?
- Reactor carrier events — is the carrier a fair fight on a young build? Does the core pickup read clearly?
- Difficulty after the step-ups — where does it bite, and is Zone 2's jump over Zone 1 fair?
- The supply ship — do you notice it in time? Is two-per-zone-max the right amount of healing?
- Crush Core — does the pull-and-crush feel as strong as it reads?
- Anything that felt weak, broken, or confusing
- Bugs, crashes, performance, audio issues

Thanks for flying the corridor.
