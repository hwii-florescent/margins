extends "res://tests/support/test_case.gd"
## Each player's HUD corner shows downed (with revive progress), carrying and holding, on the
## host and on an online client that only mirrors the host's snapshots.

const Sim = preload("res://tests/support/sim.gd")
const LevelBuilder = preload("res://scripts/level/level_builder.gd")
const Carriable = preload("res://scripts/game/moves/carriable.gd")
const Heavy = preload("res://scripts/game/moves/heavy.gd")
const Snapshot = preload("res://scripts/net/snapshot.gd")
const Hud = preload("res://scripts/ui/hud.gd")


## Flat 20 × 40 m floor, players at z = 2 (Wren x −0.6, Ollie x 0.6), a box in front of Wren
## and a trunk ahead of Ollie.
func _arena(offset := Vector3.ZERO) -> Node3D:
	var level := LevelBuilder.new_level()
	level.position = offset
	level.add_child(LevelBuilder.box_body(Vector3(0, -1, -10), Vector3(20, 2, 40)))
	level.game_state.checkpoints.append(LevelBuilder.spawns(0.0, 2.0))
	LevelBuilder.add_players(level, {})
	var box: RigidBody3D = Carriable.new()
	box.name = "Box"
	box.position = Vector3(-0.6, 0.25, 1.0)
	level.add_child(box)
	var trunk: CharacterBody3D = Heavy.new()
	trunk.name = "Trunk"
	trunk.position = Vector3(4.0, 0, 0)
	level.add_child(trunk)
	return own(level)


func _hud(level: Node3D) -> CanvasLayer:
	var hud: CanvasLayer = own(Hud.new())
	hud.bind(level)
	return hud


func test_corners_show_carrying_holding_and_downed() -> void:
	var sim := Sim.new(self)
	sim.level = _arena()
	await sim.step(20)
	var hud := _hud(sim.level)
	assert_eq(hud.wren_status_text(), "WREN", "nothing going on")
	await sim.tap("p1_grab")
	hud.refresh()
	assert_eq(hud.wren_status_text(), "WREN · carrying")
	assert_eq(hud.ollie_status_text(), "OLLIE", "only the carrier's corner")
	# Ollie walks up to the trunk and holds grab on it.
	sim.player("p2").teleport(Vector3(4.0, 0.1, 1.2))
	await sim.step(10)
	Input.action_press("p2_grab")
	await sim.step(5)
	hud.refresh()
	assert_eq(hud.ollie_status_text(), "OLLIE · holding")
	Input.action_release("p2_grab")
	await sim.step(5)
	hud.refresh()
	assert_eq(hud.ollie_status_text(), "OLLIE", "let go")
	# Wren goes down; Ollie revives her halfway.
	sim.player("p1").knock_down()
	hud.refresh()
	assert_eq(hud.wren_status_text(), "WREN · DOWNED · revive 0%", "down (and the box dropped)")
	sim.player("p2").teleport(sim.player("p1").global_position + Vector3(0.8, 0, 0))
	await sim.step(5)
	Input.action_press("p2_grab")
	await sim.step(60)
	hud.refresh()
	assert_true(hud.wren_status_text().begins_with("WREN · DOWNED · revive "), hud.wren_status_text())
	var pct := int(hud.wren_status_text().get_slice("revive ", 1).trim_suffix("%"))
	assert_near(pct, 50.0, 5.0, "about half after 1 of 2 s")
	await sim.step(70)
	Input.action_release("p2_grab")
	hud.refresh()
	assert_eq(hud.wren_status_text(), "WREN", "revived")


func test_online_client_corners_mirror_the_host() -> void:
	var sim := Sim.new(self)
	sim.level = _arena()
	var client := _arena(Vector3(100, 0, 0))  # side by side in one world, never touching
	Snapshot.make_mirror(client)
	await sim.step(20)
	var hud := _hud(client)
	var sync := func(): Snapshot.apply(client, Snapshot.encode(sim.level)); hud.refresh()
	await sim.tap("p1_grab")
	sync.call()
	assert_eq(hud.wren_status_text(), "WREN · carrying", "carrying comes from the host")
	sim.player("p2").teleport(Vector3(4.0, 0.1, 1.2))
	await sim.step(10)
	Input.action_press("p2_grab")
	await sim.step(5)
	sync.call()
	assert_eq(hud.ollie_status_text(), "OLLIE · holding", "holding comes from the host")
	Input.action_release("p2_grab")
	sim.player("p1").knock_down()
	sim.player("p2").teleport(sim.player("p1").global_position + Vector3(0.8, 0, 0))
	await sim.step(5)
	Input.action_press("p2_grab")
	await sim.step(60)
	sync.call()
	assert_eq(hud.wren_status_text(), "WREN · DOWNED · revive %d%%" % int(sim.player("p1").revive_progress / 2.0 * 100.0),
		"revive progress comes from the host")
	assert_eq(hud.ollie_status_text(), "OLLIE")
	Input.action_release("p2_grab")
