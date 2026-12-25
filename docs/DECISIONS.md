# Decisions

## Gameplay

Choices the plan left open:

- `reach_angle` (60) is the half angle of the cone in front of a player, so targeting stays forgiving on a grid. The nearest station inside the cone wins.
- Chopping, washing and rolling need empty hands. One player works a station per tick.
- A grill or pot keeps the cooking progress on the item, so a half cooked item can be lifted and put back.
- Crates are not "an ingredient on a station": a vessel in hand cannot be filled straight from a crate.
- A partly filled vessel cannot be poured into another; the trash empties it.
- Washing levels: the vessel count in `dishes` is shared by all stacks of that kind. Stacks show the count; a clean vessel cannot be put back on a stack.
- The dirty return is first in, first out. The player takes the front vessel even when another kind is needed.
- Station models on the left and right walls are turned to face the kitchen. `#` blocks are drawn with `Visuals.station("#")`.
- Camera: the solver keeps the top 19% of the screen free for tickets and frames the whole kitchen at any aspect ratio.
- `reach`, movement, cooking, tips and stars all read `data/balance.json`.

Additions to the contract (nothing renamed):

- `GameData` (core): static access to balance and items.
- `ScoreKeeper.setup(level, player_count)`, `add_sale`, `add_expired`. `OrderQueue.book`, `OrderQueue.interval_for`.
- `GameSession.phase`, `blackout`, `leak`, `stock`, `camera`, `step(delta)`.
- `Station.on_grab(player)` returns false when nothing could be done (the session then plays `deny` and rumbles).
- `PlayerInput.new(device, slot)`: when a slot is given the device follows it, so a replacement pad takes over mid level. A disconnected slot stops its cook.
- `BotDirector.attach(session)` drives every seat whose device is -2.
