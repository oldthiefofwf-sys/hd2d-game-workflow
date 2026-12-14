---
name: hd2d-game-workflow
description: How to think about and build a small HD-2D / 2.5D game (pixel-art sprites standing in lit 3D scenes, tilt-shift depth of field, bloom, real-time shadows) with AI-generated assets and Godot. Use when the user wants to make a 2.5D/HD-2D style game or prototype, wants a pipeline from AI images and AI video to game-ready sprites, or asks how to make flat pixel art look rich and "lit" in 3D. Covers style anatomy, asset division of labor, animation from AI video, building scenes in code, level layout for a fixed camera, and the play-test-screenshot iteration loop.
---

# HD-2D game workflow

This skill gives a way of *thinking* about a small HD-2D game, not one game's recipe.
Use it to plan the look, split asset work between tools, put everything together in an engine, and iterate fast.
The examples use Godot 4 plus Python. The ideas carry over to other engines.

## 1. Start from the look, then work backwards

The HD-2D look is five layers stacked on each other. Each layer is cheap on its own; together they read as "premium".

1. **Flat pixel characters and props**: hand-drawn feel, limited palette, 1px dark outline.
2. **A real 3D world under them**: simple low-poly buildings and ground with pixel textures.
3. **Light that treats the flat sprites as if they had volume**: normal maps for sprites, low warm sun, cool ambient, real shadows.
4. **Camera language**: low angle, narrow FOV, fixed orientation, tilt-shift depth of field.
5. **Atmosphere**: bloom, fog and volumetric light, floating particles, cloud shadows.

When something "looks flat" or "looks too 3D", find which layer is missing or overdone before touching anything else.
See `references/style-anatomy.md`.

## 2. Ask before building

The game is open-ended, so settle these with the user before producing anything:

- Camera: fixed or rotating, and the angle.
- Map structure: linear, branching, or loops.
- Scope: how many areas, how many minutes of play.
- Art references: whose vibe, how chunky the pixels.
- Which tools are actually available: image model, video model, GPU memory, Blender.

Offer 2-4 concrete options per question with a recommended default. Wrong guesses here cost hours of asset generation.

## 3. Split asset work by what each tool is good at

| Need | Best source | Why |
|---|---|---|
| Character turnarounds, enemies, NPCs, prop sheets, seamless textures, backdrops | Image model (e.g. via Codex CLI) | Consistent style across many items in one image; follows style words well |
| Character motion (walk, run, attack, cast) | Reference-to-video model (e.g. MiniMax H3 locally) | Fluid motion that keeps the character's identity from the turnaround |
| Buildings, bridges, windmills, terrain pieces | Blender driven by Python scripts | Exact dimensions, repeatable, textured with the AI textures |
| Sound effects and music | Procedural synthesis in Python | No licensing questions, tiny files |
| Unifying all of the above into one style | Your own Python post-processing | AI output is never pixel-consistent by itself |

The last row is the most important one. Plan a post-processing pass for every AI asset; never drop raw AI output into the game.
See `references/asset-pipeline.md`.

## 4. Make AI output game-ready

- **Generate on a key color**: magenta for props, pure white for character sheets, pure green for video. Ban ground, shadows and text in the prompt.
- **Generate on a grid**: ask for sprite sheets as an N×N grid with big gaps. A script cuts the cells by connected components.
- **Re-pixelize everything to one density**: pick "art pixels per meter" once, scale with box filtering, share one palette per character across all frames, then add a 1px outline.
- **Fake volume with a normal map**: run a distance transform on the alpha, use that as a "pillow" height, take the gradient. Lights then shade flat sprites believably.
- **Keep a metadata json**: record world height per prop and fps/stride per animation, so the engine places and plays things without hard-coded numbers.

Templates: `templates/python/sprite_tools.py`.

## 5. Animation from AI video

- Use the same model for every direction (front, side, back) and feed it the turnaround as an identity reference.
- **One-shot actions** (attack, cast): guide the first and last frame with the idle pose, take every Nth frame, and play at a low fps.
- **Locomotion loops** (walk, run): guide only the first frame and ask for "on a treadmill, even rhythm, symmetric steps, never stops". Find the gait period automatically, cut one seamless cycle, and rotate it so the frame closest to idle comes first.
- **Drive the animation by distance, not time**: store `stride` (meters per cycle) and advance the animation by how far the character actually moved. Feet stop sliding and speed changes stay in sync for free.
- Turn-direction hysteresis stops the sprite from flickering between directions on diagonals.

Template: `templates/python/gait_cycle.py`. Details: `references/animation-from-video.md`.

## 6. Build the world in code

- Build scenes from scripts (one builder per map), not by hand placement. Re-running is cheap, layouts are reviewable, and an agent can edit them.
- Characters use a **Y-axis billboard** shader with **pixel-smooth sampling** (nearest inside texels, one-screen-pixel blend at texel edges). This stops shimmer at non-integer scales.
- Props are vertical paper quads with normals tilted slightly upward plus a soft contact-shadow decal.
- **The walkable area is the single source of truth**: list walkable rectangles per map, bake everything else into collision walls automatically, and draw the minimap from the same rectangles.
- **With a fixed camera, tall things must never stand south of (in front of) walkable ground**. Check this automatically when scattering trees.

Templates: `templates/godot/`. Details: `references/godot-assembly.md` and `references/level-design.md`.

## 7. Iterate with an automated player

The loop that makes everything else possible:

1. A scripted autoplayer drives input. It walks waypoints, talks to NPCs, fights battles with a simple policy, and opens chests and menus.
2. It saves screenshots at every interesting point and logs progress and state (quests, items, "STUCK at X" when movement stalls).
3. Run it **muted** (`--audio-driver Dummy`), at increased `Engine.time_scale`, and in the background.
4. Merge screenshots into contact sheets and *look at them*. Most visual bugs (occlusion, flat lighting, overexposure, overlapping labels) are only found by looking.
5. Fix, re-run, compare.

Template: `templates/godot/autotest_skeleton.gd`. Details: `references/iteration-loop.md`.

## 8. Ship

- Export a single executable with data embedded. Remember to include non-resource files such as `*.json` in the export filter.
- Re-run the autoplayer against the exported build before packaging.
- Package with a short readme covering controls, length and system requirements.

## Pitfalls checklist

- Emissive materials plus point lights plus bloom wash out to white. Cap emission on glowing things.
- The camera moves faster than the backdrop's parallax can follow. Make backdrops follow the camera at a fixed relative offset.
- New assets or new script classes need an engine re-import before headless runs.
- Field enemies that move by position ignore walls. Clamp them to walkable areas.
- Adding optional content changes the player's level at the boss. Retune the XP curve after expanding maps.
- Generated names or likenesses of real products or brands must be renamed before public release.
