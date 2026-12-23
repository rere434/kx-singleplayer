extends SceneTree
const W=preload("res://game/iron_weapon.gd")
func _initialize():
	var s=W.new();s.load_catalog(OS.get_cmdline_user_args()[0],1)
	print(JSON.stringify(s.entries))
	quit(0 if s.entries.size()==7 and s.entries[W.ID].ready else 1)
