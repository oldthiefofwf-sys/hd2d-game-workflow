# Asset pipeline: AI generation → post-processing → engine

```
 image model (stills)            video model (motion)            Blender scripts (3D)
 sheets, turnarounds,            per-direction clips              buildings, bridges,
 textures, backdrops             from a turnaround                terrain pieces
        │                               │                               │
        ▼                               ▼                               │
 key out bg color, cut grid      key out green, pixelize,         textured with the
 re-pixelize, outline,           shared palette, extract          AI pixel textures,
 normal map, metadata json       loop, normal maps, atlas         exported as glTF
        └───────────────────────────────┼───────────────────────────────┘
                                        ▼
                         engine: scenes built by code
```

## Prompting the image model

Fixed structure that works:

1. **The task, stated hard**: "Generate exactly ONE image with the image tool, save it as `name.png` in the current folder, do nothing else."
2. **Layout**: "N×N grid, large empty gaps between items, nothing touches the image edges", then list what goes in each cell, row by row.
3. **Background**: pure magenta `#FF00FF` for props, pure white for character sheets and enemies. "No ground, no cast shadows, no text, no labels."
4. **Style words**: HD-2D, chunky pixel art, 1px dark outline, light from top-left, warm palette, plus the reference game you want.
5. **Turnarounds**: "front, left side, back, left to right, same character, same scale, same pose."

Pass an existing asset as a reference image (e.g. the grass texture) so new props match the palette.
Several generations can run in parallel as separate CLI processes.

Strengths: very consistent turnarounds, a dozen props in one coherent style, good at following descriptive style language.
Weaknesses: the "pixel art" is not on a real pixel grid, and colors drift between sheets. Both are fixed in post.

## Post-processing (always)

`templates/python/sprite_tools.py` has these pieces:

- `key_color()`: remove a solid background with a soft threshold and despill.
- `remove_border_white()`: for white backgrounds, only remove white that is *connected to the image border*, so white socks or eyes survive.
- `cut_grid()`: split a sheet into items by connected components, assign small fragments to the nearest big item, crop.
- `pixelize()`: box-downscale to the target density, hard alpha, one shared palette across frames, 1px outline.
- `normal_map()`: pillow normals from the alpha distance field.

Write a small registry per sheet (cell → name, world height in meters) and emit a json the engine reads.

## Textures

Ask for seamless tiling pixel textures (grass, dirt road, cobblestone, wood, cave rock) at 256-512px.
In the engine: nearest-with-mipmaps filtering, UV scale so one texture tile is about 2 m.

## 3D pieces via Blender scripts

- Build from primitives in Python (`bpy`) and assign the AI textures. Export `.glb` with Blender run headless (`-b --factory-startup -P script.py`).
- Name materials meaningfully (`roof_blue`, `leaf_autumn`). The engine can tint or adjust by material name on import.
- Mind axis conventions: Blender −Y is the side facing the camera if Godot +Z faces the camera.
- Render a preview sheet of all models for quick review.

## Audio

Procedural synthesis (sine/square/noise envelopes, simple chord loops) is enough for a prototype and avoids licensing questions entirely.
