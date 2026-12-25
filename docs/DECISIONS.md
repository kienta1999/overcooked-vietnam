# Decisions

## UI

- Additions to the contract (nothing renamed): `Game.restart_level()`, `open_pause()`, `close_pause()`,
  `transition_time`, `session_factory`; `PlayerManager.join/leave/remove/clear/slot_for/takeover`;
  `SaveManager.is_unlocked()`; `AudioManager.set_bus_volume()`.
- `Game` creates the session with `GameSession.create(level_id, slots, seed)`, adds it while the tree is paused
  (behind the loading screen) and unpauses afterwards, so the countdown starts when the kitchen is visible.
  It connects `sfx` to `AudioManager.play` and `finished` to `show_results`. The session needs no autoload calls.
- The same sound asked for twice within 70 ms plays once, so HUD and session may both ask for it.
- The HUD reads `queue.orders` every frame and uses `order_served` / `order_expired` only to pick the exit.
- Player colours and symbols: `UiStyle.PLAYER_COLORS` (red circle, blue triangle, green square, mustard diamond).
  Character shirts should match.
- A lost pad pauses the game. The same pad returning takes its seat back; otherwise cross / A (or J / Space)
  on any unseated device takes it over. `slot.device` changes in place.
- Keyboard: J / Space accept and join, L / Esc / Backspace back, Enter start. Only Esc (or Options) pauses.
- Low quality: no MSAA, SSAO or glow, 70 % render scale. Medium: MSAA 2x, glow, 85 %. High: MSAA 4x, as authored.
- The fake session in `tests/fakes/` is used only when `scripts/game/game_session.gd` does not exist.
- `tests/ui/shots.tscn` takes a screenshot of every screen.
