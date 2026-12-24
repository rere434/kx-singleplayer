extends SceneTree
const World=preload("res://world/kx_world.gd")
func _initialize():call_deferred("run")
func run():
	var dir="";var extra="";var ids=[];var output=""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--source="):dir=a.trim_prefix("--source=")
		if a.begins_with("--supplement="):extra=a.trim_prefix("--supplement=")
		if a.begins_with("--maps="):for id in a.trim_prefix("--maps=").split(","):ids.append(id)
		if a.begins_with("--private-pixel-dir="):output=a.trim_prefix("--private-pixel-dir=")
	if dir=="" or ids.is_empty() or (output!="" and (not output.is_absolute_path() or not DirAccess.dir_exists_absolute(output))):quit(2);return
	var w=World.new();w.set_avatar_enabled(false);root.add_child(w);w.set_supplement_root(extra)
	var report={};var first=true
	for id in ids:
		var ok=w.setup(dir,id) if first else w.switch_map(id);first=false
		if not ok or w._current_id!=id:report[id]={"ready":false};continue
		var objects=w._m.object_scan;var draws={};var examples=[];var fx={};var deferred=0
		var bound={}
		for item in w._m.props:bound[item.record]=item
		for effect in objects.effects:fx[effect.key]=int(fx.get(effect.key,0))+1
		for child in w._plane.get_children():
			if not child is Sprite2D or not child.has_meta("map_record"):continue
			var i=int(child.get_meta("map_record"));var item=bound.get(i,{})
			var registration=child.get_meta("original_ground_registration",{})
			if item.is_empty() or not child.texture or child.position!=w._xy(item.at) or child.offset!=-Vector2(item.pivot)+Vector2(0,registration.get("offset_y",0)):continue
			draws[i]=true
			if examples.size()<2:
				var d=w._cover_strips.loaded.get(item.ani+"|"+item.key,{});var img=w._s.decode_image(item.path)
				var record={"index":i,"ani":item.ani,"section":item.key,"source_frames":d.get("frames",[]),"material":str(d.frames[0]),"runtime_size":[child.texture.get_width(),child.texture.get_height()],"cell":[item.at.x,item.at.y],"pivot":[item.pivot.x,item.pivot.y],"extent":[item.extent.x,item.extent.y],"interval_raw":item.interval,"uninterpreted":item.trailing,"file_sha256":FileAccess.get_sha256(item.path)}
				if img!=null:
					if img.is_compressed():img.decompress()
					record.alpha_mode=int(img.detect_alpha());record.local_registration=registration
					if output!="" and examples.is_empty():img.save_png(output.path_join(id+"-object-"+str(i)+".png"))
				examples.append(record)
		var anim=[]
		for a in w._cover_strips.active:
			var span=a.period*.001
			w._cover_strips.step(0.0);var start=a.sprite.texture
			w._cover_strips.step(span*1.01);var next=a.sprite.texture
			w._cover_strips.step(span*(a.strip.size()+.01));var again=a.sprite.texture
			anim.append({"count":a.strip.size(),"period":a.period,"changes":start!=next,"wraps":start==again})
		report[id]={"ready":true,"objects_status":objects.status,"declared":objects.declared,"typed_records":objects.parsed,"unknown":objects.unknown_type,"invalid":objects.invalid,"cover_placements":objects.covers.size(),"cover_first_on_disk":w._m.objects_found,"runtime_sprites_with_exact_bindings":draws.size(),"render":w._cover_strips.audit.duplicate(),"animation":anim,"first_examples":examples,"type19_placements":objects.effects.size(),"type19_keys":fx,"type19_records":objects.effects,"type19_rendered":w._scene_fx.audit.get("shown",0),"type19_audit":w._scene_fx.audit.duplicate(true)}
	w.free();await process_frame
	print("MAP_OBJECTS ",JSON.stringify(report));quit(0)
