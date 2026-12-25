# Plan: easier to read at a glance (crates and vessels)

Goal: at gameplay zoom a player sees the food first, then the container. Same job = same shape.

## 1. Ingredient crates

- One shape and size for every crate: the square open box (outer footprint of today's `crate_tub`). Only colour differs. Remove `crate_basket`, `crate_tub`, `crate_wood`.

| Model | Outside | Inside | Codes |
|---|---|---|---|
| `crate_cold` | blue | deeper blue, a few ice cubes along the walls only | b g c o w y l k e i j |
| `crate_veg` | leaf green | pale cream | h r d u |
| `crate_veg_dark` | the same leaf green | dark green | 5 (bean sprouts are too pale for cream) |
| `crate_dry` | wood brown | darker warm brown | a n z 6 m t f x q s p |

- One big piece per crate: a single `Visuals.item(key)` scaled so its larger side fills about 80–85% of the inside, centred. No more 3–4 small copies. The item models of eggs and shrimp already hold a few pieces, so one enlarged item is right for them too.
- Ice (`i`): one heap of big cubes filling the crate, without the small bowl the ice item uses.
- Long items (cucumber, herbs, spring onion, skewers) lie on the diagonal. The milk can tilts towards the camera so its label shows.
- Food must not cross the walls or rise so high that it hides the tile behind.

## 2. Vessels

- The stack on the counter and the vessel in the hand are the same model. Stations B, D, L stack the real `v_bowl`, `v_plate`, `v_cup` food meshes (merged like the crate contents), not separate look-alikes.
- Bowl: blue rim, as today. Plate: red rim (`v_plate`, `v_plate_dirty`), replacing the blue rings and dots. Glass: unchanged.
- One tray design for all three stations: same wooden tray, same size and colour.
- 3–4 bowls, 4–5 plates, 4 glasses in a 2×2. From above a bowl must read as deep and narrow, a plate as wide and flat.
- The count labels (`x3`) must stay readable and not cover the rim.

## 3. Icons

- Every icon that shows a plate has the red rim. Rebuild only those.

## 4. Checks

- Station sheet of all 27 crates and the three stacks; the ten levels at gameplay zoom.
- Triangles per level not above today's; `sai_gon` is at the 300k limit.
- All tests pass. Nothing in rules, layouts or codes changes.
