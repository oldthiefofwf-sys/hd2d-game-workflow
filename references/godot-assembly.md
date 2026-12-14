# Putting it together in Godot 4

## Everything from code

- No hand-made `.tscn` maps. A `World` node owns shared helpers (ground, wall, prop, tree, npc, interactable, light), and each map is a builder script with `static func build(w: World)`.
- Benefits: layouts can be diffed and reviewed, an AI agent can edit them reliably, and re-seeding RNG scatter is trivial.
- Keep a small set of autoloads: game state (party, items, flags, quests), audio, and input map setup in code.
- After adding assets or new `class_name` scripts, run `godot --headless --import --path .` once before headless or automated runs.

## Characters

- `templates/godot/char_sprite.gdshader`:
  - Y-axis billboard that preserves node scale.
  - Pixel-smooth sampling. A texture flip via negative `uv_scale.x` also flips the normal map's X.
  - Rim light, plus a `flash` uniform for hit feedback.
- One `QuadMesh` per character. Animation is done by changing `uv_offset` / `uv_scale` into the atlas, no texture swaps.
- Contact shadow: a small dark blurred decal under the feet, even though real shadows exist. It anchors sprites to the ground.

## Props (paper sprites)

- Vertical quad, bottom-centered, sized from the metadata json (world height).
- Normal pointing mostly at the camera but **tilted upward** (≈30°), so the sun lights props like the ground around them.
- Thousands of grass and flowers via `MultiMeshInstance3D`, one per prop type, shadows off.
- Scatter with an RNG seed and "avoid rectangles" (roads, buildings, water).

## Lighting recipe (see `templates/godot/lighting_recipe.gd`)

- DirectionalLight: rotation ≈ (-34°, 62°), warm color, energy ≈ 1.75, shadows with blend splits, max distance ≈ 48 m.
- Environment: procedural sky with a warm horizon, cool ambient color ≈ 0.5 energy, ACES tonemap, soft-light glow, SSAO, SSIL, light distance fog, volumetric fog with forward scattering (anisotropy ≈ 0.55), slight saturation and contrast boost.
- Cave variant: black background, violet ambient, dense volumetric fog, almost no sun, and the player carries a small warm omni light.
- Imported model materials: nearest-with-mipmaps filtering, and cap the emission energy of crystal-like materials.

## Camera

- Offset ≈ (0, 6.6, 15.5) from the player, FOV 24, smooth follow with `lerp(..., 1 - exp(-dt * 5))`, always looking at the player plus ≈1.1 m.
- `CameraAttributesPractical` DOF: near blur below ≈11 m, far blur beyond ≈24 m, small amount.
- Backdrop quads follow the camera at a fixed relative offset, scaled up and pushed far back, so they always stay behind the map.

## Collision from walkable rectangles

- Register walkable `Rect2`s per region (`walk()`, or `road()` = texture + walkable).
- `bake_walls()`: per region, walk a 1 m grid row by row, merge consecutive non-walkable cells into one box collider. See `templates/godot/walkable_walls.gd`.
- Water, big props, gates and NPCs add their own colliders on top.
- Bridges: list them with an axis. The player's Y follows a sine arch while inside the bridge rectangle.
- Field enemies move by position (no physics). After each tick, revert axes that leave the walkable area or the enemy's home region.

## UI

- World-anchored labels (prompts, names, damage numbers) drawn on a CanvasLayer via `camera.unproject_position`, so they stay crisp and unaffected by DOF, fog or tonemapping.
- A generic `ask(title, options, info, focus)` menu coroutine (returns the chosen value or null) covers the main menu, shops, equipment and trading. Remember the last focused entry.
- Minimap from the same walkable rectangles: a low-res image of shapes (floor / road / water / block), a fog-of-war image revealed around the player, and icons with a visibility callable. Use flags in the callable, never captured node references, because freed nodes spam errors.

## Events

- `_event(fn)`: set busy, freeze the player, await the coroutine, unfreeze. Every dialogue, battle, menu and cutscene goes through it.
- Triggers are plain position checks in `_process`, gated by flags.
- Battles swap scenes by removing the world node from the tree and re-adding it afterwards (state persists, nothing reloads). On defeat, restore a pre-battle snapshot and retry.

## Export

- An export preset with embedded PCK, `include_filter="*.json"`, and an `.ico` for the Windows icon (Godot 4.4+ can write it without rcedit when `modify_resources` is on).
- Export headless: `godot --headless --path . --export-release "Windows Desktop" out/Game.exe`.
