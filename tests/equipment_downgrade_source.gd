extends SceneTree
func _initialize():run.call_deferred()
func run():
	var path=""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):path=a.trim_prefix("--asset-root=")
	var s=preload("res://game/equipment_downgrade_source.gd").new();var ok=s.load_local(path)
	print("PAVONINE_SOURCE ",JSON.stringify({"ok":ok,"price_spirit":s.price,"arena_package_separate":s.gift_facts,"verified_gui":s.layout.size(),"error":s.error}));quit(0 if ok and s.price==380 and s.layout.size()==15 and s.gift_facts.get("arena")==380 else 1)
