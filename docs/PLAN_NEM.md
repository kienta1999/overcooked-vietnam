# Plan: throwing ingredients

Hold the work button (Square / X / K / E) with an ingredient in hand to aim, let go to throw.
No new button: today that button does nothing while the hands are full.

## Rules

- Only an `ItemState` can be thrown (raw, chopped, cooked, burnt, a finished roll). Bowls, plates and cups never:
  finished dishes are still carried.
- Aiming starts on a fresh press while an ingredient is held and the player is not stunned. A button still held from
  chopping does not start it. While aiming the cook stands still, keeps turning with the stick, and cannot dash.
  Letting go throws. Pressing grab while aiming cancels the aim and does what grab normally does (place). Losing the item, being
  knocked out, or the level ending cancels it.
- The item flies straight along `facing`, `throw_speed` 11 m/s, at most `throw_range` 5.5 m, never through the rules below:

  Flight solver, `static ThrowSolver.solve(session, from: Vector3, dir: Vector3, item: ItemState, start: float) -> Dictionary`
  returning `{kind, distance, at: Vector3, station}` with kind `&"station"`, `&"floor"`, `&"lost"` (water) or `&"none"`:
  1. Walk the ray from `start` in steps of 0.05 m up to the range, looking up the tile under each point.
  2. A station tile whose centre is at least `throw_min` (1.5 m) from `from`: if `station.can_receive(item)`, land on it
     (`at` = station centre, `distance` = where the ray entered the tile + 0.3). Otherwise keep flying over it.
  3. Remember the last point that is floor, lane `=` or water `-`.
  4. Leaving the map or reaching the range ends the walk: land on the remembered point (`lost` over water). For floor, keep
     0.25 m clear of a neighbouring station so the item never lies inside a counter.
  5. A floor landing nearer than 1.0 m is `none`: the throw is refused with the deny sound and the item stays in hand.
- The solver runs again every tick from the distance flown, so a counter that filled up meanwhile is simply flown over.
- Catching: another player with empty hands, not stunned, within 0.75 m (flat distance) of the flying item catches it, at any
  height. Never the thrower. Someone with full hands is flown over.
- Aim help: on release, when a player who could catch is within the range and within 14 degrees of `facing`, the throw goes straight
  at them. Otherwise, when the centre of a non-counter station that can receive the item (board, stove, mat, a dish) and is
  at least `throw_min` away lies within 10 degrees, straight at that. The preview uses the same direction as the throw will.
- Receiving on a station (`Station.can_receive(item)` / `receive(item)`), used by `on_grab` too so there is one set of rules:
  - empty station: `can_accept(item)` (counters, boards, stoves, docked boats);
  - a clean dish standing on it that `book.can_add` accepts: the item goes into the dish;
  - rolling mat: as when put down by hand; trash: the item is gone (sound and puff as today);
  - crates, stacks, stocks, sinks, coffee filters, serving windows, dirty return: never.
- On the floor: `LooseItem`. Picked up with grab and empty hands, when within 1.0 m in the usual cone (or 0.45 m in any direction)
  and nearer than the targeted station. It gets a ring in the player's colour like a targeted station. Items do not block anyone.
  At most `loose_max` 10 lie around; the oldest goes with a puff.
- Water: splash, gone. Lane: an item on the floor of a lane is run over (puff, gone) when the train or scooter reaches it.
  An item in the air is never hit: throwing over a passing train is allowed and must look right, so the arc
  is high enough on lane levels (`Hazards` present: peak above the train roof when the path crosses the lane; measure the model).
- Nothing thrown costs money. A level that ends mid flight just freezes the item.
- Same for every level; no level data changes.

## Who owns what

CODE owner: `scripts/core`, `scripts/game`, `data/balance.json`, `tests/`, `tools/movie.gd`.

- `scripts/game/throw_solver.gd`, `scripts/game/flying_item.gd` (`FlyingItem extends Node3D`: item, from, dir, thrower, flown, visual spinning gently),
  `scripts/game/loose_item.gd` (`LooseItem extends Node3D`: item, visual, ring), all ticked by `GameSession.step` in a fixed order after the
  players and before the hazards. `GameSession.flying`, `GameSession.loose` arrays.
- `Player`: `aiming: bool`, `aim_direction()`, `loose_target: LooseItem`. Calls when present (`has_method`): `visual.set_aiming(on)`, `visual.play_throw()`,
  `visual.play_catch()`. Rumble 0.1 s for whoever catches.
- Numbers in `data/balance.json`: `throw_speed` 11, `throw_range` 5.5, `throw_min` 1.5, `catch_radius` 0.75, `loose_max` 10.
- Sounds by name: `throw`, `catch`, `land` (floor), `splash_in` (water); a station landing uses `place`. Missing sounds are ignored by AudioManager.
- Preview while aiming: `Visuals.throw_marker(color) -> Node3D` when `Visuals` has it, with `show_path(from, to, kind)` and `hide_path()`.
  Until the LOOK branch is merged use a stub in `scripts/game/throw_art.gd`, written like `hazard_art.gd`.
- Bots: a bot that holds an ingredient and is told to put it on a station (not trash) throws it instead when, from where it stands, the solver
  with the direction to that station lands on exactly that station, the station is at least 3 m away, and no player stands in
  the way who would catch it. It stops, turns, holds the button 0.25 s and lets go. While its item flies it waits; the job must not
  forget the item (`_release` and `_station_of` treat a flying item as still ours). When the item ends up anywhere else the job forgets it
  and starts that part again. A bot that catches something it does not want puts it down like any unwanted item.
  `BotDirector.throws: bool = true` switches it off. Bots also pick up a loose item that lies within reach when they have no job.
- `tools/money.gd` must keep working. Do not change star thresholds; report the money.

LOOK owner: `scripts/visual`, `scripts/ui`, `tools/audio`, `assets/audio`, `data/i18n/strings.csv`, `assets/fonts/intl`, `scripts/autoload/audio_manager.gd` only if needed.

- `Visuals.throw_marker(color: Color) -> Node3D`: `show_path(from: Vector3, to: Vector3, kind: StringName)` draws a dotted arc of
  8 to 12 small discs from hand height to the landing point and a ring there; kinds `&"floor"`, `&"station"` (ring at the height of `to`), `&"player"`, `&"lost"`
  (red ring with a cross), `&"none"` (nothing but a small red cross in front of the cook). `hide_path()`. Meshes made once, no allocation per frame,
  readable on light tiles, at night and in the blackout (unshaded, outlined). Optional third state: the dots run along the arc.
- `CharacterVisual.set_aiming(on)`: leans back, the arm with the item drawn back beside the head (move `hand` too, smoothly, and give it back afterwards). `play_throw()`: quick
  swing forward, 0.25 s. `play_catch()`: both arms up and a small hop, 0.25 s. Must not fight with dash, hit, cheer, carrying.
- `FxVisuals`: `&"land"` (small dust ring), `&"catch"` (few short lines). Reuse `&"splash"` for water.
- Sounds in `tools/audio/synth.py`: `throw` (3 variants, short airy whoosh with a tiny grunt-free pop), `catch` (2, soft slap),
  `land` (3, small thud), `splash_in` (2, plop). Only the new files may change; use `own_rng` so the others stay byte-identical.
- How to play: a sixth row under CTRL_WORK, new key `CTRL_THROW`, same glyph as the work button. Tighten the rows so the six fit above HOWTO_HEAD.
  `CTRL_WORK` stays. A fourth loading tip `TIP_4`; `ui_loading.gd` picks among four.

| key | vi | en | zh | ja | ko | th |
|---|---|---|---|---|---|---|
| CTRL_THROW | Cầm nguyên liệu: giữ để ngắm, thả để ném | Holding food: hold to aim, let go to throw | 手持食材：长按瞄准，松开投掷 | 食材を持って長押しで狙い、離して投げる | 재료를 들고 길게 눌러 조준, 떼면 던지기 | ถือวัตถุดิบ: กดค้างเพื่อเล็ง ปล่อยเพื่อโยน |
| TIP_4 | Ném nguyên liệu cho bạn đang tay không, bạn ấy sẽ tự bắt. | Throw food to a friend with empty hands and they catch it. | 把食材扔给空着手的伙伴，对方会自动接住。 | 手ぶらの仲間に食材を投げると、キャッチしてくれるよ。 | 빈손인 친구에게 재료를 던지면 알아서 받아요. | โยนวัตถุดิบให้เพื่อนที่มือว่าง เพื่อนจะรับเอง |

  After the strings: rerun `python3 tools/fonts/subset.py <empty work dir>`, import, and run `tests/ui`.

## Checks

- Unit tests: solver on Hà Nội (over the rails onto the far counter), Hội An (from bank to bank, short throw is lost), a closed board flown over, `none` in front of a wall;
  aim starts only on a fresh press; grab cancels; dish cannot be thrown; catch; not caught with full hands; into a pan, a board, a dish, a mat; loose item picked up, run over, capped; stun cancels aiming.
- Existing tests all pass; soaks: no job stuck for 40 s, no vessel lost, at least one star.
- Pictures: aim preview, item in flight, catch, on Hà Nội, Hội An and Sài Gòn; how-to page in vi, th and ja.

## Changed after the playtest

- Nobody catches from beside or behind the thrower (`ThrowSolver.CATCH_AHEAD`), and a cook who is chopping, washing or rolling does not catch.
- The aim help only turns to a friend or station the item would really get to. The preview marks whoever is going to catch, aimed at or not.
- When the target fills up mid flight and nothing lies behind it, the item bounces back to the last free floor.
- A throw never goes into a finished dish that is on order, nor onto a mat being rolled. Aiming over the bin shows the "lost" mark.
