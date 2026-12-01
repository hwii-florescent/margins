extends CanvasLayer
## Per-player status (name, the tool's HUD text, downed / carrying / holding), shared time/respawns, and the
## full-screen panels for title, join, rejoin and chapter complete. Gamepad prompts first.

var level: Node3D
var net_label := ""  ## e.g. "online · you are Ollie", appended to the status line
var _wren: Label
var _ollie: Label
var _status: Label
var _panel: PanelContainer
var _panel_text: Label


func _ready() -> void:
	layer = 10
	# Player shapes are drawn, not typed: the web build's font has no ▲ / ● glyphs.
	_wren = _corner_label(Palette.color("wrenDeep"), Control.PRESET_TOP_LEFT)
	_wren.position.x += 40
	_shape_icon("triangle", Palette.color("wren"), Control.PRESET_TOP_LEFT)
	_ollie = _corner_label(Palette.color("ollie"), Control.PRESET_TOP_RIGHT)
	_ollie.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_ollie.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_ollie.position.x -= 40
	_shape_icon("circle", Palette.color("ollie"), Control.PRESET_TOP_RIGHT)
	_status = _corner_label(Palette.color("graphite"), Control.PRESET_CENTER_BOTTOM)
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_status.grow_vertical = Control.GROW_DIRECTION_BEGIN

	_panel = PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Palette.color("paper")
	style.border_color = Palette.color("graphite")
	style.set_border_width_all(4)
	style.set_corner_radius_all(18)
	style.set_content_margin_all(36)
	_panel.add_theme_stylebox_override("panel", style)
	_panel.set_anchors_preset(Control.PRESET_CENTER)
	_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	add_child(_panel)
	_panel_text = Label.new()
	_panel_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_panel_text.add_theme_font_size_override("font_size", 30)
	_panel_text.add_theme_color_override("font_color", Palette.color("graphite"))
	_panel.add_child(_panel_text)


func bind(level_: Node3D) -> void:
	level = level_
	refresh()


func refresh() -> void:
	if level == null:
		return
	_wren.text = "WREN" + _tool_text(level.players["p1"]) + state_text(level.players["p1"])
	_ollie.text = "OLLIE" + _tool_text(level.players["p2"]) + state_text(level.players["p2"])
	var state: Node = level.game_state
	_status.text = "%s   ·   respawns %d" % [format_time(state.elapsed), state.respawns]
	if net_label != "":
		_status.text += "   ·   " + net_label


static func _tool_text(player: Node) -> String:
	if player.has_meta("net_hud"):  # an online client shows the host's tool state
		var text: String = player.get_meta("net_hud")
		return "" if text == "" else " · " + text
	return "" if player.tool == null else " · " + player.tool.hud_text()


## What the partner should know: downed (with revive progress), carrying, or holding something heavy.
## From anim_flags(), which an online client mirrors from the host's snapshots.
static func state_text(player: Node) -> String:
	var f: Dictionary = player.anim_flags()
	if f.get("downed", false):
		return " · DOWNED · revive %d%%" % int(clampf(f.get("revived", 0.0), 0.0, 1.0) * 100.0)
	if f.get("carry", false):
		return " · carrying"
	if f.get("heavy", false):
		return " · holding"
	return ""


func wren_status_text() -> String:
	return _wren.text


func ollie_status_text() -> String:
	return _ollie.text


func show_panel(text: String) -> void:
	_panel_text.text = text
	_panel.visible = text != ""


func panel_text() -> String:
	return _panel_text.text if _panel.visible else ""


static func format_time(seconds: float) -> String:
	return "%d:%02d" % [int(seconds) / 60, int(seconds) % 60]


func _shape_icon(kind: String, color: Color, preset: int) -> void:
	var icon := Control.new()
	icon.custom_minimum_size = Vector2(30, 30)
	icon.set_anchors_and_offsets_preset(preset, Control.PRESET_MODE_MINSIZE, 28)
	if preset == Control.PRESET_TOP_RIGHT:
		icon.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	icon.draw.connect(func():
		var outline := Palette.color("graphite")
		if kind == "triangle":
			var points := PackedVector2Array([Vector2(15, 2), Vector2(29, 28), Vector2(1, 28)])
			icon.draw_colored_polygon(points, color)
			icon.draw_polyline(points + PackedVector2Array([points[0]]), outline, 2.0)
		else:
			icon.draw_circle(Vector2(15, 15), 14, color)
			icon.draw_arc(Vector2(15, 15), 14, 0, TAU, 32, outline, 2.0))
	add_child(icon)


func _corner_label(color: Color, preset: int) -> Label:
	var label := Label.new()
	label.add_theme_font_size_override("font_size", 26)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", Palette.color("paper"))
	label.add_theme_constant_override("outline_size", 10)
	label.set_anchors_and_offsets_preset(preset, Control.PRESET_MODE_MINSIZE, 24)
	add_child(label)
	return label
