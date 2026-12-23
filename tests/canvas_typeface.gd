extends SceneTree
## Custom-drawn names, map labels and UI widgets must use the player's UI typeface.
func _initialize()->void:
	call_deferred("check_fonts")
func check_fonts()->void:
	var theme_owner=Control.new();var skin=Theme.new();var chosen=FontVariation.new()
	chosen.base_font=ThemeDB.fallback_font;skin.default_font=chosen;theme_owner.theme=skin
	root.add_child(theme_owner)
	var arena=preload("res://app/arena.gd").new();var world=preload("res://world/kx_world.gd").new();var label=Label.new()
	theme_owner.add_child(arena);theme_owner.add_child(world);theme_owner.add_child(label)
	for c in [arena,world,label]:
		if c.get_theme_default_font()!=chosen:
			push_error("Canvas/Label did not inherit the chosen UI font");quit(1);return
	for f in ["res://app/arena.gd","res://world/kx_world.gd"]:
		var code=FileAccess.get_file_as_string(f)
		if code.contains("ThemeDB.fallback_font"):
			push_error("Custom text must not bypass the selected font: "+f);quit(1);return
	print("Custom battle/map draw paths inherit the same typeface as the UI: 5/5")
	theme_owner.queue_free();await process_frame;quit(0)
