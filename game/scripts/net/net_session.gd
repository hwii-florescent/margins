extends Node
## LAN session over ENet on port 24565: the host (peer 1) plays Wren and runs the simulation,
## one client plays Ollie and mirrors. This node only moves messages; main.gd decides what they mean.
## It must sit at the same path on both machines (main.gd adds it as "Net").

signal connected                          ## host: the partner joined · client: reached the host
signal disconnected(reason: String)
signal level_requested(id: String, serial: int)   ## client
signal snapshot_received(packet: PackedByteArray) ## client: a Snapshot.pack()ed snapshot
signal input_received(input: Dictionary)          ## host
signal join_requested                             ## host: Ollie pressed join on the client
signal event_received(event: String)              ## client: one-off effects (the kazoo note)
signal pause_requested(command: String)           ## host: the client's pause-menu command (main._pause_command)

const PORT := 24565

var mode := ""  ## "", "host" or "client"


func _ready() -> void:
	multiplayer.peer_connected.connect(func(_id): if mode == "host": connected.emit())
	multiplayer.peer_disconnected.connect(func(_id): if mode == "host": _drop("Ollie disconnected"))
	multiplayer.connected_to_server.connect(func(): connected.emit())
	multiplayer.connection_failed.connect(func(): _drop("Couldn't reach the host"))
	multiplayer.server_disconnected.connect(func(): _drop("The host disconnected"))


func _exit_tree() -> void:
	close()


## ENet is looked up by name: web export templates may not include it, and a static reference
## would stop main.gd from loading in the browser (where the online menu is hidden anyway).
static func _new_enet() -> MultiplayerPeer:
	return ClassDB.instantiate("ENetMultiplayerPeer") if ClassDB.class_exists("ENetMultiplayerPeer") else null


func host() -> Error:
	var peer := _new_enet()
	if peer == null:
		return ERR_UNAVAILABLE
	var err: Error = peer.create_server(PORT, 1)
	if err != OK:
		return err
	multiplayer.multiplayer_peer = peer
	mode = "host"
	return OK


func join(address: String) -> Error:
	var peer := _new_enet()
	if peer == null:
		return ERR_UNAVAILABLE
	var err: Error = peer.create_client(address, PORT)
	if err != OK:
		return err
	multiplayer.multiplayer_peer = peer
	mode = "client"
	return OK


func close() -> void:
	if mode == "":
		return
	mode = ""
	var peer := multiplayer.multiplayer_peer
	var peers := multiplayer.get_peers()
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	if peer.is_class("ENetMultiplayerPeer") and peer.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED:
		# Send a graceful disconnect now, so the other side hears it at once, not after ENet's timeout.
		for id in peers:
			peer.disconnect_peer(id)
		peer.get("host").flush()
		peer.close()


func is_online() -> bool:
	return mode != ""


func has_partner() -> bool:
	return mode != "" and not multiplayer.get_peers().is_empty()


func _drop(reason: String) -> void:
	if mode == "":
		return
	close()
	disconnected.emit(reason)


# --- host → client

func send_level(id: String, serial: int) -> void:
	if has_partner() and mode == "host":
		_level.rpc(id, serial)


func send_snapshot(packet: PackedByteArray) -> void:
	if has_partner() and mode == "host":
		_snapshot.rpc(packet)


func send_event(event: String) -> void:
	if has_partner() and mode == "host":
		_event.rpc(event)


@rpc("authority", "call_remote", "reliable")
func _level(id: String, serial: int) -> void:
	level_requested.emit(id, serial)


@rpc("authority", "call_remote", "unreliable_ordered")
func _snapshot(packet: PackedByteArray) -> void:
	snapshot_received.emit(packet)


@rpc("authority", "call_remote", "reliable")
func _event(event: String) -> void:
	event_received.emit(event)


# --- client → host (any_peer: the host accepts them only from its one client)

func send_input(input: Dictionary) -> void:
	if has_partner() and mode == "client":
		_input_state.rpc_id(1, input)


func send_join() -> void:
	if has_partner() and mode == "client":
		_join.rpc_id(1)


func send_pause(command: String) -> void:
	if has_partner() and mode == "client":
		_pause.rpc_id(1, command)


@rpc("any_peer", "call_remote", "reliable")
func _input_state(input: Dictionary) -> void:
	if mode == "host":
		input_received.emit(input)


@rpc("any_peer", "call_remote", "reliable")
func _join() -> void:
	if mode == "host":
		join_requested.emit()


@rpc("any_peer", "call_remote", "reliable")
func _pause(command: String) -> void:
	if mode == "host":
		pause_requested.emit(command)
