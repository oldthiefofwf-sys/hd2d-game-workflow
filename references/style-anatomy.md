# Style anatomy: what makes HD-2D read as HD-2D

The look comes from contrast: **crisp flat pixel sprites** inside a **soft, lit, atmospheric 3D world**.
Every decision below serves that contrast.

## Layer 1: Pixel sprites

- One pixel density for everything. Example: a 1.7 m character is about 112 art pixels tall (≈66 px/m). Props can be slightly chunkier (≈56 px/m) so they read as hand-painted.
- Limited palette per asset (48-64 colors), shared across all frames of one character so colors do not flicker.
- 1px dark outline in a warm dark color (not pure black), e.g. `#281830`.
- Lighting baked into the art should be soft and from the top-left. Real-time lights add the rest.

## Layer 2: The 3D world

- Low-poly boxes and cylinders with **pixel textures** sampled nearest-neighbor with mipmaps.
- Ground is large planes with tiled textures. Variation comes from thousands of tiny grass and flower sprites drawn with MultiMesh, not from the texture.
- Keep geometry simple. The lighting does the heavy lifting.

## Layer 3: Light that respects flat sprites

- **Sun**: low (≈30-35° elevation), warm (≈`#FFCC8F`), from the front side so shadows stretch diagonally away from the camera. Shadows that are *visible on the ground* are most of the "3D" feel.
- **Ambient**: cool blue-violet. Lit side warm, shadow side cool is the classic contrast.
- **Sprite normals**: a "pillow" normal map from the alpha distance field. A side light then gives sprites a light side and a dark side.
- **Rim light** on sprites (small amount) separates them from the background.
- **SSAO** for contact shadows and **SSIL** for light bounce, both modest.
- Point lights (lamps, crystals, campfires) with short range. Cap emission so bloom does not blow out.

## Layer 4: Camera

- Low angle, narrow FOV (≈24°), placed far away. This is close to orthographic, so sprites keep their proportions.
- Fixed orientation. It only follows the player (smoothly) and never rotates. This keeps billboards readable and lets you design for one view direction.
- **Tilt-shift DOF**: blur near (foreground bushes) and far (background), keep the middle band sharp. This is the single strongest "diorama" cue.

## Layer 5: Atmosphere

- Bloom with soft-light blend and a threshold just below 1.
- Distance fog tinted warm by day; volumetric fog for light shafts and halos around lamps.
- Drifting particles (pollen by day, motes in caves).
- Cloud shadows: a large, slowly scrolling, semi-transparent texture projected on the ground.
- A painted backdrop far behind the map, tinted to the fog color.

## Composition rules

- Foreground: only low things (short bushes, grass). Never big trees between camera and player.
- Background: tall trees, buildings, and a backdrop peeking through gaps.
- Color grading: a little more saturation and contrast after tonemapping (ACES).
- Different areas get different environments (day meadow vs. dark cave). Swap the Environment resource and sun settings on region change.

## Diagnosing

| Symptom | Likely cause |
|---|---|
| "Looks like a flat 2D game" | No visible ground shadows, sun too high, no DOF |
| "Looks too 3D / plasticky" | Smooth textures, too many polygons, specular too high, no pixel sampling |
| Sprites shimmer when moving | Nearest sampling at non-integer scale; use pixel-smooth sampling |
| Glowing things are white blobs | Emission + point light + bloom stacking; cap emission |
| Scene is muddy | Ambient too strong vs. sun; reduce ambient, raise contrast |
