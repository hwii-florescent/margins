extends RefCounted
## The single source of truth for a drawing's state.
## OUTLINE --color()--> COLORED (asleep) --toot()--> AWAKE <--toot()--> FROZEN; fade() → OUTLINE.

enum State { OUTLINE, COLORED, AWAKE, FROZEN }

var state: State = State.OUTLINE


## Wren's crayon. Only outlines can be colored in.
func color() -> bool:
	if state != State.OUTLINE:
		return false
	state = State.COLORED
	return true


## Ollie's kazoo: wakes a colored or frozen drawing, freezes an awake one. Outlines ignore it.
func toot() -> bool:
	match state:
		State.COLORED, State.FROZEN:
			state = State.AWAKE
		State.AWAKE:
			state = State.FROZEN
		_:
			return false
	return true


func fade() -> void:
	state = State.OUTLINE


func is_solid() -> bool:
	return state != State.OUTLINE


func is_moving() -> bool:
	return state == State.AWAKE
