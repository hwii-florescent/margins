# Piece H · Orbit cameras

Each player's camera now orbits their own character, and movement follows the camera.

## Controls

| Who | Turn (360°) | Tilt (clamped) |
|---|---|---|
| Any player on a pad | Right stick X (own pad only, 0.2 deadzone) | Right stick Y (up = look up) |
| Wren on the keyboard | Mouse (click the game to capture it, Esc releases), or Z / C | Mouse, or T (up) / G (down) |
| Ollie on the keyboard | [ / ] | P (up) / L (down) |

- The mouse only ever turns Wren's camera, and only while she is not on a pad (`InputSetup.pad_of["p1"] < 0`).
- No key clashes with any existing binding or `start` (checked in `test_camera.gd`).
- New actions: `<id>_look_left/right/up/down` (in `InputSetup.ACTIONS`, so `_bind_pad` binds and clears them like the rest).

## How it works

- `game/scripts/render/follow_camera.gd`: orbit around a pivot 1.2 m above the feet at 7.2 m. The view tilts 9° above the
  pivot so the player sits low in frame with the path ahead visible; the default (yaw 0, pitch 22°) is close to the old fixed view.
  A sphere cast (radius 0.3, world layer 1) works as the spring arm: it shortens at once next to walls or floors and grows back smoothly.
  Mouse input comes from the root window's `window_input` signal, because SubViewports don't receive mouse motion.
  `snap()` (new level) resets the view behind the player.
- `game/scripts/game/player.gd`: new `camera_yaw` (radians, 0 = along −Z, positive = left). Move input is rotated by it; the
  camera writes it every frame. Aim assist still uses `facing`. At yaw 0 nothing changes, so all older tests pass unchanged.

## Tuning (constants at the top of follow_camera.gd)

DISTANCE 7.2 · PIVOT_HEIGHT 1.2 · DEFAULT_PITCH 22° · pitch range −10°…65° · TURN_SPEED 3.0 rad/s · PITCH_SPEED 1.8 rad/s ·
MOUSE_SENSITIVITY 0.004 rad/px · ARM_RADIUS 0.3 · FOLLOW_RATE 8 · EXTEND_RATE 4.

## Tests

`game/tests/test_camera.gd` (8 tests): look actions turn and tilt only the owner's camera, the right stick of a player's own pad turns
it, pitch is clamped, forward at yaw 90° moves along −X, mouse motion turns only Wren on the keyboard (not a pad Wren, never Ollie),
the spring arm shortens next to a wall, snap resets the view, and no two keyboard bindings share a key. Full suite: 28 files, 0 failed.

## Notes for other pieces

- **Online (piece F):** `camera.camera_yaw` / `camera.camera_pitch` and `player.camera_yaw` are plain properties. The camera
  overwrites `player.camera_yaw` every frame, so on the host set the remote player's **camera** `camera_yaw` (from the client's
  values), not the player's, or the host camera will reset it.
- **HUD / docs (F, orchestrator):** the controls table above is the player-facing text; hud.gd and README were not touched.
- Headless tests can't capture the mouse, so the camera has `require_capture` (default true); the tests set it to false.

## Partial / not done

- No over-the-shoulder aim view (LT) and no mouse-click tool use. Manual aim is out of scope.
- No collision-based fade of the character when the arm is very short (minimum arm length is 0.6 m).
