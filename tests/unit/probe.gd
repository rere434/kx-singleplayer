extends SceneTree
const Avatar=preload("res://units/unit_avatar.gd")
func _initialize()->void:
	run.call_deferred()
func run()->void:
	var args:=OS.get_cmdline_user_args()
	if args.size()<1:print("Usage: -- /path/to/data [private-output-directory]");quit(2);return
	var out: String="" if args.size()<2 else args[1]
	if out!="":
		var full:=ProjectSettings.globalize_path(out).simplify_path().trim_suffix("/")+"/"
		if not full.is_absolute_path() or full.begins_with(ProjectSettings.globalize_path("res://").simplify_path().trim_suffix("/")+"/"):
			push_error("Private test captures must be outside the checkout");quit(2);return
	var errors:=[];var records:=[]
	var one_only:=args.size()>2
	for id in ["player_0001","player_0003","monster_101","monster_146","monster_469","monster_470"]:
		if one_only and id!=args[2]:continue
		var av:=Avatar.new();root.add_child(av)
		if not av.configure(args[0],id):errors.append(id+": "+av.last_error);av.free();continue
		av.playing=false
		for a in ["idle","walk","run","attack","hit","ko","cast"]:
			if not av.set_action(a):errors.append(id+"/"+a+": "+av.last_error);continue
			var inf:=av.info();var f:=maxi(1,int(inf.frames/2))
			var p0:PackedVector3Array=av._parts[0].posed.duplicate()
			var delta:=0.
			for sample in [maxi(1,int(inf.frames/4)),f,maxi(1,int(inf.frames*3/4))]:
				av.inspect_frame(sample)
				var p1:PackedVector3Array=av._parts[0].posed
				for n in p0.size():delta=maxf(delta,p0[n].distance_to(p1[n]))
			av.inspect_frame(f)
			if delta<0.01:errors.append(id+"/"+a+": no motion")
			records.append({"id":id,"clip":a,"src":inf.path,"frames":inf.frames,"bones":inf.parts[0].bone_slots,"vertices":inf.parts[0].vertices,"max_delta":snappedf(delta,.01)})
			if out!="" and DisplayServer.get_name()!="headless":
				av._vp.render_target_update_mode=SubViewport.UPDATE_ALWAYS
				await process_frame;await process_frame;await RenderingServer.frame_post_draw
				var img:Image=av._vp.get_texture().get_image()
				if img==null or img.get_used_rect().size.x<5:errors.append(id+"/"+a+": blank")
				else:
					img.save_png(out.path_join(id+"-"+a+".png"))
		av.free()
	print(JSON.stringify({"clips":records.size(),"rows":records,"errors":errors}));quit(1 if errors.size()>0 else 0)
