# Awaiting Christopher's Verdict

Running list of shipped judgment calls and feel-checks waiting on Christopher's playtest. Nyx maintains this: new flags land here when a build ships, items come off only when Christopher rules. Surfaced with build reports — never re-asked piecemeal.

## Open

- **Surge pooling** (shipped `ecefdc8`) — Surge bonuses feed shared additive pools, no multiplicative stacking. His veto still open.
- **Ladder difficulty trim** (shipped `ef88947`) — Elite/Rear Guard ladder shipped at ~1.9× old road damage; full-strength constants measured ~9×. Hotter is a one-line change. His call.
- **Stoneheart Strata Stomp heat** (shipped `b772266`) — phase-1 tracked ground slam measured at the top of the boss damage range (camp spot 143 hull/25s). Possibly too hot; knobs are cadence + eruption damage.
- **Corridor feel** (shipped `b772266` + `ef88947`) — 4:00 runs, full-width open field, multi-direction spawns (front 51% / rear 16% / flanks 33%), Elite→Rear Guard escalation ladder. Combined feel unjudged.
- **Zone 4 damage skew** (shipped `7d43740`) — Zone 4 damage skews boss-heavy (road 86 of 172 total). Road-hotter tuning knob is zone_difficulty/spawn weights. His call.
- **Epic boss retrofits, combined feel** (shipped Dec 27–28) — Stoneheart S3 / Tempest Fang T4 / Veilmother V1, strengthened after his first verdict. Combined feel is his to judge, whenever.
- **Music seams** — zone intensity-variant transitions (sparse→groove→surge→boss). Ears check pending.
- **Forge Press ceremony** — look/feel of the fusion ceremony. Unjudged.
- **Power Shards card face** (shipped `a34e956`) — the reactor Power Shards card shows the draft card's "NEW — LV1 ON PICK" line verbatim. Suppress on the reactor version only if he says so.

## Landed Dec 29 — verdicts owed

- **Zone 4 ring soup fixed** (shipped `babae7a`) — culprit was Rime Skater frost wakes (144–198 concurrent bright rings); now soft frost slicks, visual only. Readability check at density is his.
- **Zone 4 stray lightning fixed** (shipped `babae7a`) — it was the Coldfire Wisp column "mark" (two bright full-height lines); now a frost seam of ice cracks. Visual only.
- **Zone 4 frozen debris** (shipped `babae7a`) — 6 new painted frozen props wired into every debris surface. Identity check.
- **Zone 3 debris matched** (shipped `babae7a`) — in-field obstacles and corridor props now draw the Shallows set (was warm Belt asteroids). Bonus: Zone 2 corridor props swapped from Belt set to derelict-fleet set under the same rule.
- **Zone 4 music v2 "Cold Iron"** (shipped `babae7a`) — 808 pounding bass + mid-bass knock, grim D-minor unresolved progression, ice bells, frozen choir. Ears are the verdict.

- **Zone-unique Elite/Rear Guard plates** (shipped `d951f21`) — 8 painted plates, one Elite + one Rear Guard per zone. Readability/identity check.
- **Parasite + Scattergun overhaul** (shipped `d951f21`) — new icons, Parasite wither/drain FX, Scattergun muzzle/pellet/shred FX. Numbers untouched. "More impressive" is his call.
- **Soft draft cap** (shipped `d951f21`) — knee 18, +15/draft, ceiling 100; proven 37 drafts at his pace. Snowball feel check.
- **Ascension rework** (shipped `102f081`) — fusion-lock, 37 fusion pairs, 37 ascension-tier items (20 normal + 17 grand, Triples folded in), prestige pricing. Whole-system feel check.
- **Ascension level gate (agent judgment call)** — fused weapons may ascend at ANY level (doc rule 8 was undecided); requiring LV3 parents would push the accepted 12-pick price to ~16–20. One-line change if he rules otherwise.
- **GLASS STAR retired** — its identity was Ricochet's bounce; no Ricochet-free recipe carries it. Back only with a new identity, his word.
- **Deadeye has 0 fusion pairs** (after Ricochet removal) — keeps only the Executioner evolution. Authoring Deadeye fusions is a remedy on the table (also covers Salvage Collector / Repulser Shield, grand-slot only).

## Ruled (kept for the record)

- Power Shards reactor card: shipped as designed (draft-style +50 hull/+2000 score), Dec 29.
- Ascension rework design + prestige economy: accepted Dec 29.
- Soft cap shape: Option B with +15, knee 18, ceiling 100 — Dec 29.
