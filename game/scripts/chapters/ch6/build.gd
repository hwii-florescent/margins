extends RefCounted
## Chapter 6 · A New Page: The Shared Brush: one steers, one paints.
## Placeholder until it is built: a flat platform and a goal.

const LevelBuilder = preload("res://scripts/level/level_builder.gd")


static func build() -> Node3D:
	return LevelBuilder.placeholder()
