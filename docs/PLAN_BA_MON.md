# Plan: tips for serving in order, character choice, one player with two cooks

Three features that Overcooked 2 has and we do not. They are built in parallel by three owners (CODE, ART, UI, see the end).
Nothing else about the rules changes.

## 1. Serving in order

- The **first order** is the oldest one: `queue.orders[0]`, the leftmost ticket.
- Serving the first order makes the combo one longer, up to `combo_max` 4. The tip is multiplied by the combo **after** that serve:
  the first in a row pays x1, then x2, x3, x4, and stays x4.
- Serving any other order pays its price and its plain tip (x1) and the combo goes back to 0.
- An order that expires also puts the combo back to 0. A dish nobody ordered is refused as today and changes nothing.
- With several orders of one dish, the most urgent is paid, as today; that is also the oldest of them.
- Only the tip is multiplied, never the price. A tip of 0 (served too late) stays 0, but the combo still grows.
- The same for every number of players and every level.
- Numbers in `balance.json`: `combo_max` 4; `tip_high` 0.3 -> 0.2 and `tip_low` 0.15 -> 0.1, so a full combo is worth more than today and serving
  at random a little less. `star_ratio` [0.4, 0.7, 1.1] -> [0.4, 0.75, 1.2]; the third star should ask for some order.

API (`OrderQueue`):
- `var combo: int` (0..combo_max), `func multiplier() -> int` = the factor the last serve in order got (`clampi(combo, 1, combo_max)`), `var in_order: int` = serves in order this run.
- `signal combo_changed(combo: int)`, emitted only when the number changes, after `order_served` / `order_expired` of the same event.
- `order_served(order, price, tip)` keeps its shape; `tip` is already multiplied.
- `GameSession.result()` gets `"in_order": int`.
- Sounds, emitted by GameSession through `sfx`: `&"combo_up"` when the combo reaches 2, 3 or 4 (and only on a change), `&"combo_lost"` when it drops from 2 or more to 0.

On screen:
- The leftmost ticket wears a small tab that says it is next (a mustard flag with a star, no text) as long as it is first. It moves on smoothly when the first ticket leaves.
- Beside the money plate a badge shows `x2`, `x3`, `x4` with four pips; it is hidden while the multiplier is 1. It pops when it grows (warmer colour each step, x4 the most festive)
  and cracks / falls off grey when lost. It must not cover the kitchen more than today's money plate does (a stand or stack can be right above it).
- The tip floater says the factor: `Tip x3 +12k`; plain `Tip +4k` at x1.
- Results: the "dishes served" row also says how many were in order, small and muted.
- `HOWTO_4` explains it: serve early for a tip, serve from the left and the tip grows up to 4 times. One new loading tip (`TIP_6`) says the same.

Bots: pick the oldest free order instead of the most urgent, unless another free one has less than 35 % of its time left. They do not wait with a finished dish.

## 2. Choosing a character

- Eight looks. 0-3 are today's four cooks. New: 4 `Cô Ba` (a woman, big round hair bun with a flower), 5 `Ông Sáu` (grandfather, white hair and moustache, beret, round glasses),
  6 the tabby cat `Mèo Mướp`, 7 the water buffalo `Trâu` (horns, a small conical hat between them). Same body size, same skeleton, same animations and hand positions as the first four:
  a choice of looks, never of abilities.
- **Seat colour stays with the seat.** The shirt (torso, sleeves, sleeve trim, collar, and the hat band of look 1) takes the colour of the seat, whoever is picked: red, blue, yellow, green. So P2 as the first cook wears a blue shirt.
  Apron, trousers, hat and skin belong to the look; no apron may be mistaken for another seat's colour.
- In the lobby each seated player changes their own cook with left / right (stick, d-pad, A/D, arrows). Taken looks are skipped, so no two are the same. The cook on the card hops when changed. The name is under it.
- First visit: seat n gets look n. The last choice per seat is saved and used again if it is free, else the next free one.

API:
- `PlayerSlot.look: int` (0..7, defaults to the seat index), `PlayerSlot.LOOKS = 8`.
- `Visuals.character(look: int, seat: int = -1) -> CharacterVisual`; seat -1 means `look % 4`.
- `PlayerManager.cycle_look(slot, dir: int)`, `signal slot_changed(slot)`.

## 3. One player with two cooks

- Only with exactly **one** person seated. In the lobby that person switches "1 cook / 2 cooks" with up / down; the card then shows both cooks. As soon as a second person joins, everybody has one cook again;
  when they leave, the choice is back. It is saved. Off at first.
- The second cook stands on the second spawn, wears seat colour 1 (blue) and the look `PlayerSlot.partner`.
- **Switch** with L1 or R1 (LB / RB), on the keyboard Q or Tab. The active cook has a bouncing marker over the head; the other one shows no station highlight.
- The cook left behind stands still but **finishes what they were doing**: if they were chopping, whisking, washing or rolling at the moment of the switch, they carry on until that work ends by itself, they are hit,
  or the player comes back. Spraying stops. A throw being lined up is cancelled and the item stays in the hand.
- A resting cook with free hands catches thrown ingredients like any other cook, so one person can throw to themselves. A cook who is still working does not catch.
- Being hit, fire, slipping and bumping work as with two players. A hit cook can be switched away from and to.
- Orders, patience, stars, the lane timetable and the speed of fire are those of **one** player. `result.players` is 1.
- A button held during the switch never starts a throw with the new cook; presses waiting in the queue are dropped.
- A pad that drops out pauses the game as today, and a takeover gets both cooks.

API:
- `PlayerSlot.partner: int = -1`: look of the second cook, -1 = none. Only PlayerManager sets it.
- `PlayerManager.duo_wanted: bool`, `set_duo(on: bool)`; it keeps `partner` right on join, leave, look change and toggle (never the player's own look) and emits `slot_changed`.
- `GameSession.create()` with one slot whose `partner >= 0` makes two `Player`s that share the slot. `GameSession.player_count: int` is the number of people (1), used for queue, score, lane, fire and result; `players.size()` is 2.
- `Player.seat: int` for colours and the name (`slot.index` normally, 1 for the second cook), `Player.look: int`.
- `scripts/game/duo.gd`: `class_name Duo extends RefCounted`, `GameSession.duo`, null without a second cook: `active: Player`, `resting: Player`, `switches: int`, `signal switched(active: Player)`, `switch_cook()`, `tick()`.
- `PlayerInput`: `parked: bool`, `keep_working: bool`, `consume_switch() -> bool`. A parked input does not move, presses nothing, and holds work only while `keep_working`.
- Sound `&"switch"` through `sfx`.
- `Visuals.cook_marker(color: Color) -> Node3D`, origin at the feet; `pop()` plays a short bounce on a switch.

On screen: until the player has switched twice, a small plate at the bottom centre shows the button and "Switch cook" (above the tutorial plate on `pho_sang`). The how-to page gets a seventh row, `CTRL_SWITCH`, with L1, LB and Q.

## Texts (vi / en / zh / ja / ko / th; the UI owner checks lengths on screen)

| key | vi | en | zh | ja | ko | th |
|---|---|---|---|---|---|---|
| HINT_LOOK | Đổi đầu bếp | Change cook | 换厨师 | キャラ変更 | 요리사 변경 | เปลี่ยนเชฟ |
| LOBBY_ONE | 1 đầu bếp | 1 cook | 1位厨师 | 1人 | 요리사 1명 | เชฟ 1 คน |
| LOBBY_TWO | 2 đầu bếp | 2 cooks | 2位厨师 | 2人 | 요리사 2명 | เชฟ 2 คน |
| CTRL_SWITCH | Đổi qua lại 2 đầu bếp (chơi 1 mình) | Switch between 2 cooks (solo) | 切换两位厨师（单人） | 2人の切り替え（ひとり用） | 두 요리사 전환 (혼자) | สลับเชฟ 2 คน (เล่นคนเดียว) |
| HUD_SWITCH | Đổi đầu bếp | Switch cook | 切换厨师 | 切り替え | 요리사 전환 | สลับเชฟ |
| HUD_TIP_X | Tip x%d +%s | Tip x%d +%s | 小费 x%d +%s | チップ x%d +%s | 팁 x%d +%s | ทิป x%d +%s |
| RESULT_IN_ORDER | %d món đúng thứ tự | %d in order | %d份按顺序 | 順番どおり %d | 순서대로 %d개 | ตามลำดับ %d |
| HOWTO_4 | Giao sớm có tip. Giao lần lượt từ trái sang, tip nhân tới 4 lần. | Serve early for tips. Serve from the left and tips grow up to x4. | 上菜早有小费。从左到右依次上菜，小费最高4倍。 | 早く出すとチップ。左から順に出すと最大4倍。 | 빨리 내면 팁. 왼쪽부터 순서대로 내면 최대 4배. | เสิร์ฟเร็วได้ทิป เสิร์ฟจากซ้ายไปขวา ทิปคูณสูงสุด 4 |
| TIP_6 | Giao đơn từ trái sang phải để tiền tip tăng dần. | Serve orders from left to right and the tips keep growing. | 从左到右依次上菜，小费会越来越多。 | 左の注文から順に出すと、チップがどんどん増える。 | 왼쪽 주문부터 차례로 내면 팁이 계속 늘어나요. | เสิร์ฟออเดอร์จากซ้ายไปขวา ทิปจะเพิ่มขึ้นเรื่อยๆ |
| CHEF_0..5 | Tí, Bin, Út, Tám, Cô Ba, Ông Sáu | the same in every language | | | | |
| CHEF_6 | Mèo Mướp | Tabby | 虎斑猫 | トラねこ | 줄무늬냥 | แมวลาย |
| CHEF_7 | Trâu | Buffalo | 水牛 | 水牛 | 물소 | เจ้าทุย |

## Who owns what

The contract commit that adds this plan already holds `PlayerSlot.look / partner / LOOKS`, the two-argument `Visuals.character()` and a plain `Visuals.cook_marker()`, so everyone can start at once.

- **CODE**: `scripts/core`, `scripts/game`, `data/balance.json`, `tests/` except `tests/ui` and `tests/fakes`, `tools/*.gd`.
- **ART**: `scripts/visual`, `tools/art`, `assets/models`, `assets/shaders`.
- **UI**: `scripts/ui`, `scripts/autoload`, `tests/ui`, `tests/fakes`, `tools/audio`, `assets/audio`, `data/i18n`, `assets/fonts`, `tools/fonts`.
- Nobody edits README, TODO, docs/ or the version; that happens at the merge.

## Tests that must exist

- Core: combo grows, caps, resets on out of order and on expiry; the tip numbers at x1..x4; `combo_changed` only on a change; money and `tips` agree; result `in_order`.
- Duo: two cooks, `player_count` 1, queue / stars / lane / fire like one player; switching moves control; held work carries on and ends by itself (chop, wash, whisk, roll); coming back stops the automatic work; a held button never throws; catch by the resting cook;
  hit while resting and while active; extinguisher; pad lost and taken over; pause; a whole order cooked by one scripted input with two cooks on a level split in two (`ha_noi`); two or more people never get a `Duo`.
- Looks: every look has the nodes the animation needs; seat colour appears in the shirt for every look and seat; same height and hand position.
- Lobby: cycling skips taken looks, wraps, is saved and restored; toggle only when alone; partner never equals the own look; second person joining and leaving.
- HUD: first-ticket tab follows the queue; badge at 1..4 and after a loss; tip floater text; switch hint goes after two switches; how-to rows and all new texts fit in six languages.
