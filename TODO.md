# TODO

## Needs a real machine
- Measure fps on a real GPU (all rendering so far was on a software renderer). Target: 1080p60.
- DualSense, Xbox pads, rumble and hot-plugging with 1–4 real controllers.
- Listen to the sound mix; every sound is synthesized.
- Playtest the star thresholds and patience in `data/balance.json` and `data/levels/`.

## Known gaps
- `cho_dem` is over the 300k triangle budget by the engine's primitive counter (about 620k with shadow passes).
- Level 2 (`xe_banh_mi`): the near counter partly hides players and the aisle is only two tiles deep.
- `ga` (whole chicken) is the most toy-like food model.
- Bots never use the boats in Hội An and dodge every train and scooter, so how fair those are needs human players.
- The Chinese, Japanese, Korean and Thai texts need a native reader.
- The first load of a level compiles shaders; no progress bar.
- Exe is unsigned, so Windows SmartScreen warns.
- With every counter full of ingredients, a cook alone holding an empty or dirty vessel has nowhere to put it. Swapping with what is on the counter would solve it.
- After heavy sabotage bots can wait on each other for minutes (two filters full of abandoned cups; all four plates in hand). Players do not see bots.

## Later
- Steam: app id, GodotSteam, achievements, Remote Play Together, store page (docs/PLAN.md section 13).
- macOS export, then PS5 (needs Sony approval and a porting partner).
