extends SceneTree
const Source=preload("res://game/equipment_high_add_source.gd")
const Smith=preload("res://game/equipment_high_add_smith.gd")
const Main=preload("res://app/main.gd")
const Page=preload("res://app/equipment_high_add_page.gd")
func _initialize():call_deferred("run")
func run():
	var path=""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):path=a.trim_prefix("--asset-root=")
	var s=Source.new();var ok=s.load_local(path)
	print("HIGH_ADD_SOURCE ",JSON.stringify({"ok":ok,"error":s.error,"limits":s.limits.size(),"sets":s.sets.size(),"layout":s.layout.size(),"bonus13":s.sets.get("13/1",{}),"bonus14":s.sets.get("14/1",{}),"first":s.bond(12,0),"first_prayer":s.bond(12,1),"next":s.bond(13,0),"cfg":Smith.config()}))
	quit(0 if ok else 1)
