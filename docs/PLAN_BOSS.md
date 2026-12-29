# Plan: the boss level, Chằn Tinh

Level 11, `chan_tinh`, the last one. Chằn Tinh, the ogre of the folk tale Thạch Sanh, has smelled the food and sits down behind the kitchen. Feed it every
dish it wants before the time runs out and it is full: won. It wants the dishes of the earlier levels, and it calls up the obstacles of the earlier levels.

Three owners work in parallel: CODE, LOOK, UI (end of this file). `data/levels/chan_tinh.json`, `LevelConfig.boss`, `LevelConfig.boss_seat()` and the camera that
keeps the boss in the picture (`KitchenCamera.setup(tiles, seat)`) are already there. The level is not in `data/levels/index.json` yet: CODE and UI both add
`"chan_tinh"` as the last entry, the very same line, so that the merge is clean.

## Rules

- **Goal.** `need[players - 1]` dishes. Every dish served from a ticket counts one. All fed: the level ends at once, won. Time over first: lost, 0 stars.
  One person with two cooks counts as one player, as everywhere.
- **Orders.** No arrival clock: there are always `open[players - 1]` tickets as long as enough dishes are left (`served + open tickets <= need`). A new ticket comes 1 s after
  one leaves. The first tickets come one per second. Patience, prices, tips and the combo stay as they are; `solo_patience` too.
- **An order that runs out** costs money as today and does not count as fed: another ticket of the same course takes its place. The ogre gets angry: its next attack is
  `breath`, warned 1 s later (unless something is already running or warned; then right after it). At most one such breath is waiting.
- **Three courses.** The first `share` of the dishes come from the first course and so on (rounded so that they add up to `need`). The course of a ticket is decided when it is
  created. The ogre moves to the next course (mood, attacks) when the dishes **fed** reach the share. Then: a roar, a banner, and no attack for 5 s. What was already warned is carried out.
  1. The neighbourhood: phở, bánh mì. Slams, a leaking roof, scooters.
  2. The north: full phở, bún chả. The train, slams, blackouts, rain.
  3. The south: cơm tấm, and some of everything. Fire, and all of the above.
- **Attacks.** One conductor, one attack at a time, so the obstacles never pile up by chance. The first comes at `first_attack` s, the next `gap` s after the last one was
  **over**, times `solo_gap` with one player. The list of the course is played in order, round and round. No random choice of the kind. No attack is warned in the last 3 s before the end.
  - `slam`: the fist comes down on the floor. `slams` spots (never more than there are players), each on the tile where a cook stands when it is warned. The cook being played in a duo, never the resting one.
    A red ring shows the spot for `slam_warning` (2.0 s, later 1.7 s and 1.4 s; changed after the playtest), then the fist lands: every cook within 1.1 m of the middle is knocked out exactly as by a train (`Player.knock_out`, the vessel comes back dirty,
    the extinguisher goes home, grace afterwards), landing on the nearest free floor tile outside the ring that is not on a closed lane. Food on the floor inside the ring is gone. Counters and what is on them are never harmed.
  - `leak` (14 s) and `blackout` (8 s): the same events as in level 5, warned 2 s before.
  - `train`: one pass, as in Hà Nội. `scooter`: one pass of two scooters side by side, one on each rail, as in Sài Gòn. Both on the lane, with the numbers in `hazard.passes`. Directions as today.
  - `breath`: the ogre breathes in, a fire mark stands over the targets for 2.5 s, then they burn (`Fires.ignite`). One station in course 1 and 2, two in course 3 with two or more players.
    Targets: a station that can burn, does not burn, is not next to another target, and (if there are others) is not a heater with food on it. Skipped, not queued, when 3 or more stations burn.
- **The end.** Won or lost, the phase is `DONE` at once: cooks stand still, the clock stops, nothing hurts any more. `finished` is emitted 2.5 s later, so that the end can be seen: the ogre rubs its belly and falls asleep, or bangs the counter. In all other levels `finished` comes at once as today.
- **Stars.** Not by money. Won with at least `star_left[players - 1][i]` seconds left gives star `i + 1`; so any win is one star. Money is counted and shown as usual, and saved as the record.
- `result()` also has `"boss": {"fed": int, "need": int, "left": float, "star_left": [int, int, int], "won": bool}`; the key is missing on other levels. `thresholds` stays an array of three ints (star_left there).

## Interfaces

- `scripts/core/boss_fight.gd`, `class_name BossFight extends RefCounted`: pure rules, no nodes. `need`, `fed`, `course` (0..2), `starts: Array[int]` (dishes fed at which each course begins, `[0, a, b]`),
  `open`, `attack: StringName` (`&""` or the one warned or running), `won`, `stars(left: float) -> int`, signals `course_changed(course)`, `warned(attack)`, `struck(attack)`, `over(attack)`.
- `scripts/game/boss.gd`, `class_name Boss extends Node3D`: `GameSession.boss`, null on other levels; `fight: BossFight`, `marks: Array[Dictionary]` (`{"at": Vector3, "left": float}` of the slams coming),
  `danger(pos: Vector3, margin := 0.0) -> bool`.
- HUD signals stay `session.event_warning(id)` and `session.event_changed(id, active)`. New ids: `&"slam"` (warning, then active for 0.6 s), `&"breath"` (warning only, then the known `&"fire"`), `&"angry"` (active for 2.5 s), `&"course"` (active for 2.5 s).
  `leak`, `blackout`, `train`, `scooter` as today, with a banner every time.
- Sounds through `session.sound`: `ogre_roar` (new course), `ogre_growl` (each warning), `ogre_eat` (each dish), `ogre_angry`, `slam`, `ogre_breath`, `ogre_full` (won), `ogre_sad` (lost).
- Look, through a small adapter `scripts/game/boss_art.gd` written like `fire_art.gd` (uses `Visuals` when it has the function, plain stubs until the merge):
  - `Visuals.ogre() -> Node3D`: origin on the floor at `boss_seat()`, faces +Z. `set_course(i: int)`, `set_hunger(h: float)` (0 full, 1 starving, eased inside), `play(act: StringName, seconds: float)` with
    `&"slam"`, `&"breath"`, `&"call"` (points and shouts: leak, blackout, train, scooter), `&"roar"`, `&"angry"`, `&"eat"`, `&"full"`, `&"lost"`; `seconds` is the length of the warning, the blow falls at its end. `mouth() -> Vector3`, global.
  - `Visuals.ogre_fist() -> Node3D`: origin where the knuckles touch the floor; `strike(warning: float)` shows a growing shadow, comes down exactly at the end of the warning, stays 0.35 s, goes up and frees itself.
  - `Visuals.danger_mark(kind: StringName, radius: float) -> Node3D`: `&"slam"` a ring on the floor, `&"breath"` a flame sign that floats over a station; `set_progress(t: float)` 0..1.
  - Each served dish flies from the window into the mouth in 0.5 s (`Visuals.dish`), then `play(&"eat", 0.6)`.
- `BotDirector`: `pause: float = 0.0` (a bot stands still this long after each finished step of its job) and `dodges: bool = true` (false: bots do not run from marks). They are for playtests only.

## Owners

### CODE: `scripts/core`, `scripts/game` (not `kitchen_camera.gd`), `data/balance.json`, `data/levels`, `tests/` (not `tests/ui`), `tools/money.gd`, `tools/movie.gd`, `tools/shot.gd`

- Rules and interfaces above. `OrderQueue`, `LaneHazard`, `Hazards`, `LevelEvents` get the smallest addition that lets the boss call them (`"called": true` in the hazard: no timetable of its own); the other ten levels must behave exactly as before.
  `first`, `every`, `warning`, `speed`, `length` in this level's `hazard` are only there so that today's code loads it; remove what is not needed.
- `LevelValidator`: checks for `boss` (three courses, shares sum to 1, four entries in `need`, `open`, `star_left`, known attacks, every dish of a course in `weights`, a lane if a course has train or scooter, a stand `M`, four `~` or more if a course has leak).
- Bots run off a slam ring in time (like `_flee`), and do not walk into one. They fight fires as today. No job may get stuck.
- `tools/money.gd`: on a boss level print fed/need, time left, stars, and take optional `pause=<s>` and `nododge`.
- `tests/test_boss.gd` (in pure rules where possible): number of tickets, course of each ticket, an expired one is replaced, never more tickets than needed, win at the last dish, loss at the end, stars at the exact seconds, order and timing of attacks, solo gap,
  the anger, the pause at a new course, slam hits inside and not outside, vessel and extinguisher after a hit, a duo, ring on a cook at the lane, breath targets, nothing after the end, `finished` 2.5 s later and exactly once, other levels have no boss.
  `tests/test_soak_11_chan_tinh.gd` with 4 bots and `..._small.gd` with 1 and 2: won, no vessel lost, nobody stuck for 40 s. `test_star_table` leaves boss levels out.
- **Playtest and numbers.** When everything works, measure with seeds 11, 23, 37, 41, 53 and 1, 2, 3 and 4 bots: normal (`pause=0`), slow (`pause=0.7`) and clumsy (`pause=0.7 nododge`). Then set `need`, `gap` and `star_left`. Targets, for every number of players:
  - normal bots win all five runs, with 15 % to 35 % of the time left;
  - slow bots win about half of theirs, and never have less than 75 % of the dishes when they lose;
  - 2 stars: about the middle of what normal bots have left. 3 stars: a little more than the best of the five normal runs, so it takes a team that is better than bots. Multiples of 5 s, at least 15 s apart.
  - each kind of attack comes at least once in a normal run. Report the table: fed/need, time left, hits taken, fires, stars, before and after the tuning.

### LOOK: `scripts/visual`, `scripts/game/kitchen_camera.gd`, `tools/art`, `tools/audio`, `assets` (not `assets/fonts`, `assets/ui`), `scripts/autoload/audio_manager.gd`, `music_for` and `FX_NAMES` in `scripts/autoload/game.gd`

- **The ogre.** Big, funny and a little scary, never gory: children play this. A Vietnamese tale figure, not a western troll and not a fanged demon: round green-brown head about 3 m high, bushy black brows and topknot, big nose, two short tusks up from the lower jaw,
  gold earrings, a red loincloth sash over one shoulder, a napkin round the neck. Seen from the chest up behind the back row of counters, both huge hands on the wall. It must read at a glance from the game camera, under the night light too.
  Same flat toon style as the cooks, and seen as their big brother: same eyes, same outline. No resemblance to the monsters of Overcooked.
  Moving parts as in the cooks (jaw, brows, eyes, arms), animated in code: breathing, eyes that follow the cook who carries a dish, drooling when hungry, cheeks and belly rounder as it fills up (`set_hunger`), redder each course.
- Fist, marks, breath (a stream of fire from the mouth to the target that ends as the target lights up), a short camera shake at a slam (0.12 m, 0.25 s, only the picture moves).
- **The place.** `THEMES.chan_tinh` and its surroundings: a village feast ground at night in front of an old shrine at the edge of the forest; banyan tree with hanging roots, stone steps, paper lanterns, torches, full moon, mist. The two food carts and tables around the kitchen as in the other levels. Night, but the food must be as easy to read as in the night market.
  Rails and signals from `HazardVisuals` as in Hà Nội; `leak` and `blackout` must work here (`_leak(level)`). Nothing may stand between the camera and the ogre; the middle of its face is about at `boss_seat()` + 2 m.
- Sounds of the list above in `tools/audio/synth.py` (own random generator, the other files stay byte-identical), and a music track `boss` in the style of the others: faster, đàn and drums, with the same `urgent` treatment. `music_for("chan_tinh")` gives it.
- `tools/art/preview_ogre.gd/.tscn`: every act and course as pictures. `tests/test_ogre.gd`: every function of the interface exists, acts end by themselves, the fist lands at the right moment and frees itself, no more than 40 new draw calls.

### UI: `scripts/ui`, `tests/ui`, `tests/fakes`, `data/i18n/strings.csv`, `assets/fonts`, `assets/ui`, `scripts/autoload/save_manager.gd`

- **Boss bar**, only when `session.boss` is there: top right (x 1300 to 1862, y 34 to 118 at 1920x1080), the ogre's face, a bar that fills with each dish, two notches where the courses change, `12 / 16`. The face looks hungrier or fuller, shakes when angry. Tickets reach to x 1265 at most.
  The warning banner sits right under the bar on this level and must not cover the ogre's face (the head begins at about y 250, x 1100 to 1600); a second banner at the same time goes to the left, under the tickets.
- Banners for the new ids. Colours as for the other warnings. A warning goes away when its attack is active.
- **Results** of a boss level: title and rows change (won or lost, `12 / 16` fed, time left, tips), under the stars the seconds (`0:25`) instead of the money.
- **Map**: a signpost `SELECT_FINALE` before the card, a card that looks like the end of the street (dark, the ogre's eyes over it), the picture in `ui_street.gd`, the strip with 11 dots under any screen width. Dishes on the card: only the fullest of each family, as today.
- **How to play** stays as it is. `ui_loading.gd`: on this level always `TIP_BOSS`.
- Level select, lobby, pause, results: check everything that counts on ten levels.
- Tests for all of it with a staged boss in `tests/fakes`; `tests/ui/shots.gd` gets the part `boss`.

| key | vi | en | zh | ja | ko | th |
|---|---|---|---|---|---|---|
| LEVEL_CHAN_TINH | Chằn Tinh đòi ăn | The Hungry Ogre | 饥饿的妖怪 | はらぺこ大鬼 | 배고픈 도깨비 | ยักษ์หิวโซ |
| SELECT_FINALE | Trận cuối | The last feast | 最后的盛宴 | 最後の宴 | 마지막 잔치 | งานเลี้ยงสุดท้าย |
| EVENT_SLAM_WARN | Nó sắp đập, né ra! | It's going to slam! Move! | 它要砸下来了，快躲！ | たたきつけがくる！よけて！ | 내리쳐요, 피하세요! | มันจะทุบแล้ว หลบเร็ว! |
| EVENT_BREATH_WARN | Nó sắp phun lửa! | It's going to breathe fire! | 它要喷火了！ | 火をふくぞ！ | 불을 뿜으려고 해요! | มันจะพ่นไฟแล้ว! |
| EVENT_ANGRY_ON | Đói quá, nó nổi giận! | So hungry it's angry! | 它饿得发火了！ | 腹ペコで怒った！ | 배고파서 화났어요! | มันหิวจนโมโหแล้ว! |
| EVENT_COURSE_ON | Chưa no! Món tiếp theo! | Still hungry! Next course! | 还没饱！下一道！ | まだ足りない！次の料理！ | 아직 배고파요! 다음 요리! | ยังไม่อิ่ม! จานต่อไป! |
| RESULT_BOSS_WIN | Chằn Tinh no rồi! | The ogre is full! | 妖怪吃饱了！ | 大鬼は満腹！ | 도깨비가 배불러요! | ยักษ์อิ่มแล้ว! |
| RESULT_BOSS_LOSE | Chằn Tinh còn đói! | The ogre is still hungry! | 妖怪还没吃饱！ | 大鬼はまだ腹ペコ！ | 도깨비가 아직 배고파요! | ยักษ์ยังหิวอยู่! |
| RESULT_FED | Món đã cho ăn | Dishes fed | 喂了几道菜 | 食べさせた料理 | 먹인 요리 | จานที่ป้อนแล้ว |
| RESULT_LEFT | Thời gian còn lại | Time left | 剩余时间 | 残り時間 | 남은 시간 | เวลาที่เหลือ |
| TIP_BOSS | Thấy vòng đỏ thì chạy. Cho Chằn Tinh ăn đủ món trước khi hết giờ. | See a red ring? Run. Feed the ogre every dish before time runs out. | 看到红圈就跑！在时间结束前喂饱妖怪。 | 赤い輪が出たら逃げろ！時間切れの前に大鬼を満腹に。 | 빨간 원이 보이면 도망치세요! 시간 안에 도깨비를 배불리 먹이세요. | เห็นวงแดงให้รีบหนี! ป้อนยักษ์ให้อิ่มก่อนหมดเวลา |

After the strings: rerun the font subset (`python3 tools/fonts/subset.py <empty work dir>`), import, run `tests/ui`.

## For all

- Typed GDScript, warnings as errors, comments only where the code cannot say it. Read `docs/CONTRACT.md`, `docs/DECISIONS.md` and this file first. No name of a tool or model in files or commit messages.
- `source tools/env.sh` and `gd_render` for pictures; look at every picture you make. Split long test runs, at most two processes at a time: three agents share 4 cores.
- Test one file: `godot --headless -s addons/gut/gut_cmdln.gd -gexit -gtest=res://tests/<file>.gd`; UI: `-gdir=res://tests/ui`. No SCRIPT ERROR, no "did not assert".
- Commit on your own branch, small commits. Do not push, do not merge.
