# Xuyên Việt: 10 new dishes, 5 new levels

Extends docs/PLAN.md. Same rules, style, camera, 60 fps budget and API contract (docs/CONTRACT.md) unless stated here.
Existing levels and recipes must keep working exactly as before. Data is already in `data/` (items, recipes,
levels, balance, strings); it is the source of truth. Only GAMEPLAY may change data, and must say so.

Levels 6–10 travel from north to south: Hà Nội, Huế, Đà Nẵng, Hội An, Sài Gòn. Each has its own dishes and look.

## Dishes
| id | vessel | what the player does | level |
|---|---|---|---|
| bun_cha | bowl | boil bún, grill pork patties, herbs, ladle nước chấm | ha_noi |
| banh_cuon | plate | steam batter, fry minced pork, roll both on the mat -> `cuon_nong`; chop chả; nước chấm | ha_noi |
| ca_phe_trung | cup | whisk egg, condensed milk, drip coffee | ha_noi |
| nem_lui | plate | grill skewers, rice paper, herbs, ladle peanut sauce | hue |
| mi_quang | bowl | boil turmeric noodles, boil shrimp, herbs, ladle a little broth | da_nang |
| che_sau_rieng | cup | chop durian, chop jelly, ice, ladle coconut milk | da_nang |
| com_ga | plate | scoop turmeric rice, boil chicken AND chop it (either order), cucumber, herbs | hoi_an |
| banh_xeo | plate | fry batter in the pan, boil shrimp, bean sprouts, herbs | hoi_an |
| com_tam | plate | scoop broken rice, grill pork chop, fry egg, chop cucumber | sai_gon |
| hu_tieu | bowl | boil noodles, boil shrimp, fry minced pork, chop scallion, ladle broth | sai_gon |

## New ingredient crates (code -> id)
w thit_nuong, f bot_gao, y thit_bam, q trung, l nem_lui, z soi_mi, u sau_rieng, j thach, k ga, x bot_xeo, 5 gia, e suon, 6 hu_tieu_kho.
States needed as models and icons (raw always; cooked and burnt when `heat` is set; chopped when a recipe uses it):
thit_nuong, bot_gao, thit_bam, nem_lui, soi_mi, bot_xeo, suon, hu_tieu_kho: whole raw/cooked/burnt.
trung: whole raw/cooked/burnt (cooked = fried egg) and chopped raw (= whisked golden foam in a small bowl).
sau_rieng, thach: whole raw, chopped raw. gia: whole raw. ga: whole raw/cooked/burnt, chopped raw, chopped cooked.
Stateless parts: nuoc_cham, nuoc_quang, nuoc_hu_tieu, nuoc_dua, tuong_dau, com_tam, com_nghe, cuon_nong.

## New stations (code -> behaviour, model file in assets/models/stations/)
| code | behaviour | model | Top y |
|---|---|---|---|
| S | heater, kind `fry` | pan (wide black pan on a gas burner, oil bubbles when active) | 1.06 |
| E | heater, kind `steam` | steamer (cloth-topped steaming pot / bamboo steamer, steam when active) | 1.14 |
| A | like the chopping board, but whisking: only items with `"prep": "whisk"` | whisk (steel mixing bowl with a whisk) | 1.0 |
| J | endless stock `com_tam` | rice_white (big rice pot, white broken rice, paddle) | 1.2 |
| Y | endless stock `com_nghe` | rice_yellow (same pot, yellow rice) | 1.2 |
| N | endless stock `nuoc_cham` | sauce_cham (glass jar / jug of amber fish sauce with chilli and carrot, ladle) | 1.2 |
| Q | endless stock `nuoc_quang` | broth_quang (broth pot, orange-yellow) | 1.34 |
| O | endless stock `nuoc_hu_tieu` | broth_hutieu (broth pot, pale clear gold) | 1.34 |
| I | endless stock `nuoc_dua` | coconut (coconut milk pot with half coconuts) | 1.2 |
| Z | endless stock `tuong_dau` | peanut (brown peanut sauce pot, crushed peanuts) | 1.2 |
Q and O simmer all the time, like F and H.

## Rules that must become general (GAMEPLAY)
- Heater kinds: P boil, G grill, S fry, E steam; numbers `<kind>_time/_burn/_warn` in balance.json.
- `RecipeBook.is_useful(key)`: some recipe part has the same id, and is reachable from this state (chopped only goes
  false -> true, heat only raw -> cooked). Boards, whisk stands and heaters refuse an action whose result is not useful
  (a whisked egg cannot be fried, a fried egg cannot be whisked). `ga` works in both orders.
- Rolling mat: any recipe with vessel `roll`. The result is an item whose id is the recipe id (`goi_cuon`, `cuon_nong`).
- Stocks: one table code -> part, shared by LevelBuilder, LevelValidator and BotDirector.
- Bots: no special case per dish; roll results, liquids and coffee come from the tables above. Several stateless scoops
  in a dish are possible. A bot must be able to cook every recipe alone.
- `com_tam` and `nem_lui` are both a recipe id and a part/item id. That is fine; never mix the namespaces.

## Look of the new levels (WORLD)
Same framing rules as the first five: decor outside the grid, 500 draw calls, 300k unique triangles, readable food first.
| level | time and light | signature things behind the kitchen |
|---|---|---|
| ha_noi | cool misty morning | narrow old-quarter tube houses with tiled roofs and balconies, tangled wires, loudspeaker pole, flower bicycle, a train track with a train front at one side |
| hue | golden afternoon | citadel gate with tiled curved roofs, brick wall, lotus pond, royal purple and gold, conical hats |
| da_nang | bright noon | beach: sand, sea with foam, palms, parasols, round basket boats, the Dragon Bridge far away |
| hoi_an | dusk | river with wooden boats and floating flower lanterns, yellow walls, Japanese covered bridge. Must differ clearly from `pho_den_long` |
| sai_gon | neon night | alley with neon signs, balconies with plants, parked scooters, skyline with two towers, Bến Thành clock gate |
Signs use real, correctly spelled Vietnamese with dish names; no real brands. No outline map of Vietnam anywhere.

## Level select (UI)
Ten shops on one winding road, two rows or a horizontally scrolling street, all readable at 1080p, with the current five
and then a "Xuyên Việt" half marked by region. Keyboard, pad and mouse. Focus always visible.

## Owners (parallel, one worktree each; edit only your files)
- GAMEPLAY: scripts/core, scripts/game, data, tests/test_*.gd, docs/PLAN_XUYEN_VIET.md
- UI: scripts/ui, scripts/autoload, data/i18n, tests/ui, assets/audio, tools/audio
- FOOD-A: ingredients thit_nuong, trung, soi_mi, hu_tieu_kho, sau_rieng, thach, gia, nuoc_cham, nuoc_quang, nuoc_hu_tieu, nuoc_dua;
  dishes bun_cha, mi_quang, hu_tieu, ca_phe_trung, che_sau_rieng; `_bowl` and `_cup` in food_visuals.gd; tools/food/xv_bowls.py
- FOOD-B: ingredients suon, bot_gao, thit_bam, nem_lui, ga, bot_xeo, cuon_nong, com_tam, com_nghe, tuong_dau;
  dishes banh_cuon, nem_lui, com_ga, banh_xeo, com_tam; `_plate` and `_roll` in food_visuals.gd; tools/food/xv_plates.py
- STATIONS: tools/art/gen_stations.py, station_visuals.gd, station_art.gd, fx_visuals.gd, assets/models/stations (incl. the 13 crates)
- WORLD: environment_visuals.gd, environment_art.gd, tools/art/gen_env.py, assets/models/decor, kitchen_camera fit check
Notes for docs/DECISIONS.md: put them in your final report instead of editing the file, to avoid conflicts.

## Simple and complex versions of a dish (added by the user, applies to ALL levels, old and new)
As in Overcooked: orders start simple, and fuller versions of the same dish join later while simple ones keep coming.
`data/recipes.json` now has `family` (the dish) and `tier` (1 simple .. 3 full) for every recipe, plus 18 simpler versions
and the roll `goi_cuon_chay`. A simple version is often a subset of a fuller one, so:
- Serving compares the exact part set. A plain pho is ready to serve AND can still take beef. Same on the rolling mat:
  a mat with a matching set can be rolled, or can still take another part. The result is the recipe that matches exactly.
- Serving a fuller dish for a simple order is wrong, and the other way round (exact match, as today).
- Level field `starts`: recipe id -> second from which it may be ordered; absent = 0. Star thresholds must account for it.
  Until the player has served nothing, orders come only from recipes with start 0. The weight table stays as it is.

| level | from the start | joins later (seconds) |
|---|---|---|
| pho_sang | pho_khong | pho_bo_khong_rau 45, pho_bo 90 |
| xe_banh_mi | ca_phe_den, banh_mi_pate | banh_mi_cha 45, ca_phe_sua_da 45, banh_mi_thit 80 |
| cho_dem | pho_bo_khong_rau, goi_cuon_rau | pho_bo 60, goi_cuon_tom 60 |
| pho_den_long | bun_bo_cha, goi_cuon_rau | bun_bo 60, goi_cuon_tom 60 |
| mua_mua | pho_bo_khong_rau, banh_mi_cha, ca_phe_den | bun_bo 40, goi_cuon_tom 40, pho_bo 80, banh_mi_thit 80, ca_phe_sua_da 80 |
| ha_noi | bun_cha_khong_rau, banh_cuon_khong_cha, ca_phe_sua | bun_cha 60, ca_phe_trung 60, banh_cuon 90 |
| hue | nem_lui_khong_rau, bun_bo_cha | nem_lui 50, bun_bo 80 |
| da_nang | mi_quang_khong_tom, che_thach | che_sau_rieng 50, mi_quang 80 |
| hoi_an | com_ga_khong_rau, banh_xeo_chay | banh_xeo 50, com_ga 80 |
| sai_gon | com_tam_suon, hu_tieu_khong_tom, ca_phe_den | com_tam_suon_trung 50, ca_phe_sua_da 50, hu_tieu 90, com_tam 90 |

Fuller versions get at least as much weight as simple ones once they have joined.

Extra work per owner:
- GAMEPLAY: `starts` in LevelConfig, OrderQueue, LevelValidator, ScoreKeeper; exact matching; bots aim at one exact version
  (never overfill, never roll early); level files as in the table; tests for all of it, 33 recipes cookable by one bot
  (a level may be adapted in a test to get at a recipe).
- UI: tickets show the exact version clearly at a glance (dish icon of that version, its parts, and 1-3 small tier marks);
  level cards show one icon per family (the highest tier), not every version. Tutorial of level 1: the first order is now
  pho_khong, so teach noodles, boil, bowl, broth, serve first; teach chopping when the first beef order arrives, then scallion.
- FOOD-A: icons `dish_<id>.png` for pho_khong, pho_bo_khong_rau, bun_bo_cha, ca_phe_den, ca_phe_sua, bun_cha_khong_rau,
  mi_quang_khong_tom, che_thach, hu_tieu_khong_tom. Versions must be told apart at ticket size. Garnish only on the fullest.
- FOOD-B: icons for banh_mi_pate, banh_mi_cha, goi_cuon_rau, banh_cuon_khong_cha, nem_lui_khong_rau, com_ga_khong_rau,
  banh_xeo_chay, com_tam_suon, com_tam_suon_trung; model + icon `goi_cuon_chay` and the plate `goi_cuon_chay`
  (clearly green, no pink shrimp).
