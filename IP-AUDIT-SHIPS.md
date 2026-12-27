# IP Audit — Ship Designs, Names, and Specials

**Date:** Dec 27, 2026
**Scope:** All 8 playable ship sprites (`assets/ship_*.png` + `assets/hero.png`), ship names, faction names, special-ability names, boss and fragment names in `scripts/main.gd` and `STORY.md`.
**Method:** Sprites viewed directly; design intent read in `art-spec.md` §7 and `STORY.md`; web searches run for the hero-ship source and for name collisions.
**This is a risk-spotting audit, not legal advice.** Ratings: **CLEAR** (no action), **WATCH** (noted resemblance/collision, no change required, cheap fix exists), **FIX** (change recommended before commercial release).

---

## Verdict summary

| Ship | Sprite | Name | Verdict |
|---|---|---|---|
| Ember Runner (`ship_standard07.png`, `hero.png`) | Derived from a found reference picture; Vic Viper–family silhouette; big red "07" | Ember Runner — clear | **FIX** (sprite/markings) |
| Lancer (`ship_lancer.png`) | Generic needle-nose interceptor | Generic word; Star Wars Lancer-class frigate exists | WATCH (low) |
| Bastion (`ship_bastion.png`) | Original cathedral/stained-glass design; general 40k-Imperial gothic mood only | Same word as Supergiant's game *Bastion* and an Overwatch hero | WATCH (name only) |
| Wraith (`ship_wraith.png`) | Crescent scythe wings mildly evoke Cylon Raider / Shadow-craft family; own design | StarCraft's Terran **Wraith** is a famous starfighter; Halo has a Wraith vehicle | WATCH |
| Carrier (`ship_carrier.png`) | Original manta flying-wing; nothing like StarCraft's Carrier | "Carrier" is descriptive of its drone-platform job | CLEAR (name noted) |
| Pyre (`ship_pyre.png`) | Original molten-rock arrowhead | Supergiant's game *Pyre* (2017) exists; common word | CLEAR |
| Jackal (`ship_scavenger_ship.png`) | Original rusty patchwork claw ship | Generic animal name | CLEAR |
| Glasswing (`ship_glasswing.png`) | Original crystalline design | No famous collision found | CLEAR |

Factions: Planetfall Command **WATCH (low)**, Helion Combine **WATCH**, Machine Collective **WATCH (low)**; Iron Concord, The Cartel, Dawnbound, The Listener, Wakeborn Fleet **CLEAR**.
Specials: Nova Bomb **WATCH**; all others **CLEAR**.
Bosses/fragments: Stoneheart Titan **WATCH (low)**; everything else **CLEAR**.

---

## PRIORITY: The Ember Runner (hero ship) — FIX

### What the project itself says

- `art-spec.md` §7 (Hero ship): **"Reference: white twin-boom ship, red tips, '07'."**
- Christopher confirmed Dec 27, 2026: the first ship was found from a picture.
- `STORY.md` doubles down on it: the player character's callsign is literally **"07"** (flagged in the doc as a rename candidate), and the ship's roster name is "07 Standard" (internal id `standard07`).

### The sprite as shipped

`ship_standard07.png` and `hero.png` are near-duplicates — both carry the design, so any fix must be applied to **both** files. The design: weathered/chipped white armor; **two full-length parallel booms**, each with its own rear engine; **bright red tips on both boom noses**; a short central fuselage with a long blue multi-panel canopy slung between the booms; rear wing surfaces joining the booms with **red leading edges**; small red tail flashes; and a **large red "07"** painted on the left boom.

### Source investigation — what is this ship?

Web searches (Dec 27, 2026) for a white twin-boom ship with red tips and a "07" marking found **no exact franchise ship and no exact match for the reference picture**. No famous ship carries a big "07" as its identity marking. The closest lineage, and the one any shmup-literate viewer will name, is:

- **Vic Viper (Gradius series, Konami)** — the archetypal twin-pronged shmup hero ship: two forward prongs, centralized cockpit, white hull, blue canopy. The format is so iconic it has a fan genre named after it (LEGO's annual "NoVVember" Vic Viper builds). One data point worth knowing: **Gradius V's player-2 Vic Viper color scheme is white with red wing tips** — white + red tips is a real, published Vic Viper livery, not just a generic pairing.
- Generic ancestry behind that: the WWII **P-38 Lightning** twin-boom layout, which nobody owns.

**How close is the resemblance, honestly?** Moderate at the family level, not a copy at the detail level:

- *Shared (risky):* twin forward booms as the dominant silhouette read; white hero-ship hull; blue canopy; red accent tips. At thumbnail size — Steam capsule, hangar grid — the Ember Runner reads as "classic Japanese twin-prong shmup hero," i.e., the Vic Viper family.
- *Different (protective):* Vic Viper's prongs are nose-only forks on a single fuselage with one rear engine cluster and a central dorsal fin. The Ember Runner's booms are **full-length parallel nacelles, each with its own engine**, the canopy pod is slung *between* them, there is **no dorsal fin**, and the heavy chipped-paint weathering is a different finish from Konami's clean ships.
- *The real risk is provenance, not just resemblance.* Because the design was taken from a found picture, if that picture was itself a specific illustrator's Vic Viper artwork or another artist's original concept piece, the sprite could be substantially derived from one protected work — a stronger claim than "two ships in the same genre family." We could not identify the picture, so this risk can't be cleared by comparison; it can only be cleared by changing the design enough that derivation no longer matters.

### Riskiest elements, ranked

1. **The overall combination** — white + red tips + twin booms + blue canopy, on the *hero* ship: the face of the game on the title screen, hangar, capsule art, and every trailer. Highest exposure in the project.
2. **The big red "07"** — distinctive display markings are how ships get identified and compared. "07" isn't tied to a famous ship we could find, but it is the single loudest identifier on the hull, and it appears in the story as the player callsign, so it is load-bearing in two places.
3. **Red tips on both boom noses specifically** — the accent placement that, combined with white, matches the published Gradius V 2P livery.

### Remediation — keep the feel, make it clearly ours

The ship's feel = chunky weathered twin-boom gunship. None of that has to go. Change the identifiers:

1. **Kill the big red "07" on the hull.** Replace it with the Planetfall emblem (`assets/emblem_planetfall.png` already exists) plus a small dark stencil hull code (e.g. "ER-01"). If a numeral must stay, make it small, dark gray, and a different number — the original HTML spec actually had "07" as small dark text (5.5px, `#141824`); the painted sprite blew it up into a red display marking, which is where the risk crept in. (Story callsign "07" in text is a separate, much lower-risk use; STORY.md already flags it as a rename candidate if Christopher wants it gone too.)
2. **Change the tip color.** Move boom tips and wing leading edges from red `#d81f36` to Planetfall orange/amber — the ship's in-code accent is already orange (`Color(1.0, 0.62, 0.25)`). White + orange + twin booms no longer matches any published Vic Viper livery. Keep red, if wanted, as one thin stripe only.
3. **Change one structural beat at the nose.** Add a sensor/bridge bar joining the two boom tips (turning the open fork into an H-frame), or a prominent under-nose cannon/sensor cluster on the center pod. Either one changes the front silhouette — the angle every Vic Viper comparison starts from.
4. **Keep** the full-length twin engines, the between-booms canopy pod, the weathering, and the panel work — those are the parts that are already *not* Vic Viper.
5. **Apply to both files:** `ship_standard07.png` and `hero.png`.
6. **Paper hygiene:** if the original reference picture still exists anywhere in the project/chat history, keep it in internal records (it documents what was derived from what) but never use it in marketing, and don't describe the ship as "based on" anything in public copy.

After steps 1–3, the ship keeps its silhouette class (twin-boom gunship is a generic, P-38-old layout) but shares no distinctive marking, livery, or nose treatment with the Vic Viper family. That is the difference between "genre" and "derived."

---

## The other seven ships

### Lancer — WATCH (low)
Sprite: long needle nose, swept delta wings, ice-blue/white plating, red wingtip marks. This is the generic "fast interceptor" shape shared by dozens of shmup and Macross-family fighters; no distinctive feature (no specific wing geometry, marking, or canopy treatment) matches a particular franchise ship. Name: "Lancer" is a common word; a *Lancer*-class frigate exists in Star Wars and the Lancer is Gears of War's signature rifle. Neither blocks a ship named Lancer in an unrelated game. No change needed.

### Bastion — WATCH (name only)
Sprite: white-and-gold armored shrine-ship with a big stained-glass canopy, cherub-face turret ornaments, and slab armor. The mood is "gothic cathedral warship," a broad Warhammer 40k Imperial *aesthetic family*, but no 40k design has this silhouette or the stained-glass cockpit — that canopy is the most original single feature on any ship in the roster. Name: "Bastion" is the title of Supergiant's well-known game (2011) and an Overwatch hero. A ship named Bastion inside a game in a different genre is low confusion risk, but it is the most famous pre-existing game name on the roster; if any name ever gets a search-and-clear pass before a trademark filing, it's this one. No change recommended now.

### Wraith — WATCH
Sprite: dark purple-black bat/crescent ship, twin curved scythe wings sweeping up around a central armored body, glowing violet core line. The crescent-wing read mildly evokes the Cylon Raider (Battlestar Galactica) and the spiky organic read evokes Babylon 5 Shadow vessels — both are "menacing crescent alien ship" family traits, and the Wraith's armored, paneled, mechanical execution is its own. Name: the bigger flag. **StarCraft's Terran Wraith is a famous starfighter with this exact name and role**, and Halo's Wraith is a famous vehicle. "Wraith" is a common English word and nobody owns it outright, but this is the roster's clearest same-name-same-job collision. It doesn't require a change; it does mean "Wraith" should never be the ship used as the game's public face (it isn't — the Ember Runner is).

### Carrier — CLEAR (name noted)
Sprite: teal-and-cream manta flying wing with two underslung engine pods and two mini-drones hanging below — a genuinely distinct silhouette that resembles StarCraft's Carrier (a golden spindle with a glowing core) in no way at all. Name: "Carrier" will make RTS players think of StarCraft, but the word is purely descriptive here — the ship *is* a carrier (drone platform, "WINGMATE STRIKE"). Descriptive/generic use; no action.

### Pyre — CLEAR
Sprite: arrowhead of black volcanic rock with a lava core and flame-edged wings. No franchise ship looks like this. Name: Supergiant also published a game literally titled *Pyre* (2017); a common English word used as one ship's name inside another game is negligible risk.

### Jackal (`ship_scavenger_ship.png`) — CLEAR
Sprite: rusty green-brown patchwork hull, bolted-on wing boxes, claw/grapple fixtures top and bottom, mismatched panels. Reads as "scrapyard scrapper," a vibe Firefly's Reaver ships and a hundred kitbashes share, with no copied features. Name: generic animal; Halo's Jackals are an alien species, not a ship. No flags.

### Glasswing — CLEAR
Sprite: faceted ice-crystal hull and wings, white frame, iridescent core. Original; crystalline ships exist across sci-fi but this execution (gem-cut wings, prism core) matches no specific design. Name: no famous ship or game collision found ("glasswing" is a butterfly common name). No flags.

---

## Faction names

| Faction | Verdict | Note |
|---|---|---|
| Planetfall Command | WATCH (low) | "Planetfall" is the title of Infocom's classic 1983 text adventure (an Activision property) and recurs in sci-fi. As a faction name inside a game, low risk. STORY.md already lists it as a rename candidate. |
| Iron Concord | CLEAR | No famous match. (Sony's *Concord*, 2024, is a different, two-word-away name.) |
| The Cartel | CLEAR | Generic. |
| Dawnbound (Covenant in STORY.md) | CLEAR | "The Covenant" alone would flag Halo; "Dawnbound" as the used name does not. Keep "Covenant" out of player-facing text to stay clear. |
| The Listener | CLEAR | Distinctive, no collision found. |
| Wakeborn Fleet | CLEAR | No collision found. |
| Helion Combine | WATCH | **"The Combine" is Half-Life's iconic faction (Valve).** "Combine" is also an ordinary word for a business conglomerate, and "Helion Combine" is a distinct full name — but in a sci-fi game this is the one faction name guaranteed to make players think of a specific Valve property. Cheap fix if Christopher ever wants it: "Helion Consortium" / "Helion Concern" keeps the corporate menace with zero echo. |
| Machine Collective | WATCH (low) | Echoes the Borg "Collective" (Star Trek) in phrasing only; both words are generic sci-fi vocabulary. No action. |

## Special-ability names

| Special | Ship | Verdict | Note |
|---|---|---|---|
| Nova Bomb | Ember Runner | WATCH | **Halo's NOVA Bomb is a specific named UNSC superweapon.** "Nova bomb" is also generic sci-fi vocabulary, but this is a named-weapon-to-named-weapon overlap in the same role. Cheap fixes: "Shard Nova," "Nova Burst," "Sun Nova." |
| Cryo Bomb | Lancer | CLEAR | Generic descriptive. |
| Void Blossom | Wraith | CLEAR | No collision found. |
| Scrap Storm | Jackal | CLEAR | Generic compound. |
| Cathedral Bell | Bastion | CLEAR | Distinctive, no collision found. |
| Wingmate Strike | Carrier | CLEAR | (In-game name is "Wingmate Strike.") No collision found. |
| Solar Flare | Pyre | CLEAR | Natural-phenomenon term. |
| Listener Scream | Glasswing | CLEAR | Tied to the original Listener faction name. |

## Boss and fragment names (from STORY.md)

- **Stoneheart Titan** — WATCH (low). "Lady Stoneheart" is a prominent *A Song of Ice and Fire / Game of Thrones* character. "Stoneheart Titan" is a different full name for a literal stone golem boss — descriptive, and the fragment is just "Stoneheart." Low risk; noted because the overlap word is distinctive.
- **Tempest Fang, Nebula Witch, Frost Admiral, Forge Tyrant, The Dockmaster, Void Reaper, The Gatekeeper** — CLEAR. Generic descriptive compounds; no specific franchise collisions.
- **Fragments** (Stoneheart, Keelstar, Veilfire, Pale Crown, Forgeheart, Gilded Seed, Widow's Eye, First Light) — CLEAR. "First Light" is a widely used phrase across many products; as an in-game item name it is low risk.
- **Vespera** (home planet) — CLEAR. Latin-derived word in scattered use; STORY.md already flags it as a rename candidate for story reasons, not legal ones.
- **Dravos, Ilyara** (faction homeworlds in STORY.md) — CLEAR. No famous matches.

---

## Prioritized fix list

1. **Ember Runner sprite (FIX, before any commercial release or paid marketing):** remove/replace the big red "07" with the Planetfall emblem + small stencil code; change boom-tip and wing-edge color from red to Planetfall orange; add one nose-structure differentiator (tip bridge bar or center-pod cannon/sensor cluster). Apply to both `ship_standard07.png` and `hero.png`. Keep booms, engines, canopy pod, weathering.
2. **Nova Bomb (WATCH → optional 5-minute fix):** rename to "Shard Nova" or "Nova Burst" to step out of Halo's named-weapon shadow. Text-only change (`SHIPS` table + special files map in `main.gd`).
3. **Helion Combine (WATCH → optional):** consider "Helion Consortium" before the name appears in a store page or trailer. Text-only, but it appears in story/ending text, so do it before any public build if it's going to be done.
4. **Documented, no action:** Bastion / Wraith / Carrier names, Stoneheart, Planetfall, Machine Collective — common-word overlaps with famous properties, acceptable at indie scale; revisit only if a trademark filing is ever made on the game title, at which point these names get a professional clearance pass anyway.
5. **Process:** any *future* ship or boss designed from a found reference picture gets the same treatment as item 1 by default — identifiers (numbers, liveries, nose/tail treatments) changed at design time, not after. The twin-boom lesson generalizes: silhouettes are genre, markings are identity.

*End of audit. No game files or art were modified.*
