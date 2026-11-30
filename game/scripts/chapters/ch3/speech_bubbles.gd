extends "res://scripts/game/tool.gd"
## Ollie's Speech Bubbles (Chapter 3): shout to make a bubble platform in front of him (see bubble.gd).
## Max 3: a fourth pops the oldest. Only from solid ground, never from a bubble or mid-air, so he
## can't climb his own bubbles forever.

signal shouted(bubble: Node)

const Bubble = preload("res://scripts/chapters/ch3/bubble.gd")

const MAX_BUBBLES := 3
const AHEAD := 1.6        ## bubble centre this far in front of him
const LIFT := 0.15        ## bubble centre above his feet (top = feet + 0.4)

var bubbles: Array = []   ## the pool, Bubble1..Bubble3


func _init() -> void:
	display_name = "Speech Bubbles"
	for i in MAX_BUBBLES:
		var b: Node3D = Bubble.new()
		b.name = "Bubble%d" % (i + 1)
		add_child(b)
		bubbles.append(b)


func active_count() -> int:
	return bubbles.filter(func(b): return b.active).size()


func hud_text() -> String:
	return "Speech Bubbles\nBubbles %d / %d" % [active_count(), MAX_BUBBLES]


func current_target(_player: Node) -> Node:
	return null


func can_shout(player: Node) -> bool:
	return player.is_on_floor() and not (player.standing_on in bubbles)


func use(player: Node) -> Node:
	if not can_shout(player):
		return null
	var bubble: Node3D = null
	for b in bubbles:
		if not b.active:
			bubble = b
			break
	if bubble == null:
		bubble = bubbles[0]
		for b in bubbles:
			if b.age > bubble.age:
				bubble = b
		bubble.pop()
	var flat := Vector3(player.facing.x, 0, player.facing.z).normalized()
	bubble.spawn(player.global_position + flat * AHEAD + Vector3.UP * LIFT)
	shouted.emit(bubble)
	return bubble
