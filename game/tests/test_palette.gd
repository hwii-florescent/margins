extends "res://tests/support/test_case.gd"


func test_core_and_player_tokens() -> void:
	assert_eq(Palette.color("wren").to_html(false).to_upper(), "FF8A3D")
	assert_eq(Palette.color("ollie").to_html(false).to_upper(), "2F5DA8")


func test_chapter_keys_match_the_blender_naming() -> void:
	assert_eq(Palette.color("ch1.Apple Red").to_html(false).to_upper(), "E63A35")
	assert_true(Palette.has_color("ch1.Grass Crayon"))


func test_unknown_keys_are_not_silently_accepted() -> void:
	assert_false(Palette.has_color("ch1.Nope"))


func test_game_copy_matches_design_source() -> void:
	var game_copy := FileAccess.get_file_as_string("res://data/palettes.json")
	var source := FileAccess.get_file_as_string(ProjectSettings.globalize_path("res://") + "../design/palettes.json")
	assert_true(source.length() > 0, "design/palettes.json readable")
	assert_eq(game_copy, source, "run tools/sync_palette.py")
