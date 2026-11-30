extends RefCounted
## Prologue · The Attic: Hands only: carry the trunk together, hold the ladder, hold the flashlight.
## Placeholder until it is built: a flat platform and a goal.

const LevelBuilder = preload("res://scripts/level/level_builder.gd")


static func build() -> Node3D:
	return LevelBuilder.placeholder()
