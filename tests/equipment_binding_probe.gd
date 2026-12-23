extends SceneTree
const Source=preload("res://game/equipment_binding_source.gd")
const Smith=preload("res://game/equipment_binding_smith.gd")
const Page=preload("res://app/equipment_binding_page.gd")
const Main=preload("res://app/main.gd")
func _initialize():call_deferred("run")
func run():
	var path=""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):path=a.trim_prefix("--asset-root=")
	var source=Source.new();var good=source.load_local(path)
	print("EQUIPMENT_BINDING_SOURCE ",JSON.stringify({"ok":good,"error":source.error,"bound":source.shop.rows.get("8003040"),"unbind":source.shop.rows.get("8003041"),"review":Smith.config().get("review_seconds")}))
	quit(0 if good else 1)
