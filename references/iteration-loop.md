# The iteration loop: autoplayer → screenshots → look → fix

Building a game with an AI agent works only if the agent can *see* the result. The autoplayer is how it sees.

## Autoplayer design

Activated by a command-line flag (`-- --autotest`), as an autoload that does nothing otherwise.

- **Input injection**: `Input.parse_input_event(InputEventAction)` for taps, `Input.action_press(action, strength)` for analog walking toward a target.
- **`walk_to(target, tol)`**: steer toward the target, wait while the world is busy (dialogue or battle), detect "stuck" (no movement for about 1 s), log `STUCK at X going to Y`, then teleport so the run can continue. Stuck lines are the main map-bug signal.
- **`go(waypoints)`**: walk a list of waypoints and wait for idle at each one.
- **`talk_at(points)`**: approach the last point with a *tight* tolerance, then interact. A loose tolerance silently misses interaction radii.
- **Dialogue**: auto-advance while a dialogue is active.
- **Battles**: a simple policy that uses healing items when HP is low, uses skills most of the time, and focuses the weakest target.
- **Menus**: open each page, screenshot, cancel. Check that cancel actually closes the menu (log it).
- **Logging**: quests, flags, items, party levels and collectible counts at checkpoints, and a final `COMPLETE` line with summary stats.
- **A hard timeout** so a broken run always exits.

## Run settings

- Muted: `--audio-driver Dummy`, and mute the Master bus in the autoplayer too.
- `Engine.time_scale = 2.5` for speed. Take screenshots after `RenderingServer.frame_post_draw`.
- Run in the background and read the log when it ends. A full playthrough of a 30-40 minute game takes about 5 minutes.
- Modes: `--quick` (first area only), full, and `--animcap` (normal speed, crop around the player every frame, to inspect animation).

## Looking at results

- Merge screenshots into 2-column contact sheets (e.g. 8 shots at 800×450). One image shows a whole area.
- Look for:
  - occlusion of the player
  - flat or overexposed lighting
  - labels overlapping
  - props floating or clipping
  - tiny or invisible NPCs
  - enemies in the wrong area
  - the minimap matching the terrain
- Grep the log for `ERROR` and `SCRIPT ERROR` too. An error printed every frame (for example a lambda capturing a freed node) can slow the game so much that unrelated steps time out.

## Telling test bugs from game bugs

| Log symptom | Usually |
|---|---|
| Quest state didn't change after `talk_at` | Stopped outside the interaction radius (test tolerance) |
| STUCK at a corner between two rectangles | The diagonal path clips a wall corner; add a waypoint (if players could hit it too, widen the overlap) |
| STUCK everywhere in one area | Walkable rectangles don't overlap at a junction (real bug) |
| Timeout while a menu is open | Cancel input not reaching the menu, or the frame rate collapsed from error spam |
| Expected STUCK | Story blockers and teleports. Document them so nobody "fixes" them |

## Per-change routine

1. Make the change (art, code, layout).
2. Re-import if assets or classes were added.
3. Run quick or full muted autotest.
4. Read the log summary, then view the contact sheets.
5. Fix and repeat. Only then show the user, with a screenshot sheet.
