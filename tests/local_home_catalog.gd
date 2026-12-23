extends SceneTree
const H=preload("res://game/local_home.gd")
func _initialize():
	var src=""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):src=a.trim_prefix("--asset-root=")
	var h=H.new();var ok=h.prepare(src)
	print("HOME_SOURCE "+JSON.stringify({"loaded":ok,"why":h.why,"facility_count":h.facilities.size(),"upgrades":h.upgrades,"safe_items":h.storage.size(),"style":h.style,"hint":h.map_hint}))
	quit(0 if ok and h.facilities.size()==12 and h.upgrades.size()==3 and h.storage.size()==13 else 1)
