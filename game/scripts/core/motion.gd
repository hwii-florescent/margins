extends RefCounted
## Time-based motion curve: extend → hold at full → retract → hold curled, repeating.
## progress() is 0 (curled / bottom) to 1 (full length / top). Advance only while the drawing is awake.

var extend_time: float
var full_dwell: float
var retract_time: float
var curled_dwell: float
var start_time := 0.0  ## Where the cycle starts (and reset() returns to).
var time := 0.0


func _init(extend := 1.6, full := 1.2, retract := 1.6, curled := 0.6) -> void:
	extend_time = extend
	full_dwell = full
	retract_time = retract
	curled_dwell = curled


func period() -> float:
	return extend_time + full_dwell + retract_time + curled_dwell


func advance(delta: float) -> void:
	time = fmod(time + delta, period())


func reset() -> void:
	time = start_time


## Start (and reset) at the beginning of the curled dwell, i.e. resting before extending.
func start_resting() -> void:
	start_time = extend_time + full_dwell + retract_time
	time = start_time


func progress() -> float:
	var t := time
	if t < extend_time:
		return t / extend_time
	t -= extend_time
	if t < full_dwell:
		return 1.0
	t -= full_dwell
	if t < retract_time:
		return 1.0 - t / retract_time
	return 0.0
