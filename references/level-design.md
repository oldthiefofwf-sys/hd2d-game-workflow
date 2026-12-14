# Level layout for a fixed-camera 2.5D game

## From a corridor to a place

A single road from left to right feels like a corridor. To make an area worth exploring:

- **Main path plus loops**: side paths that leave the main road and rejoin it later (a hill loop, a lakeside loop).
- **Optional dead ends with a payoff**: a hidden chest behind houses, a riverbank beyond a bridge, an overlook.
- **Gates that unlock**: a story event blocks one exit, a sealed door opens after a puzzle.
- **Landmarks** visible from a distance: a watchtower, a windmill, a crystal spring. Players navigate by them.
- Aim for each area to be 2-3× the size of the linear version, with 20-40% of the walkable area optional.

## Reward types (mix them)

| Type | Purpose |
|---|---|
| Chests (normal and rare) | Immediate payoff for side paths |
| Collectibles with a counter (e.g. 10 shards) | Long-term goal; traded at a vendor |
| Small side quests (find a lost cat, clear a field) | Gives NPCs a reason to exist, teaches systems such as equipment |
| Elite enemies guarding loot | Optional challenge, visible from afar with a name tag |
| Puzzles (light 3 pillars, pull a lever to enable a minecart) | Turn a dungeon into a hub with branches |

## Fixed camera constraints

The camera looks "north" from the south.

- **Nothing tall directly south of walkable ground.** It would hide the player. Check this automatically: for a candidate tree position, test whether any walkable point lies within ≈11 m north of it. If so, don't place it (`would_occlude()`).
- Walkable spaces behind buildings are a trap: the building hides them. Put hidden areas *beside* buildings (a side passage), not behind.
- Low hedges (≈1.2 m) can sit south of paths. The line of sight is high enough.
- North edges of areas can hold tall trees, cliffs and backdrops freely.

## Mazes and hubs

- Hedge maze: parallel rows with the gap alternating left and right. Cheap to build, and readable from this camera.
- Dungeon hub: a central room with a healing point, three wings, one sealed door. Each wing ends in a puzzle piece. One wing is reachable only by a vehicle (minecart) after a switch elsewhere.

## Minimap

- Corner minimap, revealed as you walk (fog of war), using the same walkable rectangles.
- Icons: chests (until opened), collectibles, quest givers (while they have something new), exits, elites, puzzle state.
- It makes branching maps comfortable. Without one, loops feel like getting lost.

## Balance after expanding

More optional content means more battles and higher levels at the boss. Re-check:

- XP curve: a quadratic term keeps levels in a sensible band whether the player clears everything or skips most of it.
- Boss HP and damage, relative to the full-clear level.
- Item economy: what a full clear gives vs. what the boss fight needs.

Let the autoplayer do a full clear and log levels at the boss.
