# Plan: fire and the extinguisher

Food forgotten on a stove already burns. Now it also sets the stove on fire, the fire spreads along the counters, and one
extinguisher per level puts it out. No new button: with the extinguisher in hand, hold the work button (Square / X / K / E) to spray.

## Rules

- **Where.** Only on levels that have an extinguisher stand (`M` in the layout): levels 2 to 10. `pho_sang` has none and keeps today's rules:
  food burns, nothing catches fire.
- **Start.** Burnt food left on a heater for `fire_after` 5 s more sets that heater on fire. The clock stands still in a blackout, like cooking.
  Taking the food off stops it. During those 5 s the station shows the burnt icon and a filling red bar, smokes twice as often and repeats
  `burn_warning`.
- **Spread.** Each burning station, every `fire_spread` 7 s (x `fire_solo_spread` 1.5 with one player), sets one neighbour on fire: directly next to it
  (left, right, up, down; never diagonal), that can burn and is not safe or burning. No random numbers: the first one in a fixed order.
  Fire keeps going in a blackout. Never more than `fire_max` 10 stations at once.
- **What can burn** (`Station.can_burn()`): heaters, counters `T`, boards, whisk stand, rolling mat, coffee filters, crates, vessel stacks, broth and
  sauce stocks. **Never**: serving window, sink, dirty return, bin, the stand `M`, boats, `#` corners. So orders can always be served.
- **A burning station cannot be used**: grab is refused (deny), work does nothing, throws fly over it, cooking and dripping stop, no throw aim help toward it.
  One exception: an extinguisher standing on a burning counter can always be taken.
- **What stood on it**, at the moment it catches fire:
  - an ingredient becomes burnt (`heat = BURNT`); a finished roll is gone;
  - what lay on a rolling mat is gone;
  - a vessel with food loses the food and becomes dirty; on levels with endless vessels (`level.dishes` empty) it stays clean. An empty or dirty vessel stays as it is;
  - the extinguisher is unharmed.
  No vessel is ever lost. Nobody is hurt by fire, and it never blocks the floor.
- **Extinguisher.** One per level, starts on its stand. It is a thing in the hand like any other (`Extinguisher extends RefCounted`): grab takes it, grab puts it back on
  the stand or on any free counter or docked boat. It cannot be thrown, binned or put anywhere else. The stand takes nothing but the extinguisher, so there is
  always a place for it. A cook hit by a train or scooter while carrying it drops it: it is back on the stand at once, with a puff.
- **Spraying.** Hold work with it in hand. Walking and turning stay as they are, no dash while spraying. Every burning station whose centre is within `spray_range` 2.4 m and
  `spray_angle` 40 degrees either side of `facing` is sprayed. After `fire_out` 1.5 s of spray (not necessarily in one go) the fire is out, with a puff of steam. Not sprayed, a fire recovers at half that speed.
  Never runs empty. Works during a blackout. Two sprayers cannot happen: there is one extinguisher.
- **After.** A station that was put out cannot catch fire again for `fire_safe` 5 s. The burnt food is still on it and must go to the bin; it does not light the
  stove again by itself (changed while merging: 5 s were not enough to carry the extinguisher back first). Fire from next door still can.
- **No money is lost** by a fire, apart from the orders missed. A level that ends in flames ends as usual.
- **Banner.** `event_changed(&"fire", true)` when the first station burns, `(&"fire", false)` when the last one is out. `environment.set_event` is not called for it.

## Layouts

`M` replaces one tile; everything else stays:

| level | old last row | new last row |
|---|---|---|
| xe_banh_mi | `#KKLsiTDDTT#` | `#KKLsiTDMTT#` |
| cho_dem | `#UBBTTT..TDDTPP#` | `#UBBMTT..TDDTPP#` |
| pho_den_long | `#UTBBTTTDDTTT#` | `#UTBBTMTDDTTT#` |
| mua_mua | `#UXBBDDLKKtosiT#` | `#UXBBDMLKKtosiT#` |
| ha_noi | `#TUBDL==KKAqT#` | `#MUBDL==KKAqT#` |
| hue | `#UTBBTTTDDTT#` | `#UTBBTMTDDTT#` |
| da_nang | `#UTBBTTTLLTT#` | `#UTBBTMTLLTT#` |
| hoi_an | `#TUDD---DDTT#` | `#TUDM---DDTT#` |
| sai_gon | `#TUBBDDLKKsiT#` | `#TUBBDMLKKsiT#` |

## Who owns what

### CODE owner: `scripts/core`, `scripts/game`, `data/balance.json`, `data/levels`, `tests/` (not `tests/ui`), `tools/movie.gd`

- `scripts/core/extinguisher.gd`: `class_name Extinguisher extends RefCounted`, nothing in it but a doc comment (and `key()` returning `"extinguisher"`).
- `scripts/game/fires.gd`: `class_name Fires extends RefCounted`, `GameSession.fires`, null on levels without a stand. It holds all fire state and rules:
  `ignite(station: Station)`, `tick(delta)`, `spray(player: Player, delta: float) -> bool` (something was hit), `is_burning(station) -> bool`, `count() -> int`,
  `strength(station) -> float` (1 = full, 0 = out). `Station.burning: bool` mirrors it for quick checks.
  Tick order in `GameSession.step`: players (they call `spray`), flying items, events, hazards, stations, **fires**, returns, orders.
- Put the "burning station cannot be used" rule in as few places as possible: `Player._grab`, `Player._interact`, `Station.can_receive`, and the loop that ticks the stations.
  Do not sprinkle checks over the station classes. What happens to the held thing is one method, `Station.scorch()`, overridden only where needed (mat).
- `StandStation` (`scripts/game/stations/stand_station.gd`), code `M`, starts with the extinguisher on it. `LevelValidator.STATION_CHARS` gets `M`; more than one `M` in a level is an error.
  `Station.on_grab`, `visual_key`, `make_visual` learn about `Extinguisher`; check every cast to `DishState` / `ItemState` in `on_grab`, `take`, `place`,
  `_grab_with_dish`, boat, bin, stack, serve, stock, phin, return, sink with an extinguisher in hand: refused, no error.
- `Player.action` is `&"spray"` while spraying (so `visual.set_action(&"spray")`), and `can_catch()` is already false because the hands are full.
- `Hazards._hit`: a lost `Extinguisher` goes back to the stand.
- Art through `scripts/game/fire_art.gd`, written like `throw_art.gd`: uses `Visuals.fire()`, `Visuals.extinguisher()`, `Visuals.spray()` when `Visuals` has them, and plain stubs until the LOOK branch is merged.
  Flames are a child of the station at its `Top` height; the spray is a child of the player's `visual`, made once.
- Sounds through `session.sound`: `fire_start` (each station that catches fire), `fire_loop` (one for the whole kitchen, every 1.0 s while anything burns, at the oldest fire), `spray` (every 0.25 s while spraying), `fire_out`.
- `session.effect(&"fire_out", ...)` when a fire is put out, through `FireArt` so it is only asked for when it exists.
- Rumble: 0.15 s light for everyone when a new fire starts, very light while spraying.
- **Bots.**
  - While something burns, one bot is the firefighter: chosen once (nearest to the extinguisher, empty hands preferred), and stays it until all fires are out and the extinguisher is back on the stand.
    It puts down what it holds (free counter; an ingredient into the bin when no counter is free), fetches the extinguisher, walks to a floor tile from where the nearest fire is within 2.0 m, turns to it and holds work. Then the next fire. Then back to the stand. Its cooking job is given up for others to take.
  - The others never choose a burning station (`_free`, `_abandoned`, claims on one are dropped and chosen again) and wait when there is no other.
  - In a game with humans and bots, or when a human holds the extinguisher, no bot is chosen.
  - `BotDirector` with fires must not raise `longest_stall` for the firefighter.
- Numbers in `data/balance.json`: `fire_after` 5, `fire_spread` 7, `fire_solo_spread` 1.5, `fire_max` 10, `fire_out` 1.5, `fire_regrow` 0.5, `fire_safe` 5, `spray_range` 2.4, `spray_angle` 40.
- `tools/movie.gd` and `tools/money.gd` keep working. Do not change star thresholds or prices; report the bots' money per level before and after.

### LOOK owner: `scripts/visual`, `scripts/ui`, `tests/ui`, `tools/audio`, `tools/art`, `assets`, `data/i18n/strings.csv`, `scripts/autoload/audio_manager.gd` only if needed

- `Visuals.fire() -> Node3D` with `set_strength(s: float)` (0..1, called every tick; eased inside): a chunky cartoon flame about 0.8 m wide and 0.8 m high at full strength, in the same flat style as the food
  (dark red outside, orange, yellow core), flickering, with a few sparks and a little dark smoke. Unshaded, so it reads in daylight, at night and in the blackout, and does not hide which station burns.
  Up to 10 at once: shared meshes and materials, no shadows, no light per flame (at most one shared small light is fine), no allocation per frame.
- `Visuals.extinguisher() -> Node3D`: red bottle, black hose and grip, white label with a flame. About 0.5 m high, origin at its foot, recognisable from the game camera, both in the hand and on the stand.
- `Visuals.station("M")`: a counter of the usual size whose top is clearly the extinguisher's place: red and white striped edge and a flat red ring where it stands, `Top` marker at 0.9 m. Must read as "not a normal counter" also when empty.
- `Visuals.spray() -> Node3D` with `set_active(on: bool)`: a cone of white foam puffs along +Z from about 0.9 m height, 2.2 m long, a little downward. Built once, nothing drawn when off.
- `CharacterVisual`: action `&"spray"`: both hands on the extinguisher in front of the body, small shake. Works while walking. Goes back to carrying afterwards.
- `FxVisuals`: `&"fire_out"`: a white puff of steam, larger than `poof`.
- Check that every burnt ingredient reads as burnt on a counter and on a board, not just the ones that go on a stove (raw and chopped things can now burn): `Visuals.item("<id>:whole:burnt")` and `"<id>:chopped:burnt"` for every id in `data/items`-style data.
- Sounds in `tools/audio/synth.py`: `fire_start` (2 variants, whoomp), `fire_loop` (3, about 1 s of soft crackle, meant to be repeated), `spray` (3, short hiss that joins up when repeated every 0.25 s), `fire_out` (2, sizzle). Quieter than `serve`. Use `own_rng`; the other files must stay byte-identical.
- HUD: `EVENT_KEYS[&"fire"] = ["EVENT_FIRE_ON", "EVENT_FIRE_ON"]`, in the red style of a warning, shown as long as it is active and together with another event if both run (check: blackout and fire at once in `mua_mua`, train and fire in `ha_noi`).
- `TIP_5`; `ui_loading.gd` picks among five.

| key | vi | en | zh | ja | ko | th |
|---|---|---|---|---|---|---|
| EVENT_FIRE_ON | Cháy bếp! Lấy bình xịt! | Fire! Grab the extinguisher! | 着火了！快拿灭火器！ | 火事だ！消火器を取って！ | 불이야! 소화기를 잡으세요! | ไฟไหม้! หยิบถังดับเพลิง! |
| TIP_5 | Bếp bốc lửa thì cầm bình chữa cháy, giữ nút thái để xịt. | Stove on fire? Take the extinguisher and hold the work button to spray. | 炉灶着火时，拿起灭火器，按住切菜键喷射。 | コンロが燃えたら消火器を持ち、作業ボタン長押しで噴射。 | 화구에 불이 나면 소화기를 들고 작업 버튼을 길게 눌러 뿌리세요. | ถ้าเตาไฟไหม้ ให้หยิบถังดับเพลิงแล้วกดปุ่มหั่นค้างไว้เพื่อฉีด |

  After the strings: rerun `python3 tools/fonts/subset.py <empty work dir>`, import, run `tests/ui`.

## Checks

- `tests/test_fire.gd`: burnt food lights the stove after 5 s, not on `pho_sang`, not when taken off, clock stands in a blackout; spreads to a neighbour only, not over a gap, a corner, a sink or a serving window; slower alone; the cap;
  a burning counter refuses grab, work and throws; what happens to an ingredient, a roll, a mat, a full bowl, an empty bowl, a full plate on `xe_banh_mi`; vessels counted before and after (`count_vessels`); the extinguisher on a burning counter can be taken;
  spraying: range, angle, 1.5 s, recovering, safe afterwards, burning again later; it cannot be thrown or binned, goes on a counter, a boat and the stand; back on the stand after a train; taking it into every kind of station raises no error.
- Bots: on levels 2, 5, 6, 9 and 10 with 1 and 4 bots, light a random heater every 40 s of a whole level: every fire is out within 45 s, no script error, no vessel lost, at least one star with 4 bots, no job stuck for 40 s (the firefighter aside).
- Every existing test passes, soaks included.
- Pictures (1920x1080): one burning stove by day, five burning stations at night, fire in the blackout, spraying, the stand with and without the extinguisher, HUD banner in vi and th.
