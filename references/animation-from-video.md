# Animation from AI video

Goal: turn a reference-to-video model's clip into a clean, looping, direction-aware sprite animation that matches movement speed.

## Inputs

- Turnaround sheet (front / side / back) from the image model.
- Cut each view out and place it on a fixed canvas (e.g. 512×512) **on a green background with the feet on a fixed baseline**. This becomes the first-frame guide.
- Also pass the whole turnaround as an identity reference ("only for checking identity and costume, do not show the sheet layout").

Only three directions are needed (S, W, N). East is W mirrored. Mirror the normal map's X too.

## Prompt structure

A structure that works with reference-to-video models (adapted from h3-character-studio, MIT):

```
subject_definitions: <Subject 1> is the character in <Picture 1>. Style, proportions, facing follow <Picture 1>.
  <Picture 2> is the turnaround, identity only, never shown.
  <Picture 1> is the first (and last) frame reference of [Shot 1].
summary: [keyframe completion + reference generation] <Subject 1> <does X> in a fixed shot.
retention_analysis: <Subject 1>: fully_preserved - keep proportions, outline, face, hair, costume, colors.
detailed_description: clean anime style, stable colors and lines, only one character.
  [Shot 1] fixed full-body framing, <facing>. Background is uniform #00FF00 from first to last frame, no ground, no shadow.
  <motion description>
  <ending line>
```

- **One-shot actions**: guide both first and last frame with the idle pose. Ending line: "at the end, naturally return to the pose of <Picture 1>."
- **Locomotion**: guide the first frame only. The motion text stresses "walking on a treadmill in place, body centerline and foot baseline stay fixed, N steps per second, even rhythm, left and right steps symmetric, left foot stays under the left hip". Ending line: "same cadence until the very last frame, never stops."
- Always add: "no magic effects, particles, text or extra objects" unless the action needs them.
- Derive the seed from the job name so re-runs are reproducible. Change the name suffix to reroll.

## Processing

1. Key out the green (soft threshold plus despill).
2. Scale all frames with one factor so the character height in art pixels is constant across every animation.
3. Quantize with a palette shared by all frames of the clip, then add the outline.
4. Build normal maps per frame.
5. Pack into an atlas plus a json entry: `{frames, fps, loop, stride}`.

### One-shot actions

Take every 3rd frame (24 fps → 8 fps). Pixel art reads better at low frame rates, and it hides line boil.

### Locomotion loops (`templates/python/gait_cycle.py`)

1. Skip the start-up frames (the clip starts from a standing pose).
2. For each candidate period P in a plausible range (walk ≈ 16-34 frames at 24 fps, run ≈ 10-24), measure how similar frame *i* is to frame *i+P*. Use downsampled luminance × alpha, weight the legs (lower half) double.
3. Pick the P with the lowest mean difference, and the start with the best seam.
4. Sample *k* frames evenly over one period (walk 12, run 10).
5. Rotate the cycle so the frame most similar to the idle pose is frame 0. If you have no "back idle", the back-facing character can hold that frame when standing still.

## Sync with movement: distance-driven playback

- Each loop stores `stride` = meters travelled per full cycle (e.g. walk 1.9, run 2.6 for a chibi character).
- Every physics frame: `phase += distance_moved / stride`. The frame index is `floor(phase * frame_count)`.
- Use a minimum advance (e.g. 35% of walking speed) so the animation does not freeze when the player pushes against a wall.
- Keep `phase` across direction changes and between walk and run, so the gait does not restart.
- Play footstep sounds when the phase crosses 0 and 0.5.
- Sliding feet: decrease stride. Frantic legs: increase it.

## Facing hysteresis

With diagonal input, choose horizontal vs. vertical facing with a bias. Switch only when the other axis is clearly bigger (e.g. ×1.25), otherwise keep the current facing. This removes S/W flicker on diagonals.

## Known limits

- AI video redraws lines each frame, so there is slight "line boil". Fewer frames reduce it; hand-fixing key frames removes it.
- Complex motions (turning around, two-handed weapons) may need several seeds.
- Generation can take the entire GPU. Don't run the game engine at the same time on small GPUs.
