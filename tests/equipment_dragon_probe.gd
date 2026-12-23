extends SceneTree
const Source=preload("res://game/equipment_dragon_source.gd")
const Smith=preload("res://game/equipment_dragon_smith.gd")
const Page=preload("res://app/equipment_dragon_page.gd")
const Main=preload("res://app/main.gd")
func _initialize():call_deferred("run")
func run():
	var path=""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):path=a.trim_prefix("--asset-root=")
	var s=Source.new();var ok=s.load_local(path)
	print("DRAGON_SOURCE ",JSON.stringify({"ok":ok,"error":s.error,"rows":s.rows.size(),"edges":s.edges.size(),"geometry":s.layout.size(),"first":s.record(1),"sixth":s.record(6),"last":s.record(18),"pools":Source.POOLS}))
	quit(0 if ok else 1)
