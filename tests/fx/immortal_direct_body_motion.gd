extends SceneTree
## Read actual original sample bodies and their exact directory motion frames.
## This is not a claim a specific school currently equips the 420 weapon.
const Avatar=preload("res://units/unit_avatar.gd")
var checks=0
var failed=[]
var actual={}
func ck(ok:bool,msg:String):
	checks+=1
	if not ok:failed.append(msg);printerr("IMMORTAL_DIRECT_BODY_FAIL ",msg)
func _initialize():run.call_deferred()
func run():
	var args=OS.get_cmdline_user_args();if args.size()!=1:quit(2);return
	for body in ["player_0001","player_0003"]:
		var a=Avatar.new();root.add_child(a)
		var ready=a.configure(args[0],body,"idle","demo")
		ck(ready and a._anim_dir.ends_with("/420"),"genuine sample body with actual source demo 420 weapon, not assumed unarmed "+body)
		if not ready:a.free();continue
		var row={}
		for action in [901,610]:
			var path="c3/"+str(body).trim_prefix("player_")+"/420/"+str(action)+".c3"
			ck(a.has_source_action(action) and a.play_source_action(action) and a.info().path.ends_with(path) and int(a.info().frames)>0,"same original 420 directory compatible clip "+body+"/"+str(action))
			row[str(action)]={"path":a.info().path,"frames":a.info().frames}
		ck(not a.has_source_action(607),"missing 607 in actual 420 directory does not silently borrow 000")
		actual[body]=row;a.free()
	for body in ["monster_400","monster_480"]:
		var a=Avatar.new();root.add_child(a)
		ck(a.configure(args[0],body,"idle","") and a.has_source_action(320) and a.play_source_action(320) and a.info().path.ends_with("/320.c3") and int(a.info().frames)>0,"actual corresponding enemy 320 clip "+body)
		actual[body]={"320":{"path":a.info().path,"frames":a.info().frames}};a.free()
	print("IMMORTAL_DIRECT_BODY_MOTION ",JSON.stringify({"checks":checks,"failed":failed,"actual":actual,"scope":"actual source sample model-specific clip validation; no player training or school weapon selection"}));quit(0 if failed.is_empty() else 1)
