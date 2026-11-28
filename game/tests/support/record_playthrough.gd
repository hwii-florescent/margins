extends SceneTree
## Plays Chapter 1 in the real split-screen game with the input-only test bot, for a gameplay video.
## Run through tools/record-playthrough.sh (Movie Maker mode, fixed 30 fps).
## Scenes and scripts are loaded at runtime, after one frame, so autoloads (Palette, InputSetup) exist.

const WATCHDOG_SECONDS := 600.0


func _initialize() -> void:
	create_timer(WATCHDOG_SECONDS).timeout.connect(func():
		push_error("recording watchdog fired")
		quit(1))
	_run.call_deferred()


func _run() -> void:
	await process_frame
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	var host: Node = load("res://tests/support/test_case.gd").new()
	root.add_child(host)
	await _frames(60)  # title
	main.joined = {"p1": true, "p2": true}
	main._set_state("join")
	await _frames(45)
	main._set_state("playing")
	var sim = load("res://tests/support/sim.gd").new(host)
	sim.level = main.level
	await _frames(20)
	var ok := true
	for room in [sim.room1, sim.room2, sim.room3, sim.room4]:
		if not await room.call():
			ok = false
			push_error("bot got stuck")
			break
	await _frames(120)  # results screen
	quit(0 if ok else 1)


func _frames(count: int) -> void:
	for i in count:
		await process_frame
