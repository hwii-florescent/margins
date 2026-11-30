extends RefCounted
## Doodle Duel · Hopscotch Race: Wren vs. Ollie, first to the end of the court.
## Placeholder until it is built: a flat platform and a goal.

const LevelBuilder = preload("res://scripts/level/level_builder.gd")


static func build() -> Node3D:
	return LevelBuilder.placeholder()
