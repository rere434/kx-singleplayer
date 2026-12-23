extends SceneTree
const V=preload("res://units/native_model_variants.gd")
const A=preload("res://units/unit_avatar.gd")
const R=preload("res://units/c3_reader.gd")
const Page=preload("res://app/native_roster_browser.gd")
var count=0;var errors=[];var receipt={"animated":0,"bind":0,"candidate_combos":0,"combo_actions":0}
func ck(ok:bool,label:String):
	count+=1
	if not ok:errors.append(label);printerr("MOUNT_FAIL ",label)
func _initialize():run.call_deferred()
func run():
	var args=OS.get_cmdline_user_args()
	if args.size()!=1:quit(2);return
	var path=str(args[0]);root.size=Vector2i(1280,800)
	var a=A.new();root.add_child(a);var ids=V.mount_folders(path)
	ck(ids==["41001","801001","802001"],"actual three sample mount directories")
	for id in ids:
		var f=V.files(path,id,"mount");ck(f.size()==5,"five real file pairs "+id)
		for row in f:
			var stem=str(row.stem);var ok=a.configure_variant(path,id,stem,"mount");a.playing=false
			var proof=a.variant_report();var animated=stem=="1" or (id=="802001" and stem in ["c","d"])
			ck(ok and proof.anchor and proof.mode==("animated" if animated else "bind") and a.mount_anchor().valid and a.info().parts.size()==1,"true mount body+source named attachment "+id+"/"+stem)
			receipt["animated" if animated else "bind"]+=1
			if not ok:continue
			ck(str(a.info().parts[0].path).ends_with("/"+id+"/"+stem+".c3") and str(proof.skin).ends_with("/"+id+"/"+stem+".dds"),"own mesh and same-stem texture")
			if animated:
				ck(proof.actions.has("idle") and proof.actions.has("run") and proof.actions.has("cast"),"same-bind verified mount idle/run/cast")
				for act in proof.actions:
					ck(a.set_action(act),"actual named source mount action")
					a.inspect_frame(mini(5,a.info().frames-1))
					var source=R.at_frame(a._active.anchor,a.info().frame)[0].origin
					ck(a.mount_anchor().pos.is_equal_approx(Vector3(source.x,-source.z,source.y)),"actual named attachment at simultaneous source frame "+id+"/"+act)
			else:
				ck(not a.set_action("run") and not a.configure_candidate_rider(path,"player_0001","1").ok,"static-only cannot borrow mount/rider motions")
		ck(a.configure_variant(path,id,"1","mount"),"return real default mount")
		for sex in ["player_0001","player_0003"]:
			for group in ["1","5"]:
				var r=a.configure_candidate_rider(path,sex,group)
				ck(r.ok and r.actions.has("idle") and r.actions.has("run") and r.actions.has("cast") and a.candidate_info().part_count==4,"actual body/head/hair/weapon candidate "+id+"/"+sex+"/"+group)
				if not r.ok:continue
				receipt.candidate_combos+=1
				for act in ["idle","run","cast"]:
					ck(a.set_action(act),"true original mount action candidate")
					a.inspect_frame(3)
					var x=a.candidate_info()
					ck(x.visible and x.rider_frame==3 and str(x.rider_source).ends_with("/"+group+"/%03d.c3"%int(V.CODES[act])) and a._candidate_rider_root.transform.origin.is_equal_approx(a.mount_anchor().pos),"same source frame and exact 3D marker, not screen offset "+act)
					ck(a._candidate_rider._parts.all(func(p):return p.instance.get_parent()==a._candidate_rider_root and p.instance.mesh!=null),"four actual meshes are children of same true 3D attachment")
					receipt.combo_actions+=1
				if a.variant_report().actions.has("walk"):
					ck(a.set_action("walk") and not a.candidate_info().visible,"mount walk110 has no paired rider110; no previous pose borrowed")
				a.clear_candidate_rider();ck(not a.candidate_info().visible,"explicit diagnostic detach")
			ck(not a.configure_candidate_rider(path,sex,"3").ok,"dedicated group3 missing idle, no regular fallback")
	ck(receipt=={"animated":5,"bind":10,"candidate_combos":12,"combo_actions":36},"actual mounted source coverage")
	a.clear_candidate_rider();ck(a.configure(path,"monster_101","idle") and a.set_action("attack") and not a.mount_anchor().valid and not a.candidate_info().visible,"ordinary game avatar unaffected")
	a.free()
	var page=Page.new();root.add_child(page);page.setup(path);page._open_mounts()
	var gallery=page.mount_page
	ck(gallery!=null and gallery.folders.item_count==3 and gallery.folder=="41001" and gallery.data_names["41001"]==["仙鹿 · 413100"],"real inspector gallery and actual deer source row")
	ck(not gallery.data_names.has("801001") and not gallery.data_names.has("802001"),"unknown names not borrowed")
	gallery._choose_folder(1);ck(gallery.folder=="801001" and gallery.mount.visible and gallery.acts.item_count==6,"true original 801001 inspector")
	gallery.point.button_pressed=true;gallery.point.toggled.emit(true);gallery._combine()
	ck(gallery.mount.candidate_info().visible and gallery.combo_status.text.contains("组合候选"),"actual GUI uses diagnostic-only rider composition")
	for i in gallery.acts.item_count:
		if gallery.acts.get_item_metadata(i)=="run":gallery.acts.select(i);gallery._choose_action(i);break
	ck(gallery.mount.candidate_info().visible and gallery.mount.action=="run","actual user selects same-code native movement")
	gallery._detach();ck(not gallery.mount.candidate_info().visible,"GUI detach")
	page._close_mounts();await process_frame
	ck(page.mount_page==null and page.btn_open.visible,"back returns actual original directory inspector")
	page.free();print("NATIVE_MOUNT_PROBE ",JSON.stringify({"checks":count,"errors":errors,"receipt":receipt,"scope":"real mounts+source named marker; rider combinations independent diagnostic only"}));quit(1 if not errors.is_empty() else 0)
