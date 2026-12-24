extends SceneTree
const Source=preload("res://game/immortal_soul_source.gd")
func _initialize():call_deferred("run")
func run():
	var root_=""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):root_=a.trim_prefix("--asset-root=")
	var s=Source.new();var r=s.prepare(root_)
	print("IMMORTAL_SOUL_SOURCE ",JSON.stringify(r));quit(0 if r.ok and s.current() and s.roster("green",4,0).size()==4 else 1)
