extends SceneTree
const Source=preload("res://game/equipment_refine_source.gd")
const Smith=preload("res://game/equipment_refine_smith.gd")
const Page=preload("res://app/equipment_refine_page.gd")
const Main=preload("res://app/main.gd")
func _initialize():call_deferred("run")
func run():
	var path=""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):path=a.trim_prefix("--asset-root=")
	var s=Source.new();var good=s.load_local(path)
	print("REFINE_SOURCE ",JSON.stringify({"ok":good,"error":s.error,"ranks":s.rows.size(),"titles":s.titles.size(),"types":s.types.size(),"observed_attack32":s.effect(32,"atk",3),"observed_attack33":s.effect(33,"atk",3),"attack100":s.effect(100,"atk",3),"material":s.material.get("szName"),"original_premium":s.material.get("uEmoneyPrice"),"cfg":Smith.config()}))
	quit(0 if good and s.rows.size()==121 else 1)
