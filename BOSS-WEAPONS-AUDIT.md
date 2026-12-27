# Boss + Weapons Audit — Dec 24, 2026

Audit only, no code changes. Numbers from `scripts/main.gd` (commit 8ef225b era).
Unit: weapon DPS as multiple of `player.damage` per second (×/s). Base cannon = 8×/s
(1.806 dmg × 8 shots/s ≈ 14.4 DPS). Accessory multipliers stack on top of everything.

## Headline finding

**Boss armor DPS budget makes build power nearly invisible.** Boulder King caps sustained
hull DPS at 30/36/42/50 by phase; Baron 34/40/47/56. A decent LV3 build already exceeds
the cap, so Ascended and Triple builds kill bosses barely faster than a plain good build.
The fantasy "I built a monster, now melt the boss" is capped out. This is the #1 fix.

TTK model (hull only, perfect uptime):
- **Dec 26, 2026 update:** boss HP raised +50% at Christopher's direction (Boulder King
  1400→2100, Salvage Baron 1650→2475). Armor DPS budgets were left unchanged, so the
  budget-limited stretch of each fight simply lasts ~50% longer — that longer fight is
  the intent. Floors below scale accordingly (BK ≈ 55s, Baron ≈ 57s hull-only). Per-hit
  caps are % of max HP, so they scale too (BK 84→126 dmg, Baron 91→136 dmg). Phase
  thresholds are %-based and unchanged.
- **Dec 26, 2026 update 2 — OVERSHIELDS REMOVED, RAGE/DEFENSIVE STATUSES IN:**
  at Christopher's direction the bubble overshield system is gone entirely (enemy
  bubbles, boss shield pools, Daidara's shell gate, Baron's crane shield regrab,
  Plate Shift's shield grant, cryo "brittle shield" interactions). Boss defense is
  now the status cycle shared with elites/minis/tugs: at every phase break the boss
  RAGES (3s: all damage ignored, +50% damage dealt), then is WEAKENED (3s: +50%
  damage taken, −40% dealt) — the weakened window replaces the old shield-break /
  shell-break vulnerable payoff. DEFENSIVE stance (10s, half damage, once per 45s):
  Daidara triggers it on sustained capped fire (~120 dmg inside the decay window);
  Raiju-9's crane grab hauls a wreck plate up as the stance. TTK impact vs the
  floors below: shell gates and shield pools no longer add their invulnerable /
  soak time; each phase instead adds a fixed 3s rage (no damage) + a 3s weakened
  window at +50% taken, which roughly nets out for strong builds and shortens
  weak-build stalls. Baron's "crane shield economy (throws spend shield)" note
  below is superseded: throws now draw straight from arena debris, and the crane's
  payoff is the defensive brace. Weld fairness item 6 ("make weld break on shield
  break") is moot — no shields to break.
- **Dec 26, 2026 update 3 — SAME-DAY REVISION (supersedes update 2's scope):**
  Christopher clarified: "the bubbles were fine before" and rage/defensive were
  meant for BOSSES ONLY. Final state: non-boss enemies have their bubble
  overshields back exactly as pre-update-2 (tug 12, elite ×2.5, carrier 16%,
  miniboss 20, mini phase-2 refresh to 10, cryo brittle, black-hole shield
  zeroing, bubble renderer + tug shield-plate art) and NO statuses. Bosses keep
  update 2 unchanged: no shield pools, no shell gate, no crane shield regrab —
  rage at phase breaks + weakened window, defensive brace (Daidara sustained
  fire / Raiju-9 crane plate), 10s / 45s. One latent pre-existing bug found and
  fixed along the way: the tug's shield grant sat in a Dictionary.merge() call,
  which never overwrites existing keys, so it was silently dead — it is now a
  direct assignment like the carrier/miniboss grants. Rage VISUAL also changed
  same day: no flame puffs — deep crimson glow/outline on the hull, pulsing red
  aura ring at the base, and an aggressive tremble/shudder while raging (label
  and roar kept).
- Boulder King 1400 HP: phase HP 350 each ÷ caps ≈ 11.7+9.7+8.3+7.0 ≈ **37s floor**,
  plus 3 shell gates (adds + up to 6s invulnerable each) and frontal shield pools
  70/55/40/30 if not flanked → realistic **45–60s** strong build, **60–90s** weak build.
- Salvage Baron 1650 HP: ≈ **38s floor**, plus shield regrab (55+12/phase, ~8–11s cycle),
  weld heals if not interrupted → realistic **50–70s** strong, **75–100s+** weak (enrage at 90s).
- Per-hit cap (6% / 5.5% = 84 / 91 dmg) rarely binds except Nova Blaster crits and
  specials. Tick resistance (×0.55) and crit resistance (crit bonus ×0.4) quietly tax
  Ion/Tesla/Saw and crit builds vs bosses with no on-screen explanation.
- Specials chip 1.0–1.8% max HP — correct "weak vs boss," but "SPECIAL RESISTED" reads
  as punishment; the bullet-clear is the real value and isn't sold.

## Bosses — ranked improvements

1. **Raise armor budget with build tier / soften cap** (impact high, effort low).
   E.g. caps +40% (BK 42/50/59/70) or budget scales with Ascension count. Triple TTK
   should land ~25–30s, decent build ~45s, weak ~75s. Keep per-hit cap as anti-delete.
2. **Boulder King pattern variety** (high/medium). Current: aimed fan (5→9 shots),
   radial with player-facing gap (P2+), spiral 2–3 arms (P3+), charge, shell+adds.
   All bullet patterns, no arena hazard, no rock throws/debris, charge is the only
   positional test. Add: telegraphed rock-slam zones, rolling boulders, crystal spike
   lines — terrain identity vs Baron's industrial kit.
3. **Shell gate pacing** (medium/low). 3 invulnerable gates + add trickle every
   5–6.5s can stall a strong run. Shorten shell to 4s max, or shell takes damage at
   25% so DPS still progresses the fight.
4. **Telegraph readability** (medium/low). Charge has floater+sound (good); radial gap
   is invisible until fired; spiral start has no tell. Add brief ring/flash tells.
   Phase changes unannounced per Christopher's rule — keep, but armor-break beat exists.
5. **Weak-point reward** (medium/low). Flank bypass + charge-recovery window is good;
   add +25% flank damage (mirror Baron's pod +60%) so positioning pays, not just unblocks.
6. **Baron weld fairness** (medium/low). Interrupt needs 70 dmg in 3.2s ≈ 22 DPS —
   trivial for strong builds, hard for weak ones already behind; heal 16 HP/s × 3.2 = 51.
   Scale interrupt threshold by phase or make weld break on shield break.
7. **Enrage communication** (low/low). 90s soft enrage speeds patterns ×0.8/×0.75 with
   +2 bullet dmg; no visual state change called out. Fragment-seep intensity already
   rises with HP loss — tie enrage tint/roar to it.
8. **Add composition** (low/medium). Trickle adds are generic; zone-flavored elites at
   P3/P4 would raise stakes without new systems.

Baron is the stronger design: anchored movement, crane shield economy (throws spend
shield), weld DPS race, welder sweep, fuel vents, debris rain, pod weak points.
Boulder King needs the same "completely different stack" love in reverse — terrain/rock kit.

## Weapons — DPS/coverage model (LV1 / LV2 / LV3, ×/s single-target unless noted)

| Weapon | LV1 | LV2 | LV3 | Coverage / notes |
|---|---|---|---|---|
| Cannons (base) | 8 | — | — | aim lane; accessories multiply this |
| Ion Cannon | 10 | 14.5 | 19 | full lane pierce, width 10/23/37; boss tick ×0.55 |
| Chain Lightning | +6.4 | +12.8 | +19.2 | crowd only, 80%/jump off cannon hits; **0 vs boss alone** |
| Seeker Missiles | 2.9 | 6.9 | 13 | homing + splash 55/70/85; fire-and-forget |
| Flak Cannon | 2.8 | 4.2 | 12.2 | AoE 78/95/115 + shrapnel; LV3 doubles shells |
| Plasma Saw | 4.7 | 6.5 | ~17.6 | per-blade contact+burn; LV3 2 blades, needs contact |
| Meteor Caller | 1.5 | 4.3 | 9.2 | AoE telegraphed, delayed; cluster targeting |
| Nova Blaster | 2.2 | 3.8 | 6.7 | pierce lane, huge per-hit; charge+cooldown gated |
| Tesla Shield | 2.2 | 3.4 | 4.8 | everything in 105/135/170 bubble + slow |
| Singularity Mines | 1.7 | 2.7 | 4.4 | delayed AoE + pull utility; positional |

## Weapons — ranked buffs/nerfs/reworks

1. **Ion Cannon dominant** (nerf or others up). LV1 alone beats base cannons and
   pierces a lane; LV3 19×/s is ~2.4 cannons. Draft auto-pick. Trim tick dmg
   (0.55+0.45/lvl → 0.45+0.35/lvl: 8/11.5/15×) or narrow LV1 width.
2. **Chain Lightning dead vs boss** (buff). Pure crowd tax; boss fights it does
   nothing unless adds alive. Let arcs jump to boss at 40% when no enemy in range.
3. **Singularity Mines weakest** (buff/rework). Lowest DPS, delayed, positional in a
   kiting game. Interval 2.6/2.2/1.8 → 2.0/1.7/1.4 and pull also slows; or mines
   arm instantly and chase slowly (creeping is Ascension-only now).
4. **Meteor LV1 dead pick** (buff). 1.5×/s delayed vs Ion LV1 10×/s instant.
   LV1 count 1→2 or interval 3.4→2.6; LV3 fine.
5. **Tesla low damage, high utility** (small buff). Slow (×0.8/0.75/0.7) + bubble
   coverage carries it; DPS 2.2/3.4/4.8 → 2.8/4.2/6.0 makes LV3 feel like a weapon.
6. **Nova Blaster feel > numbers** (tweak). DPS modest, per-hit huge — correct
   identity, but boss per-hit cap + armor budget eat the payoff. Exempt first orb
   hit per charge from armor budget, or cap counts at 1.5×.
7. **Seeker/Flak LV3 spikes** (watch). Both jump ~2–3× at LV3 (count doubling).
   Fine as payoff, but LV2 feels flat by comparison; smooth: Flak LV2 shells 1→2
   at lower dmg, Seeker LV2 interval 0.75→0.65.
8. **Saw risk/reward now correct** post-overhaul (bullet-cut + dash-slash + burn).
   No change; monitor LV3 double-blade contact uptime.
9. **Accessories multiplicative stack** (watch). Rapid LV3 ×3.72 fire rate, Split +3
   projectiles, Reactor ×1.64 dmg — together ~×10 cannon DPS before weapons.
   Accessory track outscales weapon track; Glass Star/Bullet Storm dominate.
   Consider diminishing returns past LV2 on Rapid (1.55→1.4/lvl).
10. **Dead vs boss accessories**: Spite (contact only), Detonator (needs kills),
    Scavenger (needs kills) — three of eleven accessories do ~nothing in boss
    fights except vs adds. Give each a boss-mode trickle (Spite reflects bullet
    hits at 10%, Detonator procs on crit, Scavenger heals on phase break).

Ascension payoff is strong on paper (LV4 forms + tier surges + Nova) but boss armor
budget hides it — fixing #1 boss item fixes Ascension feel too. Visual/audio feedback
is rich across the roster post detail passes; weakest tells are Mines (arm state)
and Meteor LV1 (impact weight).

## Top 5 quick wins (low effort, high impact)

1. Raise boss armor DPS caps ~40% — builds feel powerful again.
2. Chain Lightning arcs to boss at 40% with no adds.
3. Ion tick trim + Meteor LV1 count 2 — draft balance at LV1.
4. Boulder King flank +25% damage; shell max 6s→4s.
5. Radial/spiral telegraph flash; enrage visual state.

## Big swings

1. Boulder King terrain kit: rock slams, rolling boulders, spike lines.
2. Boss-mode tricks for Spite/Detonator/Scavenger.
3. Mines rework: creeping/arm-instant identity at base.
4. Accessory diminishing returns + weapon-track parity pass.
5. Boss DPS-budget scaling with Ascension/Triple tier (power fantasy preserved,
   weak builds still challenged).

---

**Addendum — Dec 26, 2026: Black Hole redesigned as CRUSH CORE (Christopher's pick).**
The Dec 24 gravity-delete is gone: no instant deletion, no shield zeroing, no
one-chunk boss hit. The round now flies out ~1s, anchors, and pulls enemies
(never the player). Ships held at the core take crush damage on 0.25s ticks
that ramps with time held (LV1–4 base 2.2/3.0/4.0/5.6× player.damage/s,
+1.6/2.1/2.7/3.6×/s, cap 9/12/16/22×; overshields are chewed through
damage_enemy normally). On expiry it collapses: 7/10/14/20× burst at the
core scaling to 35% at the pull-radius rim. Bosses are not pulled; a boss in
the radius takes crush ticks at 2.6/3.4/4.4/6.0×/s via damage_boss tick
resistance (×0.55 + per-hit cap, so it stays under the armor DPS budget) plus
a one-shot collapse burst of 10/13/18/25×. Twin Singularities now boosts
interval/pull/crush cap/collapse instead of +1 delete; Frozen Singularity's
crush ticks also chill (tesla_slow 0.5×). Harness: trailer/crush_core_check.gd.
