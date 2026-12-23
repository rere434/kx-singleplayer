extends SceneTree
const G=preload("res://game/raw_collection.gd")
func _initialize():
	var root_=""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):root_=a.trim_prefix("--asset-root=")
	var g=G.new()
	var ok=g.prepare(root_)
	print("RAW_CATALOG "+JSON.stringify({"ok":ok,"source":g.reason,"raw":g.raw,"tools":g.tools,"cooldown":g.cooldown,"zone":g.zone,"domain":g.domain,"pet_types":g.pet_types,"permit":g.items.get(g.PERMIT,{})}))
	quit(0 if ok and g.raw.size()==7 and g.cooldown==800 and g.zone=="pet021" else 1)
