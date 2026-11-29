extends "res://tests/support/test_case.gd"
## Cue markers follow the drawing state; the HUD shows Wren's crayon count.

const Sim = preload("res://tests/support/sim.gd")
const Hud = preload("res://scripts/ui/hud.gd")


func test_marker_cues_follow_the_state() -> void:
	var sim := Sim.new(self)
	sim.build()
	await sim.step(2)
	var cat := sim.drawing("caterpillar_1")
	var marker: Node = cat.get_meta("marker")
	assert_eq(marker.cue(), "wren", "outline: Wren's ▲")
	cat.color()
	assert_eq(marker.cue(), "sleeping", "asleep: Ollie's ● + Zzz")
	cat.toot()
	assert_eq(marker.cue(), "none", "awake: no cue")
	cat.toot()
	assert_eq(marker.cue(), "frozen", "frozen: Ollie's ● + ||")
	cat.fade()
	assert_eq(marker.cue(), "wren")


func test_every_drawing_has_a_marker() -> void:
	var sim := Sim.new(self)
	sim.build()
	await sim.step(2)
	for drawing in sim.level.drawings:
		assert_true(drawing.has_meta("marker"), drawing.name)


func test_hud_shows_crayon_count() -> void:
	var sim := Sim.new(self)
	sim.build()
	var hud := own(Hud.new())
	hud.bind(sim.level)
	assert_true(hud.wren_status_text().contains("0 / 2"))
	await sim.walk_to_z(["p1"], sim.drawing("caterpillar_1").tail.z + 1.0)
	await sim.tap("p1_tool")
	hud.refresh()
	assert_true(hud.wren_status_text().contains("1 / 2"))
