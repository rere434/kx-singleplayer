extends SceneTree
const K=preload("res://game/role_emote_shortcuts.gd")
const Ref={"kind":"skill","id":"100003","school":1}
func _initialize():
	var args=OS.get_cmdline_user_args();if args.size()!=2:quit(2);return
	var a=JSON.parse_string(FileAccess.get_file_as_string(args[0])).profile;var b=JSON.parse_string(FileAccess.get_file_as_string(args[1])).profile
	var st=K.state(b);var ok=[a.created_role.name=="御剑精修",not a.has(K.KEY),st.ok,st.slots.get("2")==Ref,a.gold==b.gold,a.martial_lessons==b.martial_lessons,a.created_role==b.created_role]
	print("EARNED_SKILL_ACTUAL_COLD ",ok.count(true),"/",ok.size()," : ",ok," (different process; file and schema only)")
	quit(0 if ok.count(true)==ok.size() else 1)
