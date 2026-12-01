extends Node3D
## Procedural, stepped ("on twos", 12 poses a second) animation for a gray-box player figure.
## Picks a state every physics tick from the player's flags and its change in global position, so it
## works the same on the host (simulating) and on an online client mirror (processing disabled,
## transforms and net_set() flags applied from snapshots). Poses the parts that player._build_visual
## made: Visual/Body (bob, squash, lean), Body/LegL|LegR, Body/ArmL|ArmR (pivots), Visual/Streaks.

const STEP := 1.0 / 12.0       ## seconds per pose (on twos)
const STRIDE := 2.6            ## leg phase radians per metre walked
const RUN_SPEED := 5.5         ## speed at which the walk cycle is at full swing
const LAND_TIME := 0.12        ## seconds of landing squash
const TAKEOFF_TIME := 0.08     ## seconds of takeoff squash
const MIN_AIR_FOR_LAND := 0.15

var player  ## the player.gd CharacterBody3D (untyped: its script members are looked up at run time)
var state := "idle"
var pose_count := 0            ## poses applied so far (advances in steps)
var speed := 0.0               ## smoothed horizontal speed from position change, m/s
var vertical_speed := 0.0      ## from position change, m/s
var air_time := 0.0

var _body: Node3D
var _legs: Array[Node3D] = []
var _arms: Array[Node3D] = []
var _streaks: Node3D
var _meshes: Array[GeometryInstance3D] = []
var _last_pos := Vector3.ZERO
var _has_last := false
var _clock := 0.0
var _time := 0.0
var _phase := 0.0
var _land_left := 0.0
var _view_faded := false


func _ready() -> void:
	# The client mirror disables the level's processing; the animator keeps posing what it sees.
	process_mode = Node.PROCESS_MODE_ALWAYS
	player = get_parent()
	var visual: Node3D = player.get_node("Visual")
	_body = visual.get_node("Body")
	_legs = [_body.get_node("LegL"), _body.get_node("LegR")]
	_arms = [_body.get_node("ArmL"), _body.get_node("ArmR")]
	_streaks = visual.get_node("Streaks")
	for n in visual.find_children("*", "GeometryInstance3D", true, false):
		_meshes.append(n)
	_pose()


func _physics_process(delta: float) -> void:
	if delta <= 0.0 or not is_instance_valid(player):
		return
	var pos: Vector3 = player.global_position
	if _has_last:
		var moved := pos - _last_pos
		if moved.length() > 3.0:  # teleport / respawn: not motion
			moved = Vector3.ZERO
		var flat := Vector2(moved.x, moved.z).length()
		speed = lerpf(speed, flat / delta, 0.35)
		vertical_speed = moved.y / delta
		_phase += flat * STRIDE
	_last_pos = pos
	_has_last = true
	_time += delta
	_update_state(delta, player.anim_flags())
	_clock += delta
	if _clock >= STEP:
		_clock = fmod(_clock, STEP)
		_pose()


func _update_state(delta: float, f: Dictionary) -> void:
	var on_floor: bool = f.get("floor", true)
	if on_floor:
		if air_time >= MIN_AIR_FOR_LAND:
			_land_left = LAND_TIME
		air_time = 0.0
	else:
		air_time += delta
	_land_left = maxf(_land_left - delta, 0.0)
	if f.get("downed", false):
		state = "revived" if f.get("revived", 0.0) > 0.0 else "downed"
	elif f.get("climb", false):
		state = "climb"
	elif f.get("dash", false):
		state = "dash"
	elif f.get("carry", false):
		state = "carry"
	elif f.get("heavy", false):
		state = "push"
	elif not on_floor:
		if f.get("glide", false):
			state = "glide"
		elif vertical_speed > 0.0:
			state = "jump"
		else:
			state = "fall"
	elif _land_left > 0.0:
		state = "land"
	elif speed > 0.4:
		state = "walk"
	else:
		state = "idle"


## Faded = see-through copies of each part's material (the Compatibility renderer ignores
## GeometryInstance3D.transparency). Copies are made once per part.
func _set_faded(on: bool) -> void:
	if on == is_faded():
		return
	for m in _body_meshes():
		m.material_override = _ghost_material(m) if on else m.get_meta("solid")


## The figure's parts (not the dash streaks).
func _body_meshes() -> Array[GeometryInstance3D]:
	return _meshes.filter(func(m): return m.get_parent() != _streaks)


## This part's see-through copy of its own material (made once; the shared toon material stays as it is).
func _ghost_material(m: GeometryInstance3D) -> Material:
	if not m.has_meta("solid"):
		var solid: Material = m.material_override
		var ghost: StandardMaterial3D = solid.duplicate()
		ghost.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		ghost.albedo_color.a = 0.4
		ghost.next_pass = null
		m.set_meta("solid", solid)
		m.set_meta("ghost", ghost)
	return m.get_meta("ghost")


## Camera fade: a wall pushed this player's own camera close, so the figure turns see-through on that
## camera's view only. Both views share one world (and materials), so it works by render layers: the
## solid parts move to `others_layer` (seen only by the other camera) and a ghost copy of each part, on
## `own_layer` (seen only by this player's camera), takes their place. The other screen is unchanged.
func set_view_fade(on: bool, own_layer: int, others_layer: int) -> void:
	if on == _view_faded:
		return
	_view_faded = on
	for m in _body_meshes():
		var ghost: MeshInstance3D = m.get_node_or_null("ViewGhost")
		if ghost == null:
			ghost = MeshInstance3D.new()
			ghost.name = "ViewGhost"
			ghost.mesh = m.mesh
			ghost.material_override = _ghost_material(m)
			ghost.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF  # the solid parts still cast it
			ghost.layers = own_layer
			m.set_meta("view_layers", m.layers)
			m.add_child(ghost)
		ghost.visible = on
		m.layers = others_layer if on else m.get_meta("view_layers")


func is_view_faded() -> bool:
	return _view_faded


func is_faded() -> bool:
	return not _meshes.is_empty() and _meshes[0].has_meta("ghost") and _meshes[0].material_override == _meshes[0].get_meta("ghost")


## The leg swing applied right now (radians, left leg); for tests and debugging.
func leg_angle() -> float:
	return _legs[0].rotation.x


func _pose() -> void:
	pose_count += 1
	var swing := sin(_phase)
	var amount := clampf(speed / RUN_SPEED, 0.0, 1.0)
	var body_pos := Vector3.ZERO
	var body_rot := Vector3.ZERO
	var body_scale := Vector3.ONE
	var leg := [0.0, 0.0]
	var arm_x := [0.0, 0.0]
	var arm_z := [-0.12, 0.12]
	var faded := false
	var walk_leg := [swing * 0.7 * amount, -swing * 0.7 * amount]
	var walk_bob := absf(cos(_phase)) * 0.06 * amount
	match state:
		"idle":
			var breath := sin(_time * TAU * 0.5)
			body_scale = Vector3(1.0 - breath * 0.015, 1.0 + breath * 0.03, 1.0 - breath * 0.015)
			arm_z = [-0.1 - breath * 0.04, 0.1 + breath * 0.04]
		"walk":
			leg = walk_leg
			body_pos.y = walk_bob
			arm_x = [-swing * 0.8 * amount, swing * 0.8 * amount]
			body_rot.x = -0.12 * amount  # lean into the run
		"jump":
			if air_time < TAKEOFF_TIME:
				body_scale = Vector3(1.18, 0.78, 1.18)  # squash on takeoff
			else:
				body_scale = Vector3(0.88, 1.18, 0.88)  # stretch rising
			leg = [0.5, -0.3]
			arm_x = [2.4, 2.4]
			arm_z = [-0.3, 0.3]
		"fall":
			body_scale = Vector3(0.95, 1.06, 0.95)
			leg = [0.25, -0.25]
			arm_z = [-1.9, 1.9]  # flailing up
			arm_x = [sin(_time * 18.0) * 0.4, -sin(_time * 18.0) * 0.4]
		"glide":
			var sway := sin(_time * 3.0)
			body_rot.z = sway * 0.15
			body_rot.x = -0.2
			arm_z = [-1.45 + sway * 0.1, 1.45 + sway * 0.1]  # arms out like paper wings
			leg = [-0.35, -0.2]
		"land":
			body_scale = Vector3(1.22, 0.75, 1.22)
			leg = [0.3, -0.3]
			arm_z = [-0.6, 0.6]
		"dash":
			body_rot.x = -0.45
			body_scale = Vector3(0.88, 0.92, 1.3)
			leg = [-0.8, 0.6]
			arm_x = [-1.0, -1.0]
		"carry":
			leg = walk_leg
			body_pos.y = walk_bob
			arm_x = [PI - 0.15, PI - 0.15]  # both hands up holding it overhead
			arm_z = [-0.15, 0.15]
		"push":
			leg = walk_leg
			body_pos.y = walk_bob
			body_rot.x = -0.3
			arm_x = [1.5, 1.5]
		"climb":
			var rung := sin(_time * 10.0) if absf(vertical_speed) > 0.2 else 0.0
			arm_x = [2.6 + rung * 0.35, 2.6 - rung * 0.35]
			leg = [0.7 * maxf(rung, 0.0), 0.7 * maxf(-rung, 0.0)]
		"downed", "revived":
			# Visual is rolled onto its side by the player; local +X is up: lie on the floor, faded.
			body_pos.x = 0.36
			arm_z = [-0.3, 0.3]
			faded = true
			if state == "revived":
				# Being redrawn: flickers solid more often as the revive fills up.
				var p := clampf(player.anim_flags().get("revived", 0.0), 0.0, 1.0)
				faded = fmod(pose_count * 0.618, 1.0) > p
				arm_x = [sin(_time * 14.0) * 0.6, -sin(_time * 14.0) * 0.6]
	_body.position = body_pos
	_body.rotation = body_rot
	_body.scale = body_scale
	for i in 2:
		_legs[i].rotation = Vector3(leg[i], 0, 0)
		_arms[i].rotation = Vector3(arm_x[i], 0, arm_z[i])
	_set_faded(faded)
	_streaks.visible = state == "dash"
	if _streaks.visible:
		var i := 0
		for s in _streaks.get_children():  # crayon speed lines that redraw every pose
			s.scale.z = 0.7 + 0.5 * absf(sin(float(pose_count * 3 + i * 7)))
			i += 1
