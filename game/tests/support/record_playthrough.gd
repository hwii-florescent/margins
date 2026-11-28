extends SceneTree
## Plays Chapter 1 in the real split-screen game with the input-only test bot, for a gameplay video.
## Run through tools/record-playthrough.sh (Movie Maker mode, fixed 30 fps).

const MAIN := preload("res://scenes/main.tscn")
const Sim = preload("res://tests/support/sim.gd")
const TestCase = preload("res://tests/support/test_case.gd")


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var main: Node = MAIN.instantiate()
	root.add_child(main)
	var host: Node = TestCase.new()
	root.add_child(host)
	await _frames(60)  # title
	main.joined = {"p1": true, "p2": true}
	main._set_state("join")
	await _frames(45)
	main._set_state("playing")
	var sim := Sim.new(host)
	sim.level = main.level
	await _frames(20)
	for room in [sim.room1, sim.room2, sim.room3, sim.room4]:
		if not await room.call():
			push_error("bot got stuck")
			break
	await _frames(120)  # results screen
	quit()


func _frames(count: int) -> void:
	for i in count:
		await process_frame
