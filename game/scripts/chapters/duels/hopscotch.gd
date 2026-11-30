extends RefCounted
## Doodle Duel · Hopscotch Race: Wren vs. Ollie, side by side. Hop every square of your court in order,
## first to the last square wins. Skip one and you're back at the start. Hands only.

const LevelBuilder = preload("res://scripts/level/level_builder.gd")
const Course = preload("res://scripts/chapters/duels/hopscotch_course.gd")


static func build() -> Node3D:
	var level := LevelBuilder.new_level()
	var geometry := Node3D.new()
	geometry.name = "Geometry"
	level.add_child(geometry)
	geometry.add_child(LevelBuilder.box_body(Vector3(0, -1.0, -9.5), Vector3(10.0, 2.0, 29.0)))
	var course: Node3D = Course.new()
	course.name = "Course"
	course.level = level
	level.add_child(course)
	level.game_state.checkpoints.append({"p1": course.start_position("p1"), "p2": course.start_position("p2")})
	LevelBuilder.add_players(level, {})
	return level
