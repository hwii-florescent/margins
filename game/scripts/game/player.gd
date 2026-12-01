extends CharacterBody3D
## One player (Wren = "p1", Ollie = "p2"). Reads only its own `<id>_*` actions.
## Movement is relative to the player's camera: `camera_yaw` (set by its FollowCamera) turns the
## stick/keys away from the level's forward axis (−Z); 0 = straight along −Z.
## All gameplay time advances in _physics_process.
## Shared moves: dash (along facing, cooldown), grab (pick up / throw a "carriable", hold a "heavy",
## hold a ladder, revive a downed partner by holding grab), ping (marker both screens see).

signal tool_used(target)
signal downed_changed(is_downed: bool)
signal jumped
signal dashed
signal landed  ## touched the floor after LAND_AIR_TIME or more in the air
signal pinged

const RUN_SPEED := 5.5
const ACCELERATION := 40.0
const JUMP_VELOCITY := 6.5
const GRAVITY := 20.0
const GLIDE_FALL_SPEED := 3.0
const COYOTE_TIME := 0.12
const CAPSULE_RADIUS := 0.35
const CAPSULE_HEIGHT := 1.5
const DASH_SPEED := 13.0       ## m/s along facing while dashing
const DASH_TIME := 0.16        ## ≈2 m burst; one dash per jump in the air
const DASH_COOLDOWN := 0.8
const GRAB_REACH := 1.2        ## carriable: horizontal distance from the player
const HEAVY_REACH := 0.9       ## heavy: distance from the player to its footprint
const HEAVY_SPEED := 2.5       ## walking speed while holding a heavy object
const CARRY_HEIGHT := 1.9      ## carried object's center above the feet
const THROW_VELOCITY := Vector3(0, 4.0, 0)
const THROW_FORWARD := 6.0
const CLIMB_SPEED := 3.0
const LAND_AIR_TIME := 0.25   ## shorter drops (small step-downs) make no landing sound
const REVIVE_RANGE := 1.5
const REVIVE_TIME := 2.0
const PING_RANGE := 14.0
const PING_DOWN_ANGLE := deg_to_rad(20.0)
const PingMarker = preload("res://scripts/render/ping_marker.gd")
const ReviveRing = preload("res://scripts/game/moves/revive_ring.gd")
const Looks = preload("res://scripts/render/looks.gd")
const CharacterAnimator = preload("res://scripts/render/character_animator.gd")

@export var player_id := "p1"

var tool: Node  ## CrayonTool or KazooTool, set by the level builder.
var facing := Vector3(0, 0, -1)
var standing_on: Node = null  ## The drawing under the player's feet, if any.
var downed := false  ## Knocked down (erased): can't move, jump or use the tool until revived.
var wish := Vector3.ZERO  ## This frame's move input (world space, length ≤ 1).
var camera_yaw := 0.0  ## Radians the view is turned from −Z (positive = left); move input follows it.
var carrying: Node3D = null  ## The carriable above our head.
var holding_heavy: Node3D = null  ## The heavy object we're holding this frame.
var climbing := false
var revive_progress := 0.0  ## Seconds of partner revive so far (while downed).
var dash_cooldown := 0.0  ## Seconds until the next dash.
var ping_marker: Node3D
var _dash_left := 0.0
var _dash_spent := false  ## One dash per stretch off the ground: a ground dash that carries off an edge counts.
var _coyote := 0.0
var _air_time := 0.0
var _held := {}  ## action -> was down last frame (edge detection)
var _revive_frame := -10
var _visual: Node3D
var animator: Node3D  ## CharacterAnimator posing the Visual parts.
var _mirror := {}  ## Animation flags last received by net_set (online client).
var _ring: Node3D


func _ready() -> void:
	collision_layer = 2
	collision_mask = 1 | 2
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = CAPSULE_RADIUS
	capsule.height = CAPSULE_HEIGHT
	shape.shape = capsule
	shape.position.y = CAPSULE_HEIGHT / 2.0
	add_child(shape)
	add_to_group("players")
	add_to_group("net_sync")
	_build_visual()
	_ring = ReviveRing.new()
	_ring.name = "ReviveRing"
	_ring.position.y = 1.3
	add_child(_ring)
	ping_marker = PingMarker.new(player_id)
	ping_marker.name = "Ping"
	add_child(ping_marker)


## Crayon-figure look matching the character designs: Wren = triangle + pointy bangs,
## Ollie = circle + curly hair (docs/03-art-direction.md). Parts hang off named pivots
## (Body, LegL/LegR at the hips, ArmL/ArmR at the shoulders, Head) that the Animator poses.
func _build_visual() -> void:
	_visual = Node3D.new()
	_visual.name = "Visual"
	add_child(_visual)
	var body := _node(_visual, "Body", Vector3.ZERO)
	var wren := player_id == "p1"
	for i in 2:
		var leg := _node(body, ["LegL", "LegR"][i], Vector3([-0.12, 0.12][i], 0.4, 0))
		_part(leg, _cyl(0.05, 0.05, 0.4), "graphite", Vector3(0, -0.2, 0))
	if wren:
		_part(body, _cyl(0.05, 0.36, 0.8), "wren", Vector3(0, 0.75, 0))
	else:
		_part(body, _sphere(0.37), "ollie", Vector3(0, 0.75, 0))
	var shoulder := Vector3(0.13, 1.02, 0) if wren else Vector3(0.3, 0.95, 0)
	for i in 2:
		var arm := _node(body, ["ArmL", "ArmR"][i], Vector3(shoulder.x * [-1, 1][i], shoulder.y, 0))
		_part(arm, _cyl(0.035, 0.035, 0.42), "graphite", Vector3(0, -0.21, 0))
		_part(arm, _sphere(0.065), "paper", Vector3(0, -0.45, 0))
	var head := _node(body, "Head", Vector3(0, 1.38, 0))
	_part(head, _sphere(0.27), "paper", Vector3.ZERO)
	for side in [-0.1, 0.1]:
		_part(head, _sphere(0.045), "graphite", Vector3(side, 0.04, -0.24))
	if wren:
		for a in [-0.5, 0.0, 0.5]:
			_part(head, _cyl(0.0, 0.09, 0.28), "wrenDeep", Vector3(a * 0.22, 0.28, 0.05), Vector3(-0.3, 0, -a * 0.8))
	else:
		for p in [Vector3(0, 0.24, 0.05), Vector3(-0.15, 0.18, 0.08), Vector3(0.15, 0.18, 0.08), Vector3(0, 0.12, 0.2)]:
			_part(head, _sphere(0.12), "ch2.Corrugate", p)
	# Dash speed lines: a few crayon strokes trailing behind (shown only while dashing).
	var streaks := _node(_visual, "Streaks", Vector3.ZERO)
	streaks.visible = false
	for p in [Vector3(-0.25, 0.55, 0.9), Vector3(0.2, 0.95, 1.0), Vector3(-0.05, 1.35, 0.85)]:
		var stroke := BoxMesh.new()
		stroke.size = Vector3(0.04, 0.04, 0.9)
		var mi := MeshInstance3D.new()
		mi.mesh = stroke
		mi.position = p
		mi.material_override = Looks.flat("wren" if wren else "ollie")
		streaks.add_child(mi)
	animator = CharacterAnimator.new()
	animator.name = "Animator"
	add_child(animator)


func _node(parent: Node3D, name_: String, offset: Vector3) -> Node3D:
	var n := Node3D.new()
	n.name = name_
	n.position = offset
	parent.add_child(n)
	return n


func _part(parent: Node3D, mesh: Mesh, key: String, offset: Vector3, rotation_ := Vector3.ZERO) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.position = offset
	mi.rotation = rotation_
	mi.material_override = Looks.toon(key)
	parent.add_child(mi)


static func _sphere(r: float) -> SphereMesh:
	var m := SphereMesh.new()
	m.radius = r
	m.height = r * 2.0
	return m


static func _cyl(top: float, bottom: float, h: float) -> CylinderMesh:
	var m := CylinderMesh.new()
	m.top_radius = top
	m.bottom_radius = bottom
	m.height = h
	return m


func _physics_process(delta: float) -> void:
	var input := Vector2(
		Input.get_action_strength(player_id + "_right") - Input.get_action_strength(player_id + "_left"),
		Input.get_action_strength(player_id + "_back") - Input.get_action_strength(player_id + "_forward"))
	if downed:
		input = Vector2.ZERO
	if input.length() > 1.0:
		input = input.normalized()
	wish = Vector3(input.x, 0.0, input.y).rotated(Vector3.UP, camera_yaw)
	if wish.length() > 0.1:
		facing = wish.normalized()
	_visual.rotation = Vector3(0, atan2(-facing.x, -facing.z), PI / 2.0 if downed else 0.0)

	dash_cooldown = maxf(dash_cooldown - delta, 0.0)
	var can_dash := dash_cooldown == 0.0 and carrying == null and holding_heavy == null and not climbing
	if _edge("dash") and can_dash and not _dash_spent:
		_dash_left = DASH_TIME
		dash_cooldown = DASH_COOLDOWN
		_dash_spent = true
		dashed.emit()

	if _dash_left > 0.0:
		_dash_left -= delta
		velocity = facing * DASH_SPEED  # flat burst: no gravity while dashing
		if _dash_left <= 0.0:
			velocity = wish * RUN_SPEED  # back to running, no slide-out
	else:
		var speed := HEAVY_SPEED if holding_heavy != null else RUN_SPEED
		velocity.x = move_toward(velocity.x, wish.x * speed, ACCELERATION * delta)
		velocity.z = move_toward(velocity.z, wish.z * speed, ACCELERATION * delta)

	var jump_down := not downed and carrying == null and Input.is_action_pressed(player_id + "_jump")
	var jump_pressed := _edge("jump") and jump_down

	var ladder := _ladder()
	climbing = ladder != null and input.y < -0.5 and not grab_held() and ladder.is_held_for(self)
	if is_on_floor():
		_coyote = COYOTE_TIME
		if _dash_left <= 0.0:
			_dash_spent = false  # refilled only by landing after the dash ends
	else:
		_coyote = maxf(_coyote - delta, 0.0)
		if _dash_left <= 0.0:
			velocity.y -= GRAVITY * delta
		if jump_down and velocity.y < -GLIDE_FALL_SPEED:
			velocity.y = -GLIDE_FALL_SPEED  # paper glide
	if climbing:
		velocity.y = CLIMB_SPEED
	if jump_pressed and _coyote > 0.0:
		velocity.y = JUMP_VELOCITY
		_coyote = 0.0
		jumped.emit()

	move_and_slide()
	if is_on_floor():
		if _air_time >= LAND_AIR_TIME:
			landed.emit()
		_air_time = 0.0
	else:
		_air_time += delta
	_update_standing_on()

	if _edge("tool") and tool != null:
		tool_used.emit(tool.use(self))
	if _edge("grab"):
		if carrying != null:
			throw()
		else:
			var thing := _carriable_in_reach()
			if thing != null:
				carrying = thing
				thing.pick_up(self)
	_hold_heavy()
	_revive_partner(delta)
	if _edge("ping"):
		ping()
	if carrying != null:
		carrying.carry_to(global_position + Vector3.UP * CARRY_HEIGHT)
	if downed and _revive_frame < Engine.get_physics_frames() - 1:
		revive_progress = 0.0
	_ring.set_progress(revive_progress / REVIVE_TIME if downed else -1.0)


## True once per press of `<id>_<action>`; false while downed.
func _edge(action: String) -> bool:
	var down := not downed and Input.is_action_pressed(player_id + "_" + action)
	var was: bool = _held.get(action, false)
	_held[action] = down
	return down and not was


## Grab held with empty hands: holding a heavy object, a ladder, or reviving the partner.
func grab_held() -> bool:
	return not downed and carrying == null and Input.is_action_pressed(player_id + "_grab")


func partner() -> Node:
	for p in get_tree().get_nodes_in_group("players"):
		if p != self and p.get_parent() == get_parent():
			return p
	return null


## Throws what we carry along facing (also drops it when knocked down).
func throw(speed := THROW_FORWARD) -> void:
	if carrying == null:
		return
	var thing := carrying
	carrying = null
	thing.throw(facing * speed + (THROW_VELOCITY if speed > 0.0 else Vector3.ZERO))


func _carriable_in_reach() -> Node3D:
	var best: Node3D = null
	var best_d := INF
	for c in get_tree().get_nodes_in_group("carriable"):
		if not c.has_method("pick_up") or c.get("carrier") != null:
			continue
		var to: Vector3 = c.global_position - global_position
		var flat := Vector3(to.x, 0, to.z)
		var d := flat.length()
		if d > GRAB_REACH or to.y < -0.8 or to.y > 1.6:
			continue
		if d > 0.6 and flat.normalized().dot(facing) < 0.2:
			continue  # behind us
		if d < best_d:
			best_d = d
			best = c
	return best


func _hold_heavy() -> void:
	holding_heavy = null
	if not grab_held():
		return
	for h in get_tree().get_nodes_in_group("heavy"):
		if h.has_method("reach") and h.reach(global_position) <= HEAVY_REACH:
			holding_heavy = h
			h.hold(self, wish)
			return


func _ladder() -> Node:
	for l in get_tree().get_nodes_in_group("ladder"):
		if l.contains(self):
			return l
	return null


func _revive_partner(delta: float) -> void:
	if not grab_held():
		return
	var p := partner()
	if p != null and p.downed and p.global_position.distance_to(global_position) <= REVIVE_RANGE:
		p.add_revive(delta)


func add_revive(delta: float) -> void:
	revive_progress += delta
	_revive_frame = Engine.get_physics_frames()
	if revive_progress >= REVIVE_TIME:
		revive()


## Marks the aimed point: the tool's target, else what we look at (ahead and a little down).
func ping() -> void:
	ping_marker.show_at(_ping_point())
	pinged.emit()


func _ping_point() -> Vector3:
	if tool != null and tool.has_method("current_target"):
		var target: Node = tool.current_target(self)
		if target != null:
			return target.aim_point() if target.has_method("aim_point") else target.global_position
	var flat := Vector3(facing.x, 0, facing.z).normalized()
	var dir := flat * cos(PING_DOWN_ANGLE) + Vector3.DOWN * sin(PING_DOWN_ANGLE)
	var from := eye_position()
	var query := PhysicsRayQueryParameters3D.create(from, from + dir * PING_RANGE, 1)
	query.exclude = [get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	return hit["position"] if not hit.is_empty() else from + dir * PING_RANGE


func knock_down() -> void:
	if downed:
		return
	throw(0.0)
	downed = true
	revive_progress = 0.0
	downed_changed.emit(true)
	var p := partner()
	var level := get_parent()
	if p != null and p.downed and level != null and "game_state" in level and level.game_state != null:
		for who in [self, p]:  # both down: both start again at the checkpoint
			level.game_state.respawn(who)
			who.revive()


func revive() -> void:
	revive_progress = 0.0
	if downed:
		downed = false
		downed_changed.emit(false)


func net_get() -> Dictionary:
	var d := {"downed": downed, "revive": revive_progress, "facing": facing}
	d.merge(anim_flags())
	return d


func net_set(d: Dictionary) -> void:
	_mirror = d
	downed = d.get("downed", downed)
	revive_progress = d.get("revive", revive_progress)
	facing = d.get("facing", facing)
	_visual.rotation = Vector3(0, atan2(-facing.x, -facing.z), PI / 2.0 if downed else 0.0)
	_ring.set_progress(revive_progress / REVIVE_TIME if downed else -1.0)


func is_dashing() -> bool:
	return _dash_left > 0.0


## Holding jump while falling at the glide speed cap.
func is_gliding() -> bool:
	return not downed and not is_on_floor() and carrying == null \
		and Input.is_action_pressed(player_id + "_jump") and velocity.y <= -GLIDE_FALL_SPEED + 0.01


## State the animator needs: live while simulating, the last net_set() copy on an online client.
## "revived" is the revive progress 0..1 while downed.
func anim_flags() -> Dictionary:
	if not can_process() and not _mirror.is_empty():
		return {"floor": _mirror.get("floor", true), "downed": downed, "revived": revive_progress / REVIVE_TIME,
			"carry": _mirror.get("carry", false), "heavy": _mirror.get("heavy", false),
			"climb": _mirror.get("climb", false), "dash": _mirror.get("dash", false),
			"glide": _mirror.get("glide", false)}
	return {"floor": is_on_floor(), "downed": downed, "revived": revive_progress / REVIVE_TIME,
		"carry": carrying != null, "heavy": holding_heavy != null, "climb": climbing,
		"dash": is_dashing(), "glide": is_gliding()}


func eye_position() -> Vector3:
	return global_position + Vector3.UP * 1.2


func teleport(position_: Vector3) -> void:
	global_position = position_
	velocity = Vector3.ZERO
	standing_on = null


func _update_standing_on() -> void:
	standing_on = null
	if not is_on_floor():
		return
	for i in get_slide_collision_count():
		var hit := get_slide_collision(i)
		if hit.get_normal().y > 0.7:
			var collider := hit.get_collider()
			if collider != null and collider.has_meta("drawing"):
				standing_on = collider.get_meta("drawing")
				return
