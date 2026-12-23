extends SceneTree
const Source=preload("res://game/equipment_nimbus_source.gd")
const Smith=preload("res://game/equipment_nimbus_smith.gd")
const Page=preload("res://app/equipment_nimbus_page.gd")
const State=preload("res://game/addition_state.gd")
const Main=preload("res://app/main.gd")
func _initialize():call_deferred("run")
func run():
	var path=""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):path=a.trim_prefix("--asset-root=")
	var s=Source.new();var ok=s.load_local(path)
	print("NIMBUS_SOURCE ",JSON.stringify({"ok":ok,"error":s.error,"values":Source.VALUES,"first":Source.FIRST,"second":Source.SECOND,"source_count":s.files.size()}))
	quit(0 if ok else 1)
