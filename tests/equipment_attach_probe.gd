extends SceneTree
const Source=preload("res://game/equipment_attach_source.gd")
const Smith=preload("res://game/equipment_attach_smith.gd")
const Page=preload("res://app/equipment_attach_page.gd")
const Main=preload("res://app/main.gd")
func _initialize():call_deferred("run")
func run():
	var path=""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):path=a.trim_prefix("--asset-root=")
	var s=Source.new();var ok=s.load_local(path)
	print("ATTACH_SOURCE ",JSON.stringify({"ok":ok,"error":s.error,"rows":s.rows,"layout":s.layout.size(),"cfg":Smith.config()}));quit(0 if ok else 1)
