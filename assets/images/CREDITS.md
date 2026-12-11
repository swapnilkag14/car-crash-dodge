# Image credits

| Files | Source |
|---|---|
| `art_src/**` (cars, enemies, obstacles, pickups, ground tiles) and `assets/images/ui/*` (logo, icons) | Made by the developer with an AI image generator, from the prompts in `docs/ART_PROMPTS.md`. Check that the generator's terms allow commercial use before release. |
| `atlas_2x.png`, `atlas_3x.png`, `atlas.json`, `ground_*_2x/3x.png` | Built from `art_src/` by `tool/art/generate_art_test.dart` (scaled, trimmed and packed; police light and bomb spark frames added in code). |
| Vector fallback art in `tool/art/*.dart` | Drawn in code for this project; used only for sprites missing from `art_src/`. |

Regenerate the atlas after changing anything in `art_src/`:

```
flutter test tool/art/generate_art_test.dart
```
