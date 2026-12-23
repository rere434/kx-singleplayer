extends SceneTree
const Cook=preload("res://game/cooking.gd")
func _initialize():
	var root_=""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):root_=a.trim_prefix("--asset-root=")
	var c=Cook.new()
	if not c.prepare(root_):printerr("COOK_FAIL ",c.reason);quit(1);return
	print("COOK_CATALOG ",c.recipes.size()," rejected rows ",c.bad," example ",c.recipes.get("2007",{}).get(1,{})," flour ",c.recipes.get("1001",{}).get(1,{}))
	quit(0)
