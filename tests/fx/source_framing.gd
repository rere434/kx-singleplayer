extends SceneTree
const Avatar=preload("res://units/unit_avatar.gd")
func _initialize():call_deferred("run")
func run():
	var args=OS.get_cmdline_user_args()
	if args.size()!=1:quit(2);return
	var root_path=str(args[0]);var out={};var ok=true
	for name_ in ["player_0001","player_0003"]:
		var av=Avatar.new();root.add_child(av)
		if not av.configure(root_path,name_,"idle"):av.free();quit(2);return
		av.set_height_px(125)
		var bycode={}
		for code in [402,618,901,903]:
			if not av.play_source_action(code):av.free();quit(2);return
			var n=int(av.info().frames);var max_ratio=0.;var prior_ratio=0.;var max_error=0.;var changed=0
			for i in n:
				av.inspect_frame(i)
				var r=av._camera.transform.basis.x;var u=av._camera.transform.basis.y
				if not av._motion_center.is_zero_approx() or not is_equal_approx(av._idle_box,av._camera.size):changed+=1
				for part in av._parts:
					# Test all actual original vertices for clipping; numeric basis
					# identity bounds the pixel mapping at both facings.
					for v in part.posed:
						var d:Vector3=v-av._idle_mid
						var old:=Vector2(d.dot(r),d.dot(u));var cur:Vector2=old-av._motion_center
						max_ratio=maxf(max_ratio,maxf(absf(cur.x),absf(cur.y))/(av._camera.size*.5))
						prior_ratio=maxf(prior_ratio,maxf(absf(old.x),absf(old.y))/(av._idle_box*.5))
					for flip in [false,true]:
						av.set_facing(1 if flip else -1)
						var v:Vector3=part.posed[0]-av._idle_mid
						var old:=Vector2(v.dot(r),v.dot(u));var cur:Vector2=old-av._motion_center;var signs:=Vector2(-1 if flip else 1,-1)
						var a:Vector2=old*signs*(av.height_px/av._height_3d)+Vector2(0,-av.height_px*.5)
						var b:Vector2=av._screen.position+cur*signs*(float(Avatar.S)/av._camera.size)*av._screen.scale
						max_error=maxf(max_error,a.distance_to(b))
			bycode[str(code)]={"frames":n,"old_ratio":prior_ratio,"new_ratio":max_ratio,"moved_frames":changed,"max_pixel_error":max_error}
			ok=ok and max_ratio<=1.00001 and max_error<.005 and (name_!="player_0001" or code!=903 or prior_ratio>1.)
			av.set_action("idle")
			ok=ok and av._motion_center.is_zero_approx() and is_equal_approx(av._idle_box,av._camera.size)
		out[name_]=bycode;av.free()
	print("SOURCE_FRAMING ",JSON.stringify({"ok":ok,"results":out}));quit(0 if ok else 1)
