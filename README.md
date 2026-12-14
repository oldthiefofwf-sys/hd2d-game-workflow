# hd2d-game-workflow

A Claude skill about **how to think about and build a small HD-2D / 2.5D game** with AI-generated assets and Godot 4:
pixel-art sprites standing in lit 3D scenes, tilt-shift depth of field, bloom and real-time shadows.

It covers the approach, not one specific game:

- **Style anatomy**: the five layers that make the HD-2D look, and how to diagnose "too flat" or "too 3D".
- **Asset division of labor**: an image model for sheets, turnarounds and textures; a reference-to-video model for motion; Blender scripts for 3D pieces; procedural audio. Plus the post-processing that makes it all one style.
- **Animation from AI video**: treadmill prompts, automatic gait-cycle extraction, distance-driven playback so feet don't slide.
- **Building the world in code**: billboard sprite shader with pixel-smooth sampling, a lighting recipe, and collision baked from walkable rectangles.
- **Level layout for a fixed camera**: branches, loops, rewards, occlusion rules, minimap.
- **The iteration loop**: a scripted autoplayer that plays the game muted, takes screenshots and logs where it gets stuck. You look, fix and repeat.

中文说明见 [README.zh-CN.md](README.zh-CN.md)。

## Install

Claude Code (personal skill):

```bash
git clone https://github.com/oldthiefofwf-sys/hd2d-game-workflow ~/.claude/skills/hd2d-game-workflow
```

Or copy the folder into a project's `.claude/skills/`. Claude loads `SKILL.md` when you ask for a 2.5D / HD-2D game, and reads the references on demand.

## Layout

```
SKILL.md                      the approach, in one page
references/
  style-anatomy.md            what makes the look; diagnosing it
  asset-pipeline.md           prompting, key colors, re-pixelizing, normal maps, Blender, audio
  animation-from-video.md     prompt structure, gait cycles, stride sync, facing hysteresis
  godot-assembly.md           code-built scenes, sprites, lighting, camera, collision, UI, export
  level-design.md             branching maps under a fixed camera, rewards, minimap, rebalancing
  iteration-loop.md           the autoplayer and how to read its results
templates/
  python/sprite_tools.py      key out, cut grids/turnarounds, pixelize with shared palette, normal maps, contact sheets
  python/gait_cycle.py        find and cut a seamless walk/run loop from a treadmill clip
  python/video_prompt.py      reference-to-video prompt builder
  godot/char_sprite.gdshader  Y-billboard + pixel-smooth sampling + normal map + rim
  godot/lighting_recipe.gd    day/dark environments, sun, tilt-shift camera
  godot/walkable_walls.gd     walkable rectangles -> collision, occlusion check, enemy clamping
  godot/autotest_skeleton.gd  muted scripted playthrough with screenshots and STUCK detection
```

Python templates need `numpy`, `opencv-python` and `pillow`. Godot templates were checked with Godot 4.7.

## Credits

- The structure of the video prompt is adapted from [h3-character-studio](https://github.com/winkidney/h3-character-studio) (MIT).
- The ideas were developed while making a small HD-2D RPG prototype with Claude Code, Codex image generation and a locally run MiniMax H3.

## License

MIT
