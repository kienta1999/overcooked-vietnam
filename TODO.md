# TODO

## Needs a real machine
- Measure fps on a real GPU (all rendering so far was on a software renderer). Target: 1080p60.
- DualSense, Xbox pads, rumble and hot-plugging with 1–4 real controllers.
- Listen to the sound mix; every sound is synthesized.
- Playtest the star thresholds and patience in `data/balance.json` and `data/levels/`.

## Known gaps
- `cho_dem` is over the 300k triangle budget by the engine's primitive counter (about 620k with shadow passes).
- Level 2 (`xe_banh_mi`): the near counter partly hides players and the aisle is only two tiles deep.
- `sai_gon` sits right at the 300k triangle budget.
- `ga` (whole chicken) is the most toy-like food model.
- Bots have only been soaked with four players on levels 6–10.
- The first load of a level compiles shaders; no progress bar.
- Exe is unsigned, so Windows SmartScreen warns.

## Later
- Steam: app id, GodotSteam, achievements, Remote Play Together, store page (docs/PLAN.md section 13).
- macOS export, then PS5 (needs Sony approval and a porting partner).
