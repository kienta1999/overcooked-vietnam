# API contract between modules

Every module codes against these signatures. Do not rename or change them; add to them if needed
and record it in docs/DECISIONS.md. All GDScript is statically typed. Behaviour and numbers: docs/PLAN.md.

## Units
1 tile = 1 m. Tile (col, row) centre = Vector3(col - (w-1)/2.0, 0, row - (h-1)/2.0). Row 0 is the far side
from the camera (-Z). Counter top height = 0.9 m. Character height ~1.4 m. Models face +Z at rotation 0.

## Part keys
Ingredient: "id:whole|chopped:raw|cooked|burnt". Stateless parts: "nuoc_pho", "nuoc_hue", "ca_phe", "goi_cuon".

## scripts/core (owner: GAMEPLAY) - class_name, RefCounted, no Nodes
ItemState, DishState, RecipeBook, CookTimer, Order, OrderQueue, ScoreKeeper, LevelConfig, LevelValidator: PLAN section 9.
Also:
- Order: `var recipe_id: String; var time_left: float; var time_total: float; var uid: int`
- LevelConfig: `id, duration: float, interval: float, weights: Dictionary, dishes: Dictionary (empty = no washing),
  layout: PackedStringArray, events: Array`; `static func all_ids() -> Array[String]` in play order
- ScoreKeeper: `money, served_count, expired_count, tip_total: int`
- RecipeBook: `func recipe(id: String) -> Dictionary`

## scripts/game (owner: GAMEPLAY)
GameSession extends Node3D (class_name)
- `static func create(level_id: String, slots: Array[PlayerSlot], rng_seed: int = 0) -> GameSession`
- vars `level: LevelConfig, queue: OrderQueue, score: ScoreKeeper, time_left: float, players: Array[Player], stations: Array[Station]`
- signals `finished(result: Dictionary)`; result = {level_id, money, stars, thresholds: Array[int], served, expired, tips, players}
  `sfx(sfx_name: StringName, at: Vector3)`; `event_warning(event_id: StringName)`; `event_changed(event_id: StringName, active: bool)`
  event_id is &"leak" or &"blackout"
- Begins with a 3 s countdown: `signal countdown(n: int)` with 3, 2, 1, 0 (0 = go). Input locked until 0.
Player extends CharacterBody3D: `slot: PlayerSlot, input: PlayerInput, held: RefCounted (ItemState | DishState | null), target: Station`
Station extends Node3D: `code: String, held: RefCounted, tile: Vector2i`, `func progress() -> float` (0..1 or -1 when none),
  `func is_warning() -> bool` (about to burn), methods from PLAN section 9.
PlayerInput: `move: Vector2, interact_held: bool, consume_grab() -> bool, consume_dash() -> bool`; BotInput extends it.
World-space progress bars / warning icons above stations: GAMEPLAY owns them.

## scripts/visual (owner: ART)
Visuals (class_name, static functions; every call returns a fresh Node3D, origin at base centre):
- `item(key: String) -> Node3D`   any ingredient key or stateless part
- `dish(vessel: String, parts: Array[String], dirty: bool) -> Node3D`   partial contents must look right
- `station(code: String) -> Node3D`   code = layout char; nodes named "Top" (Marker3D, where a held object sits).
  Optional `set_active(on: bool)` on the root for stations that animate (pot boiling, oven on, phin dripping)
- `character(index: int) -> CharacterVisual`   index 0..3
- `environment(level: LevelConfig) -> Node3D`   floor, walls, decor around the kitchen, lights, WorldEnvironment.
  Optional `set_event(event_id: StringName, active: bool)` on the root (rain puddles, blackout dimming)
- `icon(recipe_id: String) -> Texture2D` and `part_icon(key: String) -> Texture2D`   256 px transparent PNGs in assets/ui/icons/
- `fx(fx_name: StringName, parent: Node3D, at: Vector3) -> void`   names: chop, steam, smoke, splash, dash, coins, poof, land, catch
- `throw_marker(color: Color) -> Node3D`   aim preview: `set_peak(top)`, `show_path(from, to, kind)`, `hide_path()`;
  kind &"floor", &"station", &"player", &"lost" or &"none". Positions are global.
CharacterVisual extends Node3D: `hand: Marker3D`, `set_motion(speed01: float)`, `set_action(a: StringName)` (&"", &"chop", &"wash", &"roll"),
  `set_carrying(on: bool)`, `play_dash()`, `cheer()`, `set_aiming(on: bool)`, `play_throw()`, `play_catch()`

## scripts/autoload, scripts/ui (owner: UI)
PlayerSlot (class_name, RefCounted): `index: int, device: int (-1 = keyboard, -2 = bot), connected: bool`
PlayerManager: `slots: Array[PlayerSlot]`, signals `slot_joined(slot)`, `slot_left(slot)`, `slot_disconnected(slot)`, `slot_reconnected(slot)`,
  `glyph_set(device: int) -> String` ("ps" | "xbox" | "kb"), `rumble(device: int, weak: float, strong: float, seconds: float)`
Game: `goto_menu()`, `goto_lobby()`, `goto_level_select()`, `start_level(level_id: String)`, `show_results(result: Dictionary)`
AudioManager: `play(sfx_name: StringName, at: Vector3 = Vector3.INF)`, `play_music(track: StringName)`, `set_music_urgent(on: bool)`
SaveManager: `best_stars(level_id: String) -> int`, `best_money(level_id)`, `record(result: Dictionary)`, `setting(key, default)`, `set_setting(key, value)`
sfx names: chop, chop_done, boil, sizzle, cook_done, burn_warning, burnt, grab, place, deny, trash, pour, wash, wash_done, roll_done,
  drip_done, serve, order_new, order_expired, dash, bump, countdown, go, time_low, finish, star, ui_move, ui_ok, ui_back, thunder,
  throw, catch, land, splash_in

## Command line (owner: GAMEPLAY for the tool, everyone may use it)
`tools/shot.sh <out.png> [level_id] [seconds] [players]` renders a level with bots and saves a screenshot.

## Added with levels 6–10
- `GameData.HEATERS`, `STOCKS`, `PREPS`: station codes that cook, that give a ready part, and that need work; `prep_kind()`, `heater_code()`, `stock_code()`.
- `LevelConfig.starts`, `start_of(recipe_id)`; `RecipeBook.is_roll()`, `is_useful()`.
- `StationVisuals.make(code, variant := -1)`: the variant is for previews; in a level the counter picks its own.
- `FxVisuals.steam_loop` has a `strong` flag. Sound `whisk`.
