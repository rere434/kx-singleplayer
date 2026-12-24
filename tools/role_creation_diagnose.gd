extends SceneTree
const Role=preload("res://game/role_creation.gd")
func _initialize():
	var path=""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):path=a.trim_prefix("--asset-root=")
	var service=Role.new();service.load_local(path)
	print(service.report_text());quit(0 if service.schools.size()==6 else 2)
