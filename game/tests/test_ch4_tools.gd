extends "res://tests/support/test_case.gd"
## Chapter 4 tool rules: the Clicky Pen flips every inked thing in reach; the Desk Lamp lights props
## it is aimed through, casting solid shadows on the far face of the page, unless solid ink blocks it.

const Registry = preload("res://scripts/chapters/registry.gd")
const InkBlock = preload("res://scripts/chapters/ch4/ink_block.gd")
const ShadowCaster = preload("res://scripts/chapters/ch4/shadow_caster.gd")
const ClickyPen = preload("res://scripts/chapters/ch4/clicky_pen_tool.gd")
const DeskLamp = preload("res://scripts/chapters/ch4/desk_lamp_tool.gd")


func test_click_flips_every_inked_thing_in_reach_only() -> void:
	var root: Node3D = own(Node3D.new())
	var near_solid: Node3D = InkBlock.new(Vector3(0, 0, -3), Vector3(2, 1, 2), true)
	var near_clear: Node3D = InkBlock.new(Vector3(3, 0, 0), Vector3(2, 1, 2), false)
	var far: Node3D = InkBlock.new(Vector3(0, 0, -30), Vector3(2, 1, 2), true)
	for b in [near_solid, near_clear, far]:
		root.add_child(b)
	var wren: Node3D = Node3D.new()
	root.add_child(wren)
	var pen: Node = ClickyPen.new()
	root.add_child(pen)
	pen.drawings = [near_solid, near_clear, far]
	await wait_physics_frames(1)
	pen.use(wren)
	assert_false(near_solid.solid, "solid → see-through")
	assert_true(near_clear.solid, "see-through → solid")
	assert_true(far.solid, "out of reach: unchanged")
	assert_true(near_solid.body.get_child(0).disabled, "see-through has no collision")
	assert_false(near_clear.body.get_child(0).disabled, "solid collides")
	pen.use(wren)
	assert_true(near_solid.solid and not near_clear.solid, "a second click flips them back")
	assert_eq(pen.clicks, 2)
	var copy: Node3D = InkBlock.new(Vector3.ZERO, Vector3.ONE, true)
	root.add_child(copy)
	copy.net_set(near_clear.net_get())
	assert_false(copy.solid, "net_set restores the look")


func test_lamp_casts_shadows_on_the_far_face_of_the_page() -> void:
	var root: Node3D = own(Node3D.new())
	var pencil: Node3D = ShadowCaster.new(Vector3(1.0, 2.0, -5.0), Vector3(0.3, 0.3, 1.8))
	root.add_child(pencil)
	var lamp: Node = DeskLamp.new()
	root.add_child(lamp)
	lamp.drawings = [pencil]
	var origin := Vector3(4.3, 1.2, -5.0)
	assert_true(lamp.shine(origin, Vector3(-1, 0, 0)).is_empty(), "off: no light")
	assert_false(pencil.lit)
	lamp.use(null)
	assert_eq(lamp.shine(origin, Vector3(-1, 0, 0)).size(), 1, "on and facing the page: lit")
	assert_true(lamp.hud_text().ends_with("On · face the page"), "HUD: on")
	assert_true(pencil.lit)
	var center: Vector3 = pencil.shadow.global_position
	assert_near(center.x, -0.1 - ShadowCaster.SHADOW_DEPTH / 2.0, 0.001, "on Wren's face of the page")
	assert_near(center.y, 2.0, 0.001, "at the prop's height")
	assert_near(center.z, -5.0, 0.001, "straight across")
	assert_false(pencil.shadow.get_child(0).disabled, "lit shadow is solid")
	lamp.shine(origin, Vector3(-1, 0, -1).normalized())
	assert_near(pencil.shadow.global_position.z, -6.0, 0.001, "aiming at an angle slides the shadow")
	lamp.shine(origin, Vector3(0, 0, -1))
	assert_false(pencil.lit, "facing along the page: no shadow")
	assert_true(pencil.shadow.get_child(0).disabled, "dark shadow has no collision")
	lamp.shine(origin, Vector3(1, 0, 0))
	assert_false(pencil.lit, "facing away from the page: no shadow")
	lamp.shine(Vector3(0.5, 1.2, -5.0), Vector3(-1, 0, 0))
	assert_false(pencil.lit, "a lamp between the prop and the page doesn't light it")


func test_solid_light_gate_blocks_the_beam_until_clicked_see_through() -> void:
	var root: Node3D = own(Node3D.new())
	var ruler: Node3D = ShadowCaster.new(Vector3(1.0, -0.15, -5.0), Vector3(0.3, 0.3, 12.0))
	var gate: Node3D = InkBlock.new(Vector3(2.6, 1.0, -4.0), Vector3(0.4, 4.0, 14.0), true, true)
	root.add_child(ruler)
	root.add_child(gate)
	var lamp: Node = DeskLamp.new()
	root.add_child(lamp)
	lamp.drawings = [ruler]
	lamp.blockers = [gate]
	lamp.use(null)
	var origin := Vector3(4.3, 1.2, 2.0)
	lamp.shine(origin, Vector3(-1, 0, 0))
	assert_false(ruler.lit, "solid ink stops the light")
	gate.toggle()
	lamp.shine(origin, Vector3(-1, 0, 0))
	assert_true(ruler.lit, "see-through ink lets it pass")
	var copy: Node3D = ShadowCaster.new(Vector3(1.0, -0.15, -5.0), Vector3(0.3, 0.3, 12.0))
	root.add_child(copy)
	copy.net_set(ruler.net_get())
	assert_true(copy.lit and copy.shadow.visible, "net_set restores a lit shadow")


func test_chapter_builds_with_pen_and_lamp() -> void:
	var level: Node3D = own(Registry.build("ch4"))
	await wait_physics_frames(2)
	assert_eq(level.players["p1"].tool.hud_text().split("\n")[0], "Clicky Pen")
	assert_eq(level.players["p2"].tool.hud_text().split("\n")[0], "Desk Lamp")
	for name in ["pencil_1", "pencil_4", "ruler", "ink_gate", "light_gate", "ink_bridge"]:
		assert_true(level.by_name.has(name), name)
		assert_true(level.by_name[name].is_in_group("net_sync"), name + " is synced online")
