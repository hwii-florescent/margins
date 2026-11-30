# Piece H · Player-controlled orbit cameras
Worktree `/Users/hwiii/Github/margins-wt/camera`, branch `gp/camera`.

You own: `game/scripts/render/follow_camera.gd`, `game/scripts/core/input_setup.gd` (look actions only; keep everything piece A added), the movement-basis lines in `game/scripts/game/player.gd` (`_physics_process` input-to-direction only; piece G owns the visuals), tests `game/tests/test_camera*.gd`. Do not edit main.gd (piece F owns it): main.gd builds one FollowCamera per player and sets `target`, so all camera behavior lives in follow_camera.gd.

Build (docs/02 "Camera & screen": full 3D, third-person, free camera for exploring):
1. Each player's camera orbits its own character: turn left/right (full 360°) and up/down (pitch clamped to a comfortable range), at a fixed distance with a spring arm so it never clips into walls or floors.
2. Controls: gamepad right stick X/Y for that player's own pad (bind in InputSetup._bind_pad like the other actions, with the deadzone); keyboard Wren uses the mouse (captured after clicking the game, Esc releases it) plus two-key fallbacks; keyboard Ollie uses keys that don't clash with the existing P2 keys (arrows, Right Shift, /, ., ;, '). Check InputSetup for every key already used before choosing.
3. Movement follows the camera: `player.camera_yaw` (radians, default 0 = looking along −Z) rotates the stick/keys direction. Default 0 keeps every existing test's behavior. The camera sets camera_yaw each frame.
4. Aim assist keeps using `player.facing`. Gameplay is unchanged when nobody touches the camera.
5. Online (piece F): expose `camera_yaw` (and `camera_pitch` on the camera) as plain properties; F sends the client's values to the host.
6. Tests with simulated input: right-stick/look actions change yaw and pitch, pitch is clamped, holding forward with camera_yaw = 90° moves the player along −X, a mouse motion event turns only Wren's camera when she's on the keyboard, and the spring arm shortens next to a wall.
Keep every existing test passing.

## Rules for every piece
- Work only in your worktree; first `cd` there. Godot 4.7.2 is on PATH as `godot`. Read plan.md (the contract) first, then the existing code you build on.
- Gray-box quality: simple meshes from Looks/Palette, readable ▲/● cues, levels as data. Gameplay over polish.
- Every co-op challenge must be impossible alone; prove at least one per chapter in a test.
- Commit early and often on your branch. Full test suite must pass before your final commit.
- Hard stop for new work: **03:15 ET**. Then commit what passes, write your notes file, and `perch report`.
- Out of scope: final art, audio, story, bosses/set pieces for Chapters 2–6, double jump, manual aim, online (except piece F).
- Never push, merge, rebase other branches, or edit files another piece owns. If you need a change in someone else's file, say so in your report instead.
- Stop and report blocked only for a failure you can't explain after real diagnosis.
