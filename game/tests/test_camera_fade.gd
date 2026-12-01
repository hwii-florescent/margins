extends "res://tests/support/test_case.gd"
## Camera fade: a wall that pushes a camera close turns its own character see-through on that
## camera's view only; the other camera keeps seeing the solid character, and it comes back.

const FollowCamera = preload("res://scripts/render/follow_camera.gd")
const Player = preload("res://scripts/game/player.gd")
const LevelBuilder = preload("res://scripts/level/level_builder.gd")
const Looks = preload("res://scripts/render/looks.gd")


func _player(root: Node3D, id: String, pos: Vector3) -> CharacterBody3D:
	var p: CharacterBody3D = Player.new()
	p.player_id = id
	root.add_child(p)
	p.teleport(pos)
	return p


func _camera(root: Node3D, p: Node3D) -> Camera3D:
	var c: Camera3D = FollowCamera.new()
	c.target = p
	root.add_child(c)
	c.snap()
	return c


## The figure's parts that `camera` draws: [solid, see-through] counts.
func _seen_by(camera: Camera3D, p: Node3D) -> Array:
	var solid := 0
	var ghost := 0
	for m in p.get_node("Visual/Body").find_children("*", "GeometryInstance3D", true, false):
		if not m.is_visible_in_tree() or m.layers & camera.cull_mask == 0:
			continue
		var mat: BaseMaterial3D = m.material_override
		if mat.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED and mat.albedo_color.a == 1.0:
			solid += 1
		else:
			ghost += 1
	return [solid, ghost]


func test_wall_close_behind_fades_only_on_own_view() -> void:
	var root: Node3D = own(Node3D.new())
	root.add_child(LevelBuilder.box_body(Vector3(0, -0.5, 0), Vector3(40, 1, 40)))
	var wren := _player(root, "p1", Vector3(0, 0.1, 0))
	var ollie := _player(root, "p2", Vector3(10, 0.1, 0))  # clear of the wall below
	var wren_cam := _camera(root, wren)
	var ollie_cam := _camera(root, ollie)
	await wait_physics_frames(3)
	var parts: int = _seen_by(wren_cam, wren)[0]
	assert_true(parts >= 8, "Wren's view shows her figure (%d parts)" % parts)
	assert_eq(_seen_by(wren_cam, wren), [parts, 0], "solid on her view")
	assert_eq(_seen_by(ollie_cam, wren), [parts, 0], "solid on Ollie's view")
	# A wall 1 m behind Wren: her arm is pushed under FADE_ARM.
	var wall := LevelBuilder.box_body(Vector3(0, 2, 1.0), Vector3(12, 6, 0.5))
	root.add_child(wall)
	await wait_physics_frames(3)
	assert_true(wren_cam.arm_length < FollowCamera.FADE_ARM, "arm pulled in (%.2f)" % wren_cam.arm_length)
	assert_eq(_seen_by(wren_cam, wren), [0, parts], "see-through on her own view")
	assert_eq(_seen_by(ollie_cam, wren), [parts, 0], "Ollie's view still shows her solid")
	assert_eq(_seen_by(ollie_cam, ollie)[1], 0, "Ollie's own figure is untouched")
	assert_eq(_seen_by(wren_cam, ollie)[1], 0, "and solid on Wren's view")
	var shared: BaseMaterial3D = Looks.toon("wren")
	assert_eq(shared.transparency, BaseMaterial3D.TRANSPARENCY_DISABLED, "the shared material is unchanged")
	assert_eq(shared.albedo_color.a, 1.0)
	# The wall goes: the arm grows back past FADE_ARM and she is solid again.
	wall.free()
	await wait_physics_frames(60)
	assert_true(wren_cam.arm_length > FollowCamera.FADE_ARM, "arm back out (%.2f)" % wren_cam.arm_length)
	assert_eq(_seen_by(wren_cam, wren), [parts, 0], "solid again on her view")
	assert_eq(_seen_by(ollie_cam, wren), [parts, 0], "and on Ollie's")


func test_downed_fade_still_works_while_view_faded() -> void:
	var root: Node3D = own(Node3D.new())
	root.add_child(LevelBuilder.box_body(Vector3(0, -0.5, 0), Vector3(40, 1, 40)))
	root.add_child(LevelBuilder.box_body(Vector3(0, 2, 1.0), Vector3(12, 6, 0.5)))
	var wren := _player(root, "p1", Vector3(0, 0.1, 0))
	var wren_cam := _camera(root, wren)
	var other_cam := _camera(root, _player(root, "p2", Vector3(6, 0.1, 0)))
	await wait_physics_frames(3)
	wren.knock_down()
	await wait_physics_frames(10)
	var seen: Array = _seen_by(other_cam, wren)
	assert_eq(seen[0], 0, "downed: see-through on the other view too")
	assert_true(seen[1] >= 8)
	assert_eq(_seen_by(wren_cam, wren)[0], 0, "and on her own")
