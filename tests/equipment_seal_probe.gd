extends SceneTree
const Source=preload("res://game/equipment_seal_source.gd")
const Smith=preload("res://game/equipment_seal_smith.gd")
const Page=preload("res://app/equipment_seal_page.gd")
const Book=preload("res://rules/rule_book.gd")
const Sim=preload("res://game/battle_sim.gd")
const Main=preload("res://app/main.gd")
func _initialize():
	call_deferred("run")
func run():
	var path=""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):path=a.trim_prefix("--asset-root=")
	var s=Source.new()
	var ok=s.load_local(path);var count=0
	for v in s.rows.values():count+=v.size()
	print("EQUIPMENT_SEAL_SOURCE ",JSON.stringify({"ok":ok,"species":s.species.size(),"rows":count,"ranges":s.ranges.size(),"error":s.error,"fees":s.fees,"cat415000":s.species.get("415000"),"value415000":s.effect("415000",30,"180000"),"value413200":s.effect("413200",30,"133081")}))
	quit(0 if ok and count==2662 else 1)
