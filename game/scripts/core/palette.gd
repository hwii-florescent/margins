extends Node
## Colors from res://data/palettes.json (a synced copy of design/palettes.json).
## Keys: core/player tokens ("wren", "paper") and chapter swatches ("ch1.Apple Red"),
## the same naming as tools/blender/build_scenes.py.

const SOURCE := "res://data/palettes.json"

var _colors := {}


func has_color(key: String) -> bool:
	_ensure_loaded()
	return _colors.has(key)


func color(key: String) -> Color:
	_ensure_loaded()
	if not _colors.has(key):
		push_error("Unknown palette key: '%s'" % key)
		return Color.MAGENTA
	return _colors[key]


func _ensure_loaded() -> void:
	if not _colors.is_empty():
		return
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(SOURCE))
	for group in ["core", "players"]:
		for swatch in data[group]["swatches"]:
			_colors[swatch["token"]] = Color(swatch["hex"])
	for chapter in data["chapters"]:
		for swatch in chapter["swatches"]:
			_colors["%s.%s" % [chapter["id"], swatch["name"]]] = Color(swatch["hex"])
