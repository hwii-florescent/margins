extends RefCounted
## Wren's crayon limit: at most MAX_COLORED drawings are colored in at once.
## Coloring one more fades the oldest. Works with anything that has color() and fade().

const MAX_COLORED := 2

var colored: Array = []


## Colors `drawing` and returns the drawing that faded to make room (or null).
func color(drawing) -> Variant:
	if colored.has(drawing):
		return null
	var evicted = null
	if colored.size() >= MAX_COLORED:
		evicted = colored.pop_front()
		evicted.fade()
	drawing.color()
	colored.append(drawing)
	return evicted


func count() -> int:
	return colored.size()
