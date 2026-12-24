# Starfall Corridor — Art Spec: HTML (source of truth) vs Godot port

Scope: art/drawing code only.
- HTML: `~/workspace/games/starfall-corridor/index.html` (1480 lines). Canvas **980×640**.
  Drawing lives in `poly()` L504, `ink()` L509, `drawUpgradeIcon()` L511–570,
  `drawHeroShip()` L572–661, `panelLines/rivets/hatch` L662–672, `drawSkull` L663,
  `drawSail` L673, `drawEnemyShip()` L681–803, `drawBossShip()` L804–929,
  `renderBg()` L932–1004 (cached background + vignette), `draw()` L1005–1396,
  plus particle/effect *spawn* sites in `burst/killEnemy/fire/update` (L279–502).
- Godot: `~/workspace/games/starfall-corridor-godot/scripts/main.gd` (1638 lines).
  **960×640** (20px narrower — every HTML x-coordinate ≥ ~850 needs −20 or re-centering;
  HTML center x=490, Godot center x=480). Drawing: `_draw()` L1080, `draw_background`
  L1140, `draw_corridor` L1172, `draw_asteroid` L1207, `ship_poly` L1225, `draw_hero`
  L1232, `draw_enemy` L1283, `draw_boss` L1335, `draw_ion_beam` L1401,
  `draw_tesla_dome` L1412, `draw_drone` L1429, `draw_pickup` L1436, `draw_hud` L1450,
  `draw_title` L1493, `draw_warning` L1509, `draw_upgrade/loadout/slots` L1520–1602,
  `draw_pause` L1605, `draw_end` L1616. FX spawn: `burst/add_arc/update_fx` L850–901,
  `kill_enemy` L626, `hit_enemy` L580, `update_weapons` L309.

This file does not propose editing `main.gd` here; every "Godot approximation" is a
recipe for a later pass.

---

## 0. Global conventions — read first, they explain most of the gap

### 0.1 There is NO shadowBlur glow in the HTML. Anywhere.
Every `ctx.shadowBlur` assignment in the file is `=0` (verified by grep: ~50 sites,
zero non-zero). `shadowColor` is set constantly but is dead. All glow is faked with:
1. `ctx.globalCompositeOperation='lighter'` (additive) around bullets, player aura,
   ion beam, tesla dome, rings, bolts, boss engine wash + eye glow.
2. Layered strokes: wide translucent under-stroke → mid stroke → thin white core
   (ion beam 4 layers, bolt 4 layers, ring 3 layers, beam 2 layers).
3. Radial gradients fading to transparent (aura, muzzle/impact glow, nebula, vortex core).
4. Bright saturated color + white specular dot/ellipse on top of flat shapes.

**Godot implication:** do not chase a blur. Reproduce the layering. Two options:
- Cheap (current port's approach): alpha layering with `draw_line/draw_arc/draw_circle`.
  Looks close on dark backgrounds, slightly muddier where layers overlap bright art.
- Faithful: put additive FX on a child `Node2D` whose `material` is a
  `CanvasItemMaterial` with `blend_mode = BLEND_MODE_ADD`, and draw bullets/ion/tesla/
  rings/bolts/aura there. `_draw()` on one node cannot switch blend mode per call.
  This is the single highest-leverage structural change for glow parity.

### 0.2 Ink outlines are the house style
HTML ships are flat/gradient fills wrapped in near-black ink:
- `ink()`: stroke `#0a0a18`, width **2.6**, `lineJoin='round'`.
- Hero uses its own `INK='#10131f'`, widths 2.0–2.4. Boss `INK='#0c0616'`, widths 2.6–3.6.
- `poly()` (hit flash): ink stroke 3.4 under a colored stroke 1.8.
- Panel lines: `rgba(10,10,24,.5)` width 1. Rivets: `rgba(10,10,24,.55)` r=0.9
  (hero: `rgba(24,30,48,.55/.6)`, r=0.85). Hatching: `rgba(10,10,24,.4)` width 1,
  diagonal every 4px.
- `lineCap='round'` on hero, boss, ion, beam, icons.

**Godot now:** almost nothing has an ink outline. `draw_colored_polygon` fills only;
the only outlines are HUD/card `draw_rect(..., false, w)` and arcs. This is why the
port reads "flat vector" where HTML reads "inked anime cel". Fix is mechanical:
after every fill, `draw_polyline(pts + [pts[0]], INK, 2.6, true)` (antialiased=true).
Add helpers (§0.5) and apply everywhere.

### 0.3 Gradients → vertex colors / stacked translucent shapes
HTML gradient inventory (all stops quoted per-section below):
- Linear hull gradients (hero white, enemy hull, boss plate, asteroid, turret barrel,
  canopy, exhaust, bullet trail, sky, trench wall, boss HP bar, title text).
- Radial gradients (nebula, gas-giant eclipse shadow, moon, mine body, craters,
  aura, engine wash, ion muzzle/impact, tesla dome, vortex core, bolt impact,
  flash, vignette, hurt flash).

**Godot approximation patterns:**
- Linear gradient on a polygon: `draw_polygon(pts, colors)` with one `Color` per
  vertex interpolated by hand along the gradient axis (Godot interpolates across the
  triangulated polygon — good enough for hulls). For a 4-stop gradient, split the
  shape into 3 horizontal bands or accept 2-stop (hi→lo) + a translucent white
  highlight polygon on the top third and translucent black shade polygon on the
  bottom third. The highlight/shade overlay trick is closer to the cel look anyway.
- Radial gradient: 4–6 concentric `draw_circle` with decreasing alpha
  (e.g. alphas 0.5/0.32/0.18/0.08 at radii 0.35/0.6/0.85/1.0 × R), or one
  `draw_circle` + a smaller brighter core. For clipped gradients (planet bands,
  craters inside hull) precompute chord widths like `draw_background` already does
  for gas-giant bands, or draw the overlay then re-draw the silhouette edge.
- Ellipses: HTML uses `ctx.ellipse` a lot (canopy, exhaust core, bullet, mine eye,
  planet rings, drone icon orbit). Godot has no `draw_ellipse`; build a 24–32 point
  polygon: `for i in 28: pts.append(c + Vector2(cos(a)*rx, sin(a)*ry).rotated(rot))`.
- Rounded rects: HTML `roundRect` r=5 (boss plates), 9 (loadout slots), 12
  (loadout panel), 16 (upgrade cards). Godot: `draw_style_box(StyleBoxFlat, rect)`
  with `corner_radius_*`, `bg_color`, `border_color`, `border_width_*` — exact match.
- Dashed strokes: HTML tesla ring `setLineDash([14,10])`, drone icon `[5,5]`.
  Godot: loop `draw_arc` segments (port already does this for tesla, differently).
- Text gradient (title): draw the string 3× offset by 1px in the 3 stop colors
  (white/gold/orange) or accept flat gold. Italic 900 weight has no Godot fallback
  equivalent — `draw_string` with the fallback font is upright regular; outline via
  `draw_string_outline(font, pos, s, align, width, size, 8, INK)` reproduces the
  HTML `strokeText` ink edge (title, sector card). Use it.

### 0.4 Coordinate systems
- HTML ships: local **+x = nose**, drawn with `translate+rotate(angle)+scale`.
  Hero drawn at scale **0.8** in game, **1.55** on title flyby. Enemies scale
  `(0.92+V*0.07, 1.08−V*0.06)` by variant V∈0..3 (non-uniform squash!). Boss unscaled,
  ~236px wide claw-to-claw, hull radius ≈92 vs collision r=58.
- Godot `ship_poly(pts,pos,angle,s)`: local **−y = nose**, rotated `angle+PI/2`.
  To port an HTML point `(x,y)`: Godot local = `Vector2(y, -x)`… wait, check:
  HTML nose (44,0) must land on Godot nose (0,−44): `(x,y) → (y,−x)`. HTML starboard
  boom y=+13 → Godot x=+13. So mirror-check every asymmetric detail (nav lights:
  HTML red at (−30,−25.6) i.e. port/aft, green (−30,+25.6); Godot red (−39,27),
  green (39,27) in −y-nose space = port/starboard aft — correct side, wrong spot,
  see §7).
- HTML enemy facing: **all** types rotate to `atan2(player−e)` except mine
  (`e.t*1.2` spin). Godot: only dart+mine face player; drifter/weaver/bulwark are
  fixed nose-down (`PI/2`). Big readability/menace difference — see §8.
- HTML corridor: `corridorHalf(y)=330+sin(y*0.006+now*0.00025)*45` — the walls
  breathe over time (period ≈25s). Godot: `330+sin(y*0.006+time*0.25)*45` — same
  formula (0.25 rad/s). ✔ parity. Walls sampled every 16px in HTML (41 pts),
  Godot 17 pts over H (40px steps) — visibly more polygonal on the sine curve.

### 0.5 Shared palette (HTML hex → Godot Color)
| Role | HTML | Godot approx |
|---|---|---|
| Ink | `#0a0a18` / hero `#10131f` / boss `#0c0616` | `Color(0.04,0.04,0.09)` |
| Cyan neon | `#38e8ff`, pale `#7df9ff`, ice `#aef7ff`, deep `#00e5ff` | `(0.22,0.91,1)` / `(0.49,0.98,1)` ✔ port uses pale |
| Magenta neon | `#ff2d95` (rails), `#ff5ce1` (ebullets/drifter) | `(1,0.18,0.58)` / `(1,0.36,0.88)` — port uses the latter for both |
| Gold | `#ffd166`, brass `#c99700`, hazard `#e8b400` | `(1,0.82,0.4)` ✔ |
| Orange | `#ff7847`, `#ffb347` | `(1,0.47,0.28)` ✔ / `(1,0.7,0.28)` |
| Red | `#ff3860`, hull red `#d81f36`, stripe `#d90429` | `(1,0.22,0.38)` / `(0.85,0.12,0.21)` |
| Green | `#39ff9a` | `(0.22,1,0.6)` |
| Purple | `#c792ff`, `#b388ff`, deep `#7c3aed` | `(0.78,0.57,1)` / `(0.49,0.23,0.93)` |
| Hero white ramp | `#ffffff → #e8ecf4 → #aeb8cc → #6d7890` | flat `(0.95,0.95,0.97)` in port |
| Enemy hull ramps (by variant) | see §8 | flat grays in port |

### 0.6 Suggested Godot helpers (used in recipes below)
```gdscript
const INK := Color(0.04, 0.04, 0.09)
func ink_poly(pts: PackedVector2Array, fill: Color, w := 2.6) -> void:
    draw_colored_polygon(pts, fill)
    var loop := pts.duplicate(); loop.append(pts[0])
    draw_polyline(loop, INK, w, true)
func grad_poly(pts: PackedVector2Array, top: Color, bot: Color, ymin: float, ymax: float) -> void:
    var cols := PackedColorArray()
    for p in pts: cols.append(top.lerp(bot, clampf((p.y - ymin) / (ymax - ymin), 0.0, 1.0)))
    draw_polygon(pts, cols)
    var loop := pts.duplicate(); loop.append(pts[0]); draw_polyline(loop, INK, 2.6, true)
func glow_line(a: Vector2, b: Vector2, col: Color, w: float) -> void:  # 3-layer fake glow
    draw_line(a, b, Color(col, 0.18), w * 2.6, true)
    draw_line(a, b, Color(col, 0.45), w * 1.6, true)
    draw_line(a, b, col, w, true)
    draw_line(a, b, Color(1,1,1,0.95), w * 0.42, true)
func glow_circle(c: Vector2, r: float, col: Color, a := 0.5) -> void: # radial-gradient fake
    draw_circle(c, r, Color(col, a * 0.16)); draw_circle(c, r * 0.62, Color(col, a * 0.38))
    draw_circle(c, r * 0.34, Color(col, a * 0.75)); draw_circle(c, r * 0.15, Color(1,1,1,a))
func ellipse_pts(c: Vector2, rx: float, ry: float, rot := 0.0, n := 28) -> PackedVector2Array:
    var pts := PackedVector2Array()
    for i in n:
        var a := TAU * float(i) / float(n)
        pts.append(c + Vector2(cos(a) * rx, sin(a) * ry).rotated(rot))
    return pts
func rivets(a: Vector2, b: Vector2, n: int, col := Color(0.04,0.04,0.09,0.55)) -> void:
    for i in n:
        draw_circle(a.lerp(b, 0.0 if n == 1 else float(i) / float(n - 1)), 0.9, col)
func panel(a: Vector2, b: Vector2, col := Color(0.04,0.04,0.09,0.5)) -> void:
    draw_line(a, b, col, 1.0, true)
func hatch(origin: Vector2, w: float, h: float, dir := 1.0) -> void:
    var i := 0.0
    while i < w:
        draw_line(origin + Vector2(i, 0), origin + Vector2(i + dir * h, h), Color(0.04,0.04,0.09,0.4), 1.0)
        i += 4.0
```
Note: HTML rivets/panels are drawn in ship-local space; in Godot transform each
point through `ship_poly`-style rotation first (extend `ship_poly` to single points:
`pos + (p*s).rotated(angle+PI/2)`).

### 0.7 Dead / invisible art in the HTML (do not port blindly)
- `drawSkull()` and `drawSail()` are never called; `drawSail` calls undefined
  `sailDetail()` — would crash if called. (Pirate-era leftovers; correctly absent
  in Godot. Skull: `#f4ead5` cranium r6 + jaw rect, ink eyes. Sail: quadratic
  tattered triangle. Ignore.)
- `effects` type `'debris'` (5 per kill, 10 bulwark) is spawned but `draw()` has
  **no debris case** and `update()` never moves them — invisible in HTML. Godot
  also has none. Parity by accident; adding visible debris would be an improvement,
  not a port (recipe in §12).
- `hurtFlash` is decayed and drawn (radial red vignette, §17) but **never set**
  anywhere in HTML — the hurt flash never actually fires. Godot sets
  `hurt_flash=1.0` on hit and draws a flat rect — Godot is *more* correct here,
  just uglier. Keep the trigger, upgrade the shape.
- Sectors 2–8 scenery variants exist in HTML `draw()` (wreck hulls, nebula blobs,
  ice shards, flare arcs, market crates, dead-star rings, gate rings) but demo is
  sector 1 only; Godot is one-zone by design. Spec'd briefly in §6 for completeness.


---

## 1. Background / sky (`renderBg` L932–1004, cached once; `draw` L1008–1075 per-frame layers)

### HTML exact
Cached to an offscreen canvas **1020×680** (W+40×H+40), blitted at (−20,−20) so
screen shake (±~10px) never reveals an edge. Layers back→front:
1. **Sky gradient** (vertical, full canvas): stops `0:#070312, 0.34:#160a33,
   0.62:#33104a, 0.84:#5c153f, 1:#7a1f2b` — ash-violet → smog magenta → furnace red.
2. **Toxic nebula haze**: 5 radial gradients, center alpha → 0 at rim:
   `(140,110,r230,rgba(255,45,149,.14))`, `(800,190,r260,rgba(0,229,255,.10))`,
   `(470,540,r300,rgba(255,110,40,.11))`, `(110,520,r190,rgba(124,58,237,.16))`,
   `(860,520,r200,rgba(255,45,149,.09))`.
3. Gas giant (§2), moon (§3), station ring + wreckage + fleet (§4).
4. **Haze bands**: 5 horizontal bands at y=70+i·118, height 44, vertical gradient
   `rgba(20,8,44,0) → rgba(30,12,58,0.16+i*0.03) → rgba(20,8,44,0)`.
Per-frame (not cached):
5. **Zone tint**: full-screen `rgba(120,80,40,.16)` (sector 1; per-zone tints in
   `ZONES`, accents `#ffb066/#5ce1c8/#ff5ce1/#7df9ff/#ffb347/#39ff9a/#c792ff/#ff3860`).
6. **Scenery** (§6), then **anime speed lines**: 26 vertical streaks,
   `rgba(255,255,255,.20)`, width 2, length 34+(i%4)·14, x=(i·173+now·0.55 mod 173) mod W,
   y=(i·97+now·0.9) mod (H+120)−60 — i.e. falling ~900px/s, deterministic pseudo-random.
7. **Stars**: 130, `s=0.4..2.4`, fall speed `v=40..180`px/s, drawn as vertical
   streak rects `s × s·(2+dep·5)` where dep=s/2.6, alpha `0.25+dep·0.75`,
   color `rgba(190,235,255,.8)`; if dep>0.75 an extra horizontal glint rect
   `(x−2, y+2s, s+4, 1)` at half alpha (4-point sparkle).
8. **Foreground embers/dust**: 36 dots r=1+(i%3)·0.7, drift right 30·(1+i%3)px/s and
   down 110·(1+(i%4)·0.4)px/s, colors `rgba(255,180,110,.35)` (4/5) and
   `rgba(0,229,255,.4)` (every 5th) — parallax foreground layer.

### Godot now / missing
`draw_background`: 24 horizontal bands lerping 3 colors
`(0.09,0.04,0.16)→(0.32,0.08,0.28)→(0.45,0.13,0.10)` ≈ `#170a29→#521447→#732119`.
Close in spirit but: (a) only 3 stops vs 5, mid is brighter/more magenta, bottom
less red; (b) 24 bands = visible stepping (HTML is a true gradient, and cached).
Stars: 130 ✔ same count/sizes/speeds, but drawn as **circles** alpha 0.55 flat —
no streak elongation, no depth alpha, no sparkle glint. Missing entirely: nebula
haze (5 blobs), haze bands, zone tint, speed lines, embers. Background is redrawn
every frame (fine perf-wise at this scale, but banding is the issue, not cost).

### Godot approximation
```gdscript
# sky: 48 bands, 5-stop lerp (or render once to a SubViewport/ImageTexture and blit)
const SKY := [Color("#070312"), Color("#160a33"), Color("#33104a"), Color("#5c153f"), Color("#7a1f2b")]
const SKY_T := [0.0, 0.34, 0.62, 0.84, 1.0]
for i in 48:
    var t := float(i) / 47.0
    var c := SKY[4]
    for k in 4:
        if t <= SKY_T[k + 1]: c = SKY[k].lerp(SKY[k + 1], (t - SKY_T[k]) / (SKY_T[k + 1] - SKY_T[k])); break
    draw_rect(Rect2(-20, t * H, W + 40, H / 48.0 + 1.0), c)
# nebula: glow_circle with low alpha at the 5 HTML centers (x-20 for 960 width on right-side blobs)
glow_circle(Vector2(140,110), 230, Color(1,0.18,0.58), 0.55)   # tune: HTML peak alpha .14
glow_circle(Vector2(780,190), 260, Color(0,0.9,1), 0.4)
glow_circle(Vector2(460,540), 300, Color(1,0.43,0.16), 0.45)
glow_circle(Vector2(110,520), 190, Color(0.49,0.23,0.93), 0.65)
glow_circle(Vector2(840,520), 200, Color(1,0.18,0.58), 0.36)
# haze bands
for i in 5:
    var hy := 70.0 + i * 118.0
    for b in 6:  # 6 sub-bands approximating the vertical falloff
        var f := sin(PI * (float(b) + 0.5) / 6.0)
        draw_rect(Rect2(0, hy + b * 44.0 / 6.0, W, 44.0 / 6.0 + 1),
            Color(30/255.0, 12/255.0, 58/255.0, (0.16 + i * 0.03) * f))
# zone tint
draw_rect(Rect2(0,0,W,H), Color(120/255.0, 80/255.0, 40/255.0, 0.16))
# stars as streaks
for s in stars:
    var dep: float = s.s / 2.6
    var col := Color(190/255.0, 235/255.0, 1, 0.8 * (0.25 + dep * 0.75))
    draw_rect(Rect2(s.x, s.y, s.s, s.s * (2.0 + dep * 5.0)), col)
    if dep > 0.75:
        draw_rect(Rect2(s.x - 2, s.y + s.s * 2, s.s + 4, 1), Color(col, col.a * 0.5))
# speed lines + embers: port the two deterministic loops verbatim with time*1000 as performance.now()
for i in 26:
    var sx := fmod(i * 173.0 + fmod(time * 550.0, 173.0), W)
    var sy := fmod(i * 97.0 + time * 900.0, H + 120.0) - 60.0
    draw_line(Vector2(sx, sy), Vector2(sx, sy + 34 + (i % 4) * 14), Color(1,1,1,0.20), 2.0)
for i in 36:
    var ex := fmod(i * 271.0 + time * 30.0 * (1 + i % 3), W)
    var ey := fmod(i * 173.0 + time * 110.0 * (1.0 + (i % 4) * 0.4), H + 30.0) - 15.0
    draw_circle(Vector2(ex, ey), 1.0 + (i % 3) * 0.7,
        Color(0,0.9,1,0.4) if i % 5 == 0 else Color(1,0.71,0.43,0.35))
```
Best: render sky+nebula+planet+moon+wreckage+haze once into an `ImageTexture`
(via `SubViewport` or by drawing into a `CanvasItem` in a one-shot viewport) and
`draw_texture` it at (−20,−20) each frame — exact HTML caching strategy, removes
banding concerns if bands are fine enough, and shake-proof.

## 2. Gas giant (`renderBg` L943–955)

### HTML exact
Center **(806,98)**, radius **50** (small, distant). Diagonal linear gradient
(−52,−52)→(52,52): `0:#f5d7a1, 0.4:#e08a5a, 0.72:#8e3b63, 1:#2b1145`.
Clipped inside the disc: 7 horizontal bands, y=−44+i·13, height 5+(i%3)·2,
fill `rgba(40+i*14,10,50, 0.10+(i%3)*0.05)`; storm eye ellipse center (−14,12),
radii 20×8, rot −0.3, `rgba(255,240,210,.20)`. Eclipse shadow: radial gradient
centered (26,14) r 8→72: `rgba(4,0,18,.88) → .72:rgba(4,0,18,.55) → rgba(4,0,18,0)`,
painted over the disc (lower-right goes near-black). Rings (drawn **after** disc,
full ellipses over the planet — no front/back split): three ellipses center (0,5),
rot −0.30 rad: radii 84×19 stroke `rgba(255,209,140,.75)` w4; 98×23
`rgba(0,229,255,.35)` w1.6; 72×15 `rgba(255,255,255,.28)` w1.

### Godot now / missing
Center (790,105), radius **62** (24% bigger), flat `Color(0.55,0.32,0.30)` disc,
5 straight chord bands `Color(0.75,0.45,0.35,0.55)` w7, storm eye solid circle
r13 at (+20,+12) `Color(0.85,0.35,0.25,0.8)` (HTML: pale translucent ellipse at
(−14,+12) — opposite side, opposite treatment), eclipse = flat circle r58 at
(−26,−18) alpha 0.55 (HTML: gradient shadow lower-**right**; Godot shadow is
upper-left, so the lit limb flips). Rings: 3 **arcs** (only lower half,
`PI*0.08..PI*0.92`) radii 86/99/112, circular not elliptical, no tilt, peach
alpha 0.4/0.3/0.2 w3 — reads as a rainbow behind the planet, not a tilted ring
system. No gradient, no band alpha variation.

### Godot approximation
```gdscript
var gp := Vector2(786, 98)  # HTML 806 minus 20 for 960 width
# disc: diagonal gradient via vertex colors on a 40-gon
var pts := ellipse_pts(gp, 50, 50, 0, 40)
var cols := PackedColorArray()
for p in pts:
    var t := clampf(((p - gp) + Vector2(52,52)).length() / 147.0, 0.0, 1.0)  # approx along diagonal
    cols.append(Color("#f5d7a1").lerp(Color("#2b1145"), t))  # or 4-stop lerp chain
draw_polygon(pts, cols)
# bands: chord-clipped rects (existing technique), HTML alphas
for i in 7:
    var y := gp.y - 44.0 + i * 13.0
    var half := sqrt(maxf(0.0, 2500.0 - (y - gp.y) * (y - gp.y)))
    draw_rect(Rect2(gp.x - half, y, half * 2, 5 + (i % 3) * 2),
        Color((40 + i * 14) / 255.0, 10/255.0, 50/255.0, 0.10 + (i % 3) * 0.05))
# storm eye + eclipse (layered translucent circles offset lower-right, clipped by re-stroking rim)
draw_colored_polygon(ellipse_pts(gp + Vector2(-14, 12), 20, 8, -0.3), Color(1, 0.94, 0.82, 0.20))
for k in 4:
    draw_circle(gp + Vector2(26, 14), 72.0 - k * 16.0, Color(4/255.0, 0, 18/255.0, 0.22))
draw_arc(gp, 50, 0, TAU, 48, Color(0,0,0,0.25), 1.5, true)  # re-define limb over shadow spill
# rings: tilted ellipses as polylines, back half first then disc... HTML draws full over disc; match HTML
for ring in [[84.0,19.0,Color(1,0.82,0.55,0.75),4.0],[98.0,23.0,Color(0,0.9,1,0.35),1.6],[72.0,15.0,Color(1,1,1,0.28),1.0]]:
    var rp := ellipse_pts(gp + Vector2(0,5), ring[0], ring[1], -0.30, 64)
    rp.append(rp[0]); draw_polyline(rp, ring[2], ring[3], true)
```
(Eclipse spill outside the disc: mask by drawing shadow circles before the disc
edge re-stroke and accepting soft spill — HTML clips it; spill at alpha ≤0.22 over
dark sky is nearly invisible. Or render bg to texture with clipping via polygon
intersection — overkill.)

## 3. Moon (`renderBg` L957–964)

### HTML exact
Center **(96,150)**, r **30**. Radial gradient offset (−12,−14) r4→34:
`0:#cfd6e4, 0.6:#7d8698, 1:#2c3040`. Craters `[(-9,-6,6),(8,9,4.5),(13,-13,3.4),
(-16,12,3)]`: fill `rgba(20,22,34,.5)`, rim arc `rgba(230,238,255,.35)` w1 from
0.9π to 1.7π (upper-left lit rim). Terminator: circle center (17,5) r28
`rgba(6,2,20,.55)` over right side (crescent shadow, hard edge).

### Godot now / missing
Center (120,88) — **62px higher**, r34 flat `Color(0.62,0.6,0.66)`, 4 craters r6
flat darker, no rims, no terminator, no gradient. It sits in the HUD/title zone
instead of mid-left.

### Godot approximation
Move to (96,150) r30; layered circles for radial gradient (offset highlight):
`draw_circle(mp,30,#2c3040)`, `draw_circle(mp+(-6,-7),24,Color("#7d8698",0.85))`,
`draw_circle(mp+(-11,-13),15,Color("#cfd6e4",0.8))`; craters with
`draw_arc(mp+cr, r, PI*0.9, PI*1.7, 16, Color(0.9,0.93,1,0.35), 1.0, true)`;
terminator `draw_circle(mp+Vector2(17,5), 28, Color(6/255.0,2/255.0,20/255.0,0.55))`
then re-stroke limb arc on the lit side.

## 4. Station ring / wreckage / dead fleet (`renderBg` L966–993)

### HTML exact
- **Broken station ring**: center (150,470), rot −0.5, radius 86, stroke width **13**,
  `rgba(140,160,190,.5)`, arc 0.4→4.4 rad. 9 dark segment gaps: `rgba(20,26,44,.9)`
  w13 arcs a=0.55+i·0.44, span 0.07. Outer cyan rim: r93, `rgba(0,229,255,.35)` w2,
  same arc. 14 window lights on the ring (skip i%3==0): 4×3 rects,
  `rgba(255,190,90,.75)` or every 4th `rgba(255,45,149,.8)`. Red beacon r3
  `rgba(255,56,96,.95)` at arc end (a=4.4).
- **Docking arm + dead capital ship**: center (838,430) rot 0.22. Hull polygon
  (−90,−13)(40,−19)(96,−6)(96,8)(30,17)(−90,11), fill `rgba(12,16,34,.92)`,
  stroke `rgba(120,150,200,.4)` w1.6. Superstructure rects (−30,−34,44,17) and
  (48,−30,10,24). 11 windows (skip i%3==1) 5×3.4 at x=−76+i·15,y=−3,
  `rgba(255,190,90,.7)` / every 4th `rgba(120,230,255,.7)`. Two broken spars from
  stern: lines to (−118,−22) and (−116,20), `rgba(255,120,60,.5)`.
- **Distant fleet**: 3 silhouettes `(300,86,0.5,0.1),(660,64,0.38,-0.06),
  (520,120,0.28,0.16)` (x,y,scale,rot): hull (−70,−8)(50,−12)(84,0)(50,12)(−70,8)
  fill `rgba(8,6,24,.85)`, tower rect (−16,−26,34,15), 6 windows 6×3
  `rgba(255,190,90,.65)` at x=−52+i·18.

### Godot now / missing
Only the ring, and simplified: two arcs r74 w13 `Color(0.08,0.05,0.12,0.85)` at
(150,470) — dark silhouette instead of pale metal, no rotation, no segment gaps,
no cyan rim, no windows, no beacon. **Capital ship and fleet silhouettes absent.**
The right side of the Godot sky is empty where HTML has the wreck.

### Godot approximation
Direct port with `draw_arc(center, 86, 0.4-0.5, 4.4-0.5, 48, Color(140/255.0,160/255.0,190/255.0,0.5), 13, true)`
(HTML rotation −0.5 baked into angles), gap arcs, rim arc r93, window rects at
`center+Vector2.from_angle(a-0.5)*86`, beacon circle. Capital ship + fleet:
`ship_poly`-style transform (rotate points by 0.22 / fleet rots, scale), fill +
`draw_polyline` outline, window rects as small polygons (or axis-aligned rects —
at 5×3.4px the rotation is invisible). Shift capital ship x 838→818.

## 5. Corridor rails + trench walls (`draw` L1062–1075; `corridorHalf` L256)

### HTML exact
- **Trench walls**: polygon from rail curve (sampled every 16px) out to screen edge,
  horizontal linear gradient from edge to center: `0:rgba(4,2,14,.88),
  0.75:rgba(10,5,28,.55), 1:rgba(16,8,38,.18)` — walls darken outward, translucent
  so sky/wreckage ghosts through near the rail.
- **Ribs**: every 54px, scrolling down at 220px/s (`t=now*0.22`, offset t%54):
  diagonal struts from rail inward-down: `(W/2∓half, yy) → (W/2∓half±26, yy+20)`,
  stroke `rgba(60,120,255,.55)` w2. (Inward = into the corridor, like gantries.)
- **Rails**: single stroke each side along the sine curve, `rgba(255,45,149,.9)`
  w3. No under-glow pass (shadowBlur=0) — the neon read comes from saturation +
  dark wall behind. `lineWidth` reset to 2 after.

### Godot now / missing
Walls: flat `Color(0.07,0.04,0.11,0.78)` both sides (no gradient — uniformly
darker near rail, lighter at edge than HTML). Ribs: 9 struts scrolling 130px/s
(HTML 220), from **outside** the rail inward to the rail
(`half+66 → half, +22y`), `Color(0.2,0.12,0.26,0.8)` w7 — thick dark-purple
slashes outside vs HTML thin blue gantries inside. Rails: two passes
(alpha 0.35 w7 + solid w2.5) in `#ff5ce1` pink vs HTML single w3 `#ff2d95`
deeper magenta — Godot rail actually glows more, hue is paler. Sampling 17 pts
vs 41 — sine curve facets.

### Godot approximation
Sample 41 points (step 16). Walls: `draw_polygon` with vertex colors —
edge vertices `Color(4/255.0,2/255.0,14/255.0,0.88)`, rail vertices
`Color(16/255.0,8/255.0,38/255.0,0.18)` (vertex-color interpolation ≈ the
horizontal gradient; add a mid vertex column at 0.75 if banding shows).
Ribs: `for yy in range(-40, H+40, 54): var y = yy + fmod(time*220.0, 54.0)` +
blue w2 inward struts as HTML. Rails: keep Godot's 2-pass glow (it compensates
for no additive) but shift hue: under `Color(1,0.18,0.58,0.35)` w7, core
`Color(1,0.18,0.58,0.9)` w3, antialiased.

## 6. Asteroids / sector scenery (`draw` L1011–1047)

### HTML exact (sector 1)
14 rocks, deterministic: side alternates, x = W/2+side·(corridorHalf(320)+46+(i·67)%120)
— note x uses half at fixed y=320, so rocks can drift slightly relative to the
breathing rail; y=(i·131+tt·(0.6+(i%3)·0.35)) mod (H+140)−70 with tt=now·0.05
→ fall speed 30/47.5/65 px/s by i%3. Rotation i·1.7+tt·0.002 (0.1 rad/s).
Shape: 9-gon, vertex radius r=17+((i·17+k·11)%15) (17–31), y squashed ×0.86.
Fill diagonal gradient (−24,−24)→(24,24): `0:#8a7a68, 0.45:#4c4238, 1:#17121e`.
Clipped inside: 5 facet triangles (deterministic offsets) alternating
`rgba(255,220,180,.13)` / `rgba(0,0,0,.34)`; 3 craters `[(-6,-4,5.5),(8,6,3.8),
(3,-11,2.8)]` radial gradient `rgba(0,0,0,.65)→.8:rgba(0,0,0,.30)→
rgba(255,220,180,.22)`; mineral veins: cyan polyline (−14,8)(−5,2)(2,7)(11,−2)
`rgba(0,229,255,.55)` w1.1, magenta polyline (−9,−12)(−2,−6)(6,−9)
`rgba(255,45,149,.45)`. Outline: ink `#05030e` w3 full polygon, then **furnace
rim light**: vertices 4–7 (lower arc) re-stroked `rgba(255,150,80,.85)` w1.6.
Sectors 2–8 (not in demo): wreck rect hull `#3d4a52`+teal light; nebula radial
blob `rgba(255,92,225,.30)` r60; ice triangle `rgba(160,225,255,.75)`; flare
radial `rgba(255,180,70,.5)` r44 + arc; market crate `#233028` + green ¥ +
gold lamps; dead-star disc `#171126` purple ring + ellipse; gate double ring
`rgba(255,56,96,.5)`.

### Godot now / missing
`draw_asteroid`: 8-gon r·(0.72..1.0) deterministic, flat `Color(0.23,0.18,0.2)`,
lit facet = first 4 vertices + center `Color(0.4,0.3,0.28)`, 1 crater circle,
1 straight vein line (cyan or magenta alternating, alpha 0.75, w2), rim
`draw_arc(c, r, -0.7, 0.7, ...)` orange w2.5 on the **right** side (HTML rim is
the bottom vertices; also Godot arc radius r floats outside the squashed polygon).
Placement: x from live `corridor_half(y)+52+(i*67)%110`, fall 24/38/52 px/s,
**no rotation** (seed angle baked), radius 15–40. Missing: gradient, facet
triangles (has 1 big facet), 2 of 3 craters + crater shading, second vein +
vein kink, ink outline, y-squash, rotation.

### Godot approximation
Port the 9-gon + squash; `grad_poly` diagonal approx via vertex colors by
`(p.x+p.y)`; facet triangles as translucent polygons (skip clipping — keep
offsets inside r·0.7); craters = dark circle + pale rim arc; veins = 2
`draw_polyline` with HTML points scaled by r/24; ink outline w3 via `ink_poly`;
rim = `draw_polyline` over vertices 4..7 orange w1.6. Add slow rotation
`rot = i*1.7 + time*0.1` and HTML fall speeds. Keep Godot's live-half x
(arguably better than HTML's fixed-320 quirk).


## 7. Hero ship (`drawHeroShip` L572–661; aura/engine wash in `draw` L1099–1106)

Local space: +x nose, drawn scale 0.8 in game (so multiply all coords ×0.8 on
screen; collision r=14, visual length nose 44→tail −34, span ±26.6 incl. fins).
Reference: white twin-boom ship, red tips, "07".

### HTML exact
- **White ramp** `white(h)`: vertical gradient −h→h: `0:#ffffff, 0.42:#e8ecf4,
  0.78:#aeb8cc, 1:#6d7890`. Used h=7 booms, h=10 fuselage, h=5 dorsal, h=6 fins/fairings.
- **Exhaust plumes** (drawn first, behind booms): per boom (y=±13), triangle
  (−33,±13∓3.4) → (−34−pl,±13) → (−33,±13±3.4), pl=30+rand·14 **re-rolled every
  frame** (flicker), gradient along −x: `rgba(190,225,255,.95) →
  0.4:rgba(90,160,255,.55) → rgba(60,90,255,0)`.
- **Twin booms** (×2, by=±13): 8-gon (44,by−side·1.5)(30,by−side·4.6)(−16,by−side·5.6)
  (−33,by−side·3.4)(−33,by+side·3.4)(−14,by+side·5.2)(30,by+side·4.2)(44,by+side·1.5),
  white(7), ink `#10131f` w2.2. **Red nose tip** `#d81f36`: (44,∓1.5)(35,∓3.9)
  (35,±3.7)(44,±1.5) rel. boom center, ink stroke, plus white specular rect
  (36.5, by−side·3.4, 2×6.4) alpha .75. **Black cheatline** `#141824` w2.4 from
  (34,by) to (−24,by). Panel lines (5/boom): verticals x=18,−2,−22 spanning boom
  width; diagonals (28,∓4.4)→(8,∓1.2), (8,±4.8)→(26,±1.4). Rivets: 2 rows ×9,
  x 30→−26 at by∓3.4/3.8 and by±3.2/3.6, r0.85 `rgba(24,30,48,.6)`.
  **Intake vent**: rect (−14,by−3,10,6) `#1a2030` ink stroke, 4 slats
  `rgba(160,190,230,.7)` w1 at x=−12+i·2.6. **Engine block**: rect (−33,by−4.4,7,8.8)
  `#39415a`; nozzle ellipse (−33,by) 2.2×3.6 `#0c0f1a`; glow core ellipse
  (−33.6,by) 1.2×2.2 `rgba(140,200,255,.9)`. **Tail fin**: quad (−24,by+side·4)
  (−34,by+side·13)(−27,by+side·13.6)(−17,by+side·5) white(6) ink w2, red flash
  quad on outer corner `#d81f36`.
- **Center fuselage**: 9-gon (30,0)(16,−6.4)(−2,−8.6)(−20,−7)(−28,−3.4)(−28,3.4)
  (−20,7)(−2,8.6)(16,6.4), white(10), ink w2.4. **Dorsal hump**: (8,−4.6)(−8,−5.6)
  (−18,−3)(−18,3)(−8,5.6)(8,4.6)(14,0) white(5). Panels x=6,−6,−16; rivets
  2 rows ×8 x 12→−24 at y∓5.8/6.4. **Canopy**: hexagon (26,0)(17,−3.8)(8,−3.4)
  (6,0)(8,3.4)(17,3.8), gradient (20,−4)→(4,4): `0:#9fd8ff, 0.35:#1c3d5e, 1:#060b18`,
  ink w2; specular streak (22,−1.6)→(13,−2.4) `rgba(230,248,255,.9)` w1.6; frame
  line x=15 `rgba(16,19,31,.8)` w1.2. **Nose probe**: line (30,0)→(40,0)
  `#39415a` w1.8 + red dot r1.5 at (40,0). **Red flashes** (×2): quad (−4,±8.4)
  (6,±7.6)(2,±4.8)(−8,±5.6) `#d81f36` ink; **"07"** 900 5.5px `#141824` at
  (−13,±6.4+1.8) both sides; rescue stripe rect (−24,±5.2−0.8,6,1.6)
  `rgba(216,31,54,.9)`. **Wing-root fairings** (×2): (10,±6)(−6,±12.4)(−20,±12)
  (−16,±6.4) white(6) ink w2, 1 panel diagonal, 6 rivets.
- **Nav lights**: r2 at (−30,−25.6) red `#ff3860`/dim `#5c1224`, (−30,+25.6)
  green `#39ff9a`/dim `#123a24`, alternating every **420ms**
  (`floor(now/420)%2`, opposite phase per side).
- **Player aura** (additive, in `draw`): radial gradient r4→150 centered on ship,
  drawn r110: `rgba(255,90,120,.20) → 0.5:rgba(255,45,149,.07) → 0`. **Engine
  wash**: radial at ship − facing·34, r2→64: `rgba(140,200,255,.5) → 0`.
- **Afterimages** (dash): full hero redrawn at alpha `life*1.6` (life 0.32→0),
  scale 0.8. Plus separate `'ghost'` effect (§12) and invuln blink: ship skipped
  on alternate 70ms ticks while invulnerable.

### Godot now / missing
`draw_hero` (s=0.8 ✔): flat white `(0.95,0.95,0.97)`, red `(0.9,0.16,0.22)`,
dark `(0.1,0.1,0.14)`, **no ink outlines, no gradients**. Geometry is a different
ship: swept wings (−6,2)(−40,24)(−38,30)(−8,18) with red tip triangles (HTML has
no big wings — booms + small fairings + tail fins), booms as pentagons at x=±17
(HTML ±13, and HTML booms are long horizontal nacelles nose x44→tail −33; Godot
booms y−38→+30 in −y-nose space ≈ same length ✔ but width 12 vs ~11 ✔), red tip
pentagon, 2 panel lines/boom (HTML 5 + cheatline + 18 rivets + vent + engine
block), fuselage pentagon (−8,−30)(0,−44)(8,−30)(9,24)(−9,24) (HTML nose x30 +
probe to 40; Godot nose −44 + probe to −54 — Godot ship is ~20% longer),
canopy pentagon flat `(0.08,0.16,0.28)` + specular line ✔, red band rect across
fuselage (HTML: side flashes + stripes), "07" drawn unrotated at fixed offset
only when near-upright, 13px (HTML 5.5px×0.8≈4.4px on hull, both sides, rotated
with ship), nav lights r2.6 at wing tips (±39,27), both **on together** 500ms
blink, no dim state (HTML alternating 420ms with dim colors). Exhaust: two
`draw_line` strokes (blue w5.6 alpha .75 + white w2.4) length 22+sin(time·30)·5
— smooth sine vs HTML random flicker triangle gradient; positioned at boom tails
x=±17 (matches Godot booms). Missing: aura, engine wash, cheatlines, rivets,
vents, engine blocks/nozzles, dorsal hump, fairings, tail fins, rescue stripes,
canopy gradient/frame, probe tip dot. Afterimages: hero redrawn tinted cyan
`Color(0.49,0.98,1,life*1.4)` — note tint multiplies white→cyan and red→dark
teal; HTML afterimage is true-color translucent. Invuln blink 18Hz ✔ similar.

### Godot approximation
Rebuild `draw_hero` from HTML points via `(x,y)→(y,−x)` mapping, `grad_poly`
white ramp (top `#ffffff`, bottom `#6d7890`, plus translucent `#aeb8cc` shade
polygon on lower third if banding), `ink_poly` w2.2·0.8≈1.8 on screen (HTML ink
is inside the 0.8 scale: 2.2·0.8=1.76px effective — keep w=1.8). Exhaust:
triangle polygon with vertex alphas (0.95 at base → 0 at tip) + white core
triangle; length `30+randf()*14` per frame. Rivets/panels/vents: port counts
above through point transform. Nav: `var ph = int(time*1000/420)%2`, red bright
when ph==0 else dim, green opposite. Aura/wash: `glow_circle(pos,110,
Color(1,0.18,0.58),0.35)` + `glow_circle(pos-dir*34,64,Color(0.55,0.78,1),0.5)`
drawn before hero (additive layer if available). "07": `draw_string` size 6
rotated via `draw_set_transform(pos, angle+PI/2, Vector2.ONE)` around the text
call, both sides — or keep upright-only but shrink to 11px and move onto fuselage.

## 8. Enemies (`drawEnemyShip` L681–803; spawn stats L259–270)

Shared HTML: facing = toward player (mine spins `t*1.2` rad/s). Variant V=0..3
rolls **hull palette + squash + fittings**:
- Palettes (hi/mid/lo): V0 slate `#8a93b8/#4a5178/#232842`, V1 brass
  `#b08850/#6e5226/#38280f`, V2 moss `#7a9e7e/#46624a/#1f3324`, V3 mauve
  `#a86a7a/#6e3a4a/#33161f`. Hull gradient vertical hi→0.55 mid→lo over ±h.
- Squash scale `(0.92+V*0.07, 1.08−V*0.06)`.
- Exhaust helper: triangle len+rand·10, outer `rgba(140,190,255,.7)` half-height
  3.6, inner white .92 alpha at 0.62× length half-height 1.8.
- Antenna helper: line `#c8ccd8` w1.8 + beacon r2.1 blinking 380ms offset by V:
  `#ff3860` / `#57124d`.
- Variant fittings (all types): V1 ram spike triangle `(r+15,0)(r+2,±4)` `#c8ccd8`
  ink w2; V2 twin gold stripes `#ffd166` w3 at y=∓r·0.55, x −r→0.8r; V3 black
  banner rect (−0.7r,−0.8r,0.9r,5) `#14141f` + 3 red lights 3.4×2.6.
- Detail pass 1 (per type, below): panelLines/rivets/hatch.
- Detail pass 2 (all non-mine, relative to r): 4 panel lines
  (longitudinal y=∓0.34r→∓0.4r, x 0.7r→−0.8r; verticals x=0.25r, −0.35r spanning
  ±0.52r/±0.55r) `rgba(10,12,24,.5)` w1; rivets 7×2 rows x=0.65r−i·0.21r at
  y=∓0.3r r0.9; intake vent rect (−0.62r,−0.2r,0.34r,0.4r) `#141824` + 3 slats
  `rgba(170,200,240,.65)`; hull number `11+V*17` (11/28/45/62) 900 max(6,0.34r)px
  `rgba(240,244,255,.85)` at (−0.05r,−0.42r); warning stripe `#e8b400` rect
  (0.42r,0.4r,0.3r,2.4) + 3 black ticks; canopy specular line (0.55r,−0.12r)→
  (0.3r,−0.2r) `rgba(235,250,255,.85)` w1.4.
- Hit flash: `e.flash=0.09`s → `poly(x,y,r+3,12,t*4,'#ffffff')`: 12-gon outline
  ink w3.4 + white w1.8, rotating 4 rad/s. (Not a white fill — a spinning ring.)

### 8.1 Drifter — cobbled smuggler skiff (r16, color `#ff5ce1`)
HTML: exhaust (−19,0,len20). Hull 8-gon (25,0)(13,−6)(−4,−8.6)(−18,−6)(−21,0)
(−18,6.6)(−2,8.6)(13,6), hullGrad(9), ink 2.6. Cargo pod rect (−16,−11,15,5.4)
hullLo ink. Salvaged cannon rect (4,3.4,13,4.6) brass `#c99700` ink. Canopy
ellipse (13,−1) 5.6×3 `#38e8ff` ink w1.8 + specular ellipse (15,−2.2) 2×1
rot −0.4 white .85. Antenna (−12,−8)→(−19,−19). Red stripe rect (−8,−8.4,7,3)
`#d90429`. Detail: panels x=−12, x=4, y=1 long; rivets 6 along y=6.2; hatch
(−8,8.2) w16 h4.
Godot: gray heptagon `(0.32,0.3,0.36)` + magenta nose triangle + dark canopy
circle r4.5. No exhaust, pod, cannon, stripe, antenna, gradient, ink, variant
anything, detail passes; facing fixed down. 2 rivet dots shared by all types.
Approx: port polygon/palette/detail via helpers; exhaust triangle; ellipse canopy
via `ellipse_pts`.

### 8.2 Dart — bounty-hunter interceptor (r11, `#ffd166`)
HTML: exhaust (−16,0,len24). Hull 10-gon (28,0)(8,−4)(−4,−6)(−18,−19)(−13,−3)
(−19,0)(−13,3)(−18,19)(−4,6)(8,4) hullGrad(11) ink — long nose, swept tail fins
to ±19. Black nose cone (28,0)(11,±2.8) `#14141f`. Gold wing bars rects
(−2,±11−1.7,15,3.4) `#ffd166` ink. Red eye ellipse (3,0) 5.4×2.6 `#ff3860` ink.
Antenna (−10,−5)→(−19,−15). Detail: panels x=−8,6; rivets 5 gold `#c99700` y=3.4.
Godot: brown-gray heptagon + gold nose triangle; faces player ✔. No fins span
(±15 vs ±19), eye, bars, exhaust, antenna, ink/gradient/variant/detail.
Approx: as drifter.

### 8.3 Weaver — merc twin-engine gunship (r15, `#b388ff`)
HTML: twin exhausts (−20,∓11,len18). Twin nacelles (×2): hexagon (15,±11)
(2,±5.6)(−17,±6)(−21,±11)(−17,±16)(2,±16.4) hullGrad(16) ink; brass cannon
rects (11,±11−2.2,14,4.4); pink muzzle dots r3 at (26,±11) `#ff5ce1`. Center
hull hexagon (21,0)(6,−8)(−12,−7)(−18,0)(−12,7)(6,8). Canopy ellipse (9,0)
6×3.2 `#38e8ff` + specular. Twin antennae (−8,∓7)→(−16,∓19). Kill-mark block
rect (−14,−3,8,6) `#d90429`. Detail: panels x=−10,2 + y=0; rivets 6 y=6;
hatch (−6,7.6) w14 h4. Fires aimed shot r5 every 2.4s (ebullet §10).
Godot: two gray nacelle pentagons + purple center rect-ish hexagon + canopy
circle offset (0,−4) unrotated. No cannons/muzzles/exhaust/antennae/kill marks/
ink/gradient/variant/detail; fixed facing.
Approx: as above; muzzle dots `glow_circle(r=6)` optional.

### 8.4 Bulwark — rogue dreadnought (r27, `#ff7847`; mini-boss r30 gold `#ffd166`)
HTML: triple exhaust (−34,∓10,len22)+(−36,0,len26). Hull 11-gon (42,0)(24,−12)
(2,−17)(−24,−19)(−35,−8)(−30,0)(−35,8)(−24,19)(2,17)(24,12) hullGrad(20) ink.
Mismatched armor plates: rects (−20,−15,17,11) hullLo, (4,5,16,10) hullHi,
(−6,−6,13,9) rust `#6e3a14`, all ink. Brass gun rows: 3 per side rects
(−14+i·15,±14.5−2.6,12,5.2) `#c99700` ink. Reactor eye: circle (−16,0) r7.6
`#ff7847` ink + white core r3.2. Canopy ellipse (24,0) 6.4×3.4 `#38e8ff`.
Twin antennae (−24,∓16)→(−34,∓29). Lit windows: 5 rects (−28+i·7,−1.6,3.6,3.2)
`#ffd166`. Detail: panels x=−24,12 + y=0 long; rivets 9×2 y=∓12.4; hatch
(−14,16) w24 h6.
Godot: brown heptagon + orange nose triangle + 2 turret circles/lines at (±19,6)
unrotated + red eye r7/core r3 at center (HTML eye is aft at −16, orange) +
HP bar above (HTML has **no** enemy HP bar — Godot addition, keep). Gold tint
for reactor carrier ✔ concept. No plates/guns/exhaust/antennae/windows/ink/
gradient/variant/detail; fixed facing.
Approx: port; keep HP bar but restyle: bg `Color(0,0,0,0.55)`, fill `#ff7847`,
add 1px ink border via `draw_rect(...,false,1)`.

### 8.5 Mine — proximity mine (r13, `#ff3860`)
HTML: spins 1.2 rad/s. 8 spikes: triangles from r9 (angular width 0.26) to tip
r21 at +0.13 offset, hullMid fill ink; red tip dots r1.8 at r20 `#ff3860`.
Body circle r13.5 radial gradient (−4,−4)→14: hi→0.6 mid→lo, ink. Brass ring
`#c99700` w2.6 r10.5. Eye ellipse 6.4×4.2 blink 300ms `#ff3860`/`#8a1020` ink;
slit pupil ellipse (1.8,0) 1.6×3.2 `#0a0a18`. Detail: X panel lines
`rgba(10,10,24,.45)`, rivets 5 along y=−11. No exhaust/antenna/detail-pass-2.
Godot: 8 spike **lines** w3.5 gray + flat circle r·pulse (pulse 1±0.12 at
6 rad/s — HTML mine does not pulse, it spins; Godot spikes rotate 0.7 rad/s ✔
slower) + center dot r5 blinking 250ms color/dark-red. No tip dots, brass ring,
gradient, eye/pupil, ink, variant palette (variant rolled but unused for all
types in Godot — `e.variant` exists, draw ignores it; same `e.seed` only used
for mine pulse phase).
Approx: spike triangles + tip dots, `glow_circle`-style layered body or vertex
gradient, brass `draw_arc` r10.5 w2.6, eye ellipse blink 300ms + pupil.

### Enemy approximation (shared)
```gdscript
const HULLS := [[Color("#8a93b8"),Color("#4a5178"),Color("#232842")],
  [Color("#b08850"),Color("#6e5226"),Color("#38280f")],
  [Color("#7a9e7e"),Color("#46624a"),Color("#1f3324")],
  [Color("#a86a7a"),Color("#6e3a4a"),Color("#33161f")]]
# facing: ang = (player.pos - e.pos).angle() for all but mine (e.t * 1.2)
# squash: ship_poly needs per-axis scale: pos + (Vector2(p.y*ksx, -p.x*ksy)).rotated(ang+PI/2)
#   with ksx = 0.92+V*0.07 (HTML x=nose axis), ksy = 1.08-V*0.06
# flash: if e.flash > 0: 12-gon polyline ink w3.4 + white w1.8 at r+3, rot e.t*4
#   (Godot flash is 1.0 decaying at 6/s ≈ 0.167s and whitens fill only if >0.4;
#    change threshold to >0 and draw the ring; keep white-fill tint optional)
```

## 9. Boss — Boulder King (`drawBossShip` L804–929; HP bar in `draw` L1108–1116)

Local space centered on boss, no rotation of hull (eye/turrets/ring animate).
Collision r58; visual hull ~184 wide, claws to ±130, crown to y≈−96, chin y=72.

### HTML exact
- **Engine wash** (additive): radial (0,−52) r6→110 `rgba(255,120,60,.4)→0`.
- **Claw wings**: 3 per side, quads (side·(48+i·10),−34+i·24)
  (side·(104+i·12),−52+i·30)(side·(88+i·10),−16+i·24)(side·(58+i·8),−8+i·20),
  plate gradient (below), ink w3; pale claw tip triangle `#d8dee9` to
  (side·(118+i·12),−46+i·30); 1 panel line + 5 rivets `rgba(240,220,190,.5)` each.
- **Plate gradient** `plate(x0,y0,x1,y1)`: `0:#7d6a58, 0.45:#4a3d33, 1:#1d1620`.
- **Main hull**: 11-gon (0,72)(34,34)(72,40)(92,−12)(58,−48)(18,−58)(−26,−54)
  (−62,−42)(−90,−8)(−70,38)(−32,32), plate(−70,−50→70,70), ink `#0c0616` w3.6.
  Clipped inside: 14 facet triangles deterministic `fx=(f*47)%150−75,
  fy=(f*61)%110−52`, size ~26×24, alternating `rgba(255,225,190,.10)` /
  `rgba(0,0,0,.32)`; 4 craters `[(-46,-24,11),(52,16,9),(-58,22,7),(38,-36,6)]`
  radial `rgba(0,0,0,.7)→.8:rgba(0,0,0,.3)→rgba(255,220,180,.25)`;
  **lava cracks**: 4 polylines [[(−70,−30)(−44,−14)(−52,8)(−30,26)],
  [(66,−34)(44,−16)(56,6)(34,30)],[(−16,−54)(−6,−34)(−18,−16)],
  [(20,58)(8,38)(18,20)]], color `rgba(255,90+(1-hpFrac)*60,30, 0.45+(1-hpFrac)*0.55)`
  w2.2 — brightens/oranges as HP falls.
- **Armor plates**: 4 rotated rounded-rects `[(-66,-40,44,30,-0.16),
  (30,-46,42,28,0.12),(-74,8,36,30,0.1),(44,6,38,30,-0.08)]` (x,y,w,h,rot),
  gradient `0:#5a6478,0.5:#333c50,1:#161c2c`, ink w2.6, corner r5; 4 bolts each
  r2.6 `#c8d2e4` ink at inset 6; center panel line `rgba(200,215,240,.35)`.
- **Hazard stripes**: at (−38,52) rot −0.06: gold rect 52×10 `#e8b400` + 6 black
  diagonal quads. **Hull number** "K-01" 900 17px `rgba(240,244,255,.9)` at (44,−52).
- **Turrets** (×2 at (±70,26), track player): base circle r15 `#39415a` ink w2.6;
  barrel rect (6,−5.4,34,10.8) gradient `#8a94ac→#2a3044` ink; brass muzzle band
  (30,−6.6,8,13.2) `#c99700`; red muzzle dot r4.4 at (40,0) `#ff3860`;
  6 bolts r1.8 `#d8dee9` ring r11 (unrotated).
- **Crown spikes**: 5, i=−2..2: triangle (i·22−9,−50)(i·26,−88−|2−|i||·8)
  (i·22+9,−50) plate ink w2.6; pale tip triangle `#e8ecf4` top 16px.
- **Core ring**: rotating `boss.angle` (+0.9 rad/s): 8 arc segments r36 center
  (0,2), each span TAU/8−0.12 gap, alternating `#c99700`/`#ffd166` w6; 8 rune
  orbs r6.4 `#ff7847` ink w2 at segment centers + specular dot r2 `#fff2d8`
  offset (−1.6,−1.6).
- **Eye**: additive glow radial (0,2) r58 `rgba(255,60,90,0.5+(1-hpFrac)*0.3)→0`;
  iris circle r=pulse=17+sin(now·0.008)·2.6+(1-hpFrac)·4 (17–23.6, ~1.27Hz),
  radial gradient (−4,−2)→pulse: `0:#ffd6de,0.35:#ff3860,0.8:#8e0e30,1:#2c0412`,
  ink w3; slit pupil ellipse 0.30p×0.78p `#0a0208` offset 5px toward player,
  rotated look+π/2; specular dot r2.6 white .95. **Brow plates**: quads
  (±34,−26)(±8,−15)(±12,−26)(±30,−34) plate ink w2.6.
- **Antennae**: lines (±52,−44)→(±72,−80) `#c8ccd8` w3; beacons r4.6 at
  (±72,−82) alternating `#ff3860`/`#ffd166` every 300ms.
- **Damage smoke**: hpFrac<0.55, 60%/frame spawn particle at boss+(rand·90−45,−30),
  v=(±15, −70−rand·50), life 1.1, r5–10, color `#ff7847` 40% / `rgba(120,120,140,.8)`.
- **Boss HP bar**: skewed (transform shear −0.18) at top center: bg rect
  488×16 `rgba(10,2,18,.85)` stroke `#ff3860` w1.6; fill gradient
  `#ff3860→#ffb347` width 480·hpFrac, height 10; 11 segment ticks
  `rgba(0,0,0,.55)` 2×10 every 40px; name bold 15px white above ("BOULDER KING").

### Godot now / missing
`draw_boss`: claw **lines** w9 gray + tip dots r5 (HTML filled quads + pale tips +
rivets; Godot claws point down-out, HTML up-out); crown 5 flat triangles
`(0.3,0.26,0.28)` tips to −78/−90 (HTML −88..−104 with pale tips); body 12-gon
r·0.85–1.0 flat `(0.3,0.24,0.22)` + lit half-facet `(0.45,0.34,0.28)` (HTML
11-gon plate gradient + 14 facets); craters 4 flat + rim arc ✔ count; lava
3 polylines w3.5 alpha by HP ✔ idea, different paths, no hue shift; armor =
2 flat rects bottom + hazard lines (HTML 4 rotated bolted plates + 1 stripe
band); "K-01" ✔ but bottom-left 14px; turrets = circle r11 + line barrel at
(±44,26) (HTML ±70, rect barrel + brass band + red dot + bolts); core ring =
2 arcs r30 rotating 1.4 rad/s silver/gold w4 (HTML 8 segments + 8 orbs, 0.9 rad/s);
eye = sclera circle r21 cream + iris r13 red offset 6 toward player + slit line
(HTML: no sclera, iris IS the eye r17–24 pulsing, gradient, glow); brows ✔
triangles; antennae/beacons absent; engine wash absent; smoke: hp<0.5, 50%/frame
gray particle r~1–3.5 (HTML r5–10, orange mix) — note Godot spawns particles
inside `_draw` (frame-rate dependent, mutates state in draw; HTML does same).
HP bar: Eva segmented 20 parallelogram segments 560 wide red — actually a nice
match in spirit, wider, no gradient/name position differs (name inside bar area).
Boss also drawn during "upgrade" state in Godot; HTML draws boss whenever present.

### Godot approximation
Port hull/claws/crown/brows as `ink_poly` with plate vertex-gradient
(`#7d6a58→#1d1620`); facets as translucent triangles (skip clip, keep inside);
craters dark circle + rim arc; lava polylines HTML paths, color
`Color(1, (90+(1-frac)*60)/255.0, 30/255.0, 0.45+(1-frac)*0.55)` w2.2 + wider
alpha-0.25 under-stroke w5 for glow; plates via `draw_style_box(StyleBoxFlat)`
rotated with `draw_set_transform` per plate + bolt circles; turrets: base circle
+ rotated barrel polygon + brass band + red dot + 6 bolts; ring: 8 `draw_arc`
segments r36 w6 alternating + orb circles; eye: `glow_circle` red + layered
iris circles (r=pulse `#8e0e30`, 0.8p `#ff3860`, 0.4p `#ffd6de` offset) + pupil
ellipse polygon + specular; antennae + beacons 300ms; wash `glow_circle`
orange at (0,−52) r110 alpha 0.4. Keep Godot segmented HP bar or port skewed
gradient bar (parallelogram polygons with vertex colors + ticks).


## 10. Bullets — player + enemy (`draw` L1081–1095; spawn L350–358, 461–467)

### HTML exact
- **Player bullets** (additive): rotated to velocity. Trail: ellipse center
  (−3r,0) radii (6r, 0.8r) filled with linear gradient (−9r→3r):
  `0:rgba(col,0), 0.7:rgba(col,.55), 1:rgba(col,.95)`; core ellipse (0.6r,0)
  radii (1.9r,0.5r) white. Color by type: normal cyan `60,225,255` (#3ce1ff),
  heavy (r>5, Heavy Pulse/Nova Torpedoes) `255,190,80`, homing seeker
  `255,150,70`. Base r=4 (bulletR), speed 780, life 1.15s. So a normal slug is a
  ~54px comet (trail ellipse spans −36..+12 rel. center) with 15×4 white core.
  Muzzle flash on fire: `'flash'` effect r=20+3·projectiles at nose+38, life
  0.07, `#aef7ff` + 3 particles `#aef7ff` speed 120.
- **Enemy bullets**: pulsing orb r·(1+sin(now·0.02+x)·0.18) (~3.2Hz), fill
  `#ff5ce1`, inner circle 0.55r `#ffd6f6`, specular 0.28r white offset (−0.2r,−0.2r).
  Weaver r5 speed 255; boss ring r5 speed 190 ×8 + aimed r6 speed 300.
  Not additive, no trail.

### Godot now / missing
Player: halo circle r+3 alpha 0.3 + white circle r + 16px tail line w=1.1r,
cyan `(0.49,0.98,1)` or orange seeker — round dot with stick tail vs HTML long
tapered comet; no heavy-gold variant (r>5 not distinguished); no muzzle flash
(`fire_volley` spawns nothing visual). Enemy: halo + solid `#ff5ce1`-ish circle,
no pulse/inner/specular. Speeds 720 vs 780 (gameplay, noted for trail length).

### Godot approximation
```gdscript
for b in bullets:
    var dir: Vector2 = b.vel.normalized(); var r: float = b.r
    var col := Color(1,0.59,0.27) if b.get("seeker",false) else (Color(1,0.75,0.31) if r > 5.0 else Color(60/255.0,225/255.0,1))
    # trail: 4 stacked ellipses shrinking+brightening toward head ≈ gradient
    for k in 4:
        var f := float(k) / 3.0
        var c := b.pos - dir * r * (6.0 - f * 4.5)
        draw_colored_polygon(ellipse_pts(c, r * (5.0 - f * 2.6), r * 0.8, dir.angle()),
            Color(col, 0.10 + f * 0.30))
    draw_colored_polygon(ellipse_pts(b.pos + dir * r * 0.6, r * 1.9, r * 0.5, dir.angle()), Color.WHITE)
for b in ebullets:
    var pulse := 1.0 + sin(time * 20.0 + b.pos.x) * 0.18
    draw_circle(b.pos, b.r * pulse, Color("#ff5ce1"))
    draw_circle(b.pos, b.r * 0.55, Color("#ffd6f6"))
    draw_circle(b.pos + Vector2(-b.r*0.2, -b.r*0.2), b.r * 0.28, Color.WHITE)
```
Muzzle flash: add flash effect (see §12) in `fire_volley`.

## 11. Weapon effects

### 11.1 Ion Cannon beam (`draw` L1120–1140; damage L484–497)
HTML: constant beam, width bw=10+9·level (19/28/37), length 560 from ship center,
starts 26px ahead of center. Additive, round caps, flicker 0.85+rand·0.3
re-rolled per frame. 4 strokes: `2.6bw rgba(0,140,255,.16)`, `1.7bw
rgba(0,200,255,.32)`, `bw rgba(120,235,255,.75)`, `0.42bw rgba(255,255,255,.95)`.
Muzzle glow radial r=1.6bw at start, impact glow r=2.2bw at end:
`rgba(255,255,255,.9)→0.4:rgba(0,210,255,.5)→rgba(0,120,255,0)`. Crackle: 3
short random segments `rgba(190,245,255,.85)` w1.8 from random points along beam,
offset ±1.7bw. Hit enemies spark `#aef7ff` particles 60%/frame.
Godot: 3 strokes (2.1bw alpha .28 / bw .75 / 0.42bw white), length **760**
(longer than HTML 560 — reaches past screen edge more often), starts at center,
muzzle circle only, no impact glow, no crackle, flicker ✔ same formula.
Approx: add 4th outer stroke, start at +26, end 560 (or keep 760 gameplay —
visual: impact glow at min(end, first hit) if tracked), `glow_circle` both ends,
3 crackle `draw_line` random per frame.

### 11.2 Chain Lightning (`update` L432–434; bolt draw L1191–1211)
HTML: on hit, arc to nearest other enemy within 190, 80% dmg, **one** jump per
hit regardless of level (level adds damage via stack? no — `player.chain` only
gates; actually chain count not looped in HTML — single arc). Bolt effect life
0.3s: additive 4-layer polyline widths 13/7/3/1.4 colors `rgba(150,80,255,.20)`,
`rgba(170,110,255,.5)`, `#e6ccff`, white; 7 segments, midpoints jittered
**±13px re-rolled every frame** (live crackle, path not stored); 3 branch forks
from t=0.3/0.5/0.7 to random ±55px endpoints, `#c792ff` w2 alpha 0.8a; impact
glow radial r34 white→purple→0. Plus ring at target (r6 grow190 life0.25
`#c792ff`) + 10 particles `#c792ff` speed 200.
Godot: `add_arc` stores 7-seg path jitter ±14 once, life 0.16s, drawn 2 layers
(color w+3, white 0.45w), alpha life·6. Chain loops per level ✔ (better than
HTML). No branches, impact glow, target ring/particles. Tesla reuses same arc
(cyan). Approx: in `_draw` for arcs, re-jitter midpoints per frame from stored
endpoints (store from/to, regenerate path), 4 layers, 3 branches, impact
`glow_circle(to,34,purple)`. Life 0.3 chain / 0.24 tesla.

### 11.3 Tesla Coil dome (`draw` L1141–1154; zap L475–482)
HTML: radius tr=150+30·level (180/210/240). Additive radial fill: transparent
center → `0.82:rgba(0,229,255,.05) → 0.97:rgba(0,229,255,.22) → 1:0` (rim-lit
bubble). Dashed rim `rgba(0,229,255,.55)` w2, dash [14,10], dashOffset
−now·0.06 (rotates ~60px/s along rim). 3 surface crackle arcs: random start
angle, span 0.5–1.3 rad, midpoint pulled in 16–38px, `rgba(180,245,255,.8)`
w1.8, re-rolled per frame. Zap every 0.32s: bolt (§11.2, cyan `#00e5ff`, life
0.24) to **every** enemy in radius + 8 particles `#aef7ff`. Ambient: 50%/frame
spawn expanding ring r26 grow260 life0.55 `rgba(0,229,255,.8)`.
Godot: flat fill alpha 0.05 full disc + solid rim alpha 0.55 w2.5 + rotating
dashed ring at 0.92r purple (HTML dash is on the rim, cyan) + 3 deterministic
crackle arcs (sin-based, smoother). Zap: nearest 1+level targets only, arc
life 0.16. No ambient rings. Radius formula ✔.
Approx: rim-weighted fill = 3 concentric circles alphas 0.03/0.05/0.10 at
0.82/0.95/1.0 r (draw largest first); dashed rim via arc segments rotating
`time*0.4`; random crackle; ambient ring spawn in update.

### 11.4 Seeker missiles (`update` L468–470, 410–413; bullet draw §10)
HTML: launch every 1.6s, from (x,y−10) vx spread ±60·(k−mid), vy −420 (always
up-screen initially, then homing turn 4.2 rad/s, speed 520), r6, life 2.2.
Launch FX: 18 particles `#ffb347` speed 220 + flash r44 life0.16 `#ffb347`.
Trail per frame: flame particle v=−0.12·vel±20, life0.5, r3.6, `#ffb347`/`#ff7847`
coin flip + smoke particle v=(±15,60), life0.8, r4.6, `rgba(190,190,210,.8)`.
Bullet body: orange comet (§10).
Godot: launch toward aim ±0.7 rad at 260, homing lerp, life 3.0; trail 70%/frame
single orange particle life0.3; no launch FX, no smoke. Body = orange dot+tail.
Approx: launch burst+flash; two-particle trail as HTML; comet body.

### 11.5 Gravity Well (`update` L471–474; vortex draw L1213–1223)
HTML: every 3.2s at (player.x, player.y−170) — fixed above ship. Vortex effect
r215 shrinking (grow −200) life1.25: 3 spiral arms, points t=0..1 step0.08,
angle=arm·TAU/3+t·4.6+now·0.012 (rotates 12 rad/s!), radius r·(1−0.92t),
y squashed ×0.72; arm0 `#e9d5ff` w3.4, others `rgba(199,146,255,.8)` w2.4.
Core: radial r26 black→`rgba(20,4,40,.9)`→transparent + accretion ellipse
20×7 rot0.3 stroke `#e9d5ff` w2. Companion ring r240 grow−230 life1.1 `#7c3aed`
(imploding), plus shock ring from player r20 grow900 life0.5 `#b388ff`.
Godot: single expanding ring r10 grow420 life0.45 purple at aim·240 ahead.
**No vortex at all** — biggest single weapon-FX gap.
Approx:
```gdscript
# vortex effect dict {pos, r, life, max}; draw:
for arm in 3:
    var pts := PackedVector2Array()
    for i in 13:
        var t := float(i) / 12.0
        var ang := arm * TAU / 3.0 + t * 4.6 + time * 12.0
        var rr: float = e.r * (1.0 - t * 0.92)
        pts.append(e.pos + Vector2(cos(ang) * rr, sin(ang) * rr * 0.72))
    draw_polyline(pts, Color("#e9d5ff", a) if arm == 0 else Color(0.78,0.57,1,0.8*a),
        3.4 if arm == 0 else 2.4, true)
draw_circle(e.pos, 26, Color(0.08,0.02,0.16,0.9*a)); draw_circle(e.pos, 13, Color(0,0,0,a))
var acc := ellipse_pts(e.pos, 20, 7, 0.3, 32); acc.append(acc[0])
draw_polyline(acc, Color("#e9d5ff", a), 2.0, true)
```

### 11.6 Orbit drones (`draw` L1161–1180; fire L392–395)
HTML: orbit radius 44, angular speed 3.0 rad/s (`now*0.003`), drone drawn
rotated to **player aim**, scale 0.62. Green flame triangle (−12,±4)→(−14−fl,0),
fl=10+rand·8, gradient white→0.4 `#39ff9a`→transparent. Swept wings `#1f9d63`
ink w3: (2,−4)(−16,−19)(−10,−4) and mirror. Body hexagon (24,0)(7,−7)(−13,−6)
(−9,0)(−13,6)(7,7) `#eafff3` ink w3. Green nose (24,0)(13,±3.2) `#39ff9a`.
Eye: black circle r3.6 at (4,0) + green core r2. Fire every 0.42s: beam effect
78px toward target life0.14 `#39ff9a` (§12) + bullet r3.4 speed700 (split ±0.14).
Godot: orbit r52, 2.4 rad/s; drone = white dart polygon + cyan dot, **fixed
orientation** (nose up, `angle=-PI/2` passed to ship_poly), no flame/wings/eye;
fire 0.55s, no beam effect, split = +1 bullet at +0.16 only.
Approx: port polygon set at 0.62 scale rotated to player angle, flame triangle
flicker, beam effect on fire, orbit 44 @ 3.0 rad/s.

### 11.7 Other weapon/passive FX
- **Nova/explosive hit** (HTML L430): R=86+30·level; bursts 44 `#ff7847` sp420 +
  22 `#ffd166` sp300; rings r14 grow R/0.2 life0.34 gold, r10 grow R/0.28
  life0.28 orange; flash r0.55R life0.12 `#ffb347`. Godot: 1 ring only
  (r8 grow 3.2R life0.28, R=55+28·level smaller). Approx: add bursts+flash+2nd ring.
- **Crit** (L429): starburst effect r8 grow260 life0.22 gold (§12) + 16 gold
  particles + hitstop 0.035. Godot: gold floater only. Add starburst + particles.
- **Ricochet wall bounce** (L417): 8 gold particles + ring r4 grow150 life0.2.
  Godot: silent. Add.
- **Pierce trail**: 45%/frame green particle r2.6 life0.22 v=−0.08·vel.
  **Ricochet trail**: 60%/frame gold r1.8 life0.25 random v±30. Godot: none.
- **Aegis shield** (draw L1155–1159): rotating hexagon r30, rot now·0.0015
  (1.5 rad/s), fill `rgba(56,232,255,.13)`, stroke `rgba(125,249,255,.9)` w2.4,
  inner arc r24 span −2.4..−1.2 `rgba(255,255,255,.55)` w1.4. On block: 40 cyan
  particles sp340 + ring r20 grow620 life0.35 + "AEGIS!" floater.
  Godot: static circle arc r30 alpha0.65 w2.5; block FX ✔ same burst/ring/floater.
  Approx: hexagon polyline rotating + fill + inner arc.
- **Dash**: ghost effects (§12) + afterimages (§7) + 10 cyan particles sp150 on
  trigger. Godot: afterimages only. Add ghost+burst.
- **Ion Thrusters (speed) trail**: 70%/frame particle at (x,y+10) v=(±15,90)
  life0.4 r2.4 `#38e8ff`. Godot: none.
- **Shard Vacuum trail**: magnetized shards shed gold particles (§13). Godot: none.
- **Upgrade pick** (L344): bursts 46 gold sp320 + 30 cyan sp220 + banner.
  Godot `choose_upgrade`: ✔ identical bursts + banner.

## 12. Particles / explosions / effects system

### HTML exact
- `burst(x,y,color,n,speed)`: n particles, angle uniform, speed (0.25+rand)·speed,
  life 0.35+rand·0.45 (max field fixed 0.8 — alpha=life/0.8 so fresh particles
  start at alpha 0.44–1.0), r=1+rand·2.5. Update: pos+=v·dt, v×=0.96/frame
  (frame-rate dependent damping ≈ ×0.087/s at 60fps), caps: 700 hard, quality
  cap 300·quality. Draw: filled circle alpha life/max. No additive, no gravity.
- **Kill explosion** (layered): flash r44 (bulwark 70) life0.14; bursts
  `#fff3b0` 14/26 sp260/340, `#ff7847` 18/34 sp230/300, enemy-color 24/44
  sp300/380, white 10 sp200; rings gold r16/26 grow520/720 life0.34, orange
  r8 grow340/480 life0.42; debris 5/10 (invisible, §0.7); shake 4.2/10;
  hitstop 0.028/0.075.
- **Effects draw** (alpha a=life/max):
  - `ring`: additive, 3 strokes: w7 alpha0.35a color, w3.4 alpha a color,
    w1.4 white at r−4.
  - `flash`: circle alpha 0.5a, color (default white-ish; callers pass color).
    Note kill flash passes no color → `fillStyle=undefined` keeps previous style
    (bug, usually gold/white from prior draw — effectively pale flash).
  - `bolt`: §11.2. `vortex`: §11.5.
  - `beam` (drone): w8 color + w3 white, round cap, alpha a. Life 0.14.
  - `starburst` (crit): 8 spokes from 0.35r to r, rot now·0.004, w2.6 color.
  - `ghost` (dash): alpha 0.55a, cyan translucent dart+wing polygons
    fill `rgba(125,249,255,.35)` stroke `#7df9ff` w2, life0.28, spawned per frame
    while dashing.
  - `debris`: spawned, never drawn (§0.7).
- **Floaters**: damage numbers rise 46px/s, life0.65, bold 15px `#dff6ff` /
  crit 900 24px `#ffd166` "CRIT n" (n=dmg·10 rounded); alpha min(1,life·2);
  cap 60. AEGIS! big cyan life0.9.
- **Hit sparks**: bullet hit burst 6 cyan sp170 (crit 16 gold sp260); enemy
  knockback 0.012·bulletVel; flash ring §8.
- **Player hit**: 20 red `#ff3860` sp240, shake 8, invuln 0.8 blink.
  **Death**: 70 white sp340. **Boss death**: 90 white sp380 (only — no rings).
- **Hitstop**: freeze update (draw continues) 0.028 kill / 0.075 bulwark /
  0.035 crit. Godot: none.

### Godot now / missing
`burst` ✔ near-identical (cap 420, life same, r same; damping ×0.92/frame —
stronger, particles stop sooner; alpha life/max with max=life so start alpha 1).
Kill: 3 bursts ✔ same counts/colors/speeds (missing white 10 + flash), 2 rings ✔
same numbers but single-stroke alpha life/max w3.5 (HTML 3-stroke additive).
Arcs ✔ simplified (§11.2). Missing effect types: flash, beam, starburst, ghost,
vortex. Floaters: crit only, 17px, rise 42px/s, no normal damage numbers, no
"CRIT" prefix/size pop. Boss death: 2 bursts + ring (richer than HTML ✔).
Player death 70 white ✔. Hitstop absent (game feel, but visible).
Approx: add `flashes/beams/starbursts/ghosts/vortices` arrays (or one `fx` array
with type tag mirroring HTML) + draw cases per above; ring 3-stroke; floater
for every hit (cap 60, 15px, crit 24px gold "CRIT n" — needs font size param in
`text()` ✔ exists); damping 0.96^ (dt*60) for frame independence:
`p.vel *= pow(0.96, delta*60.0)`.

## 13. Shards / pickups (`draw` L1076–1080; update L498–501)

### HTML exact
- **Shard**: diamond (0,−9)(6,0)(0,9)(−6,0) fill `#ffd166` ink w2, white facet
  (0,−9)(3,0)(0,2)(−3,0); rotation sin(now·0.005+x)·0.5 (wobble ±0.5 rad,
  phase by x). Drop 55% on kill, v=(±30,40); magnet: lerp 8·dt toward player
  inside magnet radius (70 base), gold trail particles when magnet>150.
  Collect r24: +2 shards.
- **Fusion Reactor**: circle r15 fill `#2a1042` stroke `#c792ff` w3, "⚛" bold
  17px `#e9d5ff`, "REACTOR" bold 10px below at +30. No pulse/rotation.
  Collect r34.

### Godot now / missing
Shard: diamond 16×10 gold + white dot, **no ink, no facet, no wobble**.
Reactor: gold pulsing halo + rotating arc + pale core + "FUSION REACTOR" label
— different (gold vs purple, animated vs static) but arguably clearer; HTML
purple ⚛ matches evolution color language. Magnet: velocity 420 toward player.
Approx: shard ink outline + facet + wobble `rot = sin(time*5.0 + p.pos.x)*0.5`
(rotate diamond points); reactor: purple disc + ink/purple ring + "⚛" text
(fallback font may lack ⚛ — test; fallback "FUSION" text) keep Godot pulse halo
in purple `Color(0.78,0.57,1,0.3)`.


## 14. HUD (`draw` L1239–1251 + boss bar §9 + hints L1362–1367)

### HTML exact
All left-aligned bold 16px system-ui unless noted; drawn over game, under vignette.
- Zone line (18,28): `ASTEROID BELT  kills/320` `#dff6ff` (boss name in boss state).
- Score (18,52): `SCORE n   xM` multiplier trimmed (x1, x1.25…).
- Shards (18,76): `◆ n` `#ffd166`.
- Progress bar (18,84) 220×6: track `rgba(255,255,255,.14)`, fill `#ff2d95`
  width 220·kills/goal.
- Hull bar bottom-left (18,H−28) 220×13: track `#222`, fill `#39ff9a`
  (hp>30) / `#ff3860`, label 12px white inside (24,H−17): `HULL n` + `SHIELD xN`.
- Dash: text right-aligned (W−18,H−17) 12px `DASH READY` / `dash 0.0`;
  **dash button circle** top-right center (W−60,60) r42 stroke
  `rgba(125,249,255,.6)`, "DASH" bold 14px centered (touch target visual).
- Hints (first 26s): centered pill rect (W/2−330,H−58,660,34) `rgba(5,0,20,.55)`,
  bold 16px `#dff6ff`, 4 messages rotating every 6.5s, fade last 2s.
- Banner (streak/upgrade/mini-boss/reactor): 900 34px `#ffd166` centered y120,
  alpha min(1,t), durations 1.6–1.8s.
- Virtual sticks (touch): base ring r52 `rgba(125,249,255,.5)` w2, nub r24
  `rgba(125,249,255,.55)`.
- Page chrome (outside canvas): dark `#030208` page, canvas border `#263b66`,
  shadow `0 0 40px #122a66, inset 0 0 80px #000`, top bar with sfx/autofire/music
  buttons `#0a1933`/`#7df9ff`/`#38e8ff`. (Godot: window clear color / theme —
  check project settings; not in main.gd.)

### Godot now / missing
Different layout: hull bar top-left 240×16 green/red + `HULL n/n` below +
`HULL CRITICAL` blink + `AEGIS xN`; dash bar bottom-left 90×8 + label; score/
shards top-right; progress bar top-center 380×13 magenta + zone text + Gatekeeper
countdown; boss segmented bar (§9); hint line bottom center 15px alpha0.75 for
26s (single static line vs rotating pill); banner 34px gold y150 ✔ similar.
Missing: dash circle, virtual sticks (no touch), multiplier formatting
(`x%.2f` always 2dp vs trimmed), ◆ glyph. Godot HUD is more informative
(countdown, AEGIS, dash bar) — layout divergence is a design choice, not a bug;
visual style gaps: no ink/backing panels behind text (HTML also mostly bare text
except hint pill), flat bars vs HTML flat bars ✔ similar.

### Godot approximation (style parity without layout change)
Add translucent backing rects `Color(5/255.0,0,20/255.0,0.55)` behind HUD clusters;
progress/hull fills to HTML hues (`#ff2d95`, `#39ff9a`); multiplier trim:
`("x%.2f" % m).trim_suffix("0").trim_suffix(".")` careful with x1.00→x1;
hint pill + rotating messages; banner y120.

## 15. Title / upgrade / pause / end screens

### 15.1 Title (`draw` L1252–1269)
HTML: game world still drawn behind (bg, corridor, stars; player hidden).
Title italic 900 62px centered y214: ink stroke w8 `#0a0a18` + vertical gradient
fill `0:#ffffff, 0.55:#ffd166, 1:#ff7847` (170→224). Japanese subtitle bold 21px
`#7df9ff` y248 `ス タ ー フ ォ ー ル 回 廊`. `DEMO · ASTEROID BELT · 残骸の回廊`
bold 20px `#ff2d95` y280. `SECTOR 7 // ROGUE TRAFFIC // NO LAW PAST THE RING`
bold 13px `rgba(0,229,255,.85)` y304. Controls 18px `#dff6ff` y330, objective
y352, rules 15px `rgba(210,235,255,.85)` y378. Best bold 16px gold y404.
**Hero flyby**: ship scale 1.55 flies left→right across y≈402±9 sine bob,
period: ft=(now·0.00011)%1.35, x=−140+ft·(W+280) — crosses in ~9.1s, pauses
offscreen ~3.2s. Launch prompt bold 24px gold y440, **no blink**.
Godot: dim overlay alpha0.45 (HTML none), title 58px flat cream `(1,0.95,0.9)`
no ink/gradient/italic, no Japanese, magenta subtitle, cyan sector line ✔,
similar body text, best ✔, **no flyby ship**, launch prompt cyan blinking 1.6Hz.
Approx: `draw_string_outline` size 62 outline 8 ink + gold fill (gradient via
3 offset draws white/gold/orange clipped by eye — or flat `#ffd166`);
Japanese text if fallback font has glyphs (test — Godot fallback usually covers
kana/kanji via system fonts on desktop, may tofu on export; HTML relies on
system-ui similarly); flyby: `draw_hero(Vector2(fx,fy), 0, WHITE)` needs scale
param (currently hardcoded 0.8 — add `s` argument, title 1.55); remove dim or
keep alpha 0.25.

### 15.2 Upgrade screen (`draw` L1270–1338; icons L511–570)
HTML: overlay `rgba(2,0,12,.72)`. Header 900 36px `#7df9ff` y64
"CHOOSE AN UPGRADE", sub 16px `#bfefff` y92. **Loadout panel** (110,108,740×168)
r12 fill `rgba(6,3,22,.88)` stroke `rgba(125,249,255,.4)` w1.6: "YOUR SHIP"
900 15px cyan; stats bold 12px `#8fb8d8`; WEAPONS/PASSIVES rows (cyan `#38e8ff`
/ green `#39ff9a` labels), 4 slots each 146×50 r9 at x=214+slot·156: owned =
fill white .07, stroke category color w2 (gold + glow-color if LV3), **mini
icon** (drawUpgradeIcon at 0.52 scale), name bold 12.5px truncated 15 chars,
3 level pips r4.4 (filled category/gold, empty white .18), "MAX" 900 10px gold;
empty = fill white .02, stroke white .16, "— EMPTY SLOT —" alpha.4. Evolution
hint line bold 12px: gold "★ EVOLUTION READY: …" / purple `◇ Name: A LVx + B LVy
(need LV3+LV3…)` / slate default.
**Cards**: 3× (230×230 r16) x=110+i·270, y292, hover lifts −10 and stroke white
w4.5 (else category w3): fill weapon `rgba(10,25,55,.92)` stroke `#38e8ff`,
passive `rgba(14,46,34,.92)`/`#39ff9a`, evolution `rgba(80,55,0,.94)`/`#ffd166`.
Icon medallion: circle r46 at (x+115,y+62) fill white .07 stroke
`rgba(125,249,255,.45)` w2 + **drawUpgradeIcon** full size. Category bold 13px
y+24, `LV n / 3` gold bold 14px y+40 if owned, name bold 20px wrapped y+132,
desc 15px `#bfefff` wrapped y+172, `[n]` gold bold 16px y+218.
**Icons** (each ~±40px box, ink `#0a0a18` w2.2–2.6, round joins): rapid=3 gold
triangles; split=5 cyan rays fan + white hub; ricochet/pinball=gold zigzag +
white nodes + wall lines; damage=orange ellipse slug + white highlight;
explosive=16-point star orange + gold/white core; pierce=green lance + white
tip + 2 magenta rings; chain=purple lightning bolt polygon
(8,−30)(−14,4)(−2,4)(−10,30)(16,−6)(3,−6); drone=dashed green orbit ellipse
36×20 rot−0.4 + white dart + green orb; speed=4 cyan speed lines + white dart;
magnet=red horseshoe (arc+legs w13) + pale tips; shield=cyan shield outline
fill .28 + white diamond; dash=3 cyan chevrons w5; crit=gold 10-point star
r31/13 + red core; heal=green cross; stormnova=bolt + orange ring r34;
railstorm=3 green diagonals w4; carrier=5 green orbs; executioner=red star +
"5x" 900 24px white. **Missing icons fall through to gold circle r20**: ion,
railgun, seeker, gravity, tesla, torpedo, reactor, armor, targeting, fission,
most evolutions — i.e. the 6 newest weapons have placeholder icons in HTML too.
Godot: overlay alpha0.72 ✔, header gold 36px "UPGRADE"/"FUSION REACTOR",
cards 260×240 at x=70+i·285,y190 (hover grow5 + lift6 ✔ similar), category
colors cyan/green/gold ✔, name/level/desc/[n] ✔, **no icons, no medallion**,
loadout panel bottom (70,462,820×150) with text slots + `*`/`-` pips, evolution
ready line ✔. Card fills all same dark purple (HTML category-tinted).
Approx: category-tinted `StyleBoxFlat` r16; medallion circle; port
`draw_upgrade_icon(id, center, scale)` with polygons/lines per above (bolt
polygon, star generator, ellipse_pts for slug/orbit); loadout slots with mini
icons + pip circles; evolution hint with next-pair progress.

### 15.3 Pause (`draw` L1386–1394)
HTML: overlay `rgba(2,0,14,.72)`, "PAUSED" italic 900 46px gold y=H/2−92,
20px `#dff6ff` lines: resume/restart/music-sfx-autofire/shake-volume,
15px stats `Score · Kills · Zone k/goal`. World frozen behind (draw still runs).
Godot: overlay 0.7 ✔, "PAUSED" 44px white, similar lines + stats. Close enough;
gold + italic-outline for parity.

### 15.4 End screens (`draw` L1339–1352)
HTML: overlay `rgba(2,0,12,.68)`; "CORRIDOR CLEARED" `#39ff9a` / "SHIP
DESTROYED" `#ff3860` 900 54px y250; stats 22px white y305
(Score·Kills·Time·Shards ◆); best 17px y338; chain/evolutions 15px y366;
prompt bold 22px gold y380, no blink. (Best-score localStorage write happens
inside draw — side effect, ignore.)
Godot: HUD drawn under overlay, "CORRIDOR CLEARED" cyan / "SHIP LOST" red 50px,
subtitle line, 4 stat lines 20px, blinking prompt. Similar; align colors/text
if parity wanted (green win, "SHIP DESTROYED").

## 16. Sector card / warning letterbox / banners (`draw` L1369–1385, 1227)

### HTML exact
- **Sector card** (run start, 2.2s): full-width band (0,H/2−74,W,148)
  `rgba(5,0,20,.55)`, alpha min(1,t) fade-out; zone name italic 900 54px gold
  ink stroke w7 centered y=H/2+6; Japanese + "— DEMO ZONE" bold 20px cyan y+44.
- **Warning** (2.6s before boss): letterbox bars black height
  lb=min(64,(2.6−t)·160,t·160) — slide in/out 0.4s, hold 64px; center band
  (0,H/2−92,W,184) flashing 220ms between `rgba(120,0,20,.72)` and
  `rgba(40,0,10,.72)`, stroke `#ff3860` w4 inset 8; "警 告" 900 76px white
  y=H/2+8; "WARNING — GATEKEEPER APPROACHING" italic 900 30px gold y+58.
  Gameplay continues behind (boss state already active, boss at y105).
- **Banner**: §14.

### Godot now / missing
Warning is a separate state: bars 30+74·progress (no slide-out), "!! WARNING !!"
54px red blinking 4Hz, subtitle gold 22px, no red band/frame/kanji. Sector card
absent — start banner "ASTEROID BELT" 34px gold instead. Banner ✔.
Approx: sector card band + outline text; warning band flash 220ms + frame +
letterbox slide formula; kanji if font supports.

## 17. Vignette / scanlines / hurt flash / low-HP (`renderBg` L996–1003; `draw` L1353–1368)

### HTML exact
- **Vignette+scanlines** cached overlay drawn last (over HUD/screens too):
  radial gradient center r0.40H→0.88H `rgba(0,0,0,0)→rgba(3,0,14,.62)`;
  scanlines `rgba(0,0,0,.10)` 1px every 4px full screen.
- **Hurt flash**: radial r0.32H→0.72H `rgba(255,0,40,0)→rgba(255,0,40,hurtFlash*0.75)`,
  decays 0.016/frame — but never triggered (§0.7).
- **Low HP** (≤30%): "⚠ HULL CRITICAL" 900 20px centered y64 alpha
  0.55+sin(now·0.012)·0.35 `rgba(255,56,96,a)` (~1.9Hz pulse) + full-screen
  dark pulse `rgba(20,20,34,0.22+sin(now·0.006)·0.1)`.

### Godot now / missing
No vignette, no scanlines. Hurt flash: flat full-screen red alpha hurt·0.22
(triggered ✔). Low HP: "HULL CRITICAL" top-left blink 3Hz, no screen pulse.
Approx:
```gdscript
# vignette: 5 concentric rect-frame bands or radial layered circles inverse:
# draw 6 ellipse outlines with thick width + increasing alpha from r=0.45H..0.95H
for k in 6:
    var f := float(k) / 5.0
    var pts := ellipse_pts(Vector2(W/2,H/2), lerpf(W*0.42, W*0.72, f), lerpf(H*0.40, H*0.88, f), 0, 64)
    pts.append(pts[0])
    draw_polyline(pts, Color(3/255.0, 0, 14/255.0, 0.10 + f * 0.12), 46.0, true)
# scanlines
var y := 0.0
while y < H: draw_rect(Rect2(0, y, W, 1), Color(0,0,0,0.10)); y += 4.0
# hurt flash: same ellipse-ring trick in red, alpha hurt_flash*0.75 at edge
# low HP pulse + centered warning text alpha 0.55+sin(time*12.0)*0.35
```
Better: bake vignette+scanlines into the cached background texture's foreground
twin (a second texture drawn last) — one `draw_texture`, exact HTML approach.
Scanlines at 0.10 alpha may moiré on scaled windows; HTML has same issue.

## 18. Draw order (HTML `draw()` vs Godot `_draw()`)

HTML: bg cache → zone tint → scenery → speed lines → stars → embers → trench
walls → ribs → rails → pickups → bullets (additive) → ebullets → enemies →
player aura/wash (additive) → boss + boss bar → afterimages → hero → ion →
tesla → shield → drones → particles → effects → floaters → banner → sticks →
HUD → title/upgrade/end overlays → hurt flash → low-HP → hints → **vignette/
scanlines** → sector card → warning → pause.
Note: bullets under enemies, particles over hero, vignette over everything
except cards/warning/pause.
Godot: bg → corridor(+asteroids) → pickups → afterimages → enemies → boss →
ion → tesla → hero → drones → shield arc → bullets → ebullets → arcs → rings →
particles → floaters → hurt flash → state screen/HUD → banner → pause.
Differences that matter visually: Godot bullets over hero/enemies (HTML under
enemies — slugs disappear into hulls), ion/tesla under hero (HTML over),
afterimages under enemies (HTML over boss/enemies, under hero ✔ same rel. hero).

---

## 19. Biggest gaps, ranked (summary for the parent report)

1. **No ink outlines anywhere in Godot** (HTML: 2.6px `#0a0a18` on every ship,
   plate, icon, asteroid). Single biggest style difference; mechanical fix
   (`ink_poly` helper + apply).
2. **Enemies are flat silhouettes**: no variant palettes/squash/fittings
   (variant rolled, unused), no exhaust/antennae/canopies/detail passes
   (panels/rivets/hatch/vents/hull numbers), fixed nose-down facing for
   drifter/weaver/bulwark (HTML all track player), hit-flash ring missing.
3. **Hero is a different, simpler ship**: flat white, big wings instead of
   booms+fairings+fins, no gradient/cheatline/rivets/vents/engine blocks/
   dorsal hump/aura/engine wash; nav-light blink wrong; "07" oversized/unrotated.
4. **Background set dressing missing**: nebula haze, haze bands, zone tint,
   speed lines, embers, capital-ship wreck, fleet silhouettes, station-ring
   detail; gas giant/moon geometry + shadow side wrong; sky banding.
5. **Gravity vortex absent** (single ring instead); tesla dome flat vs rim-lit
   dashed bubble; chain bolt static path/no branches/impact glow; ion missing
   impact glow/crackle; seekers no launch FX/smoke; drones fixed-orientation
   darts vs detailed mini-ships; nova/crit/ricochet/shield/dash FX truncated.
6. **Upgrade icons absent** (HTML has 18 drawn icons + medallions + mini icons
   in loadout; 6 newest weapons are placeholder circles even in HTML).
7. **No vignette/scanlines**; hurt flash flat vs radial (but Godot triggers it,
   HTML never does); low-HP pulse missing.
8. **Title/sector/warning presentation**: no flyby ship, no gradient/ink title,
   no Japanese, no sector card, warning band/kanji/letterbox-slide missing.
9. **Bullets**: dot+tail vs long additive comet; no heavy-gold variant; no
   muzzle flash; ebullets no pulse/specular. Draw-order differences (§18).
10. **Boss**: recognizable but simplified — line claws, flat body, sclera eye
    vs pulsing gradient iris, 2-arc ring vs 8-segment runed ring, no
    antennae/wash/bolted plates. (HP bar is a good Eva-style equivalent.)
11. **Particles/floaters**: kill flash + white burst missing, rings single-stroke,
    no flash/beam/starburst/ghost effect types, damage floaters crit-only,
    no hitstop.
12. **Corridor**: flat walls vs gradient, ribs wrong side/color/width/speed,
    rail hue paler (but glow pass compensates), 17 vs 41 curve samples.
    Asteroids: no gradient/ink/rotation/second vein/crater shading.

Already at parity or better in Godot: corridor sine formula, star count/sizes,
kill burst counts/colors, ring numbers, ion/tesla radii formulas, banner,
pause/end structure, segmented boss bar, hurt-flash trigger, reactor pickup
readability, enemy HP bar (addition), chain multi-jump (HTML single).

## Scenery rule (Dec 24, 2026)
Scenery is finished solid artwork, never placeholder outlines or ghost
shapes (Christopher: "only the shapes and not the actual artwork").
Every margin/background prop: solid gradient-shaded fill, facet/panel
detail, texture marks, windows/lights, dark ink edge, rim light on the
lit edge only. Scenery stays dimmer than gameplay by value contrast,
not by transparency. Translucency is for light/atmosphere effects only
(glow, fog, searchlight cones), never for solid objects.
Same rule game-wide (Dec 24, 2026): explosions, weapon effects,
projectiles, specials, enemies, bosses, ship, pickups, UI icons and
menus get finished layered/shaded/textured art. Translucency only for
light, atmosphere, telegraphs and intentional UI (aim lines, locked
silhouettes, map territory shading).

## No-sun lighting rule (Dec 24, 2026)
The sun shattered; there is no ambient sunlight anywhere. Zone 1 base is cold
dark belt in faint blue-white starlight. Warm/amber light appears ONLY as
local artificial pools with visible fixtures (mining-rig floodlights,
work-drone spotlights, buoy beacons, rail edge lights, cabin windows, engine
glow), the Emberheart fragment's distant pulsing glow (strengthens toward
the boss), and Vespera's dim greenhouse-canopy limb glow. Scenery rim light
is cold starlight unless a fixture pool explains a warm edge. Zone 2 stays
teal/rust fog graveyard. In EVERY boss fight the zone fragment's glow seeps
into the arena (halo behind boss, crack streaks, rail-edge bleed, vent
motes; intensifies as boss HP falls; reveal glow on victory) via
draw_fragment_seep()/draw_fragment_reveal(), reusable for future bosses.
