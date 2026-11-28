extends SceneTree
## Runs every `test_*` method of ONE test file and prints `RESULT PASS` or `RESULT FAIL`.
## Usage: godot --headless --fixed-fps 60 --path game -s res://tests/run_test_file.gd -- res://tests/test_x.gd
## Use tools/run-godot-tests.sh, which also enforces a timeout and scans the output for script errors.

const WATCHDOG_SECONDS := 150.0

var _logged_errors: Array[String] = []


class ErrorCatcher extends Logger:
	var sink: Array[String]

	func _init(target: Array[String]) -> void:
		sink = target

	func _log_error(_function: String, file: String, line: int, code: String, rationale: String,
			_editor_notify: bool, _error_type: int, _script_backtraces: Array[ScriptBacktrace]) -> void:
		sink.append("%s:%d %s %s" % [file, line, code, rationale])

	func _log_message(message: String, error: bool) -> void:
		if error:
			sink.append(message)


func _initialize() -> void:
	OS.add_logger(ErrorCatcher.new(_logged_errors))
	_run.call_deferred()


func _run() -> void:
	# Let autoloads (Palette, InputSetup) finish _ready before any test runs.
	await process_frame
	create_timer(WATCHDOG_SECONDS).timeout.connect(_on_watchdog)

	var args := OS.get_cmdline_user_args()
	if args.is_empty():
		_finish(false, "no test file given")
		return
	var path := args[0]
	var script: Script = load(path)
	if script == null or not script.can_instantiate():
		_finish(false, "could not load " + path)
		return

	var case: Node = script.new()
	root.add_child(case)
	var tests: Array[String] = []
	for method in script.get_script_method_list():
		var method_name: String = method["name"]
		if method_name.begins_with("test_") and not tests.has(method_name):
			tests.append(method_name)
	if tests.is_empty():
		_finish(false, "no test_ methods in " + path)
		return

	var failed := 0
	for test_name in tests:
		case.reset_for_test()
		var errors_before := _logged_errors.size()
		await case.call(test_name)
		case.cleanup()
		await process_frame
		var problems: Array[String] = []
		problems.append_array(case.failures)
		if case.assert_count == 0:
			problems.append("made no assertions")
		for i in range(errors_before, _logged_errors.size()):
			problems.append("engine/script error: " + _logged_errors[i])
		if problems.is_empty():
			print("  ok   %s (%d asserts)" % [test_name, case.assert_count])
		else:
			failed += 1
			print("  FAIL %s" % test_name)
			for problem in problems:
				print("       " + problem)

	_finish(failed == 0, "%d/%d tests passed in %s" % [tests.size() - failed, tests.size(), path])


func _finish(passed: bool, summary: String) -> void:
	print(("RESULT PASS " if passed else "RESULT FAIL ") + summary)
	quit(0 if passed else 1)


func _on_watchdog() -> void:
	_finish(false, "watchdog: test file still running after %d s" % WATCHDOG_SECONDS)
