# Crash Arena — art prompts

How to make each asset with an image generator, and how to name and send it back.
Paste the **style block** at the start of every prompt so all the images match.

---

## 1. Style block (paste first in every prompt)

> Mobile game asset, strict top-down view (camera directly overhead, 90°,
> orthographic, no perspective, no tilt), soft flat vector illustration style,
> clean rounded shapes, simple shading with one soft highlight and one darker shade,
> thin dark navy outline (#2B2D42), cheerful soft colour palette, no text, no logo,
> no watermark, no drop shadow, no ground, single object centred,
> transparent background.

**Palette to mention when a colour is needed:**

| Name | Hex |
|---|---|
| ink (outlines, tyres) | #2B2D42 |
| cream | #FFF4E0 |
| sunflower yellow | #FFC857 |
| teal | #4ECDC4 |
| coral red | #FF6B6B |
| lilac | #A29BFE |
| sky blue | #5DADE2 |
| mint green | #7BD389 |
| steel grey | #6D7A99 |

**Rules for every image:**
- Real **transparent PNG**. If the generator can't do transparency, use a plain flat
  **#00FF00 green** background with nothing else on it, and I'll cut it out.
- **No shadows.** I add one shadow in the game so every object's shadow matches.
- Object fills about **90% of the canvas**, centred.
- **Cars face RIGHT**: the front bumper and headlights point to the right edge.
- Keep the same style across all images. Generate them in one session if you can.

---

## 2. Player cars (garage): 4 cars × 4 damage states = 16 images

**Canvas:** 1024 × 560 (landscape, car facing right).
**Damage states:** same car, same angle, same framing, only the damage changes:
- `_0` clean
- `_1` dented: a few dents and scratches, one headlight broken
- `_2` heavily damaged: cracked windshield, scorch marks, a bent bumper corner, a little smoke
- `_3` burnt wreck: charred black-grey body, glowing orange embers, no glass

If the generator can't keep the same car across the 4 states, send only `_0`.
I'll draw the damage on top in code.

| File | Prompt (after the style block) |
|---|---|
| `car_pebble_0..3.png` | small cute compact hatchback car, round body, sunflower yellow #FFC857 paint, coral red stripe accent, dark navy windows |
| `car_drifter_0..3.png` | low sleek sports coupé, teal #4ECDC4 paint, two cream racing stripes along the bonnet and roof, small rear spoiler |
| `car_bolt_0..3.png` | wide muscle car with long bonnet and bonnet scoop, coral red #FF6B6B paint, cream racing stripe |
| `car_brick_0..3.png` | boxy small delivery van, lilac #A29BFE paint, flat roof with roof rack, cream side trim |

---

## 3. Enemy cars: 5 images

**Canvas:** 1024 × 560, facing right. The truck is 1024 × 500.

| File | Prompt (after the style block) |
|---|---|
| `enemy_chaser.png` | plain four-door sedan, steel grey-blue #6D7A99 paint, darker roof, slightly menacing |
| `enemy_police.png` | police patrol car, white body with dark navy doors and bonnet, roof light bar with one red and one blue light (lights **off**, I make them flash in code), no lettering |
| `enemy_truck.png` | heavy box truck, long tan cargo box (#E3C9A8) at the back, brown cab (#C08552) at the front, six wheels visible at the sides |
| `enemy_rammer.png` | armoured ramming car, magenta-pink #D16BA5 paint, big dark steel push bar / ram plate on the front bumper, aggressive wedge shape |
| `enemy_bomb.png` | dark navy #3D405B car carrying a big round black cartoon bomb on its roof with a short fuse, no spark (I animate the spark) |

---

## 4. Obstacles: 4 images

**Canvas:** 512 × 512. Seen from directly above, round-ish footprint.

| File | Prompt (after the style block) |
|---|---|
| `obstacle_rock.png` | chunky grey boulder seen from above, faceted low-poly look, light grey #A3A9B7 with darker facets |
| `obstacle_barrel.png` | red oil drum seen from directly above (circle top with rim rings), red #E4572E, yellow hazard symbol on the lid |
| `obstacle_cone.png` | orange traffic cone seen from directly above: square base, round top with a white stripe ring |
| `obstacle_oil.png` | dark glossy oil puddle splat, irregular round blob, near-black with subtle rainbow sheen, slightly see-through |

---

## 5. Pickups: 5 images

**Canvas:** 512 × 512. Round badge / token style, bold icon in the middle.

| File | Prompt (after the style block) |
|---|---|
| `pickup_coin.png` | shiny gold coin with a star in the centre, sunflower #FFC857 |
| `pickup_shield.png` | round sky-blue #5DADE2 badge with a cream shield icon |
| `pickup_repair.png` | round mint-green #7BD389 badge with a cream wrench or plus icon |
| `pickup_nitro.png` | round lilac #A29BFE badge with a cream lightning bolt icon |
| `pickup_magnet.png` | round coral #FF6B6B badge with a cream horseshoe magnet icon |

---

## 6. Ground tiles: 3 images

**Canvas:** 1024 × 1024. **Must tile seamlessly** (left edge matches right, top matches
bottom). Ask for a "seamless tileable texture". Keep it **low contrast and quiet**: cars
must stand out on top of it. No roads, no big objects, nothing with an obvious direction.

| File | Prompt |
|---|---|
| `ground_desert.png` | seamless tileable top-down desert sand texture, soft flat vector style, warm beige #EBC98F, gentle wavy dune ripples, tiny pebbles, low contrast |
| `ground_city.png` | seamless tileable top-down asphalt parking-lot texture, soft flat vector style, dark slate #4A4E69, subtle speckles, a few faint cracks and manhole covers, low contrast |
| `ground_snow.png` | seamless tileable top-down snow texture, soft flat vector style, very light blue-white #EEF4FA, soft drifts, a few icy patches, low contrast |

---

## 7. UI (optional, nice to have)

| File | Canvas | Prompt |
|---|---|---|
| `logo.png` | 1024 × 512 | game title logo text "CRASH ARENA", chunky rounded bold letters, sunflower yellow with ink outline, a small skid mark and spark accent, transparent background |
| `icon_heart.png` | 256 × 256 | flat coral heart icon, ink outline (HP) |
| `icon_coin.png` | 256 × 256 | same gold star coin as the pickup, smaller and simpler |
| `icon_pause.png` | 256 × 256 | cream pause symbol in a soft rounded square |
| `icon_drift.png` | 256 × 256 | cream icon of a car sliding sideways with curved skid lines |
| `icon_nitro.png` | 256 × 256 | cream flame / lightning icon |

**App icon and splash: skipped for now, as you said.**

---

## 8. Not needed (made in code)

Explosions, tyre smoke, skid marks, sparks, police light flashing, bomb fuse spark,
shield and magnet rings, screen shake. These are effects made in code, not images.

---

## 9. How to send them

One zip, with these folders and exactly these file names:

```
crash_arena_art.zip
  cars/      car_pebble_0.png … car_brick_3.png
  enemies/   enemy_chaser.png, enemy_police.png, enemy_truck.png, enemy_rammer.png, enemy_bomb.png
  obstacles/ obstacle_rock.png, obstacle_barrel.png, obstacle_cone.png, obstacle_oil.png
  pickups/   pickup_coin.png … pickup_magnet.png
  ground/    ground_desert.png, ground_city.png, ground_snow.png
  ui/        (optional) logo.png, icon_*.png
```

Bigger is fine; I scale everything down. When the zip arrives I will:
1. Cut out backgrounds if needed and trim the empty space.
2. Scale each image to the game's 2x/3x sizes and pack them into the atlas. The game code
   stays the same: only the atlas images change.
3. Fill anything missing or inconsistent with the current drawn-in-code art.
4. Note in `assets/images/CREDITS.md` which tool made the art. Check that tool's terms
   allow commercial use.
