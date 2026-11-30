extends RefCounted
## Online mirror data. The host encodes a level into a plain Dictionary every physics tick and the
## client applies it onto its own (identically built, non-simulating) copy. The client packs its
## local action strengths; the host replays them as Ollie's (p2) actions.
## Everything here is pure data in, data out, so it is unit-tested without a network.

const DrawingState = preload("res://scripts/core/drawing_state.gd")

## Per-player action suffixes sent over the wire. Missing actions (not registered yet) are skipped.
const INPUT_ACTIONS := ["left", "right", "forward", "back", "jump", "tool", "dash", "grab", "ping"]
## Player properties the client owns and sends with its input (its orbit camera), when they exist.
const CAMERA_PROPERTIES := ["camera_yaw", "camera_pitch"]
## A packed snapshot must fit one ENet fragment (about 1200 bytes) with room for the RPC header.
const PACKET_BUDGET := 1100
const MAX_UNPACKED := 1 << 20  ## a packet that inflates past this is refused (it came off the network)


## Every node the mirror carries, by its path relative to the level (stable, since builders are
## deterministic): group "net_sync" plus the Chapter 1 drawings and flowers (duck-typed fallback).
## ponytail: walks the whole level each tick and only nodes the builder created can be mirrored;
## cache the list per level if big chapters get slow, spawn by message if runtime nodes need syncing.
static func sync_nodes(level: Node) -> Array:
	var nodes: Array = []
	var players: Array = level.players.values()
	for node in level.find_children("*", "", true, false):
		if node.is_in_group("net_sync") and not players.has(node):  # players have their own entry
			nodes.append(node)
	for node in level.drawings + level.flowers:
		if not nodes.has(node):
			nodes.append(node)
	return nodes


## Both sides call this after building: a player's tool node gets a fixed name, because an unnamed
## node's auto name ("@Node@35") differs between builds and its children couldn't be matched.
static func stable_names(level: Node) -> void:
	for p in level.players.values():
		if p.tool != null and String(p.tool.name).begins_with("@"):
			p.tool.name = "Tool"


## Turns a freshly built level into a client mirror: nothing simulates, moving bodies take their
## transform directly (sync_to_physics only moves them through a running physics step), and purely
## visual nodes (particles, cue markers) keep animating.
static func make_mirror(level: Node) -> void:
	level.process_mode = Node.PROCESS_MODE_DISABLED
	for node in level.find_children("*", "", true, false):
		if node is AnimatableBody3D:
			node.sync_to_physics = false
		if node is CPUParticles3D or node is GPUParticles3D or node.has_method("set_highlight"):
			node.process_mode = Node.PROCESS_MODE_ALWAYS


static func encode(level: Node) -> Dictionary:
	var players := {}
	for id in level.players:
		var p: Node = level.players[id]
		var visual: Node3D = p.get_node_or_null("Visual")
		var ridden: Node = p.standing_on
		players[id] = {
			"xf": p.global_transform,
			"yaw": visual.rotation.y if visual != null else 0.0,
			"facing": p.facing,
			"downed": p.downed,
			"floor": p.is_on_floor(),
			"on": String(level.get_path_to(ridden)) if ridden != null and level.is_ancestor_of(ridden) else "",
			"hud": "" if p.tool == null else p.tool.hud_text(),
			"net": p.net_get() if p.has_method("net_get") else null,
		}
	var gs: Node = level.game_state
	var nodes := {}
	for node in sync_nodes(level):
		nodes[String(level.get_path_to(node))] = [
			node.global_transform if node is Node3D else null,
			node.visible if node is Node3D else true,
			_get_data(node),
		]
	return {
		"id": level.id,
		"players": players,
		"gs": [gs.checkpoint, gs.respawns, gs.elapsed, gs.completed],
		"result": level.result_text,
		"nodes": nodes,
	}


## A snapshot as one deflated packet: full state is mostly repeated identity bases and zeros, so it
## shrinks about 5x, to well under one fragment, while one lost packet still loses only one tick.
static func pack(snap: Dictionary) -> PackedByteArray:
	return var_to_bytes(snap).compress(FileAccess.COMPRESSION_DEFLATE)


## The client side of pack(): the Dictionary, or {} when the packet is empty, too big or not one.
static func unpack(packet: PackedByteArray) -> Dictionary:
	if packet.is_empty():
		return {}
	var bytes := packet.decompress_dynamic(MAX_UNPACKED, FileAccess.COMPRESSION_DEFLATE)
	var snap = bytes_to_var(bytes) if not bytes.is_empty() else null  # never with objects
	return snap if snap is Dictionary else {}


## Applies a snapshot onto `level`. Returns how many synced nodes the snapshot named that this
## level doesn't have (0 when both sides built the same chapter).
static func apply(level: Node, snap: Dictionary) -> int:
	var missing := 0
	var players = snap.get("players", {})
	if players is Dictionary:
		for id in players:
			var p: Node = level.players.get(id)
			var d = players[id]
			if p == null or not d is Dictionary:
				missing += 1
				continue
			if d.get("xf") is Transform3D:
				p.global_transform = d["xf"]
			var visual: Node3D = p.get_node_or_null("Visual")
			if visual != null and d.get("yaw") is float:
				visual.rotation.y = d["yaw"]
			if d.get("facing") is Vector3:
				p.facing = d["facing"]
			if p.has_method("net_set") and d.get("net") is Dictionary:
				p.net_set(d["net"])  # downed, revive, animation flags...: the player decides
			else:
				var downed: bool = d.get("downed", false) == true
				if downed != p.downed:
					p.knock_down() if downed else p.revive()
			p.set_meta("net_on_floor", d.get("floor", false) == true)
			p.set_meta("net_hud", str(d.get("hud", "")))
			var on := str(d.get("on", ""))
			var ridden: Node = level.get_node_or_null(on) if on != "" else null
			p.standing_on = ridden.get_meta("drawing") if ridden != null and ridden.has_meta("drawing") else ridden
	var gs_data = snap.get("gs")
	if gs_data is Array and gs_data.size() == 4:
		var gs: Node = level.game_state
		gs.checkpoint = int(gs_data[0])
		gs.respawns = int(gs_data[1])
		gs.elapsed = float(gs_data[2])
		gs.completed = gs_data[3] == true
	level.result_text = str(snap.get("result", ""))
	var nodes = snap.get("nodes", {})
	if nodes is Dictionary:
		for path in nodes:
			var node: Node = level.get_node_or_null(NodePath(str(path)))
			var e = nodes[path]
			if node == null or not e is Array or e.size() != 3:
				missing += 1
				continue
			if node is Node3D:
				if e[0] is Transform3D:
					node.global_transform = e[0]
				node.visible = e[1] == true
			if e[2] is Dictionary:
				_set_data(node, e[2])
	return missing


## State that changes a node's look beyond its transform: net_get() when the node has it, else the
## Chapter 1 duck types (a drawing's DrawingState + Motion time, a flower's height).
static func _get_data(node: Node):
	if node.has_method("net_get"):
		return node.net_get()
	if "state" in node and node.state is DrawingState and "motion" in node:
		return {"s": node.state.state, "t": node.motion.time}
	if node.has_method("grow") and "height" in node:
		return {"h": node.height}
	return null


static func _set_data(node: Node, d: Dictionary) -> void:
	if node.has_method("net_set"):
		node.net_set(d)
	elif "state" in node and node.state is DrawingState and "motion" in node and d.has("s"):
		if node.state.state != int(d["s"]):
			node.state.state = int(d["s"]) as DrawingState.State
			node._apply_state()
		node.motion.time = float(d.get("t", 0.0))
		node._update_pose()
	elif node.has_method("grow") and "height" in node and d.has("h"):
		node.height = float(d["h"])
		node._apply()


## The local controls' action strengths, merged over `prefixes` (the client reads both keyboard
## halves and any pad), as {suffix: strength} with released actions left out.
static func pack_input(prefixes: Array) -> Dictionary:
	var d := {}
	for a in INPUT_ACTIONS:
		var s := 0.0
		for prefix in prefixes:
			var action: String = prefix + "_" + a
			if InputMap.has_action(action):
				s = maxf(s, Input.get_action_strength(action))
		if s > 0.0:
			d[a] = snappedf(s, 0.01)
	return d


## Adds the client player's own camera angles to its input packet (orbit cameras).
static func pack_camera(player: Node, input: Dictionary) -> Dictionary:
	for property in CAMERA_PROPERTIES:
		if property in player:
			input[property] = snappedf(float(player.get(property)), 0.0001)
	return input


## Host side: points the remote player's camera (and so their movement) where the client looks.
static func apply_camera(player: Node, d) -> void:
	if not d is Dictionary:
		return
	for property in CAMERA_PROPERTIES:
		var v = d.get(property)
		if property in player and (v is float or v is int) and is_finite(float(v)):
			player.set(property, wrapf(float(v), -TAU, TAU) if property == "camera_yaw" else clampf(float(v), -PI / 2.0, PI / 2.0))


## Replays packed input as `player_id`'s actions. Input comes from the network: unknown or
## malformed entries are ignored and strengths are clamped.
static func apply_input(player_id: String, d) -> void:
	if not d is Dictionary:
		d = {}
	for a in INPUT_ACTIONS:
		var action: String = player_id + "_" + a
		if not InputMap.has_action(action):
			continue
		var v = d.get(a, 0.0)
		var s := clampf(float(v), 0.0, 1.0) if (v is float or v is int) else 0.0
		if s > 0.0:
			Input.action_press(action, s)
		else:
			Input.action_release(action)
