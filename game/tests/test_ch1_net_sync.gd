extends "res://tests/support/test_case.gd"
## Online contract for Chapter 1: every drawing and stateful entity is in group "net_sync", and
## copying net_get() from a host level into a second (client) level with net_set() mirrors it.

const Sim = preload("res://tests/support/sim.gd")
const LevelBuilder = preload("res://scripts/level/level_builder.gd")


func test_stateful_entities_are_synced() -> void:
	var sim := Sim.new(self)
	sim.build()
	await sim.step(2)
	var synced := sim.level.get_tree().get_nodes_in_group("net_sync")
	for drawing in sim.level.drawings:
		assert_true(synced.has(drawing), drawing.name)
	for path in ["SetPiece/Rocket", "Boss/ScribbleBeast", "Boss/Gate", "Enemies/Eraser1", "Enemies/Eraser2"]:
		assert_true(synced.has(sim.level.get_node(path)), path)
	for flower in sim.level.flowers:
		assert_true(synced.has(flower), flower.name)


func test_client_mirrors_drawing_state_and_motion() -> void:
	var host := Sim.new(self)
	host.build()
	var client: Node3D = own(LevelBuilder.build())
	client.position = Vector3(100, 0, 0)  # side by side in one world, so the two levels never touch
	await host.step(2)
	var cat := host.drawing("caterpillar_1")
	cat.color()
	cat.toot()
	await host.step(40)  # halfway out
	host.drawing("lamp_1").color()
	host.drawing("lamp_1").toot()
	for node in host.level.get_tree().get_nodes_in_group("net_sync"):
		if node.has_method("net_get") and host.level.is_ancestor_of(node):
			client.get_node(host.level.get_path_to(node)).net_set(node.net_get())
	var mirror: Node = client.by_name["caterpillar_1"]
	assert_eq(mirror.state.state, cat.state.state, "awake")
	assert_near(mirror.length(), cat.length(), 0.001, "same stretch")
	await host.step(1)  # moving bodies apply their pose on the next physics step
	assert_near(mirror.body.position.z, cat.body.position.z, 0.01, "same pose")
	assert_true(client.by_name["lamp_1"].is_shining(), "the lamp shines on the client")
	assert_true(client.by_name["lamp_1"].get_meta("marker").cue() == "none", "and its cue follows")
