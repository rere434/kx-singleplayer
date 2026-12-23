extends SceneTree
func _initialize():
	var h=preload("res://game/cooking_hall.gd").new()
	var path=""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):path=a.trim_prefix("--asset-root=")
	var ok=h.discover(path)
	print("HALL_DISCOVERY ",JSON.stringify({"ok":ok,"city":h.city,"hall":h.hall,"domains":h.city_domains,"npc":h.npc,"anchor":[h.anchor.x,h.anchor.y],"why":h.why}))
	quit(0 if h.city=="centercity03" and h.hall=="c-training" and h.npc=="8439" and h.anchor==Vector2i(370,228) and not ok else 1)
