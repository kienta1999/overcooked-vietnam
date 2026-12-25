# Plan: one moving obstacle for Hà Nội, Hội An and Sài Gòn

Rules for all: one obstacle per level, always announced by sound and picture, never costs money or a life,
and gentler with one player. Everything else in the three levels (dishes, prices, order timing) stays.

## Layout characters

- `=` lane: floor that a train or scooter crosses. Walkable, no station.
- `-` water: not walkable, no station, no counter block drawn. Built as an invisible wall.

`LevelValidator.is_floor("=")` is true; `-` is neither floor nor station and is legal.

## Level data: `"hazard"` (absent = none)

```
ha_noi:  {"id": "train",   "first": 25, "every": 35, "warning": 3.0, "speed": 14, "length": 8}
sai_gon: {"id": "scooter", "first": 15, "every": 11, "warning": 1.5, "speed": 9,  "length": 1.8}
hoi_an:  {"id": "boat",    "rows": [2, 4], "dock": 4.0, "cross": 2.5}
```

With one player `every` is multiplied by 1.5. Read as `LevelConfig.hazard: Dictionary`.

## Draft layouts (the numbers of rows and columns are fixed, stations may move if the bots show a problem)

```
ha_noi                sai_gon               hoi_an
#nwryf==cCCsX#        #6oyhTCCTedqX#        #kdrC---xo5X#
P.....==.....R        P............G        P....---....S
G.1..T==T..2.R        P.1..TTTT..2.S        P.1..---..2.S
E....T==T....N        O............J        Y....---....S
S....T==T....V        ==============        P.3..---..4.V
E.3..T==T..4.V        G.3..TTTT..4.V        W...........V
W.....==.....T        W............V        #TUDD---DDTT#
#TUBDL==KKAqT#        #TUBBDDLKKsiT#
```

- Keep interactive stations out of the first and last spot of the near row (the HUD covers them).
- Hội An, row 5 is the bridge: plain `.` floor across the river. The left bank makes cơm gà, the right bank bánh xèo;
  herbs come from the left and both serving windows are on the right, so goods must cross.

## Train (Hà Nội)

- The lane is the two columns `==`, top to bottom. The train enters beyond the top edge, crosses at `speed`, leaves beyond the bottom edge.
- Warning: horn, crossing lights blink, HUD banner. Then the train. Players may stand on the lane until it hits.

## Scooters (Sài Gòn)

- One scooter per pass along the lane row, alternating direction. In the last 60 seconds every third pass is two scooters 2.5 tiles apart.
- Warning: horn, and a headlight glow on the lane at the side it comes from. The HUD banner appears only for the first two passes.
- The blackout event stays; the scooter's headlight is visible in the dark.

## Being hit (train and scooter)

- The player is thrown sideways off the lane (never into a station or wall), lies stunned for 1.0 s (no moving, no actions), then has 1.0 s in which nothing can hit them.
- What they carry is gone. A vessel comes back through the dirty return after `dirty_return` seconds, so none is ever lost.
- Rumble, `hit` sound, a small effect. Nothing on counters is touched. No money change.

## Boats (Hội An)

- Two boats, one per row in `rows`, start on opposite banks. A boat is a counter with one slot: put down and take as on `T`, plates included, and food can be put into a plate standing on it.
- Docked at the leftmost water column it is used from the left bank, at the rightmost from the right bank. It waits `dock` seconds, blinks for the last second, crosses in `cross` seconds. While crossing nothing can be put on or taken off.
- Boats never carry players.

## Interfaces between the two owners

CODE owner (`scripts/core`, `scripts/game`, `data/`, `tests/`, `scripts/ui/ui_hud.gd`, strings):

- `LaneHazard` (core, RefCounted, no nodes): `setup(cfg, lane_length, players)`, `tick(delta)`, `state` (`idle`, `warning`, `active`), `danger(offset_along_lane) -> bool`, positions and directions of what is on the lane. Signals `warned`, `started`, `finished`.
- `scripts/game/hazards.gd` moves the models, hits players and calls `environment.set_hazard(state, direction)` when the environment has that method.
- Bots never step on a lane during `warning` or `active`, and leave it at once when warned. They use the bridge and may ignore the boats.

ART owner (`scripts/visual`, `tools/art`, `tools/audio`, `assets`, `scripts/autoload/audio_manager.gd` only to register sounds):

- `Visuals.hazard(kind: StringName, variant: int = 0) -> Node3D`: `&"train"`, `&"scooter"` (at least 4 variants of rider, helmet and cargo), `&"boat"` (with a `Top` marker for the item). Origin on the floor at the middle, front towards +Z, length as in the level data (boat fits one tile).
- `Visuals.environment(level)` draws `=` as rails set into the floor when `level.hazard.id` is `train`, as a street strip with worn markings when it is `scooter`; `-` as flowing river with stone edges, joining the river behind the kitchen; the bridge row as a small wooden bridge. No kitchen floor, counter or prop may stand in a lane or in its continuation outside the kitchen, so the train and scooters come from off screen.
- `environment.set_hazard(state: StringName, direction: int)`: crossing lights and barriers for the train, headlight glow for the scooter.
- `CharacterVisual.play_hit(seconds)`: falls, stars around the head, gets up.
- Sounds: `train_horn`, `train_pass`, `scooter_horn`, `scooter_pass`, `hit`, `boat_dock`.

Each side must run without the other: check with `has_method` and `AudioManager` ignoring unknown names.

## Checks

- Unit tests for the lane timing, danger zone, being hit (vessel returns, stun ends, no double hit), boat docking and use, new layout characters.
- Bots with 1, 2 and 4 players finish the three levels without stalling; report money against the star thresholds.
- Triangles of the three levels stay under 300k.
