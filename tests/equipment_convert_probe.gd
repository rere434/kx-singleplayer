extends SceneTree
const Src=preload("res://game/equipment_convert_source.gd")
func _initialize():run.call_deferred()
func run():
	var path=""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):path=a.trim_prefix("--asset-root=")
	var s=Src.new();var ok=s.load_local(path)
	print("EQUIPMENT_CONVERT_SOURCE ",JSON.stringify({"ok":ok,"error":s.error,"rows":s.rows.size(),"layout":s.layout.size(),"requirements":s.requirement,"material":s.material,"classes":s.classes}));quit(0 if ok else 1)
